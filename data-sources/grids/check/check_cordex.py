"""Check the grids of the CORDEX-CMIP5 domains (the domain tables of
WCRP-CORDEX and the supplementary grids) against the grids of the output files
of each regional model (see README.md in this directory).

Input: the domain tables merged (data-sources/cordex-domains/data/
CORDEX-CMIP5_{rotated,regular}_grids.json), the supplementary grids
(data-sources/cordex-domains/mapping/supplementary-grids.json) and the grids
read on the files (observed-grids.json). Output (stdout): JSON, for each
"<domain> <institute> <model>" read, the verdict (`agrees` or `differs`, with
the differences: kind of coordinates, rotated pole, number of points, first
value, step of each axis) and what was compared.

Tolerances: 0.005 degrees on the coordinates and the pole, 0.001 on the steps
(the axes of many files are single precision); longitudes compared modulo 360.
Not differences, but notes (the grid agrees, the metadata of the file are
incomplete or written otherwise): no grid mapping in a file on rotated
coordinates that otherwise agree; a pole at latitude 90 with another
longitude, the rotated coordinates of the points being the same.

Usage: python3 check_cordex.py rotated.json regular.json supplementary.json observed-grids.json > cordex-check.json
"""

import json
import sys


def close(a, b, tolerance, modulo=None):
    d = abs(float(a) - float(b))
    if modulo:
        d = min(d % modulo, modulo - d % modulo)
    return d <= tolerance


def main(rotated_path, regular_path, supplementary_path, observed_path):
    rows = {}
    for path, kind in ((rotated_path, "rotated"), (regular_path, "regular")):
        for row in json.load(open(path)):
            rows[row["CORDEX_domain"]] = {"type": kind, **row}
    for row in json.load(open(supplementary_path))["grids"]:
        rows[row["CORDEX_domain"]] = {**row, "supplementary": True}
    observed = json.load(open(observed_path))["cordex"]
    result = {}
    for group, record in sorted(observed.items()):
        domain = group.split()[0]
        row = rows.get(domain)
        entry = {"domain": domain, "table": None if row is None else ("supplementary" if row.get("supplementary") else "domain tables")}
        if "grid" not in record:
            entry["verdict"] = "not read"
            entry["errors"] = record.get("errors")
            result[group] = entry
            continue
        grid = record["grid"]
        entry.update({"file": record["file"], "data_node": record["data_node"], "read": record["read"],
                      "grid": record["grid"]})
        x, y = grid["x_axis"], grid["y_axis"]
        mapping = grid.get("grid_mapping", {})
        entry["observed"] = {
            "axes": f"{grid['x']}, {grid['y']}", "grid_mapping": mapping.get("grid_mapping_name"),
            "pole": [mapping.get("grid_north_pole_longitude"), mapping.get("grid_north_pole_latitude")]
            if "grid_north_pole_latitude" in mapping else None,
            "n": [x["n"], y["n"]], "first": [round(x["first"], 4), round(y["first"], 4)],
            "last": [round(x["last"], 4), round(y["last"], 4)],
            "step": [x["step_median"], y["step_median"]],
        }
        if row is None:
            entry["verdict"] = "no grid in the KG"
            result[group] = entry
            continue
        entry["stated"] = {k: row.get(k) for k in ("type", "nlon", "nlat", "ll_lon", "ll_lat", "dlon", "pollon", "pollat")}
        differences, notes = [], []
        expected_axes = ("rlon", "rlat") if row["type"] == "rotated" else ("lon", "lat")
        if (grid["x"], grid["y"]) != expected_axes:
            differences.append(f"coordinates {grid['x']}, {grid['y']} ({mapping.get('grid_mapping_name', 'no grid mapping')}), not {row['type']}")
        else:
            if row["type"] == "rotated":
                pole = entry["observed"]["pole"]
                if pole is None:
                    # (the metadata of the file are incomplete, not the grid different)
                    notes.append("no grid mapping in the file (the rotated pole is not given)")
                elif close(pole[1], row["pollat"], 0.005) and abs(float(row["pollat"])) >= 89.995:
                    # (a pole at latitude 90: the stated rotation is that of the
                    # domain, e.g. 180, 90 for AFR, where the files give 0, 90 but
                    # the same rotated coordinates of the points)
                    if not close(pole[0], row["pollon"], 0.005, 360):
                        notes.append(f"pole {pole[0]}, {pole[1]} in the file, not {row['pollon']}, {row['pollat']}, with the same coordinates of the points")
                elif not (close(pole[0], row["pollon"], 0.005, 360) and close(pole[1], row["pollat"], 0.005)):
                    differences.append(f"pole {pole[0]}, {pole[1]}, not {row['pollon']}, {row['pollat']}")
            if (x["n"], y["n"]) != (int(row["nlon"]), int(row["nlat"])):
                differences.append(f"{x['n']} × {y['n']} points, not {row['nlon']} × {row['nlat']}")
            if not (close(x["first"], row["ll_lon"], 0.005, 360) and close(y["first"], row["ll_lat"], 0.005)):
                differences.append(f"first point {x['first']:.4f}, {y['first']:.4f}, not {row['ll_lon']}, {row['ll_lat']}")
            if not (close(x["step_median"], row["dlon"], 0.001) and close(y["step_median"], row["dlat"], 0.001)):
                differences.append(f"steps {x['step_median']}, {y['step_median']}, not {row['dlon']}")
            elif max(x["step_max"] - x["step_min"], y["step_max"] - y["step_min"]) > 0.001:
                differences.append("unevenly spaced")
        entry["verdict"] = "differs" if differences else "agrees"
        if differences:
            entry["differences"] = differences
        if notes:
            entry["notes"] = notes
        result[group] = entry
    json.dump(result, sys.stdout, indent=1, ensure_ascii=False)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
