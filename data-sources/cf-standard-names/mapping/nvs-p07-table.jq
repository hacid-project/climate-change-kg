# Table of the concepts of the CF standard names in the NERC Vocabulary Server
# (NVS, collection P07), committed as mapping/nvs-p07.json and read by
# standard-names.jq to link each CF variable to its concept (skos:exactMatch):
# the identifier (the last segment of the IRI
# http://vocab.nerc.ac.uk/collection/P07/current/<identifier>/) of the concept
# that is not deprecated, for each standard name.
#
# Input: the results (SPARQL JSON) of nvs-p07.rq on the collection P07.
# Arguments: --arg version <version of the CF standard name table of
# config.yaml>, --arg url <URL of the collection>, --arg checked <date>. Fails
# if P07 is at another version (NVS serves only its current version) or if a
# name has several concepts that are not deprecated.

.results.bindings as $rows |
([$rows[].version.value] | unique) as $versions |
if $versions != [$version] then
    error("P07 is at version \($versions | join(", ")), not \($version) (cf_standard_names.version of config.yaml)")
else . end |
{
    version: $version,
    source: $url,
    checked: $checked,
    concepts: (
        [
            $rows[] |
            select((.deprecated.value // "false") == "false") |
            {key: .label.value, value: (.concept.value | capture("/collection/P07/current/(?<id>[^/]+)/$").id)}
        ] |
        group_by(.key) |
        map(
            if length > 1 then error("several concepts of P07 for \(.[0].key): \(map(.value) | join(", "))")
            else .[0] end
        ) |
        from_entries
    )
}
