# Climdex/Climpact indices: decisions on sources and issues

Decisions taken in mapping the climate indices of Climdex/Climpact to the KG,
with the place where each one is applied.

## Source data

No stable structured version of the indices was found, so local copies are
kept in the repository as source, with the online sources they come from:

- **Indices** (`data/table.md`). The table of the indices in Appendix A of the
  Climpact user guide
  ([ARCCSS-extremes/climpact](https://github.com/ARCCSS-extremes/climpact),
  `www/user_guide/Climpact_user_guide.md`), the most interoperable version found
  of the Climdex page of the indices (https://www.climdex.org/learn/indices/).
  The copy is the table of the guide as released in climpact v3.2 (2024-06-21)
  and v3.3 (2025-01-31, the same table), with one more row, `ETR` (Extreme
  Temperature Range), which is not in the guide. Since commit 8c08887
  (2026-03-18) the guide has a different table (e.g. the heatwave indices of
  the different definitions as separate rows, `Tx90-HWN`, `Tn90-HWN`,
  `EHF-HWN`, ..., instead of `HWN(EHF/Tx90/Tn90)`): not adopted, as it would
  change the indices of the KG.
- **Classification by sector** (`data/by-sector.json`). The table includes the
  sectors of the indices, but incompletely: the classification is taken from
  the Climdex page of the indices by sector
  (https://www.climdex.org/learn/indices/sector/), curated manually.
- **Time grids** (`added-grids.ttl`). Written by hand: the time grids of 3 and
  6 months, used by the mapping and defined nowhere else in the KG. The unit
  `°C2` (of the indices defined on the Excess Heat Factor) was also written by
  hand (`added-units.ttl`, up to release 2.0.0): it is now the canonical unit
  `K2` of `data-sources/units`, like all the units of the indices
  (`convert_unit` gives the strings of the table, e.g. `degree-days` is `°C-days`,
  the unit `K.d`).

## Mapping (`mapping/climdex.jq`)

- **Time aggregations.** The aggregation of an index is a
  `vds:AggregationSpecification`, the class of the data ontology that is the
  range of `vds:definesAggregation` (it was `vds:Aggregation`, which no
  ontology declares, found by the validation, `shape:Class`).

- **Collection.** All the indices are members of the collection of the Climdex
  indices (`mapping/climdex.jq`): it was given only with the sectors
  (`mapping/by_sector.jq`), leaving out the indices of no sector (the heatwave
  indices and ETR).
- **Units of the parameters.** The parameters of the indices have their units
  (base temperature in °C, minimum length in days, minimum precipitation in
  mm), but for the method identifying the heatwaves.
- **Class.** The indices and their parameters are `vds:DeterministicVariable`s,
  as the CF and MIP variables, dependent the first and independent the second.

## Schemes (since release 3.0.0)

- The indices are in the concept scheme `.../climdex/indices`
  (`skos:inScheme`): a vocabulary published by a source is a concept scheme,
  a grouping made by the KG a collection (see
  `data-sources/cmor-tables/DECISIONS.md`). Until release 2.0.0 it was a
  collection (`dul:hasMember`), defined in `data-sources/collections.ttl`; the
  scheme is now made by `mapping/climdex.jq`.
- The sectors (`.../climdex/sectors`) are a concept scheme too (they were a
  `dul:Description`, which a scheme is), with their sectors in it
  (`skos:inScheme`, besides `dul:defines`), so that the restriction of the
  operations on the sectors (`skos:inScheme` the scheme,
  `data-sources/mohc-cvs/data/cv-map.json`) is satisfied by them.

## Validation

The Snakemake rules give byte-identical outputs to the JSON-LD previously kept
in the repository (`rdf/*.jsonld`, made by `map.sh`).
