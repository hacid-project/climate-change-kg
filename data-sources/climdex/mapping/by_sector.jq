[.[] | {key: .Index, value: [keys.[] | select(. != "Index")]}] | from_entries as $indices_to_sectors |

[
    $indices_to_sectors | to_entries | .[] |
    {
        "@id": @uri "index:\(.key)",
        isClassifiedBy: [.value.[] | {"@id": @uri "sector:\(.)"} ],
        inScheme: {"@id": "https://w3id.org/climate-change-kg/data/climdex/indices"}
    }
] as $indices |

[
    $indices_to_sectors | values | flatten | unique | .[] |
    {
        "@id": @uri "sector:\(.)",
        "@type": "dul:Concept",
        label: .,
        isDefinedIn: {"@id": "https://w3id.org/climate-change-kg/data/climdex/sectors"},
        inScheme: {"@id": "https://w3id.org/climate-change-kg/data/climdex/sectors"}
    }
] as $sectors |

{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        skos: "http://www.w3.org/2004/02/skos/core#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        index: "https://w3id.org/climate-change-kg/data/climdex/indices/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        label: {"@id": "rdfs:label", "@language": "en"},
        comment: {"@id": "rdfs:comment", "@language": "en"},
        acronym: "skos:notation",
        definition: {"@id": "skos:definition", "@language": "en"},
        inScheme: {"@id": "skos:inScheme", "@type": "@id"},
        isClassifiedBy: {
            "@reverse": "dul:classifies"
        },
        isDefinedIn: {
            "@reverse": "dul:defines"
        }
    },
    "@graph": [
        $indices.[],
        $sectors.[],
        {
            "@id": "https://w3id.org/climate-change-kg/data/climdex/sectors",
            "@type": "skos:ConceptScheme",
            label: "Sectors according to climdex.org",
            comment: "Economic sectors defined to classify climate indices according to climdex.org"
        }
    ]
}
