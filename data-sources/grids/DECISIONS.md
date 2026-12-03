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
- **Grids with different steps on the two axes** (`grid_quantizations`, input as an entry of
  `data-sources/cmip5/mapping/model-grids.json`; e.g. N216, 0.8333° × 0.5556°, and most CMIP5 grids, e.g. 1.875° ×
  1.25°): the grid adopts up to three quantizations, an approximate quantization of `geodetic` (by the nominal
  resolution, if given, otherwise by the coarser step, so that the queries on the resolution of a grid find it), and
  a quantization of each axis with a step, on `dimensions/geodetic-long` and `dimensions/geodetic-lat`, exact unless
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
  amount in degrees.
- **UKCP18** (`ukcp18/mapping/spatial-grids.jq`): OSGB 60, 25, 12 and 5 km grids exact in metres; N216, global 60 km,
  2.2 km approximate in metres. N216 also has the steps of its axes, approximate: 432 longitudes and 324 intervals
  of latitude (the Met Office N*n* grids have 2*n* longitudes and 1.5*n* intervals of latitude, as N96, 192 × 145 points,
  and N48, 3.75° × 2.5°, in IPCC AR5 WG1 Table 9.A.1), 0.8333° × 0.5556°. The regional splits (countries, regions, river basins) are sets of regions, not
  regular grids: no quantization.
- **UKCP18, EuroCORDEX datasets** (`ukcp18/mapping/simulations.jq`): the datasets taken from CORDEX-CMIP5 (and their
  historical and scenario parts) had no spatial grid (12,578 datasets in release 2.0.0); they now depend on the grid
  of the CORDEX-CMIP5 datasets they come from, `cordex/grids/EUR-11/ds`.
- **CORDEX-CMIP5 datasets of the domains AUS, ARC-22 and SAM-20** (361 datasets in release 2.0.0: AUS 265, of
  BOM-SDM; ARC-22 51; SAM-20 45): no grid, as their domains are not in the domain tables pinned
  (`config/config.yaml`, `cordex_domains`). Left without grid until a source of their grids is pinned.
- **CMIP5 simulations** (`simulations/<id>/geodetic-grid`): the ESGF records of the snapshot give only the bounding
  box (CMIP5 has no `nominal_resolution`): the quantizations are those of the atmospheric grid of the model, from a
  table curated from IPCC AR5 WG1 Table 9.A.1 (`data-sources/cmip5/mapping/model-grids.json`, see
  `data-sources/cmip5/DECISIONS.md`).
