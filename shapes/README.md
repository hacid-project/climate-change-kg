# SHACL shapes of the climate services KG

The shapes in this directory state what the consolidated KG is expected to look like: which properties the resources
of each kind have, how many, and what they point to. They are checked by the workflow (`snakemake --cores 4 validate`,
`workflow/rules/validate.smk`) on the KG after the consolidation.

## Running the validation

```bash
snakemake --cores 4 validate
```

The Jena command-line tools (`shacl`, `arq`, `riot`, `tdb2.tdbquery`) must be on the `PATH`, as for the consolidation.
The steps are:

1. `validate_shapes`: all the `shapes/*.ttl` are merged in `kg/validation/shapes.ttl` (which also checks their
   syntax);
2. `validate_data`: the data graph is extracted from the TDB2 dataset (`queries/data.rq`) as the union of the named
   graphs, without the graph of the metadata of the KG (validated on its own, `metadata/shapes.ttl`). A shape sees a
   resource with what every source says about it, together with the ontologies: `sh:class` and `sh:targetClass`
   follow the `rdfs:subClassOf` of the ontologies, so no inference is needed;
3. `validate_shacl`: `shacl validate` writes the validation report, `kg/validation/report.ttl` (about 7 minutes and
   10 GB of memory for the 5.7 million triples of the KG);
4. `validate_summary`: the report is summarised by severity, shape and message (`queries/summary.rq`), with the number
   of results and one focus node as example, in `kg/validation/summary.tsv` (to read) and `summary.json` (SPARQL
   results, for jq);
5. `validate_check`: the rule fails, listing them, if there are results of the severities of `config/config.yaml`
   (`validate.fail_on`, by default `Violation`).

The report and its summary are written whatever the results: the consolidation (`snakemake consolidate`) does not
depend on the check, only on the summary, whose numbers go in the metadata of the KG (`metadata/quality.jq`). To make
the validation a gate of the export, build the two targets together (`snakemake --cores 4 validate consolidate`).

To look at the results of a shape in the report:

```bash
arq --data kg/validation/report.ttl \
    'PREFIX sh: <http://www.w3.org/ns/shacl#>
     SELECT ?focusNode ?value ?message WHERE {
       ?result sh:sourceShape <https://w3id.org/climate-change-kg/shapes/Variable-unitRequired> ;
               sh:focusNode ?focusNode .
       OPTIONAL { ?result sh:value ?value }
       OPTIONAL { ?result sh:resultMessage ?message }
     }'
```

## Severities

| Severity | Meaning | Example |
| --- | --- | --- |
| `sh:Violation` | The KG contradicts its model: a wrong mapping, a dangling reference, a term that no ontology declares. It should be fixed (in the mapping, the source data or the ontology) | an untyped resource, a dataset with two variables |
| `sh:Warning` | The KG is incomplete or inconsistent in a way that the sources may explain. It should be reviewed, and either fixed or accepted | a model without maintainer, an experiment without simulations |
| `sh:Info` | A convention that is not followed uniformly. It is reported once per class or property, with the number of cases, not once per resource | the instances of a class with labels with and without a language tag |

## Shapes

Each node shape has a label and a description (`rdfs:label`, `rdfs:comment`), and each of its property shapes an IRI
(`shape:<Node shape>-<aspect>`) and a message, so that the results of the report can be traced to the constraint
(`sh:sourceShape`) and grouped by it. The namespace of the shapes is `https://w3id.org/climate-change-kg/shapes/`.

| File | Node shapes | What they check |
| --- | --- | --- |
| `generic.ttl` | `Resource`, `Class`, `Property` | Every resource of the KG is typed, and its labels are without language or in English; every class and property used is declared by an ontology loaded in the KG |
| | `PropertyDatatype` | The literals of a datatype property have the datatype of its `rdfs:range` (one result per property). The domains and ranges of the object properties are not checked: the published KG is served with RDFS inference, which gives their types to the subjects and objects |
| | `LabelLanguage` | The labels of the instances of a class are all without language (identifiers, standard names) or all in English (text); one result per class with both, expected where a class has both kinds of label |
| `variables.ttl` | `Variable` | The variables of the catalogues (CF, MIP, local variables, indices): label, unit of measure, collection, links to other variables |
| | `VariableDependence`, `VariableDimensions` | A variable is either dependent (`vds:DependentVariable`) or independent (`vds:IndependentVariable`, as the CF variables); a dependent one states the variables it depends on (`vds:dependsOnVariable`) (warning) |
| | `DependentVariable` | The datasets, and whatever depends on a variable (`vds:dependsOnVariable`), are typed `vds:DependentVariable` (or a subclass), and are not independent |
| | `VariableDeterminism` | A variable, CF variables included, is either deterministic (`vds:DeterministicVariable`) or random (`vds:RandomVariable`) |
| | `MeasuredVariable` | A variable has a unit of measure, but for the CF variables (the standard names of categories and identifiers have no canonical unit) |
| | `MIPVariable`, `Anomaly`, `DistributionRepresentation` | Acronym and CF variable of a MIP variable; variable and baseline of an anomaly; variable of a distribution representation |
| | `MIPVariable-cfDimension` | The unit of a MIP variable has the physical dimension of the canonical unit of the CF variable it specializes (warning; each one found is traced to the CMOR tables or to the mapping, see `data-sources/cmor-tables/DECISIONS.md`) |
| | `Derivation` | No variable is derived from itself |
| | `UnitOfMeasure`, `Collection`, `Membership` | One label and one UCUM code per unit (a warning for a unit string not in `data-sources/units`), at most one physical dimension; labels and components of the collections; what has members is a collection |
| `spacetime.ttl` | `TemporalRegion`, `TemporalRegion-interval`, `TemporalInterval`, `GeodeticRegion`, `GeodeticPoint` | Temporal regions are temporal intervals (warning), each with one duration (`xsd:duration`) and either a start and an end (`xsd:dateTime`, start before end) or neither; geometries as WKT, with closed polygons |
| | `DimensionalSpace` | A dimensional space has values on itself (`vds:hasValuesOn`) |
| | `DimensionalSpaceContinuity`, `DimensionalSpaceBoundedness` | A dimensional space is either continuous (`vds:Continuum`) or discrete (`vds:DiscreteDimensionalSpace`), and either bounded (`vds:BoundedDimensionalSpace`) or unbounded (`vds:UnboundedDimensionalSpace`) |
| | `Grid`, `Quantization`, `PeriodicBinning`, `VariableSpecialization` | What a grid is based on, its bounding region and quantizations (at most four: of the space, in degrees and in metres, and of each axis); resolutions (exact or approximate amounts) and periods; region and dimension of a specialization |
| | `TimeBinning`, `WindowLength` | A regular binning of time has both a resolution and a window length (`vds:hasWindowLengthValue`), or neither (a periodic one on a single window); only a regular binning has a window length |
| | `Amount` | An amount (e.g. a resolution in metres) has exactly one number and is measured in exactly one unit of measure (`vds:isMeasuredIn`) |
| `datasets.ttl` | `Dataset`, `Projection` | Components, variables, grids and specializations of a dataset; no unattached dataset; label, scenario and global warming level of a projection |
| | `Dataset-singleTemporalGrid`, `Dataset-singleGeodeticGrid` | A dataset depends on at most one temporal and one geodetic grid |
| | `VariableDataset`, `EnsembleProjection`, `ScenarioBasedProjection`, `ScenarioReference`, `GlobalWarmingLevelBasedProjection`, `DistributionDataset` | A dataset of a variable has a grid; an ensemble has components; a projection is scenario based if and only if it refers to a scenario (so not the historical ones), and likewise for a global warming level; a probabilistic dataset has the representation of its variable |
| | `EsgfDataset`, `EsgfStatus`, `DataSource`, `DataService`, `EsgfAvailability` | A dataset with copies on ESGF has one version and one status; a copy (`vds:DataSource`) is of one dataset, with one role (original or replica), status and data service, at most one size and URL; a data service (data node) has one label, is part of at most one data service, and has at most one availability |
| `simulations.ttl` | `DataGeneratingProcess`, `ScenarioConsistency` | Label, inputs, outputs and components of any process; a process and its output, components and driving simulation agree on the scenario |
| | `ProcessInput` | A process that consumes data (`vds:DataConsumingProcess`: transformations, downscalings) has an input, or its components have (warning) |
| | `ProcessOutput`, `EnsembleComponents` | A process has an output and an ensemble has components, but for the experiments known only from a controlled vocabulary (the CMIP5 experiments without datasets in the sources) |
| | `SingleSimulation`, `EnsembleSimulation`, `ClimateSimulation`, `GlobalClimateSimulation`, `DynamicalDownscaling`, `DownscalingRun`, `StatisticalDownscaling`, `ProjectionTransformation` | The model of each kind of simulation, its components and the kind of its outputs; the driving simulation of a downscaling; no climate model for a statistical downscaling; inputs and output of a transformation |
| | `ClimateModel`, `Organization`, `EmissionScenario`, `GlobalWarmingLevel` | Labels, maintainers, codes, values |
| `keys.ttl` | `ComposedIri`, `Series` | The IRIs composed from keys (`data-sources/keys`): the kind, the keys in their order with unreserved or percent-encoded values, the output, the series and their parts, the rescaled outputs; one notation, the IRI after the namespace. A series (a component of an output that is not an output) is a specialization of exactly one variable |
| `vocabularies.ttl` | `HazardType`, `Operation`, `InformationRole`, `Method`, `Concept`, `ConceptScheme`, `Classification`, `IndexAggregation` | The controlled vocabularies: labels, descriptions, indicators, roles, schemes, the time aggregations of the indices |

The shapes use SHACL Core, SPARQL-based constraints (`sh:sparql`, SHACL-SPARQL) where a check compares several
resources or is reported in aggregate, and SPARQL-based targets (`sh:SPARQLTarget`, SHACL Advanced Features) where the
focus nodes are not the instances of a class or the subjects of a property (e.g. the variables that are neither datasets
nor dimensional spaces, which in the data ontology are variables too). Both are supported by Jena; another validator
needs SHACL-SPARQL and SHACL-AF targets.

## Writing a shape

- A shape describes the KG as it should be, not as it is: when the validation reports a result, either the KG or the
  shape is wrong, and the decision (with its reason) belongs in the `DECISIONS.md` of the source or in the description
  of the shape.
- Target a class (`sh:targetClass`, with its subclasses) or the subjects or objects of a property; use a SPARQL-based
  target only when neither identifies the focus nodes.
- Give each property shape an IRI and a `sh:message`, and choose its severity as above. A constraint with thousands of
  expected results is better written as a SPARQL-based constraint grouping them (see `shape:LabelLanguage`).
- A constraint that needs a required value and a constraint on the values present are better kept apart (e.g.
  `shape:Variable-valuesOn`, a violation if the values are on more than one space or not on a dimensional space, and
  `shape:Variable-unitRequired`, a warning if none of them is a unit of measure), so that each has its severity.
