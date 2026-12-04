# Mapping to JSON-LD of the editions of the CMOR tables, as versions of a
# vocabulary (DCAT 3 versioning, see ../DECISIONS.md):
#
# - the CMOR tables, an abstract resource (dcat:Resource) whose versions are
#   all the editions (dcat:hasVersion) and whose current version
#   (dcat:hasCurrentVersion) is the edition of the current era of
#   config/cmor-tables-eras.json, i.e. the edition of the MIP variables;
# - each era (CMIP5, CMIP6, CMIP6Plus), an abstract resource, part of the CMOR
#   tables (dcterms:isPartOf), whose versions are its editions and whose current
#   version is the version of the era in config/cmor-tables-eras.json or, if
#   none, its latest edition (by date, then by the order of config.yaml);
# - each edition, a concept scheme (skos:ConceptScheme) of the variables that
#   it defines (their skos:inScheme, edition-members.jq), with its version
#   (dcat:version), date (dcterms:issued), source (dcterms:source, the tree of
#   its commit), the previous edition of its era (dcat:previousVersion: the
#   latest edition of the era that its commit descends from, as in the
#   analysis, ../analysis/README.md) and the datatype of the names of the
#   variables in it (the typed skos:notation of the variables whose name in
#   the edition is not their name in the KG).
#
# Input: the info.json of the editions (rule cmor_tables_<era>_edition_info),
# in the order of config/config.yaml (cmor_tables.editions).
# Arguments: --slurpfile eras config/cmor-tables-eras.json
#
#   jq -n -L data-sources/cmor-tables/mapping --slurpfile eras config/cmor-tables-eras.json \
#       -f data-sources/cmor-tables/mapping/editions.jq data-sources/cmor-tables/data/<era>/<version>/info.json ...

include "./edition-iris";

$eras[0] as $config |
[inputs | {era, version, commit, date, ancestors}] |
. as $editions |
($config.eras | map({key: .era, value: .}) | from_entries) as $era_config |
# the editions of an era, in the order of the configuration
(group_by(.era) | map({key: .[0].era, value: .}) | from_entries) as $by_era |
# previous edition: the latest edition of the same era (by date, then order)
# that the edition descends from, excluding the later editions of the same
# commit (as predecessor in workflow/scripts/cmor_tables_analysis.py)
def previous($e):
    $by_era[$e.era] as $eds |
    ($eds | map(.version) | index($e.version)) as $i |
    [
        $eds | to_entries[] |
        select(.value.version != $e.version and (.value.commit as $c | $e.ancestors | index($c) != null)) |
        select((.value.commit == $e.commit and .key > $i) | not) |
        {key: [.value.date, .key], value: .value}
    ] |
    if length == 0 then null else max_by(.key).value end;
def current_of($era):
    $by_era[$era] as $eds |
    ($era_config[$era].version // null) as $version |
    if $version != null then
        (first($eds[] | select(.version == $version)) // error("version \($version) of \($era) not among the editions"))
    else
        $eds | to_entries | max_by([.value.date, .key]).value
    end;
($era_config[$config.current] // error("current era not in the eras: \($config.current)")) |
current_of($config.current) as $current |
{
    "@context": editions_context,
    "@graph": [
        {
            "@id": cmor_tables_iri,
            "@type": "dcat:Resource",
            "dcterms:type": {"@id": "skos:ConceptScheme"},
            label: "CMOR tables",
            comment: "The variables defined by the CMOR tables of the model intercomparison projects (CMIP5, CMIP6, CMIP6Plus), a vocabulary with many editions: each edition is a version (a concept scheme of the variables it defines), and the current version is the edition of the MIP variables of the knowledge graph.",
            hasPart: [$by_era | keys_unsorted[] | cmor_era_iri],
            hasVersion: [$editions[] | edition_iri],
            hasCurrentVersion: ($current | edition_iri)
        },
        (
            $by_era | to_entries[] |
            .key as $era |
            {
                "@id": ($era | cmor_era_iri),
                "@type": "dcat:Resource",
                "dcterms:type": {"@id": "skos:ConceptScheme"},
                label: "CMOR tables of \($era | era_label)",
                comment: "The variables defined by the CMOR tables of \($era | era_label), in \(.value | length) editions (versions); the current version is the latest one.",
                isPartOf: cmor_tables_iri,
                hasVersion: [.value[] | edition_iri],
                hasCurrentVersion: (current_of($era) | edition_iri),
                landingPage: ($era_config[$era].repo | sub("\\.git$"; ""))
            }
        ),
        (
            $editions[] |
            previous(.) as $previous |
            {
                "@id": edition_iri,
                "@type": "skos:ConceptScheme",
                label: "CMOR tables of \(.era | era_label), \(.version)",
                comment: "The variables defined by the edition \(.version) of the CMOR tables of \(.era | era_label).",
                version: .version,
                issued: .date,
                isVersionOf: [(.era | cmor_era_iri), cmor_tables_iri],
                previousVersion: (if $previous != null then $previous | edition_iri else null end),
                source: "\($era_config[.era].repo | sub("\\.git$"; ""))/tree/\(.commit)"
            } |
            with_entries(select(.value != null))
        ),
        (
            $editions[] |
            {
                "@id": edition_name_datatype,
                "@type": "rdfs:Datatype",
                label: "Name in the CMOR tables of \(.era | era_label), \(.version)",
                comment: "The datatype of the names (out_name) of the variables in the edition \(.version) of the CMOR tables of \(.era | era_label), when they differ from their name in the knowledge graph (their untyped skos:notation).",
                isDefinedBy: edition_iri
            }
        )
    ]
}
