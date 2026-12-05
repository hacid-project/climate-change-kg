"""Evaluation of the file records (data-sources/esgf-harvest/DECISIONS.md, Files).
Write the N-Triples of a sample of file records under the candidate models
(F1: file nodes + one node per file copy with its URLs; F2: file nodes only),
to measure bytes per triple (raw and gzip). Usage:
python3 -I files_sample_rdf.py <files.jsonl.gz> <n records> <out prefix>"""
import gzip, json, sys, re
path, n, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
NS = "https://w3id.org/climate-change-kg/data/"
T = lambda s, p, o: f"<{s}> <{p}> {o} .\n"
I = lambda x: f"<{x}>"
L = lambda v, dt=None: json.dumps(str(v)) + (f"^^<{dt}>" if dt else "")
XSD = "http://www.w3.org/2001/XMLSchema#"
DCT = "http://purl.org/dc/terms/"; DCAT = "http://www.w3.org/ns/dcat#"; SPDX = "http://spdx.org/rdf/terms#"
RDF = "http://www.w3.org/1999/02/22-rdf-syntax-ns#type"; VDS = "https://w3id.org/vds/"
seen = set()
f1 = gzip.open(out + "-F1.nt.gz", "wt"); f2 = gzip.open(out + "-F2.nt.gz", "wt")
c1 = c2 = 0; raw1 = raw2 = 0
with gzip.open(path, "rt") as f:
    for k, line in enumerate(f):
        if k >= n: break
        r = json.loads(line)
        inst = r["dataset_id"].split("|")[0]
        master = inst.rsplit(".v", 1)[0] if ".v" in inst else inst
        ds = NS + "datasets/" + master
        fid = ds + "/files/" + r["title"]
        lines = []
        if fid not in seen:
            seen.add(fid)
            lines += [T(fid, RDF, I(DCAT + "Distribution")), T(ds, DCT + "hasPart", I(fid)),
                      T(fid, DCT + "title", L(r["title"])), T(fid, DCAT + "byteSize", L(r["size"], XSD + "nonNegativeInteger"))]
            if r.get("checksum"):
                b = "_:c" + str(len(seen))
                lines += [T(fid, SPDX + "checksum", b).replace(f"<{b}>", b),
                          f"{b} <{SPDX}algorithm> <{SPDX}checksumAlgorithm_{r['checksum_type'][0].lower()}> .\n",
                          f"{b} <{SPDX}checksumValue> {L(r['checksum'][0], XSD + 'hexBinary')} .\n"]
            if r.get("tracking_id"):
                lines.append(T(fid, DCT + "identifier", L(r["tracking_id"][0])))
            m = re.search(r"_(\d{4,12})-(\d{4,12})\.nc$", r["title"])
            if m:
                lines += [T(fid, DCAT + "startDate", L(m.group(1))), T(fid, DCAT + "endDate", L(m.group(2)))]
        file_lines = "".join(lines)
        copy = fid + "/" + r["data_node"]
        cl = [T(copy, RDF, I(VDS + "DataSource")), T(copy, DCT + "isPartOf", I(ds + "/copies/" + r["data_node"])),
              T(copy, VDS + "isDataSerializationOf", I(fid))]
        for u in r.get("url") or []:
            url, mime, service = u.split("|")
            if service in ("HTTPServer", "OPENDAP"):
                cl.append(T(copy, DCAT + ("downloadURL" if service == "HTTPServer" else "accessURL"), I(url)))
        f1.write(file_lines + "".join(cl)); f2.write(file_lines)
        c1 += len(lines) + len(cl); c2 += len(lines)
        raw1 += len((file_lines + "".join(cl)).encode()); raw2 += len(file_lines.encode())
f1.close(); f2.close()
import os
print(json.dumps({"records": min(n, k + 1), "files": len(seen),
    "F1": {"triples": c1, "raw_bytes": raw1, "gz_bytes": os.path.getsize(out + "-F1.nt.gz")},
    "F2": {"triples": c2, "raw_bytes": raw2, "gz_bytes": os.path.getsize(out + "-F2.nt.gz")}}, indent=1))
