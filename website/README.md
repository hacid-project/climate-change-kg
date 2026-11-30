# Website of the Climate Change Knowledge Graph

Documentation for the Climate Change Knowledge Graph (CCKG), published at https://hacid-project.github.io/climate-change-kg/ (permanent address: https://w3id.org/climate-change-kg).


## Competency questions and example queries

The [Competency Questions](competency-questions.md) and [Example Queries](example-queries.md) pages are both generated from a single data file, [`_data/cqs.json`](_data/cqs.json).
Each competency question has a stable `id` (e.g., `CQ11`, rendered as the anchor `competency-questions#cq11`), a `category`, a short `title`, the `question` itself, and an optional list of `queries` that answer it.
A competency question without `queries` is shown as *not yet validated*.


## Ontology modules: competency questions and metrics

Two scripts generate data files from the ontology modules used by the KG, listed (with their namespaces) in [`ontology_modules.py`](ontology_modules.py).
Both read by default the ontology files fetched by the workflow (`snakemake ontologies`, into `data-sources/ontologies/`), i.e. those at the commit of `config/config.yaml`; the files can also be given as arguments, named `{module}.owl`.
Run them from the repository root after changing the queries of `_data/cqs.json`, the ontology commit, or the modules, and commit their output.

- [`collect-cq-terms.py`](collect-cq-terms.py) parses the SPARQL queries of `_data/cqs.json` and writes, for each competency question, the terms of each module they use, in [`_data/cq_terms.json`](_data/cq_terms.json); the section "Competency questions by ontology module" of [Competency Questions](competency-questions.md) shows it.
  It fails if a query uses a term that its module does not declare.

  ```bash
  python3 website/collect-cq-terms.py
  ```

- [`collect-ontology-metrics.py`](collect-ontology-metrics.py) counts the terms of each module and, with [ROBOT](http://robot.obolibrary.org/) (Java), its axioms and those of its imports closure, in [`_data/ontology_metrics.json`](_data/ontology_metrics.json), shown by [Ontology Metrics](ontology-metrics.md).
  With `--alignment`, it also counts the terms declared equivalent to DUL terms in the alignment of the top-level module (`ontologies/top-level/alignment/top-level-dul-alignment.ttl` in the repository of the ontologies).

  ```bash
  python3 website/collect-ontology-metrics.py --robot robot.jar --alignment top-level-dul-alignment.ttl
  ```

When the modules or their namespaces change, update `ontology_modules.py` and run both scripts again.
