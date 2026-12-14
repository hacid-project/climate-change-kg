def to_camel_case:
    split(" ") |
    map((.[:1] | ascii_upcase) + (.[1:] | ascii_downcase)) |
    join("");

# Local name of an operation, as in mapping/operations.jq (split also on "-"
# and "/", e.g. "Apply additional spatial and/or temporal downscaling":
# ApplyAdditionalSpatialAndOrTemporalDownscaling)
def operation_id:
    split("[ -/]";"g") |
    map((.[:1] | ascii_upcase) + (.[1:] | ascii_downcase)) |
    join("");

walk((
    select(.Name?) |
    (.Name | to_camel_case) as $method_id |
    ."@type" = "dul:Method" |
    .Label = .Name |
    ."@id" = @uri "methods:\($method_id)" |
    del(.Name) |
    # The sources of the definition: the URLs in its references, which may also
    # name the work or say how the definition was adapted (see DECISIONS.md,
    # "Definitions")
    if .DefinitionSources then
        .DefinitionSources |= [.[] | scan("https?://[^\\s]+") | sub("[).,;]+$"; "")]
    end |
    if .ApplicableToOperations then
        .ApplicableToOperations |= map(operation_id | @uri "ops:\(.)")
    end
) // .) |


{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        owl: "http://www.w3.org/2002/07/owl#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        skos: "http://www.w3.org/2004/02/skos/core#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        index: "https://w3id.org/climate-change-kg/data/metoffice/indices/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        parameter: "https://w3id.org/climate-change-kg/data/climdex/parameters/",
        variable: "https://w3id.org/climate-change-kg/data/variables/mip/",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        aggregation: "https://w3id.org/climate-change-kg/data/climdex/index-time-aggregations/",
        temporalgrid: "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/",
        ops: "https://w3id.org/climate-change-kg/data/wf/ops/",
        methods: "https://w3id.org/climate-change-kg/data/wf/methods/",
        Id: "@id",
        Label: {
            "@id": "rdfs:label",
            "@language": "en"
        },
        Description: {
            "@id": "rdfs:comment",
            "@language": "en"
        },
        Alias: {
            "@id": "skos:altLabel",
            "@language": "en"
        },
        Definition: {
            "@id": "skos:definition",
            "@language": "en"
        },
        DefinitionSources: {
            "@id": "dcterms:source",
            "@type": "@id"
        },
        Methods: {
            "@id": "dul:isSpecializedBy",
            "@type": "@id"
        },
        # The operations a method is applicable to (see DECISIONS.md)
        ApplicableToOperations: {
            "@id": "dul:associatedWith",
            "@type": "@id"
        }
    },
    "@id": "methods:ClimateCaseMethod",
    "@type": "dul:Method",
    Label: "Climate case method",
    Methods: .
}

