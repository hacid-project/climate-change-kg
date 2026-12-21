# Observational datasets: what could be added to the KG

Assessment of 2026-12-21 (no change to the KG yet). Since CliSO 3.1 (in the KG since 4.4.0), the KG has the
terms for observational datasets (`cliso:ObservationalDataset`), their production (`cliso:InSituObservation`,
`cliso:RemoteSensing`, `cliso:GriddedObservationalAnalysis`, `cliso:Reanalysis`) and the bias correction of
projections against them (`cliso:BiasCorrection`, `cliso:hasReferenceDataset`); see `cliso/examples/observations.ttl`.
The KG of 4.4.0 has no instance of them (SPARQL endpoint, 2026-12-21: 0 `cliso:ObservationalDataset`, 0
`cliso:BiasCorrection`).

The starting point is the bias-corrected projections that the KG already describes, then the sources that would bring
further observational datasets, in order of priority.

## 1. The bias-corrected projections of the KG: NARCliM and AWAP

**What the KG has.** 324 CORDEX-CMIP5 datasets of the variables `pr-bc`, `tasmax-bc`, `tasmin-bc` (KG variables
`data/variables/cordex/pr-bc` etc., derived from `pr`, `tasmax`, `tasmin`): UNSW, WRF360J and WRF360K, driven by
ACCESS1-0, ACCESS1-3, CanESM2 (r1i1p1), historical, rcp45, rcp85, domains AUS-44 and AUS-44i, frequencies day, mon, sem
(2 × 3 × 3 × 2 × 3 × 3 = 324), all of version 20210629, published by esgf.nci.org.au. Checked on the endpoint,
2026-12-21. `data-sources/cordex-cmip5/DECISIONS.md` notes that the ESGF metadata say nothing of the bias correction and
that the NetCDF attributes could not be read.

**What the files say.** The attributes can now be read through OPeNDAP at esgf.nci.org.au (`.das` of the files,
checked 2026-12-21 on three files: `pr-bc` and `tasmax-bc` AUS-44, `pr-bc` AUS-44i, all CCCma-CanESM2, historical,
UNSW-WRF360J, day, 1951):

- variable attribute `bias_correction`: "bias corrected using AWAP and regionalisation (when not enough data
  available). Correction factor based on Piani et al. (2010), Theor. Appl. Climatol.";
- global attribute `comments`: "Bias corrected variables using Piani et al. (2010), Theor Appl Climatol. Using gamma
  distributions [precipitation] / gaussian distributions [temperature]. Input file was: .../pr-fl/... [precipitation] /
  .../tasmax/... [temperature] and the script was: ./biascorr_prec_NARCliM_AWAP_GRIDPOINTS.py /
  ./biascorr_temp_NARCliM_AWAP_GRIDPOINTS.py and the correction period was: 1990-2009. The regions file was:
  .../regions14_AWAP_bothPDF_on_WRFgrid_NARCliM_d01.nc";
- an extra variable `AWAP_qualitymask` ("Mask to define areas where AWAP might be unreliable");
- global `acknowledgement`: NARCliM Expansion (1.5), citing Evans et al. 2020, *Climate Dynamics*,
  [10.1007/s00382-020-05459-0](https://doi.org/10.1007/s00382-020-05459-0).

So, for each of these datasets:

| Element | Value | Status |
|:--|:--|:--|
| Reference dataset | AWAP (Australian Water Availability Project) gridded daily precipitation, maximum and minimum temperature | stated in the files |
| Reference period | 1990–2009 | stated in the files (three checked) |
| Method | Piani, Haerter, Coppola (2010), *Theor. Appl. Climatol.* 99:187–192, [10.1007/s00704-009-0134-9](https://doi.org/10.1007/s00704-009-0134-9): parametric distribution mapping, gamma (precipitation) or Gaussian (temperature) distributions, with regionalisation where AWAP has too few data | stated in the files; DOI checked 2026-12-21 |
| Input | `pr-fl` for `pr-bc`; `tasmax`, `tasmin` for `tasmax-bc`, `tasmin-bc` (same simulation, day) | stated in the files |
| Version of AWAP used | not stated | **unknown** |

Two side results for the mapping:

- **`pr-fl` is "filtered precipitation"** (its `Comment`: "Filtered precipitation. All events above
  0.0138888888889mm were filtered and the maximum of the 8 surrounding grid cells is assigned instead"), and it is the
  input of `pr-bc`. This settles the doubtful case of `DECISIONS.md` ("the meaning of the suffix is not documented"):
  the label could be "Filtered Precipitation" instead of "Precipitation, Variant fl".
- The attributes are not fully consistent: the AUS-44i `pr-bc` file says `CORDEX_domain "AUS-44"`, and the
  `rotated_pole` of the `-bc` files has `dx_m 9783.618` where `pr-fl` has `48918.09`. Not relevant to the KG, but a
  reason not to read the domain from the attributes.

**AWAP.** The Bureau of Meteorology's gridded analyses of station data (0.05°), now called AGCD v1 ("known previously
as AWAP"); AGCD started in September 2020 and replaced AWAP
([BoM, About AGCD maps and grids](https://www.bom.gov.au/climate/austmaps/about-agcd-maps.shtml), checked 2026-12-21).
A DOI exists for a snapshot of AGCD/AWAP v1.0.1 (1900–2022): [10.25914/hjqj-0x55](https://doi.org/10.25914/hjqj-0x55)
(found via [CARDAT data inventory](https://cardat.github.io/data_inventory/awap_agcd_grids.html), **not checked at
the source**). It is a later snapshot than the one used for NARCliM (bias correction run in 2020). The science
reference is Jones, Wang, Fawcett (2009), *Australian Meteorological and Oceanographic Journal* 58:233–248 (**authors
and DOI not verified**); the CSIRO AWAP products ask to cite Raupach et al. 2009, 2012
([AWAP readme](https://eo-data.csiro.au/projects/awap/doc/AWAP_readme_v9.txt)).

**Proposed RDF** (sketch; IRIs to decide), following `cliso/examples/observations.ttl`:

```turtle
<data/observations/awap> a cliso:GriddedObservationalAnalysis ;
    rdfs:label "AWAP gridded analysis (Bureau of Meteorology)"@en ;
    vds:hasOutput <data/observations/awap/pr> , <data/observations/awap/tasmax> , <data/observations/awap/tasmin> .

<data/observations/awap/pr> a cliso:ObservationalDataset ;
    rdfs:label "AWAP daily precipitation"@en ;
    vds:isSpecializationOfVariable mip:pr ;           # and the AWAP grid (0.05°) and Australia, as regions
    dcterms:source <https://doi.org/10.25914/hjqj-0x55> .

# the reference: AWAP restricted to the correction period (a VDS specialization, so that no new property is needed)
<data/observations/awap/pr/1990-2009> a cliso:ObservationalDataset ;
    vds:isSpecializationOfVariable <data/observations/awap/pr> ;
    vds:hasApproximateRegion <.../regions/1990-01-01T00:00:00Z-2010-01-01T00:00:00Z> .

<data/bias-corrections/narclim/cordex.output.AUS-44.UNSW.CCCma-CanESM2.historical.r1i1p1.WRF360J.v1.day.pr-bc>
    a cliso:BiasCorrection ;
    vds:hasInput  <data/datasets/cordex.output.AUS-44.UNSW.CCCma-CanESM2.historical.r1i1p1.WRF360J.v1.day.pr-fl> ;
    vds:hasOutput <data/datasets/cordex.output.AUS-44.UNSW.CCCma-CanESM2.historical.r1i1p1.WRF360J.v1.day.pr-bc> ;
    cliso:hasReferenceDataset <data/observations/awap/pr/1990-2009> ;
    dcterms:references <https://doi.org/10.1007/s00704-009-0134-9> .
```

To decide:

- **Granularity**: one bias correction per daily `-bc` dataset (108), with `mon` and `sem` as aggregations of the daily
  one (not stated in the files: to check), or one per (simulation, variable).
- **Reference period**: as above (a specialization of the reference dataset), or a new CliSO property (e.g.
  `cliso:hasReferencePeriod`; `vds:hasBaselineRegion` has domain `vds:Anomaly`, so it does not fit).
- **Method**: a link to the MOHC method "Quantile mapping" (parametric) of `data-sources/mohc-cvs` (property to
  choose, as for `dul:associatedWith` of the methods), or only the reference to the paper.
- **Evidence for all 324 datasets**: the attributes were read on three files. A small rule could read the `.das` of
  one file per dataset (324 requests, a few kB each) and record `bias_correction` and `comments`, so that the period
  and the input are checked rather than assumed. The `.das` is not part of the ESGF harvest, so it would be pinned as a
  snapshot (e.g. on Zenodo), as the other sources.

Effort: small (hand-written Turtle for AWAP, a jq mapping or a SPARQL update for the 324 links). This is the
recommended first step.

## 2. HadUK-Grid (Met Office, CEDA): the observations of UKCP18

None of the UKCP18 collections in the KG (`land-cpm`, `land-derived`, `land-gcm`, `land-indices`, `land-prob`,
`land-rcm`; `data-sources/ukcp18/analysis/stats-all.json`) is bias-corrected. HadUK-Grid is, however, the
observational counterpart of UKCP18: it is distributed on the same grids and aggregations as UKCP18 (1 km, 5 km,
12 km, 25 km, 60 km, administrative regions, river basins, countries) "to allow for comparison to data from UKCP18
climate projections" (abstract of the CEDA records).

- **Source**: the public CEDA catalogue API (JSON, no login):
  `https://api.catalogue.ceda.ac.uk/api/v2/observations.json/?title__icontains=HadUK-Grid` returns 73 records
  (checked 2026-12-21): 8 products × versions v1.0.0.0 to v1.3.2.ceda (1836–2025), each "citable" (with a DOI), plus
  "latest provisional data". The records give abstract, lineage, time period, phenomena, responsible parties.
- **Link to the KG**: HadUK-Grid datasets on the UKCP18 grids (12, 25, 60 km, regions, river basins, countries) can
  depend on the same grid variables the KG already has for UKCP18; the variables (tasmax, tasmin, tas, rainfall, ...)
  map to MIP/CF variables as for UKCP18.
- **Bias-corrected UKCP18 products that would then have their reference in the KG** (none is in the KG):
  - CEDA record 46151, *Bias-corrected 1 km hourly UKCP18 Local precipitation and air temperature, Great Britain,
    1980–2080* (state "preview", not yet published, checked 2026-12-21): CDF-t (ibicus), trained December 1990 –
    November 2010 against **CEH-GEAR1hr v2** (precipitation) and **HadUK-Grid v1.3.1** (temperature), 16 members,
    RCP8.5; Zha, He, Lowe, *Journal of Hydrology* (submitted).
  - CEDA records 46355 and 46356 (preview): *UKCP18 CPM ready for debiasing* and *HadUK-Grid resampled to 2.2 km as
    reference for debiasing* (tasmax, tasmin, precipitation, December 1980–2021).
  - Two bias-corrected sets of the UKCP18 12 km regional projections (12 members; quantile mapping, and ISIMIP3BASD),
    Reyniers et al., *ESSD* 17, 2113 (2025), data on Zenodo
    ([10.5281/zenodo.8223024](https://doi.org/10.5281/zenodo.8223024),
    [10.5281/zenodo.6337381](https://doi.org/10.5281/zenodo.6337381),
    [10.5281/zenodo.6320707](https://doi.org/10.5281/zenodo.6320707)); found via
    [ESSD](https://essd.copernicus.org/articles/17/2113/2025/) and
    [CRU](https://crudata.uea.ac.uk/cru/data/ukcp/ukcp18bc.htm), 2026-12-21; **reference dataset not checked**
    (probably HadUK-Grid).

  The methods of these products (quantile mapping, ISIMIP3BASD, CDF-t, scaled distribution mapping) are all methods
  of the MOHC vocabulary already in the KG.

Effort: medium (a new source with a pinned snapshot of the catalogue records, a jq mapping). It also gives the
HACID tasks on observations (`for-hacid-dss/tasks.json`: observation type, selection criteria, observation analysis)
real datasets to point to.

## 3. CORDEX-Adjust (ESGF): bias-adjusted EURO-CORDEX, with the reference in the identifiers

ESGF project `CORDEX-Adjust`, not in the KG (`config/config.yaml` harvests only CMIP5 and CORDEX-CMIP5). At the NCI
index (2026-12-21): 1,218 datasets, EUR-11 (705), EUR-44 (419), EUR-25 (94); variables `prAdjust`, `tasAdjust`,
`tasmaxAdjust`, `tasminAdjust`, `rsdsAdjust`, `sfcWindAdjust` (already MIP variables of the KG, e.g.
`variables/mip/cmip5/prAdjust`). The facet `bias_adjustment` gives institution, method, reference dataset and period:

| `bias_adjustment` | Datasets |
|:--|--:|
| v1-SMHI-DBS45-MESAN-1989-2010 (and v1a, v2) | 216 (+16, +16) |
| v1-SMHI-DBS45-EOBS12-1981-2010 | 200 |
| v1-IPSL-CDFT22-WFDEI-1979-2005 | 110 |
| v1-METNO-QMAP-EOBS12-1981-2010 | 108 |
| v1-IPSL-CDFT22-ERA5-1980-2018 | 94 |
| v1-IPSL-CDFT22s-MESAN-1989-2005 (and v1a, v2) | 90 (+10, +5) |
| v1-IPSL-CDFT21-WFDEI-1979-2005 | 89 |
| v1-TUC-MSBC-EOBS12-1981-2010 (and v2) | 80 (+12) |
| v1-LSCE-IPSL-CDFt-EOBS10-1971-2005 | 73 |
| v1-METNO-QMAP-MESAN-1989-2010 | 36 |
| v1-IPSL-CDFT22-ERA-Interim-1979-2005 | 22 |
| v1-IPSL-CDFT22-WFDEI-HELIOCLIM-1985-2005 | 22 |
| v1-IPSL-CDFT22s-WFDEI-1979-2005 (and v1a, v2) | 17 (+1, +1) |

Seven reference datasets: E-OBS (v10, v12), MESAN (EURO4M), WFDEI, WFDEI + HelioClim, ERA-Interim, ERA5: a gridded
observational analysis, a regional reanalysis, a bias-adjusted reanalysis and two global reanalyses, i.e. all the
production types of CliSO. Method and period are in the facet, so the bias corrections can be mapped without reading
the files (the facets of the CEDA and DKRZ indices were not reachable on 2026-12-21; NCI only).

Effort: larger. It needs CORDEX-Adjust in the ESGF harvest (`esgf-metadata-harvest`, a new pinned Zenodo version),
a mapping (close to the CORDEX-CMIP5 one, plus the parsing of `bias_adjustment`), and the seven reference datasets
written by hand. It is the source that would give the KG most bias corrections with a stated reference.

## Not recommended now

- **obs4MIPs** (ESGF): 85 datasets at the NCI index (2026-12-21), mostly satellite clouds and radiation (CALIPSO,
  ISCCP, ESA CCI Cloud, ...), with 47 variables; useful for model evaluation, not related to the bias-corrected
  projections. `ana4MIPs`: no dataset at the NCI index.

## Summary of the decisions to take

1. Add AWAP and the 324 bias corrections of NARCliM (recommended first): granularity, reference period, method link,
   and whether to pin the `.das` attributes as a source.
2. Relabel `pr-fl` as "Filtered Precipitation" (`mapping/local-variables.json`, `DECISIONS.md`).
3. Add HadUK-Grid from the CEDA catalogue (and, when published, the bias-corrected UKCP18 Local).
4. Extend the ESGF harvest to CORDEX-Adjust.
5. Whether CliSO needs a property for the reference period of a bias correction.
