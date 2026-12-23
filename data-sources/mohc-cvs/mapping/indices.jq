# The units of measure (data-sources/units)
include "units";

[
    "Transport",
    "Biodiversity/Ecosystems",
    "Marine Ecosystems",
    "Tourism"
] as $mohc_sectors |

(
    $mohc_sectors |
    map({key: ., value: @uri "mohcsector:\(.)"}) |
    from_entries
) as $mohc_sectors_map |

# The CF standard names (--slurpfile cf_names
# data-sources/cf-standard-names/data/standard-names.json), as object keys
($cf_names[0] | map({key: ., value: true}) | from_entries) as $cf_names |

def to_camel_case:
    split(" ") |
    map((.[:1] | ascii_upcase) + (.[1:] | ascii_downcase)) |
    join("");

# The links of an index (an entry of a group) to Climdex and to the indices of the other groups, as
# {type, related}: type is the relation given by the source (identicalTo, relatedTo, derivedFrom)
def index_links:
    if .LinkToCLIMDEX then
        {type: .CLIMDEXRelation, related: @uri "climdex:\(.LinkToCLIMDEX)"}
    else
        empty
    end,
    if .LinkedIndicators then
        .LinkedIndicatorRelation as $type |
        .LinkedIndicators | to_entries | .[] |
        (.key | sub(" ";"-")) as $group_id |
        .value[] |
        {type: $type, related: "cs:\($group_id)/indices/\(. | to_camel_case)"}
    else
        empty
    end;

# The identities that the source gives from several indices of a group, with different definitions, to the same
# index (UK CRI River Flood with return periods of 2, 5 and 10 years, each "identicalTo" Climate ADAPT River
# Flood): they cannot all be equivalences, as vds:isEquivalentTo is a vds:isLinearTransformationOf, symmetric and
# transitive, and those indices would become linear transformations of each other. They are mapped as related
# (dul:isRelatedToConcept), as "relatedTo" (data-sources/mohc-cvs/DECISIONS.md). Indices with the same
# definition (UK CRI Frost Days and Road Accident Risk, both identical to Climdex FD) keep their identities.
# Keys "<group> <related>".
(
    [
        to_entries[] | (.key | sub(" ";"-")) as $group_id |
        .value | to_entries[] | .value | .Definition as $definition |
        index_links | select(.type == "identicalTo") |
        {key: "\($group_id) \(.related)", definition: $definition}
    ] |
    group_by(.key) | map(select((map(.definition) | unique | length) > 1) | {key: .[0].key, value: true}) |
    from_entries
) as $shared_identities |



{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        cs: "https://w3id.org/climate-change-kg/data/",
        mohcsector: "https://w3id.org/climate-change-kg/data/mohc/sectors/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        climdex: "https://w3id.org/climate-change-kg/data/climdex/indices/",
        variable: "https://w3id.org/climate-change-kg/data/variables/mip/",
        cfvariable: "https://w3id.org/climate-change-kg/data/variables/cf/",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        label: {"@id": "rdfs:label", "@language": "en"},
        comment: {"@id": "rdfs:comment", "@language": "en"},
        acronym: "skos:notation",
        Definition: {"@id": "skos:definition", "@language": "en"},
        hasValuesOn: {
            "@id": "vds:hasValuesOn",
            "@type": "@id"
        },
        dependsOnVariable: {
            "@id": "vds:dependsOnVariable",
            "@type": "@id"
        },
        suggestedQuantization: {
            "@id": "vds:hasSuggestedQuantization",
            "@type": "@id"
        },
        derivedFrom: {
            "@id": "vds:derivedFromVariable",
            "@type": "@id"
        },
        relatedTo: {
            "@id": "dul:isRelatedToConcept",
            "@type": "@id"
        },
        identicalTo: {
            "@id": "vds:isEquivalentTo",
            "@type": "@id"
        },
        Sectors: {
            "@id": "dul:isClassifiedBy",
            "@type": "@id"
        },
        inScheme: {
            "@id": "skos:inScheme",
            "@type": "@id"
        },
        isDefinedIn: {
            "@reverse": "dul:defines"
        }
    },
    "@graph": [
        {
            "@id": "https://w3id.org/climate-change-kg/data/mohc/sectors",
            "@type": "skos:ConceptScheme",
            label: "MOHC index sectors"
        },
        (
            $mohc_sectors.[] |
            {
                "@id": @uri "mohcsector:\(.)",
                "@type": "dul:Concept",
                label: .,
                isDefinedIn: {"@id": "https://w3id.org/climate-change-kg/data/mohc/sectors"},
                inScheme: "https://w3id.org/climate-change-kg/data/mohc/sectors"
            }
        ),
        (
            to_entries | .[] |
            (.key | sub(" ";"-")) as $group_id |
            {
                "@id": @uri "cs:\($group_id)",
                "@type": "skos:ConceptScheme",
                label: .key
            },
            # the indices of the group, in its scheme (until release 2.0.0, also members of a collection
            # cs:<group>/indices, with the same members)
            (
                    .value | to_entries | .[] |
                    .key as $index_name |
                    .value as $index_body |
    #                (.key | to_camel_case) as $index_id |
                    [
                        .value.Variants[] |
                        .Type as $variant_type |
                        (.References[]? // null) as $reference |
                        $index_body |
                        (.inScheme = @uri "cs:\($group_id)") |
                        (."@type" = ["vds:DependentVariable", "vds:DeterministicVariable"]) |
                        # values at a place over a period (a year, a season, ...), as the
                        # Climdex indices (the depth of the ocean indices is fixed)
                        (.dependsOnVariable = ["dimension:geodetic", "dimension:time"]) |
                        (."@id" = "cs:\($group_id)/indices/\($index_name | to_camel_case)\(
                            if $variant_type == "absolute" then
                                ""
                            else 
                                "/\($variant_type)\(
                                    if $reference != null then
                                        "/\($reference)"
                                    else
                                        ""
                                    end
                                )"
                            end
                        )") |
                        (.label = "\($index_name)\(
                            if $variant_type == "absolute" then
                                ""
                            else 
                                " (\(
                                    if $variant_type == "change-relative" then
                                        "% "
                                    else
                                        ""
                                    end
                                )change\(
                                    if $reference != null then
                                        " from \($reference)"
                                    else
                                        ""
                                    end
                                ))"
                            end
                        )") |
                        if $variant_type == "change-relative" then
                            .Unit = "%"
                        end |
                        if .Unit then
                            # (the values of the index are in the space of its unit: the
                            # canonical unit of data-sources/units, or its node if not there)
                            .hasValuesOn = (.Unit | first(unknown_unit_node, unit_iri))
                        end |
                        del(.Unit) |
                        del(.Variants)
                    ] |
                    # (the source repeats some variants, e.g. three "absolute" variants of Cold Weather Alert:
                    # one node per IRI, so that no variant is derived from itself)
                    reduce .[] as $variant ([]; if any(.[]; ."@id" == $variant."@id") then . else . + [$variant] end) |
                    . as $variants |
                    range(. | length) |
                    (if . > 0 then $variants[. - 1] else null end) as $prev_variant |
                    $variants[.] |
                    if $prev_variant then
                        .derivedFrom = $prev_variant."@id"
                    else
                        (."@id" = "cs:\($group_id)/indices/\($index_name | to_camel_case)") +
                        (
                            [
                                if .AssociatedVariables then
                                    .AssociatedVariables[] |
                                    {
                                        type: "derivedFrom",
                                        # a CF standard name is a CF variable, any other name a MIP variable
                                        related: (if $cf_names[.] then @uri "cfvariable:\(.)" else @uri "variable:\(.)" end)
                                    }
                                else
                                    empty
                                end,
                                index_links |
                                if .type == "identicalTo" and $shared_identities["\($group_id) \(.related)"] then
                                    .type = "relatedTo"
                                end
                            ] |
                            group_by(.type) |
                            [
                                .[] | {
                                    key: .[0].type,
                                    value: [.[].related]
                                }
                            ] | from_entries
                        )
                    end |
                    if .Sectors then
                        .Sectors |= map($mohc_sectors_map[.] // @uri "sector:\(.)")
                    end |
                    del(.DefinitionSource) |
                    del(._AssociatedVariable) |
                    del(.AssociatedVariables) |
                    del(.LinkToCLIMDEX) | del(.CLIMDEXRelation) |
                    del(.LinkedIndicators) | del(.LinkedIndicatorRelation)
            )
        )
    ]
}

