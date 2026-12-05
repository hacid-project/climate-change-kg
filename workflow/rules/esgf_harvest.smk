# The ESGF metadata harvest (Zenodo record of config.yaml, esgf_harvest), the
# source of the CMIP5 and CORDEX-CMIP5 datasets: the inputs of their metadata
# rules (cmip5_metadata, cordex_cmip5_metadata: the dataset records chosen by
# workflow/scripts/esgf_harvest_records.py) and the mapping of the availability
# of the data nodes (probes). See data-sources/esgf-harvest/DECISIONS.md.

ESGF_HARVEST = config["esgf_harvest"]


def esgf_harvest_file(name):
    return storage.zenodo(f"zenodo://record/{ESGF_HARVEST['record']}/{name}")


# Inputs of the script esgf_harvest_records.py for a project (cmip5,
# cordex-cmip5): its ledger, the summary of the ledger and its dataset harvests
def esgf_harvest_inputs(project):
    return {
        "ledger": esgf_harvest_file(f"ledger_{project}.jsonl.gz"),
        "ledger_summary": esgf_harvest_file(f"ledger_{project}.summary.json"),
        "harvests": [
            esgf_harvest_file(f"harvest_{date}_{project}_{index}_datasets.jsonl.gz")
            for date, index in (h.split("_") for h in ESGF_HARVEST["harvests"][project])
        ],
    }


rule esgf_harvest:
    input:
        "data-sources/esgf-harvest/rdf/data-nodes.jsonld",


# The availability of the data nodes, from the probes of the last harvest of
# each project
rule esgf_harvest_map_data_nodes:
    input:
        probes=[
            esgf_harvest_file(f"probes_{ESGF_HARVEST['version']}_{project}.summary.json")
            for project in ESGF_HARVEST["harvests"]
        ],
        mapping="data-sources/esgf-harvest/mapping/data-nodes.jq",
        modules=[
            "data-sources/cmip5/mapping/esgf.jq",
            "data-sources/cmor-tables/mapping/mip-variables.jq",
        ],
    output:
        "data-sources/esgf-harvest/rdf/data-nodes.jsonld",
    log:
        "logs/esgf_harvest/map_data_nodes.log",
    shell:
        "jq -n -L data-sources/cmip5/mapping -L data-sources/cmor-tables/mapping -f {input.mapping:q} {input.probes:q} > {output:q} 2> {log:q}"
