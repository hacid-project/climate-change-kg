# Mapping of the CF standard name table (data/cf-standard-name-table.json,
# converted from the XML of the table by xq, i.e. with the conventions of
# xmltodict: attributes as "@" keys, empty elements as null) to JSON-LD: a variable for each entry,
# in the concept scheme of the version of the table (skos:inScheme), with values on its unit of measure (the
# canonical unit of its canonical units, data-sources/units), the same as (skos:exactMatch) its concept in the NERC
# Vocabulary Server (collection P07, nvs-p07.json, $p07), and the aliases, the same as (owl:sameAs) their entries,
# with the alias as alternative label.
#
# The version of the table is a concept scheme, a version of the CF standard name table, an abstract resource
# with the versions of the table in the KG (one, its current version), as the editions of the CMOR tables (DCAT 3
# versioning, see DECISIONS.md and data-sources/cmor-tables/DECISIONS.md).
#
# The entries whose name is also an alias (of another entry) are left out, and
# an alias of several entries is only an alternative label of each of them, see
# DECISIONS.md. Missing units or descriptions are left out.
#
# Arguments: --slurpfile p07 data-sources/cf-standard-names/mapping/nvs-p07.json (rule
# cf_standard_names_p07_update), which must be of the version of the table.

include "units";

def present: select(. != null and . != "");

.standard_name_table |
if $p07[0].version != .version_number then
    error("mapping/nvs-p07.json is of version \($p07[0].version) of P07, not \(.version_number): run snakemake cf_standard_names_p07_update")
else . end |
$p07[0].concepts as $p07_concepts |
"https://w3id.org/climate-change-kg/data/vocabularies/cf-standard-names" as $table |
"\($table)/\(.version_number | @uri)" as $version |
[.alias[]."@id"] as $aliases |
[.entry[] | select(."@id" | IN($aliases[]) | not)] as $entries |
{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        owl: "http://www.w3.org/2002/07/owl#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        dcat: "http://www.w3.org/ns/dcat#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        label: "rdfs:label",
        comment: {"@id": "rdfs:comment", "@language": "en"},
        inScheme: {"@id": "skos:inScheme", "@type": "@id"},
        hasVersion: {"@id": "dcat:hasVersion", "@type": "@id"},
        hasCurrentVersion: {"@id": "dcat:hasCurrentVersion", "@type": "@id"},
        isVersionOf: {"@id": "dcterms:isVersionOf", "@type": "@id"},
        version: "dcat:version",
        issued: {"@id": "dcterms:issued", "@type": "xsd:date"},
        source: {"@id": "dcterms:source", "@type": "@id"},
        landingPage: {"@id": "dcat:landingPage", "@type": "@id"},
        hasValuesOn: {"@id": "vds:hasValuesOn", "@type": "@id"},
        sameAs: {"@id": "owl:sameAs", "@type": "@id"},
        exactMatch: {"@id": "skos:exactMatch", "@type": "@id"},
        seeAlso: {"@id": "rdfs:seeAlso", "@type": "@id"},
        altLabel: "skos:altLabel"
    },
    "@graph": [
        # The table and its version
        {
            "@id": $table,
            "@type": "dcat:Resource",
            "dcterms:type": {"@id": "skos:ConceptScheme"},
            label: {"@value": "CF standard name table", "@language": "en"},
            comment: "The standard names of the CF Metadata Conventions, a vocabulary with many versions: each version is a concept scheme of the CF variables it defines (the knowledge graph has one, its current version).",
            hasVersion: $version,
            hasCurrentVersion: $version,
            landingPage: "https://cfconventions.org/Data/cf-standard-names/current/build/cf-standard-name-table.html"
        },
        {
            "@id": $version,
            "@type": "skos:ConceptScheme",
            label: {"@value": "CF standard name table, version \(.version_number)", "@language": "en"},
            comment: "The CF variables (standard names) of the version \(.version_number) of the CF standard name table.",
            version: .version_number,
            issued: (.last_modified | .[:10]),
            isVersionOf: $table,
            source: "https://cfconventions.org/Data/cf-standard-names/\(.version_number | @uri)/src/cf-standard-name-table.xml",
            # the same vocabulary in the NERC Vocabulary Server
            seeAlso: $p07[0].source
        },
        # Variables
        (
            $entries[] |
            ((.canonical_units | present | unit_iri) // null) as $unit |
            {
                "@id": @uri "https://w3id.org/climate-change-kg/data/variables/cf/\(."@id")",
                # a quantity, on no dimensions: independent
                "@type": ["vds:IndependentVariable", "vds:DeterministicVariable"],
                inScheme: $version,
                label: ."@id",
                comment: ((.description | present) // null),
                hasValuesOn: $unit,
                exactMatch: (
                    $p07_concepts[."@id"] |
                    if . != null then "http://vocab.nerc.ac.uk/collection/P07/current/\(.)/" else null end
                )
            } |
            with_entries(select(.value != null))
        ),
        # Units of measure not in the table of data-sources/units
        ([$entries[].canonical_units | present] | unique | .[] | unknown_unit_node),
        # Aliases
        (
            .alias[] |
            # (entry_id is an array for an alias of several entries)
            ."@id" as $alias |
            [.entry_id | arrays[], strings] as $entry_ids |
            (
                select($entry_ids | length == 1) |
                {
                    "@id": @uri "https://w3id.org/climate-change-kg/data/variables/cf/\($alias)",
                    sameAs: @uri "https://w3id.org/climate-change-kg/data/variables/cf/\($entry_ids[0])"
                }
            ),
            (
                $entry_ids[] |
                {
                    "@id": @uri "https://w3id.org/climate-change-kg/data/variables/cf/\(.)",
                    altLabel: $alias
                }
            )
        )
    ]
}
