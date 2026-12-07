"""Breakdown of the files of the dataset versions mapped in the KG: per dataset,
the files (distinct), variables, time chunks per variable, years per file,
copies on data nodes; by time frequency. Usage:
python3 -I files_breakdown.py <harvest dir> <prep dir> <project> <out.json>"""
import collections, glob, gzip, json, os, re, statistics, sys

D, prep, project, out = sys.argv[1:5]
meta = {}  # instance_id -> (frequency, realm, n copies, variables of the record)
for p in glob.glob(os.path.join(prep, "*.json")):
    if p.endswith("summary.json"):
        continue
    for d in json.load(open(p))["response"]["docs"]:
        meta[d["_esgf"]["instance_id"]] = ((d.get("time_frequency") or ["?"])[0], (d.get("realm") or ["?"])[0],
                                          len(d["_esgf"]["copies"]), len(d.get("variable") or []))
files = collections.defaultdict(dict)      # dataset -> file name -> (variable, start, end)
copies = collections.defaultdict(set)      # (dataset, file) -> nodes
records = collections.Counter()            # dataset -> file records
dates = re.compile(r"_(\d{4,14})-(\d{4,14})(?:-clim)?\.nc$")
for path in sorted(glob.glob(os.path.join(D, f"harvest_*_{project}_*_files.jsonl.gz"))):
    with gzip.open(path, "rt") as f:
        for line in f:
            r = json.loads(line)
            inst = r["dataset_id"].split("|")[0]
            if inst not in meta:
                continue
            records[inst] += 1
            name = r["title"]
            m = dates.search(name)
            var = (r.get("variable") or [name.split("_")[0]])[0]
            files[inst][name] = (var, m.group(1) if m else None, m.group(2) if m else None)
            copies[(inst, name)].add(r["data_node"])


def years(start, end):
    if not start:
        return None
    y0, y1 = int(start[:4]), int(end[:4])
    m0 = int(start[4:6]) if len(start) >= 6 else 1
    m1 = int(end[4:6]) if len(end) >= 6 else 12
    return round((y1 - y0) + (m1 - m0 + 1) / 12, 2)


def stats(values):
    values = sorted(values)
    if not values:
        return None
    q = lambda p: values[min(len(values) - 1, int(p * len(values)))]
    return {"n": len(values), "mean": round(statistics.mean(values), 2), "median": statistics.median(values),
            "p10": q(0.10), "p90": q(0.90), "max": values[-1], "sum": round(sum(values), 1)}


by_freq = collections.defaultdict(lambda: collections.defaultdict(list))
overall = collections.defaultdict(list)
for inst, fs in files.items():
    freq = meta[inst][0]
    per_var = collections.Counter(v for v, _, _ in fs.values())
    rows = {
        "files": len(fs),
        "variables": len(per_var),
        "files_per_variable": statistics.median(per_var.values()),
        "copies_per_file": statistics.mean(len(copies[(inst, n)]) for n in fs),
        "file_records": records[inst],
    }
    for k, v in rows.items():
        by_freq[freq][k].append(v)
        overall[k].append(v)
    for n, (v, s, e) in fs.items():
        y = years(s, e)
        if y is not None:
            by_freq[freq]["years_per_file"].append(y)
            overall["years_per_file"].append(y)
res = {"project": project, "datasets_in_kg": len(meta), "datasets_with_files": len(files),
       "overall": {k: stats(v) for k, v in overall.items()},
       "by_frequency": {f: {k: stats(v) for k, v in d.items()} for f, d in sorted(by_freq.items(), key=lambda x: -len(x[1]["files"]))}}
json.dump(res, open(out, "w"), indent=1)
print(json.dumps(res["overall"], indent=1))
