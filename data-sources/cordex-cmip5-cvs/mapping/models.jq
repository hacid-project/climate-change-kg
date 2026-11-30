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
        isMaintainedBy: {
            "@id": "cliso:isMaintainedBy",
            "@type": "@id"
        }
    },
    "@graph": [
        (.[] | {
            "@id": @uri "https://w3id.org/climate-change-kg/data/models/\(.model_id)",
            "@type": "cliso:RegionalClimateModel",
            label: .model_id,
            isMaintainedBy: {
                "@id": @uri "https://w3id.org/climate-change-kg/data/organizations/\(.institute_id)",
                "@type": "dul:Organization",
                acronym: .institute_id,
                label_en: .institute_name
            }
        }),
        # The institutes of the datasets that are not in the list of the RCMs
        # (mapping/institute-names.json)
        (
            $institute_names[0] | to_entries[] | select(.value | type == "object") |
            {
                "@id": @uri "https://w3id.org/climate-change-kg/data/organizations/\(.key)",
                "@type": "dul:Organization",
                acronym: .key,
                label_en: .value.name
            }
        )
    ]
}
