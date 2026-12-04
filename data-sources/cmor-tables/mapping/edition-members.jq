# Mapping to JSON-LD of the members of an edition of the CMOR tables: the
# variables of the KG that the edition defines (skos:inScheme the edition, see
# editions.jq), found by resolving each of its variable entries as the
# variables of the datasets are resolved (mip_variable_resolution, see
# mip-mapping.md): a current MIP variable or a previous variable.
#
# The name of a variable in the KG is its untyped skos:notation (the out_name
# of the current edition, or of the edition of a previous variable). Where the
# out_name in this edition differs (a rename, see mip-mapping.md), the variable
# also has it as a skos:notation typed by the datatype of the names of the
# edition (edition_name_datatype), e.g. "ch4" in CMIP6 6.0.13 for the MIP
# variable ch4Clim (the climatology of Amon).
#
# The entries that resolve to no variable of the KG ($kg_variables) are not
# members: they are the formula terms and the coordinates that the CMIP5 and
# CMIP6 tables list as variables (a, ap, p0, ..., lat, lon_vertices), see
# ../DECISIONS.md. With --arg excluded true, the output is instead the list of
# these entries ({table, out_name, iri}), for the check of the mapping.
#
# Input: the array of the tables of the edition (see variables-jsonld.jq).
# Arguments: --arg era <era> --arg version <version>, --slurpfile kg_variables
# data-sources/cmor-tables/data/variable-iris.json (the IRIs of the MIP and
# previous variables, rule cmor_tables_variable_iris)
#
#   jq -L data-sources/cmor-tables/mapping -L data-sources/units/mapping --arg era cmip6 --arg version 6.0.13 \
#       --slurpfile kg_variables data-sources/cmor-tables/data/variable-iris.json \
#       -f data-sources/cmor-tables/mapping/edition-members.jq data-sources/cmor-tables/data/cmip6/6.0.13.json

include "./variables-jsonld";
include "./mip-variables";
include "./edition-iris";

{era: $era, version: $version} as $edition |
mip_mapping_index(mip_mapping) as $index |
($kg_variables[0] | map({key: ., value: true}) | from_entries) as $kg |
[
    variable_entries[] |
    {out_name, era: $era, table, dimensions, quantity: .standard_name, units} |
    .out_name as $name |
    .table as $table |
    mip_variable_resolution_indexed($index; null) |
    {iri: mip_variable_resolution_iri, name: .id, out_name: $name, table: $table}
] |
if $ARGS.named.excluded == "true" then
    map(select($kg[.iri] | not) | {table, out_name, iri}) | unique
else
    {
        "@context": editions_context,
        "@graph": (
            map(select($kg[.iri])) |
            group_by(.iri) |
            map(
                {
                    "@id": .[0].iri,
                    inScheme: ($edition | edition_iri),
                    notation: (
                        [.[] | select(.out_name != .name) | .out_name] | unique |
                        map({"@value": ., "@type": ($edition | edition_name_datatype)})
                    )
                } |
                if .notation == [] then del(.notation) end
            )
        )
    }
end
