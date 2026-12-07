# The IRIs, notations and labels of the entities the KG composes (simulations,
# ensembles, downscalings, products, experiments, their outputs and series):
# the jq module data-sources/keys/mapping/keys.jq (see
# data-sources/keys/DECISIONS.md), shared by the mappings of CMIP5,
# CORDEX-CMIP5 and UKCP18 and by the CMIP5 experiments; with the institutes of
# the CMIP5 models (data-sources/cmip5-cvs/data/institutions-esgf.json, made by
# workflow/rules/cmip5_cvs.smk), for the CMIP5 simulations referred to by their
# model only. KEYS_MODULE: an input of their rules, which call jq with
# -L data-sources/keys/mapping -L data-sources/cmip5-cvs/data. No graph of its
# own.

KEYS_MODULE = [
    "data-sources/keys/mapping/keys.jq",
    "data-sources/cmip5-cvs/data/institutions-esgf.json",
]
