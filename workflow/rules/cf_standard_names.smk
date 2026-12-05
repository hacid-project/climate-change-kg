# Mapping of the CF standard name table (https://cfconventions.org/Data/cf-standard-names/)
# to JSON-LD with jq: a variable for each entry and the aliases
# (rdf/standard-names.jsonld), each variable linked to its concept in the NERC
# Vocabulary Server (mapping/nvs-p07.json).


rule cf_standard_names:
    input:
        "data-sources/cf-standard-names/rdf/standard-names.jsonld",
        "data-sources/cf-standard-names/data/standard-names.json",


# The table, in the version of config.yaml (cf_standard_names)
rule cf_standard_names_table:
    output:
        "data-sources/cf-standard-names/data/cf-standard-name-table.xml",
    params:
        url="{url}/{version}/src/cf-standard-name-table.xml".format(**config["cf_standard_names"]),
    shell:
        "curl -sSfL -o {output:q} {params.url:q}"


# Conversion to JSON by xq (of the Python package yq), with the conventions of
# xmltodict: attributes as "@" keys, text of the elements without attributes as
# strings, empty elements as null, repeated elements as arrays (entry and alias
# always)
rule cf_standard_names_json:
    input:
        "data-sources/cf-standard-names/data/cf-standard-name-table.xml",
    output:
        "data-sources/cf-standard-names/data/cf-standard-name-table.json",
    shell:
        "xq --xml-force-list entry --xml-force-list alias . {input:q} > {output:q}"


rule cf_standard_names_map:
    input:
        UNITS_MODULE,
        table="data-sources/cf-standard-names/data/cf-standard-name-table.json",
        p07="data-sources/cf-standard-names/mapping/nvs-p07.json",
        mapping="data-sources/cf-standard-names/mapping/standard-names.jq",
    output:
        "data-sources/cf-standard-names/rdf/standard-names.jsonld",
    log:
        "logs/cf_standard_names/map.log",
    shell:
        "jq -L data-sources/units/mapping --slurpfile p07 {input.p07:q}"
        " -f {input.mapping:q} {input.table:q} > {output:q} 2> {log:q}"


# The concepts of the CF standard names in the NERC Vocabulary Server (NVS,
# collection P07), to which the CF variables are linked (skos:exactMatch): a
# table committed in the repository (mapping/nvs-p07.json), as NVS serves only
# the current version of P07. Regenerated on demand, when the version of the CF
# standard name table changes (snakemake cf_standard_names_p07_update), from the
# current P07, which must be at the version of config.yaml. Not run by the
# build: the rule has no output.
rule cf_standard_names_p07_update:
    input:
        query="data-sources/cf-standard-names/mapping/nvs-p07.rq",
        table="data-sources/cf-standard-names/mapping/nvs-p07-table.jq",
    params:
        url="http://vocab.nerc.ac.uk/collection/P07/current/",
        version=config["cf_standard_names"]["version"],
        output="data-sources/cf-standard-names/mapping/nvs-p07.json",
    shell:
        """
        tmp="$(mktemp -d)"
        trap 'rm -rf "$tmp"' EXIT
        curl -sSfL -o "$tmp/p07.ttl" "{params.url}?_profile=nvs&_mediatype=text/turtle"
        sparql --data "$tmp/p07.ttl" --query {input.query:q} --results=json > "$tmp/p07.json"
        jq --arg version {params.version:q} --arg url {params.url:q} --arg checked "$(date -u +%F)" \\
            -f {input.table:q} "$tmp/p07.json" > "$tmp/nvs-p07.json"
        mv "$tmp/nvs-p07.json" {params.output:q}
        """


# The names of the table (entries and aliases), as a sorted array, to tell the
# CF standard names in other sources (e.g. the CMOR tables)
rule cf_standard_names_list:
    input:
        "data-sources/cf-standard-names/data/cf-standard-name-table.json",
    output:
        "data-sources/cf-standard-names/data/standard-names.json",
    log:
        "logs/cf_standard_names/list.log",
    shell:
        "jq '.standard_name_table | [.entry[], .alias[] | .[\"@id\"]] | unique'"
        " {input:q} > {output:q} 2> {log:q}"
