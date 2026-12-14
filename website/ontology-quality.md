---
title: Ontology Quality
layout: page
nav_order: 8
---
# Ontology Quality

The ontology network of the Climate Change Knowledge Graph has three modules, all built on DOLCE+DnS Ultralite (DUL):
[VDS](https://w3id.org/vds) (Variables and Dimensional Spaces), [CliSO](https://w3id.org/cliso) (Climate Services
Ontology) and [DnS Workflows](https://w3id.org/dnswf). Besides the [competency questions](competency-questions), each
answered by SPARQL queries on the knowledge graph, and the consistency checks with HermiT described in the paper, the
modules were checked for common modelling pitfalls with [OOPS!](https://oops.linkeddata.es/), and are described here by
structural metrics. Versions: VDS 2.3.1 (whose axioms are those of 2.2.0, checked on 3 December 2026), CliSO 3.1.1
(checked as 3.1.0 on 11 December 2026: 3.1.1 only imports SKOS, in place of declaring two of its terms) and DnS
Workflows 1.0.2 (checked on 2 December 2026), those used by the knowledge graph. VDS 2.2.0, CliSO 3.0.2 and DnS
Workflows 1.0.2 fixed the minor pitfalls that the same check found in the previous versions (VDS 2.0.1, CliSO 3.0.1, DnS
Workflows 1.0.1); CliSO 3.1.0 adds 36 terms, which raise no pitfall.

## Structural metrics

Computed with the OWL API (3.4.3) on the axioms of each module, without its imports.

| Module | Classes | Object properties | Datatype properties | Axioms | Logical axioms | Annotation assertions | DUL terms used | DL expressivity (module) | DL expressivity (with imports) |
|:--|--:|--:|--:|--:|--:|--:|--:|:--|:--|
| VDS 2.3.1 | 50 | 93 | 11 | 1,116 | 456 | 493 | 20 | SRIQ(D) | SRIQ(D) |
| CliSO 3.1.1 | 54 | 62 | 1 | 775 | 295 | 351 | 18 | ALCHI(D) | SRIQ(D) |
| DnS Workflows 1.0.2 | 6 | 12 | 0 | 147 | 47 | 74 | 7 | ALHI | SRIQ(D) |

CliSO also uses seven terms of VDS (datasets, variables and data-generating processes, with their inputs and outputs).
DUL adds 605 logical axioms to the imports closure of each module, and SKOS, which CliSO imports (the subset that the
W3C publishes for OWL DL), 41 to that of CliSO; CliSO maps two of its classes to SOSA with SKOS mapping relations,
which are object property assertions on the classes punned as individuals.

| Logical axioms by type | VDS | CliSO | DnS Workflows |
|:--|--:|--:|--:|
| Sub-class | 73 | 73 | 7 |
| Equivalent classes | 7 | 0 | 0 |
| Disjoint classes | 6 | 1 | 0 |
| Sub-property (object) | 111 | 62 | 12 |
| Sub-property (datatype) | 4 | 0 | 0 |
| Property chain | 3 | 0 | 0 |
| Inverse properties | 45 | 31 | 6 |
| Domain (object / datatype) | 93 / 11 | 62 / 1 | 11 / 0 |
| Range (object / datatype) | 93 / 5 | 62 / 1 | 11 / 0 |
| Functional, symmetric, transitive | 1, 3, 1 | 0 | 0 |
| Object property assertions | 0 | 2 | 0 |

## Modelling pitfalls (OOPS!)

OOPS! was run on each module with DUL imported (for CliSO, with VDS merged into the submitted file, as OOPS! does not
load the import of VDS; for VDS, on 2.2.0, whose axioms 2.3.0 keeps). It reported **no
critical pitfall**. Most of the reported pitfalls concern DUL, which is reused unchanged. Those that concern the terms of
the modules:

| Pitfall | Importance | Terms | Assessment |
|:--|:--|:--|:--|
| P11 Missing domain or range | Important | VDS: the six datatype properties of the values of resolutions, periods, offsets, points and regions (`vds:hasResolutionValue`, ...); DnS Workflows: `dnswf:hasExpectedType` and its inverse | Deliberate: the datatype properties take numbers or durations; an expected type is a class or a datatype |
| P24 Recursive definitions | Important | VDS: `vds:Variable`, `vds:FiniteVariable`, `vds:DeterministicVariable` | Not a recursive definition: each states that the parts of such a variable are of the same kind (a universal restriction on `dul:hasPart`) |
| P30 Equivalent classes not declared | Important | CliSO: `cliso:Projection` (with `dul:Project`), `cliso:Aggregation` (with `dul:Collection`); DnS Workflows: `dnswf:Operation` (with `dul:Process`) | False positives due to similar names |
| Suggestion: symmetric or transitive properties | - | VDS: `vds:hasSubDimensionalSpace`, `vds:basedOnDimensionalSpace`; CliSO: `cliso:causesPhenomenaOfType` (and their inverses) | Under consideration |

Fixed in VDS 2.2.0, CliSO 3.0.2 and DnS Workflows 1.0.2, after the check of the previous versions: the missing inverses
of `cliso:hasImpact`, `cliso:assertsVulnerabilityToImpactType` and `dnswf:hasOutput` (P13), the label of `vds:Region`,
which was the same as that of `dul:Region` (P32), and the ranges (domains, for the inverses) of 12 object properties of
VDS, which they inherited from `dul:hasRegion` (P11).

The full responses of OOPS! are available for [VDS](assets/ontology-quality/oops-vds.xml),
[CliSO](assets/ontology-quality/oops-cliso.xml) and [DnS Workflows](assets/ontology-quality/oops-dnswf.xml).
