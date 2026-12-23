# CORDEX-CMIP5: decisions on issues and inconsistencies

Decisions taken in mapping the CORDEX-CMIP5 datasets (the dataset records
chosen from the ESGF metadata harvest, `data/cordex-<n>.json`) to the KG, with
the place where each one is applied.
The open cases, left for further analysis, are listed by the check of the
variables (`analysis/variables-check.json`, see the end of this document).

## Source data

- **Since release 3.0.0**: the ESGF metadata harvest
  ([10.5281/zenodo.24832104](https://doi.org/10.5281/zenodo.24832104), version
  2026-12-04), all its harvests (the union): 146,413 datasets (145,433 of the
  snapshot below, 980 new), one version and one record of each chosen by
  `workflow/scripts/esgf_harvest_records.py`, written in pages of 10,000
  distinct datasets (`data/cordex-<n>.json`, so no dataset is repeated across
  pages any more), with their copies on the data nodes; see
  `data-sources/esgf-harvest/DECISIONS.md`. The 980 records of the 2026-12-04
  harvest without `rcm_name` take it from the dataset id. The two points below
  are about the snapshot, the first harvest of the record.
- **Pages of the search results (up to release 2.0.0).** The datasets are published on Zenodo
  ([10.5281/zenodo.23477951](https://doi.org/10.5281/zenodo.23477951)) as the
  pages of the ESGF search (`download-data.sh`). The first version of the
  record (10.5281/zenodo.23364077) also held macOS metadata files (`._*`),
  skipped when extracting; the current version has only the pages, with the
  same content. Two pages
  (`cordex-15.json`, `cordex-16.json`) are empty: they contribute nothing.
- **Repeated datasets.** 145,493 records give 145,446 distinct datasets
  (`master_id`): the records of the same dataset in more than one page are
  mapped in each of the pages, as each page is mapped on its own (to a JSON-LD
  document, `rdf/datasets/cordex-<n>.jsonld`), with the same triples, merged
  when loaded.

## Datasets and simulations (`mapping/datasets.jq`)

- **IRIs and series** (since release 4.0.0, `data-sources/keys/DECISIONS.md`): the runs, ensembles, experiments on a
  domain and experiments of a domain have IRIs composed of their keys
  (`simulation;project=cordex-cmip5;domain=EUR-11;institution=KNMI;driving_source=CNRM-CM5;driving_variant=r1i1p1;source=RACMO22E;version=v2;experiment=rcp85`,
  `downscaling;...` for the statistical models, `experiment;project=cordex-cmip5;domain=EUR-11;experiment=rcp85`), with
  the institute of the dataset id in the runs (the 8 runs of two institutes with one IRI until 3.0.0 are 16), labels in
  English and their IRI path as notation. The output of a run has no product (`cliso:productId` on the datasets). The
  ESGF dataset is the series of its variable: a component of the output of its run, a specialization of one variable.

- **Driving models.** The ESGF results name the driving models in several
  ways (e.g. `MOHC-HadGEM2-ES`, `CNRM-CERFACS-CNRM-CM5`): they are normalised
  to the CMIP5 model names (`mapping/cmip5-model-synonyms.json`), also in the
  dataset ids, as in the former `clean-data.jq`.
- **Domains without resolution.** The domain `AUS` (199 datasets) has no
  resolution suffix, so it is not a CORDEX grid of the KG: these datasets get
  no spatial grid, as in the former RML mapping.
- **Domains not in the domain tables.** `ARC-22` (48 datasets, CCCma
  `CanRCM4`) and `SAM-20` (36, INPE `Eta`) are not grids of the WCRP domain
  tables (`data-sources/cordex-domains`): these datasets get no spatial grid
  either (`cordex_grid_iri`, with the grids of the KG, `cordex_grids`), rather
  than links to grids that are not defined. Defining them locally would need
  their grid parameters (pole, spacing, extent), not given by the ESGF
  metadata.
- **Evaluation runs** (`mapping/data-issues.json`, `evaluation_runs`): the
  CSIRO `CCAM-2008` datasets (ANT-44i, AUS-44i, 34) driven by `ECMWF-ERAINT`
  have the experiment `historical`, but they are driven by the ERA-Interim
  reanalysis. They get the experiment `evaluation` (`fix_experiment`, the
  dataset ids are kept), and their simulations, ensembles and experiments are
  those of `evaluation` (e.g.
  `.../simulation;project=cordex-cmip5;domain=AUS-44i;institution=CSIRO;driving_source=ECMWF-ERAINT;driving_variant=r1i1p1;source=CCAM-2008;version=v1;experiment=evaluation`),
  without a driving CMIP5 simulation nor an input: the ontologies have no
  class for a reanalysis, and `cliso:isDownscalingOf` is for projection productions.
- **Statistical downscalings** (`mapping/data-issues.json`,
  `statistical_downscaling_models`; decided on 2026-11-26). Two of the
  models of the facet `rcm_name` are not regional climate models but
  statistical downscaling models: `BOM-SDM`, the analogue-based statistical
  downscaling model of the Australian Bureau of Meteorology (Timbal,
  Fernandez and Li 2009, doi:10.1016/j.envsoft.2008.07.007; domain `AUS`,
  66 runs of 22 CMIP5 driving models, 199 datasets), and `DeepESD-EE`, the
  deep-learning empirical statistical downscaling of the University of
  Cantabria (Baño-Medina et al. 2022, doi:10.5194/gmd-15-6747-2022; domain
  `EUR-44i`, 16 runs of 8 driving models, 32 datasets). The other 43 models
  are regional climate models. The runs of the two statistical models were
  typed as dynamical downscalings, i.e. climate simulations of a
  `cliso:RegionalClimateModel`, up to release 1.1.1. They are kept, as
  statistical downscalings: a run is a `cliso:SingleProjectionProduction` and a
  `cliso:StatisticalDownscaling`, its driving ensemble and its ensemble are a
  `cliso:EnsembleProjectionProduction` and a `cliso:StatisticalDownscaling`
  (none of them a `cliso:Simulation`), and a run is still linked to the CMIP5
  simulation it downscales (`cliso:isDownscalingOf`). Their model is a
  participant (`dul:hasParticipant`), not linked by `cliso:usesModel`, whose
  domain is `cliso:ClimateSimulation` and range `cliso:ClimateModel`; the model
  is a `dul:Description` with a comment and a reference (`rdfs:seeAlso`), as
  the ontologies have no class for a statistical model. The node of an
  experiment (a domain and an experiment) given by the records of a
  statistical model is a `cliso:EnsembleProjectionProduction` and a
  `cliso:Downscaling`; as each page of the search results is mapped on its
  own, an experiment with both kinds (`EUR-44i`, historical and rcp85) gets
  its types once the KG is loaded
  (`consolidation/CORDEX-statistical-experiments.ru`): the types of the
  dynamical downscalings are removed, and an experiment with statistical
  downscalings only (`AUS`) is a `cliso:StatisticalDownscaling`. Excluding the
  runs, as for the datasets that do not fit, was the alternative: rejected, as
  they are genuine CORDEX-CMIP5 data and the ontologies have the class. The
  check by domain (`AUS` has no resolution) found only `BOM-SDM`; `DeepESD-EE`
  was found by reviewing the names of all the models.
- **Input of the simulations** (decision of M. Ceriani, 2026-12-22). The input (`vds:hasInput`) of a run is the output
  of its driving CMIP5 simulation, as a whole: which of its datasets were used is not known. The ensembles and the
  experiments have the inputs of their runs, not stated. The runs of `evaluation` have none (warnings of
  `shape:ProcessInput`).
- **Driving CMIP5 simulations.** Each simulation also gives the nodes of its
  driving CMIP5 simulation (with its ensemble and experiment, without outputs,
  whose product is not known) and of the driving model (named by
  `cmip5_model_name`, without its institutes), with the functions of
  `data-sources/cmip5/mapping/cmip5-datasets.jq`, the same triples as those of
  the CMIP5 mapping. The simulations driving CORDEX-CMIP5 simulations but
  missing from the CMIP5 search results are so in the KG: the models
  `BNU-ESM`, `CCSM4` and `bcc-csm1-1-m` (`BCC-CSM1.1(m)`), whose data nodes
  are not in the search results; `EC-EARTH` `rcp26` `r3i1p1`; and the fixed
  fields (`r0i0p0`) of experiments without them in the search results
  (`CMCC-CM` `rcp45`, `EC-EARTH` `historical`, `rcp26`, `rcp45`, `rcp85`,
  `GFDL-ESM2M` `historical`), as those of the other experiments.
- **Driving model synonyms.** `mapping/cmip5-model-synonyms.json` gave
  `GFDL-CM2-1` and `INM-CM4` for `NOAA-GFDL-GFDL-CM2-1` and `INM-INM-CM4`,
  which are not CMIP5 model ids: corrected to `GFDL-CM2p1` and `inmcm4` (not
  used by the current search results).
- **Excluded datasets** (`mapping/data-issues.json`, `excluded_datasets`):
  - `emiss` of the NARCliM datasets (UNSW, `WRF360J`, `WRF360K`, `WRF360L`,
    201 datasets): it is the surface emissivity (`surface_emissivity`, no
    units), while `emiss` in the CMIP5 CMOR tables is the emission of sea salt
    aerosol (`kg m-2 s-1`), so the resolution by name would give the wrong
    variable. Excluded for now.
- **Wrong units of the geopotential heights** (`mapping/data-issues.json`,
  `units_errors`): the RU-CORE `RegCM4-3` datasets (SEA-22) of the
  geopotential heights at the pressure levels (`zg200`, ..., `zg925`, 8
  datasets each) have the units `K`, and, as the other `RegCM4` datasets
  (`RegCM4-4`, `RegCM4-6`, `RegCM4-7`), the standard name and long name of the
  air temperature. Taken as an error in generating the metadata: the datasets
  keep the variables of their names, in `m` (`.../mip/zg500`,
  `.../cordex/zg200`), and the check reports them as known issues.
- **Placeholder metadata** (`units_errors`, `standard_name_aliases`): the
  `ts` of 2 CSIRO `CCAM-1704` datasets (units `units`, standard name and long
  name `long_name`) and the `prc` of 3 ICTP `RegCM4-7` datasets (CAM-22, units
  `None`, standard name `prc`) are taken as local bugs: they keep the MIP
  variables, in `K` and `kg m-2 s-1`.
- **Wrong units of the heat fluxes** (`units_errors`): the `hfls` and `hfss`
  of CSIRO `CCAM-2008` (ANT-44i, AUS-44i, 36 datasets each, versions 20210701
  to 20211112) are in `kg m-2 s-1`, with the standard and long names of the
  heat fluxes. Taken as an error in the units attribute (a hypothesis, see
  below): `kg m-2 s-1` has no meaning for the sensible heat flux, the water
  flux corresponding to the latent heat flux is published separately
  (`evspsbl`, in `kg m-2 s-1`), all the other energy fluxes of `CCAM-2008`
  are in `W m-2`, and the earlier CCAM versions (`CCAM`, 2017, and
  `CCAM-1704`, 2020) give `hfls` and `hfss` in `W m-2`. They keep the MIP
  variables, in `W m-2`.
- **Variables of a model** (`mapping/data-issues.json`, `model_variables`):
  the BoM statistical downscaling (BOM, `BOM-SDM`, domain AUS) gives `pr` in
  `mm` (1 daily dataset, "Total precipitation rate") and in `mm/month` (66
  monthly datasets): a genuinely different use of the variable. Each is a
  variable of its own, `.../variables/cordex/BOM-SDM/pr/mm` and
  `.../variables/cordex/BOM-SDM/pr/mm%2Fmonth`, member of the CORDEX variables
  and of the variables of the model (`.../variables/cordex/BOM-SDM`, associated
  with the model by `dul:associatedWith`), derived from the MIP `pr`
  (`vds:derivedFromVariable`; no linear transformation, as a monthly total
  depends on the length of the month).

  The same is done for the other units taken as legitimate alternative units,
  or alternative measures of the same phenomena (not checked in the NetCDF
  files, see below), each `.../variables/cordex/<model>/<variable>/<units>`,
  related to the MIP variable as given by its `relation`:

  | Variable | Units | Model (institute/model) | Datasets | Relation to the MIP variable |
  | --- | --- | --- | --- | --- |
  | `pr` | `mm`, `mm/month` | BOM/BOM-SDM | 67 | derived (`pr`) |
  | `hurs` | `1` | NUIM/WRF341E | 12 | linear transformation (`hurs`, `%`) |
  | `hur200`, `hur500`, `hur850` | `1` | UCAN/WRF341I | 12 | linear transformation (`hur200`, ..., `%`, defined locally) |
  | `sic` | `1` ("Sea Ice Flag", `sea_ice_flag`) | UCAN/WRF341I | 4 | derived (`siconc`): a flag, not the fraction |
  | `sftlf` | `1` | DMI/HIRHAM5 | 3 | linear transformation (`sftlf`, `%`) |
  | `snw` | `m` (snow depth as liquid water) | CSIRO/CCAM | 36 | linear transformation (`snw`, `kg m-2`, density of water) |
  | `mrso` | `m3/m3` (volumetric soil moisture) | CSIRO/CCAM | 36 | none (the soil depth would be needed) |

## Ids and metadata (`mapping/cordex-datasets.jq`)

The nodes of the datasets, simulations, ensembles, experiments, domains and
regional models are given by functions of `mapping/cordex-datasets.jq`
(`cordex_dataset_jsonld`, `cordex_simulation_jsonld`, `cordex_model_jsonld`,
with the IRIs of `cordex_simulation_iris`, the ids of the datasets of
`cordex_dataset_id` and the nodes of a dataset from its parts,
`cordex_dataset_part_jsonld`, without its variable and temporal grid), so that the mappings of the sources referring to
CORDEX-CMIP5 simulations and datasets (UKCP18) can give the nodes of those
missing from the search results, with the same IRIs and triples. The CMIP5
simulations they downscale are referred to with `cmip5_simulation_iri`
(`data-sources/cmip5/mapping/cmip5-datasets.jq`). Their input keys are
documented with each function.

- **Values from the metadata, not from the ids.** The functions take the
  product, domain, driving model (normalised, see above), experiment,
  ensemble member, regional model and version from the facets of the records,
  not from the components of the dataset ids (`master_id`), which is only the
  id of the dataset (its IRI and label). Compared on all the 145,493 records,
  the components of the ids agree with the facets but for:
  - **Institute.** 283 records have `CCCma` in the ids and `CCCMA` in the
    facet `institute`. The institute is not in the IRIs of the simulations;
    the organization is the one of the facet, as before.
  - **Variables** (`mapping/data-issues.json`, `variables_from_id`; 52
    records): the facet `variable` lists the variables of the files, which are
    not always the variable of the id:
    - the RU-CORE `RegCM4-3` datasets (SEA-22) of `sfcWind` (9) list only
      `crs` (the grid mapping), and those of `mrsol` (9) only `crs`,
      `soil_bounds` and `soil_layer` (coordinates), with their metadata;
    - the UCAN `WRF341I` datasets (SAM-44) of the variables at a single level
      (`hus200`, `ta500`, `zg850`, ..., 27) list the variable of all the
      levels (`hus`, `ta`, `zg`, ...), with the metadata of the dataset
      (e.g. "Specific Humidity", `specific_humidity`, `1`);
    - some datasets have the variable of the id with others: `heightv`, a
      coordinate, skipped (9), left as they are; `snd` with `snw` (1, a DMI
      `HIRHAM5` dataset of ANT-44, whose `snw` is also published as a dataset
      on its own), with the metadata of both.

    The datasets matching a rule of `variables_from_id` (by regional model,
    institute, domain and facet `variable`) get the variable of their id (its
    last component) in place of the facet `variable` (`fix_variables` in
    `mapping/cordex-variables.jq`), before the other rules of
    `mapping/data-issues.json` are applied and before the mapping
    (`cordex_dataset_jsonld` takes the variables of the dataset as given). The
    metadata of the facets are kept when they are those of the variable of the
    dataset (`facet_metadata`, the `WRF341I` rule), otherwise dropped (the
    `RegCM4-3` rule): the check (`analysis/variables-check.jq`) leaves those
    datasets out of the comparison of the units and standard names. The `snd`
    dataset listing also `snw` is matched by its id (`master_id`) and holds only
    `snd` (before, two variables, found by the validation,
    `shape:Dataset-variable`). The
    `RegCM4-3` datasets now hold `sfcWind` and `mrsol` (before, no variable),
    the `WRF341I` datasets the variables at their levels (before, the variables
    on all the levels, e.g. `.../mip/hus` instead of `.../mip/hus850`).
- **Same triples.** The refactoring gave the same triples as before (the
  variables of the datasets of `variables_from_id`, added afterwards, apart).

- **Means and instantaneous values** (decision of M. Ceriani, 2026-12-22; `time_sampling` in `cordex-variables.jq`). As
  for CMIP5, the values at the frequencies `1hr`, `3hr` and `6hr` are either aggregated over the step
  (`quantizations/regular/PT3H`, a binning with window length the step) or instantaneous (`quantizations/points/PT3H`,
  a `vds:RegularPointSampling`). In order:
  - for the models whose files were found to differ from the rest, what was read in their files
    (`mapping/time-sampling.json`): `WRF360J`, `WRF360K` and `WRF360L`, whose radiation, heat fluxes and cloud cover are
    `time: point` and whose 3-hourly `snw` is `time: mean` (a file of each variable read); `rlut` and `rsdt` at `6hr` of
    `RegCM4-3`; `zo` of `RegCM4-7`;
  - the CORDEX standard output (`CORDEX_standard_output.json`), at the frequency of the dataset or at another one
    shorter than a day: the aggregation of the sub-daily output, `i` (instantaneous) or `a`. Its cell methods are not
    used: those of `pr` are `time: point`, but it is a mean, as its aggregation and the files say;
  - `prsn`, `prhmax` and `sfcWindmax` are aggregated (a flux, and maxima);
  - the wind, temperature, humidity and geopotential height at any pressure level or height are instantaneous, as all
    those of the standard output;
  - otherwise it is not known (61 datasets: `tds` and `cape` of `COSMO-crCLIM-v1-1`, `thetapw` at four levels of
    `ALADIN63`): the grid states its resolution but not its kind (`quantizations/steps/PT3H`, a
    `vds:Quantization`).

  Checked on the `cell_methods` of files of ESGF and CEDA (2026-12-22): all the sub-daily variables of a simulation of
  `HadREM3-GA7-05` and a sample of 13 other models agree with the standard output, but for the models above. The other
  models were not read (some data nodes did not answer).
- **Scenario based projections.** As for CMIP5 (`projection_types` in
  `data-sources/cmip5/mapping/esgf.jq`), a dataset or an output is a
  `cliso:ScenarioBasedProjection` only if it refers to an emission scenario: not
  those of the historical and evaluation experiments, nor the output of a
  domain, which is of all its experiments.

## Variables (`mapping/cordex-variables.jq`, `mapping/variables.jq`)

- **Resolution to the MIP variables.** As for CMIP5 (see
  `data-sources/cmip5/DECISIONS.md`), the variables are resolved from their
  definitions in the CMIP5 CMOR tables. The datasets have no CMOR table: the
  tables of their time frequency are tried first (`frequency_tables`, e.g.
  `day` and `cfDay` for `day`; any table for `1hr` and `sem`, which have no
  CMIP5 table). When the definitions of a variable in several tables resolve
  to the same IRI, that IRI is used (e.g. `sic`, in `day` and `OImon`, is
  `siconc` at any frequency).
- **Variables requested by CORDEX and not in the KG.** The variables of the
  CORDEX standard output (`CORDEX_standard_output.xls`, converted to
  `CORDEX_standard_output.json`) whose MIP variable is not a variable of the KG
  at any of their frequencies (`ta200`, `ua500`, `va500`, `zg200`, `sund`,
  `clh`, `cll`, `clm`, `wsgsmax`) are defined locally as
  `.../variables/cordex/<name>`, mapped as the variables of the CMOR tables
  (`variables_jsonld`), with the entry of the daily table (or else the first
  one).
- **Long names of the pressure-level variables.** The standard output names
  `ta200` just "Air Temperature": the variables at a single pressure level,
  `<base><level>`, take the long name of the analogous MIP variables (of the
  same base on a single pressure level, e.g. `ta500` on `p500`) at their level,
  as in the CMOR tables (e.g. "Air Temperature at 200hPa").
- **Dimensions.** The rotated grid of the standard output (`rlon rlat`) is the
  geodetic dimension, as `longitude latitude` in the CMOR tables (only `rlon`
  is mapped, as `longitude`). The 24 entries of the standard output without
  dimensions (all near-surface fields: `hurs`, `huss`, `sfcWind`,
  `sfcWindmax`, `uas`, `vas`, `wsgsmax`) are on the grid of the domain
  (`rlon rlat time`): `wsgsmax`, the only one defined locally, had no
  dependency up to release 2.0.0.
- **Dimensions of the variables of a model** (`model_variables`, below): those
  of the variable they are a version of (its local definition, or its entries
  in the CMIP5 CMOR tables), as the other units do not change the dimensions
  (`dependencies_of_name` in `mapping/variables.jq`; the 10 variables had none
  up to release 2.0.0).
- **Variables at a single level not requested** (`mapping/level-variables.json`,
  `level_variables` in `mapping/cordex-variables.jq`). The variables of the
  datasets at a single pressure or height level (`<base><level>`, e.g.
  `hus200`, and `<base><level>m`, e.g. `ua50m`) that are neither MIP variables
  of the KG nor requested by CORDEX (83, of 12 bases) are defined locally as
  `.../variables/cordex/<name>`, as the requested ones, from a compact
  specification maintained by hand: for each base, its long name, CF standard
  name and units, and its pressure levels (hPa) and height levels (m). The
  long name is that of the base at the level (e.g. "Specific Humidity at
  200hPa", "Eastward Wind at 50m"). The standard names and units are those of
  the analogous CMIP variables (`cdnc`, `cl`, `cli`, `clw`, `hur`, `hus`, `ta`,
  `ua`, `va`, `wap`, `zg`) for the bases `cdnc`, `clfr`, `clice`, `clwmr`,
  `hur`, `hus`, `ta`, `ua`, `va`, `wap` and `zg`, in the units of the datasets
  (`clfr`, `clice` and `clwmr` in `1`: their ESGF standard names,
  `cloud_fraction`, `ice_mixing_ratio` and `cloud_liquid_water_mixing_ratio`,
  are not CF names, taken as those of `cl`, `cli` and `clw`), and of the CMIP6
  `wbptemp` (`wet_bulb_potential_temperature`) for `thetapw`. The bases `u` and
  `v` (zonal and meridional wind at 200, 500 and 850 hPa, 36 datasets each)
  are aliases of `ua` and `va` (`aliases`, `cordex_variable_name`): `u200` is
  the variable of `ua200`.
  The bases `clfr`, `clice` and `clwmr` appeared also on all their levels
  (WRF341I, SAM-44), and were defined as variables on the vertical dimension
  (`.../variables/cordex/clfr`): those were the datasets at a single level
  whose facet `variable` is the base (see `variables_from_id` above), so they
  are no longer defined.
- **Other variables not in the CMOR tables** (`mapping/local-variables.json`,
  `cordex_variable_name` and `local_variables` in `mapping/cordex-variables.jq`):
  the other 32 names of the datasets in no edition of the CMOR tables are
  skipped, renamed or defined locally, from their ESGF metadata (long name,
  standard name, units), with a `note` for each:
  - **Skipped** (`skip`, no variable held by their datasets): the coordinates
    `crs` (grid mapping), `heightv`, `soil_bounds` and `soil_layer`.
  - **Renamed** (`renames`) to the MIP variables of the same quantity and
    units: `sst` to `tos` (resolved as the CMIP5 `tos`, in K), `tds` to
    `tdps`, `mross` (subsurface runoff) to `mrrob`, `cdnctop` to `cldncl`,
    `cltc100` to `cltc`.
  - **Defined locally** (`local`, `.../variables/cordex/<name>`, as the
    variables requested), with the CF standard name of the quantity where one
    fits and, for a variant of a MIP variable (`derived_from`), derived from
    it (`vds:derivedFromVariable`): the bias-corrected `pr-bc`, `tasmax-bc`,
    `tasmin-bc` and the `pr-fl` of NARCliM (from `pr`, `tasmax`, `tasmin`),
    the monthly or seasonal maximum of the daily maximum wind speed
    `sfcWindmaxmax` (from `sfcWindmax`), `tasmaxts` and `tasmints` (from
    `tasmax`, `tasmin`), the daily maximum and minimum surface temperature
    `tsmax`, `tsmin` (from `ts`), and `aclwdnt`, `alb`, `apet`, `cape`,
    `hufs`, `icod`, `lcod`, `mrsosat`, `mrsowp`, `prls`, `rluscs` (the
    ALADIN63 longwave, unlike the CMIP5 one of INM-CM4), `snownc`, `ustar`,
    `zo`.
- **Doubtful cases**, decided on the metadata alone (see the notes in
  `mapping/local-variables.json`):
  - **Bias-corrected variables** (`pr-bc`, `tasmax-bc`, `tasmin-bc`, 324
    datasets of NARCliM, UNSW, AUS-44i, WRF360J/K): the ESGF metadata says
    nothing about the bias correction. According to the NARCliM
    documentation (Technical Note 3, Evans and Argüeso, 2014), it is a
    quantile mapping of daily precipitation and maximum and minimum
    temperature; the details were not verified (the NetCDF attributes at
    esgf.nci.org.au could not be read).
  - **`pr-fl`** (NARCliM, 108 datasets): the meaning of the suffix is not
    documented; its metadata are those of `pr`, so it is a variable derived
    from `pr` ("Precipitation, Variant fl").
  - **`cltc100`** (ALADIN63): renamed to `cltc` (convective cloud fraction,
    in `%`), taking the suffix for the percentage; not documented.
  - **`tasmaxts`, `tasmints`** (WRF341I): their metadata are those of
    `tasmax` and `tasmin`, also published, but their time axis is shifted by
    one day (1949-12-31 to 2100-12-30 instead of 1950-01-01 to 2100-12-31):
    presumably the daily extremes of the near-surface air temperature over
    another daily window or sampling of the time series ("ts"), defined as
    an alternative computation derived from `tasmax` and `tasmin`. They
    differ from `tsmax` and `tsmin`, the daily extremes of the surface (skin)
    temperature `ts`.
  - **CF standard names by educated guess**: `snownc`
    (`lwe_thickness_of_large_scale_snowfall_amount`, the WRF accumulated
    grid-scale snow and ice) and `ustar`
    (`magnitude_of_surface_friction_velocity_in_air`); `clfr`, `clice` and
    `clwmr`, whose ESGF standard names are not CF names, take those of the
    CMIP `cl`, `cli` and `clw` (see above).

## Standard names and units (`analysis/variables-check.jq`)

The CF standard names and units found in the datasets are compared with the
definitions of the standard output and of the CMIP5 CMOR tables:

- **Standard names.** Other names in a minority of the datasets of a variable
  and frequency are ignored (`minority_other`). Other names in a majority of
  them (`majority_other`) and different definitions in the standard output and
  in the CMOR tables (`definitions_differ`) are left for further analysis.
- **Known aliases** (`mapping/data-issues.json`, `standard_name_aliases`): the
  CNRM `ALADIN63` datasets of the clear-sky radiation fluxes (`rldscs`,
  `rluscs`, `rlutcs`, `rsdscs`, `rsuscs`, `rsutcs`) and of `reffclwtop` use
  descriptive names that are not CF standard names (e.g.
  `clear-sky_surface_downwelling_longwave_radiation`). Their variables, units
  and long names are those of the MIP variables with the same name, so they
  keep the MIP variables, and the names are taken as the CF standard names of
  the MIP variables (e.g. `surface_downwelling_longwave_flux_in_air_assuming_clear_sky`),
  reported separately by the check (`known_alias`). Also the standard name
  `air_temperature` of the `RegCM4` datasets of the geopotential heights is
  taken as `geopotential_height` (see above).
- **Units.** The units are compared in a canonical form (symbols with
  exponents): the same units written differently are ignored (`equivalent`,
  e.g. `W/m2` for `W m-2`, `kg/m2/s` for `kg m-2 s-1`, `Kg` for `kg`, and
  `kg kg-1` for `1`), units known to be wrong (`units_errors`) and the
  variables of a model (`model_variables`) are reported as `known_issue`, while
  other different units (`inconsistent`) are left for further analysis, with
  the models of their datasets.

## Open cases

- **Checks against the NetCDF files.** The edge cases above (the alternative
  units, the placeholder metadata, the doubtful variables) should be
  checked against the content of the NetCDF files; not done for now, as it
  would take too much effort and the ESGF nodes could not easily be accessed.
  For the heat fluxes of `CCAM-2008`, the magnitudes of the values tell the
  units: tens to hundreds for `W m-2`, around 1e-5 for a mass flux.

Listed in the summary of `analysis/variables-check.json`:
`standard_name_majority_other`, `standard_name_definitions_differ`,
`units_inconsistent` and `units_definitions_differ`, and the variables of the
datasets that are not variables of the KG (`not_in_kg`).

## Validation of the port from RML

The jq mapping reproduces the former mapping (`clean-data.jq` and the RML
mapping `rml/cordex.ttl`) on all the data (1,598,421 triples). Running the RML
mapping needed a patched copy of pyrml (the fork commit pinned in
`requirements.txt` no longer exists), and the empty pages had to be skipped, as
they made it fail.
