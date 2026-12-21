# Spatial grids: decisions

Decisions taken in describing the quantizations of the spatial grids of the KG (the regular division of a grid in
cells, `vds:adoptsQuantization`) and their resolutions, with the place where each one is applied. The grids are not a
source of their own: they are the grids of the CORDEX domains (`data-sources/cordex-domains`), of UKCP18
(`data-sources/ukcp18/mapping/spatial-grids.jq`) and of the CMIP5 simulations (`data-sources/cmip5`). The
quantizations are made by one jq module, `mapping/quantizations.jq`, put in the library path of the mappings that use
it (`jq -L data-sources/grids/mapping`, `GRIDS_MODULE` in `workflow/rules/grids.smk`). Survey of release 2.0.0 and
decisions of M. Ceriani: 2026-12-03.

## Until release 2.0.0

The resolutions of the grids were given in three forms, with three schemes of IRIs:

| Grids | Quantization | Resolution |
|:--|:--|:--|
| CORDEX domains | `dimensions/geodetic/quantizations/regular-angle/<degrees>` | `vds:hasResolutionValue "0.11"^^xsd:float` (degrees implied, no unit) |
| UKCP18, OSGB and global grids | `geodeticgrid/km/<n>` | `vds:hasResolution` an amount `value/m/<metres>` |
| UKCP18, 2.2 km grid | `ukcp18/grids/rotated-WGS84/2.2km/discretization` | `vds:hasResolution` an amount `value/m/2200` |
| CMIP5 simulations | none | none |

The global N216 grid of UKCP18 (0.83° × 0.56°, about 60 km at mid-latitudes) and the global 60 km grid were stated as
exact 60 km grids.

## Quantizations and resolutions (`mapping/quantizations.jq`)

Since release 3.0.0 (the IRIs of the quantizations of UKCP18 change):

- **IRIs.** A quantization is under the dimension it divides:
  `dimensions/<dimension>/quantizations/regular-<kind>/<n>[/approximate]`, with `<dimension>` one of `geodetic`,
  `geodetic-long`, `geodetic-lat`, `<kind>` `angle` (`<n>` in degrees) or `distance` (`<n>` in metres), and
  `/approximate` for an approximate resolution (below). The IRIs of the CORDEX quantizations are unchanged
  (`dimensions/geodetic/quantizations/regular-angle/0.11`); those of UKCP18 change (`geodeticgrid/km/12` is now
  `dimensions/geodetic/quantizations/regular-distance/12000`, the `discretization` of the 2.2 km grid is now
  `.../regular-distance/2200/approximate`). The same quantization is one node, whichever grids adopt it.
- **Description.** A `vds:SimpleRegularBinning`, based on the dimension it divides (`vds:basedOnDimensionalSpace`),
  with a label and a comment.
- **Resolution: an amount with its unit**, `value/deg/<n>` or `value/m/<n>` (`dul:Amount`, with the number
  `dul:hasDataValue` as `xsd:decimal` and the unit `vds:isMeasuredIn`, `unitsofmeasure/deg` or `unitsofmeasure/m`, the
  canonical units of `data-sources/units`), as VDS 2.2.0 gives the resolutions the range `dul:Amount`. The bare number
  (`vds:hasResolutionValue`) is no longer used for the spatial grids (the time quantizations keep their duration,
  e.g. `P1M`).
- **Exact or approximate** (`vds:hasExactResolution`, `vds:hasApproximateResolution`, sub-properties of
  `vds:hasResolution`). A resolution is exact when the cells are of that size: the CORDEX grids (in degrees, on the
  rotated or regular frame of the domain) and the OSGB grids of UKCP18 (in metres on the projection). It is approximate
  when the size is nominal: the global N216 grid and the global 60 km grid of UKCP18 (60 km, the cells are of
  constant angle, so their size in metres varies with latitude) and the 2.2 km grid on rotated pole coordinates (the
  grid is in degrees, about 0.0198°, of which 2.2 km is the nominal size). The approximate quantization has its own
  IRI (`/approximate`), as it is not the same binning as the exact one of the same number.
- **A resolution in metres for every grid** (`angle_to_distance`, `geodetic_quantizations`; proposed by M. Ceriani,
  2026-12-04): a quantization of `geodetic` in degrees, exact or approximate, comes with an approximate quantization
  of `geodetic` in metres, adopted by the same grids (e.g. EUR-11: `.../regular-angle/0.11` and
  `.../regular-distance/12200/approximate`), so that a query can filter all the grids on one unit (CQ11). The size in
  metres of a step is its length along a great circle (the equator, a meridian, or the equator of a rotated grid) of
  a sphere of the mean radius of the Earth (6,371,008.8 m, IUGG): the longest side a cell can have (on a regular
  grid, the cells are narrower in longitude away from the equator), rounded to three significant figures (the length
  of a degree on the ellipsoid varies by about 1%). E.g. 0.11°, 12,200 m; 0.44°, 48,900 m; 1.875°, 208,000 m. The
  2.2 km grid of UKCP18 (0.0198°) gives the same 2,200 m. The grids given in metres by their source keep their
  resolution (the nominal 60 km of N216 and of the global grid of UKCP18, the ~200 km of GFDL-CM3), and the
  quantizations of each axis have none in metres (in longitude it varies with latitude). The approximate quantization
  in metres is the same node for every grid with that number, whether computed or nominal.
- **Grids with different steps on the two axes** (`grid_quantizations`, input as an entry of
  `data-sources/cmip5/mapping/model-grids.json`; e.g. N216, 0.8333° × 0.5556°, and most CMIP5 grids, e.g. 1.875° ×
  1.25°): the grid adopts up to four quantizations, an approximate quantization of `geodetic` (by the nominal
  resolution, if given, otherwise by the coarser step, so that the queries on the resolution of a grid find it; with
  its approximate quantization in metres if in degrees), and a quantization of each axis with a step, on `dimensions/geodetic-long` and `dimensions/geodetic-lat`, exact unless
  the step is approximate. A grid with the same exact step on both axes (or the same approximate one) adopts one
  quantization of `geodetic`. `shape:Grid-quantization` allows up to three. To be improved: the exact resolution of
  the geodetic quantization stated directly as a pair of amounts (VDS has no such property yet).
- **Steps that are not exact.** A step is approximate when the source rounds it (e.g. 0.9° for the 0.942° of the
  finite-volume grid of CCSM4, 1.9° for the 180/94° of IPSL-CM5A-LR) or states it as approximate, when the grid is
  not equally spaced on that axis (the Gaussian latitudes of the spectral models), and when it is not a finite
  decimal (N216: 360/432° and 180/324°, written 0.8333 and 0.5556).

## Grids of the sources

- **CORDEX domains** (`cordex-domains/mapping/domains.jq`): the step of every grid in the domain tables is the same
  on both axes (`dlon` = `dlat`), so one exact quantization of `geodetic`, as before, with the resolution now an
  amount in degrees, and its approximate quantization in metres (0.11°, 12,200 m; 0.125°, 13,900 m; 0.22°, 24,500 m;
  0.44°, 48,900 m; 0.5°, 55,600 m).
- **UKCP18** (`ukcp18/mapping/spatial-grids.jq`): OSGB 60, 25, 12 and 5 km grids exact in metres; N216, global 60 km,
  2.2 km approximate in metres. N216 also has the steps of its axes, approximate: 432 longitudes and 324 intervals
  of latitude (the Met Office N*n* grids have 2*n* longitudes and 1.5*n* intervals of latitude, as N96, 192 × 145 points,
  and N48, 3.75° × 2.5°, in IPCC AR5 WG1 Table 9.A.1), 0.8333° × 0.5556°. The regional splits (countries, regions, river basins) are sets of regions, not
  regular grids: no quantization.
- **UKCP18, EuroCORDEX datasets** (`ukcp18/mapping/simulations.jq`): the datasets taken from CORDEX-CMIP5 (and their
  historical and scenario parts) had no spatial grid (12,578 datasets in release 2.0.0); they now depend on the grid
  of the CORDEX-CMIP5 datasets they come from, `cordex/grids/EUR-11/ds`.
- **CORDEX-CMIP5 datasets of the domains AUS, ARC-22 and SAM-20** (361 single projections in releases 2.0.0 and
  3.0.0: 283 datasets and 78 simulation outputs; AUS 265, of BOM-SDM; ARC-22 51; SAM-20 45): no grid until release
  3.0.0, as their domains are not in the domain tables pinned (`config/config.yaml`, `cordex_domains`). Since
  2026-12-07 their grids are in `data-sources/cordex-domains/mapping/supplementary-grids.json`, each with its source
  (see `data-sources/cordex-domains/DECISIONS.md`).
- **CMIP5 simulations** (`simulations/<id>/geodetic-grid`): the ESGF records of the snapshot give only the bounding
  box (CMIP5 has no `nominal_resolution`): the quantizations are those of the atmospheric grid of the model, from a
  table curated from IPCC AR5 WG1 Table 9.A.1 (`data-sources/cmip5/mapping/model-grids.json`, see
  `data-sources/cmip5/DECISIONS.md`), checked against and integrated with the output files since 2026-12-07 (below).

## Stated grids checked on the data files (since 2026-12-07)

Decision of M. Ceriani (2026-12-07), lifting that of 2026-12-03 that no metadata of the KG come from the data files:
the grids are those **stated** by documents (the CORDEX domain tables, IPCC AR5 WG1 Table 9.A.1, the documentation
of UKCP18), **verified** on the data files, which also **integrate** them where the documents are silent or wrong.
The tools, their inputs and outputs are in `check/` (`check/README.md`); the results in `check/report.md`.

- **What is read.** The horizontal coordinate axes of one sample file per group (per CMIP5 model; per CORDEX-CMIP5
  domain, institute and regional model), with their grid mapping (the rotated pole), through OPeNDAP: no data.
  The files are sampled from the file records of the pinned ESGF metadata harvest (the same input as the KG); copies
  of the same files outside ESGF are used only where no ESGF data node answers (`check/extra-candidates.json`).
- **Not in the build.** The data nodes come and go (several no longer serve the files they still list), so the
  check is a curation step run by hand: its results (`check/observed-grids.json`) are committed, with the date of each
  reading, and the build reads only the curated tables.
- **Verify.** A stated step agrees with the files when the files have that step (exact: evenly spaced to 1e-4°, and
  spanned exactly by a decimal of at most five places; approximate: within 5%); a CORDEX grid agrees when the files
  have its kind of coordinates (rotated with the same pole, or regular), its number of points, its first point and
  its step (to 0.005° on the coordinates, 0.001° on the step).
- **Integrate.** Where no document states the grid, that of the files is taken (the CMIP5 models given by AR5 only
  as a spectral truncation, or not at all; the CORDEX domains AUS and SAM-20); where a stated step is more than 5%
  off, the step of the files replaces it; where a stated exact step is not exact on the files, it becomes
  approximate; where a stated approximate step is exact on the files, it becomes exact; where a nominal resolution
  was stated for want of the steps, the steps of the files replace it. Each change is recorded per model or grid
  (`check` in `model-grids.json`, `source` in `supplementary-grids.json`).
- **The grid of the data.** The KG describes the grid on which the data are, i.e. that of the output files: e.g.
  GFDL-CM3 runs on a C48 cubed sphere (~200 km in AR5), but its output is on a 2.5° × 2° grid.
- **Grids of the files of a regional model.** Where the files of a CORDEX-CMIP5 regional model are not on the grid of
  their domain (another pole, other points, or a map projection), that model on that domain has its own grid
  (`data-sources/cordex-domains/mapping/rcm-grids.json`, 19 on 2026-12-07, 21 since 2026-12-09, 24 since 2026-12-21; see
  `data-sources/cordex-domains/DECISIONS.md`). A projected grid (polar stereographic, Mercator, Lambert conformal
  conic; x and y in metres) is a grid of WGS84 with an exact resolution in metres (its step on the plane of the
  projection) and an approximate bounding region (`vds:hasApproximateBoundingRegion`, the rectangle of longitudes and
  latitudes that its points cover): the KG does not model map projections.
- **Not checked:** the groups whose data nodes did not answer keep their stated grid, unverified (listed in
  `check/report.md`).
- **UKCP18, checked on 2026-12-08** (`check/ukcp18-check.json`; the files are on CEDA, for registered users: read
  with a CEDA access token, see `check/README.md`, "UKCP18"). One to three sample files of each of the 11 groups of
  files on a spatial grid (collection, domain, resolution). All agree with the stated grids: the OSGB grids of 5, 12,
  25 and 60 km are the British National Grid (EPSG:27700: transverse Mercator, origin 49° N 2° W, false easting
  400 km, false northing -100 km, the Airy 1830 ellipsoid) with exactly those steps; the 2.2 km grid is on the rotated
  pole 177.5°, 37.5°, with 0.02° in the interior; the 12 km grid of `land-rcm eur` is EUR-11 without its three outer
  cells on each side (418 × 406 of 424 × 412 points); `land-derived uk n216` is a window of N216 (25 × 22 points);
  the global means of `land-prob` (`glb`) have no horizontal axes. Remarks, with the changes they lead to (proposed
  the same day; **Decision of M. Ceriani (2026-12-08)**: apply them, as proposed; in `spatial-grids.jq`, for the next
  release; the check, rerun on the changed grids, agrees):
  - the files of the global projections (`land-gcm global 60km`) are on the whole N216 grid (432 × 324 points,
    0.8333° × 0.5556°), which the KG describes as `ukcp18/grids/N216`, while it gives them another grid,
    `ukcp18/grids/WGS84/60km` (a global grid of WGS84, about 60 km): **give them N216**, and declare the other grid
    deprecated. Applied: the key `global` `60km` of `spatial-grid-map.json` is N216; `ukcp18/grids/WGS84/60km` stays
    described, so that its IRI keeps resolving, with `owl:deprecated true` and `dcterms:isReplacedBy` N216;
  - the OSGB grids reach beyond the region that bounds them approximately in the KG (the area of use of OSGB36,
    -9.01° to 2.01° E, 49.75° to 61.01° N): their points go from about -13.1° to 4.6° E and 48.8° to 61.0° N (the
    60 km grid; the 5 km grid from -12.8° to 3.4° E and 49.3° to 60.5° N): **give each OSGB grid the rectangle of
    longitudes and latitudes of its points** as its approximate bounding region (as for the grids of the regional
    models on a map projection, above). Applied: the rectangles (lower left and upper right corners, rounded outwards
    to 0.01°) are `-12.78,49.31:3.41,60.53` (5 km), `-13.14,48.68:4.66,60.96` (12 km), `-12.62,48.83:4.59,60.58`
    (25 km) and `-13.14,48.78:4.45,60.96` (60 km), from the coordinates of the files in the National Grid (the
    inverse transverse Mercator of the Ordnance Survey, which gives the 2-D latitudes and longitudes of the 5, 25 and
    60 km files to 4 decimals); OSGB36 itself keeps its area of use;
  - the 2.2 km grid is stretched at its edges (steps up to 0.036°): **say so in its comment** (its resolution stays
    approximate, 2.2 km). Applied.
  Not a difference: the grids of the Met Office Unified Model (2.2 km, EUR-11 in UKCP18, N216) are on a spherical
  Earth of radius 6,371,229 m, which the KG does not model (its rotated and regular grids are based on WGS84, as for
  CMIP5 and CORDEX-CMIP5). Found on the way: the attributes of 72 files of `land-cpm` (`wsgmax10m`, daily, v20220131,
  regional splits `country` and `river`) give the resolution `2.2km`; the mapping takes the resolution from the file
  name, so they are in the series of their regional split (checked on the endpoint, 2026-12-08).
