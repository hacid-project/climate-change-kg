# The ROR records of the organisations of the KG (the institutes of the
# controlled vocabularies of CMIP5 and CORDEX): a curated table
# (data-sources/organizations/data/ror.json), mapped with jq to skos:exactMatch and
# dul:associatedWith links to their ROR IRIs. See
# data-sources/organizations/DECISIONS.md.


rule organizations:
    input:
        "data-sources/organizations/rdf/ror.jsonld",


rule organizations_map_ror:
    input:
        data="data-sources/organizations/data/ror.json",
        mapping="data-sources/organizations/mapping/ror.jq",
    output:
        "data-sources/organizations/rdf/ror.jsonld",
    log:
        "logs/organizations/map_ror.log",
    shell:
        "jq -f {input.mapping:q} {input.data:q} > {output:q} 2> {log:q}"
