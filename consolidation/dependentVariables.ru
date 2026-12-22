# The explicit type of the dependent variables: what depends on a variable
# (vds:dependsOnVariable) is a vds:DependentVariable.
#
# VDS gives it as the domain of the property, but the endpoint does not serve
# that inference, and the dump has none. The dependences are given by several
# mappings and completed by the other updates, so the type is given here, after
# them, in the graph of the dependence. It is not repeated where a type of the
# variable already is a subclass of vds:DependentVariable (e.g.
# vds:QuantileFunction): the KG does not state the types that follow from
# another one (checkup-queries/redundant-type.rq).

PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX vds: <https://w3id.org/vds/>

INSERT {
    GRAPH ?graph {
        ?variable a vds:DependentVariable
    }
}
WHERE {
    {
        SELECT DISTINCT ?graph ?variable
        WHERE {
            GRAPH ?graph {
                ?variable vds:dependsOnVariable ?other
            }
        }
    }
    FILTER NOT EXISTS {
        ?variable rdf:type/rdfs:subClassOf* vds:DependentVariable
    }
};
