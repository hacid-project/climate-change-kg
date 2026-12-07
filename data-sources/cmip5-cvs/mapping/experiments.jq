# The CMIP5 experiments (input: [{id, description}], data/experiments-esgf.json)
# and the project CMIP5. The IRI, notation and label of an experiment are those
# of the experiments of the KG (keys_path("experiment") with the keys project
# and experiment, see data-sources/keys); its description is its comment.
#
# Needs data-sources/keys/mapping in the library path (-L).

include "keys";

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
            .[] |
            {project: "cmip5", experiment: .id} as $keys |
            ($keys | keys_path("experiment")) as $path |
            {
                "@id": ($path | keys_iri),
                "@type": ["cliso:ClimateModelIntercomparisonExperiment", "cliso:GlobalClimateSimulation"],
                acronym: $path,
                label_en: ($keys | keys_label("experiment")),
                comment: .description,
                isComponentOf: {"@id": "https://w3id.org/climate-change-kg/data/mips/cmip5"},
            }
        )
    ]
}
