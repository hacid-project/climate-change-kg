"""The ontology modules of the KG, shared by collect-cq-terms.py and collect-ontology-metrics.py.

Each module has an id (also the name of its file, {id}.owl, as fetched by the
workflow into data-sources/ontologies/), a title, its namespace and its prefix.
The IRI of each ontology is its namespace without the final slash.
When the modules or their namespaces change, update this list and run both
scripts again.
"""
MODULES = [
    {"id": "top-level", "title": "Top-level", "namespace": "https://w3id.org/hacid/onto/top-level/", "prefix": "top"},
    {"id": "data", "title": "Data: variables, dimensional spaces, and datasets", "namespace": "https://w3id.org/hacid/onto/data/", "prefix": "data"},
    {"id": "ccso", "title": "CCSO: Core Climate Services Ontology", "namespace": "https://w3id.org/hacid/onto/ccso/", "prefix": "ccso"},
]
