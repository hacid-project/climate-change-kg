{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        cliso: "https://w3id.org/cliso/",
        label: "rdfs:label",
        label_en: {"@id": "rdfs:label", "@language": "en"},
        comment: {"@id": "rdfs:comment", "@language": "en"},
        acronym: "cliso:acronym",
        experimentId: "cliso:componentIdentifier",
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
                experimentId: .id,
                label_en: .description,
                isComponentOf: {"@id": "https://w3id.org/climate-change-kg/data/mips/cmip5"},
            }
        )
    ]
}
