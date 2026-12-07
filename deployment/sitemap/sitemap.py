"""Write the sitemap of the pages of the entities of the KG, for search engines (see deployment/README.md, "Sitemap").

Asks the SPARQL endpoint of knowledge-graph-serve for the entities of sitemap.rq and for the date of the last change of
the KG (dct:modified of https://w3id.org/climate-change-kg), and writes in the output folder a sitemap index,
sitemap.xml, and its parts, sitemap-<n>.xml.gz, of at most 50,000 URLs each (the limit of the sitemap protocol). The URL
of the page of an entity https://w3id.org/climate-change-kg/data/<path> is <base>/id/<path>, where w3id.org redirects
it. Does nothing if the sitemap of the same date of the KG is already there (unless --force); the files are written
under temporary names and renamed at the end, so that the folder is never half written.

Usage: python3 sitemap.py --endpoint http://127.0.0.1:8081/sparql --out /srv/kgserve/sitemap
       [--base https://keng.istc.cnr.it/climate-change-kg] [--query sitemap.rq] [--force]
"""

import argparse
import csv
import datetime
import glob
import gzip
import io
import os
import re
import sys
import urllib.parse
import urllib.request
from xml.sax.saxutils import escape

DATA = "https://w3id.org/climate-change-kg/data/"
KG = "https://w3id.org/climate-change-kg"
PER_FILE = 50000
HERE = os.path.dirname(os.path.abspath(__file__))
# The characters of the IRIs kept as they are in the URLs (the Matrix IRIs: ';', '='); the others are percent-encoded
SAFE = "/;=:@!$&'()*+,-._~%"


def select(endpoint, query):
    request = urllib.request.Request(
        endpoint,
        data=urllib.parse.urlencode({"query": query}).encode(),
        headers={"Accept": "text/csv", "Content-Type": "application/x-www-form-urlencoded"},
    )
    with urllib.request.urlopen(request, timeout=1800) as response:
        rows = csv.reader(io.TextIOWrapper(response, encoding="utf-8", newline=""))
        next(rows)
        return [row[0] for row in rows if row]


# The slices of the entities queried one at a time (prefixes of the paths under DATA; "" is the rest): each slice is the
# entities with its prefix and none of the longer prefixes of the list that start with it. Each query must end before
# the timeout of the endpoint (on keng in December 2026, at most about 15 s each).
SLICES = ["", "simulation;", "simulation;project=cmip5;", "projection;", "downscaling;", "experiment;",
          "datasets/", "datasets/cmip5.", "datasets/cordex."]


def slice_filter(prefix):
    longer = [p for p in SLICES if p != prefix and p.startswith(prefix)]
    condition = " && ".join([f'STRSTARTS(STR(?entity), "{DATA}{prefix}")']
                            + [f'!STRSTARTS(STR(?entity), "{DATA}{p}")' for p in longer])
    return f"FILTER({condition})"


def entities_of(endpoint, template):
    """The entities of all the slices; each slice is checked against the count of its entities, as the endpoint
    returns what it found until its timeout as if it were the whole result"""
    result = []
    for prefix in SLICES:
        query = re.sub(r"^\s*# SLICE\s*$", "  " + slice_filter(prefix), template, count=1, flags=re.M)
        found = select(endpoint, query)
        count = select(endpoint, query.replace("SELECT DISTINCT ?entity", "SELECT (COUNT(DISTINCT ?entity) AS ?n)", 1))
        if len(set(found)) != int(count[0]):
            sys.exit(f"sitemap.py: slice {prefix!r}: {len(set(found))} entities, but {count[0]} counted (timeout of "
                     "the endpoint? make the slices smaller); the sitemap is left as it is")
        result.extend(found)
    return sorted(set(result))


def last_change(endpoint):
    values = select(endpoint, f"SELECT ?modified WHERE {{ <{KG}> <http://purl.org/dc/terms/modified> ?modified }}")
    if not values:
        sys.exit(f"sitemap.py: no dct:modified of <{KG}> on {endpoint} (is the KG loaded?)")
    # W3C datetime, as the sitemap protocol wants it (e.g. 2026-12-07T16:45:52Z)
    return max(values)


def url(base, entity):
    return f"{base}/id/{urllib.parse.quote(entity[len(DATA):], safe=SAFE)}"


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--endpoint", default="http://127.0.0.1:8081/sparql")
    parser.add_argument("--out", default="/srv/kgserve/sitemap")
    parser.add_argument("--base", default="https://keng.istc.cnr.it/climate-change-kg")
    parser.add_argument("--query", default=os.path.join(HERE, "sitemap.rq"))
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    lastmod = last_change(args.endpoint)
    stamp = os.path.join(args.out, "sitemap.lastmod")
    if not args.force and os.path.exists(stamp) and open(stamp).read().strip() == lastmod:
        print(f"sitemap.py: the sitemap of the KG of {lastmod} is already in {args.out}")
        return

    template = open(args.query).read()
    if not re.search(r"^\s*# SLICE\s*$", template, re.M):
        sys.exit(f"sitemap.py: no '# SLICE' line in {args.query}")
    entities = [e for e in entities_of(args.endpoint, template) if e.startswith(DATA)]
    if not entities:
        sys.exit("sitemap.py: no entity found, the sitemap is left as it is")
    os.makedirs(args.out, exist_ok=True)
    parts = []
    for start in range(0, len(entities), PER_FILE):
        name = f"sitemap-{len(parts) + 1}.xml.gz"
        with gzip.open(os.path.join(args.out, name + ".tmp"), "wt", encoding="utf-8") as f:
            f.write('<?xml version="1.0" encoding="UTF-8"?>\n')
            f.write('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n')
            for entity in entities[start:start + PER_FILE]:
                f.write(f"<url><loc>{escape(url(args.base, entity))}</loc><lastmod>{lastmod}</lastmod></url>\n")
            f.write("</urlset>\n")
        parts.append(name)
    with open(os.path.join(args.out, "sitemap.xml.tmp"), "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        f.write('<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n')
        for name in parts:
            f.write(f"<sitemap><loc>{escape(args.base)}/{name}</loc><lastmod>{lastmod}</lastmod></sitemap>\n")
        f.write("</sitemapindex>\n")
    for name in parts + ["sitemap.xml"]:
        os.replace(os.path.join(args.out, name + ".tmp"), os.path.join(args.out, name))
    # the parts of a former, larger sitemap
    for old in glob.glob(os.path.join(args.out, "sitemap-*.xml.gz")):
        if os.path.basename(old) not in parts:
            os.remove(old)
    with open(stamp, "w") as f:
        f.write(lastmod + "\n")
    print(f"sitemap.py: {len(entities)} URLs in {len(parts)} parts, KG of {lastmod}, written in {args.out} "
          f"({datetime.datetime.now().isoformat(timespec='seconds')})")


if __name__ == "__main__":
    main()
