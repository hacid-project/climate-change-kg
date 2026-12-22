# The canonical units of measure of the KG (unit-table.json) as JSON-LD
# (rdf/units.jsonld), with the physical dimensions they are based on. Run with
# jq -n -L data-sources/units/mapping -f data-sources/units/mapping/units-jsonld.jq
#
# Each unit is a dimensional space (vds:UnitOfMeasure), labelled by its UCUM
# code (qudt:ucumCode), with the unit strings of the sources that denote it as
# notations (skos:notation), the same unit of QUDT if any (skos:exactMatch),
# and the dimension of the quantities it measures (vds:basedOnDimensionalSpace).
# Each dimension, identified by its QUDT dimension vector (exponents of amount
# of substance A, electric current E, length L, luminous intensity I, mass M,
# temperature H and time T, and D1 for the dimensionless quantities), is a
# continuum (vds:Continuum), the same as (skos:exactMatch) the vector of QUDT.

include "units";

def dimension_iri: "https://w3id.org/climate-change-kg/data/dimensions/physical/\(.)";

# Label of a dimension vector, with the symbols and the order of ISO 80000-1
# (L, M, T, I, Θ, N, J), e.g. A0E0L-2I0M1H0T-1D0: "L-2 M T-1"
def dimension_symbols:
    capture("^A(?<A>-?[0-9]+)E(?<E>-?[0-9]+)L(?<L>-?[0-9]+)I(?<I>-?[0-9]+)M(?<M>-?[0-9]+)H(?<H>-?[0-9]+)T(?<T>-?[0-9]+)D(?<D>[0-9]+)$") as $exponents |
    [
        ["L", "L"], ["M", "M"], ["T", "T"], ["E", "I"], ["H", "Θ"], ["A", "N"], ["I", "J"] |
        $exponents[.[0]] as $exponent |
        select($exponent != "0") |
        .[1] + (if $exponent == "1" then "" else $exponent end)
    ] |
    join(" ");

def dimension_label:
    dimension_symbols |
    if . == "" then "Dimensionless quantities" else "Quantities of dimension \(.)" end;

{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        vds: "https://w3id.org/vds/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        qudt: "http://qudt.org/schema/qudt/",
        unit: "http://qudt.org/vocab/unit/",
        qkdv: "http://qudt.org/vocab/dimensionvector/",
        label: "rdfs:label",
        notation: "skos:notation",
        ucumCode: "qudt:ucumCode",
        exactMatch: {"@id": "skos:exactMatch", "@type": "@id"},
        hasValuesOn: {"@id": "vds:hasValuesOn", "@type": "@id"},
        basedOnDimensionalSpace: {"@id": "vds:basedOnDimensionalSpace", "@type": "@id"}
    },
    "@graph": [
        # Units of measure
        (
            unit_table[] |
            {
                "@id": (.ucum | unit_iri),
                # (the scale of the values in the unit: all the numbers, with no maximum)
                "@type": ["vds:UnitOfMeasure", "vds:Continuum", "vds:UnboundedDimensionalSpace"],
                # (a dimensional space has values on itself)
                hasValuesOn: (.ucum | unit_iri),
                label: .ucum,
                ucumCode: .ucum,
                notation: .notations,
                exactMatch: (if .qudt != null then "unit:\(.qudt)" else null end),
                basedOnDimensionalSpace: (.dimension | dimension_iri)
            } |
            with_entries(select(.value != null))
        ),
        # Physical dimensions
        (
            [unit_table[].dimension] | unique | .[] |
            {
                "@id": dimension_iri,
                "@type": ["vds:Continuum", "vds:UnboundedDimensionalSpace"],
                hasValuesOn: dimension_iri,
                label: {"@value": dimension_label, "@language": "en"},
                exactMatch: "qkdv:\(.)"
            }
        )
    ]
}
