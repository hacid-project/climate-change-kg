# The spatial grid of the CORDEX-CMIP5 outputs that pool runs on different
# grids: the grid of the domain.
#
# The mapping of the CORDEX-CMIP5 datasets maps each page of the search results
# on its own: each run gives the outputs of its driving ensemble, ensemble,
# experiment and domain the grid of its own files (cordex_grid_iri in
# data-sources/cordex-cmip5/mapping/cordex-datasets.jq), which for some runs is
# a grid of their regional model, not that of the domain (rcm-grids.json, see
# data-sources/cordex-domains/DECISIONS.md). An output pooling runs on
# different grids would so depend on each of them, as on several spatial
# dimensions, which is not what it is. Here, once all the records are loaded,
# such an output depends on the grid of the domain only (decision of M.
# Ceriani, 2026-12-09). An output whose runs are all on the same grid keeps
# it.
#
# The grids of a domain are under cordex/grids/<domain>/ (the grid of the
# domain, cordex/grids/<domain>/ds, and those of the regional models,
# cordex/grids/<domain>/<rcm_name>/ds, or of one institute,
# cordex/grids/<domain>/<rcm_name>/<institute>/ds), each with its specialization
# (.../specialization).

PREFIX vds: <https://w3id.org/vds/>

DELETE {
    GRAPH ?graph {
        ?output vds:dependsOnVariable ?grid .
        ?output vds:isSpecializedAccordingTo ?specialization .
    }
}
INSERT {
    GRAPH ?graph {
        ?output vds:dependsOnVariable ?domain_grid .
        ?output vds:isSpecializedAccordingTo ?domain_specialization .
    }
}
WHERE {
    {
        SELECT ?output (SAMPLE(?some_grid) AS ?any_grid)
        WHERE {
            ?output vds:dependsOnVariable ?some_grid .
            FILTER(STRSTARTS(STR(?some_grid), "https://w3id.org/climate-change-kg/data/cordex/grids/"))
        }
        GROUP BY ?output
        HAVING (COUNT(DISTINCT ?some_grid) > 1)
    }
    BIND(REPLACE(STR(?any_grid), "^(.*/cordex/grids/[^/]+)/.*$", "$1") AS ?domain_path)
    BIND(IRI(CONCAT(?domain_path, "/ds")) AS ?domain_grid)
    BIND(IRI(CONCAT(?domain_path, "/specialization")) AS ?domain_specialization)
    GRAPH ?graph {
        ?output vds:dependsOnVariable ?grid .
        FILTER(STRSTARTS(STR(?grid), "https://w3id.org/climate-change-kg/data/cordex/grids/"))
        BIND(IRI(REPLACE(STR(?grid), "/ds$", "/specialization")) AS ?specialization)
    }
}
