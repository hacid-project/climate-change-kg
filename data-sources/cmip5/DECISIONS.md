# CMIP5: decisions on issues and inconsistencies

Decisions taken in mapping the CMIP5 datasets (the dataset records chosen from
the ESGF metadata harvest, `data/cmip5.json`) to the KG, with the place where
each one is applied.

## Source data

- **Since release 3.0.0**: the ESGF metadata harvest
  ([10.5281/zenodo.24832104](https://doi.org/10.5281/zenodo.24832104), version
  2026-12-04), all its harvests (the union): 7,683 datasets, one version and one
  record of each chosen by `workflow/scripts/esgf_harvest_records.py`, with
  their copies on the data nodes; see `data-sources/esgf-harvest/DECISIONS.md`.
  Its first CMIP5 harvest is the snapshot below, so the datasets of the snapshot
  are mapped from the same records (but the 28 whose newer version is listed).
- **Up to release 2.0.0**: the search results published on Zenodo
  ([10.5281/zenodo.23363413](https://doi.org/10.5281/zenodo.23363413), the query
  of `query.txt`, CEDA index, 2024-09-18, 6,445 records), identical to the file
  previously kept in the repository.

## Datasets (`mapping/datasets.jq`)

- **IRIs, outputs and series** (since release 4.0.0, `data-sources/keys/DECISIONS.md`): the runs, ensembles and
  experiments have IRIs composed of their keys (`simulation;project=cmip5;institution=MOHC;source=HadGEM2-ES;experiment=rcp45;variant=r1i1p1`,
  the institute from the dataset id), labels in English and their IRI path as notation; one output per run, not per
  ESGF product (the product is on the datasets, `cliso:productId`); a series per (run, table, variable),
  `<run>/output/series;table=Amon;variable=tas`, component of the output, of which the datasets have parts
  (`dul:hasPart`), or overlap it when split between `output1` and `output2` (2,416 series, `$split_series`); the
  datasets are parts of the output (`dul:isPartOf`), also the 88 records without a variable of the KG (66 with no
  variables nor files, 22 `fx` ones with only a `gridspec` file).

- **Port from RML.** The jq mapping reproduces the former RML mapping
  (`rml/cmip5.ttl`, with the functions of `ws-data-rml.py`), checked against
  its committed output (279,288 triples).
- **Datasets without variable.** Some records have no `variable`: they are
  mapped without variables.
- **Temporal grids.** The time interval of a dataset is rounded to its time
  frequency (the frequencies shorter than a day to days, `monClim` to months),
  as in the RML mapping (`round_datetime` in `esgf.jq`).
- **Means and instantaneous values** (decision of M. Ceriani, 2026-12-22; `cmip5_time_samplings` in
  `cmip5-datasets.jq`). The values at the frequencies `3hr` and `6hr` are either aggregated over the step, on a binning
  (`quantizations/regular/PT3H`, with window length the step), or instantaneous, on a `vds:RegularPointSampling`
  (`quantizations/points/PT3H`), as defined in the CMOR table of the dataset: the variables with cell methods
  `time: point` (table `3hr`) and those on the axis `time1` (tables `6hrLev`, `6hrPlev`: all their variables) are
  instantaneous. Checked on the cell methods of 48 files of the table `3hr` at CEDA, all as in the table; the files of the 6-hourly tables
  have no cell methods.
  - A dataset has a single temporal grid (decision of M. Ceriani, 2026-12-22; checked by
    `shape:Dataset-singleTemporalGrid`), but 455 of the table `3hr` have variables of both kinds. They are on the
    binning (`quantizations/regular/PT3H`), whatever the number of variables of each kind (as the outputs of the
    simulations, `consolidation/simTimeCoverage-local.ru`; to be confirmed): the means are the most in 56% of them, the
    instantaneous ones in 27%, and there are as many of each in 18%, so that a choice by majority would give different
    grids to datasets of the same table. The instantaneous
    variables of these datasets (`tas`, `huss`, `ps`, `uas`, `vas`, `mrsos`, `tslsi`) are known as such only from the
    CMOR table.
  - The variables that are not in the table are not considered; the grid of a dataset with only such variables (5
    datasets with only `rluscs`) states its resolution but not its kind (`quantizations/steps/PT3H`, a
    `vds:Quantization`).
- **Monthly climatologies** (`monClim`, 15 datasets of the table `Oclim`, of the historical simulations of GFDL-CM3,
  GFDL-ESM2G, GFDL-ESM2M, MPI-ESM-LR, MPI-ESM-MR and MPI-ESM-P; decision of M. Ceriani, 2026-12-22;
  `cmip5_climatology_interval` in `cmip5-datasets.jq`). Their interval is 1986-2005, the period of the climatology: it is
  in the names of the files of all 15 (`..._1986-2005-clim.nc`, `..._198601-200512-clim.nc`) and in the
  `climatology_bnds` of the three read (GFDL-CM3, GFDL-ESM2M, MPI-ESM-LR; CEDA, 2026-12-22). The ESGF metadata have the
  dates of the 12 values, on a nominal year (1995 for GFDL, 1986 for MPI). Their grid is that of the months of the year
  (`vds:RegularPeriodicBinning`, period `P1Y`, in-period resolution `P1M`) with no resolution nor window length: there is
  a single period of 20 years, the interval. Up to release 4.4.0 it was a `vds:SinglePeriodicBinning`, which has one bin
  in each period, not 12.

- **Spatial grids of the simulations** (`mapping/model-grids.json`, `cmip5_simulation_jsonld`; since release
  3.0.0). The grid of a simulation (`<simulation>/geodetic-grid`, on WGS84, bounded by the whole globe) had no
  resolution: the ESGF records give only the bounding box, and CMIP5 has no `nominal_resolution`. It now adopts the
  quantizations of the atmospheric grid of the model (decision of M. Ceriani, 2026-12-03: a curated table of the
  model grids), as a `vds:DiscreteDimensionalSpace`, with the grid of the table in its comment.
  - **Source:** IPCC AR5 WG1, Chapter 9 (Flato et al., 2013), Appendix 9.A, Table 9.A.1, column Atmosphere, (2)
    Horizontal Grid (itself from the CMIP5 questionnaire as of January 2013): the PDF of the appendix, provided by M.
    Ceriani (2026-12-03). The table keeps the entry of AR5 verbatim (`ar5_grid`) and its model name (`ar5_name`),
    with the steps derived from it, only from what the entry states: steps in degrees or numbers of points (e.g.
    `192 × 145 N96`: 1.875° × 1.25°; `320 × 160 TL159`: 1.125°), or a nominal resolution (`Nominally 1°`, `approx.
    1.8° T63`, `~200 km C48L48`, a cubed sphere).
  - **Approximate steps:** the latitudes of the spectral models (Gaussian grids, not equally spaced: CMCC, MIROC,
    MRI), the values rounded by the table (`0.9º × 1.25º` of CCSM4 and CESM1-BGC, 0.942° in latitude; `1.9°` of
    IPSL-CM5A/B-LR and NorESM1, 180/94° and 180/95°; `1,25°` of IPSL-CM5A-MR, 180/142°), and those stated with `~`,
    `approx.` or `Nominally` (only a nominal resolution of the geodetic space: CSIRO-Mk3-6-0, GISS-E2-H-CC,
    GISS-E2-R-CC, MPI-ESM-LR/MR/P, GFDL-CM3 in km). EC-EARTH: only its longitude step (1.125°) is stated, with a
    nominal 1.125° for the space. FGOALS-g2 (`2.8125° × 2.8125°`) is taken as stated, one exact step.
  - **Without quantization until release 3.0.0** (the steps are not in the table): the models given only by their
    spectral truncation, `bcc-csm1-1`, `BNU-ESM` and `fio-esm` (T42), `bcc-csm1-1-m` (T106), `CanCM4` and `CanESM2`
    (T63), `CNRM-CM5` and `CNRM-CM5-2` (TL127; CNRM-CM5-2 is the same model as CNRM-CM5 but for the volcanoes, note of
    the table), whose Gaussian grid depends on the model (linear or quadratic), so that it cannot be derived from the
    truncation alone; and `CSIRO-Mk3L-1-2`, not in the table: 116 of the 775 grids on the ESGF metadata harvest (77 of
    641 on the snapshot), as no metadata of the KG came from the data files (decision of M. Ceriani, 2026-12-03).
  - **Models added by the harvest** (2026-12-04, same table, same rules): `bcc-csm1-1-m` (`T106`), `BNU-ESM` (`T42`),
    `fio-esm` (`T42`, AR5 name `FIO-ESM v1.0`), `CESM1-CAM5` and `CESM1-FASTCHEM` (`0.9º × 1.25º`, as CCSM4),
    `CESM1-WACCM` (`1.9o × 2.5o`: 1.9° approximate in latitude, 2.5° in longitude) and `CESM1-CAM5-1-FV2` (AR5 name
    `CESM1(CAM5.1.FV2)`, `1.9º × 2.0º`: taken as stated, 2.0° in longitude, doubted as the 2° finite-volume grid of
    CAM is usually 1.9° × 2.5°; the files have 2.5°, below).
  - **Checked against the output files, and integrated with them** (since 2026-12-07; decision of M. Ceriani,
    2026-12-07, lifting that of 2026-12-03; approach and tools in `data-sources/grids/DECISIONS.md` and
    `data-sources/grids/check/`). For each model the `lon` and `lat` of one output file (`tas` of the `Amon` or `day`
    table; for CESM1-CAM5-1-FV2, which has only land files in the harvest, `mrso` of `Lmon`, on the atmospheric grid)
    are read through OPeNDAP, and `integrate_cmip5.py` rewrites the table: for each model the steps read from AR5
    (`stated`), the grid of the files (`output`: points, first and last values and steps of each axis, file, data
    node, date), the verdict per axis (`check`), the resulting steps (`lon`, `lat`, `lon_approximate`,
    `lat_approximate`, read by the mapping) and the comment of the grid in the KG (the entry of AR5 and the grid of
    the files). Rules: a step of the files is exact when the axis is evenly spaced and a decimal of at most five
    places spans it exactly, otherwise approximate (its median, three significant figures); a stated exact step that
    the files have agrees; one that is not exact on the files but within 5% becomes approximate; a stated approximate
    step within 5% agrees, or becomes exact if the files have it exactly (`refined`); a step more than 5% off is
    replaced by that of the files (`differs`); a step that AR5 does not give is taken from the files (`added`); a
    nominal resolution, given for want of the steps, is replaced by the steps of the files (`superseded`). Results
    (all 51 models of the KG read, on 2026-12-07, report in `data-sources/grids/check/report.md`):
    - **added** (no steps in AR5): bcc-csm1-1, BNU-ESM, fio-esm, CanCM4, CanESM2 (128 × 64, 2.8125° × about 2.79°:
      CanCM4 and CanESM2 are T63 models with output on the T42 Gaussian grid), bcc-csm1-1-m (320 × 160, 1.125° ×
      about 1.12°), CNRM-CM5, CNRM-CM5-2 (256 × 128, 1.40625° × about 1.4°), CSIRO-Mk3L-1-2 (64 × 56, 5.625° × about
      3.19°); EC-EARTH in latitude (about 1.12°);
    - **superseded** nominal resolutions: CSIRO-Mk3-6-0 and MPI-ESM-LR/MR/P (192 × 96, 1.875° × about 1.87°; agreeing
      with `~1.875°` and `approx. 1.8°`), GISS-E2-H-CC and GISS-E2-R-CC (144 × 90, 2.5° × 2°, not `Nominally 1°`),
      GFDL-CM3 (output on 144 × 90, 2.5° × 2°, regridded from its C48 cubed sphere, `~200 km`: the KG describes the grid
      of the data);
    - **differs**: CESM1-CAM5-1-FV2 in longitude (2.5°, not 2.0°);
    - **approximate** (stated exact, not exact on the files): GFDL-CM2p1, GFDL-ESM2G, GFDL-ESM2M in latitude (2.022°,
      1.517° next to the poles), FGOALS-g2 in latitude (2.79° between 70°S and 70°N, wider towards the poles);
    - **refined**: FGOALS-s2 in longitude (2.8125°, `2.81°` in AR5);
    - all the other steps agree. Every grid of the 775 CMIP5 simulations now has a resolution.
  - The grids of the CMIP5 simulations driving CORDEX-CMIP5 or part of UKCP18 are made by the same function, so they
    get the same quantizations.

## Ids and metadata (`mapping/cmip5-datasets.jq`)

The nodes of the datasets, simulations, ensembles, experiments and models are
given by functions of `mapping/cmip5-datasets.jq` (`cmip5_dataset_jsonld`,
`cmip5_simulation_jsonld`, `cmip5_model_jsonld`, with the IRIs of
`cmip5_simulation_iris`), so that the mappings of the sources referring to
CMIP5 simulations (CORDEX-CMIP5, UKCP18) can give the nodes of the
simulations missing from the search results, with the same IRIs and triples.
Their input keys are documented with each function.

- **Values from the metadata, not from the ids.** The functions take the
  product, model, experiment and ensemble member from the facets of the
  records, not from the components of the dataset ids (`master_id`), which is
  the id of the dataset (its IRI and label) and, since release 4.0.0, gives
  the institute of the run (the facet `institute` has e.g. `CCCMA` for
  `CCCma`; `data-sources/keys/DECISIONS.md`). Compared on all the 6,445
  records, the components of the ids agree with the facets but for:
  - **Model names.** The facet `model` is the name of the model (e.g.
    `CSIRO-Mk3.6.0`, the IRI of the model), the ids have the CMIP5 model id of
    the DRS (e.g. `CSIRO-Mk3-6-0`, in the IRIs of the simulations). The id is
    derived from the name (`cmip5_model_id`): each `.` replaced by `-`, except
    for `GFDL-CM2.1` (`GFDL-CM2p1`) and `INM-CM4` (`inmcm4`), the only
    exceptions in the search results, and for `BCC-CSM1.1` (`bcc-csm1-1`) and
    `BCC-CSM1.1(m)` (`bcc-csm1-1-m`), not in the search results but driving
    CORDEX-CMIP5 and UKCP18 simulations. Same IRIs as before for all the
    records. The other way round, the name of a model is given by its id
    (`cmip5_model_name`, for the sources that have only the id), so the table
    of the exceptions (`_cmip5_model_ids`) lists all the models whose name is
    not their id: those of the search results (also `ACCESS1.0`, `ACCESS1.3`,
    `CSIRO-Mk3.6.0`) and `CESM1(BGC)` (`CESM1-BGC`), `BCC-CSM1.1` and
    `BCC-CSM1.1(m)`, not in the search results (their names from the CMIP5
    conventions, not checked against ESGF). For the other models (e.g.
    `BNU-ESM`, `CCSM4`) the name is the id.
  - **Institute.** The 492 CanESM2 records have the institute `CCCma` in the
    ids and `CCCMA` in the facet `institute`. The institute is not in the IRIs
    of the simulations; the organization is the one of the facet
    (`.../organizations/CCCMA`), as before.
  - **Ids without CMOR table.** 378 of the CanESM2 ids have 8 components, with
    no CMOR table (e.g. `cmip5.output.CCCma.CanESM2.historical.6hr.atmos.r1i1p1`,
    of the table `6hrLev`). They are kept as the ids of their datasets (no two
    records of different tables have the same id); the ensemble member was
    already taken as the last component.
- **Same triples.** The refactoring gives the same triples as before (282,210).

- **Scenario based projections.** A dataset or an output is a
  `cliso:ScenarioBasedProjection` only if it refers to an emission scenario
  (`projection_types` in `mapping/esgf.jq`): those of the RCP experiments. Those
  of the historical experiment are only single or ensemble projections (they
  were scenario based too, without a scenario).

## Variables (`cmip5_variable_spec`, `cmip5_variable_iri` in `mapping/esgf.jq`)

- **Resolution to the MIP variables.** The variables are resolved to the MIP
  variables (`data-sources/cmor-tables/mapping/mip-mapping.md`) from their
  definitions in the CMIP5 CMOR tables (`config.yaml`, `cmip5.cmor_tables`),
  not just their names: e.g. a CMIP5 `tos` (in K) is the previous variable
  `.../variables/mip/cmip6/6.0.19/tos`.
- **Lookup of the definitions.** The ESGF results name a variable either by
  the key or by the `out_name` of its table entry: both are looked up. The
  entries of the table of the dataset are used or, if there are none (e.g. a
  variable of the `day` table in `cfDay`, or a table not in the CMOR tables,
  as `AmonExtras`), the entries of any table. A climatology (`monClim`) is
  defined on `time2`, the other datasets not. Of the remaining entries, only
  the table, dimensions, standard name and units on which all agree are used.
- **Several definitions.** When each of the definitions resolves to the same
  IRI, that IRI is used (no CMIP5 dataset changed with this rule, introduced
  for CORDEX-CMIP5).

## Variables not in the CMOR tables (`mapping/variables.json`)

Seven variable names of the datasets are in no edition of the CMOR tables.
Each is skipped, renamed or defined locally for its model, as given by
`mapping/variables.json` (`cmip5_dataset_variable_iri` in `mapping/esgf.jq`),
from the ESGF metadata of the datasets (long name, standard name, units):

| Variable | Model, table | Metadata | Mapping |
| --- | --- | --- | --- |
| `gridspec` | GFDL-CM2.1, CM3, ESM2G, ESM2M, `fx` | no long name, standard name `gridspec` | skipped (`skip`): grid description files, not a variable; the datasets hold no variable for it |
| `rluscs` | INM-CM4, `3hr` | "Surface Upwelling Clear-Sky Shortwave Radiation" | renamed (`renames`) to `rsuscs`: its metadata are those of `rsuscs`, the `3hr` table has no `rluscs`, and INM-CM4 publishes all the other variables of the table but `rsuscs` |
| `orograw` | CanESM2, `fx` | "Surface Altitude Unmodified", `surface_altitude`, `m` | local: the raw orography, as opposed to the surface altitude of the model (`orog`) |
| `lm` | FGOALS-s2, `fx` | "land sea mask", `land_sea_mask`, `1` | local, specialization of the CF `land_binary_mask` (an educated guess: the binary counterpart of `sftlf`; the values were not verified) |
| `rtoa` | GFDL-CM2.1, `AmonExtras` | "TOA Net Downward Radiation", `toa_net_downward_radiative_flux`, `W m-2` | local: at the top of the atmosphere, unlike `rtmt` (at the top of the model) |
| `pbp` | GFDL-ESM2M, `OyrExtras` | "Biogenic Phosphorus Production", `biogenic_phosphorus_production`, `mol m-3 s-1` | local, without CF variable: the phosphorus counterpart of `pbfe` and `pbsi` (`Oyr`); the closest CF name is vertically integrated |
| `swit` | CNRM-CM5, `3hr` | "Total Soil Wetness Index", `total_soil_wetness_index`, `1` | local, without CF variable: the soil wetness index of the ISBA land surface model |

The local variables (`local`, in the format of the CMOR tables) are mapped as
the variables of the CMOR tables (`mapping/variables.jq`, `rdf/variables.jsonld`)
as `.../variables/cmip5/<model>/<name>`, members of the collection of the
variables of the model (`.../variables/cmip5/<model>`, associated with the
model), with the label "<long name> (<name>, <model>)". The `fx` variables
depend on the geodetic dimension only. Each entry has a `note` with the
reasons.
