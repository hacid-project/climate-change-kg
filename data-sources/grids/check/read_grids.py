"""Read the horizontal grid of sample files through OPeNDAP (see README.md in
this directory): only the header (.dds, .das) and the coordinate axes
(.ascii?<axis>), no data.

Input: candidates.json (candidates.py). Output (stdout): JSON, for each
project and group the grid of the first file that answers: the names of its
horizontal axes, for each the number of points, the first and last values and
the steps between consecutive values (min, median, max), the grid mapping (its
name and attributes, e.g. the rotated pole), the file, its data node and the
date of the reading; for a projected grid (x, y) also the units of the axes
and the extent of its points in longitude and latitude (from the 2-D lat and
lon); or the errors of every URL tried.

Usage: python3 read_grids.py candidates.json [previous.json [checkpoint.json]] > observed.json
(a previous output: the groups it has read are kept, the others tried again;
a checkpoint: written after each group, to be given as the previous output if
the reading is interrupted)
"""

import datetime
import json
import os
import re
import statistics
import sys
import urllib.request

TIMEOUT = 60
# (the names of CMIP5 and CORDEX, then those of UKCP18: the British National Grid, the rotated pole, longitude and
# latitude)
AXES = [("rlon", "rlat"), ("lon", "lat"), ("x", "y"), ("projection_x_coordinate", "projection_y_coordinate"),
        ("grid_longitude", "grid_latitude"), ("longitude", "latitude")]
PROJECTED = {"x", "projection_x_coordinate"}


def get(url):
    request = urllib.request.Request(url)
    # the UKCP18 archive of CEDA gives the files to registered users only: a CEDA access token, if set (else a proxy
    # may add it)
    if "ceda.ac.uk" in url and os.environ.get("CEDA_TOKEN"):
        request.add_header("Authorization", "Bearer " + os.environ["CEDA_TOKEN"])
    with urllib.request.urlopen(request, timeout=TIMEOUT) as response:
        return response.read().decode("utf-8", "replace")


def axis_values(text, name):
    match = re.search(r"^" + re.escape(name) + r"\[\d+\]\n(.*?)\n", text, re.M | re.S)
    return [float(v) for v in match.group(1).split(",")]


def unwrap(values):
    """Longitudes crossing the antimeridian (e.g. 179.5, -179.5) made increasing (179.5, 180.5)"""
    result, shift = [], 0.0
    for previous, value in zip([None] + values, values):
        if previous is not None and value + shift - result[-1] < -180:
            shift += 360
        result.append(value + shift)
    return result


def describe_axis(values):
    steps = [b - a for a, b in zip(values, values[1:])]
    return {
        "n": len(values),
        "first": values[0],
        "last": values[-1],
        "step_min": round(min(steps), 6) if steps else None,
        "step_median": round(statistics.median(steps), 6) if steps else None,
        "step_max": round(max(steps), 6) if steps else None,
    }


def attributes(das, variable):
    match = re.search(r"^\s*" + re.escape(variable) + r" \{\n(.*?)^\s*\}", das, re.M | re.S)
    if not match:
        return {}
    result = {}
    for line in match.group(1).splitlines():
        parts = line.strip().rstrip(";").split(None, 2)
        if len(parts) == 3:
            value = parts[2].strip('"')
            try:
                value = float(value) if parts[0] in ("Float32", "Float64", "Int32", "Int16") else value
            except ValueError:
                pass
            result[parts[1]] = value
    return result


def read(url):
    dds = get(url + ".dds")
    names = set(re.findall(r"^\s+\w+ (\w+)\[\w+ = \d+\];", dds, re.M))
    for x, y in AXES:
        if x in names and y in names:
            break
    else:
        raise ValueError("no 1-D horizontal axes: " + ", ".join(sorted(names)))
    text = get(f"{url}.ascii?{x},{y}")
    grid = {"x": x, "y": y, "x_axis": describe_axis(unwrap(axis_values(text, x)) if x not in PROJECTED else axis_values(text, x)),
            "y_axis": describe_axis(axis_values(text, y))}
    das = get(url + ".das")
    mapping = re.search(r"grid_mapping \"(\w+)\"", das)
    if mapping:
        grid["grid_mapping"] = {"variable": mapping.group(1), **attributes(das, mapping.group(1))}
    for axis in (x, y):
        units = attributes(das, axis).get("units")
        if units:
            grid[f"{axis}_units"] = units
    # a projected grid (x, y): its extent in longitude and latitude, from the
    # 2-D coordinates of its points
    two_d = next(((la, lo) for la, lo in (("lat", "lon"), ("latitude", "longitude"))
                  if re.search(r"\b" + la + r"\[\w+ = \d+\]\[", dds) and re.search(r"\b" + lo + r"\[\w+ = \d+\]\[", dds)), None)
    if x in PROJECTED and two_d:
        text = get(f"{url}.ascii?{two_d[0]},{two_d[1]}")
        for name, key in zip(two_d, ("lat", "lon")):
            match = re.search(r"^" + name + r"\.?\w*\[\d+\]\[\d+\]\n(.*?)\n\n", text, re.M | re.S)
            values = [float(v) for line in match.group(1).splitlines() for v in line.split(", ")[1:]]
            grid[f"{key}_range"] = [round(min(values), 4), round(max(values), 4)]
    return grid


def main(candidates_path, previous_path=None, checkpoint=None):
    candidates = json.load(open(candidates_path))
    previous = json.load(open(previous_path)) if previous_path else {}
    today = datetime.date.today().isoformat()
    result = {}
    for project, groups in candidates.items():
        result[project] = {}
        for group, urls in groups.items():
            done = previous.get(project, {}).get(group)
            if done and "grid" in done:
                result[project][group] = done
                continue
            errors = []
            for url in urls:
                try:
                    grid = read(url)
                except Exception as error:  # noqa: BLE001 (any failure of a node: try the next)
                    errors.append(f"{url.split('/')[2]}: {type(error).__name__}: {str(error)[:120]}")
                    continue
                result[project][group] = {"grid": grid, "file": url, "data_node": url.split("/")[2], "read": today}
                break
            else:
                result[project][group] = {"errors": errors, "read": today}
            print(project, group, "ok" if "grid" in result[project][group] else "FAILED", file=sys.stderr, flush=True)
            if checkpoint:
                # (what is read so far, to start again from if interrupted)
                with open(checkpoint, "w") as out:
                    json.dump({**previous, **{p: {**previous.get(p, {}), **groups_read}
                                               for p, groups_read in result.items()}}, out)
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
