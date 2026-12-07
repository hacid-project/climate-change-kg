"""Sample files on which to read the spatial grids of the CMIP5 models and of
the CORDEX-CMIP5 domains (see README.md in this directory).

Input: the file records of the ESGF metadata harvest
(harvest_<date>_<project>_<index>_files.jsonl.gz). Output (stdout): JSON,
{"cmip5": {<model>: [<OPeNDAP URL>, ...]}, "cordex": {"<domain> <institute>
<rcm_name>": [...]}}, up to 3 URLs per data node and 4 data nodes per group.

- Only scalar fields at the centres of the cells (SCALARS: no wind or stress
  components, which some models give on a staggered grid, e.g. the 72
  latitudes of the winds of HadCM3 against the 73 of its temperatures), `tas`
  first (on any data node), then the others.
- CMIP5: the atmospheric grid of a model, on the monthly or daily atmospheric
  tables (Amon, day), or else the monthly land table (Lmon, on the atmospheric
  grid; e.g. CESM1-CAM5-1-FV2, with land files only).
- CORDEX-CMIP5: the grid of a domain as used by a regional model (by its
  institute); not the fixed fields.
- Copies of the same files outside ESGF (extra-candidates.json), tried last.

Usage: python3 candidates.py <files.jsonl.gz>... > candidates.json
"""

import collections
import gzip
import json
import os
import sys

PER_NODE, NODES = 3, 4
SCALARS = {"tas", "tasmax", "tasmin", "pr", "prc", "prsn", "psl", "ps", "huss", "hurs", "clt", "ts", "rsds",
           "rlds", "rsus", "rlus", "rsdt", "rsut", "rlut", "hfls", "hfss", "evspsbl", "mrso", "mrros", "mrro",
           "snw", "snc", "mrfso", "lai"}


def opendap(record):
    for url in record.get("url") or []:
        url, _, service = url.rpartition("|")
        url = url.rpartition("|")[0]
        if service == "OPENDAP":
            return url[: -len(".html")] if url.endswith(".html") else url
    return None


def main(paths):
    # group -> node -> [(priority, url)]
    found = {"cmip5": collections.defaultdict(lambda: collections.defaultdict(list)),
             "cordex": collections.defaultdict(lambda: collections.defaultdict(list))}
    for path in paths:
        project = "cordex" if "cordex" in path else "cmip5"
        with gzip.open(path, "rt") as lines:
            for line in lines:
                record = json.loads(line)
                if record.get("retracted"):
                    continue
                parts = record["instance_id"].split(".")
                # (the ids of the CMIP5 files have no variable: from the record, or the file name)
                variable = (record.get("variable") or [record["title"].split("_")[0]])[0]
                if project == "cmip5":
                    # cmip5.output1.<inst>.<model>.<exp>.<freq>.<realm>.<table>.<ens>.<version>.<file>
                    model, table = parts[3], parts[7]
                    if table not in ("Amon", "day", "Lmon"):
                        continue
                    group = model
                else:
                    # cordex.output.<domain>.<inst>.<driving>.<exp>.<ens>.<rcm>.<rcm_version>.<freq>.<var>...
                    domain, institute, rcm, frequency = parts[2], parts[3], parts[7], parts[9]
                    if frequency == "fx":
                        continue
                    group = f"{domain} {institute} {rcm}"
                if variable not in SCALARS:
                    continue
                url = opendap(record)
                if url is None:
                    continue
                node = record["data_node"]
                bucket = found[project][group]
                if node not in bucket and len(bucket) >= NODES:
                    continue
                entries = bucket[node]
                priority = (0 if variable == "tas" else 1) + (2 if project == "cmip5" and table == "Lmon" else 0)
                if len(entries) < PER_NODE or any(p > priority for p, _ in entries):
                    entries.append((priority, url))
                    entries.sort(key=lambda e: e[0])
                    del entries[PER_NODE:]
    result = {}
    for project, groups in found.items():
        result[project] = {}
        for group in sorted(groups):
            nodes = groups[group]
            # by priority (tas first), one URL of each node in turn, so that a
            # node down is not tried three times first
            ranked = [(p, rank, u) for node in sorted(nodes) for rank, (p, u) in enumerate(nodes[node])]
            urls = [u for _, _, u in sorted(ranked, key=lambda e: (e[0], e[1]))]
            result[project][group] = urls
    # copies outside ESGF (extra-candidates.json, in this directory), tried last
    extra_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "extra-candidates.json")
    if os.path.exists(extra_path):
        extra = json.load(open(extra_path))
        for project in ("cmip5", "cordex"):
            for group, urls in extra.get(project, {}).items():
                result[project].setdefault(group, []).extend(u for u in urls if u not in result[project][group])
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(sys.argv[1:])
