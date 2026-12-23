# CORDEX domains: decisions on issues and inconsistencies

Decisions taken in mapping the CORDEX-CMIP5 domains and grids (the domain
tables of WCRP-CORDEX) to the KG, with the place where each one is applied.

## Source data

- **Repository and version.** The tables are read from the git repository
  [WCRP-CORDEX/domain-tables](https://github.com/WCRP-CORDEX/domain-tables),
  which has no tags: the version is a commit (`config/config.yaml`,
  `cordex_domains`), 26696d7 (2025-10-15), the last one with the CORDEX-CMIP5
  grids in two tables, `CORDEX-CMIP5_rotated_grids.csv` and
  `CORDEX-CMIP5_regular_grids.csv`.
- **Previous copies.** The tables previously kept in the repository
  (`raw-data/`) are those of the commits from cf7e6ca (2024-02-26) to 1a22944
  (2024-11-18). The later commits up to 26696d7 reorder the columns of the
  rotated grids (`domain_id` first) and remove "high res." from the names of
  the domains of `MNA-22i` and `EUR-11i` ("Middle East and North Africa  high
  res.", "Europe high res."), as had been done by hand in the merged table
  previously kept in the repository (`data/CORDEX-CMIP5.csv`). The other values
  are the same. The other tables previously kept (the CORDEX-CMIP6 domain
  boundaries and `CORDEX-bounding_boxes.csv`, not found in the repository) were
  not used.
- **Later layout.** Since commit 9622b1b (2026-06-15) the repository has the
  CORDEX-CMIP5 grids in a single table, `CORDEX-CMIP5_grids.csv`, with other
  column names and without the upper right coordinates (to be computed from the
  lower left coordinates, the number of points and the grid spacing). Its
  values are the same as those of 26696d7, but for two regular grids whose
  upper right coordinates in 26696d7 do not agree with their number of points:
  `CAS-44i` (upper latitude 69.75, but 133 latitudes from 17.75 with spacing
  0.5 reach 83.75) and `MED-44i` (upper longitude 51.75, but 144 longitudes
  from -20.75 reach 50.75). Not adopted for now: it would need computing the
  coordinates (with their decimal representation, part of the IRIs) and would
  change the bounding regions of those two grids. Left for further analysis.
- **Merge** (`workflow/rules/cordex_domains.smk`). The two tables are converted
  to JSON by `csvjson` (without type inference, the values are kept as strings)
  and merged in jq by column name, adding the type of the grid (`rotated`,
  `regular`) and the id of the domain (`area_id`, the first 3 characters of
  `domain_id`). The former `merge.sh` (awk) used the column positions, which
  the reordered columns would have broken.

## Mapping (`mapping/domains.jq`)

- **Port from RML.** The jq mapping reproduces the former RML mapping
  (`rml/cordex-domains.ttl`, with the function `formatCordexDomain` of
  `ws-data-rml.py`), checked against its committed output (`rdf/data.ttl`,
  1,186 triples), but for the regions below.
- **Bounding regions of the rotated grids.** The RML mapping also made, for each
  rotated grid, a region with its rotated coordinates as if they were WGS84
  coordinates (`.../WGS84/regions/rectangle/...`, 37 regions, 185 triples),
  referred to by nothing: they are not mapped. The bounding region of a rotated
  grid is a region of its rotated dimensional space, that of a regular grid a
  region of WGS84.
- **Closed polygons.** The ring of the polygon of a bounding region ends with
  its first point, as WKT requires (it had only the four corners, found by the
  validation, `shape:GeodeticRegion-closedRing`); likewise the region of the
  whole world in `data-sources/common-spacetime.ttl`. The IRIs of the regions
  are unchanged.
- **Resolutions.** The quantization of a grid (`.../quantizations/regular-angle/<degrees>`, its step on both axes,
  `dlon`, equal to `dlat` in all the grids of the tables) had its resolution as a bare `xsd:float`
  (`vds:hasResolutionValue`, degrees implied). Since release 3.0.0 it is an exact resolution with its unit
  (`vds:hasExactResolution`, an amount `value/deg/<degrees>` measured in `unitsofmeasure/deg`), from the module
  shared by the grids of all the sources (`data-sources/grids/mapping/quantizations.jq`, see
  `data-sources/grids/DECISIONS.md`). The IRIs of the quantizations are unchanged.
- **Domains.** A domain is identified by the first 3 characters of the ids of
  its grids (e.g. `EUR`), and described by the name of the domain in the
  tables (e.g. "Europe").

## Scheme of the domains (since release 3.0.0)

- The domains are in the concept scheme `.../cordex/domains`
  (`skos:inScheme`), made by `mapping/domains.jq`: a vocabulary published by a
  source (CORDEX) is a concept scheme, a grouping made by the KG a collection
  (see `data-sources/cmor-tables/DECISIONS.md`). Until release 2.0.0 it was a
  collection (`dul:isMemberOf`), defined in `data-sources/collections.ttl`.

## Grids not in the tables, and grids of the files (since 2026-12-07)

Decision of M. Ceriani (2026-12-07): the grids of the tables are checked on the output files of the regional models,
which also give the grids the tables lack (`data-sources/grids/check`, see `data-sources/grids/DECISIONS.md`; results
in `data-sources/grids/check/report.md`).

- **Supplementary grids** (`mapping/supplementary-grids.json`, merged with the tables by
  `workflow/rules/cordex_domains.smk`). Three domains of the ESGF records are not in the tables, so their 361
  datasets and outputs (283 datasets, 78 outputs) had no grid: each has its grid there, with its source.
  - `ARC-22` (CanRCM4, CCCma): rotated, pole 0.0° 6.55°, 232 × 266 points 0.22° apart from -22.99° -24.31°. Inferred
    from `ARC-44` (the same pole, the step halved, the same region) and read on the files of CanRCM4 (the copy of
    NOAA PSL, `Projects/iccdata3/CanRCM4/ARC-22`, as the ESGF data node of the files did not answer).
  - `SAM-20` (Eta, INPE): regular, 355 × 390 points 0.2° apart from -100.0° -50.0°. No document stating it was found
    (searched 2026-12-07; the documentation of Eta at INPE gives only "20 km"): read on the files.
  - `AUS` (the statistical downscaling BOM-SDM of the Bureau of Meteorology): regular, 886 × 691 points 0.05° apart
    from 112.0° -44.5°. Not stated by a document either (searched 2026-12-07; the National Hydrological Projections,
    GMD 17, 2755, 2024, give only "~5 km"): read on the files.
- **Grids of the files** (`mapping/rcm-grids.json`, made by `data-sources/grids/check/integrate_cordex.py`). Of the
  137 groups of files (domain, institute, regional model) of the ESGF records, 81 were read (68 on 2026-12-06/07, 2
  more on 2026-12-09, 11 more on 2026-12-21): 50 are on the grid of their domain, 31 are not. A domain and regional model whose files are not on the grid of the domain has its own
  grid, `cordex/grids/<domain>/<rcm_name>` (e.g. `AUS-44/WRF360J`), part of the same domain, and the simulations and
  datasets of the institutes whose files were read refer to it (`data-sources/cordex-cmip5/mapping/cordex-datasets.jq`, `cordex_grid_iri`). The differences:
  - another pole (`AUS-44` WRF360J and WRF360K, 147.63° 60.31° in place of 141.38° 60.31°; `CAM-22`, `CAM-44`
    CRCM5, 113.975° 75.75° in place of 113.98° 75.74°);
  - fewer or more points, or a shifted first point, on the rotated coordinates of the domain (`AUS-44` WRF360L,
    `CAM-44` RCA4, `NAM-22` and `NAM-44` CRCM5 and CanRCM4) or on the regular grid of the domain (`AUS-44i`);
  - a map projection in place of rotated coordinates (`ARC-44` RRCM, polar stereographic; `CAM-44` RegCM4-3,
    Mercator; `CAS-44` and `MNA-44` RegCM4-3, rotated Mercator; `EUR-44` ALADIN52 and ALARO-0, Lambert conformal
    conic), all with steps of 50 km; and, read on 2026-12-09, `SEA-22` RegCM4-3 and RegCM4-7 of RU-CORE, Mercator
    with steps of 25 km (253 × 191 points, 89.49° to 146.51° E, 14.81° S to 26.96° N; the files of RegCM4-3 have
    no grid mapping, but their x, y and the 2-D coordinates of their points are those of the files of RegCM4-7,
    whose grid mapping is Mercator, origin 118° E 6.5° N). A projected grid is a grid of WGS84 with an exact
    resolution in metres (its step: 50,000 or 25,000) and
    an approximate bounding region, the rectangle of longitudes and latitudes that its points cover (from their
    2-D coordinates); its projection and parameters are in its comment.
  - read on 2026-12-21, on the copies of the NA-CORDEX archive of NCAR (below): WRF of NCAR and UA, Lambert conformal
    conic (origin 46° N 97° W, standard parallels 35° and 60° N), 297 × 281 points 25 km apart on `NAM-22` and
    148 × 140 points 50 km apart on `NAM-44` (the same grid for the two institutes); RegCM4 of ISU and NCAR on
    `NAM-44`, oblique Mercator (origin 46° N 97° W), 166 × 138 points 50 km apart; REMO2015 of GERICS on `NAM-22`,
    305 × 255 points on the rotated coordinates of the domain from -33.55° -28.07° (not 310 × 260 from
    -33.99° -28.51°); CRCM5 of UQAM on `NAM-22`, 340 × 320 points (not 310 × 260), and RegCM4 on `NAM-22`, 334 × 278
    points 25 km apart, of ISU on a rotated Mercator with origin 46.5° N, of NCAR on an oblique Mercator with origin
    46° N (the same x, y; the latitudes and longitudes of the points 0.5° apart): these two are conflicts (next point).
  When several institutes ran the same regional model on a domain and their files disagree (`conflicts`; none on
  2026-12-07 and 2026-12-09), the grid of the domain was kept until 2026-12-21. Since 2026-12-21 two: `NAM-22` CRCM5
  (OURANOS 340 × 300 points, UQAM 340 × 320, both from -33.99°, the second 2.2° further south) and `NAM-22` RegCM4
  (ISU and NCAR, above). A grid named by the domain and the model only cannot serve two institutes on two grids.
  **Decision of M. Ceriani (2026-12-21):** in a conflict, each institute whose files are not on the grid of the
  domain has a grid of its own, `cordex/grids/<domain>/<rcm_name>/<institute>` (`by_institute` in
  `mapping/rcm-grids.json`; e.g. `NAM-22/CRCM5/OURANOS`, `NAM-22/CRCM5/UQAM`, `NAM-22/RegCM4/ISU`,
  `NAM-22/RegCM4/NCAR`), and its simulations and datasets refer to it; an institute on the grid of the domain stays
  on it, and the grids without conflict keep their IRIs (`integrate_cordex.py`, `cordex_grid_iri` in
  `data-sources/cordex-cmip5/mapping/cordex-datasets.jq`). The grid of the files of OURANOS on `NAM-22`, since 4.0.0
  `cordex/grids/NAM-22/CRCM5`, is now `cordex/grids/NAM-22/CRCM5/OURANOS`; its old IRIs (`.../ds`,
  `.../specialization`) stay described, with `owl:deprecated true` and `dcterms:isReplacedBy` the new ones, until the
  next major release (`renamed_grids` in `mapping/domains.jq`), as the grid of UKCP18 replaced in 4.2.0.
- **Copies of the NA-CORDEX archive** (2026-12-21). The ESGF records give the files of NA-CORDEX on
  `data.meteo.unican.es` (503 on 2026-12-06/07/09/21) and, for REMO2015 of GERICS, on `esgf1.dkrz.de` (404). NCAR keeps
  the output of the NA-CORDEX runs in its own archive (NSF NCAR GDEX, dataset d316009,
  <https://gdex.ucar.edu/datasets/d316009/>, OPeNDAP on `tds.gdex.ucar.edu`, `files/d316009/raw`): the output of each
  run on its native grid, concatenated by run, frequency and variable, with the global attributes of the CORDEX
  files (institute, model, version). The monthly `tas` of the runs of the institute of each group were read there
  (`data-sources/grids/check/extra-candidates.json`, as the copies of CanRCM4 at NOAA PSL). They are on the grids of
  the files of ESGF: the four groups already read on ESGF or at NOAA PSL (`NAM-22` OURANOS CRCM5 and CCCma CanRCM4,
  `NAM-44` UQAM CRCM5 and CCCma CanRCM4), read again there, have the same axes, points, steps and pole.
- **Not differences.** A pole at latitude 90° with another longitude (0° in place of 180°: `AFR-44` RACMO22T and
  CRCM5) leaves the points where they are; a file without its grid mapping but with the rotated coordinates of
  the domain (`AFR-44`, `ARC-44`, `EAS-44` HIRHAM5) has the coordinates of the domain (not so a file with x, y in
  metres and no grid mapping, such as `SEA-22` RegCM4-3 of RU-CORE: it is on a map projection). Both are noted in the report, and the grid of the domain kept.
- **Not read.** 69 groups, whose data nodes did not answer on 2026-12-06/07 (`esgf1.dkrz.de` and ICTP: 404;
  `data.meteo.unican.es` and others: 503; DWD and IITM: expired certificates, not bypassed), keep the grid of their
  domain, unverified (listed in the report). Tried again on the evening of 2026-12-07 (`read_grids.py` with the
  previous readings, action 51 of the paper): the same 69 groups failed with the same answers (DKRZ 404 also on
  `esgf3.dkrz.de` for the same paths); the readings are unchanged. Tried again on 2026-12-09: 2 groups read
  (`SEA-22` RU-CORE RegCM4-3 and RegCM4-7, on `esg-dn1.ru.ac.th`, which answered 503 before; both on a grid of their
  own, above); 67 still not read, with the same answers (`esgf1.dkrz.de`, ICTP, IPSL and CEDA: 404;
  `data.meteo.unican.es` and CNRM: 503; DWD: expired certificate; IITM: self-signed certificate). None of these groups
  has a copy on another data node: the index of NCI (with the shards of CEDA, DKRZ, IPSL, LiU and NOAA), searched on
  2026-12-09 for the files of each group, gives no replica, and only two groups with files on a second data node of
  their own (`EUR-11` CLMcom CCLM4-8-17 also on `esgf.dwd.de`, `NAM-22` UQAM CRCM5 also on `cordexesg.dmi.dk`), which
  do not answer either.
  Tried again on 2026-12-21: the same answers from the same nodes, and still no replica in the index of NCI. ICTP
  (`esgf-ictp.hpc.cineca.it`, 10 groups) now serves CMIP6 only; IPSL (`vesg.ipsl.upmc.fr`, 2 groups) redirects to
  `esgf.ipsl.fr`, which does not have the files either (404); the THREDDS of `esgf1.dkrz.de` and `esgf3.dkrz.de` answer
  404 at their root. 10 groups of `NAM-22` and `NAM-44` were read on the copies of the NA-CORDEX archive (above), and
  `EUR-11` MOHC HadREM3-GA7-05 on the archive of CEDA, which has the same files as `esgf.ceda.ac.uk` (the same paths,
  versions and names, `https://dap.ceda.ac.uk/thredds/dodsC/badc/cordex/data/cordex/output/...`, registered users
  only: a CEDA access token, as for UKCP18; `data-sources/grids/check/extra-candidates.json`): on the grid of
  `EUR-11`. 56 not read. The archive of CEDA has CORDEX output of MOHC only.
  Tried again on 2026-12-23: none of the 56 read, and the index of NCI lists the same data nodes for each. The
  same answers as on 2026-12-21, but for `data.meteo.unican.es` (6 groups): 404 in place of 503, its THREDDS gone
  (404 also at the root of `/thredds/`; the front page of the server, changed on 2026-12-22, answers without its
  back end), whether retired or moved is not known. The groups of the NA-CORDEX archive, read on the copies of NCAR,
  are not affected.
- **Unread files of a model whose grid was read.** Decision of M. Ceriani (2026-12-09): the grid read on the files
  of an institute is that of its simulations only (`institutes` in `mapping/rcm-grids.json`); the simulations of
  another institute with the same model on the same domain, whose files were not read, keep the grid of the domain,
  unverified. Two cases: `NAM-22` CRCM5 of UQAM (on the grid of the files of OURANOS from 4.0.0 to 4.2.0, back on the
  grid of `NAM-22`; its files, read on 2026-12-21, are on a third grid, its own since then: a conflict, above) and `SEA-22` RegCM4-7 of ICTP (9 runs; the grid of RU-CORE applies to RU-CORE only)
  (`data-sources/cordex-cmip5/mapping/cordex-datasets.jq`, `cordex_grid_iri`). 
- **Outputs pooling runs on different grids.** Decision of M. Ceriani (2026-12-09): an output depends on one spatial
  grid only, as several would count as several spatial dimensions. An output that pools runs on different grids (of
  a driving ensemble, an ensemble, an experiment or the experiments of a domain) is on the grid of the domain; one
  whose runs are all on the same grid keeps it (`consolidation/CORDEX-pooled-grids.ru`, once all the records are
  loaded, as the mapping maps each page of the search results on its own). On the build of 2026-12-09, 50 outputs:
  the 34 outputs of experiments that pooled the grids of the domain and of its regional models since 4.0.0, the 4 of
  `SEA-22` with its new grids, and 12 ensembles that pool runs of two institutes (6 of CRCM5 on `NAM-22`, 6 of
  RegCM4-7 on `SEA-22`). On the build of 2026-12-22, with the grids read on 2026-12-21, 52 outputs: the same
  38 of experiments, those of `NAM-22` and `NAM-44` now pooling more grids, and 14 ensembles, the 12 above (those of
  CRCM5 on `NAM-22` now pool the grids of OURANOS and of UQAM) and 2 of RegCM4 on `NAM-22` (the grids of ISU and of
  NCAR).
