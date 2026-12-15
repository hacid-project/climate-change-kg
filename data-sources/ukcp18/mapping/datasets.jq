# Mapping of the UKCP18 datasets (input, read with -n: their metadata, a JSON
# value for each, as the lines of data/ceda_ukcp18_metadata.jsonl) to their
# JSON-LD nodes (output: one node per result, without context; see frame.jq):
# each dataset, its simulation and their links. The datasets are read and
# mapped one at a time: the mapping of a dataset depends only on its metadata
# and on the data and specifications of mapping/ and data/.
#
# Arguments: --slurpfile mip_index <data/mip-mapping-index.json> (index of
# data-sources/cmor-tables/mapping/mip-mapping.json, mip_mapping_index); the
# modules of mapping, of data-sources/cmor-tables/mapping, of
# data-sources/cmip5/mapping and of data-sources/cordex-cmip5/mapping (the
# CMIP5 and CORDEX-CMIP5 simulations, see simulations.jq) must be in the
# library path (-L), run from data-sources/ukcp18.

import "./data/spatial-grid-map" as $spatial_grid_maps;
import "./mapping/utils" as UTILS;
import "./mapping/time" as TIME;
import "./mapping/ukcp18-time" as UKCP18_TIME;
import "./mapping/simulations" as SIMULATIONS;
import "./mapping/jsonld" as JSONLD;
import "./mapping/ukcp18-variables" as VARIABLES;
import "./mapping/ukcp18-ids" as IDS;
import "keys" as KEYS;

$spatial_grid_maps as [$spatial_grid_map] |

(
    $spatial_grid_map |
    with_entries(
        .value |= with_entries(
            select(.value | contains("WGS84") | not) |
            .value |= ltrimstr("https://w3id.org/climate-change-kg/data/")
        )
    )
) as $rescale_map |

# The components of the id checked against the metadata: a dataset whose id
# does not match its metadata is not mapped, except for the resolution and the
# frequency, taken from the id (the metadata give the resolution of the source
# grid for some regional averages, the frequency without the period of the
# climatologies or a wrong one, see DECISIONS.md)
["scenario", "collection", "domain"] as $id_comps_to_check |
["resolution", "frequency"] as $id_comps_from_id |

$mip_index[0] as $mip_index |

# The JSON-LD resources without null values
def clean: walk( if type == "object" or type =="array" then map_values( select(values) ) end );

# each dataset (a JSON value of the input, read with -n) mapped on its own
inputs |
(
    IDS::fix_variable |
    IDS::fix_units |
    # resolved once, used by the dataset and its simulation
    .variable_iri = VARIABLES::variable_iri($mip_index) |
    # and the variable of the CORDEX-CMIP5 datasets it comes from, for
    # EuroCORDEX (dataset_to_cordex_simulation)
    if .collection == "EuroCORDEX" then .cordex_variable_iri = VARIABLES::cordex_variable_iri($mip_index) end |

#    "EuroCORDEX": 68255,
#    "land-cpm": 225435,
#    "land-derived": 16744,
#    "land-gcm": 73229,
#    "land-rcm": 21732
#    "land-prob": 56448,
#    "land-indices": 131,
#    "marine-sim": 811


#    There are collections where the id is different because they are created in a different way. For "land-gcm", "land-eurocordex", "land-rcm", "land-cpm", "and "land-derived", the original id structure is preserved:
#    <variable>_<scenario>_<collection>_<domain>_<resolution>_<ensemble_member>_<frequency>_<startDate>-<endDate>.nc
#
#    For others, it differs.
#    For example, the 'land-prob' collection won't include an ensemble member because it aggregates ensemble members to produce probabilistic projections. The structure for these is:
#    <variable>_<scenario>_<collection>_<domain>_<resolution>_<method>_<baseline>_<time_slice>_<frequency>_<startDate>_<endDate>.nc
#    where:
#    <method> is either "pdf" or "cdf"
#    <baseline> is always created as b<baselineStart><baselineEnd>, where <baselineStart> is the last two digits of the start year and <baselineEnd> is the last two digits of the end year
#    <time_slice> is the duration considered in creating the probabilities ("1yr", "20yr", "30yr" etc.).
#
#    Another id type is for "land-indices":
#    <variable>_<scenario>_<collection>_<ensemble_member>_<frequency>_<startDate>-<endDate>.nc
#
#    'marine-sim' is the most inconsistent, with each version having its own ID structure. It's probably best not to include this at all, as it would be a lot of work to unpick.

.collection as $collection |
select($collection != "marine-sim") |

IDS::id_comp_struct as $id_comp_struct |

. as $dataset |
def mismatches($comps):
    [$comps[] | select($id_comp_struct[.] and $id_comp_struct[.] != $dataset[.])];
def mismatch_message($comps; $outcome):
    "[\($dataset.id)] - Mismatch for \($comps | map("\(.): \($id_comp_struct[.]) != \($dataset[.])") | join(", ")), \($outcome)";
mismatches($id_comps_to_check) as $issues |
if $issues | any then
    mismatch_message($issues + mismatches($id_comps_from_id); "not mapped!") | debug | empty
end |
mismatches($id_comps_from_id) as $fixes |
if $fixes | any then
    debug(mismatch_message($fixes; "taken from the id")) |
    reduce $fixes[] as $comp (.; .[$comp] = $id_comp_struct[$comp])
end |

if $id_comp_struct.model_variant_id then
    .model_variant_id = $id_comp_struct.model_variant_id
end |

if $id_comp_struct.date_interval then
    .date_interval = $id_comp_struct.date_interval
else
    .gwl = $id_comp_struct.timeslice_or_gwl
end |

# its interval: its dates or, at a global warming level in a scenario, the
# period of the level in the scenario
UKCP18_TIME::dataset_to_interval(
    .scenario | SIMULATIONS::scenario_uri;
    .gwl | SIMULATIONS::gwl_uri
) as $time_interval |

.scenario |= if . == "a1b" then "sres-a1b" end |
.id |= sub("_a1b_"; "_sres-a1b_") |

# its global warming level, if any: its scenario (gwl2, gwl4) or, in a
# scenario, in place of the time slice (.gwl)
(first((.gwl, .scenario) | SIMULATIONS::gwl_uri | values) // null) as $gwl |

# its spatial grid: none for the global means (glb) and for the circulation
# indices (land-indices), one value for the North Atlantic and Europe at each
# time, whose metadata give the resolution (60km) of the global model they are
# computed from, not a grid they vary on (see DECISIONS.md)
(if $collection == "land-indices" then null else $spatial_grid_map[.domain][.resolution] end) as $spatial_grid |

# the keys of its series (the id without the date interval, see
# data-sources/keys): the variable, frequency, domain and grid (resolution),
# and for land-prob the return period, the method, the baseline and the time
# slice (not a global warming level, which is a key of the product). The
# circulation indices (land-indices) have no domain nor grid: their metadata
# give global and 60km, those of the global model they are computed from,
# while each is one value at each time for a region of its own (the North
# Atlantic for the jet, Europe and the eastern Atlantic for the weather types,
# Gibraltar and Iceland for the NAO; checked on their files, 2026-12-08). Up
# to release 4.1.0 their series had them: see the deprecated series below.
._series_keys = {
    variable: .variable,
    frequency: .frequency,
    domain: (if $collection == "land-indices" then null else .domain end),
    grid: (if $collection == "land-indices" then null else .resolution end),
    return_period: $id_comp_struct.return_period,
    method: $id_comp_struct.method,
    baseline: $id_comp_struct.baseline,
    period: ($id_comp_struct.timeslice_or_gwl | if . != null and SIMULATIONS::gwl_uri == null then . else null end)
} |

(
    if $collection == "land-cpm" then
        SIMULATIONS::dataset_to_cpm_simulation
    elif $collection == "land-rcm" then
        SIMULATIONS::dataset_to_rcm_simulation
    elif $collection == "land-gcm" then
        SIMULATIONS::dataset_to_gcm_simulation
    elif $collection == "EuroCORDEX" then
        SIMULATIONS::dataset_to_cordex_simulation
    elif $collection == "land-derived" then
        SIMULATIONS::dataset_to_gcm_derived_projection
    elif $collection == "land-prob" then
        SIMULATIONS::dataset_to_probabilistic_projection
    elif $collection == "land-indices" then
        SIMULATIONS::dataset_to_gcm_indices
    else
        {}
    end as $simulation |

    # the series of the dataset, in the output of its simulation or product
    ($simulation | SIMULATIONS::simulation_level) as $level |
    SIMULATIONS::series_level($level) as $series |
    ($simulation | SIMULATIONS::series_properties) as $series_properties |
    # (a global warming level in a scenario: the series is not based on the
    # scenario, see dataset_to_probabilistic_projection)
    (if (.gwl | SIMULATIONS::gwl_uri) != null then null else .scenario | SIMULATIONS::scenario_uri end) as $scenario |
    # on a grid other than the grid of the model (_rescale_map): a rescaled
    # version of the output, and part of the rescaled version of the output of
    # the ensemble on the same grid
    $rescale_map[.domain]?[.resolution]? as $rescale |
    [
        if $rescale then
            ($simulation | SIMULATIONS::simulation_ensemble)?.has_output |
            values |
            {domain: $series.keys.domain, grid: $series.keys.grid} as $keys |
            (.acronym | KEYS::rescaled_path($keys)) as $path |
            {
                "@id": ($path | KEYS::keys_iri),
                "@type": "vds:Dataset",
                label: (.label | KEYS::rescaled_label($keys)),
                acronym: $path,
                is_rescaled_version_of: JSONLD::id
            }
        else empty
        end
    ] as $ensemble_rescaled |
    ($simulation | SIMULATIONS::nodes),
    # Series
    (
        {
            "@id": $series.iri,
            "@type": [
                if $collection == "land-prob"
                    then "cliso:ProbabilisticProjection"
                    else "cliso:SingleProjection"
                end,
                (VARIABLES::distribution_representation_type | values),
                ($scenario | values | "cliso:ScenarioBasedProjection"),
                ($gwl | values | "cliso:GlobalWarmingLevelBasedProjection")
            ],
            label: $series.label,
            acronym: $series.path,
            scenario: $scenario,
            gwl: $gwl,
            single_dependent_variable: VARIABLES::variable_iri,
            # on the temporal grid of its frequency (with no interval: its
            # files have theirs) and on its spatial grid, if any
            independent_variable: [
                UKCP18_TIME::dataset_to_series_variable,
                $spatial_grid
            ],
            is_part_of: [{"@id": $level.output}, ($ensemble_rescaled[] | {"@id": ."@id"})],
            is_rescaled_version_of: [
                (if $rescale then $level.output else empty end),
                $series_properties.is_rescaled_version_of[]?
            ]
        } + ($series_properties | del(.is_rescaled_version_of))
    ),
    $ensemble_rescaled[],
    # The series of a circulation index with the keys domain and grid of its
    # metadata, as up to release 4.1.0: deprecated (kept so that its IRI keeps
    # resolving), replaced by the series without them (action 66 of the paper;
    # to drop in the next major release)
    (
        if $collection == "land-indices" then
            (._series_keys + {domain: .domain, grid: .resolution} | {_series_keys: .}) |
            SIMULATIONS::series_level($level) |
            # (an information object: not a series any more, so not a
            # vds:Dataset, which would be counted and checked as one)
            {
                "@id": .iri,
                "@type": "dul:InformationObject",
                label: "\(.label) (deprecated)",
                acronym: .path,
                comment: "The series up to release 4.1.0, with the keys domain and grid of the metadata of its files: deprecated, replaced by the series without them (a circulation index is one value at each time, on no spatial grid).",
                deprecated: true,
                replaced_by: $series.iri
            }
        else empty
        end
    ),
    # The dataset (a file), part of its series
    {
        "@id": @uri "https://w3id.org/climate-change-kg/data/ukcp18/datasets/\(.id)",
        "@type": [
            if $collection == "land-prob"
                then "cliso:ProbabilisticProjection"
                else "cliso:SingleProjection"
            end,
            # its kind of distribution representation, as its variable
            (VARIABLES::distribution_representation_type | values),
            # based on a global warming level, as the output of its derivation
            # (the land-derived datasets of gwl2 and gwl4, and the land-prob
            # datasets of a level in a scenario)
            ($gwl | values | "cliso:GlobalWarmingLevelBasedProjection")
        ],
        id_label: "ukcp18.\(.id[:-3])",
        gwl: $gwl,
        single_dependent_variable: VARIABLES::variable_iri,
        independent_variable: [
            UKCP18_TIME::dataset_to_variable($time_interval),
            $spatial_grid
        ],
        specialization_criterion: [
            $time_interval | TIME::specialization
        ],
        # part of its series
        is_part_of: {"@id": $series.iri}
    },
    # The mobile interval of 20 years of the datasets at a global warming level
    # in a scenario, its specialization and its quantized times (one for all
    # the levels and scenarios, with made-up dates from 0000-01-01), as up to
    # release 4.3.0: deprecated (kept so that their IRIs keep resolving),
    # replaced by those of the period at the level in the scenario (to drop in
    # the next major release)
    (
        if $time_interval.duration_value then
            $time_interval."@id" as $period |
            TIME::deprecated_mobile_interval_iri($time_interval.duration_value) as $old |
            "mobile temporal interval with duration \($time_interval.duration_value)" as $old_label |
            (UKCP18_TIME::dataset_to_variable($time_interval)."@id" | ltrimstr($period)) as $variable_path |
            {
                iri: $old,
                label: "M\($old_label[1:])",
                replaced_by: $period
            },
            {
                iri: "\($old)/specialization",
                label: "Specialization on the \($old_label)",
                replaced_by: "\($period)/specialization"
            },
            {
                iri: "\($old)\($variable_path)",
                label: "Time on the \($old_label), quantized \($variable_path | ltrimstr("/quantized/"))",
                replaced_by: "\($period)\($variable_path)"
            } |
            {
                "@id": .iri,
                "@type": "dul:InformationObject",
                label: "\(.label) (deprecated)",
                comment: "Up to release 4.3.0, one for the datasets at all the global warming levels in all the scenarios, with made-up dates (from 0000-01-01): deprecated, replaced by those of the period at each level in each scenario, of which only the duration is given.",
                deprecated: true,
                replaced_by: .replaced_by
            }
        else empty
        end
    )
) |
clean
)
