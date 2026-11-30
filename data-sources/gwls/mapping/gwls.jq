{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        cliso: "https://w3id.org/cliso/",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        dnswf: "https://w3id.org/dnswf/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dcterms: "http://purl.org/dc/terms/",
        gwl: "https://w3id.org/climate-change-kg/data/GWLs/",
        label: "rdfs:label",
        comment: {
            "@id": "rdfs:comment",
            "@language": "en"
        },
        value: {
            "@id": "rdf:value",
            "@type": "http://www.w3.org/2001/XMLSchema#decimal"
        }
    },
    "@graph": [
        range(1.5;6.5;0.5) | {
            "@id": "gwl:GWL\(.)",
            "@type": "cliso:GlobalWarmingLevel",
            label: "GWL\(.)",
            comment: "Global warming level of \(.)°C, i.e. \(.)°C of global mean temperature increase compared to pre-industrial times (1871-1900)",
            # (as a decimal for all the levels: the numbers of JSON-LD are
            # integers or doubles)
            value: tostring
        }
    ]
}