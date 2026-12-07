# Functions mapping to JSON-LD the CORDEX-CMIP5 datasets and simulations,
# shared by the mapping of the CORDEX-CMIP5 datasets (datasets.jq) and by the
# mappings of the sources referring to them (e.g. the UKCP18 datasets), so
# that each of them can give the nodes of the simulations and datasets it
# refers to, with the same IRIs and triples, also when they are missing from
# the CORDEX search results.
#
# The functions take their values from the metadata (in the ESGF search
# results, the facets: domain, driving_model, experiment, ensemble, rcm_name,
# rcm_version, product...), not from the dataset ids. Their input is an object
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
# null): the grid of the files of that model on that domain where it is not
# the grid of the domain (<domain>/<rcm_name>, from the files: see
# data-sources/cordex-domains/mapping/rcm-grids.json), otherwise the grid of
# the domain; null for a domain not among the grids of the KG ($grids,
# {<domain or domain/rcm_name>: true}: the domain tables, the supplementary
# grids, e.g. AUS, ARC-22, SAM-20, and the grids of the regional models; see
# data-sources/cordex-domains); without $grids (null), any domain with a
# resolution in its name (e.g. EUR-11, not AUS)
def cordex_grid_iri($grids; $rcm_name):
    if $grids == null then
        (if test("-") then ns + "cordex/grids/\(.)" else null end)
    elif $rcm_name != null and $grids["\(.)/\($rcm_name)"] then ns + "cordex/grids/\(.)/\($rcm_name)"
    elif $grids[.] then ns + "cordex/grids/\(.)"
    else null
    end;

# The grids of the KG (input: the CORDEX-CMIP5 grids, as
# data-sources/cordex-domains/data/CORDEX-CMIP5.json) as {<domain>: true} and
# {<domain>/<rcm_name>: true}, for cordex_grid_iri
def cordex_grids: map({key: (.CORDEX_domain + (if .rcm_name then "/\(.rcm_name)" else "" end)), value: true}) | from_entries;

# Reference to a node (null without IRI)
def _id_or_null($iri): if $iri != null then id($iri) else null end;

# Ids and IRIs of a CORDEX-CMIP5 simulation, of the ensembles it is part of, of
# its experiment and domain, and of their outputs.
#
# Input:
# - domain: the domain (e.g. EUR-11);
# - driving_model: the CMIP5 model id of the driving model (as in the IRIs of
#   the CMIP5 simulations, see cmip5_model_id, e.g. CNRM-CM5);
# - experiment: the experiment (e.g. rcp45);
# - ensemble: the ensemble member of the driving simulation (e.g. r1i1p1);
# - rcm_name, rcm_version: the regional model (e.g. RACMO22E) and its version
#   (e.g. v1);
# - product (optional): the product (e.g. output), for the IRIs of the outputs
#   of the simulation and of the driving ensemble;
# - grids (optional): the grids of the KG (see cordex_grid_iri, cordex_grids).
# The driving simulation is the CMIP5 simulation of the driving model,
# experiment and ensemble member, but for the experiment evaluation (driven by
# a reanalysis, e.g. ECMWF-ERAINT), which has none.
def cordex_simulation_iris:
    . as {$domain, $driving_model, $experiment, $ensemble, $rcm_name, $rcm_version, $product, $grids} |
    "cordex.\($domain).\($driving_model).\($experiment).\($rcm_name).\($rcm_version).\($ensemble)" as $simulation_id |
    "cordex.\($domain).\($driving_model).\($experiment).\($rcm_name).\($rcm_version)" as $driving_ensemble_id |
    "cordex.\($domain).\($experiment).\($rcm_name).\($rcm_version)" as $ensemble_id |
    "cordex.\($domain).\($experiment)" as $experiment_id |
    "cordex.\($domain)" as $domain_id |
    (if $product != null then "cordex.\($product).\($domain).\($driving_model).\($experiment).\($rcm_name).\($rcm_version).\($ensemble)" else null end) as $output_id |
    (if $product != null then "cordex.\($product).\($domain).\($driving_model).\($experiment).\($rcm_name).\($rcm_version)" else null end) as $driving_ensemble_output_id |
    {
        simulation_id: $simulation_id,
        simulation: (ns + "simulations/\($simulation_id)"),
        output_id: $output_id,
        output: (if $output_id != null then ns + "datasets/\($output_id)" else null end),
        driving_simulation: (if $experiment != "evaluation" then {model: $driving_model, $experiment, $ensemble} | cmip5_simulation_iri else null end),
        driving_ensemble_id: $driving_ensemble_id,
        driving_ensemble: (ns + "simulations/\($driving_ensemble_id)"),
        driving_ensemble_output_id: $driving_ensemble_output_id,
        driving_ensemble_output: (if $driving_ensemble_output_id != null then ns + "datasets/\($driving_ensemble_output_id)" else null end),
        ensemble_id: $ensemble_id,
        ensemble: (ns + "simulations/\($ensemble_id)"),
        ensemble_output: (ns + "datasets/\($ensemble_id)"),
        experiment_id: $experiment_id,
        experiment: (ns + "simulations/\($experiment_id)"),
        experiment_output: (ns + "datasets/\($experiment_id)"),
        domain_id: $domain_id,
        domain: (ns + "simulations/\($domain_id)"),
        domain_output: (ns + "datasets/\($domain_id)"),
        grid: ($domain | cordex_grid_iri($grids; $rcm_name))
    };

# IRI of a CORDEX-CMIP5 simulation (input as for cordex_simulation_iris)
def cordex_simulation_iri: cordex_simulation_iris.simulation;

# IRI of the output of a CORDEX-CMIP5 simulation for a product (input as for
# cordex_simulation_iris, with the product)
def cordex_simulation_output_iri: cordex_simulation_iris.output;

# Id of a CORDEX-CMIP5 dataset, as in the DRS (cordex.<product>.<domain>.
# <institute>.<driving_model>.<experiment>.<ensemble>.<rcm_name>.<rcm_version>.
# <time_frequency>.<variable>), for the IRI of a dataset not in the search
# results.
#
# Input: the keys of cordex_simulation_iris, with the product, and:
# - institute: the acronym of the institute (e.g. KNMI);
# - time_frequency: the time frequency (e.g. day);
# - variable: the name of the variable (e.g. tas).
def cordex_dataset_id:
    "cordex.\(.product).\(.domain).\(.institute).\(.driving_model).\(.experiment).\(.ensemble).\(.rcm_name).\(.rcm_version).\(.time_frequency).\(.variable)";

# IRI of a CORDEX-CMIP5 dataset (input: its id, e.g. cordex_dataset_id)
def cordex_dataset_iri: ns + "datasets/\(.)";

# Nodes of a CORDEX-CMIP5 dataset from its parts, for a dataset referred to by
# another source (also when missing from the search results): the dataset (id
# cordex_dataset_id, with its scenario and spatial grid), component of the
# output of its simulation. Its variable and temporal grid are given only by
# the mapping of the search results (cordex_dataset_jsonld), from its metadata.
#
# Input: the keys of cordex_dataset_id (with the product), and grids
# (optional, see cordex_simulation_iris).
def cordex_dataset_part_jsonld:
    (cordex_dataset_id | cordex_dataset_iri) as $dataset |
    cordex_simulation_iris as $iris |
    ([.experiment] | scenario_iris | map(id(.))) as $refers_to_scenario |
    (
        {
            "@id": $dataset,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": cordex_dataset_id,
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
# the same domain, experiment and regional model), of the experiment, of the
# domain, of their outputs, and of CORDEX-CMIP5 and its output. Their spatial
# grid is the CORDEX grid of the domain (cordex_grid_iri), if any. Also the
# nodes of the driving CMIP5 simulation (cmip5_simulation_jsonld) and of the
# driving model (cmip5_model_jsonld, with its name, cmip5_model_name, without
# its institutes), if any.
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
# - domain, driving_model, experiment, ensemble, rcm_name, rcm_version,
#   product, grids: as for cordex_simulation_iris, with the product;
# - models (optional): the names of the regional models used (as the ESGF
#   facet rcm_name, see cordex_model_jsonld for their nodes);
# - statistical (optional): true (or the rule of
#   statistical_downscaling_models) if the model is a statistical downscaling
#   model;
# - variables (optional): the IRIs of the variables of which the outputs hold
#   specializations;
# - datasets (optional): the IRIs of the datasets that are components of the
#   output of the simulation.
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
    (
        (
            # Output of the simulation
            {
                "@id": $iris.output,
                "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
                "rdfs:label": $iris.output_id,
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "dul:hasComponent": [.datasets[]? | id(.)],
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Simulation
            {
                "@id": $iris.simulation,
                "@type": $kind.run,
                "rdfs:label": $iris.simulation_id,
                "cliso:isDownscalingOf": _id_or_null($iris.driving_simulation),
                "vds:hasOutput": id($iris.output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Driving ensemble
            {
                "@id": $iris.driving_ensemble,
                "@type": $kind.ensemble,
                "rdfs:label": $iris.driving_ensemble_id,
                "dul:hasComponent": id($iris.simulation),
                "vds:hasOutput": id($iris.driving_ensemble_output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Output of the driving ensemble
            {
                "@id": $iris.driving_ensemble_output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "rdfs:label": $iris.driving_ensemble_output_id,
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Ensemble
            {
                "@id": $iris.ensemble,
                "@type": (if $statistical then $kind.ensemble else ["cliso:ClimateModelIntercomparisonExperiment", "cliso:DynamicalDownscaling"] end),
                "rdfs:label": $iris.ensemble_id,
                "dul:hasComponent": id($iris.driving_ensemble),
                "vds:hasOutput": id($iris.ensemble_output),
                ($kind.model): $uses_model,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Output of the ensemble
            {
                "@id": $iris.ensemble_output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "rdfs:label": $iris.ensemble_id,
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.driving_ensemble_output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Experiment
            {
                "@id": $iris.experiment,
                "@type": $kind.experiment,
                "rdfs:label": $iris.experiment_id,
                "dul:hasComponent": id($iris.ensemble),
                "vds:hasOutput": id($iris.experiment_output),
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Output of the experiment
            {
                "@id": $iris.experiment_output,
                "@type": projection_types("cliso:EnsembleProjection"; $refers_to_scenario),
                "rdfs:label": ("output of \($iris.experiment_id)" | en),
                "vds:holdsSpecializationOfVariable": $variable_ids,
                "dul:hasComponent": id($iris.ensemble_output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization,
                "cliso:refersToScenario": $refers_to_scenario
            },
            # Domain
            {
                "@id": $iris.domain,
                "@type": "dul:Action",
                "rdfs:label": $iris.domain_id,
                "dul:hasComponent": id($iris.experiment),
                "vds:hasOutput": id($iris.domain_output)
            },
            # Output of the domain (of all its experiments: of no scenario)
            {
                "@id": $iris.domain_output,
                "@type": "cliso:EnsembleProjection",
                "rdfs:label": ("output of \($iris.domain_id)" | en),
                "dul:hasComponent": id($iris.experiment_output),
                "vds:dependsOnVariable": $geodetic_variable,
                "vds:isSpecializedAccordingTo": $geodetic_specialization
            },
            # CORDEX-CMIP5 and its output
            {
                "@id": (ns + "mips/cordex-cmip5"),
                "dul:hasComponent": id($iris.domain)
            },
            {
                "@id": (ns + "mips/cordex-cmip5/output"),
                "dul:hasComponent": id($iris.domain_output)
            }
        ) |
        _nodes
    ),
    # The driving CMIP5 simulation (without its outputs, whose product is not
    # known), also when missing from the CMIP5 search results
    (
        select($iris.driving_simulation != null) |
        (.driving_model | cmip5_model_name) as $driving_model_name |
        ({model: .driving_model, experiment, ensemble, models: [$driving_model_name]} | cmip5_simulation_jsonld),
        ({name: $driving_model_name} | cmip5_model_jsonld)
    );

# --- Datasets

# Nodes of a CORDEX-CMIP5 dataset of the ESGF search results, with its
# temporal grid (its time interval rounded to the time frequency, see
# temporal_grid in esgf.jq), its simulation (cordex_simulation_jsonld) and its
# regional models (cordex_model_jsonld).
#
# Input: the ESGF metadata of the dataset, with the keys (lists of one value
# but rcm_name and institute, see the CORDEX search results,
# data/cordex-<n>.json):
# - master_id: the id of the dataset (for its IRI and label);
# - product, domain, experiment, ensemble, rcm_name (the regional models),
#   rcm_version, time_frequency;
# - statistical_model (optional): the rule of statistical_downscaling_models
#   (mapping/data-issues.json) if the model is a statistical downscaling model
#   (see datasets.jq);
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
    temporal_grid as $time |
    ($time | temporal_iris) as $time_iris |
    (.rcm_name[0]) as $rcm_name |
    (.domain[0] | cordex_grid_iri($grids; $rcm_name)) as $grid |
    (
        # Dataset
        {
            "@id": $dataset,
            "@type": projection_types("cliso:SingleProjection"; $refers_to_scenario),
            "rdfs:label": .master_id,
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
                driving_model: .driving_model[0],
                experiment: .experiment[0],
                ensemble: .ensemble[0],
                rcm_name: .rcm_name[0],
                rcm_version: .rcm_version[0],
                product: .product[0],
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
                "@type": "vds:TemporalRegion",
                "vds:hasStartDateTime": (.start | typed("xsd:dateTime")),
                "vds:hasEndDateTime": (.end | typed("xsd:dateTime")),
                "rdfs:label": ("Time interval \(.start) - \(.end)" | en),
                "rdfs:comment": ("Time interval starting at date time \(.start) and ending at date time \(.end)." | en)
            },
            (
                select($time_iris.variable != null) |
                {
                    "@id": $time_iris.variable,
                    "@type": "vds:DimensionalSpace",
                    "vds:basedOnDimensionalSpace": [
                        id(ns + "dimensions/time/reference-frames/gregorian"),
                        id($time_iris.quantization)
                    ],
                    "vds:adoptsQuantization": id($time_iris.quantization),
                    "vds:hasExactBoundingRegion": id($time_iris.region)
                },
                {
                    "@id": $time_iris.quantization,
                    "@type": "vds:\(.dimensional_space_type)",
                    "vds:basedOnDimensionalSpace": id(ns + "dimensions/time"),
                    "vds:hasResolutionValue": (.step | typed("xsd:duration")),
                    "vds:hasPeriodValue": (.period | typed("xsd:duration")),
                    "vds:hasInPeriodResolutionValue": (.in_period_step | typed("xsd:duration")),
                    "vds:hasOffsetValue": (.offset | typed("xsd:duration"))
                }
            )
        )
    ) |
    _nodes;
