# Functions mapping to JSON-LD the CMIP5 datasets and simulations, shared by
# the mapping of the CMIP5 datasets (datasets.jq) and by the mappings of the
# sources referring to them (e.g. the CORDEX-CMIP5 downscalings and the UKCP18
# datasets), so that each of them can give the nodes of the simulations and
# datasets it refers to, with the same IRIs and triples, also when they are
# missing from the CMIP5 search results.
#
# The functions take their values from the metadata (in the ESGF search
# results, the facets: model, experiment, ensemble, product...), not from the
# dataset ids. Their input is an object whose keys are documented with each
# function; the optional keys can be missing or null.
#
# The nodes are JSON-LD nodes, without empty values, using the prefixes of
# esgf_context (rdfs, xsd, dul, vds, cliso, skos, dcterms, dcat, adms); the same node can be given more
# than once (e.g. for each dataset of a simulation) and must be merged, e.g.
# with unique or by a JSON-LD processor.
#
# Needs the module esgf and the table model-grids.json (this directory), the
# modules of data-sources/cmor-tables/mapping and the module quantizations of
# data-sources/grids/mapping in the library path (-L); a program using
# esgf_context or the other functions of esgf.jq must include esgf as well
# (the definitions of an included module are not passed on).

include "esgf";
include "quantizations";
include "durations";
include "keys";

# The atmospheric grids of the CMIP5 models, curated from IPCC AR5 WG1 Table
# 9.A.1 (see data-sources/cmip5/DECISIONS.md)
import "model-grids" as $MODEL_GRIDS;

# The institutes of the CMIP5 models, from the configuration of the ESGF
# publisher (data-sources/cmip5-cvs/data/institutions-esgf.json: [{acronym,
# models}]), for the simulations referred to by their model only (the driving
# simulations of CORDEX-CMIP5, the CMIP5 members of UKCP18)
import "institutions-esgf" as $CMIP5_INSTITUTIONS;

# Nodes without null or empty values
def _nodes: with_entries(select(.value != null and .value != []));

# Reference to a node (null without IRI)
def _id_or_null($iri): if $iri != null then id($iri) else null end;

# --- Models

# CMIP5 models whose name (the ESGF facet model) is not their model id (as in
# the dataset ids of the DRS and in the IRIs of the simulations): {<name>:
# <id>}: those of the CMIP5 records of the ESGF metadata harvest
# (data/cmip5.json; BCC-CSM1.1, BCC-CSM1.1(m), CESM1(BGC) were already referred
# to by other sources before the harvest added their datasets). For the other
# models the name and the id are the same.
def _cmip5_model_ids:
    {
        "ACCESS1.0": "ACCESS1-0",
        "ACCESS1.3": "ACCESS1-3",
        "BCC-CSM1.1": "bcc-csm1-1",
        "BCC-CSM1.1(m)": "bcc-csm1-1-m",
        "CESM1(BGC)": "CESM1-BGC",
        "CESM1(CAM5)": "CESM1-CAM5",
        "CESM1(CAM5.1,FV2)": "CESM1-CAM5-1-FV2",
        "CESM1(FASTCHEM)": "CESM1-FASTCHEM",
        "CESM1(WACCM)": "CESM1-WACCM",
        "CSIRO-Mk3.6.0": "CSIRO-Mk3-6-0",
        "FIO-ESM": "fio-esm",
        "GFDL-CM2.1": "GFDL-CM2p1",
        "INM-CM4": "inmcm4"
    };

# CMIP5 model id of a model (input: its name, as the ESGF facet model, e.g.
# CSIRO-Mk3.6.0): as given by _cmip5_model_ids (e.g. CSIRO-Mk3-6-0, inmcm4),
# otherwise the name with each "." replaced by "-". An id is kept as it is.
def cmip5_model_id: _cmip5_model_ids[.] // gsub("\\."; "-");

# Name of a CMIP5 model (input: its model id, e.g. CSIRO-Mk3-6-0), as the ESGF
# facet model and in the IRIs of the models (e.g. CSIRO-Mk3.6.0): as given by
# _cmip5_model_ids, otherwise the id itself
def cmip5_model_name:
    . as $id |
    first(_cmip5_model_ids | to_entries[] | select(.value == $id) | .key) // $id;

# IRI of a model (input: its name, as the ESGF facet model)
def cmip5_model_iri: ns + "models/\(quote)";

# IRI of an institute (input: its acronym, as the ESGF facet institute)
def cmip5_institute_iri: ns + "organizations/\(quote)";

# Nodes of a global climate model and of the institutes maintaining it.
#
# Input:
# - name: the name of the model (as the ESGF facet model, e.g. CSIRO-Mk3.6.0);
# - institutes (optional): the acronyms of the institutes maintaining it (as
#   the ESGF facet institute, e.g. CSIRO-QCCCE).
def cmip5_model_jsonld:
    .name as $name |
    [.institutes[]? | cmip5_institute_iri] as $institutes |
    (
        {
            "@id": ($name | cmip5_model_iri),
            "@type": "cliso:GlobalClimateModel",
            "rdfs:label": $name,
            "cliso:isMaintainedBy": ($institutes | map(id(.)))
        },
        (
            .institutes[]? |
            {
                "@id": cmip5_institute_iri,
                "@type": "dul:Organization",
                "skos:notation": .
            }
        )
    ) |
    _nodes;

# --- Simulations

# Institute of a CMIP5 model (input: its model id, e.g. HadGEM2-ES), as in the
# DRS (e.g. CCCma), from the institute map of the ESGF publisher (one institute
# per model; the models are matched ignoring the case). An error if unknown.
def cmip5_model_institute:
    . as $model |
    (ascii_downcase) as $key |
    first(
        $CMIP5_INSTITUTIONS::CMIP5_INSTITUTIONS[0][] |
        select(any(.models[]; ascii_downcase == $key)) | .acronym
    ) // error("cmip5: no institute for the model \($model)");

# Keys (see data-sources/keys), paths, IRIs and labels of a CMIP5 simulation
# (run), of its ensemble (the runs of the same model and experiment, of any
# institute), of its experiment and of their outputs, and the IRI of the
# spatial grid of the run.
#
# Input:
# - model: the CMIP5 model id (see cmip5_model_id, e.g. CSIRO-Mk3-6-0);
# - experiment: the experiment (e.g. rcp45);
# - ensemble: the ensemble member (e.g. r1i1p1);
# - institute (optional): the institute that ran it, as in the dataset ids
#   (e.g. CCCma; default: cmip5_model_institute).
def cmip5_simulation_iris:
    . as {$model, $experiment, $ensemble} |
    {
        project: "cmip5",
        institution: (.institute // ($model | cmip5_model_institute)),
        source: $model,
        experiment: $experiment,
        variant: $ensemble
    } as $run |
    ($run | del(.institution, .variant)) as $ensemble_keys |
    {project: "cmip5", experiment: $experiment} as $experiment_keys |
    ($run | keys_path("simulation")) as $simulation |
    ($ensemble_keys | keys_path("simulation")) as $ensemble |
    ($experiment_keys | keys_path("experiment")) as $experiment_path |
    {
        keys: $run,
        simulation: ($simulation | keys_iri),
        simulation_path: $simulation,
        simulation_label: ($run | keys_label("simulation")),
        output: ($simulation | output_path | keys_iri),
        output_path: ($simulation | output_path),
        ensemble: ($ensemble | keys_iri),
        ensemble_path: $ensemble,
        ensemble_label: ($ensemble_keys | keys_label("simulation")),
        ensemble_output: ($ensemble | output_path | keys_iri),
        ensemble_output_path: ($ensemble | output_path),
        experiment: ($experiment_path | keys_iri),
        experiment_path: $experiment_path,
        experiment_label: ($experiment_keys | keys_label("experiment")),
        experiment_output: ($experiment_path | output_path | keys_iri),
        experiment_output_path: ($experiment_path | output_path),
        space: ($simulation + "/geodetic-grid" | keys_iri)
    };

# IRI of a CMIP5 simulation (input as for cmip5_simulation_iris)
def cmip5_simulation_iri: cmip5_simulation_iris.simulation;

# IRI of the output of a CMIP5 simulation (input as for cmip5_simulation_iris)
def cmip5_simulation_output_iri: cmip5_simulation_iris.output;

# Nodes of a CMIP5 simulation, of its ensemble (the simulations of the same
# model and experiment), of its experiment, of their outputs, and of the
# output of CMIP5, with the spatial grid of the simulation (the whole globe,
# with the quantizations of the atmospheric grid of the model, if known:
# model-grids.json, stated by IPCC AR5 WG1 and checked and integrated with the
# output files, grid_quantizations).
#
# Input:
# - model, experiment, ensemble, institute (optional): as for
#   cmip5_simulation_iris;
# - models (optional): the names of the models used (as the ESGF facet model,
#   see cmip5_model_jsonld for their nodes);
# - variables (optional): the IRIs of the variables of which the outputs hold
#   specializations;
# - series (optional): the IRIs of the series that are components of the
#   output of the simulation;
# - description (optional): comments on the output of the simulation.
def cmip5_simulation_jsonld:
    cmip5_simulation_iris as $iris |
    ([.experiment] | scenario_iris | map(id(.))) as $refers_to_scenario |
    ([.variables[]?] | map(id(.))) as $holds_variable |
    ([.models[]? | cmip5_model_iri] | map(id(.))) as $uses_model |
    id(ns + "dimensions/geodetic/all/specialization") as $geodetic_specialization |
    ($MODEL_GRIDS::MODEL_GRIDS[0].models[.model] // null) as $model_grid |
    ([$model_grid | values | grid_quantizations[]]) as $quantizations |
    (
        # Output of the simulation
        {
            "@id": $iris.output,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": ($iris.simulation_label | output_label | en),
            "skos:notation": $iris.output_path,
            "rdfs:comment": [.description[]? | en],
            "vds:holdsSpecializationOfVariable": $holds_variable,
            "vds:dependsOnVariable": id($iris.space),
            "dul:hasComponent": [.series[]? | id(.)],
            "vds:isSpecializedAccordingTo": $geodetic_specialization,
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Simulation
        {
            "@id": $iris.simulation,
            "@type": ["cliso:SingleSimulation", "cliso:GlobalClimateSimulation"],
            "rdfs:label": ($iris.simulation_label | en),
            "skos:notation": $iris.simulation_path,
            "dcterms:identifier": .ensemble,
            "vds:hasOutput": id($iris.output),
            "cliso:usesModel": $uses_model,
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Ensemble
        {
            "@id": $iris.ensemble,
            "@type": ["cliso:PerturbedParameterClimateEnsembleSimulation", "cliso:GlobalClimateSimulation"],
            "rdfs:label": ($iris.ensemble_label | en),
            "skos:notation": $iris.ensemble_path,
            "dul:hasComponent": id($iris.simulation),
            "vds:hasOutput": id($iris.ensemble_output),
            "cliso:usesModel": $uses_model,
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Output of the ensemble
        {
            "@id": $iris.ensemble_output,
            "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
            "rdfs:label": ($iris.ensemble_label | output_label | en),
            "skos:notation": $iris.ensemble_output_path,
            "vds:holdsSpecializationOfVariable": $holds_variable,
            "dul:hasComponent": id($iris.output),
            "vds:isSpecializedAccordingTo": $geodetic_specialization,
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Experiment
        {
            "@id": $iris.experiment,
            "@type": ["cliso:ClimateModelIntercomparisonExperiment", "cliso:GlobalClimateSimulation"],
            "dul:hasComponent": id($iris.ensemble),
            "vds:hasOutput": id($iris.experiment_output),
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Output of the experiment
        {
            "@id": $iris.experiment_output,
            "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
            "rdfs:label": ($iris.experiment_label | output_label | en),
            "skos:notation": $iris.experiment_output_path,
            "vds:holdsSpecializationOfVariable": $holds_variable,
            "dul:hasComponent": id($iris.ensemble_output),
            "vds:isSpecializedAccordingTo": $geodetic_specialization,
            "cliso:refersToScenario": $refers_to_scenario
        },
        # Output of CMIP5
        {
            "@id": (ns + "mips/cmip5/output"),
            "dul:hasComponent": id($iris.experiment_output)
        },
        # Spatial grid
        {
            "@id": $iris.space,
            "vds:hasValuesOn": id($iris.space),
            "@type": "vds:FiniteDimensionalSpace",
            "rdfs:comment": (
                # (the grid stated by AR5 and that of the output files:
                # model-grids.json, data-sources/grids/check)
                first($model_grid | values | .comment | values | en) // null
            ),
            "vds:basedOnDimensionalSpace": id(ns + "dimensions/geodetic/reference-frames/WGS84"),
            "vds:adoptsQuantization": [$quantizations[] | id(."@id")],
            "vds:hasExactBoundingRegion": id(ns + "dimensions/geodetic/all")
        },
        # Quantizations of the grid
        $quantizations[]
    ) |
    _nodes;

# --- Datasets

# A dataset (input: its ESGF metadata) with the time interval of its values: at
# frequency monClim, those of the historical simulations (all the ones there
# are) are the climatology of 1986-2005 (the period in the names and the
# climatology bounds of the files, see DECISIONS.md),
# while the ESGF metadata have the dates of the nominal year of the 12 months
# (1986 or 1995)
def cmip5_climatology_interval:
    if .time_frequency[0] == "monClim" and .experiment[0] == "historical" then
        .datetime_start = "1986-01-01T00:00:00Z" | .datetime_stop = "2006-01-01T00:00:00Z"
    end;

# How the variables of a dataset (input: its ESGF metadata) are sampled in time
# at a frequency shorter than a day: "means" (aggregated over the step) and/or
# "points" (instantaneous), from their definition in its CMOR table
# ($entries_by_name, see cmip5_entries_by_name), whose instantaneous variables
# have the cell methods "time: point" (table 3hr) or are on time1, the axis
# without bounds (tables 6hrLev and 6hrPlev). The variables not in the table
# are not considered; [null] if none is, or at the other frequencies
def cmip5_time_samplings($entries_by_name):
    .cmor_table[0] as $table |
    if .time_frequency[0] | IN("1hr", "3hr", "6hr") then
        [
            .variable[]? | $entries_by_name[.][]? | select(.table == $table) |
            if (.cell_methods // "" | test("time: *point")) or (.dimensions // "" | test("\\btime1\\b")) then "points"
            elif .cell_methods // "" | test("time: *(mean|sum|maximum|minimum)") then "means"
            else empty
            end
        ] | unique
    else []
    end |
    if . == [] then [null] end;

# Nodes of a CMIP5 dataset of the ESGF search results, with its temporal grid
# (its time interval rounded to the time frequency, see temporal_grid in
# esgf.jq), its simulation (cmip5_simulation_jsonld) and its models
# (cmip5_model_jsonld).
#
# Input: the ESGF metadata of the dataset, with the keys (lists of one value
# but model and institute, see the CMIP5 search results, data/cmip5.json):
# - master_id: the id of the dataset (for its IRI and label);
# - product, model (the model names), experiment, ensemble, time_frequency;
# - institute: the institutes maintaining the models;
# - datetime_start, datetime_stop (optional): the time interval of the
#   dataset;
# - time_samplings (optional): how its variables are sampled in time, at a
#   frequency shorter than a day (cmip5_time_samplings);
# - description (optional): comments on the output of the simulation.
# The model of the simulation is the first model (its id, cmip5_model_id).
#
# The institute of the simulation is the one of the id of the dataset (as in
# the DRS, e.g. CCCma, where the facet institute has CCCMA).
#
# Arguments: $variables, the variables of the dataset, [{name, iri, split}]:
# the name (the facet variable), the IRI (e.g. resolved with
# cmip5_dataset_variable_iri, see datasets.jq) and whether its series is split
# between the products output1 and output2 (in neither dataset whole: the
# dataset overlaps the series, otherwise it has it as part).
def cmip5_dataset_jsonld($variables):
    (ns + "datasets/\(.master_id)") as $dataset |
    ([.experiment[]] | scenario_iris | map(id(.))) as $refers_to_scenario |
    # the temporal grids, on the same interval: one, or two if the dataset has
    # both variables aggregated over the step and instantaneous ones
    cmip5_climatology_interval |
    [(.time_samplings // [null])[] as $sampling | temporal_grid($sampling) | values] as $times |
    $times[0] as $time |
    ($time | temporal_iris) as $time_iris |
    $time_iris.region as $region |
    $time_iris.specialization as $time_specialization |
    [$times[] | temporal_iris | select(.variable != null)] as $time_grids |
    .cmor_table[0] as $table |
    {
        model: (.model[0] | cmip5_model_id),
        experiment: .experiment[0],
        ensemble: .ensemble[0],
        institute: (.master_id | split(".")[2])
    } as $simulation |
    ($simulation | cmip5_simulation_iris) as $iris |
    # the series of the variables of the dataset (their name and table)
    [
        $variables[] |
        ({table: $table, variable: .name} as $keys |
        ($keys | series_path($iris.output_path)) as $path |
        {
            "@id": ($path | keys_iri),
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": ($keys | series_label($iris.simulation_label) | en),
            "skos:notation": $path,
            "vds:isSpecializationOfVariable": id(.iri),
            "vds:dependsOnVariable": id($iris.space),
            "vds:isSpecializedAccordingTo": id(ns + "dimensions/geodetic/all/specialization"),
            "cliso:refersToScenario": $refers_to_scenario,
            split: .split
        })
    ] as $series |
    (
        # Dataset
        {
            "@id": $dataset,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": .master_id,
            "cliso:productId": .product[0],
            "vds:holdsSpecializationOfVariable": ($variables | map(id(.iri))),
            "vds:dependsOnVariable": [id($iris.space), ($time_grids[] | id(.variable))],
            "vds:isSpecializedAccordingTo": [
                ($time_specialization | values | id(.)),
                id(ns + "dimensions/geodetic/all/specialization")
            ],
            # part of the output of its run (also when it has no variables,
            # an empty record), with its series as parts (or overlapping them)
            "dul:isPartOf": id($iris.output),
            "dul:hasPart": [$series[] | select(.split | not) | id(."@id")],
            "dul:overlaps": [$series[] | select(.split) | id(."@id")],
            "cliso:refersToScenario": $refers_to_scenario
        } + esgf_dataset_properties($dataset),
        # Series (the variables of the dataset in the output of the simulation)
        ($series[] | del(.split)),
        # Copies on the data nodes of ESGF, and their services
        esgf_copies_jsonld($dataset; "cmip5"),
        # Simulation
        (
            $simulation + {
                models: .model,
                variables: [$variables[].iri],
                series: [$series[]."@id"],
                description: .description
            } |
            cmip5_simulation_jsonld
        ),
        # Models
        (.institute as $institutes | .model[] | {name: ., $institutes} | cmip5_model_jsonld),
        # Temporal grid
        (
            $time | values |
            {
                "@id": $time_specialization,
                "@type": "vds:VariableSpecialization",
                "vds:isSpecializationOn": id(ns + "dimensions/time"),
                "vds:hasSelectedRegion": id($region)
            },
            {
                "@id": $region,
                "@type": "vds:TemporalInterval",
                "vds:hasStartDateTime": (.start | typed("xsd:dateTime")),
                "vds:hasEndDateTime": (.end | typed("xsd:dateTime")),
                "vds:hasDurationValue": (duration_between(.start; .end) | typed("xsd:duration")),
                "rdfs:label": ("Time interval \(.start) - \(.end)" | en),
                "rdfs:comment": ("Time interval starting at date time \(.start) and ending at date time \(.end)." | en)
            },
            (
                $time_grids[] |
                {
                    "@id": .variable,
                    "vds:hasValuesOn": id(.variable),
                    "@type": "vds:FiniteDimensionalSpace",
                    "vds:basedOnDimensionalSpace": id(ns + "dimensions/time/reference-frames/gregorian"),
                    "vds:adoptsQuantization": id(.quantization),
                    "vds:hasExactBoundingRegion": id($region)
                }
            ),
            ($times[] | select(.grid_type_id != null) | temporal_quantization_jsonld)
        )
    ) |
    _nodes;
