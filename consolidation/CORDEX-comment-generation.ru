PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX rdf:  <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX dul: <http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#>
PREFIX vds: <https://w3id.org/vds/>
PREFIX cliso: <https://w3id.org/cliso/>
PREFIX skos: <http://www.w3.org/2004/02/skos/core#>
PREFIX dcterms: <http://purl.org/dc/terms/>
PREFIX mips: <https://w3id.org/climate-change-kg/data/mips/>
PREFIX dimension: <https://w3id.org/climate-change-kg/data/dimensions/>
PREFIX georeference: <https://w3id.org/climate-change-kg/data/dimensions/geodetic/reference-frames/>

INSERT {    
    GRAPH ?rcm_simulation_graph {
        ?rcm_simulation rdfs:comment ?rcm_simulation_descr
    }
}
WHERE {
    SELECT
        ?rcm_simulation
        ?rcm_simulation_graph
        # The description, in English: the labels joined are with and without language
        (
            STRLANG(STR(CONCAT(
                ?run_descr, " from CORDEX, ",
                "covering the ", ?cordex_domain_descr,
                IF(BOUND(?geodetic_resolution),
                    CONCAT(
                        " Resolution: ", STR(?geodetic_resolution), " degrees",
                        " or ~", STR(?geodetic_resolution_km), " km",
                        IF(?geodetic_reference_frame = georeference:WGS84, " (regular grid)", ""),
                    "."
                    ),
                    ""
                ),
                " Experiment: ", ?experiment_label, ". ",
                ?gcm_descr,
                ?rcm_descr,
                "Ensemble member: ", ?gcm_simulation_member_id, "."
            )), "en") AS ?rcm_simulation_descr
        )
    WHERE {
        {
            SELECT
                ?rcm_simulation ?rcm_descr ?run_descr
                ?gcm_simulation
                ?rcm_simulation_graph
                (
                    CONCAT(
                        "The GCM used is ", ?gcm_label,
                        " (",
                        GROUP_CONCAT(COALESCE(?gcm_inst_label, ?gcm_inst_code); SEPARATOR="; ") ,
                        "). "
                    ) AS ?gcm_descr
                )
            WHERE {
                {
                    SELECT
                        ?rcm_simulation
                        ?rcm_simulation_graph
                        ?run_descr
                        (
                            CONCAT(
                                "The ", ?model_descr, " used is ", ?rcm_label,
                                " (",
                                GROUP_CONCAT(COALESCE(?rcm_inst_label, ?rcm_inst_code); SEPARATOR="; ") ,
                                "). "
                            ) AS ?rcm_descr
                        )
                    WHERE {
                        # The runs of the regional climate models, and those of
                        # the statistical models (statistical downscalings,
                        # whose model is a participant, see
                        # data-sources/cordex-cmip5/DECISIONS.md)
                        GRAPH ?rcm_simulation_graph {
                            {
                                ?rcm_simulation a cliso:DynamicalDownscaling, cliso:SingleSimulation
                                BIND("RCM simulation" AS ?run_descr)
                                BIND("RCM" AS ?model_descr)
                            }
                            UNION
                            {
                                ?rcm_simulation a cliso:StatisticalDownscaling, cliso:SingleProjectionProduction
                                BIND("Statistical downscaling" AS ?run_descr)
                                BIND("statistical downscaling model" AS ?model_descr)
                            }
                        }
                        ?rcm_simulation ^dul:hasComponent+ mips:cordex-cmip5;
                            cliso:usesModel|dul:hasParticipant ?rcm.
                    
                        ?rcm rdfs:label ?rcm_label;
                            cliso:isMaintainedBy ?rcm_inst .
                        ?rcm_inst skos:notation ?rcm_inst_code .
                        OPTIONAL {
                        ?rcm_inst rdfs:label ?rcm_inst_label .
                        }
                    
                        FILTER NOT EXISTS { ?rcm_simulation rdfs:comment ?_already }

                    }
                    GROUP BY ?rcm_simulation_graph ?rcm_simulation ?rcm_label ?run_descr ?model_descr
                }

                ?rcm_simulation cliso:isDownscalingOf ?gcm_simulation.
            
                ?gcm_simulation a cliso:GlobalClimateSimulation, cliso:SingleSimulation ;
                    cliso:usesModel ?gcm.
                ?gcm rdfs:label ?gcm_label;
                    cliso:isMaintainedBy ?gcm_inst .
                ?gcm_inst skos:notation ?gcm_inst_code .
                OPTIONAL {
                    ?gcm_inst rdfs:label ?gcm_inst_label .
                }

            }
            GROUP BY ?rcm_simulation_graph ?rcm_simulation ?rcm_descr ?run_descr ?gcm_simulation ?gcm_label
        }

        mips:cmip5 dul:hasComponent ?experiment.
        # (the description of the CMIP5 experiment, e.g. "1 percent per year CO2")
        ?experiment rdfs:comment ?experiment_label;
            dul:hasComponent+ ?gcm_simulation.

        ?gcm_simulation a cliso:GlobalClimateSimulation, cliso:SingleSimulation;
            dcterms:identifier ?gcm_simulation_member_id.

        ?rcm_simulation vds:hasOutput/vds:dependsOnVariable ?geodetic_variable.

        ?geodetic_variable
            vds:basedOnDimensionalSpace ?geodetic_reference_frame;
            dul:isConstituentOf ?cordex_domain;
            vds:adoptsQuantization/vds:hasResolutionValue ?geodetic_resolution.
    
        ?geodetic_reference_frame vds:basedOnDimensionalSpace* dimension:geodetic.

        VALUES (?geodetic_resolution ?geodetic_resolution_km) {
            ("0.125"^^xsd:float 12.5)
            ("0.25"^^xsd:float 25.0)
            ("0.5"^^xsd:float 50.0)
            ("0.11"^^xsd:float 12.5)
            ("0.22"^^xsd:float 25.0)
            ("0.44"^^xsd:float 50.0)
        }

        ?cordex_domain rdfs:comment ?cordex_domain_descr.
    }
}