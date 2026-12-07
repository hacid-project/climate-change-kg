PREFIX dul: <http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#>
PREFIX cliso: <https://w3id.org/cliso/>
PREFIX skos: <http://www.w3.org/2004/02/skos/core#>
PREFIX dcterms: <http://purl.org/dc/terms/>
PREFIX rdf:  <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX mips: <https://w3id.org/climate-change-kg/data/mips/>

INSERT {
    GRAPH ?gcm_simulation_graph {
        ?gcm_simulation rdfs:comment ?gcm_simulation_descr
    }
}
WHERE {
    SELECT
        ?gcm_simulation
        ?gcm_simulation_graph
        # The description, in English: the labels joined are with and without language
        (
            STRLANG(STR(CONCAT(
                "GCM simulation from CMIP5. ",
                "Experiment: ", ?experiment_label, ". ",
                ?gcm_descr,
                "Ensemble member: ",
                ?gcm_simulation_member_id,
                "."
            )), "en") AS ?gcm_simulation_descr
        )
    WHERE {
        {
            SELECT
                ?experiment
                ?gcm_simulation
                ?gcm_simulation_graph
                (
                    CONCAT(
                        "The GCM used is ", ?gcm_label,
                        " (",
                        GROUP_CONCAT(COALESCE(?gcm_inst_label, ?gcm_inst_code); SEPARATOR="; ") ,
                        "). "
                    ) AS ?gcm_descr
                )
            WHERE {
                mips:cmip5 dul:hasComponent ?experiment.
                ?experiment dul:hasComponent+ ?gcm_simulation.
                GRAPH ?gcm_simulation_graph {
                    ?gcm_simulation a cliso:GlobalClimateSimulation, cliso:SingleSimulation
                }.
                ?gcm_simulation cliso:usesModel ?gcm.
                ?gcm rdfs:label ?gcm_label;
                    cliso:isMaintainedBy ?gcm_inst .
                ?gcm_inst skos:notation ?gcm_inst_code .
                OPTIONAL {
                    ?gcm_inst rdfs:label ?gcm_inst_label .
                }

                FILTER NOT EXISTS { ?gcm_simulation rdfs:comment ?_already }
            }
            GROUP BY ?experiment ?gcm_simulation_graph ?gcm_simulation ?gcm_label
        }

        # (the description of the CMIP5 experiment, e.g. "1 percent per year CO2")
        ?experiment rdfs:comment ?experiment_label.

        ?gcm_simulation dcterms:identifier ?gcm_simulation_member_id.
    }
}
