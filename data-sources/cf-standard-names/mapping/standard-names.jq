# Mapping of the CF standard name table (data/cf-standard-name-table.json,
# converted from the XML of the table by xq, i.e. with the conventions of
# xmltodict: attributes as "@" keys, empty elements as null) to JSON-LD: a variable for each entry,
# member of the CF variables, with its units of measure, and the aliases, the
# same as (owl:sameAs) their entries, with the alias as alternative label.
#
# The entries whose name is also an alias (of another entry) are left out, and
# an alias of several entries is only an alternative label of each of them, see
# DECISIONS.md. Missing units or descriptions are left out.

def present: select(. != null and . != "");

.standard_name_table |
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
        label: "rdfs:label",
        comment: {"@id": "rdfs:comment", "@language": "en"},
        isMemberOf: {"@id": "dul:isMemberOf", "@type": "@id"},
        hasUnitOfMeasure: {"@id": "vds:hasUnitOfMeasure", "@type": "@id"},
        hasValuesOn: {"@id": "vds:hasValuesOn", "@type": "@id"},
        sameAs: {"@id": "owl:sameAs", "@type": "@id"},
        altLabel: "skos:altLabel"
    },
    "@graph": [
        # Variables
        (
            $entries[] |
            ((.canonical_units | present | @uri "https://w3id.org/climate-change-kg/data/unitsofmeasure/\(.)") // null) as $unit |
            {
                "@id": @uri "https://w3id.org/climate-change-kg/data/variables/cf/\(."@id")",
                "@type": "vds:DeterministicVariable",
                isMemberOf: "https://w3id.org/climate-change-kg/data/variables/cf",
                label: ."@id",
                comment: ((.description | present) // null),
                hasUnitOfMeasure: $unit,
                hasValuesOn: $unit
            } |
            with_entries(select(.value != null))
        ),
        # Units of measure
        (
            [$entries[].canonical_units | present] | unique | .[] |
            {
                "@id": @uri "https://w3id.org/climate-change-kg/data/unitsofmeasure/\(.)",
                "@type": ["dul:UnitOfMeasure", "vds:DimensionalSpace"],
                "rdfs:label": .
            }
        ),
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
