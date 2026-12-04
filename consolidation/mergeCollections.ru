PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX dul: <http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#>
PREFIX skos: <http://www.w3.org/2004/02/skos/core#>
PREFIX dcat: <http://www.w3.org/ns/dcat#>

# The standard variables: the variables of the current versions of the CF
# standard name table and of the CMOR tables (the CF variables and the current
# MIP variables; the previous MIP variables are only in the schemes of their
# editions). Until release 2.0.0, all the members of the collections of the CF
# and MIP variables (its components), previous MIP variables included.
INSERT {
    GRAPH <https://w3id.org/climate-change-kg/data/variables> {
        <https://w3id.org/climate-change-kg/data/variables>
            a dul:Collection;
            rdfs:label "Standard variables"@en;
            rdfs:comment "Collection of the standard variables represented in this knowledge graph: the variables of the current versions of the CF standard name table and of the CMOR tables."@en;
            dul:hasMember ?var.
    }
}
WHERE {
    VALUES ?vocabulary {
        <https://w3id.org/climate-change-kg/data/vocabularies/cf-standard-names>
        <https://w3id.org/climate-change-kg/data/vocabularies/cmor-tables>
    }
    ?vocabulary dcat:hasCurrentVersion ?scheme.
    ?var skos:inScheme ?scheme
};

# The standard indices: the indices of the Climdex and MOHC schemes. Until
# release 2.0.0, the members of the collections of the same indices (its
# components).
INSERT {
    GRAPH <https://w3id.org/climate-change-kg/data/indices> {
        <https://w3id.org/climate-change-kg/data/indices>
            a dul:Collection;
            rdfs:label "Standard indices"@en;
            rdfs:comment "Collection of all the standard indices represented in this knowledge graph: the indices of Climdex and of the MOHC index groups (ETCCDI, Climate-ADAPT, Copernicus CCS, UK CRI)."@en;
            dul:hasMember ?index.
    }
}
WHERE {
    VALUES ?scheme {
        <https://w3id.org/climate-change-kg/data/climdex/indices>
        <https://w3id.org/climate-change-kg/data/Climate-ADAPT>
        <https://w3id.org/climate-change-kg/data/Copernicus-CCS>
        <https://w3id.org/climate-change-kg/data/ETCCDI>
        <https://w3id.org/climate-change-kg/data/UK-CRI>
    }
    ?index skos:inScheme ?scheme
};
