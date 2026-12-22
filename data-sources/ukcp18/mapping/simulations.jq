import "./data/model-variants" as $model_variants;
import "./mapping/utils" as UTILS;
import "./mapping/time" as TIME;
import "./mapping/ukcp18-time" as UKCP18_TIME;
import "./mapping/jsonld" as JSONLD;
import "./mapping/ukcp18-variables" as VARIABLES;
import "./data/cmip5-model-synonyms" as $model_synonyms_source;
# (the shared functions of the CMIP5 and CORDEX-CMIP5 mappings, see
# data-sources/cmip5/mapping/cmip5-datasets.jq and
# data-sources/cordex-cmip5/mapping/cordex-datasets.jq, in the library path)
import "cmip5-datasets" as CMIP5;
import "cordex-datasets" as CORDEX;
import "keys" as KEYS;


def scenario_uri:
    {
        "rcp45": "RCP4.5",
        "rcp85": "RCP8.5",
        "rcp26": "RCP2.6",
        "rcp60": "RCP6"
    } as $rcp_scenario_map |
    {
        "sres-a1b": "A1B"
    } as $sres_scenario_map |
    if . and $rcp_scenario_map[.] then
        @uri "https://w3id.org/climate-change-kg/data/scenarios/RCP/\($rcp_scenario_map[.])"
    elif . and $sres_scenario_map[.] then
        @uri "https://w3id.org/climate-change-kg/data/scenarios/SRES/\($sres_scenario_map[.])"
    else null
    end;

# IRI of the global warming level of an id (input: e.g. gwl2, gwl1.5, gwl2.0,
# as in the ids of the datasets), null for any other id
def gwl_uri:
    if type == "string" and test("^gwl[0-9]+(\\.[0-9]+)?$") then
        # (GWL2 for gwl2.0, as the levels of data-sources/gwls)
        @uri "https://w3id.org/climate-change-kg/data/GWLs/GWL\(ltrimstr("gwl") | sub("\\.0+$"; ""))"
    else null
    end;

# Types of a projection of a kind (cliso:SingleProjection,
# cliso:EnsembleProjection, cliso:ProbabilisticProjection) of a scenario or
# experiment (input: its id, e.g. rcp85, historical, gwl2): it is based on a
# scenario (cliso:ScenarioBasedProjection) only if that is an emission scenario
# (scenario_uri), so not a historical one, and on a global warming level
# (cliso:GlobalWarmingLevelBasedProjection) if that is one (gwl_uri). Every
# projection is a dependent variable: its values depend on the space and time it
# covers (those of the outputs grouping others, as their components)
def projection_types($kind):
    [
        $kind,
        "vds:DependentVariable",
        (if scenario_uri != null then "cliso:ScenarioBasedProjection" else empty end),
        (if gwl_uri != null then "cliso:GlobalWarmingLevelBasedProjection" else empty end)
    ];

def normalize_model_id:
    $model_synonyms_source::model_synonyms_source[0]
    as $model_synonyms |
    if . and $model_synonyms[.] then
        $model_synonyms[.]
    end |
    gsub("\\."; "-");

def get_model_variant_from_id:
    (
        (
            {
                "HadGEM3-GC3.05": {
                    "01": "r1i1p1",
                    "02": "r1i1p0605",
                    "03": "r1i1p0834",
                    "04": "r1i1p1113",
                    "05": "r1i1p1554",
                    "06": "r1i1p1649",
                    "07": "r1i1p1843",
                    "08": "r1i1p1935",
                    "09": "r1i1p2123",
                    "10": "r1i1p2242",
                    "11": "r1i1p2305",
                    "12": "r1i1p2335",
                    "13": "r1i1p2491",
                    "14": "r1i1p2832",
                    "15": "r1i1p2868"
                },
                # "ACCESS1.3": {
                #     "23": "r1i1p1"
                # },
                # "IPSL-CM5A-MR": {
                #     "25": "r1i1p1"
                # },
                # "MRI-CGCM3": {
                #     "27": "r1i1p1"
                # },
                "MPI-ESM-LR": {
                    "29": "r1i1p1"
                }
            } | to_entries | [
                .[] |
                .key as $model |
                .value |
                to_entries |
                .[] |
                .value = {model: $model, variant: .value}
            ] | from_entries
        ) + (
            $model_variants[0] | with_entries(.value |= {model: .model_id, variant: .parent_experiment_rip})
        )
    ) as $model_variant_from_id |
    $model_variant_from_id[.];

# The CMIP5 runs that the UKCP18 global datasets of CMIP5 members would refer
# to, but that are not in CMIP5 ("<model id>.<experiment>.<ensemble>"): the
# rcp26 datasets of these members cover only the historical period (up to 2005,
# 2009 for EC-EARTH, whose historical run goes up to 2012), so they come from
# the historical run alone
def _runs_not_in_cmip5:
    {
        "ACCESS1-3.rcp26.r1i1p1": true,
        "CESM1-BGC.rcp26.r1i1p1": true,
        "CMCC-CM.rcp26.r1i1p1": true,
        "EC-EARTH.rcp26.r1i1p1": true
    };

# --- Keys, IRIs and labels (see data-sources/keys)

# The value of the key gwl of a level (input: e.g. gwl2, gwl1.5, gwl2.0): the
# number, as in the IRIs of the levels (GWLs/GWL2)
def _gwl_value: ltrimstr("gwl") | sub("\\.0+$"; "");

# The collection of the keys (input: the collection of the metadata): as in the
# ids of the datasets (land-eurocordex, EuroCORDEX in the metadata)
def _collection_key: if . == "EuroCORDEX" then "land-eurocordex" else . end;

# The keys of the scenario of a dataset (input: its metadata): its experiment,
# or its global warming level (the land-derived datasets of gwl2 and gwl4)
def _scenario_keys:
    if (.scenario | gwl_uri) != null then {gwl: (.scenario | _gwl_value)} else {experiment: .scenario} end;

# The keys of the ensembles of a collection (input: a dataset)
def _ensemble_keys($collection): {project: "ukcp18", collection: $collection} + _scenario_keys;

# The keys of a member of the ensembles of a collection (input: a dataset)
def _member_keys($collection): _ensemble_keys($collection) + {member: .model_variant_id};

# A level of a kind (input: its keys): its path, IRI and label, and those of
# its output
def _level($kind):
    . as $keys |
    KEYS::keys_path($kind) as $path |
    {
        keys: $keys,
        path: $path,
        iri: ($path | KEYS::keys_iri),
        label: ($keys | KEYS::keys_label($kind)),
        output_path: ($path | KEYS::output_path),
        output: ($path | KEYS::output_path | KEYS::keys_iri)
    };

# The label and notation of a level, and of its output
def _named($level): {label: $level.label, acronym: $level.path};
def _output_named($level): {label: ($level.label | KEYS::output_label), acronym: $level.output_path};

# The series of a dataset (input: its metadata, with _series_keys, see
# datasets.jq) in the output of a level: its path, IRI and label
def series_level($level):
    ._series_keys as $keys |
    ($keys | KEYS::series_path($level.output_path)) as $path |
    {
        keys: $keys,
        path: $path,
        iri: ($path | KEYS::keys_iri),
        label: ($keys | KEYS::series_label($level.label))
    };

# Accessors of the results of the dataset_to_*_simulation functions: a node
# (a simulation or a product, see the CMIP5 members and
# dataset_to_cordex_simulation), with has_output, the output whose series the
# datasets are part of, and in these private keys:
# - _level: the level of the node (_level), for its series;
# - _simulations, _outputs: the simulations and their outputs (of other
#   sources) the output derives from, if not the node and its output;
# - _ensemble: the UKCP18 ensemble, if not given by the key ensemble;
# - _members: nodes giving the membership of the simulations in the ensemble;
# - _series: properties of the series (see dataset_to_cordex_simulation);
# - _extra: the nodes of the simulations of other sources (e.g. CMIP5), and
#   other nodes.
def simulation_ids: if ._simulations then ._simulations[] else JSONLD::id end;
def simulation_outputs: if ._outputs then ._outputs[] else .has_output | JSONLD::id end;
def simulation_ensemble: ._ensemble // .ensemble;
def simulation_level: ._level;
# The output whose series the datasets are part of
def simulation_output: ._level.output;
def series_properties: ._series // {};
def extra_nodes: ._extra[]?;
# All the nodes of a result
def nodes: del(._simulations, ._outputs, ._level, ._ensemble, ._members, ._series, ._extra), ._members[]?, extra_nodes;

# The ensemble of the UKCP18 global simulations of a scenario (input: a
# dataset), whose output has the output of a member ($output)
def _global_ensemble($output):
    (_ensemble_keys("land-gcm") | _level("simulation")) as $l |
    {
        "@id": $l.iri,
        "@type": ["cliso:EnsembleSimulation", "cliso:GlobalClimateSimulation"],
        scenario: (.scenario | scenario_uri),
        has_output: ({
            "@id": $l.output,
            "@type": (.scenario | projection_types("cliso:EnsembleProjection")),
            scenario: (.scenario | scenario_uri),
            dependent_variable: VARIABLES::variable_iri,
            sub_dataset: $output
        } + _output_named($l))
    } + _named($l);

# The simulation of a global dataset (input: its metadata): a HadGEM3-GC3.05
# simulation of UKCP18 (of its institute), or for a CMIP5 member the product
# of UKCP18 (kind projection, see data-sources/keys) from the outputs of its
# CMIP5 runs (the historical run and the run of the scenario, if in CMIP5, see
# _runs_not_in_cmip5), a rescaling (from the grids of the models to the UKCP18
# grid, cliso:Rescaling) whose output is a rescaled version of those outputs;
# the CMIP5 runs, with the model (its CMIP5 model id and name, cmip5_model_id
# and cmip5_model_name), are members of the ensemble
def dataset_to_gcm_simulation:
    (.model_variant_id | get_model_variant_from_id) as {$model, $variant} |
    if $model == "HadGEM3-GC3.05" then
        (
            _member_keys("land-gcm") +
            {institution: (.institution_id // error("ukcp18: no institution for \(.id)")), source: $model} |
            _level("simulation")
        ) as $l |
        ({
            "@id": $l.iri,
            "@type": ["cliso:GlobalClimateSimulation", "cliso:SingleSimulation"],
            model: @uri "https://w3id.org/climate-change-kg/data/models/\($model)",
            scenario: (.scenario | scenario_uri),
            has_output: ({
                "@id": $l.output,
                "@type": (.scenario | projection_types("cliso:SingleProjection")),
                scenario: (.scenario | scenario_uri),
                dependent_variable: VARIABLES::variable_iri
            } + _output_named($l)),
            _level: $l
        } + _named($l)) as $simulation |
        $simulation + {ensemble: _global_ensemble($l.output)}
    else
        ($model | CMIP5::cmip5_model_id) as $model_id |
        ($model_id | CMIP5::cmip5_model_name) as $model_name |
        [
            "historical",
            (.scenario | select(_runs_not_in_cmip5["\($model_id).\(.).\($variant)"] | not))
        ] as $experiments |
        [$experiments[] | {model: $model_id, experiment: ., ensemble: $variant, models: [$model_name]}] as $runs |
        [$runs[] | CMIP5::cmip5_simulation_iris] as $iris |
        (_member_keys("land-gcm") | _level("projection")) as $l |
        _global_ensemble($l.output) as $ensemble |
        {
            "@id": $l.iri,
            "@type": ["cliso:Rescaling", "cliso:StatisticalProjectionTransformation"],
            comment: "Processing for UKCP18 of the outputs of \([$iris[].simulation_label] | join(" and ")).",
            input: [$iris[].output],
            has_output: ({
                "@id": $l.output,
                "@type": (.scenario | projection_types("cliso:SingleProjection")),
                scenario: (.scenario | scenario_uri),
                dependent_variable: VARIABLES::variable_iri,
                is_rescaled_version_of: [$iris[].output]
            } + _output_named($l)),
            _level: $l,
            _simulations: [$iris[].simulation],
            _outputs: [$iris[].output],
            _ensemble: $ensemble,
            _members: [$iris[] | {"@id": .simulation, ensemble: $ensemble}],
            _extra: [($runs[] | CMIP5::cmip5_simulation_jsonld), ({name: $model_name} | CMIP5::cmip5_model_jsonld)]
        } + _named($l)
    end;

# A regional or local simulation (input: a dataset; $collection, land-rcm or
# land-cpm; $source, the model; $model, the IRI of the model; $driving, the
# simulation it downscales, a result of dataset_to_*_simulation, with
# $driving_ensemble, the node of its ensemble). The input of the simulation (and
# of the ensemble) is the output of the one it downscales
def _downscaling_simulation($collection; $source; $model; $driving; $driving_ensemble):
    (
        _member_keys($collection) +
        {institution: (.institution_id // error("ukcp18: no institution for \(.id)")), source: $source} |
        _level("simulation")
    ) as $l |
    (_ensemble_keys($collection) | _level("simulation")) as $e |
    {
        "@id": $l.iri,
        "@type": ["cliso:DynamicalDownscaling", "cliso:SingleSimulation"],
        model: $model,
        scenario: (.scenario | scenario_uri),
        ensemble: ({
            "@id": $e.iri,
            "@type": ["cliso:EnsembleSimulation","cliso:DynamicalDownscaling"],
            scenario: (.scenario | scenario_uri),
            downscaling_of: ($driving_ensemble | JSONLD::id),
            input: ($driving_ensemble.has_output | JSONLD::id),
            has_output: ({
                "@id": $e.output,
                "@type": (.scenario | projection_types("cliso:EnsembleProjection")),
                scenario: (.scenario | scenario_uri),
                dependent_variable: VARIABLES::variable_iri,
                sub_dataset: $l.output
            } + _output_named($e))
        } + _named($e)),
        downscaling_of: [$driving | simulation_ids],
        input: [$driving | simulation_outputs],
        has_output: ({
            "@id": $l.output,
            "@type": (.scenario | projection_types("cliso:SingleProjection")),
            scenario: (.scenario | scenario_uri),
            derived_from: [$driving | simulation_outputs],
            dependent_variable: VARIABLES::variable_iri
        } + _output_named($l)),
        _level: $l,
        _extra: [$driving | extra_nodes]
    } + _named($l);

def dataset_to_rcm_simulation:
    dataset_to_gcm_simulation as $gcm_simulation |
    _downscaling_simulation(
        "land-rcm"; "HadREM3-GA705";
        ("HadREM3-GA705" | normalize_model_id | CORDEX::cordex_model_iri);
        $gcm_simulation; ($gcm_simulation | simulation_ensemble)
    );

def dataset_to_cpm_simulation:
    dataset_to_rcm_simulation as $rcm_simulation |
    _downscaling_simulation(
        "land-cpm"; "HadREM3-RA11M";
        "https://w3id.org/climate-change-kg/data/models/HadREM3-RA11M";
        $rcm_simulation;
        $rcm_simulation.ensemble
    );

# Variables of the EuroCORDEX datasets that UKCP18 computes from other
# variables of CORDEX (net longwave and shortwave radiation)
def _derived_cordex_variables: {"rls": true, "rss": true};

# Frequencies of the EuroCORDEX datasets that are those of CORDEX (the others,
# ann, seas and the climatologies ann-20y, mon-20y, seas-20y, ann-30y, ...,
# are aggregations computed by UKCP18)
def _cordex_frequencies: {"day": true, "mon": true};

# Units of the EuroCORDEX datasets that differ from those of CORDEX (K,
# kg m-2 s-1, Pa): their values are a linear transformation of those of CORDEX
# (mm of snow, for kg m-2, has the same values)
def _converted_cordex_units: {"degC": true, "mm/day": true, "hPa": true};

# The product of a EuroCORDEX dataset (input: its metadata): the product of
# UKCP18 (kind projection, see data-sources/keys) of its member (one per
# CORDEX-CMIP5 run, 100 and up) from the outputs of the CORDEX-CMIP5 runs of
# the member (the historical one and the one of the scenario, as the datasets
# cover both periods), a statistical transformation; the CORDEX-CMIP5 runs (with
# their driving CMIP5 simulations and their regional model) are members of the
# ensemble. What is done to each variable is on its series (_series):
# - a variable computed by UKCP18 (_derived_cordex_variables): derived from
#   those outputs;
# - the other frequencies (ann, seas and the climatologies, e.g. ann-20y,
#   mon-30y), aggregations: rescaled version of those outputs;
# - the frequencies day and mon: made of a part for each period
#   (<series>/part;experiment=historical, ...;experiment=<scenario>), each a
#   linear transformation (for other units, _converted_cordex_units) or
#   equivalent of the CORDEX-CMIP5 dataset of the period
#   (cordex_dataset_part_jsonld), assuming that the datasets of UKCP18 come
#   from those of CORDEX of the same frequency.
# The output (and the parts) depend on the CORDEX grid EUR-11, the grid of the
# CORDEX-CMIP5 datasets they come from.
def dataset_to_cordex_simulation:
    (.model_id | normalize_model_id) as $rcm_name |
    {
        domain: "EUR-11",
        institute: .institution_id,
        driving_model: (.driving_model_id | normalize_model_id),
        ensemble: .driving_model_ensemble_member,
        rcm_name: $rcm_name,
        rcm_version: .rcm_version_id,
        models: [$rcm_name]
    } as $simulation |
    [("historical", .scenario) as $experiment | $simulation + {$experiment}] as $runs |
    [$runs[] | CORDEX::cordex_simulation_iris] as $iris |
    .frequency as $frequency |
    .variable as $variable |
    # the spatial grid of the output: the CORDEX grid of the domain
    ("\("EUR-11" | CORDEX::cordex_grid_iri(null; null))/ds") as $grid |
    (_member_keys("land-eurocordex") | _level("projection")) as $l |
    (_ensemble_keys("land-eurocordex") | _level("simulation")) as $e |
    ({
        "@id": $e.iri,
        "@type": ["cliso:EnsembleSimulation","cliso:DynamicalDownscaling"],
        scenario: (.scenario | scenario_uri),
        has_output: ({
            "@id": $e.output,
            "@type": (.scenario | projection_types("cliso:EnsembleProjection")),
            scenario: (.scenario | scenario_uri),
            dependent_variable: VARIABLES::variable_iri,
            sub_dataset: $l.output
        } + _output_named($e))
    } + _named($e)) as $ensemble |
    series_level($l) as $series |
    (_cordex_frequencies[$frequency] | not) as $aggregated |
    .cordex_variable_iri as $cordex_variable |
    ($runs | map(. + {product: "output", time_frequency: $frequency, variable: $variable, variable_iri: $cordex_variable})) as $datasets |
    (if _converted_cordex_units[.units] then "is_linear_transformation_of" else "is_equivalent_to" end) as $relation |
    {
        "@id": $l.iri,
        "@type": ["cliso:StatisticalProjectionTransformation"],
        comment: "Processing for UKCP18 of the outputs of \([$iris[].simulation_label] | join(" and ")).",
        input: [$iris[].output],
        has_output: ({
            "@id": $l.output,
            "@type": (.scenario | projection_types("cliso:SingleProjection")),
            scenario: (.scenario | scenario_uri),
            dependent_variable: VARIABLES::variable_iri,
            independent_variable: $grid
        } + _output_named($l)),
        _level: $l,
        _simulations: [$iris[].simulation],
        _outputs: [$iris[].output],
        _ensemble: $ensemble,
        _members: [$iris[] | {"@id": .simulation, ensemble: $ensemble}],
        _extra: [($runs[] | CORDEX::cordex_simulation_jsonld), ({name: $rcm_name} | CORDEX::cordex_model_jsonld)]
    } + _named($l) |
    if _derived_cordex_variables[$variable] then
        ._series = {derived_from: [$iris[].output]}
    elif $aggregated then
        ._series = {is_rescaled_version_of: [$iris[].output]}
    else
        ._series = {
            sub_dataset: [$runs[] | .experiment as $experiment | $series.path | KEYS::part_path($experiment) | KEYS::keys_iri]
        } |
        ._extra += [
            (
                $datasets[] |
                .experiment as $experiment |
                ($series.path | KEYS::part_path($experiment)) as $path |
                {
                    "@id": ($path | KEYS::keys_iri),
                    "@type": (.experiment | projection_types("cliso:SingleProjection")),
                    label: ($series.label | KEYS::part_label($experiment)),
                    acronym: $path,
                    scenario: (.experiment | scenario_uri),
                    independent_variable: $grid,
                    ($relation): (CORDEX::cordex_dataset_id | CORDEX::cordex_dataset_iri)
                }
            ),
            ($datasets[] | CORDEX::cordex_dataset_part_jsonld)
        ]
    end;

# A product of UKCP18 from the HadGEM3-GC3.05 members (input: a dataset;
# $collection, land-derived or land-indices; $from, the simulation it derives
# from, a result of dataset_to_gcm_simulation): the member product and the
# ensemble product
def _gcm_product($collection; $from; $member_types; $ensemble_types):
    (_member_keys($collection) | _level("projection")) as $l |
    (_ensemble_keys($collection) | _level("projection")) as $e |
    ($from | simulation_ensemble | .has_output | JSONLD::id) as $from_ensemble_output |
    {
        "@id": $l.iri,
        "@type": $member_types,
        scenario: (.scenario | scenario_uri),
        gwl: (.scenario | gwl_uri),
        ensemble: ({
            "@id": $e.iri,
            "@type": $ensemble_types,
            scenario: (.scenario | scenario_uri),
            gwl: (.scenario | gwl_uri),
            input: $from_ensemble_output,
            has_output: ({
                "@id": $e.output,
                "@type": (.scenario | projection_types("cliso:EnsembleProjection")),
                scenario: (.scenario | scenario_uri),
                gwl: (.scenario | gwl_uri),
                dependent_variable: VARIABLES::variable_iri,
                derived_from: $from_ensemble_output,
                sub_dataset: $l.output
            } + _output_named($e))
        } + _named($e)),
        input: ($from.has_output | JSONLD::id),
        has_output: ({
            "@id": $l.output,
            "@type": (.scenario | projection_types("cliso:SingleProjection")),
            scenario: (.scenario | scenario_uri),
            gwl: (.scenario | gwl_uri),
            derived_from: ($from.has_output | JSONLD::id),
            dependent_variable: VARIABLES::variable_iri
        } + _output_named($l)),
        _level: $l
    } + _named($l);

# The derived projection of a member (of a scenario or of a global warming
# level), from the output of its HadGEM3-GC3.05 simulation of rcp85
def dataset_to_gcm_derived_projection:
    (.scenario = "rcp85" | dataset_to_gcm_simulation) as $gcm_simulation |
    _gcm_product(
        "land-derived"; $gcm_simulation;
        ["cliso:StatisticalProjectionTransformation", "cliso:SingleProjectionProduction"];
        ["cliso:StatisticalProjectionTransformation", "cliso:EnsembleProjectionProduction"]
    );

# The probabilistic projection of a scenario, output of its production. A
# dataset of a global warming level (.gwl, e.g. gwl2.0: the period in which the
# level is reached in the scenario, in place of a time slice) is part of a
# projection based on that level (keys experiment and gwl), derived from the
# projection of the scenario and not based on the scenario itself.
def dataset_to_probabilistic_projection:
    (_ensemble_keys("land-prob") | _level("projection")) as $l |
    ({
        "@id": $l.iri,
        "@type": ["cliso:ProbabilisticProjectionProduction", "cliso:StatisticalProjectionTransformation"],
        scenario: (.scenario | scenario_uri),
        has_output: ({
            "@id": $l.output,
            "@type": (.scenario | projection_types("cliso:ProbabilisticProjection")),
            scenario: (.scenario | scenario_uri),
            dependent_variable: VARIABLES::variable_iri
        } + _output_named($l)),
        _level: $l
    } + _named($l)) as $production |
    if (.gwl | gwl_uri) == null then $production
    else
        ($l.keys + {gwl: (.gwl | _gwl_value)} | _level("projection")) as $g |
        {
            "@id": $g.iri,
            "@type": ["cliso:ProbabilisticProjectionProduction", "cliso:StatisticalProjectionTransformation"],
            gwl: (.gwl | gwl_uri),
            input: $l.output,
            has_output: ({
                "@id": $g.output,
                "@type": (.gwl | projection_types("cliso:ProbabilisticProjection")),
                gwl: (.gwl | gwl_uri),
                derived_from: $l.output,
                dependent_variable: VARIABLES::variable_iri
            } + _output_named($g)),
            _level: $g,
            _extra: [$production | del(._level)]
        } + _named($g)
    end;

def dataset_to_gcm_indices:
    dataset_to_gcm_simulation as $gcm_simulation |
    _gcm_product(
        "land-indices"; $gcm_simulation;
        ["cliso:SingleProjectionProduction", "cliso:StatisticalProjectionTransformation"];
        ["cliso:EnsembleProjectionProduction", "cliso:StatisticalProjectionTransformation"]
    );
