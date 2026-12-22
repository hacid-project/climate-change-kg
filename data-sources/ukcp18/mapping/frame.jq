# Framing of the mapped nodes (inputs, read with -n: the output of datasets.jq,
# a node per line) as JSON-LD documents of $block_size nodes (--argjson) with
# the context of the UKCP18 datasets, a document per line.
# The nodes of the CMIP5 and CORDEX-CMIP5 simulations, outputs and models (and
# their membership in the UKCP18 ensembles), and of the UKCP18 series and
# their intervals, given again by each dataset referring to them, are written once (among the last $cache_size distinct
# ones, --argjson): the other nodes are all kept, as the nodes of a UKCP18
# simulation, given again by each of its datasets, differ (in the variables of
# its outputs).
# The modules of workflow/scripts must be in the library path (-L).

include "best_effort_unique";
include "paginate";

import "./mapping/context" as CONTEXT;

[
    "https://w3id.org/climate-change-kg/data/simulation;project=cmip5;",
    "https://w3id.org/climate-change-kg/data/experiment;project=cmip5;",
    "https://w3id.org/climate-change-kg/data/simulation;project=cordex-cmip5;",
    "https://w3id.org/climate-change-kg/data/downscaling;project=cordex-cmip5;",
    "https://w3id.org/climate-change-kg/data/experiment;project=cordex-cmip5;",
    "https://w3id.org/climate-change-kg/data/datasets/cmip5.",
    "https://w3id.org/climate-change-kg/data/datasets/cordex.",
    "https://w3id.org/climate-change-kg/data/mips/",
    "https://w3id.org/climate-change-kg/data/models/",
    "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/"
] as $repeated_prefixes |

# The key of a repeated node (the node itself, as a string), null for the others
# (startswith, faster than a regular expression)
def repeated_key:
    ."@id" as $id |
    if ($id | type) == "string" and (
        any($repeated_prefixes[]; . as $prefix | $id | startswith($prefix)) or
        # the series of the UKCP18 outputs, their parts, and the rescaled
        # outputs of the ensembles (given again by each dataset)
        ($id | contains("/output/"))
    ) then
        tojson
    else
        null
    end;

paginate(best_effort_unique_by(inputs; repeated_key; $cache_size); $block_size) |
{
    "@context": CONTEXT::context,
    "@graph": .
}
