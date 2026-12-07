"""Sample files on which to read the standard name and the units of the variables of the CMIP5 and CORDEX-CMIP5
series (see README.md in this directory, "Variables checked on the data files").

Input: the file records of the ESGF metadata harvest (harvest_<date>_<project>_<index>_files.jsonl.gz) and the
grids read before (observed-grids.json, for the data nodes that answered). Output (stdout): JSON,
{"cmip5": {"<table> <variable>": [<OPeNDAP URL>, ...]}, "cordex": {"<variable>": [...]}}, up to 2 URLs per data node
and 3 data nodes per group, the nodes that answered the reading of the grids first.

Usage: python3 variable_candidates.py observed-grids.json <files.jsonl.gz>... > variable-candidates.json
"""

import collections
import gzip
import json
import sys
import urllib.parse

PER_NODE, NODES = 2, 3


def opendap(record):
    for url in record.get("url") or []:
        url, _, service = url.rpartition("|")
        url = url.rpartition("|")[0]
        if service == "OPENDAP":
            return url[: -len(".html")] if url.endswith(".html") else url
    return None


def main(observed_path, paths):
    observed = json.load(open(observed_path))
    answered = collections.Counter(
        urllib.parse.urlparse(group["file"]).hostname
        for project in observed.values() for group in project.values() if "file" in group)
    # group -> node -> [url]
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
                # the variable of the file name (the first variable of a record can be another one, e.g.
                # lat_bounds)
                variable = record["title"].split("_")[0]
                if project == "cmip5":
                    # cmip5.output1.<inst>.<model>.<exp>.<freq>.<realm>.<table>.<ens>.<version>.<file>
                    group = f"{parts[7]} {variable}"
                else:
                    group = variable
                url = opendap(record)
                if url is None:
                    continue
                node = urllib.parse.urlparse(url).hostname
                bucket = found[project][group]
                if node not in bucket and len(bucket) >= NODES:
                    # a node that answered before replaces one that did not
                    worse = [n for n in bucket if answered[n] < answered[node]]
                    if not worse:
                        continue
                    del bucket[min(worse, key=lambda n: answered[n])]
                if len(bucket[node]) < PER_NODE:
                    bucket[node].append(url)
    result = {}
    for project, groups in found.items():
        result[project] = {}
        for group in sorted(groups):
            nodes = sorted(groups[group], key=lambda n: (-answered[n], n))
            # one URL of each node in turn, the nodes that answered first
            urls = [u for rank in range(PER_NODE) for n in nodes for u in groups[group][n][rank:rank + 1]]
            result[project][group] = urls
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
