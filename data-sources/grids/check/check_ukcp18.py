"""Check the spatial grids of UKCP18 (data-sources/ukcp18/mapping/spatial-grids.jq and spatial-grid-map.json)
against the grids of the files (see README.md in this directory, "UKCP18").

Input: the grids read on the files (observed-ukcp18.json, read_grids.py on candidates-ukcp18.json). Output (stdout):
JSON, for each "<collection> <domain> <resolution>" the grid of the KG, what it states, what the files have, the
verdict (`agrees`, `agrees, subset` when the files cover part of the stated grid with its points, `differs`, or
`no grid` when the files have no horizontal axes and the KG gives none) and the remarks.

The stated grids (from spatial-grids.jq, as of 2026-12-08, after the check: each OSGB grid bounded by the rectangle
of its points, the global projections on N216; see data-sources/grids/DECISIONS.md):
- 5km, 12km, 25km, 60km on the domain uk: regular grids of the British National Grid (OSGB36, EPSG:27700), steps of
  5, 12, 25, 60 km, each approximately bounded by the rectangle of WGS84 longitudes and latitudes of its points
  (OSGB_EXTENTS; up to release 4.1.0, the area of use of OSGB36, -9.01 to 2.01 E, 49.75 to 61.01 N);
- 2.2km on uk: a grid on rotated pole coordinates (pole 177.5, 37.5), approximate step 2.2 km;
- 12km on eur: the CORDEX grid EUR-11 (pole 198 = -162, 39.25; 0.11 degrees; 424 x 412 points from -28.375,
  -23.375; data-sources/cordex-domains/data/CORDEX-CMIP5_rotated_grids.json);
- n216 on uk: N216, global, 0.8333 x 0.5556 degrees (432 x 324);
- 60km on global: N216 (up to release 4.1.0, a global grid of WGS84 of approximate step 60 km, now deprecated);
- glb (land-prob global): no grid (global means).

Usage: python3 check_ukcp18.py observed-ukcp18.json > ukcp18-check.json
"""

import json
import sys

BNG = {"grid_mapping_name": "transverse_mercator", "latitude_of_projection_origin": 49.0,
       "longitude_of_central_meridian": -2.0, "false_easting": 400000.0, "false_northing": -100000.0,
       "scale_factor_at_central_meridian": 0.9996012717, "semi_major_axis": 6377563.396,
       "semi_minor_axis": 6356256.909}
# the approximate bounding region of each OSGB grid: longitudes and latitudes (spatial-grids.jq, osgb_extents)
OSGB_EXTENTS = {5: {"lon": [-12.78, 3.41], "lat": [49.31, 60.53]}, 12: {"lon": [-13.14, 4.66], "lat": [48.68, 60.96]},
                25: {"lon": [-12.62, 4.59], "lat": [48.83, 60.58]}, 60: {"lon": [-13.14, 4.45], "lat": [48.78, 60.96]}}
N216 = {"lon_step": 360 / 432, "lat_step": 180 / 324, "lon_first": -180 + 180 / 432, "lat_first": -90 + 90 / 324}
EUR11 = {"pole": [198.0, 39.25], "step": 0.11, "first": [-28.375, -23.375], "n": [424, 412]}


def close(a, b, tolerance):
    return abs(float(a) - float(b)) <= tolerance


def osgb(grid, km):
    m = grid.get("grid_mapping", {})
    remarks, differences = [], []
    if not all(close(m.get(k, "nan"), v, 1e-6) if isinstance(v, float) else m.get(k) == v for k, v in BNG.items()):
        differences.append(f"grid mapping not the British National Grid: {m}")
    for axis in ("x_axis", "y_axis"):
        a = grid[axis]
        if not (close(a["step_min"], km * 1000, 1e-3) and close(a["step_max"], km * 1000, 1e-3)):
            differences.append(f"{axis}: step {a['step_min']}..{a['step_max']} m, not {km * 1000}")
    if "lon_range" in grid:
        lon, lat, area = grid["lon_range"], grid["lat_range"], OSGB_EXTENTS[km]
        if lon[0] < area["lon"][0] or lon[1] > area["lon"][1] or lat[0] < area["lat"][0] or lat[1] > area["lat"][1]:
            remarks.append(f"points beyond the stated approximate bounding region ({area}): longitude {lon}, "
                           f"latitude {lat}")
        else:
            remarks.append(f"points within the stated approximate bounding region ({area}): longitude {lon}, "
                           f"latitude {lat}")
    extent = {axis: [grid[axis]["first"], grid[axis]["last"], grid[axis]["n"]] for axis in ("x_axis", "y_axis")}
    remarks.append(f"extent in metres (first, last, number of points): {extent}")
    return differences, remarks, "agrees"


def rotated(grid, pole, step, tolerance):
    m = grid.get("grid_mapping", {})
    differences, remarks = [], []
    if m.get("grid_mapping_name") != "rotated_latitude_longitude" or not (
            close(m["grid_north_pole_longitude"] % 360, pole[0] % 360, 0.005)
            and close(m["grid_north_pole_latitude"], pole[1], 0.005)):
        differences.append(f"not on the rotated pole {pole}: {m}")
    for axis in ("x_axis", "y_axis"):
        if not close(grid[axis]["step_median"], step, tolerance):
            differences.append(f"{axis}: step {grid[axis]['step_median']}, not {step}")
        elif not close(grid[axis]["step_max"], grid[axis]["step_min"], 0.001):
            remarks.append(f"{axis}: step {grid[axis]['step_min']} in the interior, up to {grid[axis]['step_max']} "
                           "at the edges (a variable-resolution grid)")
    if "earth_radius" in m:
        remarks.append(f"spherical Earth of radius {m['earth_radius']} m (the Met Office Unified Model), "
                       "not the ellipsoid of WGS84")
    return differences, remarks


def main(observed_path):
    observed = json.load(open(observed_path))["ukcp18"]
    result = {}
    for group, record in sorted(observed.items()):
        collection, domain, resolution = group.split()
        entry = {"file": record.get("file"), "read": record.get("read")}
        if "grid" not in record:
            no_axes = all("no 1-D horizontal axes" in e for e in record.get("errors", []))
            if resolution == "glb" and no_axes:
                entry.update(verdict="no grid", stated="no grid (global means)",
                             remarks=["the files have no horizontal axes: " + record["errors"][0].split(": ", 2)[-1]])
            else:
                entry.update(verdict="not read", errors=record.get("errors"))
            result[group] = entry
            continue
        grid = record["grid"]
        verdict = "agrees"
        if domain == "uk" and resolution in ("5km", "12km", "25km", "60km"):
            km = int(resolution[:-2])
            entry["stated"] = f"OSGB36 / British National Grid, {km} km"
            differences, remarks, verdict = osgb(grid, km)
        elif domain == "uk" and resolution == "2.2km":
            entry["stated"] = "rotated pole 177.5, 37.5, about 2.2 km (0.02 degrees)"
            differences, remarks = rotated(grid, [177.5, 37.5], 0.02, 0.0005)
        elif domain == "eur" and resolution == "12km":
            entry["stated"] = "CORDEX EUR-11"
            differences, remarks = rotated(grid, EUR11["pole"], EUR11["step"], 0.0005)
            x0 = (grid["x_axis"]["first"] + 180) % 360 - 180
            y0 = grid["y_axis"]["first"]
            cells = [round((x0 - EUR11["first"][0]) / EUR11["step"], 3), round((y0 - EUR11["first"][1]) / EUR11["step"], 3)]
            ns = [grid["x_axis"]["n"], grid["y_axis"]["n"]]
            if all(float(c).is_integer() for c in cells) and ns != EUR11["n"]:
                verdict = "agrees, subset"
                remarks.append(f"the points of EUR-11 without its outer cells: {ns[0]} x {ns[1]} points of "
                               f"{EUR11['n'][0]} x {EUR11['n'][1]}, from cell {int(cells[0])}, {int(cells[1])}")
            elif not all(float(c).is_integer() for c in cells):
                differences.append(f"points not on those of EUR-11 (offset {cells} cells)")
        elif resolution in ("n216", "60km"):
            entry["stated"] = "N216, global, 0.8333 x 0.5556 degrees"
            differences, remarks = [], []
            m = grid.get("grid_mapping", {})
            x, y = grid["x_axis"], grid["y_axis"]
            on_n216 = all([
                close(x["step_median"], N216["lon_step"], 1e-4), close(y["step_median"], N216["lat_step"], 1e-4),
                float(round((x["first"] - N216["lon_first"]) / N216["lon_step"], 3)).is_integer(),
                float(round((y["first"] - N216["lat_first"]) / N216["lat_step"], 3)).is_integer()])
            if not on_n216:
                differences.append(f"not on the points of N216: {x}, {y}")
            elif x["n"] == 432 and y["n"] == 324:
                remarks.append("the whole N216 grid (432 x 324 points)")
            else:
                verdict = "agrees, subset"
                remarks.append(f"a window of N216: {x['n']} x {y['n']} points, longitude {x['first']} to {x['last']}, "
                               f"latitude {y['first']} to {y['last']}")
            if "earth_radius" in m:
                remarks.append(f"spherical Earth of radius {m['earth_radius']} m (the Met Office Unified Model), "
                               "not the ellipsoid of WGS84")
        else:
            entry.update(verdict="not checked", grid=grid)
            result[group] = entry
            continue
        entry.update(verdict="differs" if differences else verdict, differences=differences, remarks=remarks,
                     observed={k: grid[k] for k in grid if k.endswith(("_axis", "_range")) or k == "grid_mapping"})
        result[group] = entry
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
