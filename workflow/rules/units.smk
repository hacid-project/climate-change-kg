# The units of measure of the KG, shared by the mappings of the sources: a
# canonical unit for each UCUM code (data-sources/units/mapping/unit-table.json,
# curated), mapped with jq to rdf/units.jsonld with the physical dimensions
# they are based on. The mappings that write units refer to them through the
# jq module data-sources/units/mapping/units.jq (UNITS_MODULE: an input of
# their rules, so that they run again when the table changes).

UNITS_MODULE = [
    "data-sources/units/mapping/units.jq",
    "data-sources/units/mapping/unit-table.json",
]

# Duration of the temporal intervals, in the same folder (-L) as the units
DURATIONS_MODULE = ["data-sources/units/mapping/durations.jq"]


rule units:
    input:
        "data-sources/units/rdf/units.jsonld",


rule units_map:
    input:
        UNITS_MODULE,
        mapping="data-sources/units/mapping/units-jsonld.jq",
    output:
        "data-sources/units/rdf/units.jsonld",
    log:
        "logs/units/map.log",
    shell:
        "jq -n -L data-sources/units/mapping -f {input.mapping:q} > {output:q} 2> {log:q}"
