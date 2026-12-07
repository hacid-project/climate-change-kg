# The CORDEX-CMIP5 experiments (a domain and an experiment, e.g.
# experiment;project=cordex-cmip5;domain=EUR-44i;experiment=rcp85) with
# statistical downscalings.
#
# The mapping of the CORDEX-CMIP5 datasets maps each page of the search results
# on its own, so it cannot tell whether an experiment has both dynamical and
# statistical downscalings: its node is a cliso:ClimateModelIntercomparisonExperiment
# and a cliso:DynamicalDownscaling as given by the records of the regional
# climate models, a cliso:EnsembleProjectionProduction and a cliso:Downscaling as
# given by those of the statistical models (statistical_downscaling_models in
# data-sources/cordex-cmip5/mapping/data-issues.json, see
# data-sources/cordex-cmip5/DECISIONS.md). Here, once all the records are
# loaded:
# - an experiment whose components are all statistical downscalings is a
#   cliso:StatisticalDownscaling (in CORDEX-CMIP5, those of the domain AUS, with
#   BOM-SDM only);
# - an experiment with a statistical downscaling among its components is not a
#   climate simulation: the types given by the records of the regional climate
#   models are removed (in CORDEX-CMIP5, the experiments historical and
#   rcp85 on EUR-44i, with DeepESD-EE and regional climate models).
# The ensembles of the statistical downscalings (each of a domain, experiment
# and model, and of a driving model too) are typed by the mapping.

PREFIX rdf:  <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX dul: <http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#>
PREFIX cliso: <https://w3id.org/cliso/>

INSERT {
    GRAPH ?graph { ?experiment rdf:type cliso:StatisticalDownscaling }
}
WHERE {
    GRAPH ?graph {
        ?experiment rdf:type cliso:Downscaling ;
            dul:hasComponent ?ensemble .
        ?ensemble rdf:type cliso:StatisticalDownscaling .
        FILTER NOT EXISTS {
            ?experiment dul:hasComponent ?other .
            ?other rdf:type cliso:DynamicalDownscaling .
        }
    }
} ;

DELETE {
    GRAPH ?graph {
        ?experiment rdf:type cliso:ClimateModelIntercomparisonExperiment , cliso:DynamicalDownscaling .
    }
}
WHERE {
    GRAPH ?graph {
        ?experiment rdf:type cliso:Downscaling ;
            dul:hasComponent ?ensemble .
        ?ensemble rdf:type cliso:StatisticalDownscaling .
    }
}
