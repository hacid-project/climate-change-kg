# IRIs, notations and labels composed of keys: decisions

The simulations, downscalings, products and experiments of the KG, their ensembles, outputs and series have IRIs,
notations and labels composed of their keys, made by one jq module, `mapping/keys.jq`, put in the library path of the
mappings that use it (`jq -L data-sources/keys/mapping`, `KEYS_MODULE` in `workflow/rules/keys.smk`): the CMIP5
experiments (`data-sources/cmip5-cvs/mapping/experiments.jq`), the CMIP5 and CORDEX-CMIP5 datasets
(`data-sources/cmip5/mapping/cmip5-datasets.jq`, `data-sources/cordex-cmip5/mapping/cordex-datasets.jq`) and the
UKCP18 datasets (`data-sources/ukcp18/mapping/simulations.jq`, `datasets.jq`). Decisions of M. Ceriani: 2026-12-07,
on the review and specification in the repository of the paper (`notes/iri-scheme-review.md`,
`notes/iri-scheme-spec.md`; action 33). Since release 4.0.0 (all these IRIs change).

## Until release 3.0.0

Each source had its own ids, with the values joined by dots and their meaning given by their position:
`simulations/cmip5.HadGEM2-ES.rcp45.r1i1p1`, `simulations/cordex.EUR-11.CNRM-CM5.rcp85.RACMO22E.v2.r1i1p1`,
`simulations/ukcp18.global.rcp85.01`, `derivations/ukcp18.prob.rcp85.gwl2.0`, `mips/cmip5/experiments/rcp45`; the
outputs had four forms (`datasets/<simulation id>.<product>`, `<process>/output`, `datasets/cmip5.<experiment>/output`,
`ukcp18/<collection>/datasets/<scenario>/output`); the labels were the ids, without language. The ids of the CORDEX-CMIP5
runs did not have the institute, so the runs of the same model by two institutes had one IRI (8 cases), and a CMIP5
run had an output per ESGF product (`output1`, `output2`), a partition of the publication, not of the data.

## Form (`keys_path`, `series_path`, `output_path`)

- **Matrix IRIs**: `https://w3id.org/climate-change-kg/data/<kind>;<key>=<value>;...`, then `/output` for the output
  and `/series;<key>=<value>;...` for a series in the output. Self-describing (each value with its key), in one order
  (below), close to the CMIP6 DRS and to its names of the facets. Each value is percent-encoded (jq `@uri`: all but
  `A-Za-z0-9-_.~`); all the values in use are made of those characters.
- **Kinds**: `simulation` (climate simulations, global and dynamical downscalings, and their ensembles),
  `downscaling` (statistical downscalings, the CORDEX-CMIP5 runs of BOM-SDM and DeepESD-EE, and their ensembles),
  `projection` (UKCP18 products of statistical transformations: rescaled CMIP5 members, EuroCORDEX members, derived,
  probabilistic, indices, and their ensembles), `experiment` (the CMIP5 experiments, the CORDEX-CMIP5 experiments on a
  domain and the set of the experiments of a domain: a CORDEX domain can hold both dynamical and statistical
  downscalings, so its experiments are neither `simulation` nor `downscaling`). The typing is as before.
- **Keys of a process**, in this order: `project` (`cmip5`, `cordex-cmip5`, `ukcp18`), `collection` (UKCP18, as in
  the ids of its files: `land-gcm`, `land-rcm`, `land-cpm`, `land-eurocordex`, `land-derived`, `land-prob`,
  `land-indices`), `domain` (CORDEX), `institution` (only on runs), `driving_source`, `driving_variant`, `source`,
  `version`, `experiment`, `gwl` (the number, `1.5`, `2`, as in `GWLs/GWL2`; the sources spell it `gwl2` and `gwl2.0`),
  `variant` (CMIP), `member` (UKCP18, its own ids `01` to `28`, and `100` and up for EuroCORDEX). Unknown keys are an
  error of the mapping. `driving_experiment` is not used (a downscaling has the experiment of its driving run in
  CORDEX-CMIP5 and UKCP18).
- **Keys of a series**, in this order: `table` (CMIP5), `variable`, `frequency`, `domain` and `grid` (UKCP18 domain and
  resolution), `return_period`, `method`, `baseline` and `period` (UKCP18 land-prob; `period` is the time slice, a
  global warming level being a key of the product). The series of the UKCP18 circulation indices (`land-indices`)
  have no `domain` and no `grid` (since 2026-12-08, Decision of M. Ceriani: see `data-sources/ukcp18/DECISIONS.md`,
  "No spatial grid for the circulation indices"); their IRIs up to release 4.1.0, with `domain=global;grid=60km`, are
  kept as deprecated resources (`owl:deprecated`, `dcterms:isReplacedBy` the new series), to drop in the next major
  release.
- **Omission means "all"**: an ensemble has the keys of its members but those that vary among them. A CMIP5 ensemble
  has no `institution` and no `variant`; the CORDEX-CMIP5 ensemble over the driving members has no `institution` and
  no `driving_variant`, the ensemble over the driving models no `driving_source` either; the UKCP18 ensembles of a
  collection have no `institution`, `source` and `member`. The ensembles group the runs across institutes, as before.
- **Other segments**: `<series>/part;experiment=<experiment>` (the parts of a UKCP18 EuroCORDEX series by period of
  its CORDEX-CMIP5 runs, `part_path`), `<output>/rescaled;domain=<domain>;grid=<grid>` (the output of a UKCP18 ensemble
  on a grid other than that of its models, `rescaled_path`; until 3.0.0 `<output>/<IRI of the grid, relative>`).
- **Not kept**: the IRIs until 3.0.0 are not redirected (the cost of keeping them as `owl:sameAs` or redirects was not
  worth it; the pages of the datasets keep their IRIs).

## Levels by project

- **CMIP5** (`cmip5_simulation_iris`): run `simulation;project=cmip5;institution=MOHC;source=HadGEM2-ES;experiment=rcp45;variant=r1i1p1`,
  ensemble without `institution` and `variant`, experiment `experiment;project=cmip5;experiment=rcp45`. The institute
  of a run is the one of its dataset ids (position 3 of the master id, e.g. `CCCma`; the facet `institute` has
  `CCCMA` in 760 records); for a run known only from another source (the driving runs of CORDEX-CMIP5, the CMIP5
  members of UKCP18), the institute of its model in the institute map of the ESGF publisher
  (`data-sources/cmip5-cvs/data/institutions-esgf.json`, models matched ignoring the case, `cmip5_model_institute`;
  an error if none). Checked on the harvest (2026-12-07): of the 155 CMIP5 runs driving CORDEX-CMIP5 runs, the 153 in
  the CMIP5 harvest have the same institute by the two ways; the other 2 (`CMCC-CM rcp45 r0i0p0`, `EC-EARTH rcp26
  r3i1p1`) are not in the CMIP5 harvest, as before. HadGEM2-ES has two institutes (MOHC and INPE; INPE ran only
  `historical` `r5i1p1`), so the institute is needed for CMIP6, not now.
- **CORDEX-CMIP5** (`cordex_simulation_iris`): run `simulation;project=cordex-cmip5;domain=EUR-11;institution=KNMI;driving_source=CNRM-CM5;driving_variant=r1i1p1;source=RACMO22E;version=v2;experiment=rcp85`
  (`downscaling` for the statistical models), the two ensembles, the experiment on the domain
  `experiment;project=cordex-cmip5;domain=EUR-11;experiment=rcp85`, the experiments of the domain
  `experiment;project=cordex-cmip5;domain=EUR-11`. The institute is that of the dataset ids (position 4), as the facet
  `institute` lists the institutes maintaining the regional models. The 8 runs that had one IRI for two institutes
  (CRCM5 v1 on NAM-22 by OURANOS and UQAM; RegCM4-7 v0 on SEA-22 by ICTP and RU-CORE) are 16 runs (checked on the
  mapping, 2026-12-07: 4,130 runs). Evaluation runs: `driving_source=ECMWF-ERAINT`, `experiment=evaluation`.
- **UKCP18** (`ukcp18/mapping/simulations.jq`): the HadGEM3-GC3.05, HadREM3-GA705 and HadREM3-RA11M runs
  `simulation;project=ukcp18;collection=land-gcm;institution=MOHC;source=HadGEM3-GC3.05;experiment=rcp85;member=01`;
  the rescaled CMIP5 members `projection;project=ukcp18;collection=land-gcm;experiment=rcp85;member=16`; the EuroCORDEX
  members `projection;project=ukcp18;collection=land-eurocordex;experiment=rcp85;member=100`; the derived and indices
  products of a member and their ensembles (`projection;project=ukcp18;collection=land-derived;gwl=2;member=01`); the
  probabilistic projections of a scenario and of a level in it
  (`projection;project=ukcp18;collection=land-prob;experiment=rcp26;gwl=1.5`); the ensembles of a collection
  (`simulation;project=ukcp18;collection=land-gcm;experiment=rcp85`, the global and EuroCORDEX ones with members of
  other sources, as before).
  - **EuroCORDEX per member**, not per dataset: one product per member (one per CORDEX-CMIP5 run pair, historical and
    the scenario) in place of one processing (or output) per (variable, member, frequency). What is done to each
    variable moves to its series: derived from the outputs of the CORDEX-CMIP5 runs (`rls`, `rss`), rescaled version
    of them (the aggregated frequencies), or made of a part per period, each a linear transformation of, or equivalent
    to, the CORDEX-CMIP5 dataset of the period (`day`, `mon`).

## Outputs (`output_path`)

`<process>/output` for every process with an output. One output per CMIP5 run, not per ESGF product: 807 of the
4,852 (run, table) pairs of the harvest have datasets in both `output1` and `output2` (e.g. CanCM4 historical r1i1p1
`day`), so the product is a partition of the publication. The product stays on the datasets (`cliso:productId`, also
on the CORDEX-CMIP5 datasets).

## Series (action 33)

A series is the part of the output of a run or product for one variable, the unit shared by the three sources. It is
identified by its place and its relation to its variable, not by its IRI: the series are the components of the outputs
of runs and products (`vds:hasOutput/dul:hasComponent`) and only they, each a specialization of one variable
(`vds:isSpecializationOfVariable`, a subproperty of `vds:holdsSpecializationOfVariable`). The datasets and files hang
below them. Ensembles keep their variables on their outputs (an ensemble series can be added later, with no change to
any IRI). Checked by `shapes/keys.ttl` (`shape:Series`).

- **CMIP5**: a series per (run, table, variable), `<run>/output/series;table=Amon;variable=tas` (variable and
  frequency alone do not identify a series: 2,497 of 102,082 (run, variable, frequency) are in several tables). The
  dataset has the series as parts (`dul:hasPart`), also both of two datasets that duplicate each other (8-part and
  9-part ids, `FIO-ESM` and `fio-esm`, two realms or two frequencies of the same data); a series split between the
  products (some years in `output1`, the others in `output2`, 2,416 series, `$split_series` in
  `cmip5/mapping/datasets.jq`) is in neither dataset whole: the datasets overlap it (`dul:overlaps`). The series has
  the grid of its run and its scenario, not a temporal grid (that of its datasets). Every dataset is also a part of
  the output of its run (`dul:isPartOf`; decision of M. Ceriani, 2026-12-07: one direct path from any dataset to its
  run, 7,683 triples), so that the records without a variable of the KG, hence without series, stay
  attached to their run (88 on the build of 2026-12-07, all listed): 66 with no variables and no files (63 replica
  records on `esgf.nci.org.au` of NCAR and NSF-DOE-NCAR models, monthly `Omon` and `OImon`, e.g.
  `cmip5.output1.NCAR.CCSM4.rcp85.mon.ocean.Omon.r4i1p1`; 3 `unsolicited` `AmonExtras` records of GFDL-ESM2M on the
  GFDL node), and 22 `fx` records of GFDL models whose one file is a `gridspec` grid description, not a variable
  (`cmip5/DECISIONS.md`). The 66 without files are kept in the KG for now, as the harvest lists them (decision of
  M. Ceriani, 2026-12-07).
  Counted on the mapping (2026-12-07): 104,836 series, 775 runs, 190 ensembles.
- **CORDEX-CMIP5**: the ESGF dataset is the series (one variable per dataset in the DRS, master ids unique with the
  institute in the run): a component of the output of its run, a specialization of the variable of its id (also the
  datasets referred to by UKCP18 but missing from the search results, `data-sources/ukcp18/DECISIONS.md`). No other
  entity (a separate series would add about 1.3 million triples for a one-to-one copy). 146,212 datasets mapped, each
  with one variable (checked 2026-12-07: the auxiliary facet variables `heightv`, `crs`, `soil_bounds`, `soil_layer` are
  not variables of the KG).
- **UKCP18**: a series per file name without its date interval (the CEDA directory),
  `<output>/series;variable=tas;frequency=day;domain=uk;grid=60km`, made of its files (`dul:hasComponent`). The series
  of a grid other than the grid of the model (`_rescale_map` in `datasets.jq`, as before for the files) is also a
  rescaled version of the output and a part of the rescaled output of the ensemble on that grid.
  `dcterms:identifier` with the CEDA path is not given (the path is **unverified**).

## Notation and labels (`keys_label`, `output_label`, `series_label`)

- **`skos:notation`**: the IRI after the namespace, a plain literal (`shapes/keys.ttl` checks it).
- **`rdfs:label`**, in English, by a template per level, from the same values: `HadGEM2-ES rcp45 r1i1p1 (CMIP5,
  MOHC)`, `HadGEM2-ES rcp45 ensemble (CMIP5)`, `rcp45 (CMIP5)`, `rcp85 on EUR-11 (CORDEX-CMIP5)`, `experiments on
  EUR-11 (CORDEX-CMIP5)`, `RACMO22E v2 on EUR-11 driven by CNRM-CM5 rcp85 r1i1p1 (CORDEX-CMIP5, KNMI)`, `land-gcm rcp85
  member 01 (UKCP18)`, `land-prob rcp26 GWL 1.5 °C (UKCP18)`; `output of <label>`; `tas Amon of <label>`, `tas day uk
  60km of <label>`.
- **CMIP5 experiments**: the description of the CMIP5 vocabulary (e.g. "1 percent per year CO2"), until 3.0.0 their
  label, is their comment (`rdfs:comment`); the generated comments of the simulations
  (`consolidation/*-comment-generation.ru`) take it from there.
- **`dcterms:identifier`**: only where the source has an id for the same entity (the ensemble member of a CMIP5 run, as
  before).
