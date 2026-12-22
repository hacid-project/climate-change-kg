# UKCP18: decisions on issues and inconsistencies

Decisions taken in mapping the UKCP18 datasets (the CEDA metadata,
`data/ceda_ukcp18_metadata.jsonl`) to the KG, with the place where each
one is applied. The datasets whose variable is not a variable of the KG are
extracted for review in `analysis/unmapped-variables.json.gz` (currently none).

## Source data

- The metadata is published on Zenodo
  ([10.5281/zenodo.23515656](https://doi.org/10.5281/zenodo.23515656)), in
  JSON Lines (a dataset per line), with the same content as the previous
  version, a JSON array
  ([10.5281/zenodo.23362544](https://doi.org/10.5281/zenodo.23362544)): the
  datasets are read and mapped one at a time.
- **marine-sim.** The `marine-sim` collection is not mapped: each of its
  versions has its own id structure (`mapping/datasets.jq`).
- **Ids not matching the metadata: the id wins** (`mapping/datasets.jq`). The
  components of the id (scenario, collection, domain, resolution, frequency)
  are checked against the metadata, and the datasets whose id does not match
  are listed in `logs/ukcp18/map_datasets.log`. Those datasets were not
  mapped at all (no node, and no other IRI they were merged into): 45,694
  datasets, 814 of land-cpm, land-rcm and land-derived and 44,880 of
  EuroCORDEX. All the mismatches are in the resolution or in the frequency,
  and the id is right in all of them (it is the name of the file at CEDA, and
  agrees with the dates of the file and with the other datasets of the
  collection), so the dataset is now mapped with the resolution and frequency
  of its id (logged as "taken from the id"); a mismatch in the other
  components (none currently) still excludes the dataset (logged as "not
  mapped"):
  - **Climatologies without their period** (`ann-20y`, `seas-30y`, ... in the
    id, `ann`, `seas`, ... in the metadata): all the 20 and 30 year
    climatologies of EuroCORDEX (44,880: 7,480 for each of `ann-20y`,
    `ann-30y`, `mon-20y`, `mon-30y`, `seas-20y`, `seas-30y`) and 610 of
    land-derived (112 `ann-20y`, 224 `ann-30y`, 114 `seas-20y`, 160
    `seas-30y`, e.g.
    `sfcWind_rcp26_land-derived_uk_region_07_seas-30y_198012-201011.nc`). The
    other collections, and the other climatologies of land-derived, give the
    period in the frequency of the metadata as well.
  - **Monthly datasets with frequency `day`**: 132 of land-rcm, regional
    splits (`country`, `region`, `river`) of the CMIP5 driven members 23, 25,
    27 and 29 (e.g. `clt_rcp85_land-rcm_uk_country_23_mon_198012-208011.nc`):
    their dates (one file for 1980-2080) are those of the monthly datasets,
    while the daily ones are split by decade.
  - **Regional averages with the resolution of the grid**: 72 of land-cpm,
    `wsgmax10m` on the `country` and `river` splits (36 each, e.g.
    `wsgmax10m_rcp85_land-cpm_uk_country_01_day_19801201-20001130.nc`), with
    resolution `2.2km` (the grid they are computed from) in the metadata.

  All the datasets are now in the KG under their id: 263,911 of land-cpm,
  land-rcm and land-derived (previously 263,097) and 68,255 of EuroCORDEX
  (previously 23,375).

## Wrong or missing values (`mapping/ukcp18-ids.jq`)

- **Wrong variable.** Some datasets have a wrong variable in their metadata
  (`ensemble_member` in the EuroCORDEX datasets, `var__` for `evspsblveg`,
  `air_temperature` for `tasAnom`): the variable is taken from their id
  (`fix_variable`), and the units of `ensemble_member` are dropped.
- **Missing units.** Missing units (null or `None`) are those of the other
  datasets of the same collection and variable, all with the same units: 16
  variables of EuroCORDEX (13,159 datasets). They are listed in
  `mapping/missing-units.json` (`fix_units`), so that each dataset is mapped
  on its own (previously they were taken from the whole input).
- **CF names as variable names.** Some datasets name the variable by its CF
  standard name (`air_pressure_at_sea_level`, `subsurface_runoff_flux`), while
  their ids use the CMIP names: they are `psl` and `mrrob`
  (`_variable_renames` in `mapping/ukcp18-variables.jq`).

## Variables (`mapping/ukcp18-variables.jq`, `mapping/ukcp-variables.json`)

- **Local variables, generated from `mapping/ukcp-variables.json`.** The
  local variables of the datasets (`.../variables/ukcp/`) are generated from a
  compact specification maintained by hand, as
  `data-sources/cmor-tables/mapping/mip-mapping.json` for the MIP variables,
  not from the metadata of the datasets: the same specification gives their
  mapping to the KG (`mapping/variables.jq`, `rdf/variables.jsonld`) and the
  variable of each dataset (`variable_iri`). The ids are relative to
  `.../variables/ukcp/` and the variables they refer to are MIP variables
  (CMIP5 `out_name`s, resolved through `mip-mapping.json`) or local ones. The
  specification has:
  - `variables`: the UKCP18 variables not in the CMOR tables (id, `label`,
    `units`, the MIP variables they are `derived_from`), `<id>`, the variables
    of the datasets with that name;
  - `other_units`: the MIP variables used in other units (`label`, the
    `units`, each `linear` or not), `<variable>/<units>`, the variables of the
    datasets with that name and units;
  - `anomalies`: the anomaly variables (id, `anomaly_of`, `label`, `type`
    absolute or relative, `units`), the baseline periods (id, `label`, `start`
    and `end` year, the ids of the `datasets`, e.g. `b8100`), and the
    `distributions` of their probabilistic datasets: an anomaly for each
    variable and baseline, `<id>/<baseline>`, the variable of the datasets
    with that name and baseline period;
  - `return_levels`: the variables with return levels (local or MIP, with a
    `label` and `units` for the MIP ones), the return periods (id, `years`),
    and the `distributions` of their datasets: a return level for each
    variable and period, `<variable>/<period>`, derived from the variable;
  - `distributions`: the distribution representations (id, `label`, `type`,
    and `inverse_units` for the densities): for each anomaly or return level
    and each of its distributions, `<base>/<distribution>`, the variable of
    the probabilistic datasets (`prob_data_type`) of the base.

  The labels are generated from those of the specification (e.g. "Mean air
  temperature anomaly with respect to 1981-2000 (tasAnom, 1981-2000)",
  "Quantile function of maximum air temperature 20-year return level (tasmax,
  rp20, cdf)"). The specification was written to give the same variables (160,
  same triples) and the same variable for each dataset as the logic previously
  in `mapping/ukcp18-variables.jq` (deriving them from the metadata of the
  datasets, up to commit 1e72213). The check `analysis/variables-check.json`
  (`sources_analysis`) reports the datasets of each local variable, the local
  variables of no dataset, and the datasets without a local variable whose
  units are not those of their MIP variable (a local variable may be missing).
- **Dimensions of the local variables** (`vds:dependsOnVariable`, since
  release 3.0.0; none up to release 2.0.0). The datasets of 119 of the 160
  local variables are on a spatial grid or a regional split and over time
  (the other 41 are the bases of distributions, whose datasets are), so the
  variables depend on `dimensions/geodetic` and `dimensions/time`, unless the
  specification gives their `dimensions`: the circulation indices (`jetlat`,
  `jetstr`, `naodjf`, `wtype8`, `wtype30`), one value for the North Atlantic
  and Europe at each time, depend on the time only. Anomalies, return levels
  and distributions have the dimensions of their base. The datasets of the
  circulation indices, on the global 60 km grid (as the resolution in their
  metadata) until 4.0.0, are on no spatial grid since 2026-12-07 (see "No
  spatial grid for the circulation indices").
- **Resolution to the MIP variables.** The other datasets have the MIP
  variable of their variable name in the CMIP5 era (UKCP18 is based on CMIP5
  models), units and, for the land-gcm datasets, the CMIP5 table of the source
  data (`cmip5_table_id`).
- **The local variables** are:
  - **Indices** (`jetlat`, `jetstr`, `naodjf`, `wtype8`, `wtype30`) and
    `pr1day`, `pr5day`: derived (`vds:derivedFromVariable`) from the MIP
    variables `ua`, `psl` and `pr`; `beta` (soil moisture stress factor) is
    defined without links.
  - **Anomalies** (`<variable>Anom`): one variable per baseline period,
    `.../ukcp/<variable>Anom/<start year>-<end year>`, a `vds:AbsoluteAnomaly`
    or, for a percentage change, a `vds:RelativeAnomaly` of the MIP variable
    (`vds:isAnomalyOf`). The baseline period is linked with the shortcut
    `vds:hasBaselineRegion` (the baseline variable, `vds:hasBaseline`, is not
    represented), as an interval of calendar years (UKCP18 climatologies may use
    years from December to November). The baseline ids `b<start><end>` give the
    last two digits of the years (e.g. `b8100` is 1981-2000).
  - **Other units.** A variable whose units differ from those of the MIP
    variable (e.g. `tas` in degC) has a local version,
    `.../ukcp/<variable>/<units>`, linked by `vds:isLinearTransformationOf` if
    the units are convertible (assuming the density of water for precipitation
    and snow, e.g. mm/day and kg m-2 s-1).
  - **Return levels** (land-prob, `rpN`): `.../ukcp/<variable>/rpN`, derived
    from the base variable (`vds:derivedFromVariable`). A return level is a
    form of aggregation and, as the others (min, max, mean, ...), is not
    represented in more detail (no specific class or return period property).
  - **Probabilistic datasets** (land-prob): the variable of a dataset is a
    distribution representation of the previous variable
    (`vds:isProbabilisticRepresentationOf`, without modelling the random
    version), `.../pdf`, `.../cdf` or `.../sample`. The UKCP18 "cdf" datasets
    give the values of the variable at percentiles (in the units of the
    variable), i.e. its quantile function: they are `vds:QuantileFunction`
    (the IRI keeps `/cdf`). The datasets have the same type as their variable.
- **Labels.** The labels of the specification are the most common long names
  among the datasets of each variable, as previously chosen by the mapping
  (preferring the long names in plain words), except those that were not
  plain words: `beta` ("soil_moisture_stress_factor" in the datasets) is
  "Soil moisture stress factor", `flashrate` ("NUMBER OF LIGHTNING FLASHES")
  is "Number of lightning flashes".

## Simulations and lineage (`mapping/simulations.jq`, `mapping/context.jq`)

- **IRIs, products and series** (since release 4.0.0, `data-sources/keys/DECISIONS.md`; the IRIs in the points below
  are those until 3.0.0). The runs, products and ensembles have IRIs composed of their keys, with the CEDA collection:
  `simulation;project=ukcp18;collection=land-gcm;institution=MOHC;source=HadGEM3-GC3.05;experiment=rcp85;member=01`
  (also `land-rcm` with `HadREM3-GA705` and `land-cpm` with `HadREM3-RA11M`), the UKCP18 products of statistical
  transformations of the kind `projection` (`projection;project=ukcp18;collection=land-gcm;experiment=rcp85;member=16`
  for a rescaled CMIP5 member, `land-eurocordex`, `land-derived` with `gwl=2` for the levels, `land-prob` with
  `experiment` and `gwl`, `land-indices`), the ensembles of a collection without `institution`, `source` and
  `member`; labels in English and their IRI path as notation. A dataset (file) is part of its series, the file name
  without its date interval (`<output>/series;variable=tas;frequency=day;domain=uk;grid=60km`, and for `land-prob`
  `return_period`, `method`, `baseline`, `period`), a component of the output of its run or product; on a grid other
  than that of the model, the series (no longer the file) is a rescaled version of the output and part of the
  rescaled output of the ensemble (`<ensemble output>/rescaled;domain=uk;grid=river`).
- **Dimensions of the series** (since 2026-12-07, action 58 of the paper; decision of M. Ceriani (2026-12-08: merge of
  hacid-project/climate-change-kg#88, released in 4.1.0)). A series depends (`vds:dependsOnVariable`) on a temporal
  grid (since 2026-12-22 a finite one, see the next point; until then, the temporal
  grid of its frequency, with no interval (`dimensions/time/reference-frames/gregorian/quantized/<grid>`, e.g.
  `.../quantized/regular/P1Y`, the Gregorian calendar with the quantization of its files: its files depend on the same
  grid on their own interval, `.../regions/<interval>/quantized/<grid>`)), and on its spatial grid, if any. Until 4.0.0
  a series depended only on its spatial grid, so the 60 series of global means of `land-prob` (`grid=glb`) depended on
  nothing (the warnings of `shape:VariableDataset-dimension`). The CORDEX-CMIP5 datasets (series) already depend on a
  temporal grid; the CMIP5 series do not (their frequency is that of their table).
- **Finite temporal grids of the series** (decision of M. Ceriani, 2026-12-22). A series depends on the temporal grid of
  its frequency on the interval that its files span, from the start of the first to the end of the last
  (`.../regions/<start>-<end>/quantized/<grid>`, a `vds:FiniteDimensionalSpace`); at a global warming level, on that of
  its files, an interval with no position. Up to release 4.4.0 it was the grid of the frequency with no interval
  (`.../gregorian/quantized/<grid>`, `dimensions/time/quantized/<grid>`; 18 grids shared by all the series, no longer in
  the KG): an unbounded space, while a series is a `vds:Dataset`, hence finite, and in VDS what a finite variable
  depends on is finite.
  - The span is computed on the ids of all the files (`mapping/series-spans.jq`, `data/series-spans.json`), before their
    mapping, done one at a time. Some series have files with dates to the month and others to the day: they are compared
    as date-times.
  - 27,119 of the 102,168 series with dates have a gap between their files (e.g. the 20-year means, 1980-2000 and
    2009-2079): their grid is on the whole span, though they have no values in the gap. What each file covers is given by
    its own grid and specialization.
- **No spatial grid for the circulation indices** (since 2026-12-07, action 52 of the paper; decision of M. Ceriani
  (2026-12-08: merge of hacid-project/climate-change-kg#88, released in 4.1.0)). The datasets of `land-indices`
  (`jetlat`, `jetstr`, `naodjf`, `wtype8`, `wtype30`) have `domain` `global` and `resolution` `60km` in their
  metadata, which gave them the global 60 km grid; but each is one value for the North Atlantic and Europe at each
  time (their variables depend on the time only, see "Dimensions of the local variables"). Their series and files now
  depend on the time only. Checked on 2026-12-07 on the sizes of the files in the CEDA archive (`data.ceda.ac.uk`,
  `land-indices/rcp85/01/jetlat/day/v20200910`): 12,107,384 bytes for 200 years of daily values, about 166 bytes a
  day, far less than a global 60 km field; the headers could not be read (CEDA's OPeNDAP and download answered `302
  Unauthenticated` on 2026-12-07). The keys of their series keep `grid=60km` (the resolution of the metadata, that of
  the global model the indices are computed from), so that their IRIs do not change. Their keys `domain=global` and
  `grid=60km` are misleading (one value for the North Atlantic and Europe, on no grid), but dropping them changes the
  IRIs of 131 series, a breaking change: decision of M. Ceriani (2026-12-08), to be done in the next major release
  (action 66 of the paper), not in a minor one. **Revised: Decision of M. Ceriani (2026-12-08)**, done in release
  4.2.0, as a fix of the IRIs restructured in 4.0.0: the series of `land-indices` have no keys `domain` and `grid`
  (e.g. `projection;project=ukcp18;collection=land-indices;experiment=rcp85;member=01/output/series;variable=jetlat;frequency=day`),
  and their IRIs up to 4.1.0 (`...;frequency=day;domain=global;grid=60km`) stay, with a label, their notation and a
  comment, `owl:deprecated true` and `dcterms:isReplacedBy` the new series, so that they keep resolving; they are to
  be dropped in the next major release. They are typed `dul:InformationObject`, not as series (`vds:Dataset`,
  `cliso:SingleProjection`), so that they are neither counted nor checked as datasets (the shapes require a type and,
  for a composed IRI, a notation). Their files, read on 2026-12-08 with a CEDA access token (OPeNDAP, member 01 of rcp85,
  v20200910), confirm one value at each time, with no spatial axes, each index on a region of its own (scalar
  latitude and longitude with bounds): `jetlat` and `jetstr` 15° to 70° N, 60.4° W to 0.4° E, at 850 hPa; `wtype8`
  and `wtype30` 32.5° to 72.5° N, 32.5° W to 22.5° E; `naodjf` the pressure gradient between Gibraltar and Iceland
  (its description); their title is "UKCP18 land projections - European Circulation Indices". The region is a
  property of the index, not a key of the series, so it is not given.
- **EuroCORDEX per member** (since release 4.0.0): one product per EuroCORDEX member (`100` and up, a CORDEX-CMIP5 run
  pair, historical and rcp85) from the outputs of its CORDEX-CMIP5 runs, in place of one UKCP18 dataset or processing
  per (member, frequency, variable) (`ukcp18/EuroCORDEX/datasets/<CORDEX id>`, `ukcp18/EuroCORDEX/processing/<CORDEX
  id>`, below). What is done to each variable is on its series: derived from those outputs (`rls`, `rss`), rescaled
  version of them (the frequencies aggregated by UKCP18), or made of a part per period
  (`<series>/part;experiment=historical`), each a linear transformation of, or equivalent to, the CORDEX-CMIP5 dataset
  of the period.

- **Links lost in the JSON-LD.** The keys `derived_from`, `input`,
  `is_rescaled_version_of` and `is_part_of` were not terms of the context, so
  they gave no triples (JSON-LD drops the undefined terms): the about 370,000
  datasets on the UK grids and regional splits (rescaled versions of an
  output) were not linked to the output they come from, and the derived
  projections and indices were not linked to their inputs. They are now terms
  of the context: `derived_from` as `vds:derivedFromVariable`, `input` as
  `vds:hasInput`, `is_rescaled_version_of` as the reverse of
  `vds:hasRescaledVersion` and `is_part_of` as the reverse of
  `dul:hasComponent` (a dataset is a variable, so the properties of the
  variables relate also datasets). The IRIs of the rescaled ensemble outputs
  (`is_part_of`) now have a `/` between the output and the grid (e.g.
  `.../ukcp18.global.rcp85/output/ukcp18/regional-splits/region`), and the
  inputs of the derived projections and indices are the outputs of the
  simulations (`vds:hasInput` relates a process to a dataset), not the
  simulations. Likewise the input of a regional or local simulation, and of
  their ensembles, is the output of the simulation, or ensemble, that it
  downscales (`cliso:isDownscalingOf`; decision of M. Ceriani, 2026-12-22).
- **Scenario based projections.** An output is a
  `cliso:ScenarioBasedProjection` if and only if it is of an emission scenario
  (`projection_types` in `mapping/simulations.jq`), to which it refers: the
  outputs of the global and regional simulations and of the global ensemble,
  scenario based, had no scenario; the derived projections of a scenario
  referred to it without being scenario based, while those of a global warming
  level (`gwl2`, `gwl4`) are not; the historical part of a EuroCORDEX dataset is
  not scenario based, its part of the scenario refers to it.
- **Global warming level based projections.** The derived projections of a
  global warming level (`gwl2`, `gwl4`), which refer to it, are
  `cliso:GlobalWarmingLevelBasedProjection`s (`projection_types`), and so are
  their datasets (the land-derived datasets of `gwl2` and `gwl4`,
  `mapping/datasets.jq`), which refer to the level too.
  The land-prob datasets of a level in a scenario (`gwl1.5` to `gwl4.0` in place
  of the time slice, 1,520) are based on the level too: they are part of a
  projection of the level (`.../derivations/ukcp18.prob.<scenario>.<level>/output`),
  output of a production with the probabilistic projection of the scenario as
  input, from which it is derived, and are not based on the scenario
  themselves (`dataset_to_probabilistic_projection`).
- **Labels.** The labels that are identifiers (of datasets, outputs,
  simulations, derivations, and the names of the models) have no language
  (`id_label` in `mapping/context.jq`); the descriptive ones (variables, grids,
  regions, "processing of ...") are in English (`label`).
- **Output of the regional ensemble.** The output of the ensemble of the
  regional simulations (`.../ukcp18/land-rcm/datasets/<scenario>/output`) has a
  label and its scenario, as that of the local ones (it had neither, found by
  the validation, `shape:Projection-label`).
- **CMIP5 members** (land-gcm, members 16 to 28, and the CMIP5 driven
  members of land-rcm and land-cpm, 23, 25, 27, 29). The UKCP18 global
  datasets of a CMIP5 member are derived from the CMIP5 data, regridded and
  joined: every dataset has `cmip5_experiment_id` `historical`, as the series
  join the historical run (from 1899) to the run of the scenario (from 2006).
  The output of a member is a UKCP18 dataset
  (`.../ukcp18/land-gcm/datasets/<scenario>.<member>`), output of a rescaling
  (`cliso:Rescaling`, `cliso:StatisticalProjectionTransformation`:
  `.../ukcp18/land-gcm/processing/<scenario>.<member>`) whose inputs are the
  outputs (product `output1`) of the CMIP5 historical run and of the run of
  the scenario, of which it is a rescaled version (`vds:hasRescaledVersion`).
  It is a rescaling rather than an aggregation, as most CMIP5 grids are coarser
  than the 60 km grid of UKCP18; the means over time (monthly, seasonal,
  annual, 20 and 30 years) are aggregations, but the output of a member holds
  all the frequencies. The CMIP5 runs are members of the UKCP18 ensemble, and
  the regional members are downscalings of both. The nodes of the CMIP5 runs
  and of the model are given with the functions of
  `data-sources/cmip5/mapping/cmip5-datasets.jq`, so the runs missing from the
  CMIP5 search results (e.g. `CCSM4`, `bcc-csm1-1`) are in the KG.
- **CMIP5 runs that do not exist** (`_runs_not_in_cmip5`): `ACCESS1-3`,
  `CESM1-BGC`, `CMCC-CM` and `EC-EARTH` (`r1i1p1`) have no `rcp26` run in
  CMIP5: their `rcp26` datasets cover only the historical period (up to 2005,
  2009 for `EC-EARTH`, whose historical run goes up to 2012), so they are
  derived from the historical run alone.
- **Model ids.** The CMIP5 model ids are given by `cmip5_model_id` from the
  `cmip5_model_id` of the datasets (e.g. `ACCESS1.3`, `ACCESS1-3`); the
  extraction of the model variants (`mapping/extract-model-variants.jq`) no
  longer renames `bcc-csm1-1` to `BCC-CSM1-1`, which is not its CMIP5 id.
- **The regional model, HadREM3-GA7-05.** The regional simulations of UKCP18
  (land-rcm) used the model `.../models/HadREM3-GA705` (the name in the UKCP18
  metadata, "Met Office Unified Model Global Atmosphere GA7 model
  (HadREM3-GA705)"), while the CORDEX-CMIP5 EUR-11 simulations of MOHC (also
  members of the EuroCORDEX ensemble of UKCP18, `model_id`
  `MOHC-HadREM3-GA7-05`) use `.../models/HadREM3-GA7-05`. They are the same
  model, HadREM3 in the GA7.05 configuration: the UKCP18 regional projections
  (12 km, HadREM3-GA7-05 driven by HadGEM3-GC3.05 and by CMIP5 models) and the
  MOHC contribution to EURO-CORDEX come from the same model, registered in
  CORDEX as `HadREM3-GA7-05`. The regional simulations of UKCP18 now use
  `.../models/HadREM3-GA7-05`: `HadREM3-GA705` is a synonym of it in
  `data/cmip5-model-synonyms.json` (resolved by `normalize_model_id`), and the
  node of the model (`mapping/models.jq`) has the CORDEX name as label, the
  UKCP18 name in its comment, and MOHC as maintainer.
- **EuroCORDEX datasets.** They were linked to IRIs of CORDEX-CMIP5 datasets
  (`.../datasets/cordex.output.EUR-11.<institute>.<driving model>.rcp85.<ensemble>.<model>.<version>.<frequency>.<variable>`),
  but of frequencies (`ann`, `seas`) or variables (`rls`, `rss`) that CORDEX
  does not publish, or of simulations missing from the CORDEX search results:
  2,302 without a node. The datasets of a simulation, frequency and variable
  are now UKCP18 datasets (`.../ukcp18/EuroCORDEX/datasets/<that id>`), from
  the CORDEX-CMIP5 historical simulation and the one of the scenario (the
  datasets cover 1980 to 2080; product `output`), part of the output of the
  UKCP18 ensemble, of which the CORDEX-CMIP5 simulations are members:
  - the variables computed by UKCP18 (`rls`, `rss`, the net longwave and
    shortwave radiation): output of a `cliso:StatisticalProjectionTransformation`
    (also a `cliso:Aggregation` for the frequencies other than `day` and
    `mon`,
    `.../ukcp18/EuroCORDEX/processing/<that id>`) whose inputs are the outputs
    of the simulations, from which they are derived
    (`vds:derivedFromVariable`);
  - the other variables, of the frequencies `ann` and `seas` and of the
    climatologies (`ann-20y`, `mon-30y`, ...): output of a `cliso:Aggregation`
    (also a `cliso:StatisticalProjectionTransformation`) whose inputs are the
    outputs of the simulations, of which they are a rescaled version
    (`vds:hasRescaledVersion`);
  - the other variables, `day` and `mon`: made of a part for each period
    (`<that dataset>/historical`, `<that dataset>/rcp85`), each a linear
    transformation (`vds:isLinearTransformationOf`) of the CORDEX-CMIP5
    dataset of its period, for the variables in other units (`tas`, `tasmax`,
    `tasmin` in `degC`, `pr`, `prsn` in `mm/day`, `psl` in `hPa`), or
    equivalent to it (`vds:isEquivalentTo`: `clt`, `hurs`, `huss`,
    `sfcWind`, `uas`, `vas`, and `snw` in `mm`, with the values of `kg m-2`).
    Not a component of the CORDEX-CMIP5 datasets, whose values are in other
    units. The CORDEX-CMIP5 datasets are given from their parts
    (`cordex_dataset_part_jsonld` in
    `data-sources/cordex-cmip5/mapping/cordex-datasets.jq`, with the MIP
    variable of their name, `cordex_variable_iri` in
    `mapping/ukcp18-variables.jq`, as the mapping of the search results resolves
    it, whatever the units of UKCP18; their temporal grids are given only by
    the mapping of the search results), also those missing from the search
    results: 352 on the build of 2026-12-07 (series without a variable in its
    validation, `shape:Series`), mostly monthly `prsn` (102), and the runs
    `REMO2015` driven by `EC-EARTH` `r12i1p1` and by `HadGEM2-ES`, `RegCM4-6`
    `v1` driven by `CNRM-CM5`, and the monthly datasets of `WRF381P`. Assumed:
    the monthly datasets of UKCP18 come from the monthly ones of CORDEX (not
    computed from the daily ones, which would make them aggregations); not
    documented in the metadata, and **unverified** where CORDEX publishes no
    monthly dataset.

  Each EuroCORDEX dataset is in the KG under its id
  (`.../ukcp18/datasets/<id>`, 68,255), as a component of the dataset of its
  simulation, frequency and variable (or, for the regional splits, as a
  rescaled version of it): 935 simulations and variables, 9,350 such
  datasets for the 10 frequencies (`day`, `mon`, `seas`, `ann` and the six
  climatologies; 3,740 when the climatologies were not mapped), with 3,228
  parts for the periods of the `day` and `mon` ones (not for `rls`, `rss`),
  besides the output of the ensemble.

  The nodes of the simulations (with their driving CMIP5 simulations) and of
  the regional model are given with the functions of
  `data-sources/cordex-cmip5/mapping/cordex-datasets.jq`, so the simulations
  missing from the CORDEX search results (`REMO2015` driven by `EC-EARTH`
  `r12i1p1` and by `HadGEM2-ES`) are in the KG.
- **RegCM4-6 driven by CNRM-CM5.** The UKCP18 metadata give the version `v1`,
  while ESGF has only `v2` of this simulation: as nothing shows that `v1` is a
  metadata error (it may have been replaced by `v2`), the `v1` simulation is
  in the KG, as given.
- **Nodes given once.** The nodes of the CMIP5 and CORDEX-CMIP5 simulations,
  outputs and models are given by each dataset referring to them: the framing
  (`AWK_FRAME_BLOCKS` in `workflow/rules/ukcp18.smk`) writes each of their
  lines once.


## Time (`mapping/ukcp18-time.jq`, `mapping/time.jq`)

- **Resolution and window length of the temporal grids** (decision of M. Ceriani, 2026-12-22). The resolution of a grid
  (`vds:hasResolutionValue`) is the distance between the starts of its bins, and its window length
  (`vds:hasWindowLengthValue`, VDS 2.5.0) the length of the span whose values each bin has, always stated:

  | Files | Resolution | Window length | Period | In-period resolution | Quantization |
  |:--|:--|:--|:--|:--|:--|
  | `1hr`, `3hr`, `day`, `mon`, `seas`, `ann` | the step | the step | - | - | `regular/P1M` |
  | `ann-20y`, `ann-30y` | `P10Y` | `P20Y`, `P30Y` | - | - | `regular/P10Y/window/P20Y` |
  | `mon-20y`, `mon-30y` | `P10Y` | `P20Y`, `P30Y` | `P1Y` | `P1M` | `regular-periodic/P10Y/window/P20Y/P1Y/P1M` |
  | `seas-20y`, `seas-30y` | `P10Y` | `P20Y`, `P30Y` | `P1Y` | `P3M` | `regular-periodic/P10Y/window/P20Y/P1Y/P3M` |
  | `naodjf` (`land-indices`, `ann`) | `P1Y` | `P3M` | - | - | `regular/P1Y/window/P3M` |
  | `land-prob` at a global warming level | - | - | `P1Y` | `P1M`, `P3M` | `regular-periodic/P1Y/P1M` |

  - **Climatologies.** Read in the time axes and time bounds of files of each case at CEDA (2026-12-22): the periods of a
    file overlap, one every 10 years (December 2009 to November 2029, December 2019 to November 2039...: 8 periods of 20
    years and 7 of 30 in 2009-2099, 6 and 5 in 2009-2079), each with one value, 12 or 4. Up to release 4.4.0 the length
    of the period was given as resolution (`regular-periodic/P20Y/P1Y/P1M`). The files of a past period
    (e.g. 198012-200011) have that period only: they are on the same quantization, whose resolution they do not show.
    The periods of the different files are not on one lattice of 10 years (they start in 1960, 1980 and 2009): the start
    is that of the interval of each grid, and no offset is stated.
  - **`land-prob`.** The metadata give the time slice (`time_slice_type`: `1y`, `20y`, `30y`) apart from the frequency
    (`ann`, `mon`, `seas`). It was not used for the files with dates: the 5,454 climatologies of 20 and 30 years were on
    the grids of the plain series (`regular/P1Y`, `regular/P1M`, `regular/P3M`).
  - **`naodjf`.** The frequency is `ann`, but each value is on a winter (time bounds from 1 December to 1 March): bins of
    3 months, one each year, with gaps between them.
  - **Hourly values.** The `1hr` and `3hr` files (`land-cpm`: `pr`, `tas`, `sfcWind`, `wsgmax10m`) have cell methods
    `time: mean` (12 files read): they are binnings, not point samplings.
- **Datasets at a global warming level: intervals with no position, of
  which only the duration is given.** The time of a dataset at a level of
  global warming is a period of the projection in which the level is reached,
  different for each simulation or sample, and the files place it on
  conventional dates only (year 3000 onwards), not on the period itself. Its
  interval is in time (`dimension:time`), not in the Gregorian calendar: a
  `vds:TemporalInterval` with no start and no end, of which only the duration
  is given (`vds:hasDurationValue`), at `dimensions/time/regions/<duration>`;
  the dataset, at its level and from its source, says what places it.
  - land-prob, of a level in a scenario (`gwl1.5` to `gwl4.0` in place of the
    time slice): `dimensions/time/regions/P20Y`, from the time slice (`20y`).
    For each sample, the 20 years whose mean is closest to the level; the
    files are climatologies of those years, a year of 12 months or 4 seasons
    (dated December 3000 to November 3001, 360-day calendar). Their grid is
    periodic, the months (or seasons, `P3M`) of the year on that single period:
    `dimensions/time/regions/P20Y/quantized/regular-periodic/P1Y/P1M` (up to
    release 4.4.0 `regular-periodic/P20Y/P1Y/P1M`, with the length of the
    period as resolution).
  - land-derived, of a level (`gwl2`, `gwl4`): `dimensions/time/regions/P50Y`,
    50 years as in the method of the level (Gohar et al., 2018: the mean of
    the 25 years in which the member reaches the level, with the detrended
    variability of 2015 to 2064), not from the file names, whose dates are
    nominal (3001 to 3050, or 3015 to 3064 with the standard calendar).
    Monthly grid: `dimensions/time/regions/P50Y/quantized/regular/P1M`.

  Up to release 4.3.0, those datasets were on intervals of the Gregorian
  calendar: the land-prob ones on one "mobile" interval
  (`gregorian/mobile-regions/P20Y`, made-up dates from year 0 to year 20), the
  land-derived ones on their nominal dates. Those IRIs are not kept: the IRI of
  a time interval is made of its boundaries or of its duration, not meant to be
  preserved when they change.
- **The end of the dates in the file names.** The end is rounded up to the
  start of the next step: the next day, month or year (`normalize_date` in
  `mapping/time.jq`). Up to release 4.3.0, an end of year and month in December
  (YYYYMM) gave December 1st of the next year, for January 1st, and in a leap
  year January had 29 days and February 28; the intervals take the IRIs of the
  right dates (the land-gcm datasets ending in December 2005 and 2009, the
  land-cpm ones ending on January 30th and February 28th, 2080).
- **Durations of all the temporal intervals.** Every temporal interval has its
  duration (`vds:hasDurationValue`, `xsd:duration`, `shape:TemporalInterval`):
  given by the mapping, computed from the start and the end for those with a
  position (`data-sources/units/mapping/durations.jq`, shared with CMIP5 and
  CORDEX-CMIP5; up to release 4.4.0, by a consolidation update; in years, months, days and time of day, from the Gregorian dates).

## Spatial grids (`mapping/spatial-grids.jq`)

- **Resolutions in metres.** The resolutions of the OSGB grids (60, 25, 12 and 5 km) and of the 2.2 km grid on rotated
  pole coordinates are amounts (`dul:Amount`, `.../value/m/<metres>`) with their number (`dul:hasDataValue`, an
  `xsd:decimal`) and unit (`vds:isMeasuredIn`, `.../unitsofmeasure/m`, the property of VDS 2.2.0 for the unit of a
  region). The mapping wrote both, but its context did not map them, so they were dropped and the number was only in
  the IRI (up to release 2.0.0). Checked by `shape:Amount` (`shapes/spacetime.ttl`).
- **Quantizations shared with the other grids** (since release 3.0.0). The quantizations are made by
  `data-sources/grids/mapping/quantizations.jq` (see `data-sources/grids/DECISIONS.md`):
  `dimensions/geodetic/quantizations/regular-distance/<metres>` in place of `geodeticgrid/km/<n>` and of
  `ukcp18/grids/rotated-WGS84/2.2km/discretization`. The resolution of the OSGB grids is exact
  (`vds:hasExactResolution`); those of the N216 and global 60 km grids (grids of constant angle, 60 km is their
  nominal size) and of the 2.2 km grid on rotated pole coordinates are approximate (`vds:hasApproximateResolution`,
  quantizations `.../regular-distance/<metres>/approximate`): N216 was stated as an exact 60 km grid. N216 also
  adopts approximate quantizations of the longitude and the latitude, 0.8333° and 0.5556° (432 longitudes and 324
  intervals of latitude, see `data-sources/grids/DECISIONS.md`).
- **Grid of the EuroCORDEX datasets.** The datasets taken from CORDEX-CMIP5 (`dataset_to_cordex_simulation` in
  `mapping/simulations.jq`), and their historical and scenario parts, had no spatial grid (12,578 datasets in release
  2.0.0): they now depend on the CORDEX grid `cordex/grids/EUR-11/ds`, the grid of the CORDEX-CMIP5 datasets they come
  from. The datasets rescaled to the UK grids keep the grid of their files.

- **Region covered by OSGB.** The OSGB36 reference frame and its grids had as
  exact bounding region a region without geometry (found by the validation,
  `shape:GeodeticRegion-wkt`). The region is now the area of use of OSGB36 /
  British National Grid in the EPSG registry (EPSG:27700, extent 4390):
  49.75°N to 61.01°N, 9.01°W to 2.01°E, a closed rectangle in WGS84 longitude
  and latitude. As it is given in WGS84 coordinates it is a region of WGS84
  (`.../WGS84/regions/rectangle/-9.01,49.75:2.01,61.01`, named as the rectangles
  of the CORDEX domains), and as OSGB36 is defined on another projection it
  bounds the reference frame and its grids only approximately
  (`vds:hasApproximateBoundingRegion`, not `vds:hasExactBoundingRegion`). It
  is the area where the reference frame is valid, not the extent of the UKCP18
  grids, which is not in the metadata of the datasets.
- **Grids checked on the data files** (2026-12-08; Decision of M. Ceriani
  (2026-12-08), see `data-sources/grids/DECISIONS.md`, "UKCP18, checked on
  2026-12-08"). Each OSGB grid is now bounded approximately by the rectangle of
  longitudes and latitudes of its points, which reach beyond the area of use
  of OSGB36 (the sea around the UK); OSGB36 keeps its area of use. The global
  projections (`land-gcm global 60km`) are on N216, as their files, in place
  of `ukcp18/grids/WGS84/60km` (up to release 4.1.0), which stays described,
  deprecated (`owl:deprecated`) and replaced by N216 (`dcterms:isReplacedBy`).
  The comment of the 2.2 km grid says that it is stretched at its edges.
- **Wind components wrong in some files** (checked on the data files at CEDA, 2026-12-22; decision of M. Ceriani: the
  mapping does not change, the problem is documented here and reported to the publishers). The KG describes each file
  with the variable of its metadata. For the 10 m wind components (`uas`, eastward; `vas`, northward) on the UK grids,
  compared with the files of the same runs on the global and European domains and of the regional means:
  - `land-gcm` rcp26 and `land-derived` (rcp26, gwl2, gwl4), 60 km: the 1,212 files named `uas_...` have the variable
    `vas` in their metadata, and hold the northward wind. The metadata, and the KG, are right, the file names are
    wrong. There is no eastward wind on this grid, and each series of `vas` has the files of both names.
  - `land-gcm` rcp85, 60 km: the 793 files `vas_...` have `vas` in their metadata, but hold the eastward wind.
  - `land-rcm` rcp85, 12 km: the same for the 300 files `vas_...` of the 12 members of HadGEM3 (01, 04 to 13, 15; version
    v20190731). Those of the members 23, 25, 27 and 29 (v20240423) are right.

  So the KG says northward wind for 1,093 files that hold the eastward one. All the members with a reference were checked
  on the annual files (the RCM also on the monthly ones), the other frequencies on samples: the counts assume that
  they are alike. The files on the 5 km grid show no sign of it (the two components differ as expected); those on the 2.2 km and N216 grids were not checked.
