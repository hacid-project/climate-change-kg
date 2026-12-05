"""The datasets of a project (CMIP5 or CORDEX-CMIP5) to map, from the pinned
release of the ESGF metadata harvest (Zenodo, config.yaml esgf_harvest): the
dataset records as the mappings read them (the response of an ESGF search,
{"response": {"docs": [...]}}), one per dataset, with the facts of the ledger
on the dataset in the key _esgf.

The datasets: every dataset (master_id) of the ledger with a version that was
the latest and not retracted in some harvest (the snapshots taken for the KG
included, which are the first harvests of the record): the union of the
harvests. For each dataset, one version (instance_id):
  1. the version listed as the latest, not retracted, at the last harvest, as
     an original if any;
  2. otherwise the most recent version (by version, then by last seen) that
     was the latest and not retracted when seen.
Its record: the record of the snapshot if the version is in the snapshot (so
that the datasets of the snapshots are mapped as before), otherwise a record
of an original (of the last harvest it was seen in), otherwise of a replica;
ties broken by index and data node, in alphabetical order.

The key _esgf of a record: the instance_id and version of the version, its
first and last seen dates, whether it was listed, the latest and retracted at
the last harvest, and its copies (one per data node: original or replica, last
seen, listed at the last harvest, the number of files and the size of its last
observation, the THREDDS catalogue of a record of the copy if any).

Missing facets: a CORDEX-CMIP5 record without rcm_name (in the records of the
2026-12-04 harvest only) takes it from the dataset id (component 8, after the
ensemble), as the ids follow the DRS of CORDEX.

Output (snakemake.output.data): one file (CMIP5, snakemake.params.page_size =
0) or a directory of pages of snakemake.params.page_size records
(cordex-<n>.json, CORDEX-CMIP5); and a summary (counts) as JSON.
"""

import gzip
import json
import os

ledger_path = snakemake.input.ledger
harvest_paths = list(snakemake.input.harvests)
summary_path = snakemake.input.ledger_summary
project = snakemake.params.project
page_size = snakemake.params.page_size
output = snakemake.output.data
output_summary = snakemake.output.summary

with open(summary_path) as f:
    ledger_summary = json.load(f)
last_harvest = ledger_summary["last_harvest"]
snapshot_dates = {h["date"] for h in ledger_summary["harvests"] if h.get("snapshot")}


def valid(version):
    """Seen as the latest and not retracted in some harvest."""
    return any(o["latest"] and not o["retracted"] for o in version["observations"])


def current(version):
    return version["listed_in_last_harvest"] and version["latest"] and not version["retracted"]


# --- The ledger: one version per dataset

by_master = {}
with gzip.open(ledger_path, "rt") as f:
    for line in f:
        v = json.loads(line)
        by_master.setdefault(v["master_id"], []).append(v)

chosen = {}  # instance_id -> ledger record
counts = {"masters": len(by_master), "datasets": 0, "not_valid": 0, "from_snapshot": 0}
for master, versions in by_master.items():
    candidates = [v for v in versions if valid(v)]
    if not candidates:
        counts["not_valid"] += 1
        continue
    listed = [v for v in candidates if current(v)]
    if listed:
        # an original if any, the highest version
        originals = [v for v in listed if v["original_listed_in_last_harvest"]] or listed
        version = max(originals, key=lambda v: v["version"])
    else:
        version = max(candidates, key=lambda v: (v["version"], v["last_seen"]))
    chosen[version["instance_id"]] = version
    counts["datasets"] += 1
    if snapshot_dates & set(version["seen_in"]):
        counts["from_snapshot"] += 1

# --- The records of the chosen versions


def rank(harvest_date, record):
    """Lower is better: the snapshot, then originals of the latest harvest."""
    return (
        0 if harvest_date in snapshot_dates else 1,
        1 if record.get("replica") else 0,
        -int(harvest_date.replace("-", "")),  # the latest harvest first
        record.get("index_node") or "",
        record.get("data_node") or "",
    )


best = {}  # instance_id -> (rank, record line)
thredds = {}  # (instance_id, data_node) -> THREDDS catalogue URL
for path in harvest_paths:
    # harvest_<date>_<project>_<index>_datasets.jsonl.gz
    harvest_date = os.path.basename(path).split("_")[1]
    with gzip.open(path, "rt") as f:
        for line in f:
            record = json.loads(line)
            instance = record.get("instance_id")
            if instance not in chosen:
                continue
            for url in record.get("url") or []:
                parts = url.split("|")
                if len(parts) == 3 and parts[2] == "THREDDS":
                    thredds.setdefault((instance, record.get("data_node")), parts[0])
            r = rank(harvest_date, record)
            if instance not in best or r < best[instance][0]:
                best[instance] = (r, record)

missing = [i for i in chosen if i not in best]
if missing:
    raise SystemExit(f"{len(missing)} chosen versions without a record, e.g. {missing[:3]}")


def copies(version):
    """One per data node, with the facts of its last observation."""
    result = {}
    for o in sorted(version["observations"], key=lambda o: o["harvest"]):
        result[o["data_node"]] = o
    out = []
    for copy in version["copies"]:
        node = copy["data_node"]
        o = result.get(node, {})
        out.append(
            {
                "data_node": node,
                "replica": copy["replica"],
                "first_seen": copy["first_seen"],
                "last_seen": copy["last_seen"],
                "listed": copy["last_seen"] == last_harvest,
                "number_of_files": o.get("number_of_files"),
                "size": o.get("size"),
                "thredds": thredds.get((version["instance_id"], node)),
            }
        )
    return sorted(out, key=lambda c: (c["replica"], c["data_node"]))


docs = []
filled_rcm_name = 0
for instance, version in chosen.items():
    record = dict(best[instance][1])
    if project == "cordex-cmip5" and not record.get("rcm_name"):
        record["rcm_name"] = [record["master_id"].split(".")[7]]
        filled_rcm_name += 1
    record["_esgf"] = {
        "instance_id": instance,
        "version": version["version"],
        "first_seen": version["first_seen"],
        "last_seen": version["last_seen"],
        "listed": version["listed_in_last_harvest"],
        "latest": version["latest"],
        "retracted": version["retracted"],
        "last_harvest": last_harvest,
        "copies": copies(version),
    }
    docs.append(record)
docs.sort(key=lambda d: d["master_id"])
counts["rcm_name_from_id"] = filled_rcm_name
counts["listed"] = sum(1 for d in docs if d["_esgf"]["listed"])
counts["copies"] = sum(len(d["_esgf"]["copies"]) for d in docs)
counts["copies_with_thredds"] = sum(1 for d in docs for c in d["_esgf"]["copies"] if c["thredds"])

if page_size:
    os.makedirs(output, exist_ok=True)
    for n, start in enumerate(range(0, len(docs), page_size)):
        with open(os.path.join(output, f"cordex-{n}.json"), "w") as f:
            json.dump({"response": {"docs": docs[start : start + page_size]}}, f)
else:
    os.makedirs(os.path.dirname(output) or ".", exist_ok=True)
    with open(output, "w") as f:
        json.dump({"response": {"docs": docs}}, f)

counts["last_harvest"] = last_harvest
with open(output_summary, "w") as f:
    json.dump(counts, f, indent=1)
    f.write("\n")
