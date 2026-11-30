#!/usr/bin/env python3
"""Lists the ontology terms used by the SPARQL queries of each competency question.

Reads the queries of website/_data/cqs.json, parses them with rdflib, and collects
the IRIs of their triple patterns and property paths that belong to an ontology
module of the KG (see ontology_modules.py). Writes website/_data/cq_terms.json, which the page
competency-questions.md uses to list, for each module, the CQs it addresses.

If the ontology files are given (by default those fetched by the workflow, in
data-sources/ontologies/), each term is also checked to be declared in its module:
the script fails on a term that is not, which catches stale terms in the queries.

Usage (from the repository root):
    python3 website/collect-cq-terms.py [ONTOLOGY.owl ...]

When the modules or their namespaces change (e.g., after decoupling them from HACID),
update ontology_modules.py and run the script again.
"""
import json
import sys
from pathlib import Path

import rdflib
from rdflib import OWL, RDF, URIRef
from rdflib.paths import Path as RDFPath
from rdflib.plugins.sparql.parser import parseQuery
from rdflib.plugins.sparql.parserutils import CompValue
from rdflib.plugins.sparql.algebra import translateQuery

from ontology_modules import MODULES

ROOT = Path(__file__).resolve().parent.parent
CQS = ROOT / "website/_data/cqs.json"
OUT = ROOT / "website/_data/cq_terms.json"

DECLARATION_TYPES = {OWL.Class, OWL.ObjectProperty, OWL.DatatypeProperty, OWL.AnnotationProperty,
                     RDF.Property, OWL.NamedIndividual, rdflib.RDFS.Class}


def iris(node, acc):
    """Collects the IRIs found anywhere in a SPARQL algebra expression."""
    if isinstance(node, URIRef):
        acc.add(node)
    elif isinstance(node, RDFPath):
        for attr in ("args", "path", "arg"):
            if hasattr(node, attr):
                iris(getattr(node, attr), acc)
    elif isinstance(node, (CompValue, dict)):
        for value in node.values():
            iris(value, acc)
    elif isinstance(node, (list, tuple, set, frozenset)):
        for value in node:
            iris(value, acc)


def module_of(iri):
    for module in MODULES:
        if str(iri).startswith(module["namespace"]):
            return module
    return None


def declared_terms(paths):
    declared = set()
    for path in paths:
        g = rdflib.Graph().parse(path, format="xml")
        for s, o in g.subject_objects(RDF.type):
            if o in DECLARATION_TYPES and isinstance(s, URIRef):
                declared.add(s)
    return declared


def main():
    files = [Path(p) for p in sys.argv[1:]] or sorted((ROOT / "data-sources/ontologies").glob("*.owl"))
    declared = declared_terms(files) if files else None
    cqs = json.load(open(CQS, encoding="utf-8"))
    result = {"modules": [{k: m[k] for k in ("id", "title", "namespace", "prefix")} for m in MODULES],
              "competency_questions": []}
    errors = []
    for cq in cqs["competency_questions"]:
        used = set()
        for query in cq.get("queries") or []:
            iris(translateQuery(parseQuery(query["query"])).algebra, used)
        terms = {}
        for iri in sorted(used):
            module = module_of(iri)
            if module is None:
                continue
            if declared is not None and iri not in declared:
                errors.append(f"{cq['id']}: {iri} is not declared in the ontology files")
            terms.setdefault(module["id"], []).append(module["prefix"] + ":" + str(iri)[len(module["namespace"]):])
        result["competency_questions"].append({
            "id": cq["id"],
            "modules": [{"id": m["id"], "terms": terms[m["id"]]} for m in MODULES if m["id"] in terms],
        })
    if errors:
        sys.exit("\n".join(errors))
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(f"{OUT.relative_to(ROOT)}: {len(result['competency_questions'])} CQs"
          + ("" if declared is not None else " (terms not checked against the ontologies)"))


if __name__ == "__main__":
    main()
