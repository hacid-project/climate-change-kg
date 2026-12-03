PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX vds: <https://w3id.org/vds/>

DELETE {
    GRAPH ?g {
        ?region ?p ?o
    }
}
WHERE {
    ?region a vds:Region
    GRAPH ?g {
        ?region ?p ?o
    }
    FILTER NOT EXISTS {
        ?s ?p2 ?region
    }
};

DELETE {
    GRAPH ?g {
        ?point ?p ?o
    }
}
WHERE {
    ?point a vds:Point
    GRAPH ?g {
        ?point ?p ?o
    }
    FILTER NOT EXISTS {
        ?s ?p2 ?point
    }
};
