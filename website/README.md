# Website of the Climate Change Knowledge Graph

Documentation for the Climate Change Knowledge Graph (CCKG), published at https://hacid-project.github.io/climate-change-kg/ (permanent address: https://w3id.org/climate-change-kg).


## Competency questions and example queries

The [Competency Questions](competency-questions.md) and [Example Queries](example-queries.md) pages are both generated from a single data file, [`_data/cqs.json`](_data/cqs.json).
Each competency question has a stable `id` (e.g., `CQ11`, rendered as the anchor `competency-questions#cq11`), a `category`, a short `title`, the `question` itself, and an optional list of `queries` that answer it.
A competency question without `queries` is shown as *not yet validated*.
Each query has an `id` (its anchor on the page of the example queries), a `title`, a `description` stating its intent, an optional `notes` with what is useful to know about the knowledge graph to read the query or its results (shown after the query, in a callout set apart from the description), and the `query` itself.
