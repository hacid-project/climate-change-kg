"""Check the grids of the CMIP5 models stated in IPCC AR5 WG1 Table 9.A.1
against the grids of their output files, and integrate them (see README.md in
this directory and data-sources/cmip5/DECISIONS.md).

Input: the table of the model grids (data-sources/cmip5/mapping/
model-grids.json) and the grids read on the files (observed-grids.json, from
read_grids.py). Output: the same table (stdout), where each model has

- `stated`: the steps read from the entry of AR5 (`ar5_grid`), as curated on
  2026-12-03 (lon, lat, lon_approximate, lat_approximate, nominal; empty when
  AR5 gives only a spectral truncation, or has no entry for the model);
- `output`: the grid of a sample output file (points, first and last values
  and steps of each axis, file, data node, date read);
- `check`: for each axis (and the nominal resolution) how the stated value
  compares with the files: `agrees`, `approximate` (an exact step of AR5 is not
  exact on the files, but within 5%), `differs` (more than 5% off: the step of
  the files replaces it), `refined` (an approximate step of AR5 is exact on the
  files), `added` (AR5 gives no step: the step of the files), `superseded` (a
  nominal resolution, replaced by the steps of the two axes);
- lon, lat, lon_approximate, lat_approximate, nominal: the result, read by the
  mappings (data-sources/grids/mapping/quantizations.jq, grid_quantizations);
- comment: the description of the grid in the KG.

A step of the files is exact when the axis is evenly spaced (to 1e-4 degrees)
and a decimal of at most five places spans it exactly (to 2e-4 degrees);
otherwise it is approximate, its median rounded to three significant figures
(e.g. the Gaussian latitudes of the spectral models).

Usage: python3 integrate_cmip5.py model-grids.json observed-grids.json > new.json
"""

import json
import sys

TOLERANCE = 0.05  # relative difference of an approximate step that still agrees


def fmt(x):
    return ("%.6f" % x).rstrip("0").rstrip(".")


def from_files(axis):
    """(step as a string, exact?) of an observed axis"""
    median = axis["step_median"]
    span = axis["last"] - axis["first"]
    exact = round(median, 5)
    if axis["step_max"] - axis["step_min"] <= 1e-4 and abs(exact * (axis["n"] - 1) - span) <= 2e-4:
        return fmt(exact), True
    return "%.3g" % median, False


def check_axis(stated, stated_approximate, axis):
    """(verdict, step, approximate?)"""
    observed, observed_exact = from_files(axis)
    median = axis["step_median"]
    if stated is None:
        return "added", observed, not observed_exact
    s = float(stated)
    close = abs(median - s) / s <= TOLERANCE
    if not stated_approximate:
        if observed_exact and abs(float(observed) - s) < 1e-6:
            return "agrees", stated, False
        if close:
            return "approximate", stated, True
        return "differs", observed, not observed_exact
    if observed_exact and close:
        return ("agrees", stated, True) if abs(float(observed) - s) < 1e-6 else ("refined", observed, False)
    if close:
        return "agrees", stated, True
    return "differs", observed, not observed_exact


def describe(output):
    x, y = output["grid"]["x_axis"], output["grid"]["y_axis"]
    lon, lon_exact = from_files(x)
    lat, lat_exact = from_files(y)
    return (f"{x['n']} × {y['n']}, {'' if lon_exact else 'about '}{lon}° in longitude and "
            f"{'' if lat_exact else 'about '}{lat}° in latitude"
            + ("" if lat_exact or y["step_max"] - y["step_min"] <= 1e-4 else
               f" (unevenly spaced latitudes, {fmt(y['step_min'])}° to {fmt(y['step_max'])}° apart)"))


def main(table_path, observed_path):
    table = json.load(open(table_path))
    observed = json.load(open(observed_path))["cmip5"]
    by_name = {name.lower(): value for name, value in observed.items() if "grid" in value}
    for name, entry in table["models"].items():
        stated = entry.get("stated")
        if stated is None:
            stated = {k: entry[k] for k in ("lon", "lat", "lon_approximate", "lat_approximate", "nominal") if k in entry}
        output = observed.get(name) if "grid" in observed.get(name, {}) else by_name.get(name.lower())
        result = {k: v for k, v in entry.items()
                  if k in ("ar5_name", "ar5_grid", "note")}
        result["stated"] = stated
        if output is None:
            result.update(stated)
            result["check"] = {"files": "not read"}
            result["comment"] = (f"Atmospheric grid of the model {entry['ar5_name']}: {entry['ar5_grid']} (IPCC AR5 WG1, Table 9.A.1)."
                                 if entry.get("ar5_grid") else None)
            table["models"][name] = result
            continue
        grid = output["grid"]
        result["output"] = {"grid": f"{grid['x_axis']['n']} × {grid['y_axis']['n']}", "lon": grid["x_axis"],
                            "lat": grid["y_axis"], "file": output["file"], "data_node": output["data_node"],
                            "read": output["read"]}
        check = {}
        for key, axis in (("lon", grid["x_axis"]), ("lat", grid["y_axis"])):
            verdict, step, approximate = check_axis(stated.get(key), stated.get(f"{key}_approximate", False), axis)
            check[key] = verdict
            result[key] = step
            if approximate:
                result[f"{key}_approximate"] = True
        nominal = stated.get("nominal")
        if nominal is not None:
            coarser = max(grid["x_axis"]["step_median"], grid["y_axis"]["step_median"])
            if nominal["kind"] == "angle":
                agrees = abs(coarser - float(nominal["value"])) / coarser <= 2 * TOLERANCE
            else:
                agrees = abs(coarser * 111195 - float(nominal["value"])) / (coarser * 111195) <= 2 * TOLERANCE
            check["nominal"] = "superseded (agrees)" if agrees else "superseded (differs)"
        result["check"] = check
        source = (f"Atmospheric grid of the model {entry['ar5_name']}: {entry['ar5_grid']} (IPCC AR5 WG1, Table 9.A.1)"
                  if entry.get("ar5_grid") else f"Atmospheric grid of the model {name} (not in IPCC AR5 WG1, Table 9.A.1)")
        result["comment"] = f"{source}; on its output files, {describe(output)}."
        table["models"][name] = result
    table["fields"].update({
        "stated": "the steps read from the entry of AR5 (lon, lat, lon_approximate, lat_approximate, nominal), as curated on 2026-12-03",
        "output": "the grid of a sample output file: points (lon × lat), each axis (n, first, last, step_min, step_median, step_max), file, data_node, date read (data-sources/grids/check)",
        "check": "how the stated steps compare with the output: agrees, approximate (not exact on the files, within 5%), differs (the step of the files replaces it), refined (exact on the files), added (from the files), superseded (a nominal resolution replaced by the steps of the axes)",
        "comment": "the description of the grid in the KG",
    })
    table["source"] = (
        "IPCC AR5 WG1, Chapter 9 (Flato et al., 2013), Appendix 9.A, Table 9.A.1, column Atmosphere, (2) Horizontal "
        "Grid (from the CMIP5 questionnaire as of January 2013), curated 2026-12-03; checked against and integrated "
        "with the grids of the output files read through OPeNDAP (data-sources/grids/check/integrate_cmip5.py), "
        "see data-sources/cmip5/DECISIONS.md")
    json.dump(table, sys.stdout, indent=4, ensure_ascii=False)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
