# Mapping of the probes of the ESGF metadata harvest
# (probes_<date>_<project>.summary.json, inputs) to JSON-LD: for each project
# and data node probed, the service of the files of the project by the data
# node (dcat:DataService, part of the data node) with its availability at the
# harvest (adms:status, a concept of data-sources/esgf-harvest/esgf.ttl): serving
# if at least 8 of 10 probes got the file, partly serving if some did, not
# serving if none did (the classes of the summaries). The services and the data
# nodes are also given by the mappings of the datasets (esgf_copies_jsonld in
# data-sources/cmip5/mapping/esgf.jq), with the same IRIs and labels.
#
# Usage: jq -n -L data-sources/cmip5/mapping -f data-nodes.jq <probe summaries>

include "esgf";

def availability:
    if .probes > 0 and .serving >= 0.8 * .probes then "serving"
    elif .serving > 0 then "partly-serving"
    else "not-serving"
    end;

[
    inputs |
    .project as $project |
    .harvest as $harvest |
    .data_nodes | to_entries[] |
    (.key | esgf_data_node_iri) as $node |
    {
        "@id": (.key | esgf_data_node_service_iri($project)),
        "@type": "dcat:DataService",
        "rdfs:label": "\(.key), \($project | esgf_project_label)",
        "dcterms:isPartOf": id($node),
        "adms:status": id(ns + "esgf/availability/" + (.value | availability)),
        "rdfs:comment": ("Files of \($project | esgf_project_label) on the data node \(.key): \(.value.serving) of \(.value.probes) probes got the file at the harvest of \($harvest) (\(.value.datasets_listed) dataset versions listed)." | en)
    },
    {
        "@id": $node,
        "@type": "dcat:DataService",
        "rdfs:label": .key
    }
] |
unique |
{
    "@context": esgf_context,
    "@graph": .
}
