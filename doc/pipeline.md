# The workflow in detail

How each step of the workflow (`workflow/Snakefile`, `workflow/rules/`) builds its part of the knowledge graph. The
[README](../README.md) says how to run it; the decisions taken on each source are in its `DECISIONS.md`
(`data-sources/<source>/DECISIONS.md`).

## Consolidation

The rule `consolidate` (`workflow/rules/consolidate.smk`), run on the outputs of `mapping`, builds the KG with the
[Apache Jena](https://jena.apache.org/) command-line tools (which must be on the `PATH`), in four steps:

1. `consolidate_load`: the files of each graph listed in `graph_names.csv` (path or glob pattern, graph name, skip)
   are loaded into a new TDB2 dataset, `kg/tdb2-loaded` (`config/config.yaml`, `consolidate.loaded_location`; `kg/`
   is not tracked), with `tdb2.tdbloader` (`workflow/scripts/consolidate_load.py`, which writes the graphs and their files
   in `kg/load.json`);
2. `consolidate_updates`: the loaded dataset is copied to `kg/tdb2` (`consolidate.location`), and the SPARQL updates
   listed in `consolidation_updates.csv` (in `consolidation/`) are applied to the copy in their order with
   `tdb2.tdbupdate`, seeing the union of the named graphs as the default graph. The loaded dataset is left as it is, so
   that a change in the updates reruns them from it, without loading the RDF files again;
3. `metadata`: the description of the KG as a dataset is built (`kg/export/void.ttl`), with the results of its
   validation, and loaded as a named graph (see [Metadata](#metadata) and [Validation](#validation)); its key figures
   are computed too (`kg/metadata/figures.json`);
4. `consolidate_export`: the dataset is exported as N-Quads, `kg/export/kg.nq.gz`, with `tdb2.tdbdump`.

**What belongs in the updates.** An update is only for what a run of a mapping cannot give, as it needs data that the run
does not see: of other sources, or of the same source but mapped in other runs (e.g. the CORDEX-CMIP5 datasets, mapped a
page of records at a time). Whatever a mapping can give from its own input belongs to the mapping: the updates run before
the validation, so an update completing what a mapping left out would hide it from the shapes.

The JVM options of the tools are in `config/config.yaml` (`consolidate.jvm_args`, `-Xmx16G`: the JSON-LD parser of
Jena reads a whole document in memory, and the UKCP18 datasets are about 1.8 GB). To inspect it, `./serve_kg.sh`
serves the dataset read-only with Fuseki (`fuseki-server` must be on the `PATH`) at `http://localhost:3030/kg`
(SPARQL endpoint `/kg/sparql`), with the union of the named graphs as the default graph (other location as first
argument, further options for `fuseki-server` after it, e.g. `./serve_kg.sh kg/tdb2 --port=3031`; not while the
workflow is writing the dataset). The dataset can also be served by a Fuseki installation pointing its configuration
(`fuseki-conf.ttl`, installed by `setup_kg.sh`) to its location.

## Labels

The labels (`rdfs:label`) follow one convention in all the mappings: a label that is an identifier or a standard name
(the id of a dataset, of a simulation or of their outputs, the name of a model, a CF standard name, the symbol of a
unit, an acronym as `CMIP5`) is a string without language; a label that is text (the long name of a variable or of an
index, the name of an organization, of a hazard, of an operation, the description of a region or of a grid) is in
English (`@en`). No other language is used, and the labels of a class are of the same kind, but where the class has
resources of both kinds (e.g. the CF variables, labelled by their standard name, and the MIP variables, by their long
name). The same holds for the codes (`skos:notation`), always identifiers, for the comments (`rdfs:comment`) and the
definitions (`skos:definition`), always text, and for the alternative labels (`skos:altLabel`), of either kind. The shapes check it (`shape:Resource-label`, `shape:Resource-notation`, `shape:Resource-comment`,
`shape:LabelLanguage`). The values of these properties for each kind of resource, the schemes of the IRIs and the
variations left for review are documented in [`doc/conventions.md`](conventions.md).

## Validation

The consolidated KG is validated with the [SHACL](https://www.w3.org/TR/shacl/) shapes of `shapes/`
(`snakemake --cores 4 validate`, `workflow/rules/validate.smk`), with the `shacl` tool of Jena: the shapes are checked
on the union of the named graphs (`kg/validation/report.ttl`), and the results are summarised by severity, shape and
message in `kg/validation/summary.tsv`. The rule fails if there are results of the severities of `config/config.yaml`
(`validate.fail_on`, by default the violations), while warnings and informative results are only reported. The
consolidation does not depend on the outcome (only on the summary, for the metadata), but the default target, `build`,
includes the validation: `snakemake --cores 4` fails if the KG has violations. The shapes, their severities and how to
read the report are documented in [`shapes/README.md`](../shapes/README.md).

## Metadata

The KG is described as a dataset (`snakemake --cores 4 metadata`, `workflow/rules/metadata.smk`) with
[DCAT](https://www.w3.org/TR/vocab-dcat-3/), [VoID](https://www.w3.org/TR/void/), the
[SPARQL service description](https://www.w3.org/TR/sparql11-service-description/),
[PROV-O](https://www.w3.org/TR/prov-o/), Dublin Core terms and the
[Data Quality Vocabulary](https://www.w3.org/TR/vocab-dqv/). The KG, as a dataset, is `https://w3id.org/climate-change-kg`,
the root of the namespace of the project (as for an ontology: w3id.org gives a browser the website, its landing page,
and an RDF client its description, see [`publication/w3id/README.md`](../publication/w3id/README.md)). Its description,
`https://w3id.org/climate-change-kg/data/kg` (a `void:DatasetDescription` whose `foaf:primaryTopic` is the KG), names
the resources it introduces under its own IRI (distributions, releases, builds, partitions, quality measurements), so
that the linked data front end serves them. It is assembled in `kg/export/void.ttl` from:

1. `metadata/kg.ttl`, written by hand: title, description, publisher, license, keywords, themes and
   distribution of the KG (`dcat:Dataset`, `void:Dataset`), and for each named graph `<g>` a `void:Dataset` `<g#graph>`
   with its title, description and the sources it is derived from (`prov:wasDerivedFrom`);
2. `metadata/creators.jq`: the creators of the KG (`dcterms:creator`), from `metadata/record.yaml`, the descriptive
   metadata shared with the record of the releases on Zenodo (read with `yq`);
3. `metadata/statistics.rq`, a query on the KG: its named graphs (`sd:namedGraph`, `void:subset`) and, for the KG and
   each of them, the numbers of triples, entities, distinct subjects and objects, classes and properties, with the
   partitions by class and by property;
4. `metadata/provenance.jq`: the build (`prov:wasGeneratedBy`, with its date and the commit of this repository, also
   `dcterms:modified`), the versions of the sources given by the configuration of the workflow
   (git commits, version of the CF standard name table) and, if set in `config/config.yaml` (`metadata`), the public
   SPARQL endpoint (`void:sparqlEndpoint`, and a `dcat:DataService`), the website documenting the KG
   (`dcat:landingPage`) and the DOI of the record of its dumps (`dcat:accessURL` of the distribution). The version of
   the KG (`dcat:version`) is the short commit, except in a release (`--config version=X.Y.Z`): it is then the version
   of the release, described as a version of the KG (`dcat:hasVersion` and `dcat:hasCurrentVersion`,
   `<kg/releases/X.Y.Z>`, with `dcterms:isVersionOf`, its DOI, date, previous release and download URL on Zenodo);
5. `metadata/quality.jq`: the numbers of violations, warnings and informative results of the validation
   (`dqv:QualityMeasurement`).

It is checked with its own shapes (`metadata/shapes.ttl`: e.g. every named graph of the KG has a title and a
description, so a graph added to `graph_names.csv` is to be described in `metadata/kg.ttl`, and every graph described
is in the KG) and loaded in the KG as the named graph `https://w3id.org/climate-change-kg/data/kg`, the IRI of the
description (`config/config.yaml`, `metadata.graph`), replacing that of a previous build. The graph of the metadata is left out of the statistics and of
the validation of the KG.

The key figures of the KG (models used, simulations, datasets of the sources, variables, indices, hazard types,
operations, methods) are computed by `metadata/figures.rq` into `kg/metadata/figures.json`: the release quotes them in
its notes, on Zenodo and on the website (`website/_data/releases.json`). The comments of the query define each figure.

## Ontologies

The ontologies used by the KG are taken each from its repository, at the commit of `config/config.yaml`
(`ontologies.<name>`: `repo`, `version`, and the `path` of the file in the repository), through the git storage
plugin, to `data-sources/ontologies/<name>.owl` (`snakemake --cores 4 ontologies`): VDS
([hacid-project/vds](https://github.com/hacid-project/vds)), CliSO ([hacid-project/cliso](https://github.com/hacid-project/cliso)),
DnS Workflows ([hacid-project/dnswf](https://github.com/hacid-project/dnswf)), DOLCE+DnS Ultralite 3.34, which they
import (`dul`, the copy kept in the repository of VDS), the alignment module of VDS (`vds_alignments`), PROV-O, which
it imports (`prov`), and SKOS, in its subset for OWL DL (`skos`): the copies kept in the repository of VDS (PROV-O,
kept in Turtle, is converted to RDF/XML). Each is loaded in the named graph of its IRI (`graph_names.csv`). The terms of SKOS, Dublin Core and QUDT used by the KG are declared, and aligned to DUL, by a module written by hand in this repository
(`ontologies/vocabularies-dul.ttl`, `https://w3id.org/climate-change-kg/onto/vocabularies-dul`) and loaded the same way. Until release 1.2.1 the KG used the HACID ontologies (`top-level`, `data`, `ccso`) of
[hacid-project/knowledge-graph](https://github.com/hacid-project/knowledge-graph).

## Global warming levels

The global warming levels (1.5 to 6 °C, by 0.5 °C) are generated with jq (`data-sources/gwls/mapping/gwls.jq`,
without input) to `data-sources/gwls/rdf/gwls.jsonld` (`snakemake --cores 4 gwls`).

## Units of measure

The units of measure of the variables of all the sources are canonical units, one for each
[UCUM](https://ucum.org/) code, in a table curated in the repository (`data-sources/units/mapping/unit-table.json`):
for each unit, its UCUM code, the unit strings of the sources that denote it, the same unit of
[QUDT](https://qudt.org/) and its physical dimension (see `data-sources/units/DECISIONS.md`). The table is mapped with
jq (`mapping/units-jsonld.jq`, `snakemake --cores 4 units`) to `data-sources/units/rdf/units.jsonld`, in the graph of
the common entities, and the mappings of the sources refer to its units through the jq module `mapping/units.jq`
(in their library path, `-L data-sources/units/mapping`): the unit string of a variable gives the IRI of its unit,
the space of its values (`vds:hasValuesOn`).

## CF standard names

The [CF standard name table](https://cfconventions.org/Data/cf-standard-names/), in the version of
`config/config.yaml` (`cf_standard_names`), is downloaded as XML
(`data-sources/cf-standard-names/data/cf-standard-name-table.xml`), converted to JSON by `xq` (of the Python
package `yq`, with the conventions of [xmltodict](https://github.com/martinblech/xmltodict)) and mapped with jq (`mapping/standard-names.jq`,
`snakemake --cores 4 cf_standard_names`) to `data-sources/cf-standard-names/rdf/standard-names.jsonld`: a
variable for each entry, in the concept scheme of the version of the table (`.../vocabularies/cf-standard-names/<version>`,
the current version of `.../vocabularies/cf-standard-names`, as for the editions of the CMOR tables below), with its
units of measure, the same as (`skos:exactMatch`) its concept in the collection P07 of the [NERC Vocabulary Server](https://vocab.nerc.ac.uk/collection/P07/current/) (from a table in the repository, `mapping/nvs-p07.json`, regenerated by `snakemake cf_standard_names_p07_update` when the version changes), and the aliases, the same as (`owl:sameAs`) their entries, with the alias as alternative label. The names of the table (entries and aliases) are also listed in
`data-sources/cf-standard-names/data/standard-names.json`: the variables of the CMOR tables and the indices of the MOHC
controlled vocabularies are linked to CF variables only by names of the table (the standard names of the CMOR tables
that are not, are corrected when obvious, `data-sources/cmor-tables/mapping/cf-standard-name-fixes.json`, or not
linked).

The XML is also read by the analysis of the CMOR tables (to resolve the aliases).

## CMOR tables

Variable definitions are ingested from editions (git tags) of the CMOR tables
of each era, configured with the repository of its tables in `config/cmor-tables-eras.json`:
`cmip5` ([cmip5-cmor-tables](https://github.com/PCMDI/cmip5-cmor-tables)),
`cmip6` ([cmip6-cmor-tables](https://github.com/PCMDI/cmip6-cmor-tables)) and
`cmip6plus` ([mip-cmor-tables](https://github.com/PCMDI/mip-cmor-tables)),
each edition `{era}/{version}` checked out through the git storage plugin (in `.snakemake/storage/git/`)
and its tables collected in `data-sources/cmor-tables/data/{era}/{version}.json` (legacy CMOR 2
plain-text tables of CMIP5 being converted to JSON by `mapping/cmor2-tables.jq`).

The KG has the MIP variables, i.e. the variables of the current edition, the previous
variables kept separate from them (see `data-sources/cmor-tables/mapping/mip-mapping.md`), and all the editions listed
in `config/config.yaml` (`cmor_tables.editions`) as versions of the CMOR tables, each a concept scheme of the variables
it defines (`snakemake --cores 4 cmor_tables`, see `data-sources/cmor-tables/DECISIONS.md`):

1. `data-sources/cmor-tables/rdf/current/{era}/{version}.jsonld`: all the variables of the
   current edition (`mapping/variables.jq`);
2. `data-sources/cmor-tables/rdf/previous/{era}/{version}.jsonld`: only the variables of the
   `keep`, `sign_change` and `unit_change` entries of each previous edition
   (`mapping/mip-previous-variables.jq`);
3. `data-sources/cmor-tables/rdf/vocabulary.jsonld`: the CMOR tables (`.../vocabularies/cmor-tables`), their eras
   (`.../cmor-tables/cmip6`) and their editions (`.../cmor-tables/cmip6/6.9.33`), related by the versioning terms of
   DCAT 3: the versions of the tables and of each era (`dcat:hasVersion`), the current one (`dcat:hasCurrentVersion`:
   the edition of the MIP variables, and the latest edition of each era), the previous edition of the same era
   (`dcat:previousVersion`), with the version, date and commit of each edition (from its `info.json`,
   `mapping/editions.jq`);
4. `data-sources/cmor-tables/rdf/members/{era}/{version}.jsonld`: the variables that each edition defines
   (`skos:inScheme` the edition), its entries resolved as the variables of the datasets (current or previous
   variables), with their name in the edition where it differs from their code (a `skos:notation` typed by the
   datatype of the edition, `.../cmor-tables/cmip6/6.9.33/out-name`); the entries that resolve to no variable of the
   KG (formula terms and coordinates) are listed in `data-sources/cmor-tables/data/edition-members-excluded.json`
   (rule `cmor_tables_edition_members_excluded`, part of `sources_analysis`) (`mapping/edition-members.jq`).

Changing a mapping reruns only the affected steps.

The evolution of the variable definitions across all the editions listed in `config/config.yaml` (additions, deletions,
modifications, names used for different quantities) is analysed in
`data-sources/cmor-tables/analysis/` (`snakemake --cores 4 cmor_tables_analysis`, see its README).

## CMIP5 experiments and institutions

The CMIP5 experiments and institutions are taken from the configuration of the ESGF publisher
([ESGF/config](https://github.com/ESGF/config), through the git storage plugin), parsed in jq
(`data-sources/cmip5-cvs/mapping/esgf-config.jq`): the experiments from the map of their descriptions in
`esg.cmip5.ini`, the institutions joining its institute map with the models table, with some fixes
(`mapping/institution-fixes.json`). They are mapped to `data-sources/cmip5-cvs/rdf/experiments.jsonld` and
`institutions.jsonld` (`snakemake --cores 4 cmip5_cvs`). See `DECISIONS.md`.

## ESGF metadata harvest

The CMIP5 and CORDEX-CMIP5 datasets come, since release 3.0.0, from the ESGF metadata harvest
(`config/config.yaml`, `esgf_harvest`: [10.5281/zenodo.24832104](https://doi.org/10.5281/zenodo.24832104), version
2026-12-04), whose files are read through the Zenodo storage plugin: for each project, its ledger of dataset
versions and its dataset harvests, the first of which is the snapshot used by the earlier releases
([10.5281/zenodo.23363413](https://doi.org/10.5281/zenodo.23363413) for CMIP5,
[10.5281/zenodo.23477951](https://doi.org/10.5281/zenodo.23477951) for CORDEX-CMIP5). The script
`workflow/scripts/esgf_harvest_records.py` (rules `cmip5_metadata` and `cordex_cmip5_metadata`) chooses the datasets
(every dataset that was the latest version, not retracted, in some harvest), one version of each (the one listed at
the last harvest, if any) and one record of it (the one of the snapshot if the version is in it), and writes them as
search results, with the facts of the ledger on the version and its copies on the data nodes in the key `_esgf`. The
mappings of the datasets map the copies (`esgf_copies_jsonld` in `data-sources/cmip5/mapping/esgf.jq`: data sources
with their role, status, size, THREDDS catalogue and data node), and `data-sources/esgf-harvest/mapping/data-nodes.jq`
the availability of the data nodes from the probes of the record (`snakemake --cores 4 esgf_harvest`), with the
concepts of `data-sources/esgf-harvest/esgf.ttl`. The file records are not mapped. See
`data-sources/esgf-harvest/DECISIONS.md`.

## CMIP5 datasets

The metadata of the CMIP5 datasets, chosen from the ESGF metadata harvest (see above), is written to
`data-sources/cmip5/data/cmip5.json` and mapped by `data-sources/cmip5/mapping/datasets.jq` to `data-sources/cmip5/rdf/datasets.jsonld`
(`snakemake --cores 4 cmip5`): datasets, simulation, ensemble and experiment outputs, simulations,
models and their spatial and temporal grids. The variables of the datasets are the MIP variables
resolved through `data-sources/cmor-tables/mapping/mip-mapping.json` from their definitions in the
CMIP5 CMOR tables (e.g. a CMIP5 `tos`, in K, is `.../variables/mip/cmip6/6.0.19/tos`): the IRIs of the variables of
the CMIP5 tables are indexed once from the configuration alone (`cmip5_variable_index` in `mapping/esgf.jq`, with
the index of the mapping of the MIP variables, `data-sources/cmor-tables/data/mip-mapping-index.json`, rule
`cmor_tables_mip_mapping_index`), and each dataset looks up its own. The variables not in the CMOR tables are skipped (`gridspec`),
renamed (the INM-CM4 `rluscs`, a misnamed `rsuscs`) or defined locally for their model (e.g. the CanESM2 `orograw`, as
`.../variables/cmip5/CanESM2/orograw`, in `data-sources/cmip5/rdf/variables.jsonld`), as given by
`data-sources/cmip5/mapping/variables.json` (see `data-sources/cmip5/DECISIONS.md`).

## CORDEX-CMIP5 domains and grids

The tables of the CORDEX-CMIP5 grids, rotated and regular, are read from the
[domain tables](https://github.com/WCRP-CORDEX/domain-tables) of WCRP-CORDEX, at the commit of
`config/config.yaml` (`cordex_domains`), through the git storage plugin. Each is converted to JSON by `csvjson`
(of the Python package `csvkit`), the two are merged in `data-sources/cordex-domains/data/CORDEX-CMIP5.json` and
mapped with jq (`mapping/domains.jq`, `snakemake --cores 4 cordex_domains`) to
`data-sources/cordex-domains/rdf/domains.jsonld`: the domains, the grids (dimensional spaces) with their resolution,
bounding regions and specializations, and the rotated dimensional spaces with their poles.

## CORDEX RCMs

The CORDEX regional climate models, with their institutes, are taken from the list of IS-ENES Data
(`CORDEX_RCMs_info.txt` of [IS-ENES-Data.github.io](https://github.com/IS-ENES-Data/IS-ENES-Data.github.io), through
the git storage plugin), parsed in jq (`data-sources/cordex-cmip5-cvs/mapping/rcms-info.jq`) with some fixes
(`mapping/rcm-fixes.json`), and mapped to `data-sources/cordex-cmip5-cvs/rdf/models.jsonld`
(`snakemake --cores 4 cordex_cmip5_cvs`). See `DECISIONS.md`.

## CORDEX-CMIP5 datasets

The metadata of the CORDEX-CMIP5 datasets, chosen from the ESGF metadata harvest (see above), is written in pages of
10,000 records to `data-sources/cordex-cmip5/data/cordex-<n>.json` and mapped by
`data-sources/cordex-cmip5/mapping/datasets.jq`, each page on its own, to `data-sources/cordex-cmip5/rdf/datasets/cordex-<n>.jsonld`
(`snakemake --cores 4 cordex_cmip5`; small documents, to load them with less memory): datasets, the outputs of their simulations, driving ensembles, ensembles,
experiments and domains, the simulations (downscalings of the CMIP5 simulations of the driving models), the regional
models and the spatial (CORDEX domain) and temporal grids. The driving models are normalised to the CMIP5 model names
(`mapping/cmip5-model-synonyms.json`), also in the dataset ids. The variables of the datasets are the MIP variables
resolved, as for CMIP5, from their definitions in the CMIP5 CMOR tables of their time frequency (e.g. a CORDEX `sic`
is `.../variables/mip/siconc`), looked up by each dataset in an index built once from the configuration
(`cordex_variable_index` in `mapping/cordex-variables.jq`). The variables requested by CORDEX (see below) that are not variables of the KG (`ta200`,
`ua500`, `va500`, `zg200`, `sund`, `clh`, `cll`, `clm`, `wsgsmax`) are defined locally from the CORDEX standard output,
with the mapping of the CMOR tables (`variables_jsonld`), as `.../variables/cordex/<variable>` in
`data-sources/cordex-cmip5/rdf/variables.jsonld` (collection `.../variables/cordex`), with the long names of those at a
single pressure level derived from the analogous MIP variables (e.g. `ta200` is "Air Temperature at 200hPa", as `ta500`
on `p500`). The other variables at a single pressure or height level that are not variables of the KG (e.g. `hus200`,
`ua50m`) are defined in the same way from a compact specification (`mapping/level-variables.json`: for each base its
long name, standard name, units and levels; `u` and `v` are aliases of `ua` and `va`); the other variables not in the
CMOR tables are skipped (coordinates, e.g. `crs`), renamed to MIP variables (e.g. `sst` to `tos`) or defined locally
(e.g. the bias-corrected `pr-bc`, derived from `pr`), as given by `mapping/local-variables.json` (see
`data-sources/cordex-cmip5/DECISIONS.md`, which also records the doubtful cases).

The variables requested for the CORDEX archive (`data-sources/cordex-cmip5/CORDEX_standard_output.xls`, the CORDEX
standard output) are converted to JSON tables in the format of the CMOR tables, one per frequency
(`CORDEX_standard_output.json`, rule `cordex_cmip5_standard_output`), and the variables of the datasets are checked
against them and against the variables of the KG in `data-sources/cordex-cmip5/analysis/variables-check.json` (summary
and variables) and `.csv` (`snakemake --cores 4 cordex_cmip5_variables_check`, part of `sources_analysis`): for each
variable and time frequency, the number of datasets, whether it is requested at that frequency, the units and standard
names of the standard output and those found in the datasets, and the resolved variable. The standard names found
are compared with those of the standard output and of the CMIP5 CMOR tables: other names in a minority of the datasets
are ignored, while other names in a majority of them (`standard_name_majority_other`) and different definitions
(`standard_name_definitions_differ`) are left for further analysis; the units are compared in a canonical form, so that
the same units written differently (e.g. `W/m2` for `W m-2`) are ignored, while different units (e.g. `K` for `m`,
`units_inconsistent`) are left for further analysis. The known issues of the datasets are in
`data-sources/cordex-cmip5/mapping/data-issues.json`: the datasets excluded from the mapping (`emiss` of the NARCliM
models, the surface emissivity, not the CMIP5 `emiss`) and the names known to be used in place of the CF standard names
(the clear-sky radiation fluxes of ALADIN63, `known_alias` in the check), the units known to be wrong (the
geopotential heights in K of RegCM4-3, the placeholder units of `ts` of CCAM-1704 and `prc` of RegCM4-7) and the
variables of a model with their own units (e.g. `pr` in mm and mm/month of BOM-SDM, the fractions in 1 instead of %,
`.../variables/cordex/<model>/<variable>/<units>`); see `data-sources/cordex-cmip5/DECISIONS.md`.

## UKCP18 datasets

The metadata of the UKCP18 datasets (from CEDA) is downloaded from Zenodo
(`ukcp18.snapshot`: [10.5281/zenodo.23515656](https://doi.org/10.5281/zenodo.23515656)) through the Zenodo storage plugin, in JSON Lines
(a dataset per line, `data/ceda_ukcp18_metadata.jsonl`), and mapped by the jq programs in
`data-sources/ukcp18/mapping` (`snakemake --cores 4 ukcp18`), reading and mapping one dataset at a time:

1. `rdf/spatial-grids.jsonld` and `data/spatial-grid-map.json`: the spatial grids of the UKCP18 resolutions;
2. `data/model-variants.json`: the variants of the models of the land-gcm datasets;
3. `rdf/variables.jsonld`: the local variables of the datasets (`https://w3id.org/climate-change-kg/data/variables/ukcp/...`),
   with their units and baseline periods, generated from the specification `mapping/ukcp-variables.json` (see below);
4. `rdf/models.jsonld`: the models of the Met Office Hadley Centre;
5. `rdf/datasets/datasets-NNNN.jsonld`: the datasets, with their simulations and grids
   (the datasets whose id does not match their metadata are listed in `logs/ukcp18/map_datasets.log`). Each dataset
   is mapped on its own (`mapping/datasets.jq`, its nodes one per line, with the index of the MIP variables
   `data-sources/cmor-tables/data/mip-mapping-index.json`), and the nodes are framed as JSON-LD documents of
   `ukcp18.block_size` nodes (`config/config.yaml`, 10,000) by `mapping/frame.jq`, in a single jq process with the
   modules `workflow/scripts/paginate.jq` and `workflow/scripts/best_effort_unique.jq`: neither the mapping nor the
   loading needs the whole data in memory. The nodes of the CMIP5 and CORDEX-CMIP5 simulations, outputs and models,
   given again by each dataset referring to them, are written once (among the last `ukcp18.unique_cache_size`
   distinct ones).
   The variable of a dataset is its local variable according to `mapping/ukcp-variables.json`
   (`mapping/ukcp18-variables.jq`), otherwise the MIP variable resolved through
   `data-sources/cmor-tables/mapping/mip-mapping.json` from the variable name (CMIP5 era), units and, for the
   land-gcm datasets, CMIP5 table.

`mapping/ukcp-variables.json` is a compact specification of the local variables, maintained by hand: the UKCP18
variables, the MIP variables in other units, the anomaly variables with the baseline periods, the variables with return
levels with the return periods, and the distribution representations (see `data-sources/ukcp18/DECISIONS.md`). The
local variables are:
   - each `<variable>Anom` with respect to a baseline period is an anomaly (`vds:isAnomalyOf`) of the MIP variable
     `<variable>`, `.../ukcp/<variable>Anom/<start year>-<end year>` (e.g. `.../ukcp/tasAnom/1981-2000`), with its
     baseline period (`vds:hasBaselineRegion`, a `vds:TemporalRegion`, without representing the baseline variable);
     it is a `vds:RelativeAnomaly` for a percentage change (`prAnom`, `cltAnom`, `hussAnom`), otherwise a
     `vds:AbsoluteAnomaly`;
   - the indices (`jetlat`, `jetstr`, `naodjf`, `wtype8`, `wtype30`) and `pr1day`, `pr5day` are derived
     (`vds:derivedFromVariable`) from the MIP variables `ua`, `psl` and `pr`;
   - the variables whose units differ from those of the MIP variable (e.g. `tas` in degC, `pr` in mm/day) have a local
     version, `.../ukcp/<variable>/<units>`, with its units, which is a linear transformation
     (`vds:isLinearTransformationOf`) of the MIP variable if the units are convertible;
   - the return levels of the probabilistic datasets (land-prob) are variables,
     `.../ukcp/<variable>/<return period>` (e.g. `.../ukcp/tasmax/rp20`), derived from the base variable
     (`vds:derivedFromVariable`). A return level is a form of aggregation and, like the others (min, max,
     mean, ...), is not represented in more detail for now (no specific class or return period property);
   - the variable of a probabilistic dataset is a distribution representation of its anomaly or return level
     (`vds:isProbabilisticRepresentationOf`, without modelling the random version), `.../<variable>/pdf`, `cdf` or
     `sample`, a `vds:ProbabilityDensityFunction`, `vds:QuantileFunction` (the UKCP18 "cdf" datasets give the values
     at percentiles) or `vds:Sample` with its units (e.g. degC-1 for a pdf); the datasets have the same type.

The datasets whose variable is not a variable of the KG (neither a MIP nor a previous variable, nor a UKCP18
variable linked to MIP variables of the KG) are
extracted, to review their mapping, in `data-sources/ukcp18/analysis/unmapped-variables.json.gz`, and the local
variables are checked against the datasets in `data-sources/ukcp18/analysis/variables-check.json` (the datasets of
each local variable, the local variables of no dataset, the datasets without a local variable whose units differ from
those of their MIP variable) (both part of `snakemake --cores 4 sources_analysis`).

The Zenodo plugin requires an access token, which is not needed for published records: a placeholder is
used unless `SNAKEMAKE_STORAGE_ZENODO_ACCESS_TOKEN` is set.

## Climdex/Climpact indices

The climate indices of [Climdex](https://www.climdex.org/learn/indices/) are taken from the table of the indices of
the [Climpact user guide](https://github.com/ARCCSS-extremes/climpact/blob/master/www/user_guide/Climpact_user_guide.md#appendix-a-tables-of-climpact-indices)
(`data-sources/climdex/data/table.md`), and their classification by sector from the
[Climdex page of the indices by sector](https://www.climdex.org/learn/indices/sector/), curated in
`data-sources/climdex/data/by-sector.json`. Both are kept in the repository as source (see `DECISIONS.md`) and mapped
with jq (`mapping/climdex.jq`, `mapping/by_sector.jq`, `snakemake --cores 4 climdex`) to
`data-sources/climdex/rdf/climdex.jsonld` and `climdex-sectors.jsonld`. The time grids they use that are defined
nowhere else are in `added-grids.ttl`.

## Met Office Hadley Centre controlled vocabularies

The controlled vocabularies of climate indices, hazards, methods and operations (tasks), with the schemes of
their values, are kept in the repository as source (`data-sources/mohc-cvs/data/*.json`) and mapped with jq
(`mapping/{name}.jq`, `snakemake --cores 4 mohc_cvs`) to `data-sources/mohc-cvs/rdf/{name}.jsonld`
(`indices`, `hazards`, `methods`, `operations`, `cvs`). The operations are also the input of
`for-hacid-dss/add-metadata.sh`.

## Organisations in ROR

The links of the organisations of the KG (`organizations/<id>`, from the CMIP5 institutions, the CORDEX institutes
and the Met Office Hadley Centre) to the [Research Organization Registry](https://ror.org/) are kept in the repository
as source (`data-sources/organizations/data/ror.json`, curated with the ROR API v2) and mapped with jq
(`mapping/ror.jq`, `snakemake --cores 4 organizations`) to `data-sources/organizations/rdf/ror.jsonld`: `skos:exactMatch`
for the same organisation, `dul:associatedWith` for a unit or a collaboration and its ROR organisations. See
`DECISIONS.md`.
