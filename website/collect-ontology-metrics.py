#!/usr/bin/env python3
"""Computes structural metrics of the ontology modules of the KG.

For each module of ontology_modules.py, it counts:
- the entities the module declares in its own namespace (classes, object, datatype
  and annotation properties, individuals), with rdflib;
- the axioms of the module alone and of its imports closure, with ROBOT
  (http://robot.obolibrary.org/measure), which uses the OWL API;
- whether the imports closure is in the OWL 2 DL profile, with ROBOT;
- optionally (--alignment), how many of the module's own terms are declared
  equivalent to a term of another ontology (e.g., DOLCE UltraLite, DUL) in an
  alignment file.

Writes website/_data/ontology_metrics.json, which the page ontology-metrics.md shows.

Usage (from the repository root; needs Java and robot.jar):
    python3 website/collect-ontology-metrics.py --robot robot.jar \
        [--alignment top-level-dul-alignment.ttl] [ONTOLOGY.owl ...]

By default the ontology files are those fetched by the workflow (the rule
"ontologies", into data-sources/ontologies/), i.e. those at the commit of
config/config.yaml (ontologies.version), which is recorded in the output.
"""
import argparse
import csv
import datetime
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

import rdflib
import yaml
from rdflib import OWL, RDF, URIRef

from ontology_modules import MODULES

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "website/_data/ontology_metrics.json"

ENTITY_TYPES = {
    "classes": OWL.Class,
    "object_properties": OWL.ObjectProperty,
    "datatype_properties": OWL.DatatypeProperty,
    "annotation_properties": OWL.AnnotationProperty,
    "individuals": OWL.NamedIndividual,
}


def robot_measure(robot, catalog, path, alone):
    """Runs ROBOT measure; returns the single-valued metrics as a dict."""
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "metrics.tsv"
        cmd = ["java", "-jar", robot, "--catalog", catalog]
        if alone:
            cmd += ["remove", "--input", str(path), "--select", "imports", "measure"]
        else:
            cmd += ["measure", "--input", str(path)]
        cmd += ["--metrics", "extended", "--format", "tsv", "--output", str(out)]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
        with open(out, encoding="utf-8") as f:
            return {row["metric"]: row["metric_value"] for row in csv.DictReader(f, delimiter="\t")
                    if row["metric_type"] == "single_value"}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--robot", default=os.environ.get("ROBOT_JAR", "robot.jar"), help="path of robot.jar")
    parser.add_argument("--alignment", help="alignment file (Turtle) with owl:equivalentClass/Property axioms")
    parser.add_argument("files", nargs="*", help="ontology files, named {module id}.owl")
    args = parser.parse_args()
    files = {Path(p).stem: Path(p).resolve() for p in args.files} or \
        {p.stem: p.resolve() for p in (ROOT / "data-sources/ontologies").glob("*.owl")}
    missing = [m["id"] for m in MODULES if m["id"] not in files]
    if missing:
        sys.exit("missing ontology files for: " + ", ".join(missing))

    alignment = rdflib.Graph()
    if args.alignment:
        alignment.parse(args.alignment, format="turtle")
    aligned = {s for p in (OWL.equivalentClass, OWL.equivalentProperty) for s in alignment.subjects(p, None)}

    config = yaml.safe_load(open(ROOT / "config/config.yaml", encoding="utf-8"))["ontologies"]
    result = {
        "generated": datetime.date.today().isoformat(),
        "ontologies_repository": config["repo"],
        "ontologies_version": config["version"],
        "robot_version": subprocess.run(["java", "-jar", args.robot, "--version"], check=True,
                                         capture_output=True, text=True).stdout.strip(),
        "modules": [],
    }
    with tempfile.TemporaryDirectory() as tmp:
        catalog = Path(tmp) / "catalog-v001.xml"
        catalog.write_text(
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            '<catalog prefer="public" xmlns="urn:oasis:names:tc:entity:xmlns:xml:catalog">\n'
            + "".join(f'  <uri name="{m["namespace"].rstrip("/")}" uri="{files[m["id"]].as_uri()}"/>\n'
                      for m in MODULES)
            + "</catalog>\n", encoding="utf-8")
        for module in MODULES:
            path = files[module["id"]]
            g = rdflib.Graph().parse(path, format="xml")
            ontology = URIRef(module["namespace"].rstrip("/"))
            own = {key: sorted({s for s in g.subjects(RDF.type, t)
                                if isinstance(s, URIRef) and str(s).startswith(module["namespace"])})
                   for key, t in ENTITY_TYPES.items()}
            own_terms = set().union(*own.values())
            alone = robot_measure(args.robot, str(catalog), path, alone=True)
            closure = robot_measure(args.robot, str(catalog), path, alone=False)
            entry = {
                "id": module["id"],
                "title": module["title"],
                "namespace": module["namespace"],
                "prefix": module["prefix"],
                "version": str(g.value(ontology, OWL.versionInfo) or ""),
                "version_iri": str(g.value(ontology, OWL.versionIRI) or ""),
                "imports": sorted(str(o) for o in g.objects(ontology, OWL.imports)),
                "own_entities": {key: len(v) for key, v in own.items()},
                "own_terms": len(own_terms),
                "axioms": int(alone["axiom_count"]),
                "logical_axioms": int(alone["logical_axiom_count"]),
                "closure": {
                    "axioms": int(closure["axiom_count_incl"]),
                    "logical_axioms": int(closure["logical_axiom_count_incl"]),
                    "classes": int(closure["class_count_incl"]),
                    "object_properties": int(closure["obj_property_count_incl"]),
                    "datatype_properties": int(closure["dataproperty_count_incl"]),
                    "owl2_dl": closure["owl2_dl"] == "true",
                },
            }
            if args.alignment:
                entry["aligned_terms"] = len(own_terms & aligned)
            result["modules"].append(entry)
            print(module["id"], entry["own_entities"], "axioms", entry["axioms"], file=sys.stderr)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(f"{OUT.relative_to(ROOT)}: {len(result['modules'])} modules")


if __name__ == "__main__":
    main()
