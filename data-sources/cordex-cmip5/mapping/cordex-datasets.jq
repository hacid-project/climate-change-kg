# Functions mapping to JSON-LD the CORDEX-CMIP5 datasets and simulations,
# shared by the mapping of the CORDEX-CMIP5 datasets (datasets.jq) and by the
# mappings of the sources referring to them (e.g. the UKCP18 datasets), so
# that each of them can give the nodes of the simulations and datasets it
# refers to, with the same IRIs and triples, also when they are missing from
# the CORDEX search results.
#
# The functions take their values from the metadata (in the ESGF search
# results, the facets: domain, driving_model, experiment, ensemble, rcm_name,
# rcm_version, product...), but the institute, from the dataset ids (the facet
# institute lists the institutes maintaining the regional models). The IRIs,
# notations and labels of the simulations, ensembles, experiments and outputs
# are those of data-sources/keys. Their input is an object
# whose keys are documented with each function; the optional keys can be
# missing or null.
#
# The nodes are JSON-LD nodes, without empty values, using the prefixes of
# esgf_context (rdfs, xsd, dul, vds, cliso, skos, dcterms, dcat, adms, see esgf.jq); the same node can be
# given more than once (e.g. for each dataset of a simulation) and must be
# merged, e.g. with unique or by a JSON-LD processor.
#
# Needs the modules of data-sources/cmip5/mapping (esgf.jq, cmip5-datasets.jq)
# and of data-sources/cmor-tables/mapping in the library path (-L); a program
# giving also the nodes of the driving CMIP5 simulations must include
# cmip5-datasets as well (the definitions of an included module are not passed
# on).

include "esgf";
include "cmip5-datasets";
include "keys";
include "durations";

# Nodes without null or empty values
def _nodes: with_entries(select(.value != null and .value != []));

# --- Models

# IRI of a regional model (input: its name, as the ESGF facet rcm_name)
def cordex_model_iri: ns + "models/\(quote)";

# Nodes of a regional climate model, or of a statistical downscaling model,
# and of the institutes maintaining it.
#
# Input:
# - name: the name of the model (as the ESGF facet rcm_name, e.g. RACMO22E);
# - institutes (optional): the acronyms of the institutes maintaining it (as
#   the ESGF facet institute, e.g. KNMI);
# - statistical (optional): for a statistical downscaling model, its rule of
#   statistical_downscaling_models (mapping/data-issues.json), {comment,
#   reference}: the model is then a dul:Description (the ontologies have no
#   class for a statistical model), with the comment and the reference, not a
#   cliso:RegionalClimateModel.
def cordex_model_jsonld:
    .name as $name |
    .statistical as $statistical |
    [.institutes[]? | cmip5_institute_iri] as $institutes |
    (
        {
            "@id": ($name | cordex_model_iri),
            "@type": (if $statistical then "dul:Description" else "cliso:RegionalClimateModel" end),
            "rdfs:label": $name,
            "rdfs:comment": (if $statistical then $statistical.comment | en else null end),
            "rdfs:seeAlso": (if $statistical then $statistical.reference | id(.) else null end),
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

# IRI of the CORDEX grid of the files of a regional model on a domain (input:
# the domain, e.g. EUR-11; $rcm_name: the regional model, e.g. RACMO22E, or
# null; $institute: the institute that ran it, or null): the grid of the files
# of that model on that domain where it is not the grid of the domain
# (<domain>/<rcm_name>, from the files: see
# data-sources/cordex-domains/mapping/rcm-grids.json), for the institutes whose
# files were read on it, or the grid of the files of the institute where the
# institutes that ran the model on the domain have files on different grids
# (<domain>/<rcm_name>/<institute>: decision of M. Ceriani, 2026-12-21);
# otherwise (another institute, whose files were not read: decision of M.
# Ceriani, 2026-12-09) the grid of the domain; null for a
# domain not among the grids of the KG ($grids, {<domain>: true,
# <domain/rcm_name>: [<institute>, ...], <domain>/<rcm_name>/<institute>:
# [<institute>]}: the domain tables, the supplementary
# grids, e.g. AUS, ARC-22, SAM-20, and the grids of the regional models; see
# data-sources/cordex-domains); without $grids (null), any domain with a
# resolution in its name (e.g. EUR-11, not AUS)
def cordex_grid_iri($grids; $rcm_name; $institute):
    if $grids == null then
        (if test("-") then ns + "cordex/grids/\(.)" else null end)
    elif $rcm_name != null and $institute != null and ($grids["\(.)/\($rcm_name)/\($institute)"] | type == "array")
    then ns + "cordex/grids/\(.)/\($rcm_name)/\($institute)"
    elif $rcm_name != null and ($grids["\(.)/\($rcm_name)"] | type == "array" and index([$institute]) != null)
    then ns + "cordex/grids/\(.)/\($rcm_name)"
    elif $grids[.] then ns + "cordex/grids/\(.)"
    else null
    end;
def cordex_grid_iri($grids; $rcm_name): cordex_grid_iri($grids; $rcm_name; null);

# The grids of the KG (input: the CORDEX-CMIP5 grids, as
# data-sources/cordex-domains/data/CORDEX-CMIP5.json) as {<domain>: true} and
# {<domain>/<rcm_name>: [<institute>, ...]} (the institutes whose files were
# read on that grid; <domain>/<rcm_name>/<institute> for a grid of one
# institute, by_institute), for cordex_grid_iri
def cordex_grids: map({key: (.CORDEX_domain + (if .rcm_name then "/\(.rcm_name)" else "" end)
        + (if .by_institute then "/\(.institute)" else "" end)),
    value: (if .rcm_name then (.institutes // [.institute]) else true end)}) | from_entries;

# Reference to a node (null without IRI)
def _id_or_null($iri): if $iri != null then id($iri) else null end;

# Keys (see data-sources/keys), paths, IRIs and labels of a CORDEX-CMIP5
# simulation (run), of the ensembles it is part of, of its experiment on the
# domain and of the experiments of the domain, and of their outputs.
#
# Input:
# - domain: the domain (e.g. EUR-11);
# - institute: the institute that ran it, as in the dataset ids (e.g. KNMI);
# - driving_model: the CMIP5 model id of the driving model (as in the IRIs of
#   the CMIP5 simulations, see cmip5_model_id, e.g. CNRM-CM5), or the
#   reanalysis of the experiment evaluation (ECMWF-ERAINT);
# - experiment: the experiment (e.g. rcp45);
# - ensemble: the ensemble member of the driving simulation (e.g. r1i1p1);
# - rcm_name, rcm_version: the regional model (e.g. RACMO22E) and its version
#   (e.g. v1);
# - statistical (optional): true (or a rule) for a statistical downscaling
#   model, whose runs and ensembles are of the kind downscaling (otherwise
#   simulation);
# - grids (optional): the grids of the KG (see cordex_grid_iri, cordex_grids).
# The run has all the keys; the driving ensemble (the runs of the same domain,
# driving model, experiment and regional model) has neither the institute nor
# the member, the ensemble (of the same domain, experiment and regional model)
# not the driving model either: the ensembles group the runs of any institute.
# The driving simulation is the CMIP5 simulation of the driving model,
# experiment and ensemble member (of the institute of the model, see
# cmip5_model_institute), and the input of the run is its output
# (driving_output), but for the experiment evaluation (driven by a reanalysis),
# which has none.
def cordex_simulation_iris:
    . as {$domain, $institute, $driving_model, $experiment, $ensemble, $rcm_name, $rcm_version, $grids} |
    if $institute == null then error("cordex: no institute for \(.)") else . end |
    (if .statistical then "downscaling" else "simulation" end) as $kind |
    {
        project: "cordex-cmip5",
        domain: $domain,
        institution: $institute,
        driving_source: $driving_model,
        driving_variant: $ensemble,
        source: $rcm_name,
        version: $rcm_version,
        experiment: $experiment
    } as $run |
    ($run | del(.institution, .driving_variant)) as $driving_ensemble_keys |
    ($driving_ensemble_keys | del(.driving_source)) as $ensemble_keys |
    {project: "cordex-cmip5", domain: $domain, experiment: $experiment} as $experiment_keys |
    {project: "cordex-cmip5", domain: $domain} as $domain_keys |
    # path, IRI, label, and path and IRI of the output, of a level
    def level($keys; $k):
        ($keys | keys_path($k)) as $path |
        {
            path: $path,
            iri: ($path | keys_iri),
            label: ($keys | keys_label($k)),
            output_path: ($path | output_path),
            output: ($path | output_path | keys_iri)
        };
    {
        keys: $run,
        kind: $kind,
        run: level($run; $kind),
        driving_ensemble: level($driving_ensemble_keys; $kind),
        ensemble: level($ensemble_keys; $kind),
        experiment: level($experiment_keys; "experiment"),
        domain: level($domain_keys; "experiment"),
        driving_simulation: (
            if $experiment != "evaluation" then
                {model: $driving_model, $experiment, $ensemble} | cmip5_simulation_iri
            else null end
        ),
        driving_output: (
            if $experiment != "evaluation" then
                {model: $driving_model, $experiment, $ensemble} | cmip5_simulation_output_iri
            else null end
        ),
        grid: ($domain | cordex_grid_iri($grids; $rcm_name; $institute))
    } |
    . + {
        simulation: .run.iri,
        output: .run.output,
        output_path: .run.output_path,
        simulation_label: .run.label
    };

# IRI of a CORDEX-CMIP5 simulation (input as for cordex_simulation_iris)
def cordex_simulation_iri: cordex_simulation_iris.simulation;

# IRI of the output of a CORDEX-CMIP5 simulation (input as for
# cordex_simulation_iris)
def cordex_simulation_output_iri: cordex_simulation_iris.output;

# Id of a CORDEX-CMIP5 dataset, as in the DRS (cordex.<product>.<domain>.
# <institute>.<driving_model>.<experiment>.<ensemble>.<rcm_name>.<rcm_version>.
# <time_frequency>.<variable>), for the IRI of a dataset not in the search
# results.
#
# Input: the keys of cordex_simulation_iris, and:
# - product: the product (e.g. output);
# - time_frequency: the time frequency (e.g. day);
# - variable: the name of the variable (e.g. tas).
def cordex_dataset_id:
    "cordex.\(.product).\(.domain).\(.institute).\(.driving_model).\(.experiment).\(.ensemble).\(.rcm_name).\(.rcm_version).\(.time_frequency).\(.variable)";

# IRI of a CORDEX-CMIP5 dataset (input: its id, e.g. cordex_dataset_id)
def cordex_dataset_iri: ns + "datasets/\(.)";

# Nodes of a CORDEX-CMIP5 dataset from its parts, for a dataset referred to by
# another source (also when missing from the search results): the dataset (id
# cordex_dataset_id, with its scenario and spatial grid), a series of the
# output of its simulation (component of the output), and the variable it
# specializes if given (variable_iri: a series has one variable, also when
# the dataset is missing from the search results). Its temporal grid is given
# only by the mapping of the search results (cordex_dataset_jsonld), from its
# metadata.
#
# Input: the keys of cordex_dataset_id, variable_iri (optional, the IRI of its
# variable), and grids (optional, see cordex_simulation_iris).
def cordex_dataset_part_jsonld:
    (cordex_dataset_id | cordex_dataset_iri) as $dataset |
    cordex_simulation_iris as $iris |
    ([.experiment] | scenario_iris | map(id(.))) as $refers_to_scenario |
    (
        {
            "@id": $dataset,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": cordex_dataset_id,
            "cliso:productId": .product,
            "vds:isSpecializationOfVariable": (.variable_iri | if . then id(.) else null end),
            "vds:dependsOnVariable": ($iris.grid | values | id("\(.)/ds")),
            "vds:isSpecializedAccordingTo": ($iris.grid | values | id("\(.)/specialization")),
            "cliso:refersToScenario": $refers_to_scenario
        },
        {
            "@id": $iris.output,
            "dul:hasComponent": id($dataset)
        }
    ) |
    _nodes;

# Nodes of a CORDEX-CMIP5 simulation (a downscaling of the CMIP5 simulation of
# the driving model), of the driving ensemble (the simulations of the same
# domain, driving model, experiment and regional model), of the ensemble (of
# the same domain, experiment and regional model), of the experiment on the
# domain, of the experiments of the domain, of their outputs, and of
# CORDEX-CMIP5 and its output, with their labels and notations (see
# cordex_simulation_iris). Their spatial grid is the CORDEX grid of the domain
# (cordex_grid_iri), if any: that of the files of the run; an output pooling
# runs on different grids gets the grid of the domain once all the records are
# loaded (consolidation/CORDEX-pooled-grids.ru). Also the nodes of the driving CMIP5 simulation
# (cmip5_simulation_jsonld) and of the driving model (cmip5_model_jsonld, with
# its name, cmip5_model_name, without its institutes), if any.
#
# The run, the driving ensemble and the ensemble of a regional climate model
# are dynamical downscalings (climate simulations, using the model); those of
# a statistical downscaling model (input statistical) are statistical
# downscalings (projection productions, not simulations), whose model is a
# participant (dul:hasParticipant, as cliso:usesModel is for climate models).
# The experiment is a cliso:ClimateModelIntercomparisonExperiment and a
# cliso:DynamicalDownscaling for a regional climate model, a
# cliso:EnsembleProjectionProduction and a cliso:Downscaling for a statistical
# model: an experiment with both is typed once all the records are loaded
# (consolidation/CORDEX-statistical-experiments.ru).
#
# Input:
# - domain, institute, driving_model, experiment, ensemble, rcm_name,
#   rcm_version, statistical, grids: as for cordex_simulation_iris;
# - models (optional): the names of the regional models used (as the ESGF
#   facet rcm_name, see cordex_model_jsonld for their nodes);
# - variables (optional): the IRIs of the variables of which the outputs hold
#   specializations;
# - datasets (optional): the IRIs of the datasets that are components of the
#   output of the simulation (its series).
def cordex_simulation_jsonld:
    cordex_simulation_iris as $iris |
    ([.experiment] | scenario_iris | map(id(.))) as $refers_to_scenario |
    ([.variables[]?] | map(id(.))) as $variable_ids |
    (if $iris.grid != null then id("\($iris.grid)/ds") else null end) as $geodetic_variable |
    (if $iris.grid != null then id("\($iris.grid)/specialization") else null end) as $geodetic_specialization |
    ([.models[]? | cordex_model_iri] | map(id(.))) as $uses_model |
    (if .statistical then true else false end) as $statistical |
    # the types of the run, of the ensembles and of the experiment, and the
    # link to the model
    (if $statistical then
        {
            run: ["cliso:SingleProjectionProduction", "cliso:StatisticalDownscaling"],
            ensemble: ["cliso:EnsembleProjectionProduction", "cliso:StatisticalDownscaling"],
            experiment: ["cliso:EnsembleProjectionProduction", "cliso:Downscaling"],
            model: "dul:hasParticipant"
        }
    else
        {
            run: ["cliso:SingleSimulation", "cliso:DynamicalDownscaling"],
            ensemble: ["cliso:EnsembleSimulation", "cliso:DynamicalDownscaling"],
            experiment: ["cliso:ClimateModelIntercomparisonExperiment", "cliso:DynamicalDownscaling"],
            model: "cliso:usesModel"
        }
    end) as $kind |
    # the label and notation of a level, and of its output
    def named($level): {"rdfs:label": ($level.label | en), "skos:notation": $level.path};
    def output_named($level): {"rdfs:label": ($level.label | output_label | en), "skos:notation": $level.output_path};
    (
        (
            # Output of the simulation
            {
                "@id": $iris.run.output,
                "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "dul:hasComponent": [.datasets[]? | id(.)],
                "cliso:refersToScenario": $refers_to_scenario
            } + output_named($iris.run),
            # Simulation
            {
                "@id": $iris.run.iri,
                "@type": $kind.run,
                "cliso:isDownscalingOf": _id_or_null($iris.driving_simulation),
                "vds:hasInput": _id_or_null($iris.driving_output),
                "vds:hasOutput": id($iris.run.output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            } + named($iris.run),
            # Driving ensemble
            {
                "@id": $iris.driving_ensemble.iri,
                "@type": $kind.ensemble,
                "dul:hasComponent": id($iris.run.iri),
                "vds:hasOutput": id($iris.driving_ensemble.output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            } + named($iris.driving_ensemble),
            # Output of the driving ensemble
            {
                "@id": $iris.driving_ensemble.output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.run.output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            } + output_named($iris.driving_ensemble),
            # Ensemble
            {
                "@id": $iris.ensemble.iri,
                "@type": (if $statistical then $kind.ensemble else ["cliso:ClimateModelIntercomparisonExperiment", "cliso:DynamicalDownscaling"] end),
                "dul:hasComponent": id($iris.driving_ensemble.iri),
                "vds:hasOutput": id($iris.ensemble.output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            } + named($iris.ensemble),
            # Output of the ensemble
            {
                "@id": $iris.ensemble.output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.driving_ensemble.output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            } + output_named($iris.ensemble),
            # Experiment on the domain
            {
                "@id": $iris.experiment.iri,
                "@type": $kind.experiment,
                "dul:hasComponent": id($iris.ensemble.iri),
                "vds:hasOutput": id($iris.experiment.output),
                "cliso:refersToScenario": $refers_to_scenario
            } + named($iris.experiment),
            # Output of the experiment
            {
                "@id": $iris.experiment.output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.ensemble.output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            } + output_named($iris.experiment),
            # Experiments of the domain
            {
                "@id": $iris.domain.iri,
                "@type": "dul:Action",
                "dul:hasComponent": id($iris.experiment.iri),
                "vds:hasOutput": id($iris.domain.output)
            } + named($iris.domain),
            # Output of the experiments of the domain (of no scenario)
            {
                "@id": $iris.domain.output,
                "@type": projection_types("cliso:EnsembleProjection"; []),
                "dul:hasComponent": id($iris.experiment.output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization
            } + output_named($iris.domain),
            # CORDEX-CMIP5 and its output
            {
                "@id": (ns + "mips/cordex-cmip5"),
                "dul:hasComponent": id($iris.domain.iri)
            },
            {
                "@id": (ns + "mips/cordex-cmip5/output"),
                "dul:hasComponent": id($iris.domain.output)
            }
        ) |
        _nodes
    ),
    # The driving CMIP5 simulation (with its output), also when missing from
    # the CMIP5 search results
    (
        select($iris.driving_simulation != null) |
        (.driving_model | cmip5_model_name) as $driving_model_name |
        ({model: .driving_model, experiment, ensemble, models: [$driving_model_name]} | cmip5_simulation_jsonld),
        ({name: $driving_model_name} | cmip5_model_jsonld)
    );

# --- Datasets

# Nodes of a CORDEX-CMIP5 dataset of the ESGF search results (a series of the
# output of its simulation: it holds one variable, of which it is a
# specialization, see data-sources/keys/DECISIONS.md), with its
# temporal grid (its time interval rounded to the time frequency, see
# temporal_grid in esgf.jq), its simulation (cordex_simulation_jsonld) and its
# regional models (cordex_model_jsonld).
#
# Input: the ESGF metadata of the dataset, with the keys (lists of one value
# but rcm_name and institute, see the CORDEX search results,
# data/cordex-<n>.json):
# - master_id: the id of the dataset (for its IRI and label, and the institute
#   of its simulation);
# - product, domain, experiment, ensemble, rcm_name (the regional models),
#   rcm_version, time_frequency;
# - statistical_model (optional): the rule of statistical_downscaling_models
#   (mapping/data-issues.json) if the model is a statistical downscaling model
#   (see datasets.jq);
# - time_sampling (optional): how its variable is sampled in time, at a
#   frequency shorter than a day (time_sampling in cordex-variables.jq);
# - driving_model: the CMIP5 model id of the driving model (in the search
#   results prefixed by its institution, e.g. MOHC-HadGEM2-ES, normalised by
#   datasets.jq);
# - institute: the institutes maintaining the regional models;
# - datetime_start, datetime_stop (optional): the time interval of the
#   dataset.
# The regional model of the simulation is the first one.
#
# Arguments: $variables, the IRIs of the variables of the dataset (e.g.
# resolved with variable_iri_of, see datasets.jq); $grids, the grids of the KG
# (see cordex_grid_iri, cordex_grids), or null.
def cordex_dataset_jsonld($variables; $grids):
    (ns + "datasets/\(.master_id)") as $dataset |
    ([.experiment[]] | scenario_iris | map(id(.))) as $refers_to_scenario |
    temporal_grid(.time_sampling) as $time |
    ($time | temporal_iris) as $time_iris |
    (.rcm_name[0]) as $rcm_name |
    (.master_id | split(".")[3]) as $institute |
    (.domain[0] | cordex_grid_iri($grids; $rcm_name; $institute)) as $grid |
    (
        # Dataset
        {
            "@id": $dataset,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": .master_id,
            "cliso:productId": .product[0],
            "vds:isSpecializationOfVariable": ($variables | map(id(.))),
            "vds:dependsOnVariable": [
                ($grid | values | id("\(.)/ds")),
                ($time_iris.variable | values | id(.))
            ],
            "vds:isSpecializedAccordingTo": [
                ($grid | values | id("\(.)/specialization")),
                ($time_iris.specialization | values | id(.))
            ],
            "cliso:refersToScenario": $refers_to_scenario
        } + esgf_dataset_properties($dataset),
        # Copies on the data nodes of ESGF, and their services
        esgf_copies_jsonld($dataset; "cordex-cmip5"),
        # Simulation
        (
            {
                domain: .domain[0],
                institute: (.master_id | split(".")[3]),
                driving_model: .driving_model[0],
                experiment: .experiment[0],
                ensemble: .ensemble[0],
                rcm_name: .rcm_name[0],
                rcm_version: .rcm_version[0],
                models: .rcm_name,
                statistical: .statistical_model,
                variables: $variables,
                datasets: [$dataset],
                grids: $grids
            } |
            cordex_simulation_jsonld
        ),
        # Regional models (or statistical downscaling models)
        (.institute as $institutes | .statistical_model as $statistical | .rcm_name[] | {name: ., $institutes, $statistical} | cordex_model_jsonld),
        # Temporal grid
        (
            $time | values |
            {
                "@id": $time_iris.specialization,
                "@type": "vds:VariableSpecialization",
                "vds:isSpecializationOn": id(ns + "dimensions/time"),
                "vds:hasSelectedRegion": id($time_iris.region)
            },
            {
                "@id": $time_iris.region,
                "@type": "vds:TemporalInterval",
                "vds:hasStartDateTime": (.start | typed("xsd:dateTime")),
                "vds:hasEndDateTime": (.end | typed("xsd:dateTime")),
                "vds:hasDurationValue": (duration_between(.start; .end) | typed("xsd:duration")),
                "rdfs:label": ("Time interval \(.start) - \(.end)" | en),
                "rdfs:comment": ("Time interval starting at date time \(.start) and ending at date time \(.end)." | en)
            },
            (
                select($time_iris.variable != null) |
                {
                    "@id": $time_iris.variable,
                    "vds:hasValuesOn": id($time_iris.variable),
                    "@type": "vds:FiniteDimensionalSpace",
                    "vds:basedOnDimensionalSpace": [
                        id(ns + "dimensions/time/reference-frames/gregorian"),
                        id($time_iris.quantization)
                    ],
                    "vds:adoptsQuantization": id($time_iris.quantization),
                    "vds:hasExactBoundingRegion": id($time_iris.region)
                },
                temporal_quantization_jsonld
            )
        )
    ) |
    _nodes;
