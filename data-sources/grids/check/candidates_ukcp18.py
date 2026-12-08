"""Sample files on which to read the spatial grids of UKCP18 (see README.md in
this directory, "UKCP18").

Input: the metadata of the UKCP18 files (data-sources/ukcp18/data/
ceda_ukcp18_metadata.jsonl). Output (stdout): JSON, {"ukcp18": {"<collection>
<domain> <resolution>": [<OPeNDAP URL>, ...]}}, for every group on a spatial
grid (not the regional splits country, region and river, nor the circulation
indices of land-indices, which are on none): up to 3 files of different
variables, their paths found in the CEDA archive by walking its directory
listing (https://dap.ceda.ac.uk/badc/ukcp18/data/), from the collection, the
domain and the resolution down to the folders whose names are among the
values of the record and the parts of the file name (scenario, member,
variable, frequency, version, ...), or else to "latest/" (a version of the
record no longer in the archive: the file of the latest version is read).

The archive gives the files to registered users only: the requests carry
"Authorization: Bearer $CEDA_TOKEN" if that variable is set (a CEDA access
token, https://help.ceda.ac.uk/article/5100-archive-access-tokens), or
else rely on a proxy that adds it.

Usage: python3 candidates_ukcp18.py ceda_ukcp18_metadata.jsonl > candidates-ukcp18.json
"""

import collections
import json
import os
import re
import sys
import urllib.request

ARCHIVE = "https://dap.ceda.ac.uk/badc/ukcp18/data/"
OPENDAP = "https://dap.ceda.ac.uk/thredds/dodsC/badc/ukcp18/data/"
# the folder of a collection in the archive, when not its name
FOLDERS = {"EuroCORDEX": "land-eurocordex"}
NOT_GRIDS = {"country", "region", "river", None}
PER_GROUP = 3
TIMEOUT = 60


def get(url):
    request = urllib.request.Request(url)
    if os.environ.get("CEDA_TOKEN"):
        request.add_header("Authorization", "Bearer " + os.environ["CEDA_TOKEN"])
    with urllib.request.urlopen(request, timeout=TIMEOUT) as response:
        return response.read().decode("utf-8", "replace")


def listing(path, cache={}):
    if path not in cache:
        cache[path] = re.findall(r'href="([^"?/][^"]*)"', get(ARCHIVE + path))
    return cache[path]


def find(path, name, tokens, depth=0):
    """The path of the file `name` under `path`, through the folders named by `tokens`"""
    entries = listing(path)
    if name in entries:
        return path + name
    if depth > 8:
        return None
    # the folders named by the record; then "latest/", where the version of the record is no longer in the archive
    # (e.g. land-gcm global 60km: v20200110 in the metadata, v20200302 in the archive, 2026-12-08)
    matching = [e for e in entries if e.endswith("/") and e[:-1] in tokens]
    for entry in matching or [e for e in entries if e == "latest/"]:
        found = find(path + entry, name, tokens, depth + 1)
        if found:
            return found
    return None


def main(metadata_path):
    groups = collections.defaultdict(list)
    with open(metadata_path) as lines:
        for line in lines:
            record = json.loads(line)
            if record.get("resolution") in NOT_GRIDS or record.get("collection") == "land-indices":
                continue
            group = f"{record['collection']} {record['domain']} {record['resolution']}"
            sample = groups[group]
            if len(sample) < PER_GROUP and all(r["variable"] != record["variable"] for r in sample):
                sample.append(record)
    result = {}
    for group, records in sorted(groups.items()):
        urls = []
        for record in records:
            tokens = {str(v) for v in record.values() if isinstance(v, (str, int))}
            tokens |= set(record["id"][: -len(".nc")].split("_"))
            start = f"{FOLDERS.get(record['collection'], record['collection'])}/{record['domain']}/{record['resolution']}/"
            try:
                path = find(start, record["id"], tokens)
            except Exception as error:  # noqa: BLE001 (a folder that does not answer: the next file)
                print(group, record["id"], type(error).__name__, error, file=sys.stderr)
                continue
            if path:
                urls.append(OPENDAP + path)
            else:
                print(group, record["id"], "not found in the archive", file=sys.stderr)
        result[group] = urls
        print(group, len(urls), "files", file=sys.stderr, flush=True)
    json.dump({"ukcp18": result}, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
