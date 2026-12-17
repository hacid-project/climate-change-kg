# $cv_map: data/cv-map.json (--slurpfile)
$cv_map as [$cv_map_input] |

def to_camel_case:
    split("[ -/]";"g") |
    map((.[:1] | ascii_upcase) + (.[1:] | ascii_downcase)) |
    join("");

{
    text: "xsd:string",
    date: "xsd:date",
    number: "xsd:decimal",
    integer: "xsd:integer",
    duration: "xsd:duration"
} as $datatypes_map |

def cv_to_owl:
    if .class then
        {
            "@id": .class,
            "@type": "owl:Class"
        }
    elif .scheme then
        .scheme |
        (strings, (objects | @uri "schemes:\(.id)")) as $scheme_uri |
        {
            "@type": "owl:Restriction",
            onProperty: "skos:inScheme",
            hasValue: $scheme_uri
        }
    elif .collection then
        .collection |
        (strings, (objects | @uri "collections:\(.id)")) as $collection_uri |
        {
            "@type": "owl:Restriction",
            onProperty: "dul:isMemberOf",
            hasValue:  $collection_uri
        }
    elif .union then
        {
            "@type": "owl:Class",
            unionOf: [.union[] | cv_to_owl]
        }
    else
        {src: ., "@type": "unknown-cv"}
    end;

def type_to_owl:
    if .type | in($datatypes_map) then
        {
            "@id": $datatypes_map[.type],
            "@type": "rdfs:Datatype"
        }
    elif .type == "geodetic-region" then
        {
            "@id": "vds:GeodeticRegion",
            "@type": "owl:Class"
        }
    elif .type == "annually-recurring-interval" then
        # a part of the year recurring every year (e.g. the Januaries, or
        # December to March): a region of time made of the parts at the same
        # position in every period of a yearly periodic binning
        {
            "@id": "vds:PeriodicRegion",
            "@type": "owl:Class"
        }
    elif .type == "set" then
        if .items.type == "uri" then
            {
                "@type": "owl:Restriction",
                onProperty: "dul:hasMember",
                allValuesFrom: (.items | type_to_owl)
            }
        else
            {
                "@type": "owl:Restriction",
                onProperty: "dul:hasMember",
                allValuesFrom: {
                    "@type": "owl:Restriction",
                    onProperty: "dul:hasRegionDataValue",
                    allValuesFrom: (.items | type_to_owl)
                }
            }
        end
    elif .type == "range" then
        if .items.type == "uri" then
            {
                "@type": "owl:Class",
                intersectionOf:  [
                    "vds:Interval",
                    {
                        "@type": "owl:Restriction",
                        onProperty: "vds:hasUpperBoundary",
                        allValuesFrom: (.items | type_to_owl)
                    },
                    {
                        "@type": "owl:Restriction",
                        onProperty: "vds:hasLowerBoundary",
                        allValuesFrom: (.items | type_to_owl)
                    }
                ]
            }
        else
            # A range of literals (e.g. a period, as two dates) is a datatype
            # restriction: the expected type is the class of the datatype
            # restrictions on the datatype of the items (owl:onDatatype) with
            # one list of facets (owl:withRestrictions). As the other class
            # expressions, typed owl:Class; the cardinality is an
            # xsd:nonNegativeInteger, as the RDF mapping of OWL 2 requires
            {
                "@type": "owl:Class",
                intersectionOf:  [
                    {
                        "@type": "owl:Restriction",
                        onProperty: "owl:onDatatype",
                        allValuesFrom: (.items | type_to_owl)
                    },
                    {
                        "@type": "owl:Restriction",
                        onProperty: "owl:withRestrictions",
                        "owl:cardinality": {"@value": "1", "@type": "xsd:nonNegativeInteger"}
                    }
                ]
            }
        end
    elif .type == "range-or-exact" then
        {
            "@type": "owl:Class",
            unionOf:  [
                (.items | type_to_owl),
                (.type = "range" | type_to_owl)
            ]
        }
    elif .type == "uri" then
        $cv_map_input[.cv] | cv_to_owl
    else
        {src: ., "@type": "unknown-type"}
    end;

walk((
    select(.Name?) |
    (.Name | to_camel_case) as $op_id |
    ."@type" = "dnswf:Operation" |
    .Label = .Name |
    ."@id" = @uri "ops:\($op_id)" |
    del(.Name) |
    if .AssociatedData then
        .InformationRoles = [{
            "@type": "dnswf:InformationRole",
            "@id": @uri "ops:\($op_id)/associated-data",
            ExpectedType: .AssociatedData | type_to_owl
        }] |
        del(.AssociatedData)
    end
) // .) |

{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        owl: "http://www.w3.org/2002/07/owl#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        dnswf: "https://w3id.org/dnswf/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        cliso: "https://w3id.org/cliso/",
        dcterms: "http://purl.org/dc/terms/",
        index: "https://w3id.org/climate-change-kg/data/metoffice/indices/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        parameter: "https://w3id.org/climate-change-kg/data/climdex/parameters/",
        variable: "https://w3id.org/climate-change-kg/data/variables/mip/",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        aggregation: "https://w3id.org/climate-change-kg/data/climdex/index-time-aggregations/",
        temporalgrid: "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/",
        ops: "https://w3id.org/climate-change-kg/data/wf/ops/",
        schemes: "https://w3id.org/climate-change-kg/data/wf/schemes/",
        collections: "https://w3id.org/climate-change-kg/data/wf/collections/",
        Id: "@id",
        Label: {"@id": "rdfs:label", "@language": "en"},
        Description: {"@id": "rdfs:comment", "@language": "en"},
        Specializations: "dul:isSpecializedBy",
        ExpectedType: "dnswf:hasExpectedType",
        InformationRoles: "dul:definesRole",
        unionOf: {
            "@id": "owl:unionOf",
            "@type": "@id",
            "@container": "@list"
        },
        intersectionOf: {
            "@id": "owl:intersectionOf",
            "@type": "@id",
            "@container": "@list"
        },
        onProperty: {
            "@id": "owl:onProperty",
            "@type": "@id"
        },
        hasValue: {
            "@id": "owl:hasValue",
            "@type": "@id"
        },
        allValuesFrom: {
            "@id": "owl:allValuesFrom",
            "@type": "@id"
        }
    },
    "@id": "ops:CaseOperation",
    "@type": "dnswf:Operation",
    Label: "Case operation",
    Description: "Any operation on a case of a climate service.",
    Specializations: [
        # (no description in the source)
        (.[] | select(."@id" == "ops:CreateCase") | .Description //= "The operation that creates a case."),
        {
            "@id": "ops:HandleCase",
            "@type": "dnswf:Operation",
            Label: "Handle case",
            Description: "Any operation that handles an existing case.",
            Specializations: [
                .[] | select(."@id" != "ops:CreateCase")
            ]
        }
    ]
}

