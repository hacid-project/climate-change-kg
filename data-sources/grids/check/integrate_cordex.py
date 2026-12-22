"""The grids of the files of the CORDEX-CMIP5 regional models that are not on
the grid of their domain (see README.md in this directory and
data-sources/cordex-domains/DECISIONS.md).

Input: the check of the CORDEX grids (cordex-check.json, check_cordex.py), the
domain tables merged with the supplementary grids (for the names of the
domains: data-sources/cordex-domains/data/CORDEX-CMIP5_{rotated,regular}_grids.json
and data-sources/cordex-domains/mapping/supplementary-grids.json). Output
(stdout): data-sources/cordex-domains/mapping/rcm-grids.json, one grid for
each domain and regional model (as the simulations of the KG, by the name of
the model, without its institute) whose files differ from the grid of the
domain, with the columns of the domain tables and:

- rcm_name, institute: the regional model and the (first) institute whose files were read;
- institutes: all the institutes whose files of that model on that domain were read (all on this grid): the
  grid is that of their simulations only; the simulations of another institute with the same model on the same
  domain, whose files were not read, keep the grid of the domain (decision of M. Ceriani, 2026-12-09);
- type: rotated, regular, or projected (x, y on a map projection);
- for a projected grid: projection (its name and parameters), nx, ny, dx, dy
  (the steps in metres), and ll_lon, ll_lat, ur_lon, ur_lat the region of
  longitude and latitude that its points cover (an approximate bounding region);
- approximate: true if the steps are not exact (unevenly spaced axes, or steps
  that are not a short decimal);
- source: the file read, its data node and date, and the differences found;
- by_institute: true for a grid of one institute (below): its name is
  <domain>/<rcm_name>/<institute>, not <domain>/<rcm_name>.

A domain and model with files of several institutes that disagree (one on the
grid of the domain, another not, or on different grids) is listed in
`conflicts`, and each institute whose files are not on the grid of the domain
has a grid of its own, by_institute (decision of M. Ceriani, 2026-12-21; the
others stay on the grid of the domain).

Usage: python3 integrate_cordex.py cordex-check.json rotated.json regular.json supplementary.json > rcm-grids.json
"""

import collections
import json
import sys


def fmt(x, places=4):
    return ("%.*f" % (places, x)).rstrip("0").rstrip(".") if x != 0 else "0.0"


def step(axis):
    """(step as a string, exact?) of an observed axis, as in integrate_cmip5.py"""
    median = axis["step_median"]
    exact = round(median, 5)
    if axis["step_max"] - axis["step_min"] <= 1e-4 and abs(exact * (axis["n"] - 1) - (axis["last"] - axis["first"])) <= 2e-4:
        return fmt(exact, 5), True
    return "%.3g" % median, False


def metres(value, units):
    return value * 1000 if units in ("km", "kilometers", "kilometre", "kilometres") else value


def projection(mapping):
    if "grid_mapping_name" not in mapping:
        return "a map projection not stated in the files (no grid mapping)"
    name = mapping["grid_mapping_name"]
    parameters = ", ".join(f"{k} {fmt(v) if isinstance(v, float) else v}" for k, v in mapping.items()
                           if k not in ("variable", "grid_mapping_name", "strlen") and not k.startswith("_"))
    return name.replace("_", " ") + (f" projection ({parameters})" if parameters else " projection")


def grid_row(domain, rcm, institute, entry, institutes, names, pole, conflicts):
    """The row of the grid of the files of a regional model on a domain, read on those of institute (entry of the
    check), for the simulations of institutes; None (and a conflict) for a projected grid without its extent"""
    record = entry["grid"]
    x, y = record["x_axis"], record["y_axis"]
    mapping = record.get("grid_mapping", {})
    name, region = names[domain]
    row = {"rcm_name": rcm, "institute": institute, "institutes": institutes,
           "domain_id": domain, "region": region, "domain": name, "CORDEX_domain": domain}
    if record["x"] == "x" and "lon_range" not in record:
        conflicts.append({"domain": domain, "rcm_name": rcm, "incomplete": "projected grid without its extent"})
        return None
    if record["x"] == "x":
        dx, dx_exact = step({**x, **{k: metres(x[k], record.get("x_units")) for k in
                                     ("first", "last", "step_min", "step_median", "step_max")}})
        dy, dy_exact = step({**y, **{k: metres(y[k], record.get("y_units")) for k in
                                     ("first", "last", "step_min", "step_median", "step_max")}})
        row.update({"type": "projected", "projection": projection(mapping), "nx": str(x["n"]),
                    "ny": str(y["n"]), "dx": dx, "dy": dy,
                    "ll_lon": fmt(record["lon_range"][0]), "ll_lat": fmt(record["lat_range"][0]),
                    "ur_lon": fmt(record["lon_range"][1]), "ur_lat": fmt(record["lat_range"][1])})
        exact = dx_exact and dy_exact
    else:
        dlon, lon_exact = step(x)
        dlat, lat_exact = step(y)
        rotated = record["x"] == "rlon"
        pollon, pollat = (pole(mapping["grid_north_pole_longitude"], mapping["grid_north_pole_latitude"])
                          if rotated else (None, None))
        row.update({"type": "rotated" if rotated else "regular", "nlon": str(x["n"]), "nlat": str(y["n"]),
                    "ll_lon": fmt(x["first"]), "ur_lon": fmt(x["last"]),
                    "ll_lat": fmt(y["first"]), "ur_lat": fmt(y["last"]), "dlon": dlon, "dlat": dlat,
                    "pollon": pollon, "pollat": pollat})
        exact = lon_exact and lat_exact
    if not exact:
        row["approximate"] = True
    row["source"] = (f"The output files of {institute} {rcm} on {domain}, read {entry['read']} through OPeNDAP on "
                     f"{entry['data_node']} ({entry['file'].rsplit('/', 1)[1]}); differences from the grid of the "
                     f"domain: {'; '.join(entry['differences'])}.")
    return row


def main(check_path, rotated_path, regular_path, supplementary_path):
    check = json.load(open(check_path))
    names = {}
    for path in (rotated_path, regular_path):
        for row in json.load(open(path)):
            names[row["CORDEX_domain"]] = (row["domain"], row["region"])
    for row in json.load(open(supplementary_path))["grids"]:
        names[row["CORDEX_domain"]] = (row["domain"], row["region"])
    # the poles of the tables, as written there (e.g. 83.0, 42.5), so that the
    # same rotated frame has the same IRI
    poles = set()
    for path in (rotated_path,):
        for row in json.load(open(path)):
            poles.add((row["pollon"], row["pollat"]))

    def pole(longitude, latitude):
        longitude = (longitude + 180) % 360 - 180 if not -180 < longitude <= 180 else longitude
        for written in poles:
            if abs(float(written[0]) - longitude) <= 1e-4 and abs(float(written[1]) - latitude) <= 1e-4:
                return written
        return fmt(longitude), fmt(latitude)

    by_model = collections.defaultdict(list)
    for group, entry in check.items():
        domain, institute, rcm = group.split(" ")
        if entry["verdict"] in ("agrees", "differs"):
            by_model[(domain, rcm)].append((institute, entry))
    grids, conflicts = [], []
    for (domain, rcm), entries in sorted(by_model.items()):
        differing = [(i, e) for i, e in entries if e["verdict"] == "differs"]
        if not differing:
            continue
        observed = {json.dumps(e["observed"], sort_keys=True) for _, e in differing}
        if len(differing) < len(entries) or len(observed) > 1:
            # (a grid for each institute whose files differ from the grid of the domain)
            conflicts.append({"domain": domain, "rcm_name": rcm,
                              "groups": {i: e["verdict"] for i, e in entries},
                              "grids": [f"{domain}/{rcm}/{i}" for i, _ in differing]})
            for institute, entry in differing:
                row = grid_row(domain, rcm, institute, entry, [institute], names, pole, conflicts)
                if row:
                    grids.append({**row, "by_institute": True})
            continue
        institute, entry = differing[0]
        row = grid_row(domain, rcm, institute, entry, sorted(i for i, _ in differing), names, pole, conflicts)
        if row:
            grids.append(row)
    json.dump({
        "source": ("Grids of the output files of CORDEX-CMIP5 regional models that are not on the grid of their domain "
                   "(the CORDEX domain tables or the supplementary grids), read through OPeNDAP and checked by "
                   "data-sources/grids/check (check_cordex.py, integrate_cordex.py); see DECISIONS.md."),
        "grids": grids,
        "conflicts": conflicts,
    }, sys.stdout, indent=2, ensure_ascii=False)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
