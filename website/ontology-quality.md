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
structural metrics. Versions: VDS 2.5.0 (checked on 22 December 2026), CliSO
3.1.1 (checked as 3.1.0 on 11 December 2026: 3.1.1 only drops its two SKOS mappings to SOSA, which were annotations,
states its provenance with `dcterms:replaces`, drops the DCAT keywords and theme of its header and gives its DOI) and DnS Workflows 1.1.0 (checked as 1.0.2 on 2 December 2026: 1.1.0
states its provenance with `dcterms:replaces`, fixes two typos, gives its DOI, and adds an alignment module with P-Plan,
not loaded by the knowledge graph), those used by the knowledge graph. VDS 2.2.0, CliSO 3.0.2 and DnS
Workflows 1.0.2 fixed the minor pitfalls that the same check found in the previous versions (VDS 2.0.1, CliSO 3.0.1, DnS
Workflows 1.0.1); CliSO 3.1.0 adds 36 terms, which raise no pitfall.

## Structural metrics

Computed with the OWL API (3.4.3) on the axioms of each module, without its imports.

| Module | Classes | Object properties | Datatype properties | Axioms | Logical axioms | Annotation assertions | DUL terms used | DL expressivity (module) | DL expressivity (with imports) |
|:--|--:|--:|--:|--:|--:|--:|--:|:--|:--|
| VDS 2.5.0 | 52 | 95 | 13 | 1,154 | 472 | 511 | 20 | SRIQ(D) | SRIQ(D) |
| CliSO 3.1.1 | 54 | 62 | 1 | 770 | 293 | 351 | 18 | ALCHI(D) | SRIQ(D) |
| DnS Workflows 1.1.0 | 6 | 12 | 0 | 148 | 47 | 74 | 7 | ALHI | SRIQ(D) |

CliSO also uses seven terms of VDS (datasets, variables and data-generating processes, with their inputs and outputs).
DUL (3.34, the version loaded in the knowledge graph) adds 605 logical axioms to the imports closure of each module. The alignment module of VDS
([`https://w3id.org/vds/alignments`](https://w3id.org/vds/alignments), 2.5.0), also loaded in the knowledge graph, has
32 axioms, of which 16 logical: 8 sub-class, 3 equivalent classes, 3 object and 1 datatype sub-property, and 1
property chain (DL expressivity ALR(D), SRIQ(D) with its imports, VDS, DUL and PROV-O). Its 3 SKOS mappings are
annotation assertions: as is established practice for mappings between ontologies, it declares the SKOS mapping
properties as annotation properties and does not import SKOS. It imports PROV-O, and declares the terms of the other
vocabularies (GeoSPARQL, OWL-Time, DCAT, RDF Data Cube, QUDT, SOSA), which are not in OWL 2 DL, rather than importing
them. Merged with SKOS (the subset that the W3C publishes for OWL DL), as in the knowledge graph, and with each
property declared both as an annotation and an object property read as the latter (the SKOS mapping properties, and
`prov:wasRevisionOf` and `prov:specializationOf`, which PROV-O itself declares both ways), it is in OWL 2 DL and
consistent. The headers of the three modules give their DOIs (`bibo:doi`, declared as an annotation property in each,
as is common practice: one axiom each in the counts above; the checks read it as the datatype property BIBO defines).

| Logical axioms by type | VDS | CliSO | DnS Workflows |
|:--|--:|--:|--:|
| Sub-class | 73 | 73 | 7 |
| Equivalent classes | 8 | 0 | 0 |
| Disjoint classes | 7 | 1 | 0 |
| Disjoint unions | 4 | 0 | 0 |
| Sub-property (object) | 113 | 62 | 12 |
| Sub-property (datatype) | 5 | 0 | 0 |
| Property chain | 3 | 0 | 0 |
| Inverse properties | 46 | 31 | 6 |
| Domain (object / datatype) | 95 / 13 | 62 / 1 | 11 / 0 |
| Range (object / datatype) | 95 / 5 | 62 / 1 | 11 / 0 |
| Functional, symmetric, transitive | 1, 3, 1 | 0 | 0 |

## Modelling pitfalls (OOPS!)

OOPS! was run on each module with DUL imported (for CliSO, with VDS merged into the submitted file, as OOPS! does not
load the import of VDS). It reported **no
critical pitfall on the terms of the modules**. Most of the reported pitfalls concern DUL, which is reused unchanged.
OOPS! loads DUL from the web: for VDS 2.5.0, version 4.4, published on 21 December 2026, and for CliSO and DnS
Workflows, checked before, version 3.34. The only critical pitfall, P05 (wrong inverse relationships), is on a property
of DUL 4.4 that is not in 3.34 (`dul:isEntityIncludedIn`, declared as the inverse of itself), and that no module uses;
VDS 2.4.0, checked again on the same day, gives it too. The three modules and the alignment module are in OWL 2 DL and
consistent with either version of DUL. Those that concern the terms of
the modules:

| Pitfall | Importance | Terms | Assessment |
|:--|:--|:--|:--|
| P11 Missing domain or range | Important | VDS: the eight datatype properties of the values of resolutions, window lengths, periods, offsets, points, regions and durations (`vds:hasResolutionValue`, `vds:hasWindowLengthValue`, ..., `vds:hasDurationValue`); DnS Workflows: `dnswf:hasExpectedType` and its inverse | Deliberate: the datatype properties take numbers or durations (`xsd:duration` is outside the OWL 2 datatype map); an expected type is a class or a datatype |
| P24 Recursive definitions | Important | VDS: `vds:Variable`, `vds:FiniteVariable`, `vds:DeterministicVariable` | Not a recursive definition: each states that the parts of such a variable are of the same kind (a universal restriction on `dul:hasPart`) |
| P30 Equivalent classes not declared | Important | CliSO: `cliso:Projection` (with `dul:Project`), `cliso:Aggregation` (with `dul:Collection`); DnS Workflows: `dnswf:Operation` (with `dul:Process`) | False positives due to similar names |
| Suggestion: symmetric or transitive properties | - | VDS: `vds:hasSubDimensionalSpace`, `vds:basedOnDimensionalSpace`; CliSO: `cliso:causesPhenomenaOfType` (and their inverses) | Under consideration |

Fixed in VDS 2.2.0, CliSO 3.0.2 and DnS Workflows 1.0.2, after the check of the previous versions: the missing inverses
of `cliso:hasImpact`, `cliso:assertsVulnerabilityToImpactType` and `dnswf:hasOutput` (P13), the label of `vds:Region`,
which was the same as that of `dul:Region` (P32), and the ranges (domains, for the inverses) of 12 object properties of
VDS, which they inherited from `dul:hasRegion` (P11).

The alignment module of VDS 2.5.0 was checked too (22 December 2026, with VDS merged into the submitted file, and its
imports of DUL and PROV-O kept). OOPS! reports two critical pitfalls. P31 (wrong equivalent classes), on
`vds:UnitOfMeasure` ≡ `qudt:Unit` and `vds:TemporalInterval` ≡ `time:Interval`. It is assessed as a false positive:
the two equivalences were stated after checking the definitions (every QUDT unit is a scale of values; an OWL-Time
interval need not be positioned on the time line) and the axioms of the other vocabularies with HermiT, and the
detection appears to rest on the names (`vds:Instant` ≡ `time:Instant` is not reported). P19 (multiple domains or
ranges) is on `prov:hadActivity` and `prov:hadRole`, as PROV-O defines them; the module states nothing on them. Its
other pitfalls concern the terms of the vocabularies that the module declares without their annotations, domains or
ranges (P04, P08, P11, P13), terms of PROV-O, and P30 on `prov:Activity` and `dul:Action` (not equivalent: a DUL
action has an agent executing a task) and on `prov:End` and `dul:Goal`.

The full responses of OOPS! are available for [VDS](assets/ontology-quality/oops-vds.xml),
[its alignment module](assets/ontology-quality/oops-vds-alignments.xml), [CliSO](assets/ontology-quality/oops-cliso.xml)
and [DnS Workflows](assets/ontology-quality/oops-dnswf.xml).
