# The ontologies used by the KG (VDS, CliSO, DnS Workflows, DUL, SKOS and the
# alignment module of VDS), each from its git repository at the commit of
# config.yaml (ontologies.{name}: repo, version, path of the file in the
# repository).


rule ontologies:
    input:
        expand("data-sources/ontologies/{name}.owl", name=config["ontologies"]),


rule ontologies_owl:
    input:
        checkout=lambda wc: storage.git("{repo}#{version}".format(**config["ontologies"][wc.name])),
    output:
        "data-sources/ontologies/{name}.owl",
    wildcard_constraints:
        name="|".join(config["ontologies"]),
    params:
        path=lambda wc: config["ontologies"][wc.name]["path"],
    shell:
        "cp {input.checkout:q}/{params.path:q} {output:q}"
