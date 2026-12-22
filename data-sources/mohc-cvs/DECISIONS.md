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
- **Links to other indices** (`LinkToCLIMDEX` with `CLIMDEXRelation`, `LinkedIndicators` with
  `LinkedIndicatorRelation`): `identicalTo` is `vds:isEquivalentTo`, `relatedTo` is `dul:isRelatedToConcept`,
  `derivedFrom` is `vds:derivedFromVariable`. **Shared identities** (since release 3.0.0, action 17 of the
  paper's further actions): when several indices of a group with different definitions are each `identicalTo` the
  same index, they are mapped as `relatedTo`. `vds:isEquivalentTo` is a subproperty of
  `vds:isLinearTransformationOf`, which is symmetric and transitive, so the indices of the group would become
  linear transformations of each other, which they are not. This is the case of the UK-CRI River Flood indices
  with return periods of 2, 5 and 10 years, each `identicalTo` the Climate-ADAPT River Flood (3 links). The UK-CRI
  Frost Days and Road Accident Risk are both `identicalTo` Climdex `FD` with the same definition ("Days with Tmin
  below 0°C"), and stay equivalences: they are equivalent to each other too.

- **Variants.** Each variant of an index (`Variants`: absolute, change, relative change, each with its
  reference periods) is a variable, derived from the previous variant (`vds:derivedFromVariable`); the first one
  has the IRI of the index. Some indices repeat the same variant (two or three `absolute` variants without
  reference, e.g. `Tropical Nights`, `Cold Weather Alert`: 9 indices of UK-CRI), which got the same IRI, so that the
  index was derived from itself; the repeated variants are now mapped once (by IRI). Checked by
  `shape:Derivation` (`shapes/variables.ttl`).

- **Space of the values.** An index with a unit of measure has its values on
  it (`vds:hasValuesOn`), as the CF and MIP variables and the Climdex indices.
- **Dimensions.** The indices (and their variants) were typed
  `vds:DependentVariable` without saying what they depend on (114 indices up
  to release 2.0.0). They now depend on `dimensions/geodetic` and
  `dimensions/time`, as the Climdex indices: all are values at a place (a
  cell, a station, a river reach, a coast) over a period (a year, a season, a
  return period); the depth of the ocean indices (dissolved oxygen, pH) is
  fixed.
- **Class.** The indices are also `vds:DeterministicVariable`s, as the CF and
  MIP variables: a value for each place and period.

- **Labels of schemes and collections.** The schemes of the indices and their
  collections are labelled with the name of the scheme (`mapping/indices.jq`),
  the schemes of the values with their id in words (`mapping/cvs.jq`); the
  operations grouping the others (`CaseOperation`, `HandleCase`) and
  `CreateCase`, without description in the source, have one
  (`mapping/operations.jq`).

## Schemes of the indices (since release 3.0.0)

- The indices of a group (ETCCDI, Climate-ADAPT, Copernicus-CCS, UK-CRI) are
  in its concept scheme (`.../<group>`, `skos:inScheme`). Until release
  2.0.0 they were also members of a collection with the same members
  (`.../<group>/indices`), removed: a vocabulary published by a source is a
  concept scheme, a grouping made by the KG a collection (see
  `data-sources/cmor-tables/DECISIONS.md`). The collection of the standard
  indices (`.../indices`, consolidation) has the indices of the four schemes
  and of the Climdex scheme.
- The MOHC sectors are in their scheme (`.../mohc/sectors`, `skos:inScheme`),
  besides being defined by it (`dul:defines`), as the values of the other
  schemes.

## Methods (`mapping/methods.jq`)

- **Operations a method applies to** (`ApplicableToOperations`, since the next
  release, 3.0.0; before, the key was not in the JSON-LD context and the link
  was dropped): `dul:associatedWith` from the method (`dul:Method`) to the
  operation (`dnswf:Operation`), 102 links of 58 methods to 15 operations.
  Not `dul:isRelatedToConcept` (domain and range `dul:Concept`: the methods
  would be inferred concepts) nor `dul:usesConcept` (a method can apply to a
  task it does not itself use or know of): the generic association, until a
  more precise property is defined (e.g. in DnS Workflows). The operation names
  are turned into IRIs as in `mapping/operations.jq` (also splitting on `-` and
  `/`, e.g. `ApplyAdditionalSpatialAndOrTemporalDownscaling`); the IRIs of the
  methods are unchanged.
- **Names fixed in the data** (`data/methods.json`): `Apply data
  preprocessingn` (Bias correction) is `Apply data preprocessing`;
  `Uncertainty quantification application` (Standard deviation), which is not
  an operation, is `Quantify uncertainty` (the operation of that name;
  inferred, to confirm with the Met Office co-authors).

## Definitions (`mapping/hazards.jq`, `mapping/methods.jq`)

- **Definitions of the hazard types and methods** (since the release after
  4.3.0; before, the keys were not in the JSON-LD contexts and were dropped,
  while the definitions of the indices were mapped):
  `Definition` is `skos:definition` (in English), as for the indices; 40 of
  the 41 hazard types (all but `Flooding`) and 59 of the 60 methods (all but
  `Statistical analysis`, added later; see below) have one.
- **Sources of the definitions** (`DefinitionSource` of a hazard type, one
  string; `DefinitionSources` of a method, a list): `dcterms:source`, to the
  URLs they give (43 for the 40 hazard types, 70 for 56 methods). The strings of
  the methods are often references (e.g. `Cannon et al. (2015)
  https://doi.org/...`), may join two sources (`... + ...`) or say how the
  definition was adapted (`(modified to remove references to raster
  processing)`): only their URLs are kept (trailing `).,;` removed), the rest
  of the text is not mapped. Three methods have no source.
- **Aliases of the hazard types** (`Aliases`): `skos:altLabel` (in English),
  as the `Alias` of the methods; 4 hazard types have them.

## Notes, related types, levels and links (`mapping/hazards.jq`, `mapping/methods.jq`)

Since the release after 4.3.0 (decisions of M. Ceriani, 2026-12-14); before,
these keys were dropped as the definitions were.

- **Notes of the experts on the hazard types** (`Commentary`, 12):
  `skos:note` (in English); they say mostly which indices indicate the hazard.
  Two referred to the order of the rows in the spreadsheet, and are reworded
  in the data: `Flash drought` ("All indices above", that is the indices of
  hydrological and agricultural drought, which are those of `Flash drought`)
  and `Ecological drought` ("Could be any of the indices associated with
  drought (as above)": "with the other types of drought"). The URLs of the
  works they cite are also `dcterms:references` (4, of 3 hazard types); the
  text is kept whole.
- **Note of curation** (`Flash flooding`, "Everything related to flooding can
  be put as associated. Flash flooding should not have direct links to
  indices!"): a note on the curation, not on the hazard, so `skos:editorialNote`
  (the key is `EditorialNote` in the data).
- **Types of flooding a flash flood can be** (`RelatedTo` of `Flash flooding`,
  "Fluvial, pluvial, coastal flooding"): a list of hazard types in the data,
  `Fluvial flooding`, `Surface water flooding` (alias `Pluvial flooding`) and
  `Coastal inundation` (alias `Coastal flooding`), and
  `dul:isRelatedToConcept` to them (hazard types are DUL concepts). As
  `cliso:hasIndicator` is a sub-property of `dul:isRelatedToConcept`, the
  concepts related to a hazard type include its indices: they are told apart
  by their type.
- **`OverarchingType`** (only `Flash flooding`, of itself): that a flash flood
  can be any of the other types of flooding. Not mapped: a flash flood is a
  specialization of flooding, and the hazard type can be used together with
  the other types without a specific characterization; the related types
  above say which.
- **Statistical analysis** (`Category` "Statistical analyses" of 9 of the 12
  top-level methods): a missing level of the hierarchy, so a new method,
  `methods:StatisticalAnalysis` ("Statistical analysis"), specialization of
  the root and specialized by the nine, in the data (`Category` removed). The
  IRIs of the nine are unchanged; the methods are 61 with the root (were 60).
  It has no definition yet.
- **When a method is applied** (`Usage`, 15): `skos:scopeNote` (in English).
  The two lines of `Threshold analysis` are joined. The `Usage` of `Quantile
  regression` is an example of use with its reference (`Example: Haugen et al.
  (2019) https://doi.org/...`): `skos:example` (the key is `Example` in the
  data, without the prefix "Example: "), and its URL also `dcterms:references`.
- **Items of Wikidata** (`WikidataRefs`, 10 methods): `skos:closeMatch` to the
  entity (`http://www.wikidata.org/entity/Q...`), an object property as SKOS
  defines it (SKOS is imported), not `skos:exactMatch`: most
  items are the statistic that the method computes (e.g. `Mean`, Q19033,
  arithmetic mean; `Thresholds`, Q3754024, critical value) or, for three, the
  field it belongs to (descriptive statistics, time series analysis,
  uncertainty quantification), not the method itself. The pages of the items
  are also among the sources of the definitions.
- **Not mapped**: `OverarchingType` (above).

## Validation

The Snakemake rules give byte-identical outputs to the JSON-LD previously kept
in the repository (`rdf/*.jsonld`, made by `map.sh`).
