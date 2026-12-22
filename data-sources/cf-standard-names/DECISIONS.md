# CF standard names: decisions on issues and inconsistencies

Decisions taken in mapping the CF standard name table (version 95,
`data/cf-standard-name-table.xml`) to the KG, with the place where each one is
applied.

## Source data

- **Table.** The XML of the table is downloaded from cfconventions.org, in the
  version of `config/config.yaml`. The site is published from the GitHub
  repository `cf-convention/cf-convention.github.io`, which has the same file
  (checked for version 86): its URL can be configured instead
  (`cf_standard_names.url`), e.g. where cfconventions.org is not reachable.
- **Conversion to JSON.** The XML is converted by `xq` (of the Python package
  `yq`), a standard tool, with the conventions of xmltodict: attributes as keys
  prefixed by `@` (e.g. `@id`), the text of the elements without attributes as
  strings, empty elements as `null`, repeated elements as arrays (always for
  `entry` and `alias`, `--xml-force-list`). The JSON previously kept in the
  repository was made with a tool not recorded, with other conventions
  (attributes as plain keys, empty elements as empty strings).
- **Version.** Version 95, the latest (previously 86, which lacks a standard
  name of the current MIP variables,
  `isotope_ratio_of_2H_to_1H_in_sea_water_excluding_solutes_and_solids` of
  `sw2H`, added in version 90).
- **Names of the table** (`data/standard-names.json`, rule
  `cf_standard_names_list`): the names of the entries and of the aliases, read
  by the mappings that link variables to the CF variables only by names of the
  table (the CMOR tables, `variables_jsonld`, and the MOHC indices).

## Variables (`mapping/standard-names.jq`)

- **Entries that are also aliases.** In version 95 (as in 86), two names are both an entry
  and an alias of another entry:

  | Name | Units | Alias of | Units |
  | --- | --- | --- | --- |
  | `convective_precipitation_rate` | `m s-1` | `lwe_convective_precipitation_rate` | `m s-1` |
  | `ocean_volume` | `m3` | `sea_water_volume` | `m3` |

  The entries are left out and the names kept only as aliases (mapped as the
  same as the entry they are aliases of), as done by hand in the previous JSON
  (commit 0b585c8): mapping both would make the same IRI a variable of its own
  and the same as (`owl:sameAs`) another one. The rule applies to any name that
  is both, in any version.
- **Missing values.** The entries without units (17, mostly of string-valued
  quantities, e.g. `region`, `platform_name`) have no units of measure, and those
  without a description (16) no comment, as in the former RML mapping. One of
  them, `volume_fraction_of_oxygen_in_sea_floor_sediment_pore_water`, is a
  volume fraction, so presumably `1`: left as in the table.
- **Alias of several entries.** `surface_carbon_dioxide_mole_flux` is the
  alias of two entries, `surface_downward_mole_flux_of_carbon_dioxide` and
  `surface_upward_mole_flux_of_carbon_dioxide`: the name is deprecated because
  it does not tell the direction of the flux, so it is the same as neither. It
  is kept as alternative label of both, without `owl:sameAs` (before, the two
  names were taken as one, giving a variable with a malformed IRI and no type,
  found by the validation, `shape:Resource`). A variable with this standard
  name would be linked to a CF variable that is not described: none has it.
- **Class.** The variables are `vds:DeterministicVariable`s, as those of the
  CMOR tables, and `vds:IndependentVariable`s: a standard name is a quantity,
  not a variable on given dimensions (decision of M. Ceriani, 2026-12-22;
  up to release 4.4.0 they were neither dependent nor independent). The MIP
  variables specializing them are dependent, on the dimensions of their table.

## Scheme of the version (since release 3.0.0)

- The CF variables are in the concept scheme of the version of the table
  they come from (`.../data/vocabularies/cf-standard-names/<version>`,
  `skos:inScheme`), with its version (`dcat:version`), date
  (`dcterms:issued`, the date of `last_modified`) and file
  (`dcterms:source`); the table is an abstract resource
  (`.../vocabularies/cf-standard-names`, `dcat:Resource`) with that version
  as its only and current version (`dcat:hasVersion`,
  `dcat:hasCurrentVersion`), as the editions of the CMOR tables (DCAT 3
  versioning, see `data-sources/cmor-tables/DECISIONS.md`). Until release
  2.0.0 they were members of the collection `.../variables/cf`, removed.
  The aliases (`owl:sameAs` an entry) are not in the scheme.

## Links to the NERC Vocabulary Server (since release 3.0.0)

- **Concepts of P07.** Each CF variable is the same as (`skos:exactMatch`)
  its concept in the collection P07 ("Climate and Forecast Standard Names") of
  the NERC Vocabulary Server (NVS, maintained by the British Oceanographic Data
  Centre for the CF Standard Names Committee), e.g. `air_temperature` and
  `http://vocab.nerc.ac.uk/collection/P07/current/CFSN0023/`. The identifiers
  of P07 are opaque codes (`CFSN0023`, `ZM49JDO0`), so the concepts are joined
  by their label (`skos:prefLabel`, the standard name), among those not
  deprecated (`owl:deprecated "false"`). Action 15 of the paper notes.
- **A table in the repository** (`mapping/nvs-p07.json`: standard name to
  identifier, with the version of P07 and the date of the check), as for the
  QUDT units (`data-sources/units`): NVS serves only the current version of
  P07, so the build does not download it. The table is regenerated, when the
  version of the CF table changes, by `snakemake cf_standard_names_p07_update`
  (Turtle of the collection, `mapping/nvs-p07.rq` with Jena `sparql`,
  `mapping/nvs-p07-table.jq`), which fails if P07 is at another version than
  `config/config.yaml` or if a name has two current concepts; the mapping fails
  if the table is of another version than the CF table.
- **Checked on 2026-12-04** (P07 version 95, dated 2026-09-16, as the CF
  table): P07 has 5,100 current concepts and 613 deprecated ones. Each of the
  5,095 entries mapped to CF variables has exactly one current concept (5,095
  distinct links). All 600 aliases are in P07: 597 as deprecated concepts, 3
  current (`convective_precipitation_rate` and `ocean_volume`, the names that
  are both an entry and an alias, above, and `vertical_drainage_amount_in_soil`).
  Two current concepts of P07 are in no version of the table read
  (`cloud_longwave_emissivity`, `CF12N192`; `atmosphere_mass_content_of_nitrogen_dioxide`,
  `CF12N82`). Not verified: why NVS keeps these three as current.
- **Aliases are not linked**: they are the same as (`owl:sameAs`) their entry,
  which is linked; their deprecated concepts in P07 would add nothing.
- **The version** of the table has `rdfs:seeAlso` the collection
  (`http://vocab.nerc.ac.uk/collection/P07/current/`).
- **Validation:** `shape:CFVariable` (`shapes/variables.ttl`, warning): a CF
  variable is the same as exactly one concept of P07.

## Validation of the port from RML

The jq mapping reproduces the triples of the former RML mapping
(`rml/cf-standard-names.ttl`, on the CSV of the entries made by
`ws-data-rml.py`) as committed (`rdf/data.ttl`, 29,510 triples) and of the
former jq mapping of the aliases (`mapping/aliases.jq`, `rdf/aliases.jsonld`,
1,144 triples), now merged in the same mapping, but for the class of the variables, then
`vds:Variable` (the RML mapping had been changed to
`vds:DeterministicVariable` without regenerating the output).
