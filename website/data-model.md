---
title: Data Model
layout: page
nav_order: 2
---

# Data Model

To favour interoperability, the knowledge graph is represented using semantic web standards, specifically using RDF a base data model and a network of ontologies to define and formalize the adopted schema.

The following ontologies are used in the graph:
- [VDS: Variables and Dimensional Spaces](https://w3id.org/vds), containing a semantically rich representation of datasets, variables, dimensional spaces;
- [CliSO: Climate Services Ontology](https://w3id.org/cliso), containing terms that are specific to the climate domain;
- [DnS Workflows](https://w3id.org/dnswf), for the operations of climate services and the information they are associated with;
- [DOLCE+DnS Ultralite](http://www.ontologydesignpatterns.org/ont/dul/DUL.owl) (DUL), the foundational ontology on which the other three are based, for broad terms such as collections, concepts, components and participants;
- [SKOS](http://www.w3.org/2004/02/skos/core), [Dublin Core](http://purl.org/dc/terms/) and [DCAT](https://www.w3.org/TR/vocab-dcat-3/) for alternative labels, definitions, codes (`skos:notation`), concept schemes and their versions (`dcat:hasVersion`, `dcat:hasCurrentVersion`) and identifiers (`dcterms:identifier`), declared and aligned to DUL by a small module of the knowledge graph, which imports SKOS (in the subset that the W3C publishes for OWL DL), [`https://w3id.org/climate-change-kg/onto/vocabularies-dul`](https://w3id.org/climate-change-kg/onto/vocabularies-dul): a concept scheme is a `dul:Description`, and `skos:inScheme` a sub-property of `dul:isConceptUsedIn`.
- the [alignment module of VDS](https://w3id.org/vds/alignments), loaded with the ontologies, which aligns VDS to standard vocabularies: geodetic regions and points are GeoSPARQL geometries, temporal intervals and instants those of OWL-Time, datasets DCAT datasets and PROV-O entities (their copies DCAT distributions), the processes that generate or use data PROV-O activities, and units of measure QUDT units; it maps variables to the measure and dimension properties of the RDF Data Cube vocabulary and to the observable properties of SOSA with SKOS mapping relations.

VDS, CliSO and DnS Workflows were first developed in the [HACID project](https://www.hacid-project.eu/), on a top-level ontology that replicated the terms of DUL. Until release 1.2.1 the knowledge graph used them under the namespaces of the project (`https://w3id.org/hacid/onto/`), as the data module, the Core Climate Services Ontology (CCSO) and part of the top-level: the old IRIs still resolve, and declare their terms equivalent to the new ones.

Each ontology is developed in its own repository ([vds](https://github.com/hacid-project/vds), [cliso](https://github.com/hacid-project/cliso), [dnswf](https://github.com/hacid-project/dnswf); DUL 3.34 is the copy kept with VDS), and each build of the knowledge graph uses them at a fixed commit (release {{ site.data.releases.current.version }}: VDS [`{{ site.data.releases.current.sources.vds_commit_short }}`]({{ site.data.releases.current.sources.vds_repo }}/tree/{{ site.data.releases.current.sources.vds_commit }}), CliSO [`{{ site.data.releases.current.sources.cliso_commit_short }}`]({{ site.data.releases.current.sources.cliso_repo }}/tree/{{ site.data.releases.current.sources.cliso_commit }}), DnS Workflows [`{{ site.data.releases.current.sources.dnswf_commit_short }}`]({{ site.data.releases.current.sources.dnswf_repo }}/tree/{{ site.data.releases.current.sources.dnswf_commit }})), loaded in the named graphs of their IRIs.

## Namespaces

| Prefix | Namespace | Used for |
|:-------|:----------|:---------|
| `vds:` | `https://w3id.org/vds/` | VDS: variables, dimensional spaces, datasets |
| `cliso:` | `https://w3id.org/cliso/` | CliSO: climate services ontology |
| `dnswf:` | `https://w3id.org/dnswf/` | DnS Workflows: operations and information roles |
| `dul:` | `http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#` | DOLCE+DnS Ultralite |
| `skos:` | `http://www.w3.org/2004/02/skos/core#` | alternative labels, definitions, concept schemes |
| `dcat:` | `http://www.w3.org/ns/dcat#` | versions of the vocabularies (CMOR tables, CF standard name table) |
| | `https://w3id.org/climate-change-kg/data/` | all the instances |
| `cf:` | `https://w3id.org/climate-change-kg/data/variables/cf/` | CF standard variables |
| `mip:` | `https://w3id.org/climate-change-kg/data/variables/mip/` | MIP variables (and, below `mip/<era>/<version>/`, previous variables) |
| `ukcp:` | `https://w3id.org/climate-change-kg/data/variables/ukcp/` | local variables of UKCP18 |
| `dataset:` | `https://w3id.org/climate-change-kg/data/datasets/` | CMIP5 and CORDEX-CMIP5 datasets (ESGF) |
| `rcp:` | `https://w3id.org/climate-change-kg/data/scenarios/RCP/` | RCP scenarios |
| `dimension:` | `https://w3id.org/climate-change-kg/data/dimensions/` | dimensional spaces (time, geodetic, ...) |

## Main patterns

### Variables

A variable (`vds:Variable`) takes values on a dimensional space (`vds:hasValuesOn`) and, if it is a dependent variable, depends on other variables (`vds:dependsOnVariable`, e.g., time and space).
Variables are organised by specialisation: a MIP variable such as `mip:tasmax` is a specialisation (`vds:isSpecializationOfVariable`) of the CF variable `cf:air_temperature` (near the surface, with the maximum as aggregation in time), and a dataset holds a specialisation of its variable (`vds:holdsSpecializationOfVariable`) restricted to its spatio-temporal coverage and granularity.
Other relations among variables are:
- `vds:derivedFromVariable`, for a variable computed from others (e.g., a climate index from the variables it is based on);
- `vds:isLinearTransformationOf`, for the same quantity in other units (e.g., a CMIP5 variable whose units changed in CMIP6, or `tas` in °C in UKCP18), and `vds:hasOppositeValueOf`, for the opposite sign;
- `vds:isEquivalentTo`, for variables with the same values (e.g., equivalent indices of different catalogues);
- `vds:isAnomalyOf`, for an anomaly with respect to a baseline period (`vds:hasBaselineRegion`), either a `vds:AbsoluteAnomaly` or a `vds:RelativeAnomaly` (a percentage change);
- `vds:isProbabilisticRepresentationOf`, for the representation of the probability distribution of a variable, as a `vds:ProbabilityDensityFunction`, a `vds:QuantileFunction` (the values at given percentiles) or a `vds:Sample`.

The variables and indices of a vocabulary published by a source are in its concept scheme (`skos:inScheme`): a version of the CF standard name table (`https://w3id.org/climate-change-kg/data/vocabularies/cf-standard-names/95`), each edition of the CMOR tables (`.../vocabularies/cmor-tables/cmip6/6.9.33`), the Climdex indices (`.../climdex/indices`), a MOHC index group (`.../ETCCDI`). A vocabulary with versions (`.../vocabularies/cmor-tables`, `.../vocabularies/cf-standard-names`) has them as versions (`dcat:hasVersion`, DCAT 3) and one current version (`dcat:hasCurrentVersion`): the MIP variables are the variables of the current edition of the CMOR tables, the previous MIP variables those of earlier editions only. Groupings made by the knowledge graph are collections (`dul:isMemberOf`): the standard variables (`.../variables`, the current CF and MIP variables) and indices (`.../indices`), the realms (`.../realms/atmos`), the local variables of a source (`.../variables/cordex`) or of a model.

### Dimensional spaces and quantisations

The values of the independent variables (time, space) are described by dimensional spaces, either continuous or discrete.
A dataset depends on a quantised version of time and space (e.g., a monthly series over a period, a grid of 0.44°), whose quantisation, with its resolution (`vds:hasResolutionValue`), is given by `vds:adoptsQuantization` (`data:hasDiscretization` in the HACID data module).
In time, a quantisation is either a binning, whose values are aggregated over bins (e.g., monthly means), or a point sampling (`vds:RegularPointSampling`), whose values are instantaneous (e.g., the 6-hourly values of CMIP5); it is only a `vds:Quantization`, with its resolution, for a dataset with values of both kinds (e.g., the 3-hourly ones of CMIP5, and the output of many simulations) or whose kind is not known. The resolution is the distance between the starts of consecutive bins, and the window length (`vds:hasWindowLengthValue`) the length of the span each bin is computed on: they are the same for a monthly series, but not for the UKCP18 climatologies, computed on overlapping periods of 20 years (`P20Y`) every 10 years (`P10Y`). A climatology by month or season also has a period (`vds:hasPeriodValue`, a year) and a resolution in it (`vds:hasInPeriodResolutionValue`).
The spatial and temporal coverage of a dataset are given by its specialisations (`vds:isSpecializedAccordingTo`), selecting a region (`vds:hasSelectedRegion`) of a dimensional space.
Climate indices have suggested quantisations (`vds:hasSuggestedQuantization`), e.g., yearly.

### Projections, simulations and ensembles

A dataset produced to project the climate is a `cliso:Projection`: a `cliso:SingleProjection`, an `cliso:EnsembleProjection` or a `cliso:ProbabilisticProjection`, referring to an emissions scenario (`cliso:ScenarioBasedProjection`) or to a global warming level.
Projections are produced by processes (`vds:hasOutput`): simulations of climate models (`cliso:ClimateSimulation`, `cliso:usesModel`) or statistical transformations of other projections (`cliso:StatisticalProjectionTransformation`, e.g., `cliso:Rescaling`, `cliso:Aggregation`).

- A single simulation (`cliso:SingleSimulation`) is identified by its model, experiment and ensemble member; its output is made of series (`dul:hasComponent`), each the part of the output for one variable (`vds:isSpecializationOfVariable`). A CORDEX-CMIP5 dataset is a series; a CMIP5 dataset is a part of the output of its run (`dul:isPartOf`) and has its series as parts (`dul:hasPart`, or `dul:overlaps` for the 2,416 series split between the products `output1` and `output2`); a UKCP18 series is made of the files of its time chunks (`dul:hasComponent`).
- The simulations, downscalings, products and experiments, their outputs and series have IRIs composed of their keys, in a fixed order (e.g. `simulation;project=cmip5;institution=MOHC;source=HadGEM2-ES;experiment=rcp45;variant=r1i1p1`, its output `.../output`, a series `.../output/series;table=Amon;variable=tas`); the part after `https://w3id.org/climate-change-kg/data/` is their notation (`skos:notation`), and their label is in English (e.g. "HadGEM2-ES rcp45 r1i1p1 (CMIP5, MOHC)"). An ensemble has the keys of its members but those that vary among them (e.g. `simulation;project=cmip5;source=HadGEM2-ES;experiment=rcp45`).
- The simulations of a model for an experiment form an ensemble (`cliso:PerturbedParameterClimateEnsembleSimulation`), and the ensembles of an experiment form a `cliso:ClimateModelIntercomparisonExperiment` (`dul:hasComponent`); the outputs of the ensembles are ensemble projections.
- A dynamical downscaling (`cliso:DynamicalDownscaling`) is a simulation of a regional or local model driven by another simulation (`cliso:isDownscalingOf`), e.g., a CORDEX-CMIP5 simulation driven by a CMIP5 simulation, or a UKCP18 local simulation driven by a regional one. A statistical downscaling (`cliso:StatisticalDownscaling`) is a statistical transformation of the output of a simulation, also linked to it by `cliso:isDownscalingOf`, e.g., the CORDEX-CMIP5 runs of the statistical models BOM-SDM and DeepESD-EE, whose model is a participant (`dul:hasParticipant`), not a `cliso:ClimateModel`.
- Climate models are global (`cliso:GlobalClimateModel`), regional (`cliso:RegionalClimateModel`) or convection-permitting (`cliso:ConvectionPermittingClimateModel`), maintained by institutions (`cliso:isMaintainedBy`).
- Emissions scenarios (`cliso:EmissionScenario`) are representative concentration pathways (`cliso:GreenhouseGasConcentrationPathway`) or shared socio-economic pathways (`cliso:SharedSocioeconomicPathway`); simulations refer to them by `cliso:refersToScenario`, and projections at a global warming level (`cliso:GlobalWarmingLevel`) by `cliso:refersToGlobalWarmingLevel`.

### Lineage of datasets

A dataset derived from others is linked to them, and to the process that derived it:
- `vds:hasInput` relates a process to the datasets (or outputs) it takes as input (e.g., a downscaling to the output of the simulation it downscales), and `vds:hasOutput` to its output;
- `vds:hasRescaledVersion` relates a dataset to its versions on another grid or regional split (e.g., the UKCP18 probabilistic projections on the 25 km grid of the UK, or the regridded CMIP5 members of the UKCP18 global ensemble);
- `vds:isLinearTransformationOf` and `vds:isEquivalentTo` relate datasets with the same values in other or the same units (e.g., the UKCP18 EuroCORDEX datasets and the CORDEX-CMIP5 datasets they come from).

### Hazards and indices

A climate hazard is a type of climate phenomenon (`cliso:HazardType`), organised in a hierarchy (`dul:specializes`), with the climate indices that are indicators of it (`cliso:hasIndicator`).

### Climate service workflow

The types of action performed to address a climate case are operations (`dnswf:Operation`) and the ways of performing them are methods (`dul:Method`), both organised in hierarchies (`dul:specializes`).
An operation can define roles (`dul:definesRole`) for the information it is associated with, with the expected type of that information (`dnswf:hasExpectedType`).

## Inference

Many relations are declared in one direction and inferred in the other (e.g., `dul:isMemberOf` and `dul:hasMember`), and classes and properties are organised in hierarchies (e.g., a `cliso:GlobalClimateSimulation` is a `cliso:ClimateSimulation`).
The [example queries](example-queries) rely on such inferences (subclasses, subproperties, inverse and equivalent properties), which the public SPARQL endpoint provides.

Some properties are also symmetric or transitive, and the endpoint infers their closure:

- the parts of a resource (`dul:hasPart`, of which `dul:hasComponent` is a subproperty, and its inverse `dul:isPartOf`) are transitive: the datasets of the outputs of the simulations of an ensemble are parts of the output of the ensemble. This is the largest closure: about 0.9 million `dul:hasPart` statements are inferred from the 0.58 million stated ones (and as many `dul:isPartOf` ones);
- `vds:isLinearTransformationOf` (and its subproperty `vds:isEquivalentTo`) is symmetric and transitive, as the inverse and the composition of linear transformations are linear transformations. Its closure relates every such variable to itself (the identity is a linear transformation; about 6,500 statements) and the variables that are linear transformations of the same one to each other (e.g. precipitation in mm/day and in mm/hour). To see only the stated links, query the named graphs of the sources;
- `dul:isSpecializedBy` and `dul:follows` (of which `cliso:isDownscalingOf` is a subproperty) are transitive, with a few hundred inferred statements.
