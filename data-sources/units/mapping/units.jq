# The units of measure of the KG, shared by the mappings of the sources: a
# canonical unit for each UCUM code, with the unit strings of the sources that
# denote it (unit-table.json, curated, see ../DECISIONS.md).
#
# Usage: jq -L data-sources/units/mapping (or the relative path from the
# directory where jq runs), and in the mapping:
#   include "units";
#   "kg m-2 s-1" | unit_iri    # .../unitsofmeasure/kg.m-2.s-1
#   "kg m-2 s-1" | unknown_unit_node   # nothing, as the unit is in the table
#
# The canonical units are described once, in the graph of the KG
# (units-jsonld.jq: rdf/units.jsonld): the mappings only refer to them. A
# string that is not in the table gets the IRI of the string itself, and the
# mapping that uses it writes its node (unknown_unit_node), with the string as
# label and notation: the shapes warn about it (a unit of measure without UCUM code), and
# it can then be added to unit-table.json.

import "./unit-table" as $UNIT_TABLE;

def unit_table: $UNIT_TABLE::UNIT_TABLE[0];

def unit_namespace: "https://w3id.org/climate-change-kg/data/unitsofmeasure/";

# The UCUM code of a unit string of a source (its notations or its code), or
# null if it is not in the table
def unit_code:
    . as $string |
    first(unit_table[] | select(.ucum == $string or any(.notations[]; . == $string)) | .ucum) // null;

def unit_iri:
    unit_namespace + ((unit_code // .) | @uri);

# The node to write in a mapping for a unit string that is not in the table:
# its IRI, type, and the string as label and notation (nothing for a unit of
# the table)
def unknown_unit_node:
    select(unit_code == null) |
    {
        "@id": unit_iri,
        "@type": ["UnitOfMeasure", "Continuum", "UnboundedDimensionalSpace" | "https://w3id.org/vds/\(.)"],
        # (a dimensional space has values on itself)
        "https://w3id.org/vds/hasValuesOn": {"@id": unit_iri},
        "http://www.w3.org/2000/01/rdf-schema#label": .,
        "http://www.w3.org/2004/02/skos/core#notation": .
    };
