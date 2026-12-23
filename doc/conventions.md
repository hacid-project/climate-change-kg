# Conventions of the KG: text properties and IRIs

This document records the conventions followed by the mappings for the text properties of the resources
(`rdfs:label`, `skos:notation`, `rdfs:comment`) and for their IRIs, as found in the consolidated KG, together with the
variations and the open cases left for a future review. It describes the data graphs (namespace
`https://w3id.org/climate-change-kg/data/`), not the ontologies, which are loaded as published.

## Text properties

### The rule

| Kind of value | Language | Examples |
| --- | --- | --- |
| An identifier or a standard name | none (`xsd:string`) | the id of a dataset or of a simulation, the name of a model, a CF standard name, the symbol of a unit, a code (`skos:notation`) |
| Text | English (`@en`) | the long name of a variable, the name of an organization, the description of a grid |

No other language is used. The shapes check it (`shapes/generic.ttl`): a label is without language or in English
(`shape:Resource-label`, and likewise an alternative label, `shape:Resource-altLabel`), a code (`skos:notation`) is
without language (`shape:Resource-notation`), a comment and a definition are in English (`shape:Resource-comment`,
`shape:Resource-definition`); the classes whose instances have labels of both kinds are listed, as information, by
`shape:LabelLanguage`.

### `rdfs:label`

| Resources | Label | Language | Source |
| --- | --- | --- | --- |
| Datasets (CMIP5, CORDEX-CMIP5, UKCP18) | the id of the dataset (for UKCP18 `ukcp18.<id>`, without `.nc`) | none | `cmip5-datasets.jq`, `cordex-datasets.jq`, `ukcp18/mapping/datasets.jq` |
| Simulations, downscalings, products, experiments and their ensembles (composed of keys) | from a template per level (`keys_label`): `HadGEM2-ES rcp45 r1i1p1 (CMIP5, MOHC)`, `HadGEM2-ES rcp45 ensemble (CMIP5)`, `rcp85 on EUR-11 (CORDEX-CMIP5)`, `experiments on EUR-11 (CORDEX-CMIP5)`, `RACMO22E v2 on EUR-11 driven by CNRM-CM5 rcp85 r1i1p1 (CORDEX-CMIP5, KNMI)`, `land-gcm rcp85 member 01 (UKCP18)`, `land-prob rcp26 GWL 1.5 °C (UKCP18)` | `en` | `keys/mapping/keys.jq`, used by `cmip5-cvs/mapping/experiments.jq`, `cmip5-datasets.jq`, `cordex-datasets.jq`, `ukcp18/mapping/simulations.jq` |
| Their outputs, series, series parts and rescaled outputs | `output of <label>`; `<variable> <table or frequency>[ <domain> <grid> ...] of <label>`; `<series label>, <experiment> part`; `<output label> on <domain> <grid>` | `en` | the same, `ukcp18/mapping/datasets.jq` |
| Models | their name (e.g. `HadGEM2-ES`) | none | `cmip5-datasets.jq`, `cordex-datasets.jq`, `cordex-cmip5-cvs/mapping/models.jq`, `ukcp18/mapping/models.jq` |
| Organizations | their name | `en` | `cmip5-cvs/mapping/institutions.jq`, `cordex-cmip5-cvs/mapping/models.jq` |
| CF variables | the standard name | none | `cf-standard-names/mapping/standard-names.jq` |
| MIP variables, local variables of CMIP5, CORDEX and UKCP18 | `<long name> (<name>[, <qualifier>])` | `en` | `cmor-tables/mapping/variables-jsonld.jq`, `ukcp18/mapping/ukcp18-variables.jq` |
| Climdex and MOHC indices, parameters of the indices | their name | `en` | `climdex/mapping/climdex.jq`, `mohc-cvs/mapping/indices.jq` |
| Units of measure | their UCUM code (e.g. `kg.m-2.s-1`) | none | `units/mapping/units-jsonld.jq` (the table of the canonical units) |
| Sectors, values of the schemes, hazard types, operations, methods | their name | `en` | `climdex/mapping/by_sector.jq`, `mohc-cvs/mapping/*.jq` |
| CORDEX domains and grids | `CORDEX:<id>` | none | `cordex-domains/mapping/domains.jq` |
| Dimensions, reference frames, regions, points, time intervals, other grids, quantizations | a description | `en` | `common-spacetime.ttl`, `cordex-domains/mapping/domains.jq`, `ukcp18/mapping/spatial-grids.jq`, `time.jq`, `esgf.jq` |
| Collections, scenarios | their name | `en` | `collections.ttl`, `scenarios.ttl`, the mappings of the local variables |
| Model intercomparison projects | their acronym (`CMIP5`) | none | `mips.ttl` |
| Outputs of the projects | `CMIP5 output` | `en` | `mips.ttl` |
| Global warming levels | `GWL<level>` | none | `gwls/mapping/gwls.jq` |

Classes with labels of both kinds (`shape:LabelLanguage`), each because it has resources named by an identifier and
resources with a descriptive label:

| Class | Without language | In English | Possible alignment |
| --- | --- | --- | --- |
| `vds:DeterministicVariable` | the CF variables (standard names) | the MIP and local variables (long names) | none: both follow the rule |
| `cliso:SingleProjection`, `cliso:ScenarioBasedProjection` | the ids of the ESGF datasets and of the UKCP18 files | the outputs and series (composed of keys) | none: the datasets have ids of their sources |
| `dul:Concept` | the CORDEX domains (`CORDEX:AFR`) | sectors and values of the schemes | none: both follow the rule |
| `vds:ProbabilityDensityFunction`, `vds:QuantileFunction`, `vds:Sample` | the UKCP18 probabilistic datasets (ids) | the variables they represent | none: datasets and variables share the class |

Other open cases:

- **More than one name.** A variable of the CMOR tables with a different long name in each table (e.g.
  `variables/mip/prra`) has the shortest as label and the others as `skos:altLabel`. The update
  `consolidation/unify-labels.ru` keeps, among the English labels of a resource, the one contained in all the others,
  if any.
- **No label.** The grids of the datasets (temporal grids, `<simulation>/geodetic-grid`), the specializations,
  the quantizations of time, the information roles of the operations and the datasets by grid of the UKCP18 outputs
  have no label.
- **Names of the units.** The labels of the units are their symbols as written by each source (`degC`, `°C`, `K`,
  `proportion of time`): they are not normalised across the sources.

### `skos:notation`

The code of a resource in the controlled vocabulary it comes from, without language (until release 1.2.1,
`top:acronym`; in the mappings, still the JSON field `acronym`). Codes are not unique within a concept scheme: in an
edition of the CMOR tables two variables can have the same name in different tables (CMIP5 `hfls`, in `Amon` and
`Omon`), and a UKCP18 variable shares its code with its probabilistic representations. The name of a MIP variable in
an edition of the CMOR tables, where it differs from its code, is a code typed by the datatype of the edition (e.g.
`"hus"^^<.../vocabularies/cmor-tables/cmip6/6.9.33/out-name>` for `hus19`, see
`data-sources/cmor-tables/DECISIONS.md`).

| Resources | Code | Source |
| --- | --- | --- |
| MIP and local variables | their name in the tables or in the datasets (e.g. `tas`, `tasAnom`) | `cmor-tables/mapping/variables-jsonld.jq`, `cordex-cmip5/mapping/variables.jq`, `ukcp18/mapping/ukcp18-variables.jq` |
| Climdex indices and their parameters | their short name (e.g. `TX10p`, `n`) | `climdex/mapping/climdex.jq` |
| Organizations | their id in the source (e.g. `MOHC`) | `cmip5-cvs/mapping/institutions.jq`, `cordex-cmip5-cvs/mapping/models.jq`, `cmip5-datasets.jq`, `cordex-datasets.jq` |
| Simulations, downscalings, products, experiments, their outputs and series (composed of keys) | their IRI after the namespace (e.g. `experiment;project=cmip5;experiment=rcp45`), a plain literal | `keys/mapping/keys.jq` |
| Scenarios | `RCP 4.5`, `SSP 1` | `scenarios.ttl` |

Open cases:

- The codes of the scenarios have a space (`RCP 4.5`), unlike their ids in the sources and in their IRIs
  (`RCP4.5`).
- The CF variables, the MOHC indices and the models have no code: their identifier is their label. Until release
  1.2.1 the id of the CMIP5 experiments was also in `top:componentIdentifier`, with the same value; until 3.0.0 it was
  their code (`rcp45`), and the description of a CMIP5 experiment was its label (now its comment).

### `rdfs:comment`

Always text, in English.

| Resources | Comment | Source |
| --- | --- | --- |
| CF variables | the description of the standard name | `cf-standard-names/mapping/standard-names.jq` |
| MIP and local variables | the comment of the tables | `cmor-tables/mapping/variables-jsonld.jq` |
| Climdex indices | their description | `climdex/mapping/climdex.jq` |
| Operations | their description | `mohc-cvs/mapping/operations.jq` |
| Outputs of the CMIP5 simulations | the descriptions of their datasets (e.g. "HadGEM2-ES model output prepared for CMIP5 RCP2.6") | `cmip5-datasets.jq` |
| CMIP5 and CORDEX-CMIP5 single simulations | a generated description (experiment, models, institutes, domain, member) | `consolidation/CMIP5-comment-generation.ru`, `CORDEX-comment-generation.ru` |
| Dimensions, reference frames, regions, points, time intervals, grids | a description | as for their labels |
| Collections, scenarios, projects, global warming levels | a description | the files written by hand, `gwls/mapping/gwls.jq` |

Open cases:

- **Generated comments.** The comments of the simulations are built by the consolidation from the labels of other
  resources, some without language (models) and some in English (experiments, organizations): the result is tagged as
  English as a whole.
- **Text of the sources.** The comments taken from the sources (CF descriptions, CMOR comments, ESGF descriptions)
  are tagged as English without checking their language; some are terse notes rather than sentences.
- **No comment.** Datasets, most outputs, ensembles, models (but one), organizations, units and the MOHC indices have
  no comment.
- **Other text properties.** The rule applies to them as well:

  | Property | Values | Language | Check |
  | --- | --- | --- | --- |
  | `skos:definition` | the definitions of the Climdex and MOHC indices (text) | `en` | `shape:Resource-definition` |
  | `skos:altLabel` | the aliases of the CF standard names (standard names) | none | `shape:Resource-altLabel` |
  | `skos:altLabel` | the alternative names of the methods and the other long names of the MIP variables (text) | `en` | `shape:Resource-altLabel` |
  | `dcterms:identifier` | the ensemble members of the simulations (e.g. `r1i1p1`), identifiers within their ensemble (until release 1.2.1, `top:componentIdentifier`) | none | |
  | `cliso:productId` | the product of the CMIP5 outputs (`output1`) | none | |
  | `dcterms:title` | the titles of the shared socioeconomic pathways (text) | `en` | |

  `skos:altLabel` is an annotation property, without range, so both kinds of values are allowed. Until release 1.2.1
  the KG used `top:altLabel` of the HACID top-level ontology: from release 1.1.0 (ontologies at `bfb0310`) its range
  was `rdfs:Literal`; before, with the range `xsd:string`, the values in English were reported by
  `shape:PropertyDatatype` (a warning).

## IRIs

All the resources are in the namespace `https://w3id.org/climate-change-kg/data/` (below, IRIs are relative to it), with
`/` as the only separator: there are no fragment identifiers but in the metadata of the KG (`<graph>#graph`, see
`metadata/kg.ttl`). The KG itself, as a dataset, is not in it: it is the root, `https://w3id.org/climate-change-kg`,
described by `<kg>`, the named graph of its metadata. The local names are percent-encoded by the mappings (`@uri` in jq).

### Schemes in use

| Resources | IRI | Example |
| --- | --- | --- |
| **Variables** | | |
| CF variables | `variables/cf/<standard name>` | `variables/cf/air_temperature` |
| MIP variables (current edition) | `variables/mip/<name>` | `variables/mip/tas` |
| Previous MIP variables | `variables/mip/<era>/<name>`, `variables/mip/<era>/<version>/<name>` | `variables/mip/cmip5/dms`, `variables/mip/cmip6/6.0.19/tos` |
| CMIP5 variables of a model | `variables/cmip5/<model>/<name>` | `variables/cmip5/CanESM2/orograw` |
| CORDEX variables | `variables/cordex/<name>` | `variables/cordex/ta200` |
| CORDEX variables of a model | `variables/cordex/<model>/<name>/<units>` | `variables/cordex/BOM-SDM/pr/mm` |
| UKCP18 variables | `variables/ukcp/<name>`, then `/<units>`, `/<baseline years>`, `/rp<return period>`, and `/pdf`, `/cdf`, `/sample` | `variables/ukcp/tasAnom/1981-2000/cdf` |
| Climdex indices, parameters, aggregations, sectors | `climdex/indices/<short name>`, `climdex/parameters/<id>`, `climdex/index-time-aggregations/<short name>`, `climdex/sectors/<name>` | `climdex/indices/FD` |
| MOHC indices | `<scheme>/indices/<Name in camel case>`, then `/<variant>[/<reference period>]` | `Climate-ADAPT/indices/HighSnowDays/change-absolute` |
| Units of measure | `unitsofmeasure/<UCUM code>` | `unitsofmeasure/K.m.s-1`, `unitsofmeasure/%25` |
| Physical dimensions of the units | `dimensions/physical/<QUDT dimension vector>` | `dimensions/physical/A0E0L1I0M0H0T-1D0` |
| Collections of variables | the IRI the variables are under | `variables/cordex`, `variables/cordex/<model>`, `realms/<realm>` |
| Vocabularies with versions, their eras and versions (concept schemes) | `vocabularies/<vocabulary>[/<era>]/<version>` | `vocabularies/cmor-tables`, `vocabularies/cmor-tables/cmip6/6.9.33`, `vocabularies/cf-standard-names/95` |
| Names of the variables in an edition of the CMOR tables (datatypes) | `<edition>/out-name` | `vocabularies/cmor-tables/cmip6/6.9.33/out-name` |
| **Datasets, outputs and series** | | |
| CMIP5 and CORDEX-CMIP5 datasets (a CORDEX-CMIP5 dataset is a series) | `datasets/<id>` | `datasets/cmip5.output1.MOHC.HadGEM2-ES.rcp85.mon.atmos.Amon.r1i1p1` |
| Outputs of the simulations, downscalings, products, ensembles and experiments | `<IRI of the process>/output` | `simulation;project=cmip5;institution=MOHC;source=HadGEM2-ES;experiment=rcp85;variant=r1i1p1/output` |
| Series of an output (CMIP5, UKCP18) | `<output>/series;<key>=<value>;...` (keys `table`, `variable`, `frequency`, `domain`, `grid`, `return_period`, `method`, `baseline`, `period`, in this order) | `.../output/series;table=Amon;variable=tas`, `.../output/series;variable=tas;frequency=day;domain=uk;grid=60km` |
| Parts of a UKCP18 EuroCORDEX series by period | `<series>/part;experiment=<experiment>` | `.../series;variable=tas;frequency=day;domain=uk;grid=12km/part;experiment=historical` |
| Output of a UKCP18 ensemble on another grid | `<output>/rescaled;domain=<domain>;grid=<grid>` | `simulation;project=ukcp18;collection=land-rcm;experiment=rcp85/output/rescaled;domain=uk;grid=river` |
| Outputs of the projects | `mips/<project>/output` | `mips/cmip5/output` |
| UKCP18 datasets (files) | `ukcp18/datasets/<file name>` | `ukcp18/datasets/tas_rcp85_land-rcm_uk_12km_01_mon_198012-208011.nc` |
| **Processes** | | |
| Projects | `mips/<project>` | `mips/cordex-cmip5` |
| Simulations, downscalings, products, experiments and their ensembles (composed of keys, see below) | `<kind>;<key>=<value>;...`, kinds `simulation`, `downscaling`, `projection`, `experiment` | `simulation;project=cordex-cmip5;domain=EUR-11;institution=KNMI;driving_source=CNRM-CM5;driving_variant=r1i1p1;source=RACMO22E;version=v2;experiment=rcp85`, `experiment;project=cmip5;experiment=rcp85`, `projection;project=ukcp18;collection=land-prob;experiment=rcp26;gwl=1.5` |
| **Models, agents, scenarios** | | |
| Models | `models/<name>` | `models/HadGEM2-ES` |
| Organizations, people (the creators of the KG, only in its metadata) | `organizations/<id>`, `person/<given>-<family>` | `organizations/MOHC`, `person/miguel-ceriani` |
| Scenarios | `scenarios/<family>/<id>` | `scenarios/RCP/RCP8.5` |
| Global warming levels | `GWLs/GWL<level>` | `GWLs/GWL1.5` |
| **Space and time** | | |
| Dimensions | `dimensions/<dimension>` | `dimensions/time`, `dimensions/geodetic` |
| Reference frames | `dimensions/<dimension>/reference-frames/<frame>[/<pole>]` | `dimensions/geodetic/reference-frames/rotated-WGS84/-162.0,39.25` |
| Points, regions | `<frame>/points/<lon>,<lat>`, `<frame>/regions/rectangle/<lon>,<lat>:<lon>,<lat>`, `dimensions/geodetic/all` | `dimensions/geodetic/reference-frames/WGS84/points/-162.0,39.25` |
| Time intervals | `dimensions/time/reference-frames/gregorian/regions/<start>-<end>` | `.../regions/1980-12-01T00:00:00Z-2080-12-01T00:00:00Z` |
| Time intervals with no position (only a duration) | `dimensions/time/regions/<duration>` | `dimensions/time/regions/P20Y` |
| Quantizations of time | `.../gregorian/quantizations/<type>/<durations>`: the type is `regular` (bins), `regular-periodic` (bins of a period, e.g. the months of the year), `points` (instantaneous values) or `steps` (values of both kinds, or not known which); the durations are the resolution, `window/<window length>` if it is not the resolution, the period and the in-period resolution, and the offset | `.../quantizations/regular/P1M`, `.../quantizations/points/PT6H`, `.../quantizations/regular-periodic/P10Y/window/P20Y/P1Y/P1M` |
| Temporal grids | `<time interval>/quantized/<type>/<durations>` | `.../regions/<start>-<end>/quantized/regular/P1M` |
| Specializations | `<region or grid>/specialization` | `cordex/grids/EUR-11/specialization` |
| CORDEX domains and grids | `cordex/domains/<area>`, `cordex/grids/<domain>/ds`; grids of the files of a regional model `cordex/grids/<domain>/<rcm_name>/ds`, or of one institute where the institutes of a model disagree `cordex/grids/<domain>/<rcm_name>/<institute>/ds` | `cordex/grids/EUR-11/ds`, `cordex/grids/AUS-44/WRF360J/ds`, `cordex/grids/NAM-22/CRCM5/OURANOS/ds` |
| Quantizations of the spatial grids | `dimensions/<geodetic, geodetic-long or geodetic-lat>/quantizations/regular-<angle or distance>/<degrees or metres>[/approximate]`, with resolution `value/<deg or m>/<n>` | `.../geodetic/quantizations/regular-angle/0.11`, `.../regular-distance/12200/approximate` |
| Grid of a CMIP5 simulation | `<IRI of the simulation>/geodetic-grid` | |
| UKCP18 grids | `dimensions/geodetic/reference-frames/OSGB36/grids/<n>km`, `ukcp18/grids/<name>`, `ukcp18/regional-splits/<kind>` | `ukcp18/grids/N216` |
| **Controlled vocabularies** | | |
| Hazard types | `hazard-types/<Name in camel case>` | `hazard-types/CoastalErosion` |
| Operations, their roles, methods | `wf/ops/<Name>`, `wf/ops/<Name>/associated-data`, `wf/methods/<Name>` | `wf/ops/AddCaseTitle` |
| Schemes and their values | `wf/schemes/<Scheme>[/<value>]`, `mohc/sectors[/<name>]`, `climdex/sectors[/<name>]`, `<scheme of indices>`, `climdex/indices`, `cordex/domains` | `wf/schemes/RiskRating/high` |
| **Named graphs** | `<source>[/<part>]`, the namespace itself for the common entities | `cmip5/datasets`, `cordex/cvs`, `ukcp18` |

**IRIs made of values.** The IRIs of the time intervals are made of their boundaries (`<start>-<end>`) or, with no
position, of their duration; those of the temporal grids and of the specializations on them extend them. They name
the values, not resources with an identity of their own: when the values of a dataset change (e.g. a date corrected),
its interval is another one, with another IRI, and the former IRI is not kept, nor deprecated.

### Variations and open cases

- **Top-level names.** Most resources are under a plural name for their kind (`datasets`, `models`,
  `organizations`, `scenarios`), but: `person` is singular; `GWLs` is in upper case; `unitsofmeasure` is written
  without separator while `hazard-types` has one; the schemes of the MOHC indices (`Climate-ADAPT`, `Copernicus-CCS`,
  `ETCCDI`, `UK-CRI`) are directly under the namespace; the amounts of the resolutions of the grids
  (`value/<unit>/<n>`) are the only resources under `value`; the processes composed of keys are under their kind in
  the singular, with the keys (below).
- **By kind or by source.** The CMIP5 and CORDEX-CMIP5 datasets are under their kind (`datasets/cmip5...`, with the
  source as prefix of the id), the UKCP18 files under their source (`ukcp18/datasets/...`). The same for the
  vocabularies: `climdex/...`, `mohc/sectors`, `cordex/domains` by source, `hazard-types`, `wf/...` by kind.
- **Processes, outputs and series composed of keys** (`data-sources/keys`, 2026-12): a Matrix IRI,
  `<kind>;<key>=<value>;...`, with the keys in one order for all the projects (`project`, `collection`, `domain`,
  `institution`, `driving_source`, `driving_variant`, `source`, `version`, `experiment`, `gwl`, `variant`, `member`),
  each value percent-encoded; an ensemble has the keys of its members but those that vary among them (an omitted key
  means "all"); the output is `<process>/output`, a series `<output>/series;...`. The kinds are `simulation`,
  `downscaling` (statistical, CORDEX-CMIP5 BOM-SDM and DeepESD-EE), `projection` (UKCP18 products of statistical
  transformations) and `experiment` (the CMIP5 experiments, the CORDEX-CMIP5 experiments on a domain and the
  experiments of a domain). The notation (`skos:notation`) of these resources is their IRI after the namespace, their
  label is in English from a template (e.g. "RACMO22E v2 on EUR-11 driven by CNRM-CM5 rcp85 r1i1p1 (CORDEX-CMIP5,
  KNMI)"). They replace, since 4.0.0, the ids `simulations/cmip5.<model>.<experiment>.<member>`,
  `simulations/cordex...`, `datasets/<simulation id>.<product>`, `mips/cmip5/experiments/<id>`,
  `simulations/ukcp18...`, `derivations/ukcp18...` and `ukcp18/<collection>/{datasets,processing}/...`, which are not
  kept.
- **File extension.** The UKCP18 datasets have the file name with `.nc` in the IRI (not in the label); the land-prob
  datasets of the scenario `a1b` are renamed to `sres-a1b`.
- **Local names from text.** Where there is no id in the source, the local name is made from the name: in camel case
  (`hazard-types/CoastalErosion`, `wf/ops/AddCaseTitle`, the MOHC indices), or as it is, percent-encoded
  (`climdex/sectors/Agriculture%20and%20Food%20Security`, `mohc/sectors/Marine%20Ecosystems`). Parentheses and other
  punctuation of the names are kept: encoded in the hazard types and the methods
  (`wf/methods/AiMethods%28experimental%29`), not encoded in the MOHC indices
  (`Copernicus-CCS/indices/ConsecutiveFrostDays(cfd)`, `UK-CRI/indices/12-monthRiverDrought(extreme)`).
- **Encoded separators.** The UKCP18 variables with a unit with a slash have it encoded in one segment
  (`variables/ukcp/pr/mm%2Fday`), which some servers and clients decode or reject. The units of measure have their UCUM
  code, without slashes, but with some characters encoded (`unitsofmeasure/%25`, `unitsofmeasure/10%2A-3`,
  `unitsofmeasure/%5BpH%5D`, `unitsofmeasure/%7Bpsu%7D`); up to release 2.0.0 they had the unit string of the source
  (`unitsofmeasure/m3%2Fm3`).
- **Punctuation in the local names.** Coordinates and intervals use `,` and `:` (`points/-162.0,39.25`,
  `regions/rectangle/<lon>,<lat>:<lon>,<lat>`, `regions/<start>-<end>` with the colons of the times); the pole of a
  rotated frame is a segment of coordinates (`rotated-WGS84/<lon>,<lat>`).
- **Collections and members in the same namespace.** `variables/cordex/<name>` is a variable and
  `variables/cordex/<model>` the collection of the variables of a model, whose variables are
  `variables/cordex/<model>/<name>/<units>`: a variable and a model with the same name would collide. Likewise the
  previous MIP variables, `variables/mip/<era>/<name>`, and the current ones, `variables/mip/<name>` (an era is not
  a variable name).
- **Variants of a variable.** The qualifiers of the UKCP18 variables are segments in a fixed order but of different
  kinds at the same level (`variables/ukcp/tas/degC`, units; `variables/ukcp/tasAnom/1981-2000`, baseline;
  `variables/ukcp/tasmax/rp20`, return period).
- **IRIs embedding IRIs.** The part of an output on a grid appends the relative IRI of the grid to that of the
  output (`.../output/dimensions/geodetic/reference-frames/OSGB36/grids/60km`), giving long IRIs whose inner
  segments are not resources.
- **Grids.** The grids are under the dimension and reference frame (`.../OSGB36/grids/12km`), under their source
  (`cordex/grids/<id>/ds`, `ukcp18/grids/N216`) or under a simulation (`<simulation>/geodetic-grid`); their
  quantizations, shared by the grids of every source since release 3.0.0, are all under the dimension they divide
  (`dimensions/geodetic/quantizations/regular-angle/0.11`, see `data-sources/grids/DECISIONS.md`).
- **Graphs and resources with the same IRI.** `variables` and `indices` are both a named graph and the collection it
  contains; the graph of the common entities is the namespace without the final slash; the ontologies are in the
  graphs named as themselves.
- **Fixed in this review.** `dimensions/geodetic-lat/reference-frames/WGS8`, a typo in `common-spacetime.ttl`, is now
  `.../WGS84`; the temporal grids made by the consolidation use the scheme of the mappings
  (`<time interval>/quantized/...`).
