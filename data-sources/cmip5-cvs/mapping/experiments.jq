{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        cliso: "https://w3id.org/cliso/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        vds: "https://w3id.org/vds/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        label: "rdfs:label",
        label_en: {"@id": "rdfs:label", "@language": "en"},
        comment: {"@id": "rdfs:comment", "@language": "en"},
        acronym: "skos:notation",
        isComponentOf: {
            "@reverse": "dul:hasComponent"
        }
    },
    "@graph": [
        {
            "@id": "https://w3id.org/climate-change-kg/data/mips/cmip5",
            "@type": "dul:Action",
            label: "CMIP5",
            comment: "Coupled Model Intercomparison Project Phase 5"
        },
        (
            .[] | {
                "@id": @uri "https://w3id.org/climate-change-kg/data/mips/cmip5/experiments/\(.id)",
                "@type": ["cliso:ClimateModelIntercomparisonExperiment", "cliso:GlobalClimateSimulation"],
                acronym: .id,
                label_en: .description,
                isComponentOf: {"@id": "https://w3id.org/climate-change-kg/data/mips/cmip5"},
            }
        )
    ]
}
