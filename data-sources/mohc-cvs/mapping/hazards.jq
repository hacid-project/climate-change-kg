def to_camel_case:
    split(" ") |
    map((.[:1] | ascii_upcase) + (.[1:] | ascii_downcase)) |
    join("");

walk((
    select(.Name?) |
    (.Name | to_camel_case) as $hazard_id |
    ."@type" = "cliso:HazardType" |
    .Label = .Name |
    ."@id" = @uri "hazards:\($hazard_id)" |
    # The source of the definition: its URL (see DECISIONS.md, "Definitions")
    if .DefinitionSource then .DefinitionSource |= [scan("https?://[^\\s]+") | sub("[).,;]+$"; "")] end |
    # The works the notes of the experts cite (see DECISIONS.md, "Notes")
    if .Commentary then
        (.Commentary | [scan("https?://[^\\s]+") | sub("[).,;]+$"; "")]) as $references |
        if $references != [] then .References = $references end
    end |
    # The types of flooding a flash flood can be (see DECISIONS.md, "Notes")
    if .RelatedTo then .RelatedTo |= map(to_camel_case | @uri "hazards:\(.)") end |
    # Not mapped (see DECISIONS.md, "Notes")
    del(.OverarchingType) |
    if .AssociatedIndices then
        .AssociatedIndices |= [
            to_entries | .[] |
            (.key | sub(" ";"-")) as $group_id |
            .value[] |
            if $group_id == "Climdex" then
                @uri "cs:climdex/indices/\(.)"
            else
                "cs:\($group_id)/indices/\(. | to_camel_case)"
            end
        ]
    end |
    del(.Name)
) // .) |


{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        owl: "http://www.w3.org/2002/07/owl#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        cliso: "https://w3id.org/cliso/",
        vds: "https://w3id.org/vds/",
        dnswf: "https://w3id.org/dnswf/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dcterms: "http://purl.org/dc/terms/",
        cs: "https://w3id.org/climate-change-kg/data/",
        index: "https://w3id.org/climate-change-kg/data/metoffice/indices/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        parameter: "https://w3id.org/climate-change-kg/data/climdex/parameters/",
        variable: "https://w3id.org/climate-change-kg/data/variables/mip/",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        aggregation: "https://w3id.org/climate-change-kg/data/climdex/index-time-aggregations/",
        temporalgrid: "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/",
        ops: "https://w3id.org/climate-change-kg/data/wf/ops/",
        hazards: "https://w3id.org/climate-change-kg/data/hazard-types/",
        Id: "@id",
        Label: {"@id": "rdfs:label", "@language": "en"},
        Description: {"@id": "rdfs:comment", "@language": "en"},
        Definition: {"@id": "skos:definition", "@language": "en"},
        DefinitionSource: {"@id": "dcterms:source", "@type": "@id"},
        Aliases: {"@id": "skos:altLabel", "@language": "en"},
        Commentary: {"@id": "skos:note", "@language": "en"},
        EditorialNote: {"@id": "skos:editorialNote", "@language": "en"},
        References: {"@id": "dcterms:references", "@type": "@id"},
        RelatedTo: {"@id": "dul:isRelatedToConcept", "@type": "@id"},
        Specializations: "dul:isSpecializedBy",
        AssociatedIndices: {
            "@id": "cliso:hasIndicator",
            "@type": "@id"
        }
    },
    "@id": "hazards:ClimateHazardType",
    "@type": "cliso:HazardType",
    Label: "Climate hazard type",
    Specializations: .
}

