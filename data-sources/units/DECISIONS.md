# Units of measure: decisions

Decisions taken in describing the units of measure of the KG, with the place where each one is applied. The units
are not a source of their own: they are the units of the variables of all the sources (CF standard names, CMOR tables,
CORDEX, UKCP18, Climdex, UK-CRI), and of the amounts of the resolutions of the grids.

## Canonical units (`mapping/unit-table.json`)

Until release 2.0.0 each source minted a unit of measure for each unit string it used,
`unitsofmeasure/<string, percent-encoded>`, labelled by the string, in its own graph: 159 units, several of them the
same unit written differently (`degC`, `degree_C`, `°C`; `day`, `days`; `1`, `1.0`; `kg m-1 s-1`, `kg s-1 m-1`;
`m3 s-1`, `m³⋅s⁻¹`), some of them not units at all (`day of year (1 = January 1st)`, `proportion of time`,
`events/year`). Since the next release (3.0.0), the KG has **one unit for each UCUM code**
([Unified Code for Units of Measure](https://ucum.org/)): 134 units.

- **The table** (`mapping/unit-table.json`, curated, one unit per line): for each unit, its UCUM code (`ucum`), the
  unit strings of the sources that denote it (`notations`), the same unit of QUDT (`qudt`, the local name in
  `http://qudt.org/vocab/unit/`, or null) and the dimension vector of the quantities it measures (`dimension`, in the
  notation of QUDT). The strings are those of release 2.0.0 (KG of 2026-12-03): a new string of a source is added to
  the notations of its unit, or as a new unit.
- **IRIs.** `unitsofmeasure/<UCUM code, percent-encoded>` (e.g. `unitsofmeasure/kg.m-2.s-1`, `unitsofmeasure/Cel`,
  `unitsofmeasure/%25`): the IRIs of most units change (`unitsofmeasure/kg%20m-2%20s-1` is now
  `unitsofmeasure/kg.m-2.s-1`). A unit string that is not in the table keeps the IRI of the string (see the shapes
  below).
- **Description** (`mapping/units-jsonld.jq`, `rdf/units.jsonld`, in the graph `https://w3id.org/climate-change-kg/data`
  of the common entities): a unit is a `vds:UnitOfMeasure` (VDS 2.2.0: a unit of measure of DUL that is a
  dimensional space), labelled by its UCUM code, with the code (`qudt:ucumCode`), the strings of the sources
  (`skos:notation`), the unit of QUDT (`skos:exactMatch`) and its physical dimension (`vds:basedOnDimensionalSpace`).
  The units are described once: the mappings of the sources only refer to them (`mapping/units.jq`), instead of each
  describing the units it uses in its own graph.
- **Normal form of the codes.** The factors as in the most frequent string of the unit, separated by `.`, with
  negative exponents rather than `/` (`mm.d-1` for `mm/day`), the positive factors first (`m2.W-1` for `W-1 m2`), and a
  power of ten as `10*<n>` (`10*-3` for `1e-3` and `0.001`). Two strings are the same unit if they have the same
  factors in any order (`kg m-1 s-1`, `kg s-1 m-1`). Repeated factors are not combined: `W m-2 m-1` (a spectral
  irradiance, per metre of wavelength) is `W.m-2.m-1`, not `W.m-3` (a power per volume, also in the KG), and `kg kg-1`,
  `mol mol-1`, `m3/m3` are kept as ratios, not reduced to `1`, as QUDT does (`W-PER-M2-M`, `KiloGM-PER-KiloGM`).
- **Strings that are not plain units** (`OVERRIDE` of the script that drafted the table, see below):
  - `°C-days` (degree days, UK-CRI and Climdex), `degC-1`, `degC2`, `°C2`, `degC kg m-2`, `kg degree_C m-2`: in UCUM
    the degree Celsius (`Cel`) cannot be multiplied or raised to a power, so a product with it, which is about
    temperature differences, is in kelvin: `K.d`, `K-1`, `K2`, `K.kg.m-2`. `degC`, `degree_C` and `°C` alone are
    `Cel`.
  - `day of year (1 = January 1st)` (UK-CRI): `d`, the unit of the day numbers (the origin, January 1st, is in the
    notation, not in the unit).
  - `proportion of time` (UK-CRI): `1`, a fraction.
  - `events/year`, `days/year`, `months/year` (UK-CRI): `a-1`, `d.a-1`, `mo.a-1`.
  - `mm/period` (UK-CRI, Total Precipitation): `mm`, the precipitation accumulated over the period of the index.
  - `1e-3 kg m-2`, `1e-3 kg s-1` (CF, CMOR tables): `g.m-2`, `g.s-1`, the units of QUDT with the same value.
  - `pH`: `[pH]`, the UCUM unit. `psu` (practical salinity, CMOR tables): `{psu}`, a dimensionless UCUM annotation, the
    same as `PSU` of QUDT. `dBZ` (radar reflectivity, CF): `dB{Z}`, decibels with an annotation; not matched to QUDT,
    whose `DeciB_Z` is the acoustic Z-weighting.
  - `degree_east`, `degree_north`, `degree`, `degrees` (CF, UKCP18): `deg`; the direction is in the notation.
- **QUDT** (version 3.5.4, `http://qudt.org/vocab/unit/`, checked 2026-12-03). A unit is matched to the QUDT unit
  (not deprecated) with the same UCUM code, or with the same factors (the codes of QUDT normalized as above):
  120 of the 134 units. Where several QUDT units match, the one whose code is exactly the same, then the shortest name
  (`KiloGM-PER-M2-SEC` rather than its duplicate `KiloGM-PER-SEC-M2`). Matched by hand: `1` to `UNITLESS`, `10*-3`,
  `10*-6`, `10*-9`, `10*-12` to `PPTH`, `PPM`, `PPB`, `PPT` (the same values; UCUM also has them as `[ppth]`...), and
  `{psu}` to `PSU`. Without a QUDT unit (14): `10*-3.s-1`, `m2.s`, `10*6.km2`, `hPa-1`, `10*3.km3`, `MJ.m-1.s-1`,
  `kg.kg-1.s-1`, `m.s-1.d-1`, `m2.s-3`, `mo.a-1`, `dB{Z}`, `kg.m-3.m-1`, `km-2.s-1`, `mm.mo-1`. The physical dimension
  of each matched unit was checked against the dimension vector of QUDT.
- **Physical dimensions** (66). Each unit is based on (`vds:basedOnDimensionalSpace`) the dimensional space of the
  quantities of its dimension, `dimensions/physical/<QUDT dimension vector>` (e.g.
  `dimensions/physical/A0E0L-2I0M1H0T-1D0`, "Quantities of dimension L-2 M T-1"), a `vds:Continuum` the same as
  (`skos:exactMatch`) the dimension vector of QUDT (`http://qudt.org/vocab/dimensionvector/...`). The dimension
  vectors, rather than the quantity kinds of QUDT: a unit has one dimension, but many quantity kinds (the metre:
  length, height, depth, wavelength, ...). The dimension of time (`dimensions/physical/A0E0L0I0M0H0T1D0`, of the
  durations) is not related to the dimension `dimensions/time` of `common-spacetime.ttl` (the continuum of the
  instants and intervals of time).
- **Drafting.** The table was drafted from the units of release 2.0.0 by a script (a converter of the unit strings to
  UCUM codes, with the exceptions above, and a matcher of the codes to QUDT), then reviewed; it is now edited by hand.

## Variables and amounts (mappings of the sources)

- **No `vds:hasUnitOfMeasure` on the variables.** The unit of measure of a variable is the dimensional space its
  values are on (`vds:hasValuesOn`), as VDS 2.2.0 states: the two properties had the same value on every variable
  (7,028 in release 2.0.0), and `vds:hasUnitOfMeasure` is now only the parent of `vds:adoptsUnitOfMeasure`
  (dimensional spaces) and `vds:isMeasuredIn` (regions).
- **Amounts.** The resolutions of the grids (`value/m/<n>` and `value/deg/<n>`, `dul:Amount`) are measured in
  (`vds:isMeasuredIn`) the unit `unitsofmeasure/m` or `unitsofmeasure/deg` (`grids/mapping/quantizations.jq`).
- **Units not in the table.** A mapping that meets a unit string that is not in the table writes its node, with the
  IRI of the string and the string as label and notation (`unknown_unit_node` of `mapping/units.jq`): the shape
  `shape:UnitOfMeasure-ucum` warns about it (no UCUM code), and the string should be added to the table.
- **Analysis of UKCP18.** The check of the units of the UKCP18 datasets against those of their MIP variables
  (`ukcp18/analysis/variables-check.jq`) compares canonical units: spellings of the same unit are no longer other
  units.
