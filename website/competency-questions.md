---
title: Competency Questions
layout: page
nav_order: 4
---

# Competency Questions

The Climate Change Knowledge Graph and its ontology network have been designed following the [eXtreme Design (XD)](https://ceur-ws.org/Vol-516/pap21.pdf) methodology, a test-driven approach to ontology design.
Requirements are expressed as *competency questions* (CQs): questions, in natural language, that the knowledge graph is expected to answer.
The CQs below have been elicited in dialogue with climate science and climate service experts throughout the design process, and the list is extended as new requirements arise.

Each CQ is validated by one or more SPARQL queries that answer it on the actual content of the knowledge graph, listed in the [example queries](example-queries).
Successfully writing such a query shows that the ontology can represent the information required by the CQ; running it and obtaining meaningful results shows that the knowledge graph actually contains it.
CQs marked as *not yet validated* express requirements that are planned but not yet covered by the published content.

{% assign cqs = site.data.cqs.competency_questions -%}
{% assign num_validated = 0 -%}
{% for cq in cqs -%}
{% if cq.queries -%}
{% assign num_validated = num_validated | plus: 1 -%}
{% endif -%}
{% endfor -%}
Currently, {{ num_validated }} of {{ cqs.size }} CQs are validated.

{% for category in site.data.cqs.categories %}
## {{ category.title }}

| ID | Competency question | Validated by |
|:---|:--------------------|:-------------|
{% for cq in cqs -%}
{% if cq.category == category.id -%}
| <a id="{{ cq.id | downcase }}"></a>**{{ cq.id }}** | **{{ cq.title }}.** {{ cq.question }} | {% if cq.queries %}{% for query in cq.queries %}[{{ query.title }}](example-queries#{{ query.id }}){% unless forloop.last %}, {% endunless %}{% endfor %}{% else %}*not yet validated*{% endif %} |
{% endif -%}
{% endfor %}
{% endfor %}

## Competency questions by ontology module
{: #modules }

The table below lists, for each module of the [ontology network](data-model), the CQs whose SPARQL queries use its terms, and which terms they use.
A CQ often involves several modules: for instance, a query on simulations uses the CCSO terms for simulations and models and the data terms for their outputs, variables, and resolutions.
The table is generated from the queries themselves (see [`collect-cq-terms.py`](https://github.com/hacid-project/climate-change-kg/blob/main/website/collect-cq-terms.py)).
{% for module in site.data.cq_terms.modules %}

### {{ module.title }}
{: #module-{{ module.id }} }

Namespace: `{{ module.namespace }}` (prefix `{{ module.prefix }}:`).

| CQ | Terms used by its queries |
|:---|:--------------------------|
{% for cq_terms in site.data.cq_terms.competency_questions -%}
{% for m in cq_terms.modules -%}
{% if m.id == module.id -%}
{% assign cq = site.data.cqs.competency_questions | where: "id", cq_terms.id | first -%}
| [{{ cq.id }}](#{{ cq.id | downcase }}) {{ cq.title }} | {% for term in m.terms %}`{{ term }}`{% unless forloop.last %}, {% endunless %}{% endfor %} |
{% endif -%}
{% endfor -%}
{% endfor %}
{% endfor %}
