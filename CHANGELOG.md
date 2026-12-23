# Changelog

The changes of each release of the Climate Change Knowledge Graph and of its workflow. Write the changes in the section
**Unreleased** as they are made: the release (`snakemake --cores 4 release --config version=X.Y.Z`) moves them to the
section of the new version, and quotes them in the release notes, in the GitHub release and on Zenodo. Versions follow
[semantic versioning](https://semver.org/) on what queries rely on (IRIs, named graphs, SHACL shapes): see the README.

## Unreleased

## 4.5.0 - 2026-12-23

### Knowledge graph

- **Explicit types of the variables**: every variable is explicitly (or by a subclass) dependent or independent, and
  deterministic or random, as given by the mappings of the sources. In release 4.4.0:
  - 778,436 of the 844,002 variables with dependences (`vds:dependsOnVariable`) were `vds:DependentVariable`s only by the
    domain of the property, an inference that the endpoint does not serve: 776,772 datasets and 1,664 MIP and local
    variables, now typed. The 65,373 distribution representations are dependent by their classes
    (`vds:QuantileFunction`, `vds:ProbabilityDensityFunction`, `vds:Sample`), and it is not repeated on them.
  - 396 datasets grouping others (the outputs of ensembles, of experiments and of the projects, and rescaled ones) state
    no dependence: they are now `vds:DependentVariable`s too, as their components.
  - The 5,095 CF standard names were neither: they are now `vds:IndependentVariable`s, being quantities on no given
    dimensions.
  - The 193 indices (79 Climdex, 114 MOHC) and the 4 parameters of the Climdex indices were neither deterministic nor
    random: they are now `vds:DeterministicVariable`s, as the other variables.
- **Shapes** (`shapes/variables.ttl`): `shape:VariableDependence` asks for the type `vds:DependentVariable` and no longer
  exempts the CF variables; the new `shape:DependentVariable` checks the type on the datasets and on whatever depends on
  a variable, and the new `shape:VariableDeterminism` that a variable is either deterministic or random. In
  `shape:Variable`, what may be in no scheme or collection is what another variable depends on (the parameters of the
  indices), not any independent variable, which now include the CF variables.
- **Dimensional spaces on themselves and durations, from the mappings**: that a dimensional space has values on itself
  (`vds:hasValuesOn`) and the duration of the temporal intervals with a start and an end (`vds:hasDurationValue`) are now
  given by the mappings, no longer by the consolidation updates `hasSelf-inference.ru` and
  `temporalIntervalDuration.ru`, removed: a mapping has all they need (`doc/pipeline.md`, "What belongs in the updates").
  The durations are computed by the new module `data-sources/units/mapping/durations.jq`. The spaces and intervals of
  the time coverage of the simulations, made by `consolidation/simTimeCoverage-local.ru`, have both from it (up to
  release 4.4.0 its new grids had no values on themselves, as it ran after the inference). The new
  `shape:DimensionalSpace` (`shapes/spacetime.ttl`) checks the first.
- **Continuous or discrete, bounded or unbounded**: every dimensional space is explicitly (or by a subclass) either
  `vds:Continuum` or `vds:DiscreteDimensionalSpace`, and either `vds:BoundedDimensionalSpace` or
  `vds:UnboundedDimensionalSpace`, as given by the mappings. In release 4.4.0 none of the 5,029 spaces had the second
  type, and 4,041 (3,907 grids and the 134 units of measure) had not the first. Now:
  - the grids with a bounding region, and the categorical spaces (area types, regions, the regional splits of UKCP18),
    are `vds:FiniteDimensionalSpace`s, i.e. discrete and bounded;
  - the units of measure, the physical dimensions, time, space and most vertical coordinates are unbounded continua;
  - the geodetic dimension, its axes and reference frames, and the solar zenith angle, are bounded continua;
  - the quantizations of the geodetic dimension and of its axes are bounded, those of time unbounded, but for the
    months and seasons of the year on a single period (`quantizations/regular-periodic/P1Y/P1M`), a finite number of
    bins.

  The new `shape:DimensionalSpaceContinuity` and `shape:DimensionalSpaceBoundedness` (`shapes/spacetime.ttl`) check them.
  `shape:VariableDependence` now also reports a variable both dependent and independent, as a violation; that a dependent
  variable states what it depends on is checked by the new `shape:VariableDimensions` (warning).
- **Finite temporal grids of the UKCP18 series**: a series depends on the temporal grid of its frequency on the interval
  that its files span (`.../regions/<start>-<end>/quantized/<grid>`), or, at a global warming level, on that of its
  files. The 18 temporal grids with no interval that the series shared (`.../gregorian/quantized/<grid>`,
  `dimensions/time/quantized/<grid>`) are no longer in the KG: the frequency of a series is given by the quantization of
  its grid (`vds:adoptsQuantization`). See `data-sources/ukcp18/DECISIONS.md`.
- **Resolution and window length of the temporal grids**: every binning of time now states, besides its resolution (the
  distance between the starts of its bins), its window length (`vds:hasWindowLengthValue`, VDS 2.5.0: the length of the
  span whose values each bin has), equal to it but for:
  - the UKCP18 climatologies of 20 and 30 years, one every 10 years (their periods overlap): resolution `P10Y`, window
    length `P20Y` or `P30Y`, which was given as resolution (`quantizations/regular-periodic/P10Y/window/P20Y/P1Y/P1M`,
    was `.../regular-periodic/P20Y/P1Y/P1M`). The 5,454 ones of `land-prob` with dates were on the grids of the plain
    series (`regular/P1M`, `regular/P3M`, `regular/P1Y`);
  - the winter North Atlantic Oscillation index of UKCP18 (`naodjf`), 3 months of each year (`regular/P1Y/window/P3M`,
    was `regular/P1Y`).

  The climatologies on a single period (UKCP18 `land-prob` at a global warming level, CMIP5 `monClim`) have neither:
  their period is the interval of the grid. See `data-sources/ukcp18/DECISIONS.md`, "Time". The new
  `shape:TimeBinning` and `shape:WindowLength` (`shapes/spacetime.ttl`) check it.
- **Instantaneous values**: the CMIP5 and CORDEX-CMIP5 datasets shorter than a day whose values are instantaneous are on
  a `vds:RegularPointSampling` (`quantizations/points/PT6H`), no longer on a binning (`regular/PT6H`), as defined in the
  tables of the variables of each project and, for some regional models, as read in their files: 566 CMIP5 datasets
  and 14,928 CORDEX-CMIP5 ones. The grid adopts a `vds:Quantization` that states only the resolution (`steps/PT3H`) for
  the datasets with both means and instantaneous values (455 of CMIP5: a dataset has a single temporal grid), and where
  it is not known (5 of CMIP5 and 61 of CORDEX-CMIP5). See `data-sources/cmip5/DECISIONS.md` and
  `data-sources/cordex-cmip5/DECISIONS.md`, "Means and instantaneous values".
- **CMIP5 monthly climatologies** (15 datasets, `monClim`): the period and the resolution in it were swapped, and the
  class was that of a periodic binning with one bin in each period. The quantization of the months of the year is now a
  `vds:RegularPeriodicBinning` with period (`vds:hasPeriodValue`) `P1Y` and in-period resolution
  (`vds:hasInPeriodResolutionValue`) `P1M` (`.../quantizations/regular-periodic/P1Y/P1M`, was `.../periodic/P1M/P1Y`).
  Their interval is that of the climatology, 1986-2005, no longer the nominal year of the ESGF metadata.
- **Time coverage of the simulations** (`consolidation/simTimeCoverage-local.ru`): the temporal grid of the output of a
  simulation adopts the quantization with the finest resolution among those of its datasets, as described by their
  mapping, rather than a regular binning made by the update; if at that resolution there are quantizations of different
  types (means and instantaneous values), a generic `vds:Quantization` with it (`steps/PT3H`).
- **Inputs of the downscalings**: the input (`vds:hasInput`) of a downscaling (CORDEX-CMIP5, UKCP18 regional and local)
  is the output of the simulation it downscales; it was linked only to the simulation (`cliso:isDownscalingOf`). The new
  `shape:ProcessInput` (warning, `shapes/simulations.ttl`) asks that every process that consumes data
  (`vds:DataConsumingProcess`) has an input, or is composed of processes that have one: 15 have none, the 10 of the
  CORDEX `evaluation` experiments (driven by a reanalysis) and the 5 UKCP18 probabilistic projections by scenario. That
  the processes have an output was already checked (`shape:ProcessOutput`).
- **One grid of each kind for each dataset** (`shapes/datasets.ttl`): the new `shape:Dataset-singleTemporalGrid` and
  `shape:Dataset-singleGeodeticGrid` check that a dataset depends on at most one temporal and one geodetic grid.
- **VDS 2.5.0** (`config/config.yaml`, pinned at the tag `v2.5.0`, released on 2026-12-22 and cited by its DOI,
  [10.5281/zenodo.25546242](https://doi.org/10.5281/zenodo.25546242)): it adds `vds:UnboundedDimensionalSpace` and
  states these dichotomies as disjoint unions; it extends the binnings to bins that overlap or leave gaps, and adds
  `vds:hasWindowLength` and `vds:hasWindowLengthValue`.
- **Ontology quality of VDS 2.5.0** (`website/ontology-quality.md`): the structural metrics, computed as before (OWL API
  3.4.3), of VDS 2.5.0 (52 classes, 95 object and 13 datatype properties, 1,154 axioms, 472 logical, 4 of them disjoint
  unions) and of its alignment module (unchanged); the responses of OOPS! on both
  (`website/assets/ontology-quality/oops-vds.xml` and `oops-vds-alignments.xml`, 2026-12-22): on the terms of VDS, the
  same pitfalls as 2.4.0, with `vds:hasWindowLengthValue` among the datatype properties with no range (P11, deliberate).
  The service now loads DUL 4.4 (published on 2026-12-21; the KG loads 3.34), on which it reports a critical pitfall
  (P05, `dul:isEntityIncludedIn`), not on terms the modules use.
- **Eleven more CORDEX-CMIP5 grids read on the data files** (2026-12-21): the 67 groups not read were tried again;
  their data nodes give the same answers (ICTP now serves CMIP6 only), and none has a replica on another node. Copies
  outside ESGF were read: NCAR's archive of the NA-CORDEX runs (NSF NCAR GDEX, dataset d316009; on the grids of the
  files of ESGF, the same on the four groups read in both places) for 10 groups of `NAM-22` and `NAM-44`, and the
  archive of CEDA (the same files as its ESGF node) for `EUR-11` MOHC HadREM3-GA7-05, on the grid of `EUR-11`. 81 of
  the 137 groups read, 56 not. New grids (`data-sources/cordex-domains/mapping/rcm-grids.json`, 28): WRF on `NAM-22`
  and `NAM-44` (Lambert conformal conic, 25 and 50 km), RegCM4 on `NAM-44` (oblique Mercator, 50 km), REMO2015 on
  `NAM-22` (305 × 255 points on the rotated coordinates of the domain), and the grids below.
- **A grid for each institute where the institutes of a regional model disagree** (decision of M. Ceriani,
  2026-12-21): CRCM5 of OURANOS and of UQAM on `NAM-22` are on two grids (340 × 300 and 340 × 320 points), RegCM4 of
  ISU and of NCAR on `NAM-22` on two Mercator grids. Each institute has a grid of its own,
  `cordex/grids/<domain>/<rcm_name>/<institute>` (`NAM-22/CRCM5/OURANOS`, `NAM-22/CRCM5/UQAM`, `NAM-22/RegCM4/ISU`,
  `NAM-22/RegCM4/NCAR`), and its simulations and datasets refer to it (`integrate_cordex.py`, `domains.jq`,
  `cordex_grid_iri`); the other grids keep their IRIs. The grid of OURANOS was `cordex/grids/NAM-22/CRCM5` since
  4.0.0: its IRIs stay described, with `owl:deprecated true` and `dcterms:isReplacedBy` the new ones, to be dropped
  in the next major release. `data-sources/cordex-domains/DECISIONS.md`, `doc/conventions.md`.

## 4.4.0 - 2026-12-18

### Knowledge graph

- **VDS 2.4.0, CliSO 3.1.1, DnS Workflows 1.1.0, SKOS and PROV-O** (`config/config.yaml`, `graph_names.csv`): the named graphs of the ontologies
  are those of the new versions. VDS 2.3.0 adds a separate module of alignments and leaves the axioms of `vds.owl` as
  they were; 2.3.1 (prepared, not released: its changes are in 2.4.0) made that module import SKOS; 2.4.0 is described below (temporal intervals, alignment module,
  now loaded), and its alignment module no longer imports SKOS: it declares the SKOS mapping properties it uses as
  annotation properties, as is established practice for mappings between ontologies (SSSOM, OBO). In the KG, which
  loads SKOS, they are object properties: the ontologies of the KG are checked with each property declared both ways
  read as an object property (in OWL 2 DL and consistent, HermiT). The alignment module also imports PROV-O, in place
  of declaring its terms: PROV-O is a new named graph, `http://www.w3.org/ns/prov-o`, copied from the repository of
  VDS (in Turtle, converted to RDF/XML by `workflow/rules/ontologies.smk`). PROV-O declares `prov:wasRevisionOf` and
  `prov:specializationOf` as both annotation and object properties: the checks read them as object properties. With
  PROV-O, the KG has its disjointness of activities and entities (data-generating and data-consuming processes are
  activities, datasets are entities): on the public endpoint (queried on 2026-12-17), no node is both. With RDFS inference,
  the PROV terms of the metadata graph get the domains, ranges and super-properties PROV-O gives them. The headers of the three
  ontologies give their DOIs (`bibo:doi`, the DOI of all versions, declared as an annotation property, as is common
  practice, and read by the checks as the datatype property BIBO defines); the bridges of VDS and CliSO for the old IRIs (not loaded by the KG) link again each old term to its new one
  with `dcterms:isReplacedBy`. CliSO 3.1.0 adds 36 terms (requests and risk assessments, observational datasets, bias correction)
  and removes none; 3.1.1 drops its two SKOS mappings to SOSA (`skos:closeMatch` of observational datasets to
  `sosa:ObservationCollection`, `skos:relatedMatch` of observational data productions to `sosa:Observation`, which
  3.1.0 declared as annotation properties), so that, besides DUL and VDS, it states no alignment, and declares and
  imports no SKOS term. `ontologies/vocabularies-dul.ttl` (1.5) imports SKOS, and declares its terms with the kinds
  SKOS gives them. SKOS is a new named graph, `http://www.w3.org/2004/02/skos/core`: the subset of SKOS that the W3C
  publishes for OWL DL, copied from the repository of VDS, as DUL is (the full schema is not in OWL 2 DL; the subset also
  leaves out the sub-properties of `rdfs:label` and `skos:note`, so that the endpoint keeps the alternative labels
  apart from the labels, and the definitions apart from the notes). With RDFS inference, the resources linked by
  `skos:exactMatch` and `skos:closeMatch` (units of measure, physical dimensions, CF standard names, organisations,
  methods, and the external resources they are linked to) are SKOS concepts, and the links of `skos:exactMatch` also
  of `skos:closeMatch`; no concept scheme is linked so, which SKOS makes disjoint from concepts. DUL is unchanged.
  The ontologies of the KG with the hazard types and methods are in OWL 2 DL and consistent (OWL API 3.4.3, HermiT).
  The three ontologies state the provenance of their terms and of themselves with `dcterms:replaces` (the terms and
  ontologies of the HACID network they replace), in place of `prov:wasDerivedFrom` and `prov:wasRevisionOf`, which
  PROV-O defines as object properties and they used as annotation properties (DnS Workflows 1.1.0 also fixes two typos
  and adds an alignment module with P-Plan, which the KG does not load):
  in the KG, `prov:wasDerivedFrom` is now used only by the metadata graph, between resources, as PROV-O defines it.
  CliSO 3.1.1 also drops the DCAT keywords and theme of its header, which it declared as annotation properties (DCAT 3
  defines a datatype and an object property, the theme a concept).
  The three are pinned at their release tags (`v2.4.0`, `v3.1.1`, `v1.1.0`, released on 2026-12-17) and cited by their
  DOIs, [10.5281/zenodo.25320681](https://doi.org/10.5281/zenodo.25320681),
  [10.5281/zenodo.25322062](https://doi.org/10.5281/zenodo.25322062) and
  [10.5281/zenodo.25353416](https://doi.org/10.5281/zenodo.25353416).
- **Definitions of the hazard types and methods** (`data-sources/mohc-cvs/mapping/hazards.jq`,
  `data-sources/mohc-cvs/mapping/methods.jq`): the definitions in the curated files were not in the JSON-LD contexts of
  the mappings and were dropped, so that the hazard types and methods had no `skos:definition`, unlike the indices.
  They now have one: 40 of the 41 hazard types (all but `Flooding`) and 59 of the 60 methods (all but the
  new `Statistical analysis`, below). The sources of the
  definitions are `dcterms:source`, to the URLs they give (43 for the 40 hazard types, 70 for 56 methods; the rest of
  the text of the references of the methods is not mapped), and the aliases of the hazard types `skos:altLabel` (4
  hazard types). `data-sources/mohc-cvs/DECISIONS.md`, "Definitions".
- **The notes of the experts on the hazard types and methods, and a level of statistical analysis** (decisions of
  M. Ceriani, 2026-12-14; `data-sources/mohc-cvs/mapping/hazards.jq`, `data-sources/mohc-cvs/mapping/methods.jq`, and
  the curated files in `data-sources/mohc-cvs/data/`): the other keys that were dropped are now mapped, except
  `OverarchingType` (of `Flash flooding`, not needed). The notes on the hazard types are `skos:note` (12; two reworded,
  which referred to the order of the spreadsheet), with the works they cite as `dcterms:references`; the note of
  curation of `Flash flooding` is `skos:editorialNote`; `Flash flooding` is `dul:isRelatedToConcept` to the types of
  flooding it can be (fluvial, surface water and coastal). The methods have when they are applied as `skos:scopeNote`
  (15), an example of use as `skos:example` (1), and `skos:closeMatch` to the items of Wikidata of the statistics or fields they are about (10). The nine methods of the category "Statistical analyses" are specializations of a new
  method, `methods:StatisticalAnalysis`, itself a specialization of the root: 61 methods (were 60), the IRIs of the
  others unchanged. The terms are declared in `ontologies/vocabularies-dul.ttl`, and a generic shape checks that the
  notes are in English (`shape:Resource-note`). `data-sources/mohc-cvs/DECISIONS.md`, "Notes, related types, levels
  and links".
- **Temporal intervals** (`shapes/spacetime.ttl`, the mappings of CMIP5, CORDEX-CMIP5 and UKCP18,
  `consolidation/simTimeCoverage.ru`, `consolidation/temporalIntervalDuration.ru`): the intervals with dates are
  `vds:TemporalInterval`s (were `vds:TemporalRegion`s; their IRIs are unchanged), the class of VDS 2.4.0
  for the temporal regions that are intervals. Every temporal interval has its duration (`vds:hasDurationValue`,
  `xsd:duration`), computed from the start and the end by the consolidation for the intervals with dates.
  `shape:TemporalInterval` requires exactly one duration, and either a start and an end (one each, the start before
  the end, as `shape:TemporalRegion` did) or neither; `shape:TemporalRegion` requires a label, and
  `shape:TemporalRegion-interval` warns about a temporal region that is not an interval, `vds:TemporalRegion` not
  being expected to be used directly. VDS 2.4.0 (see above) also adds `vds:hasDurationValue`, makes no commitment on a boundary of an
  interval that is not given (was: unbounded on that side), drops from the comment of `vds:UnitOfMeasure` that a unit
  has no origin (the degree Celsius is a unit), moves the alignment to GeoSPARQL out of `vds.owl` (into the alignment
  module, now loaded: see below) and drops the cyclic case from the comment of `vds:Interval`.
- **Alignment module of VDS loaded** (`config/config.yaml`, `graph_names.csv`, `metadata/kg.ttl`, `website/data-model.md`,
  `workflow/rules/ontologies.smk`, `workflow/scripts/release.py`, `ontologies/vocabularies-dul.ttl`): the module `alignments.owl` of VDS, at the same
  commit as `vds.owl` (`vds_alignments` in the configuration), is a new named graph, `https://w3id.org/vds/alignments`.
  It states the OWL axioms between VDS and other vocabularies where every instance of one term falls under the other:
  geodetic points and regions are `geo:Geometry`s (the axioms that `vds.owl` had up to 2.3.0); `vds:Instant` and
  `vds:TemporalInterval` are equivalent to `time:Instant` and `time:Interval`, and `vds:hasDurationValue` is a
  sub-property of `time:hasXSDDuration`; the processes that generate or use data are `prov:Activity`s, datasets are
  `prov:Entity`s and `dcat:Dataset`s, the copies of datasets (`vds:DataSource`) `dcat:Distribution`s, and
  `vds:hasInput`, `vds:isOutputOf` and `vds:hasOutput` sub-properties of `prov:used`, `prov:wasGeneratedBy` and
  `prov:generated`; a `qb:DataSet` is a `vds:Dataset`, and specializes each measure of its structure (a property
  chain, which the inference of the endpoint does not apply; the KG has no Data Cube data); `vds:UnitOfMeasure` is
  equivalent to `qudt:Unit`. Where no axiom holds, it states SKOS mappings, between classes as individuals:
  `vds:DependentVariable` and `vds:IndependentVariable` `skos:closeMatch` `qb:MeasureProperty` and
  `qb:DimensionProperty`, `vds:Variable` `skos:relatedMatch` `sosa:ObservableProperty`. The terms of these
  vocabularies are declared by the module, not imported. With the inference of the endpoint (which applies
  `owl:equivalentClass` between named classes, as it does for `vds:Region` and `dul:Region`), the datasets are
  `dcat:Dataset`s and `prov:Entity`s, their copies on the data nodes of ESGF `dcat:Distribution`s, the units of
  measure `qudt:Unit`s, the temporal intervals `time:Interval`s, and the geodetic regions and points
  `geo:Geometry`s. The comments of `ontologies/vocabularies-dul.ttl` (1.5) say so (a copy of a dataset was described
  as not a `dcat:Distribution`). The release metadata do not cite the module apart from VDS. The ontologies of the KG
  with the module are in OWL 2 DL and consistent, with no unsatisfiable class (ROBOT 1.9.6: OWL API profile check,
  HermiT; 2026-12-16).
- **UKCP18 datasets at a global warming level** (`data-sources/ukcp18/mapping/ukcp18-time.jq`, `mapping/time.jq`,
  `mapping/datasets.jq`): their time is an interval in time (`dimension:time`), not in the Gregorian calendar, with no
  start and no end, of which only the duration is given: `dimensions/time/regions/P20Y` for the land-prob ones (a
  level in a scenario), with a periodic grid of 12 months or 4 seasons in a year of the 20-year climatology
  (`…/regions/P20Y/quantized/regular-periodic/P20Y/P1Y/P1M`, `P3M`), `dimensions/time/regions/P50Y` for the
  land-derived ones (`gwl2`, `gwl4`), with a monthly grid. Their series' variables are on time too
  (`dimensions/time/quantized/…`). The mobile interval of the land-prob ones (`…/gregorian/mobile-regions/P20Y`, with
  made-up dates) and the intervals of the nominal dates of the land-derived ones are gone, with their specializations
  and the grids on them.
- **Ends of the UKCP18 dates rounded up wrongly** (`data-sources/ukcp18/mapping/time.jq`, `normalize_date`): the end
  is the start of the next step (day, month or year), but
  - an end of year and month in December (e.g. `189912-200512`) gave December 1st of the next year, for January 1st:
    225 datasets of land-gcm on 2 intervals (now ending on 2006-01-01 and 2010-01-01), and the land-derived ones at a
    global warming level, now on `dimensions/time/regions/P50Y`;
  - in a leap year, January had 29 days and February 28 (`days_in_month`): 3,076 datasets of land-cpm on 2
    intervals, 2,976 ending on January 30th, 2080 (now ending on 2080-01-31, was 2080-02-01) and 100 ending on
    February 28th, 2080 (now ending on 2080-02-29, was 2080-03-01).

  The intervals, their specializations and the grids on them take the IRIs of the right dates: the IRIs of the time
  intervals are made of their boundaries, or of their duration, and change with them (`doc/conventions.md`, "IRIs").
  No coverage of a simulation was on the 4 wrong intervals (4.3.0).
- **Comments of the UKCP18 time intervals** (`data-sources/ukcp18/mapping/time.jq`, `interval`): the key of the
  comment was misspelt (`coment`), so it was dropped; the intervals with dates have their comment, as those of CMIP5
  and CORDEX-CMIP5 ("Time interval starting at date time … and ending at date time ….").
- **Sub-annual selection: `vds:PeriodicRegion`** (`data-sources/mohc-cvs/mapping/operations.jq`): the expected type of
  the information of the operation "Define subannual selection" (e.g. the Januaries, or December to March) was
  `vds:AnnuallyRecurringInterval`, a class that no ontology declares (inherited as `data:AnnuallyRecurringInterval`
  from the data module of HACID; noted in 2.0.0). It is now `vds:PeriodicRegion`, the class of VDS for the regions
  made of the parts at the same position in every period of a periodic binning (e.g. all the Januaries).
- **No terms that the ontologies do not declare in the workflow** (`data-sources/climdex/mapping/climdex.jq`,
  `data-sources/cordex-cmip5/mapping/variables.jq`, `consolidation/simTimeCoverage.ru`,
  `consolidation/simTimeCoverage-local.ru`): the references that produced no triple, listed in 2.0.0, are removed:
  the entry of the JSON-LD context of the Climdex indices for `cliso:permitsTemporalResolution`, which no key used,
  and a commented-out typing as `cliso:Index` and `cliso:ParametricIndex`; the fallback to `vds:relatedTo` of the
  CORDEX-CMIP5 variables of a model, used only without a value (the relation to the variable they are a version of
  is now added only when given, and an unknown relation is an error); and commented-out `VALUES` with
  `vds:RollingRegularGrid` and `vds:PeriodicRegularGrid` in the consolidation of the time coverage of the
  simulations. The Climdex indices and the variables are unchanged. All the terms of VDS, CliSO and DnS Workflows
  that the workflow uses are declared by the pinned versions, and none is deprecated.
- **Versions: `dcat:hasVersion` no longer the inverse of `dcterms:isVersionOf`** (`ontologies/vocabularies-dul.ttl`
  1.5, `metadata/provenance.jq`): DCAT 3 makes `dcat:hasVersion` a sub-property of `dcterms:hasVersion` limited to
  revisions, while Dublin Core's versions also include editions and adaptations, and gives `dcat:isVersionOf` as its
  inverse. The module stated `dcat:hasVersion owl:inverseOf dcterms:isVersionOf`, which made every
  `dcterms:isVersionOf` link a `dcat:hasVersion`; it now states the direction that DCAT and Dublin Core give:
  `dcat:hasVersion` ⊑ `dcterms:hasVersion` (declared), the inverse of `dcterms:isVersionOf`. With the inference of the
  endpoint, a link of `dcat:hasVersion` still gives the reverse link of `dcterms:isVersionOf`, and also one of
  `dcterms:hasVersion`. The data already assert both directions, except the metadata of the KG, which linked only the
  current release with `dcat:hasVersion`: the previous release is now linked too.
- **Title of the module of the vocabulary terms** (`ontologies/vocabularies-dul.ttl` 1.5, `metadata/kg.ttl`,
  `website/data-access.md`): its title, label and comment, and the title and description of its graph, name all the
  vocabularies whose terms it declares (SKOS, Dublin Core, DCAT, ADMS and QUDT), not only SKOS and Dublin Core (or
  DCAT and QUDT). Its header comment describes the current state only: the terms grouped by topic, with what the KG
  uses them for, without the versions of the module that introduced them, their dates, the counts of their use at
  those dates, nor the properties they replaced (the history is in git and in the releases).

### Website

- **Ontology quality of VDS 2.4.0, CliSO 3.1.1 and DnS Workflows 1.1.0** (`website/ontology-quality.md`): the structural metrics, computed
  as before (OWL API 3.4.3, on the axioms of each module), of VDS 2.4.0 (51 classes, 12 datatype properties, 1,124
  axioms, 459 logical: `vds:TemporalInterval`, `vds:hasDurationValue`, without the two GeoSPARQL axioms), of CliSO
  3.1.1 (769 axioms, 293 logical, 351 annotation assertions: without its two SKOS mappings to SOSA and the declarations
  of PROV and DCAT terms), DnS Workflows 1.1.0 (the same metrics as 1.0.2) and of the
  alignment module of VDS 2.4.0, now loaded (37 axioms, 16 logical; its 3 SKOS mappings are annotations); the response of OOPS! on VDS 2.4.0
  (`website/assets/ontology-quality/oops-vds.xml`, 2026-12-16; was on 2.2.0): no critical pitfall, the same pitfalls on
  the terms of VDS, with `vds:hasDurationValue` among the datatype properties with no range (P11, deliberate), and
  `geo:Geometry` no longer reported (P04, P08), GeoSPARQL having left `vds.owl`; the response of OOPS! on the
  alignment module of VDS 2.4.0 (`website/assets/ontology-quality/oops-vds-alignments.xml`), whose critical pitfall,
  P31 on the equivalences to `qudt:Unit` and `time:Interval`, is assessed as a false positive; and the response of
  OOPS! on CliSO 3.1.0 (`website/assets/ontology-quality/oops-cliso.xml`, from the repository of CliSO),
  identical on the terms of CliSO. The named graph of SKOS in `website/data-access.md` and `website/data-model.md`.
- **CQ14 says convection-permitting rather than local** (`website/_data/cqs.json`, `website/content.md`; comment of
  F. Fung on the paper, 2026-11-27: "local" is the name of the UKCP18 projections at 2.2 km, not a general term): the
  question and the description of `list-downscaling-chains` speak of convection-permitting simulations, and the
  variables of the query are `?cp_simulation` and `?cp_model` (were `?local_simulation` and `?local_model`). Same
  results.
- **The example queries set their notes apart from their intent** (`website/_data/cqs.json`,
  `website/example-queries.md`, `website/_config.yml`): the `description` of a query states only what it asks for,
  and what helps to read it or its results (how the knowledge graph represents the information, what the query
  relies on) is in a new, optional `notes` key, shown after the query in a grey callout with the title "Notes"
  (`website/_sass/custom/custom.scss` for the background). Nine queries have notes
  (CQ9, CQ11, CQ12, CQ15, CQ18 to CQ20, CQ22, CQ23); the description of `filter-simulations` (CQ11) is now that of
  the query in the paper. The queries themselves are unchanged.
- **Each example query in its own code block**: the queries of CQ19 and CQ23 did not end with a line break, so the
  code block of CQ19 was not closed and took in CQ23 and CQ10. The template puts the end of the block on a line of
  its own, and the two queries end with a line break like the others.

## 4.3.0 - 2026-12-09

### Knowledge graph

- **Two more CORDEX-CMIP5 grids read on the data files** (action 51 of the paper, 2026-12-09): the groups not read
  before were tried again, and `esg-dn1.ru.ac.th` answered for `SEA-22` RU-CORE RegCM4-3 and RegCM4-7, whose files
  are on a Mercator grid with steps of 25 km (253 × 191 points), not on the rotated grid of `SEA-22`. They get grids
  of their own, `cordex/grids/SEA-22/RegCM4-3` and `cordex/grids/SEA-22/RegCM4-7`
  (`data-sources/cordex-domains/mapping/rcm-grids.json`, 21 grids), and their simulations and datasets refer to them,
  as for the 19 grids of 4.0.0. The other 67 groups still do not answer, and none has a copy on another data node.
  `data-sources/cordex-domains/DECISIONS.md`.
- **The grid of the files of a regional model only for the institutes whose files were read** (decision of M.
  Ceriani, 2026-12-09; `cordex_grid_iri` in `data-sources/cordex-cmip5/mapping/cordex-datasets.jq`, `institutes` in
  `rcm-grids.json`): another institute with the same model on the same domain, whose files could not be read, keeps
  the grid of the domain. The simulations of CRCM5 of UQAM on `NAM-22`, on the grid of the files of OURANOS since
  4.0.0, are back on the grid of `NAM-22`; those of RegCM4-7 of ICTP on `SEA-22` stay on it.
- **An output of CORDEX-CMIP5 that pools runs on different grids is on the grid of the domain** (decision of M.
  Ceriani, 2026-12-09; `consolidation/CORDEX-pooled-grids.ru`): it no longer depends on each of the grids of its
  runs, as on several spatial dimensions. 50 outputs: 34 outputs of experiments (on the grids of the domain and of
  its regional models since 4.0.0), the 4 of `SEA-22`, and 12 ensembles of CRCM5 on `NAM-22` and RegCM4-7 on
  `SEA-22` with runs of two institutes. The outputs whose runs are all on the same grid keep it.

### Deployment

- **Transaction timeout of GraphDB**: `deployment/kgserve/compose.keng.yaml` sets
  `-Drdf4j.server.txn.registry.timeout=7200` in `GDB_JAVA_OPTS` of the store, with the heap of 4 GB it had. The load
  of 4.2.0 failed five times on 2026-12-09 at the commit ("transaction with id ... not registered"): GraphDB did not
  answer the pings of the sync during the 27-minute upload of the dump, and dropped the transaction after 60 s
  without a touch. See `deployment/README.md`, "Operations".
- **knowledge-graph-serve `ec3eb9c`** (`KGSERVE_REF` of `deployment/install.sh`): nginx looks up the addresses of
  the store and of the linked data again at most every 10 s, instead of once when it starts. After `install.sh
  kgserve` recreated the store on 2026-12-09, the SPARQL endpoint answered 502 Bad Gateway until `web` was restarted.
  `install.sh kgserve` now restarts `web` when the new version changes the configuration of nginx, which nginx reads
  only when it starts.

## 4.2.0 - 2026-12-08

### Knowledge graph

- **Global projections of UKCP18 on N216** (`data-sources/ukcp18/mapping/spatial-grids.jq`): the datasets of
  `land-gcm global 60km` depend on `ukcp18/grids/N216`, the grid of their files (checked on 2026-12-08, below), in
  place of `ukcp18/grids/WGS84/60km`, which stays described, with `owl:deprecated true` and `dcterms:isReplacedBy`
  N216. Decision of M. Ceriani (2026-12-08), `data-sources/grids/DECISIONS.md`.
- **Regions of the OSGB grids**: each of the 5, 12, 25 and 60 km grids of UKCP18 is approximately bounded by the
  rectangle of longitudes and latitudes of its points (e.g. `-13.14,48.78:4.45,60.96` for 60 km), not by the area of
  use of OSGB36, which they exceed (the sea around the UK); four new `vds:GeodeticRegion`s. OSGB36 keeps its area of
  use. The comment of the 2.2 km grid says that it is stretched at its edges (0.02° inside, up to about 0.036°).
- **Series of the UKCP18 circulation indices without `domain` and `grid`** (`data-sources/ukcp18/mapping/datasets.jq`,
  action 66 of the paper): the 131 series of `land-indices` lose the keys `domain=global;grid=60km` of their IRIs, which
  said that they were on the global 60 km grid while each is one value at each time for a region of its own (checked
  on their files, 2026-12-08). Their IRIs up to 4.1.0 stay as deprecated resources (`owl:deprecated`,
  `dcterms:isReplacedBy` the new series), to be dropped in the next major release. Decision of M. Ceriani
  (2026-12-08), `data-sources/ukcp18/DECISIONS.md`; a fix of the IRIs of 4.0.0, so in a minor release.
- **`dcterms:issued` without range** (`ontologies/vocabularies-dul.ttl` 1.4, action 53 of the paper):
  `rdfs:range xsd:date` is removed, as `xsd:date` is not in the datatype map of OWL 2 (the module was outside OWL 2
  DL, and HermiT refused it). The dates of the editions of the CMOR tables are still `xsd:date`, checked by
  `shape:VocabularyVersion-issued`. Decision of M. Ceriani (2026-12-08), `data-sources/cmor-tables/DECISIONS.md`.
  The module also declares `dcterms:isReplacedBy` (an object property), for the deprecated grid and series above.

### Curation

- **UKCP18 grids checked on the data files** (2026-12-08, `data-sources/grids/check/`: `candidates_ukcp18.py`,
  `check_ukcp18.py`, `read_grids.py` with the axes of UKCP18; a CEDA access token): all the 11 groups agree with the
  stated grids. The remarks led to the changes above (Knowledge graph); the check, rerun on the changed grids
  (`ukcp18-check.json`), agrees.

### Documentation

- **Figures of 4.0.0 corrected**: `publication/releases/v4.0.0.md` and the entry of 4.0.0 in
  `website/_data/releases.json` give 615,849 datasets (7,683 CMIP5), not 720,685 (112,519), which counted the CMIP5
  series as datasets (fixed in `metadata/figures.rq` in 4.1.0). Checked on the dump of 4.0.0 (7,683 CMIP5 datasets).

### Deployment

- **The IRIs as the canonical URLs of the entity pages**: `"canonicalIri": true` in `deployment/kgserve/config.json`
  and knowledge-graph-serve 7900a16 (`KGSERVE_REF`), which has that option: every entity page declares its IRI
  (`https://w3id.org/climate-change-kg/data/...`) as its canonical URL (`<link rel="canonical">`), so that search
  engines index the IRIs rather than the URLs of keng. `deployment/README.md`, "Sitemap": Search Console is not needed.

### Deployment

- **Retries of the sitemap**: `deployment/sitemap/sitemap.py` tries again a query that fails with an error of the
  server, the gateway or the connection, or a slice whose count does not match, after 1 and then 5 minutes; on
  2026-12-08 one query went past the timeout of the gateway of the endpoint (`HTTP 504`) and the sitemap of 4.1.0 was
  not written. The log of the runs is described in `deployment/README.md` ("Sitemap").

## 4.1.0 - 2026-12-08

### Knowledge graph

- **Time of the UKCP18 series**: every
  UKCP18 series depends on the temporal grid of its frequency, with no interval
  (`dimensions/time/reference-frames/gregorian/quantized/<grid>`), as its files do on their interval. The 60 series of
  global means of `land-prob` (`grid=glb`) no longer depend on nothing (warnings of `shape:VariableDataset-dimension`).
- **No spatial grid for the UKCP18 circulation indices**: the series and files of `land-indices`
  (`jetlat`, `jetstr`, `naodjf`, `wtype8`, `wtype30`, one value for the North Atlantic and Europe at each time) no
  longer depend on the global 60 km grid of their metadata; their IRIs keep `grid=60km`
  (`data-sources/ukcp18/DECISIONS.md`).
- **The other axes of the MIP variables**: soil and
  snow levels as the elevation; ocean density levels as the new dimension `dimensions/sea-water-potential-density`;
  the latitudes of the ocean grid (`grid_latitude`) as the latitude; the categorical axes as new discrete dimensions
  (`dimensions/region`, `area-type`, `soil-pool`); the bins of a quantity (cloud optical thickness, radar
  reflectivity, backscattering ratio, particle radii, solar zenith angle, spectral bands, sea ice thickness) as new
  continua (`data-sources/common-spacetime.ttl`). The singleton axes (scalar coordinates) stay out.
- **CMIP5 `OImon` `pr` is `sipr`**: the rainfall onto the sea ice (`rainfall_flux`) was the MIP
  variable `pr` (`precipitation_flux`); now the MIP variable `sipr` ("Rainfall Rate over Sea Ice"), a rename of
  `data-sources/cmor-tables/mapping/mip-mapping.json`. Found by comparing the standard name and the units of sample
  data files with the variables of the KG (`data-sources/grids/check`, `variables-check.json`; 700 CMIP5 and 125
  CORDEX-CMIP5 groups read on 2026-12-07); the other misalignments are in the sources (the CMIP5 tables against the
  later definitions, or files against their tables) and are reported in `data-sources/cmor-tables/DECISIONS.md`.
- **Validation**: 0 violations, 25 warnings, 10 infos (release 4.0.0:
  0, 85, 10); the 60 warnings of `shape:VariableDataset-dimension` are gone, and the new dimensions, the time spaces of
  the UKCP18 series and the `sipr` rename add no result.

### Website

- **Dataset count**: `metadata/figures.rq` counted as CMIP5 datasets also the 104,836 series
  of the outputs (4.0.0: 720,685 datasets, 112,519 CMIP5); it now counts the records of ESGF (`.../data/datasets/`),
  as the paper does: 615,849 datasets, 7,683 CMIP5 on the KG of 4.0.0 (checked 2026-12-07). The release texts of 4.0.0
  (release notes, GitHub release, Zenodo, `website/_data/releases.json`) still give the old count.
- **Sources page**: the rows of the CMIP5 and CORDEX-CMIP5 datasets cite the ESGF metadata harvest (version
  and DOI from the release) in place of the snapshots, with the counts of 4.0.0 (775 CMIP5 simulations in 190
  ensembles by 51 models, 104,836 series; 1,983 dynamical and 82 statistical CORDEX-CMIP5 downscalings); the table of
  the named graphs is generated from the release (`graphs` of `releases.json`, with the triples formatted by
  `release.py`), in place of counts written by hand.
- **Ontology quality page** (`website/ontology-quality.md`): the structural metrics and the OOPS!
  pitfalls of VDS 2.2.0, CliSO 3.0.2 and DnS Workflows 1.0.2, with the full responses of OOPS!
  (`website/assets/ontology-quality/`), at the URL given by the paper (`https://w3id.org/climate-change-kg/ontology-quality`).

### Deployment

- **Sitemap**: `deployment/sitemap/sitemap.py` writes the sitemap of the pages of the entities from the
  endpoint (382,323 URLs on 4.0.0: all the typed entities of the data but the UKCP18 files and some details), renewed
  by a systemd timer after each new release; nginx serves it at `/climate-change-kg/sitemap.xml`, and `robots.txt`
  points to it (`install.sh sitemap`, `install.sh front`; `deployment/README.md`, "Sitemap").

## 4.0.0 - 2026-12-07

### Knowledge graph

- **IRIs, notations and labels composed of keys** (breaking: a major version; `data-sources/keys`, see
  `data-sources/keys/DECISIONS.md`). Decision of M. Ceriani (2026-12-07, on the review of the IRIs and action 33 of the paper). The
  simulations, downscalings, products, experiments and their ensembles have Matrix IRIs, `<kind>;<key>=<value>;...`,
  with the keys in one order for all the projects (close to the CMIP6 DRS), their outputs `<process>/output`: e.g.
  `simulation;project=cmip5;institution=MOHC;source=HadGEM2-ES;experiment=rcp45;variant=r1i1p1` for
  `simulations/cmip5.HadGEM2-ES.rcp45.r1i1p1`, `experiment;project=cmip5;experiment=rcp45` for
  `mips/cmip5/experiments/rcp45`. Their notation is the IRI after the namespace and their label a text in English
  (e.g. "HadGEM2-ES rcp45 r1i1p1 (CMIP5, MOHC)"); the description of a CMIP5 experiment is now its comment. The IRIs
  until 3.0.0 are not kept. The ESGF datasets and the UKCP18 files keep their IRIs.
  - **Institute in the runs**: the CORDEX-CMIP5 runs of the same model by two institutes (8 until now) are distinct
    (4,130 runs).
  - **One output per CMIP5 run**, not per ESGF product (`output1`, `output2`): the product is on the datasets
    (`cliso:productId`).
  - **Series** (action 33): the part of the output of a run or product for one variable, a component of the output
    and a specialization of one variable (`vds:isSpecializationOfVariable`). CMIP5: a series per (run, table,
    variable), `.../output/series;table=Amon;variable=tas` (104,836), part of its datasets (`dul:hasPart`), or
    overlapped by them when split between the products (`dul:overlaps`, 2,416); CORDEX-CMIP5: the ESGF dataset is the
    series; UKCP18: a series per file name without dates (`.../output/series;variable=tas;frequency=day;domain=uk;grid=60km`),
    made of its files. The datasets are no longer components of the outputs (a CMIP5 dataset is a part of the output
    of its run, `dul:isPartOf`, also the 88 records without a variable of the KG, hence without series).
  - **UKCP18 products**: the CEDA collection as key; the rescaled CMIP5 members, the EuroCORDEX members (one product
    per member in place of one dataset or processing per member, frequency and variable, with the treatment of each
    variable on its series), the derived, probabilistic and indices products of the kind `projection`.
  - **Shapes** (`shapes/keys.ttl`): the form of the composed IRIs and their notation, and one variable per series;
    `shape:Dataset` accepts a dataset with series as parts. The CQs that took IRIs as input (models of an experiment,
    datasets of a simulation, downscalings of a simulation) select the entities by their properties, and go from an
    output to its datasets through its series; the consolidation reaches the temporal grids of the CMIP5 datasets
    through the series (`simTimeCoverage.ru`).

- **Grids checked on the data files** (`data-sources/grids/check`, see `data-sources/grids/DECISIONS.md`). Decision of
  M. Ceriani (2026-12-07), lifting that of 2026-12-03: the grids stated by documents are verified on the output files
  (their coordinate axes, read through OPeNDAP from one sample file per group of the pinned ESGF harvest), which also
  integrate them where the documents are silent or wrong. The readings are committed with their dates; the build
  reads only the curated tables.
  - **CMIP5** (`data-sources/cmip5/mapping/model-grids.json`): all 51 models read, so all 775 simulations have the
    resolution of their grid (659 until now). Steps added where AR5 Table 9.A.1 gives only a spectral truncation or
    nothing (bcc-csm1-1, bcc-csm1-1-m, BNU-ESM, CanCM4, CanESM2, CNRM-CM5, CNRM-CM5-2, CSIRO-Mk3L-1-2, EC-EARTH,
    FIO-ESM); the nominal resolutions replaced by the steps of the files (CSIRO-Mk3-6-0, GFDL-CM3, GISS-E2-H-CC,
    GISS-E2-R-CC, MPI-ESM-LR, MPI-ESM-MR, MPI-ESM-P); CESM1-CAM5-1-FV2 corrected (2.5° in longitude); the latitude
    steps of GFDL-CM2p1, GFDL-ESM2G, GFDL-ESM2M and FGOALS-g2 approximate; that of FGOALS-s2 in longitude exact. The
    comment of a grid gives the grid of AR5 and that of the files.
  - **CORDEX-CMIP5 domains not in the domain tables** (`data-sources/cordex-domains/mapping/supplementary-grids.json`):
    `ARC-22`, `SAM-20` and `AUS` have a grid, with its source, so their 361 datasets and outputs have one (the six
    warnings of `shape:VariableDataset-dimension`, fx datasets of CanRCM4 on `ARC-22`, go).
  - **Grids of the files of regional models** (`data-sources/cordex-domains/mapping/rcm-grids.json`): 19 domains and
    regional models whose files are not on the grid of the domain (another pole, other points, or a map projection)
    have their own grid, `cordex/grids/<domain>/<rcm_name>`, to which their simulations and datasets refer. The
    projected grids have a resolution in metres and an approximate bounding region
    (`vds:hasApproximateBoundingRegion`). 69 of the 137 groups of files were not read (their data nodes did not
    answer) and keep the grid of their domain; the grids of UKCP18 are not checked.

- **Units of the MIP variables checked against their CF variables** (`shapes/variables.ttl`,
  `shape:MIPVariable-cfDimension`, a warning): the unit of a MIP variable has the physical dimension of the canonical
  unit of the CF variable it specializes. 8 warnings, MIP variables of past editions of the CMIP6 tables (6.0.15 to
  6.3.27), each traced to the original tables (the unit of the edition, corrected in a later edition for the same
  variable) and none to the mapping (decision of M. Ceriani, 2026-12-07: every misalignment is traced to its origin);
  documented in `data-sources/cmor-tables/DECISIONS.md`.

### Website

- **CQ15 (`list-domain-grids`) gives the unit of each resolution** (`website/_data/cqs.json`): with the grids of the
  regional models on a map projection, a domain has grids with a resolution in metres beside those in degrees (on
  Europe, on a local build of 2026-12-07: 7 rows, with `EUR-44/ALADIN52` and `EUR-44/ALARO-0` at 50,000 m; 5 rows
  before).
- **Competency questions without the artefacts of inference** (`website/_data/cqs.json`), found by running the queries
  on the endpoint with release 3.0.0 (2026-12-05). CQ1 (`list-climate-models`) keeps only the most specific type of a
  model: HadREM3-RA11M was listed twice, as a convection-permitting model and as a local climate model, its
  superclass (109 rows, now 108). CQ17 (`list-methods-of-operation`) keeps only the direct parent of a method:
  `dul:isSpecializedBy` is transitive, so every method was listed again with the root method (31 rows, now 17). The
  KG does not change.

### Deployment

- **knowledge-graph-serve at `8ad2a16`** (`deployment/install.sh`, `KGSERVE_REF`; was `a120c46`): the same code, with
  the MIT licence in its `LICENSE` file (at `a120c46` the file still had the GPL v2, while its `pyproject.toml` said
  MIT). To apply on the server: pull, then `sudo deployment/install.sh kgserve`.

## 3.0.0 - 2026-12-05

To be released as **3.0.0**: the IRIs of the units of measure and of the quantizations of the UKCP18 grids change,
and the variables no longer have `vds:hasUnitOfMeasure` (see "Versions" in the README).

### Knowledge graph

- **VDS 2.2.0** ([10.5281/zenodo.24785293](https://doi.org/10.5281/zenodo.24785293)) in place of 2.0.2, in the graph
  `https://w3id.org/vds` (`config/config.yaml`, `ontologies.vds`; the copy of DUL 3.34 is pinned to the same commit and
  is unchanged). From VDS 2.1.0: `vds:Region` is equivalent to `dul:Region` (it was a sub-class of it), VDS uses it as
  domain and range in place of `dul:Region`, and its label is "Region" again; with inference, every `dul:Region` is
  also a `vds:Region` (in release 2.0.0: 13 geodetic points and 5 amounts more). From VDS 2.2.0: the resolutions,
  periods and offsets of the quantizations have range `dul:Amount`; a unit of measure is a dimensional space
  (`vds:UnitOfMeasure`), adopted by the spaces measured in it (`vds:adoptsUnitOfMeasure`), while a region (e.g. an
  amount) is measured in it (`vds:isMeasuredIn`); `vds:hasUnitOfMeasure` is the parent of both. VDS 2.1.0 alone,
  checked on the dump of release 2.0.0 with the VDS graph replaced, gave the same 54 results of the SHACL shapes.
- **Units of measure: one for each UCUM code**, with their QUDT units and physical dimensions (new source
  `data-sources/units`, `snakemake --cores 4 units`; see its `DECISIONS.md`). The 159 units of release 2.0.0, minted by
  each source from its unit strings (`unitsofmeasure/kg%20m-2%20s-1`, `unitsofmeasure/degC`,
  `unitsofmeasure/degree_C`, `unitsofmeasure/%C2%B0C`, ...), are now 134 canonical units, one for each
  [UCUM](https://ucum.org/) code (`unitsofmeasure/kg.m-2.s-1`, `unitsofmeasure/Cel`), from a table curated in the
  repository (`data-sources/units/mapping/unit-table.json`). Each unit is a `vds:UnitOfMeasure`, labelled by its UCUM
  code, with the code (`qudt:ucumCode`), the unit strings of the sources that denote it (`skos:notation`), the same
  unit of [QUDT](https://qudt.org/) 3.5.4 (`skos:exactMatch`, 120 units) and the physical dimension of the quantities
  it measures (`vds:basedOnDimensionalSpace`), one of 66 new dimensional spaces
  `dimensions/physical/<QUDT dimension vector>`, the same as the dimension vectors of QUDT. The units are described
  once, in the graph `https://w3id.org/climate-change-kg/data`, instead of in the graph of each source that uses them;
  the strings that are not units (e.g. `proportion of time`, `events/year`, `day of year (1 = January 1st)`) are
  mapped to the unit they imply (`1`, `a-1`, `d`), and the degrees Celsius in products and powers to kelvin
  (`°C-days` is `K.d`), as UCUM requires. The climdex unit `°C2` written by hand (`added-units.ttl`) is removed: it is
  `K2`.
- **No `vds:hasUnitOfMeasure` on the variables**: the unit of measure of a variable is the space of its values
  (`vds:hasValuesOn`), which had the same value on all the 7,028 variables with a unit (all the mappings of variables).
  Queries for the unit of a variable use `vds:hasValuesOn` (e.g. `?variable vds:hasValuesOn/qudt:ucumCode ?ucum`; the
  query `list-previous-variables` of the website is updated).
- **The SKOS, Dublin Core and QUDT terms** used by the KG are declared in `ontologies/vocabularies-dul.ttl` (version
  1.1): `skos:exactMatch` (an object property) and `qudt:ucumCode` (a datatype property) are added.
- **No UK-CRI index is derived from itself.** 9 indices of UK-CRI (e.g. Tropical Nights, Very Hot Days, Cold Weather
  Alert) repeat the same variant in the source (two or three `absolute` variants), which were mapped to the same IRI,
  each derived from the previous one: the index was `vds:derivedFromVariable` of itself. The repeated variants are now
  mapped once (`data-sources/mohc-cvs/mapping/indices.jq`): 9 triples less, nothing else changes.
- **The resolutions of the UKCP18 grids in metres have their number and unit.** The 5 amounts
  `.../value/m/{60000,25000,12000,5000,2200}` (resolutions of the OSGB grids and of the 2.2 km grid) get
  `dul:hasDataValue` (`xsd:decimal`) and `vds:isMeasuredIn` (`.../unitsofmeasure/m`), which the mapping wrote but
  its context dropped (`data-sources/ukcp18/mapping/spatial-grids.jq`): 10 triples more.
- **Methods linked to the operations they apply to** (`data-sources/mohc-cvs/mapping/methods.jq`): the
  `ApplicableToOperations` of the methods, built by the mapping but dropped by its JSON-LD context, are now
  `dul:associatedWith` links from the method to the operation (102 links, 58 methods, 15 operations). The operation
  names are turned into IRIs as in `operations.jq`, and two names are fixed in `data/methods.json` (`Apply data
  preprocessingn`; `Uncertainty quantification application`, now `Quantify uncertainty`); see the `DECISIONS.md` of
  the source. CQ17 has a second query, the methods applicable to an operation.
- **Label of the latitude** (`dimensions/geodetic-lat`, `data-sources/common-spacetime.ttl`): "Latitude", it was
  "Latititude".
- **Quantizations of the spatial grids in one form** (new module `data-sources/grids/mapping/quantizations.jq`,
  shared by the mappings of the CORDEX domains and of UKCP18; see `data-sources/grids/DECISIONS.md`). A quantization
  is `dimensions/<geodetic, geodetic-long or geodetic-lat>/quantizations/regular-<angle or distance>/<n>[/approximate]`,
  a `vds:SimpleRegularBinning` with its resolution as an amount with its unit (`value/deg/<n>` or `value/m/<n>`,
  measured in `unitsofmeasure/deg` or `unitsofmeasure/m`), exact (`vds:hasExactResolution`) or approximate
  (`vds:hasApproximateResolution`). The CORDEX grids keep the IRIs of their quantizations, whose resolution was a bare
  `xsd:float` in degrees (`vds:hasResolutionValue`); the UKCP18 quantizations `geodeticgrid/km/<n>` and
  `ukcp18/grids/rotated-WGS84/2.2km/discretization` are now `.../regular-distance/<metres>`, approximate for the
  N216, global 60 km and 2.2 km grids (N216 was stated as an exact 60 km grid). A grid with different steps on its
  axes adopts an approximate quantization of the space and one of each axis, on `dimensions/geodetic-long` and
  `dimensions/geodetic-lat` (N216: 0.8333° × 0.5556°, approximate). **Every grid has a resolution in metres:** a quantization in
  degrees comes with an approximate one in metres, the length of the step along a great circle of the mean radius of
  the Earth, rounded to three significant figures (EUR-11: `.../regular-angle/0.11` and
  `.../regular-distance/12200/approximate`). CQ15 queries the new resolutions (same results on the dump of release
  2.0.0 with the new grids). **CQ11 filters on metres** (less than 20 km), on the grid of the output or of its
  datasets, and on `tas` or a linear transformation of it: on the dump of release 2.0.0 with the new grids, the same
  30 simulations with RCP4.5; with RCP8.5, the 73 CORDEX simulations and 32 of UKCP18 (16 regional, on the 12 km and
  EUR-11 grids; 16 local, on the 2.2 km grid or rescaled to 5 km), none of which it returned before.
- **Resolutions of the CMIP5 simulation grids** (`data-sources/cmip5/mapping/model-grids.json`, used by
  `cmip5_simulation_jsonld`; see `data-sources/cmip5/DECISIONS.md`): the grids of the CMIP5 simulations
  (`simulations/<id>/geodetic-grid`), which had no resolution, adopt the quantizations of the atmospheric grid of
  their model, curated from IPCC AR5 WG1 Table 9.A.1 (its entry quoted in the comment of the grid). 38 of the 44
  models; on the snapshot, 564 of the 641 grids. Without quantization: the models given only by a spectral
  truncation (bcc-csm1-1, CanCM4, CanESM2, CNRM-CM5, CNRM-CM5-2) and CSIRO-Mk3L-1-2, not in the table. The rules
  loading `cmip5-datasets.jq` (CMIP5, CMIP5 vocabularies, CORDEX-CMIP5, UKCP18) have `data-sources/grids/mapping` in
  their library path.
- **Dependencies of the variables** (`vds:dependsOnVariable`): every variable other than a dataset is now dependent
  or independent, but for the CF standard names (quantities, not variables on given dimensions). Up to release 2.0.0,
  5,380 variables were neither: 5,095 CF variables, 160 local variables of UKCP18, 11 of CORDEX-CMIP5, and 114 MOHC
  indices typed `vds:DependentVariable` without dependencies.
  - MIP variables (`data-sources/cmor-tables/mapping/variables-jsonld.jq`, `_dimension_map`): also the latitude of
    the zonal means (`dimensions/geodetic-lat`), the stations (`site`, `location`: `dimensions/geodetic`), the altitude
    levels and the ocean half levels (`alt16`, `alt40`, `olevhalf`: `dimensions/elevation`), and the pressure levels
    (`plevs`, `plev3` ... `plev39`) on the new dimension **`dimensions/air-pressure`**
    (`data-sources/common-spacetime.ttl`): 120 of the 1,323 MIP variables gain dimensions (93 the air pressure, 40
    the latitude, 8 the elevation), none lose any. The latitude is dropped where the variable also depends on the
    whole geodetic dimension. Singleton, categorical, soil and density axes are still not mapped.
  - CORDEX-CMIP5 (`data-sources/cordex-cmip5/mapping/variables.jq`): the variables of a model have the dimensions of
    the variable they are a version of (10), and the entries of the standard output without dimensions, all
    near-surface fields, are on the grid of the domain (`wsgsmax`).
  - UKCP18 (`data-sources/ukcp18/mapping/ukcp18-variables.jq`, `ukcp-variables.json`): `dimensions/geodetic` and
    `dimensions/time` (155, as their datasets), the time only for the circulation indices (`jetlat`, `jetstr`,
    `naodjf`, `wtype8`, `wtype30`).
  - MOHC indices (`data-sources/mohc-cvs/mapping/indices.jq`; Climate-ADAPT, UK-CRI, Copernicus-CCS, ETCCDI):
    `dimensions/geodetic` and `dimensions/time`, as the Climdex indices (114).
- **Grid of the EuroCORDEX datasets of UKCP18** (`data-sources/ukcp18/mapping/simulations.jq`): the datasets taken
  from CORDEX-CMIP5, and their historical and scenario parts (12,578 datasets in release 2.0.0), had no spatial grid:
  they now depend on `cordex/grids/EUR-11/ds`.
- **Editions of the CMOR tables as concept schemes** (action 16; `data-sources/cmor-tables/DECISIONS.md`, new mappings
  `mapping/editions.jq` and `mapping/edition-members.jq`). All the 30 editions of `config/config.yaml` (CMIP5 5.0,
  CMIP6 6.0.11 to 6.9.33, CMIP6Plus v6.5.0.0 to v6.5.0.4) are now in the KG, each a `skos:ConceptScheme`
  (`.../data/vocabularies/cmor-tables/<era>/<version>`) of the variables it defines (`skos:inScheme`, 38,833 links):
  its entries resolved as the variables of the datasets, current or previous. The editions are versions (DCAT 3:
  `dcat:hasVersion`, `dcterms:isVersionOf`, `dcat:previousVersion`, `dcat:version`, `dcterms:issued`,
  `dcterms:source`) of the CMOR tables (`.../vocabularies/cmor-tables`) and of their era (`.../cmor-tables/cmip6`),
  abstract `dcat:Resource`s whose current version (`dcat:hasCurrentVersion`) is the edition of the MIP variables
  (CMIP6Plus v6.5.0.4) and the latest edition of each era. Where the name of a variable in an edition differs from
  its code (a rename), it has that name as a `skos:notation` typed by the datatype of the edition
  (`.../cmor-tables/<era>/<version>/out-name`, 1,843 names, e.g. `"hus"` for `hus19` in CMIP5 and CMIP6). The
  formula terms and coordinates that the CMIP5 and CMIP6 tables list as variables (30 names) are not members
  (`data/edition-members-excluded.json`). **Breaking:** the collection `.../variables/mip` is removed: the current MIP
  variables are those of the current edition, the previous ones (146) those of earlier editions only.
- **Vocabularies as concept schemes, groupings as collections** (same decision). A vocabulary published by a source is
  a concept scheme, a grouping made by the KG a collection (`dul:Collection`):
  - **CF standard name table**: the CF variables are in the scheme of the version of the table
    (`.../vocabularies/cf-standard-names/95`), the current version of `.../vocabularies/cf-standard-names` (as for the
    CMOR tables); **breaking:** the collection `.../variables/cf` is removed.
  - **Climdex indices**: `.../climdex/indices` is a concept scheme (it was a collection), its indices in it
    (`skos:inScheme`, they were `dul:isMemberOf` it); the Climdex sectors (`.../climdex/sectors`, a `dul:Description`)
    are a concept scheme too, with their sectors in it (besides `dul:defines`).
  - **MOHC index groups** (ETCCDI, Climate-ADAPT, Copernicus-CCS, UK-CRI): the duplicate collections
    `.../<group>/indices`, with the same members as the schemes `.../<group>`, are removed; the MOHC sectors are in
    their scheme (`skos:inScheme`, besides `dul:defines`).
  - **CORDEX domains**: `.../cordex/domains` is a concept scheme (it was a collection), its domains in it.
  - **Standard variables** (`.../variables`, consolidation): the variables of the current versions of the CF standard
    name table and of the CMOR tables, without components (they were the collections of the CF and MIP variables) and
    without the previous MIP variables. **Standard indices** (`.../indices`): the indices of the five schemes, without
    components.
  - Unchanged: the collections of the realms, of the local variables of CMIP5, CORDEX and UKCP18, and of the variables
    of a model; the schemes of the MOHC controlled vocabularies.
  - `ontologies/vocabularies-dul.ttl` 1.2: declares the DCAT and Dublin Core terms of the versions (`dcat:Resource`,
    `dcat:hasVersion`, `dcat:hasCurrentVersion`, `dcat:previousVersion`, `dcat:version`, `dcat:landingPage`,
    `dcterms:isVersionOf`, `dcterms:issued`, `dcterms:source`, `dcterms:type`, and `dcterms:hasPart`/`isPartOf` as
    sub-properties of `dul:hasPart`/`isPartOf`).
- **CF variables linked to the NERC Vocabulary Server** (action 15 of the paper notes): each of the 5,095 CF
  variables is the same as (`skos:exactMatch`) its concept in the collection P07 (CF Standard Names) of the
  [NVS](https://vocab.nerc.ac.uk/collection/P07/current/), joined by the standard name, from a table in the repository
  (`data-sources/cf-standard-names/mapping/nvs-p07.json`, P07 version 95, checked 2026-12-04), regenerated by
  `snakemake cf_standard_names_p07_update`; the version of the table has `rdfs:seeAlso` the collection. See the
  `DECISIONS.md` of the source.
- **CMIP5 and CORDEX-CMIP5 datasets from the ESGF metadata harvest** (actions 14 and 20 of the paper notes; new source
  `data-sources/esgf-harvest`, see its `DECISIONS.md`): the datasets are mapped from the harvest published on Zenodo
  ([10.5281/zenodo.24832104](https://doi.org/10.5281/zenodo.24832104), version 2026-12-04; `config/config.yaml`,
  `esgf_harvest`, in place of `cmip5.snapshot` and `cordex_cmip5.snapshot`), whose first harvests are the snapshots of
  the earlier releases. All the harvests are mapped (their union): every dataset that was the latest version, not
  retracted, in some harvest, one version of each (the one listed at the last harvest, if any), from the record of the
  snapshot when the version is in it (`workflow/scripts/esgf_harvest_records.py`, rules `cmip5_metadata` and
  `cordex_cmip5_metadata`). CMIP5: 7,683 datasets (6,365 in 2.0.0: 28 of them with a newer version, and 1,318 new
  ones, listed only as replicas, of 10 models new to the datasets, among which CCSM4, the CESM1 family, BNU-ESM and
  FIO-ESM; their ids and AR5 grids added to `cmip5-datasets.jq` and `model-grids.json`). CORDEX-CMIP5: 146,212 datasets
  (145,232 in 2.0.0, 980 new; 201 still excluded); the 980 new records have no `rcm_name`, taken from the dataset id.
  **Each dataset has its ESGF version** (`dcat:version`), **its status** at the last harvest (`adms:status`: listed,
  no longer listed, retracted) **and its copies on the data nodes**: a `vds:DataSource` per data node
  (`vds:hasDataSerialization`, `<dataset>/copies/<host>`) with its role (`dcterms:type`, original or replica), status,
  size (`dcat:byteSize`), THREDDS catalogue (`vds:hasURL`) and the service of its data node (`dcat:accessService`), a
  `dcat:DataService` per data node and project with the availability of its files probed at the harvest
  (`adms:status`: serving, partly serving, not serving). CMIP5: 21,301 copies (6,739 originals) on 17 data nodes;
  CORDEX-CMIP5: 146,419 copies on 14 data nodes. The concepts (3 schemes, `data-sources/esgf-harvest/esgf.ttl`) and
  the data nodes (`rdf/data-nodes.jsonld`, from the probes) are in the graph `https://w3id.org/climate-change-kg/data`;
  `ontologies/vocabularies-dul.ttl` (version 1.3) declares `adms:status`, `dcat:DataService`, `dcat:accessService` and
  `dcat:byteSize`. The file records of the harvest are not mapped: about 6.3 million files, 61 to 101 million triples
  (8 to 14 times the KG), evaluated in the `DECISIONS.md` of the source (decision of M. Ceriani, 2026-12-04, for their
  size). The release metadata cite the harvest (`isDerivedFrom`, in place of the two snapshots; `metadata/kg.ttl`,
  `workflow/scripts/release.py`).
- **Linear transformations without wrong closures** (action 17 of the paper's further actions):
  `vds:isLinearTransformationOf` (and its subproperty `vds:isEquivalentTo`) is symmetric and transitive, and the
  endpoint infers its closure (about 6,600 statements: each such variable a linear transformation of itself, and
  about 20 links between variables that are linear transformations of the same one). Two sources gave links whose
  closure is wrong, now fixed. MOHC: the UK-CRI River Flood indices with return periods of 2, 5 and 10 years were
  each `vds:isEquivalentTo` the Climate-ADAPT River Flood, so that they were linear transformations of each other;
  identities given by several indices of a group with different definitions to the same index are now mapped as
  `dul:isRelatedToConcept` (`data-sources/mohc-cvs`, 3 links; Frost Days and Road Accident Risk, with the same
  definition, stay equivalent to Climdex `FD`). CMOR tables: the CMIP5 `Amon` climatologies of `ch4`, `co2`, `n2o`
  and `tro3` (dimension `time2`) were the same previous variable as the time series of the same `out_name`, linked to
  both the current time series and climatology (e.g. `mip/ch4` and `mip/ch4Clim`), which so became linear
  transformations of each other; they are now previous variables of their own, `mip/cmip5/ch4Clim` (and `co2Clim`,
  `n2oClim`, `tro3Clim`), each linked to its climatology (`previous_id` in `mapping/mip-mapping.json`; 4 variables
  more, with one link each in place of two). The closures of the other transitive properties were checked the same
  way: the parts (`dul:hasPart`, about 0.92 million inferred from 0.58 million stated, as intended),
  `dul:isSpecializedBy` (221 inferred) and `dul:follows` (21). Described in `website/data-model.md` ("Inference").
- **Organisations linked to ROR** (action 18 of the paper's further actions; new source `data-sources/organizations`,
  `snakemake --cores 4 organizations`; see its `DECISIONS.md`): 86 of the 89 organisations (`organizations/<id>`) are
  linked to the [Research Organization Registry](https://ror.org/), from a table curated with the ROR API v2 (checked
  2026-12-04, `data/ror.json`). `skos:exactMatch` for the same organisation (51 links; not `owl:sameAs`, an alias for
  the consolidation); `dul:associatedWith` for a unit with no ROR record of its own (to its parent, e.g. MOHC to the Met
  Office) and for a collaboration (to each of its members with a record, e.g. MIROC, NSF-DOE-NCAR, the CLMcom
  institutes), 50 links; 86 ROR records, 4 of them inactive (the organisation at the time of the data). Not linked:
  CLMcom, NCC and NICAM, with no ROR record. The publisher, CNR-ISTC, is linked in the metadata of the KG
  (`metadata/kg.ttl`). In the graph `https://w3id.org/climate-change-kg/data`: 101 triples.
- **Competency questions**: CQ19 ("List previous MIP variables") finds the previous variables as those not in the
  current edition, instead of by the pattern of their IRI; the queries of the CF and MIP variables, of the Climdex
  indices and of the indices of a hazard or equivalent ones use the schemes; new CQ23, the editions of a MIP variable
  and its name in each. `metadata/figures.rq` counts the variables in the schemes and collections, and the indices by
  scheme: the figures are those of release 2.0.0 (6,854 variables, 169 indices in 5 catalogues). Checked on a local
  build (2026-12-04) with the inference of the endpoint reproduced (sub-classes, sub-properties, inverse properties):
  every query returns as many rows as on release 2.0.0, except `list-mip-variables` (15, was 16: the previous
  variable `mip/cmip5/tasAdjust` was a member of `variables/mip` and is not in the current edition); the new
  `list-variable-editions` returns the 30 editions of `mip:hus19`. With the datasets of the ESGF metadata harvest (see
  above), checked the same way: CQ1 (models) 108 rows (102), CQ2 (experiments) 580 (573), CQ3 (models of an
  experiment) 43 (39), the others as before (CQ19, which reads the graph of the CMOR tables, 19 rows on the store with
  its named graphs).

### Validation

- **New shapes:** `shape:Derivation` (`shapes/variables.ttl`), no variable derived from itself (SHACL-SPARQL); and
  `shape:Amount` (`shapes/spacetime.ttl`), an amount has exactly one number and one unit of measure (now
  `vds:isMeasuredIn` a `vds:UnitOfMeasure`, see below). Checked on the dump of release 2.0.0 (with VDS 2.1.0): as it is, they give 19 violations (9
  self-derivations, 5 amounts without number, 5 without unit); with the two fixes above applied to it, 0 violations,
  43 warnings and 11 infos, the same 54 results as release 2.0.0.
- **Shapes of the units of measure** (`shapes/variables.ttl`, `shapes/spacetime.ttl`): `shape:Variable-unit` now
  requires that a variable has no `vds:hasUnitOfMeasure`; `shape:Variable-valuesOn`, at most one space of the values,
  a `vds:DimensionalSpace` (it required it to be the unit); `shape:Variable-unitRequired` (warning), the values on a
  `vds:UnitOfMeasure`; `shape:UnitOfMeasure`, one label and one UCUM code (`shape:UnitOfMeasure-ucum`, a warning for a
  unit string that is not in the table of `data-sources/units`) and at most one physical dimension
  (`shape:UnitOfMeasure-dimension`); `shape:Amount-unit`, `vds:isMeasuredIn` a `vds:UnitOfMeasure`. Checked on the
  dump of release 2.0.0 with all the changes above applied to it (VDS 2.2.0, the fixes, the units: 7,028
  `vds:hasUnitOfMeasure` removed, 4,971 references to units remapped, the units of `data-sources/units` added): the
  same 54 results (0 violations, 43 warnings, 11 infos), and on a test graph the expected results of the new
  constraints. With HermiT (VDS 2.2.0, CliSO 3.0.2, DnS Workflows 1.0.2, DUL and `vocabularies-dul.ttl` 1.1): the
  data are consistent, and its 314 predicate signatures and all its characteristic sets satisfiable.
- **Quantizations** (`shapes/spacetime.ttl`): `shape:Quantization` accepts an exact or approximate resolution
  (`shape:Quantization-exactResolution`, `shape:Quantization-approximateResolution`: at most one, a `dul:Amount`), and
  a grid adopts at most three quantizations (`shape:Grid-quantization`, it was one). The new CORDEX and UKCP18 grids,
  with the ontologies, the dimensions and their units, give no result.
- **New shape `shape:VariableDependence`** (`shapes/variables.ttl`, warning): a variable of a catalogue (not a dataset,
  not a dimensional space, not a CF variable) depends on some variable or is a `vds:IndependentVariable`. On the new
  mappings of the MIP, CORDEX-CMIP5 and UKCP18 variables and of the MOHC indices (with VDS, DUL and the dimensions):
  no result; on the dump of release 2.0.0 it would give 285 warnings (the UKCP18, CORDEX-CMIP5 and MOHC variables
  above).
- **Concept schemes and versions** (`shapes/vocabularies.ttl`, `shapes/variables.ttl`, `shapes/generic.ttl`): new
  `shape:VersionedVocabulary` (a `dcat:Resource` with a label, versions that are concept schemes and versions of it,
  exactly one current version, among them and the previous version of none), `shape:VocabularyVersion` (one
  `dcat:version`, one `dcterms:issued` date, at most one previous version, of the same vocabulary, a source) and
  `shape:CurrentMIPVariables` (the current MIP variables, by their IRI, are exactly the members of the current edition);
  `shape:Resource-notation` accepts a code typed by the datatype of a concept scheme; `shape:MIPVariable` targets the
  variables of the editions, with exactly one untyped code; `shape:Variable` accepts a variable in a scheme instead of
  a collection; the CF variables are told by their scheme. New `shape:CFVariable` (warning): a CF variable is the
  same as exactly one concept of the collection P07 of the NERC Vocabulary Server.
- **Copies on ESGF** (`shapes/datasets.ttl`): new `shape:EsgfDataset` (a dataset with copies has one version, digits,
  and one status of the ESGF statuses; its copies are data sources), `shape:DataSource` (a copy of exactly one
  dataset, with one role, one status, one service, at most one size and one URL), `shape:DataService` (one label, part
  of at most one data service, at most one availability), and `shape:EsgfStatus` and `shape:EsgfAvailability` (the
  concepts of the two schemes): 5 node shapes and 14 property shapes.
- **Checked on a local build** (2026-12-04, with the changes above): 0 violations, 21 warnings and 10 infos (43 and 11
  in release 2.0.0); the new shapes give none. `DataGeneratingProcess-outputRequired` gives 2 warnings, 24 before: 22
  CMIP5 simulations driving CORDEX-CMIP5 downscalings had no dataset in the snapshot and have some in the harvest. The
  info of `LabelLanguage` on `dul:Description` is gone: the Climdex sectors, its only instance labelled in English, are
  a concept scheme. 64 node shapes and 135 property shapes (52 and 107 in 2.0.0). The KG has 7,238,249 triples
  (5,709,724 before the ESGF harvest), 2,820 simulations, 96 models and 615,849 datasets (2,693, 91 and 613,551 in
  2.0.0).

## 2.0.0 - 2026-12-03

To be released as **2.0.0**: the IRIs of the ontology terms change (see "Versions" in the README).

### Knowledge graph

- **The ontologies are decoupled from the HACID project.** The KG no longer uses the HACID ontologies of
  `hacid-project/knowledge-graph` (top-level, data, CCSO), but:
  - **VDS: Variables and Dimensional Spaces** (`https://w3id.org/vds`, prefix `vds:`, version 2.0.2,
    [hacid-project/vds](https://github.com/hacid-project/vds)), formerly the HACID data module (`data:`);
  - **CliSO: Climate Services Ontology** (`https://w3id.org/cliso`, prefix `cliso:`, version 3.0.2,
    [hacid-project/cliso](https://github.com/hacid-project/cliso)), formerly CCSO (`ccso:`), renamed because
    `https://w3id.org/ccso/` and the prefix `ccso:` belong to an unrelated ontology;
  - **DnS Workflows** (`https://w3id.org/dnswf`, prefix `dnswf:`, version 1.0.2,
    [hacid-project/dnswf](https://github.com/hacid-project/dnswf)), the workflow pattern of the HACID top-level;
  - **DOLCE+DnS Ultralite 3.34** (DUL, `http://www.ontologydesignpatterns.org/ont/dul/DUL.owl`, prefix `dul:`),
    on which the three are based, in place of the HACID top-level, whose terms used by the KG replicated DUL terms.

  Each is loaded in the named graph of its IRI (`graph_names.csv`), in place of the graphs
  `https://w3id.org/hacid/onto/{top-level,data,ccso}`, from its repository at the commit of `config/config.yaml`
  (`ontologies.<name>`).
- **The SKOS and Dublin Core terms used by the KG are declared and aligned to DUL** by a new module of the workflow,
  `ontologies/vocabularies-dul.ttl` (`https://w3id.org/climate-change-kg/onto/vocabularies-dul`, loaded in the named
  graph of its IRI): `skos:ConceptScheme` is a `dul:Description` and `skos:inScheme` a sub-property of
  `dul:isConceptUsedIn`; `skos:altLabel` and `skos:definition` are declared as annotation properties (and `dcterms:title`), `skos:notation`
  and `dcterms:identifier` as datatype properties (they hold strings: DUL has no lexical terms). Only the terms of
  the KG are covered, and SKOS and Dublin Core are not imported (they are not OWL 2 DL). On the endpoint, the members
  of the schemes are therefore also linked to them by `dul:isConceptUsedIn` (they were by `top:associatedWith`). The
  website publishes the modules of `ontologies/` at `onto/<name>.ttl` (`website/collect-shapes.sh`), where
  `https://w3id.org/climate-change-kg/onto/<name>` will redirect (a w3id.org pull request). CliSO declares no SKOS
  or Dublin Core term (pinned at `1ccf207`).
- **The IRIs of the terms change** in all the data, the shapes and the queries: `data:` becomes `vds:` and `ccso:`
  becomes `cliso:` with the same local names; the `top:` terms become the DUL terms they replicated (e.g.
  `top:hasComponent` becomes `dul:hasComponent`, `top:Organization` becomes `dul:Organization`), and the others:
  `top:altLabel`, `top:definition`, `top:ConceptScheme` and `top:inScheme` become the SKOS terms
  (`skos:altLabel`, ...); `top:acronym` becomes `skos:notation` (the codes of variables, indices,
  institutions, experiments and scenarios in their vocabularies); `top:componentIdentifier` becomes
  `dcterms:identifier` on the simulations (their ensemble members, identifiers within the ensemble), and is dropped
  from the 102 CMIP5 experiments, where it repeated their code (`skos:notation`); the shapes on these values are
  renamed (`shape:Resource-notation`, `shape:Organization-notation`, `shape:EmissionScenario-notation`,
  `shape:MIPVariable-notation`, were `...-acronym`); `top:hasUnitOfMeasure` and `top:Interval` (with its
  boundaries) become `vds:` terms; `top:Operation`, `top:InformationRole` and `top:hasExpectedType` become
  `dnswf:` terms. The full table is `legacy/renamed-terms.tsv` in each ontology repository.
- **`data-sources/people.ttl` is dropped**, with its 6 triples in the graph of the common entities: it typed two of
  the creators of the KG (`top:Person`) and gave their names (`rdfs:label`, `top:name`). The creators are described
  only in the metadata of the KG (graph `https://w3id.org/climate-change-kg/data/kg`), as before: all nine as
  `foaf:Person` with `foaf:name` and their ORCID; the two no longer have an `rdfs:label` there, as the other seven.
- **The old IRIs keep resolving**: `https://w3id.org/hacid/onto/data` and `.../ccso` serve bridges that declare each
  old term deprecated and equivalent to its new term, and the HACID top-level stays published with its alignment to
  DUL. The bridges are not loaded in the KG.
- Some terms were never declared by the ontologies, and are still not declared (unchanged, with the new prefixes):
  in the KG, `vds:AnnuallyRecurringInterval` (2 occurrences in release 1.2.1: an expected type of the MOHC operations,
  `data-sources/mohc-cvs/mapping/operations.jq`); in the workflow only, with no triple in release 1.2.1,
  `vds:relatedTo` (`data-sources/cordex-cmip5/mapping/variables.jq`), `cliso:permitsTemporalResolution`
  (`data-sources/climdex/mapping/climdex.jq`), `vds:PeriodicRegularGrid` and `vds:RollingRegularGrid`
  (`consolidation/simTimeCoverage*.ru`).
- The example queries for the HACID decision support system (`example-queries/for-presentation/`,
  `example-queries/tasks-for-app.rq`), which use the HACID judgement module and terms that are not in the
  ontologies, keep the HACID IRIs: they are not queries on the KG.
- The VoID descriptions of the ontology graphs are `<https://w3id.org/vds#graph>`, `<https://w3id.org/cliso#graph>`,
  `<https://w3id.org/dnswf#graph>` and `<http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#graph>`, as for every
  named graph (`<graph>#graph`), and the provenance has a source for each ontology (`sources/ontologies/<name>`).

### Workflow

- `config/config.yaml`: `ontologies` gives, for each ontology, its repository, commit and path in the repository
  (it was one repository and commit for all); `workflow/rules/ontologies.smk`, `metadata/provenance.jq`,
  `workflow/scripts/release.py` and the release templates follow. The release metadata cite each ontology repository
  (`requires`).
- The ontology graphs have 3,720 triples in the KG (`website/sources.md`; it was 3,197): 3,844 in the files, 28 of
  them the module `vocabularies-dul`, less the 124 axioms that make `dul:associatedWith` the parent of most properties,
  and symmetric and transitive, removed by `consolidation/limitAssociatedWith.ru` to keep the closure of the endpoint
  small (VDS 43, CliSO 8, DnS Workflows 12, DUL 61). Checked by a build of this branch (3,718) and by replaying the load
  and the updates on the ontology graphs alone with Jena 6.2.0 (3,720 with the fix below).
- `consolidation/unify-labels.ru` keeps or deletes only English or untagged labels. A label in another language could
  be taken as the common one (its comparison with an English label is an error, which passes the test), so the
  update deleted both English labels of `dul:Classification` and kept the Italian one. The data have only English and
  untagged labels: no change for them.

## 1.2.1 - 2026-11-27

### Knowledge graph

- The ontologies are taken at the commit `48d5aaf` of `hacid-project/knowledge-graph` (was `bfb0310`), which changes
  only the metadata of their headers, not their axioms: creators by ORCID (top-level: A. G. Nuzzolese, A. Russo,
  M. Ceriani; data and CCSO: M. Ceriani, A. G. Nuzzolese, in CCSO in place of the IRIs of the old namespace), licence
  CC BY 4.0 in all, version 1.0 of top-level and data (`owl:versionIRI`, `owl:versionInfo`), `owl:versionInfo` 2.1 of
  CCSO, `dcterms:created` and `dcterms:modified`, and the declarations of the Dublin Core terms they use.
- The expected types of the information roles whose values are ranges of literals (a period as two dates, a range of
  numbers or durations; 7 roles, e.g. `ops:ChooseBaselinePeriod/associated-data`) are well-formed OWL class
  expressions: the intersection of their two restrictions is typed `owl:Class`, as the other class expressions, and
  `owl:cardinality` is an `xsd:nonNegativeInteger`, as the RDF mapping of OWL 2 requires (it was an `xsd:integer`).
  Their meaning is unchanged: the class of the datatype restrictions on the datatype of the values, with one list of
  facets (`data-sources/mohc-cvs/mapping/operations.jq`).

### Deployment

- The endpoint loads only the dump `kg.nq.gz` of a release, not `void.ttl` too (`excludeFiles` in
  `deployment/kgserve/config.json`): the description of the KG was in the endpoint twice, also as the graph
  `https://doi.org/10.5281/zenodo.24305088#void.ttl` (2,371 triples for release 1.2.0), a copy of the graph
  `https://w3id.org/climate-change-kg/data/kg` of the dump.

## 1.2.0 - 2026-11-26

### Knowledge graph

- The CORDEX-CMIP5 runs of the two statistical downscaling models, `BOM-SDM` (Bureau of Meteorology, domain `AUS`,
  66 runs, 199 datasets) and `DeepESD-EE` (University of Cantabria, domain `EUR-44i`, 16 runs, 32 datasets), are
  statistical downscalings (`ccso:StatisticalDownscaling`; a run is a `ccso:SingleProjectionProduction`, its
  ensembles `ccso:EnsembleProjectionProduction`s), no longer dynamical downscalings, which are climate simulations
  (`ccso:DynamicalDownscaling`, `ccso:SingleSimulation`, `ccso:EnsembleSimulation`). A run is still linked to the CMIP5
  simulation it downscales (`ccso:isDownscalingOf`). Its model is a participant (`top:hasParticipant`) instead of
  `ccso:usesModel`, which is for climate models, and the two models are a `top:Description` with a comment and a
  reference (`rdfs:seeAlso`), no longer a `ccso:RegionalClimateModel`. The experiments of the domain `AUS` are
  statistical downscalings too; those of `EUR-44i` (historical and rcp85), with runs of both kinds, are a
  `ccso:Downscaling` and a `ccso:EnsembleProjectionProduction`, no longer a `ccso:ClimateModelIntercomparisonExperiment`
  and a `ccso:DynamicalDownscaling` (`consolidation/CORDEX-statistical-experiments.ru`). The CORDEX-CMIP5 graph has
  1,959 dynamical and 82 statistical downscaling runs (2,041 dynamical before). Queries for the climate simulations or
  for `ccso:usesModel` no longer return them; queries for `ccso:Downscaling` or `ccso:isDownscalingOf` still do. See
  `data-sources/cordex-cmip5/DECISIONS.md`. The key figures count 82 simulations fewer, and the two models no longer
  among the climate models; the Sources page of the website gives the downscalings of each kind.
- The runs of `DeepESD-EE` (the statistical downscalings with a CORDEX grid) are described (`rdfs:comment`) as
  statistical downscalings by their statistical model, no longer as RCM simulations
  (`consolidation/CORDEX-comment-generation.ru`). The outputs of the statistical downscalings keep the temporal
  coverage of their datasets, as those of the simulations (`consolidation/simTimeCoverage-local.ru`; for `BOM-SDM`,
  whose datasets have time intervals).

### Shapes

- `shape:StatisticalDownscaling`: a statistical downscaling uses no climate model (`ccso:usesModel`).
  `shape:DownscalingRun` also checks the runs of the statistical downscalings (they downscale a simulation), and
  `shape:ProjectionTransformation` leaves out all the downscalings, whose runs are linked to what they downscale by
  `ccso:isDownscalingOf`.

## 1.1.1 - 2026-11-25

### Knowledge graph

- The KG, as a dataset, is `https://w3id.org/climate-change-kg`, the root of the namespace of the project (as for an
  ontology), no longer `https://w3id.org/climate-change-kg/data/kg`, which named both the KG and the graph of its
  metadata. That graph keeps its name, now the IRI of the description of the KG (`void:DatasetDescription`, with
  `foaf:primaryTopic` the KG), under which the resources of the description keep their IRIs (distribution, releases,
  builds, partitions, quality measurements). The statistics, the creators, the provenance and the quality measurements
  are those of the root, and a release is also its current version (`dcat:hasCurrentVersion`). The KG no longer has
  its website as `foaf:homepage`, an inverse functional property (the website stays its `dcat:landingPage`). Queries
  on the metadata that use `<https://w3id.org/climate-change-kg/data/kg>` as the dataset are to use the root; the
  named graphs are unchanged. The redirect of the root to the description for RDF clients is still to be submitted to
  w3id.org (`publication/w3id/README.md`).

### Workflow

- The number of climate indices of the key figures (`metadata/figures.rq`) no longer counts the anomalies of an index
  (the 24 of Climate-ADAPT, members of its catalogue): 169 indices in 5 catalogues, as on the Sources page of the
  website, instead of 193. The 79 Climdex indices are the 63 of Climdex, the 15 specialisations of its heatwave indices
  by computation method (which Climdex does not count) and ETR; the 90 curated ones are those of ETCCDI, Climate-ADAPT,
  C3S and UK-CRI. The website shows 169 for releases 1.0.0 and 1.1.0
  (`website/_data/releases.json`). The notes of release 1.1.0 say 193, with a correction note; its GitHub release
  says 193.
- `doc/conventions.md` no longer reports the warning on the English alternative labels, gone since `top:altLabel` has
  the range `rdfs:Literal` (release 1.1.0).

## 1.1.0 - 2026-11-25

### Knowledge graph

- The ontologies are at commit `bfb0310` of hacid-project/knowledge-graph (CCSO 2.1), consistent with DOLCE+DnS
  Ultralite and with the KG: the global warming levels are descriptions (`top:Description`, no longer
  `top:Parameter`), linked to projections and productions by `ccso:refersToGlobalWarmingLevel` under
  `top:isDescribedBy` (no longer `top:isClassifiedBy`); `top:altLabel` allows language tags (range `rdfs:Literal`).
- The metadata of the KG (`void.ttl`) lists its nine creators (from `metadata/record.yaml`, shared with the record on
  Zenodo), describes the release as a version of the KG with its DOI and the previous release (DCAT 3), points to the
  repository under its current name (`hacid-project/climate-change-kg`), and to the SHACL shapes at
  `https://w3id.org/climate-change-kg/shapes`.

### Workflow

- `snakemake --cores 4` builds the whole KG, validated, with its metadata (target `build`), and
  `snakemake --cores 4 release --config version=X.Y.Z` releases it on GitHub and Zenodo.
- The key figures of the KG (models, simulations, datasets, variables, indices, ...) are computed by a query
  (`metadata/figures.rq`), and the website reads them, with the other facts of the releases, from
  `website/_data/releases.json`.
- The Zenodo snapshots of the CMIP5, CORDEX-CMIP5 and UKCP18 metadata are given in `config/config.yaml`.
- The documentation website is in `website/`; the query of CQ19 no longer lists current MIP variables as previous ones.

## 1.0.0 - 2026-11-15

The first release in the namespace `https://w3id.org/climate-change-kg/` (see `publication/releases/v1.0.0.md`), with
the files of version 15 of the earlier record on Figshare.
