# JSON-LD context of the UKCP18 datasets (datasets.jq) and of their local
# variables (variables.jq)

import "./mapping/jsonld" as JSONLD;

def context:
(
    {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        index: "https://w3id.org/climate-change-kg/data/climdex/indices/",
        sector: "https://w3id.org/climate-change-kg/data/climdex/sectors/",
        parameter: "https://w3id.org/climate-change-kg/data/climdex/parameters/",
        variable: "https://w3id.org/climate-change-kg/data/variables/mip/",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        aggregation: "https://w3id.org/climate-change-kg/data/climdex/index-time-aggregations/",
        temporalgrid: "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/",
        time: "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/",
        geodetic: "https://w3id.org/climate-change-kg/data/dimensions/geodetic/reference-frames/",
        # the label of a resource that is its identifier (without language; label
        # is for the labels in English)
        id_label: "rdfs:label",
        # (an acronym is an identifier too)
        acronym: "skos:notation",
        ensemble: {
            "@reverse": "dul:hasComponent"
        },
        # a dataset that is part of another one
        is_part_of: {
            "@reverse": "dul:hasComponent"
        },
        # a rescaled version of a dataset (a dataset is a variable)
        is_rescaled_version_of: {
            "@reverse": "vds:hasRescaledVersion",
            "@type": "@id"
        }
    } +
    (
        {
            "@type": {
                "@id": {
                    has_output: "vds:hasOutput",
                    sub_dataset: "dul:hasComponent",
                    dependent_variable: "vds:holdsSpecializationOfVariable",
                    single_dependent_variable: "vds:isSpecializationOfVariable",
                    independent_variable: "vds:dependsOnVariable",
                    downscaling_of: "cliso:isDownscalingOf", 
                    model: "cliso:usesModel", 
                    scenario: "cliso:refersToScenario", 
                    gwl: "cliso:refersToGlobalWarmingLevel", 
                    maintained_by: "cliso:isMaintainedBy",
                    specialization_criterion: "vds:isSpecializedAccordingTo",
                    specialization_on: "vds:isSpecializationOn",
                    selected_region: "vds:hasSelectedRegion",
                    based_on_ds: "vds:basedOnDimensionalSpace",
                    discretization: "vds:adoptsQuantization",
                    exact_bounding_region: "vds:hasExactBoundingRegion",
                    is_member_of: "dul:isMemberOf",
                    is_anomaly_of: "vds:isAnomalyOf",
                    has_baseline_region: "vds:hasBaselineRegion",
                    is_probabilistic_representation_of: "vds:isProbabilisticRepresentationOf",
                    derived_from_variable: "vds:derivedFromVariable",
                    # a dataset derived from another one (a dataset is a variable)
                    derived_from: "vds:derivedFromVariable",
                    input: "vds:hasInput",
                    is_linear_transformation_of: "vds:isLinearTransformationOf",
                    is_equivalent_to: "vds:isEquivalentTo",
                    has_values_on: "vds:hasValuesOn",
                    # a deprecated resource (an IRI of an earlier release) to
                    # the one that replaces it
                    replaced_by: "dcterms:isReplacedBy"
                },
                "http://www.w3.org/2001/XMLSchema#boolean": {
                    deprecated: "http://www.w3.org/2002/07/owl#deprecated"
                },
                "http://www.w3.org/2001/XMLSchema#dateTime": {
                    start_datetime: "vds:hasStartDateTime",
                    end_datetime: "vds:hasEndDateTime"
                },
                "http://www.w3.org/2001/XMLSchema#duration": {
                    resolution_value: "vds:hasResolutionValue",
                    period_value: "vds:hasPeriodValue",
                    in_period_resolution_value: "vds:hasInPeriodResolutionValue",
                    # (of the periods at a global warming level in a scenario)
                    duration_value: "vds:hasDurationValue"
                }
            },
            "@language": {
                en: {
                    label: "rdfs:label",
                    comment: "rdfs:comment"
                }
            }

        } | JSONLD::unpack
    )
);
