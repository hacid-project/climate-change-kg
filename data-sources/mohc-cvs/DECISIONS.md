# Met Office Hadley Centre controlled vocabularies: decisions

Decisions taken in mapping the controlled vocabularies (indices, hazards,
methods, operations) to the KG.

## Source data

- **Curated files as source.** The vocabularies are data collected and curated
  manually within the project. They were first kept in shared spreadsheets,
  exported to CSV, converted to JSON and cleansed by scripts; then it was
  decided that the cleansed JSON files in `data/` would be the source of truth,
  and later updates were made there (e.g. the operation to select climate
  models, commits cd7f9c7 and 0da6e7b, and the global warming levels,
  53e3ea7). The spreadsheet exports, the conversion and cleansing scripts and
  their statistics were therefore removed (they remain in the git history, up
  to commit 8f1041e).
- **Schemes of the values** (`data/cv-map.json`). Mapped to the schemes of the
  KG (`mapping/cvs.jq`), and read by the mapping of the operations
  (`mapping/operations.jq`, as `$cv_map`) for the values of their parameters.

## Variables (`mapping/indices.jq`)

- **Associated variables.** The variables an index is derived from
  (`AssociatedVariables`) are MIP variables (`.../variables/mip/<name>`),
  except for the CF standard names (e.g. the sea levels of the Climate-ADAPT
  indices `ExtremeSeaLevel` and `RelativeSeaLevelRise`,
  `sea_surface_height_above_geoid`), which are CF variables
  (`.../variables/cf/<name>`): a name is a CF standard name if it is in the CF
  standard name table of the KG
  (`data-sources/cf-standard-names/data/standard-names.json`).
- **Names fixed in the data** (`data/indices.json`): `mrso ` (with a trailing
  space, in `DaysAboveFieldCapacity` and `SoilMoisture`) is `mrso`, and `tmin`
  and `tmax` (the minimum and maximum temperature indices) are the MIP
  variables `tasmin` and `tasmax`. The original text of the sources
  (`_AssociatedVariable`) is kept.

- **Variants.** Each variant of an index (`Variants`: absolute, change, relative change, each with its
  reference periods) is a variable, derived from the previous variant (`vds:derivedFromVariable`); the first one
  has the IRI of the index. Some indices repeat the same variant (two or three `absolute` variants without
  reference, e.g. `Tropical Nights`, `Cold Weather Alert`: 9 indices of UK-CRI), which got the same IRI, so that the
  index was derived from itself; the repeated variants are now mapped once (by IRI). Checked by
  `shape:Derivation` (`shapes/variables.ttl`).

- **Space of the values.** An index with a unit of measure has its values on
  it (`vds:hasValuesOn`), as the CF and MIP variables and the Climdex indices.

- **Labels of schemes and collections.** The schemes of the indices and their
  collections are labelled with the name of the scheme (`mapping/indices.jq`),
  the schemes of the values with their id in words (`mapping/cvs.jq`); the
  operations grouping the others (`CaseOperation`, `HandleCase`) and
  `CreateCase`, without description in the source, have one
  (`mapping/operations.jq`).

## Validation

The Snakemake rules give byte-identical outputs to the JSON-LD previously kept
in the repository (`rdf/*.jsonld`, made by `map.sh`).
