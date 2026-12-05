"""Evaluation of the file records (data-sources/esgf-harvest/DECISIONS.md, Files).
Profile the file records of the ESGF harvest restricted to the dataset
versions mapped in the KG: files, copies, URLs, checksums, string sizes; and
the common URL prefix structure. Usage: python3 -I files_eval.py <harvest dir> <records dir> <project> <out.json>,
with the files of the Zenodo record in <harvest dir> and the records written by
workflow/scripts/esgf_harvest_records.py in <records dir> (data-sources/cmip5/data,
data-sources/cordex-cmip5/data)."""
import gzip, json, sys, glob, os, collections
D, prep, project, out = sys.argv[1:5]
chosen = {}  # instance_id -> master_id
for p in glob.glob(os.path.join(prep, "*.json")):
    if p.endswith("summary.json"): continue
    for d in json.load(open(p))["response"]["docs"]:
        chosen[d["_esgf"]["instance_id"]] = {c["data_node"] for c in d["_esgf"]["copies"]}
files = {}   # file instance_id -> {size, checksum, tracking}
copies = set()   # (file instance, data node)
datasets_with_files = set()
dataset_copies_with_files = set()
urls = collections.Counter()
url_bytes = collections.Counter()
prefix_ok = collections.Counter()
checksum_types = collections.Counter()
recs = 0; recs_all = 0
name_bytes = 0
for path in sorted(glob.glob(os.path.join(D, f"harvest_*_{project}_*_files.jsonl.gz"))):
    with gzip.open(path, "rt") as f:
        for line in f:
            recs_all += 1
            r = json.loads(line)
            inst = r["dataset_id"].split("|")[0]
            if inst not in chosen: continue
            recs += 1
            fi = r["instance_id"]; node = r["data_node"]
            datasets_with_files.add(inst)
            dataset_copies_with_files.add((inst, node))
            if fi not in files:
                files[fi] = (r.get("size"), (r.get("checksum") or [None])[0], (r.get("tracking_id") or [None])[0])
                name_bytes += len(r["title"])
                checksum_types[(r.get("checksum_type") or ["none"])[0]] += 1
            if (fi, node) in copies: continue
            copies.add((fi, node))
            for u in r.get("url") or []:
                url, mime, service = u.split("|")
                urls[service] += 1
                url_bytes[service] += len(url)
                if service == "HTTPServer":
                    prefix_ok["ends_with_title"] += url.endswith("/" + r["title"])
                    prefix_ok["http"] += 1
res = {
    "project": project,
    "file_records_all_harvests": recs_all,
    "file_records_of_kg_versions": recs,
    "kg_dataset_versions": len(chosen),
    "kg_dataset_copies": sum(len(v) for v in chosen.values()),
    "kg_versions_with_files": len(datasets_with_files),
    "kg_copies_with_files": len(dataset_copies_with_files),
    "files": len(files),
    "file_copies": len(copies),
    "files_with_checksum": sum(1 for v in files.values() if v[1]),
    "files_with_tracking_id": sum(1 for v in files.values() if v[2]),
    "files_with_size": sum(1 for v in files.values() if v[0] is not None),
    "total_size_bytes": sum(v[0] or 0 for v in files.values()),
    "checksum_types": dict(checksum_types),
    "urls_by_service": dict(urls),
    "url_bytes_by_service": dict(url_bytes),
    "file_name_bytes": name_bytes,
    "http_url_ends_with_file_name": dict(prefix_ok),
}
json.dump(res, open(out, "w"), indent=1)
print(json.dumps(res, indent=1))
