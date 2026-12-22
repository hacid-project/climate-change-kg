# CMOR tables: decisions on issues and conflicting versions

Decisions taken in mapping the variable definitions of the CMOR tables to the
KG, with the place where each one is applied.

## Conflicting versions of the variables

The editions of the CMOR tables (CMIP5, CMIP6, CMIP6Plus) define variables
with the same name differently (other units, sign, quantity, dimensions), and
the same variable with different names. The interpretation is documented in
detail in `mapping/mip-mapping.md`:

- the KG has one **MIP variable** per `out_name` of the current edition (the
  last release of mip-cmor-tables, CMIP6Plus);
- a variable of a previous edition that is not the same as the MIP variable
  with its name keeps a separate identity as a **previous variable**,
  `.../variables/mip/<era>/<version>/<out_name>` (`keep`, `sign_change`,
  `unit_change` in `mapping/mip-mapping.json`), linked to the variables that
  follow it by `vds:hasOppositeValueOf` (sign change) or
  `vds:isLinearTransformationOf` (unit change; the factor and offset are not
  represented). Since release 3.0.0, entries of the same `out_name` that are
  different variables are different previous variables: the CMIP5 `Amon`
  climatologies `.../cmip5/ch4Clim`, `co2Clim`, `n2oClim` and `tro3Clim` (named
  after their table entries; `previous_id` in `mapping/mip-mapping.md`), which
  were mapped with the time series of the same `out_name`, so that, through the
  symmetric and transitive `vds:isLinearTransformationOf`, the current time
  series and climatology (e.g. `.../mip/ch4` and `.../mip/ch4Clim`) were linear
  transformations of each other;
- the renames of the eras identify variables with different names
  (`rename`);
- the variables of the datasets of all the sources are resolved with these
  rules (`mapping/mip-variables.jq`).

The evolution of the definitions across all the editions is analysed in
`analysis/` (see its README).

## Editions

- All the editions in `config/config.yaml` (`cmor_tables.editions`) are
  retrieved and mapped as versions of the CMOR tables (below); the variables
  are mapped from the current edition and from those of the previous
  variables only (`mapping/mip-editions.jq`). Until release 2.0.0 only these
  editions were retrieved, and the others only by the analysis.
- The editions are identified as `<era>/<version>` (e.g. `cmip6/6.0.19`), also
  in the paths and IRIs, not by the repositories of the tables.
- The legacy plain-text CMOR 2 tables of CMIP5 are converted to JSON
  (`mapping/cmor2-tables.jq`).

## Editions as versions of a vocabulary (since release 3.0.0)

Decided on 2026-12-04 (plan and options in the notes of the paper,
`notes/vocabulary-structure/README.md` of CCKG-NatureScientificData).

- **Each edition is a concept scheme** of the variables it defines
  (`skos:inScheme`): `.../data/vocabularies/cmor-tables/<era>/<version>`
  (`mapping/editions.jq`). The variables stay shared between editions (one
  IRI per variable, as before); the previous variables are in the editions
  that define them with their old meaning.
- **Versions: DCAT 3** (W3C Recommendation, 22 August 2024), whose versioning
  terms are sub-properties of the Dublin Core and PROV ones
  (`dcat:hasVersion` of `dcterms:hasVersion`, `dcat:previousVersion` of
  `prov:wasRevisionOf`) and add the current version, which Dublin Core and
  PROV lack (checked on https://www.w3.org/ns/dcat3.ttl, 2026-12-04). The KG
  uses the same terms for its own releases (`metadata/provenance.jq`). XKOS
  was considered: less adopted, without a current version, and its additions
  (correspondences between versions) are not needed.
  - The CMOR tables (`.../vocabularies/cmor-tables`) and each era
    (`.../cmor-tables/cmip6`) are abstract resources (`dcat:Resource`, with
    `dcterms:type skos:ConceptScheme`, as DCAT suggests for resources that are
    not datasets), with their editions as versions (`dcat:hasVersion`, and
    `dcterms:isVersionOf` back) and one current version
    (`dcat:hasCurrentVersion`): for the CMOR tables, the edition of the
    current era of `config/cmor-tables-eras.json` (the edition of the MIP
    variables, CMIP6Plus v6.5.0.4); for an era, its version in that file or,
    if none (CMIP6), its latest edition by date (6.9.33). The eras are parts of
    the CMOR tables (`dcterms:hasPart`).
  - Each edition has its version (`dcat:version`), the date of its commit
    (`dcterms:issued`), the tree of its commit (`dcterms:source`) and the
    previous edition of its era (`dcat:previousVersion`): the latest edition
    of the era that its commit descends from, as in the analysis (the same
    30 predecessors as `analysis/summary.json`). No link across eras: whether
    CMIP6Plus derives from CMIP6 6.9.33 is not verified, and "latest" does not
    need it.
  - **No range for `dcterms:issued`** (Decision of M. Ceriani (2026-12-08),
    action 53 of the paper): `ontologies/vocabularies-dul.ttl` (1.4) no longer
    declares `dcterms:issued rdfs:range xsd:date` (since `e84e169`, up to
    release 4.1.0). `xsd:date` is not in the datatype map of OWL 2, so the
    range took the module out of OWL 2 DL, and HermiT refused it. The date of
    an edition is still an `xsd:date`, checked by
    `shape:VocabularyVersion-issued` (`shapes/vocabularies.ttl`), and the
    comment of the property says so. The typed names of the editions (below)
    stay: their datatypes are declared (`rdfs:Datatype`) without a definition,
    the SKOS pattern for notations, on which HermiT cannot reason (a limit of
    the tool for the consistency check only).
- **Membership by resolution** (`mapping/edition-members.jq`): each variable
  entry of an edition is resolved as a variable of a dataset of its era
  (`mip_variable_resolution`, with its table, dimensions, standard name and
  units), giving a current or a previous variable. Nothing is curated by
  hand. On the editions of 2026-12-04: 38,833 memberships of 1,469 variables
  (every MIP and previous variable is in at least one edition), 1,323 in the
  current edition (the MIP variables), 146 only in earlier ones (the previous
  variables).
- **Entries that are not variables.** The CMIP5 and CMIP6 tables list formula
  terms and coordinates as variables (`a`, `ap`, `b`, `p0`, `ptop`, `sigma`,
  `depth_c`, `eta`, `href`, `lat`, `lon`, `lat_vertices`, `vertices_latitude`,
  ..., 30 names, in the formula-terms and grids tables and in `CFsubhr`); they
  resolve to no variable of the KG (the current edition has none of them) and
  are not members. Listed by edition in
  `data/edition-members-excluded.json` (rule
  `cmor_tables_edition_members_excluded`).
- **Names in an edition.** The code of a variable (`skos:notation`, untyped)
  is its name in the KG: its `out_name` in the current edition, or in the
  edition of a previous variable. Where its `out_name` in an edition differs
  (a rename), it also has that name as a `skos:notation` typed by the datatype
  of the edition (`.../cmor-tables/<era>/<version>/out-name`, an
  `rdfs:Datatype` defined by the edition, `rdfs:isDefinedBy`): the SKOS
  pattern for codes of several notation systems. 1,843 typed names on
  2026-12-04 (e.g. `"hus"` for `hus19` in the CMIP5 and CMIP6 editions). The
  datatype is per edition, not per era, as renames also happen within an era
  (CMIP6 `3hr.tso` became `3hr.tos` in 6.0.14, `analysis/deletions.csv`). The
  names are `out_name`s, the `variable_id` of the datasets, not the keys of
  the table entries.
  - Limit: the name does not say the table, and two variables can have the
    same name in an edition in different tables (CMIP5 `hfls` is `hfls` in
    `Amon` and `hflso` in `Omon`): the names are unique by edition and table,
    not by edition.
- **No collection of the MIP variables.** The collection
  `.../variables/mip` (current and previous variables together) is dropped:
  the current MIP variables are the members of the current edition, the
  previous ones those of earlier editions only (`shape:CurrentMIPVariables`
  checks this against the IRIs). The collection of the standard variables
  (`.../variables`, made by the consolidation) has the variables of the
  current versions of the CF standard name table and of the CMOR tables only,
  without the previous variables (until release 2.0.0, all the members of the
  collections of the CF and MIP variables).

## Variables (`mapping/variables-jsonld.jq`)

- The variables are `vds:DeterministicVariable`s, and `vds:DependentVariable`s
  if they have dimensions in the KG.
- A variable in several realms (e.g. `atmos atmosChem`) is a member of each of
  them, instead of a single realm named after the whole string (as in the
  former RML mapping).
- The dimensions are mapped to the dimensional spaces of
  `data-sources/common-spacetime.ttl` (`_dimension_map`), including the rotated
  longitude `rlon` of the CORDEX tables (as `longitude`).
- **Dimensions of the variables** (since release 3.0.0; checked on the axes of
  the CMIP6 coordinate table, `CMIP6_coordinate.json` of 6.6.30, 2026-12-03).
  Up to release 2.0.0 only `longitude`, `time*`, `gridlatitude` and the model
  levels (`alevel`, `alevhalf`, `olevel`) were mapped. Now also: `latitude`
  without longitude (the zonal means, e.g. `bry`, `msftmz`) as
  `dimensions/geodetic-lat`; the stations (`site`, `location` in the CMIP5
  tables) as `dimensions/geodetic`; the altitude levels (`alt16`, `alt40`) and
  the ocean half levels (`olevhalf`) as `dimensions/elevation`; the pressure
  levels (`plevs`, `plev3` ... `plev39`, axes of `air_pressure`) as the new
  dimension `dimensions/air-pressure` (decision of M. Ceriani, 2026-12-03: a
  dimension of its own, not the elevation, as the elevation of a pressure
  level varies with place and time). A variable is the union of the entries
  of its out_name in all the tables, so the latitude is dropped when an entry
  depends on the whole geodetic dimension (`without_geodetic_axes`,
  `_no_geodetic_axes`). Not mapped: the singleton axes (scalar coordinates,
  e.g. `height2m`, `p850`, `depth0m`), the categorical axes (`basin`,
  `landUse`, `tau`, `spectband`, `type*`, ...) and the soil and density levels
  (`sdepth`, `rho`): to be decided (mapped since 2026-12-07, see the next
  point). On the current edition (cmip6plus
  `v6.5.0.4`, 1,323 variables): 120 variables gain dimensions, none lose any
  (air pressure 93, latitude 40, elevation 8; 34 of them depended only on the
  time); the stations add no variable, as those variables are also on grids in
  other tables. The `cell_methods` (e.g. `longitude: mean` of the zonal means)
  are not used: they say how the values are aggregated over an axis that is
  then absent from the dimensions, so they add no dependency (they could
  describe the aggregations).
- **The other axes** (since 2026-12-07, action 52 of the paper; decision of M.
  Ceriani (2026-12-08: merge of hacid-project/climate-change-kg#88, released
  in 4.1.0); the axes checked on `CMIP6_coordinate.json` of 6.8.31). Every
  axis of the tables along which a variable varies is now a dependency; only
  the scalar coordinates are not:
  - soil and snow levels (`sdepth`, `snowdepth`: depths below the surface) as
    `dimensions/elevation`, as the ocean levels (`olevel`);
  - ocean density levels (`rho`, `sea_water_potential_density`) as the new
    dimension `dimensions/sea-water-potential-density`, for the reason given
    for the pressure levels (the depth of a density surface varies with place
    and time);
  - the latitudes of the ocean model grid (`grid_latitude`, of the meridional
    overturning, `msftyrho`, `msftyz`, ...) as `dimensions/geodetic-lat`;
  - the categorical axes, as new discrete dimensions
    (`vds:DiscreteDimensionalSpace`): `dimensions/region` (`basin`, `oline`,
    `siline`, standard name `region`), `dimensions/area-type` (`landUse`,
    `vegtype`, `area_type`), `dimensions/soil-pool` (`soilpools`, no
    standard name);
  - the bins of a quantity (histograms, size and thickness distributions,
    spectral bands), as new continua named after the standard name of the
    axis: `atmosphere-optical-thickness-due-to-cloud` (`tau`),
    `equivalent-reflectivity-factor` (`dbze`), `backscattering-ratio`
    (`scatratio`), `effective-radius-of-cloud-liquid-water-particle`
    (`effectRadLi`), `effective-radius-of-convective-cloud-ice-particle`
    (`effectRadIc`), `solar-zenith-angle` (`sza5`),
    `sensor-band-central-radiation-wavenumber` (`spectband`),
    `sea-ice-thickness` (`iceband`).

  The new dimensions are declared in `data-sources/common-spacetime.ttl`. Not
  mapped: the singleton axes (with a `value` in the coordinate table:
  `height2m`, `p850`, `depth0m`, `lambda550nm`, `typesi`, `sdepth1`,
  `olayer100m`, ...), scalar coordinates: the variable is given at one value
  of the axis and does not vary along it; `vertices` (the corners of the
  cells, in `vertices_latitude` and `vertices_longitude`, not a dimension);
  `yant` and `ygre`, which come with `xant` and `xgre` (`geodetic`).
- The same mapping (`variables_jsonld`, with the collection as parameter) is
  used for the variables defined locally from tables in the same format (the
  CORDEX standard output, see `data-sources/cordex-cmip5/DECISIONS.md`).
- **Standard names not in the CF table.** A variable is a specialization of
  the CF variable of its standard name (`vds:isSpecializationOfVariable`)
  only if the name is in the CF standard name table of the KG (its entries and
  aliases, `data-sources/cf-standard-names/data/standard-names.json`), so that
  no link points to a CF variable that is not in the KG. The standard names of
  some editions are not in the table; those that are obvious typos or were
  renamed in later editions are corrected (`mapping/cf-standard-name-fixes.json`,
  with a note for each, `cf_standard_name`):

  | Variable | Standard name of the tables | CF standard name |
  | --- | --- | --- |
  | `fg14co2` (up to 6.0.15) | `air_sea_flux_of_14CO2` | `surface_downward_mass_flux_of_14C_dioxide_abiotic_analogue_expressed_as_carbon` |
  | `pod0` (6.2.24) | `integration_wrt_time_of_mole_stomatal_uptake_of_ozone` | `integral_wrt_time_of_mole_stomatal_uptake_of_ozone` |
  | `rootdsl` (6.2.24) | `root_mass_content` | `root_mass_content_of_carbon` |
  | `irrLut` (up to 6.1.23) | `surface_downward_water_flux_due_to_irrigation` | `surface_downward_mass_flux_of_water_due_to_irrigation` |
  | `fLulccAtmLut` (up to 6.1.23) | `..._direct_to_atmosphere_due_to_anthropogenic_land_use_land_cover_change` | `..._due_to_anthropogenic_land_use_or_land_cover_change_excluding_forestry_and_agricultural_products` |
  | `fProductDecompLut` (up to 6.1.23) | `tendency_of_atmospheric_..._from_wood_and_agricultural_product_pool` | `tendency_of_atmosphere_..._from_forestry_and_agricultural_products` |

  The others are not linked to a CF variable: `CO2_total_mass_in_atmos`
  (`co2totalmass`), `depth_of_frozen_soil` (`dfr`), `heat_content_of_ocean_layer`
  (`hcont300`), `integral_wrt_depth_of_product_of_sea_water_density_and_prognostic_temperature`
  (`tomint`), `strat_aerosol_optical_depth` (`od550aerstrat`), never CF names
  (up to version 95), and the placeholder `missing` (`nwdFracLut`). The same
  rule applies to the variables defined locally with `variables_jsonld`.
- **Units of another dimension than the CF variable** (since 2026-12-07; shape `shape:MIPVariable-cfDimension`, a
  warning). The unit of a MIP variable should have the physical dimension of the canonical unit of the CF variable it
  specializes. Each one that does not is traced to its origin (decision of M. Ceriani, 2026-12-07): in the tables
  (the KG keeps the unit of the edition, and the warning reports it) or in the mapping (the link to the CF variable,
  to fix). Traced on 2026-12-07, against the original tables of PCMDI/cmip6-cmor-tables at the tags of the editions
  and the CF standard name table version 95: 8 variables, all from the tables, none from the mapping. In each, the
  table of the edition has the unit of the KG, and a later edition corrects it for the same variable (same
  `out_name`, long name and description):

  | Variable (edition in the KG) | Unit and standard name in the tables | CF canonical unit | Corrected in |
  | --- | --- | --- | --- |
  | `fg13co2` (6.0.15) | mol m-2 s-1, `..._carbon13_dioxide_..._as_carbon13` (an alias of the CF entry `..._13C_dioxide_..._as_13C`) | kg m-2 s-1 | 6.0.16 |
  | `fg14co2` (6.0.15) | mol m-2 s-1, `air_sea_flux_of_14CO2` (fixed, see above) | kg m-2 s-1 | 6.0.16 |
  | `fLulccAtmLut` (6.1.23) | kg s-1, old name (fixed) | kg m-2 s-1 | 6.2.24 (with the old name) |
  | `fProductDecompLut` (6.1.23) | kg s-1, old name (fixed) | kg m-2 s-1 | 6.2.24 |
  | `irrLut` (6.1.23) | kg s-1, old name (fixed) | kg m-2 s-1 | 6.2.24 |
  | `pod0` (6.2.24) | mol m-2 s-1, a typo of `integral_wrt_time_of_mole_stomatal_uptake_of_ozone` (fixed) | mol m-2 | 6.3.27 |
  | `rootdsl` (6.2.24) | kg m-3, `root_mass_content` (fixed) | kg m-2 | 6.3.27 |
  | `simpmass` (6.3.27-fixed) | kg m-2, `sea_ice_melt_pond_thickness` (since 6.1.23) | m | 6.4.28 |

  The six names of `mapping/cf-standard-name-fixes.json` are among them: the later editions confirm that each is the
  same variable as the one of the CF name it is linked to, with the unit corrected. The unit of a MIP variable is
  compared with the canonical unit by dimension only: a unit of the same dimension (e.g. `g kg-1` for a mass
  fraction of canonical unit 1) is a conversion, not an error.

- **Standard names and units of the data files** (2026-12-07, action 34 of the paper, step 4; the tool and its
  results in `data-sources/grids/check`, README section "Variables checked on the data files"). The `standard_name`
  and `units` of the variable of one sample file per group (CMIP5: table and variable; CORDEX-CMIP5: variable), read
  through OPeNDAP (`.das`) on 2026-12-07, compared with the variable of the series in the KG (release 4.0.0) and with
  the table of the project. Read: 700 of 713 CMIP5 groups and 125 of 204 CORDEX-CMIP5 groups (the others only on data
  nodes that did not answer). One file per group is a sample: a misalignment of the files is that of the model
  sampled, not of every model. As decided by M. Ceriani (2026-12-07), each misalignment is traced to its origin:
  - **Agree**: CMIP5 539 standard names (123 more by a CF alias of the name of the KG) and 692 units; CORDEX-CMIP5 108
    standard names (6 more by an alias) and 116 units.
  - **In the mapping (fixed)**: CMIP5 `OImon` `pr`, "Surface Rainfall Rate into the Sea Ice Portion of the Grid Cell"
    (`rainfall_flux`), was the MIP variable `pr` (`precipitation_flux`): now `sipr` (SImon, "Rainfall Rate over Sea
    Ice", `rainfall_flux`), a rename of `mapping/mip-mapping.json` as for the other variables of `OImon`. `OImon`
    `prsn` (snowfall onto the sea ice) stays `prsn`: same standard name, and no variable of the later editions is
    restricted to the sea ice.
  - **In the CMIP5 table, against the later definition the KG uses (reported)**: 30 standard names and 4 units, where
    the file follows the CMIP5 table and the variable of the KG (of the CMIP6 editions) has another name: the dry and
    wet deposition of aerosols (`drybc`, `drydust`, `drynh3`, `drynh4`, `dryoa`, `dryso2`, `dryso4`, `dryss`, `wet*`:
    `tendency_of_atmosphere_mass_content_of_..._due_to_dry_deposition`, now `minus_tendency_..._particles_...`, the
    sign made explicit), the ocean surface stresses (`tauuo`, `tauvo`, `tauucorr`, `tauvcorr`: `surface_downward_x_stress`,
    now `downward_x_stress_at_sea_water_surface`), `o2` (`..._of_molecular_oxygen_...`, now `dissolved`), `co3satarag`
    and `co3satcalc` (`..._of_aragonite_..._at_saturation`, now `..._carbonate_..._at_equilibrium_with_pure_aragonite_...`),
    `frfe` and `frn` (now `minus_tendency`), `clisccp` (`isccp_cloud_area_fraction`, now
    `cloud_area_fraction_in_atmosphere_layer`), `OImon` `tsice` (`surface_temperature`, now `sitemptop`,
    `sea_ice_surface_temperature`), `day` `tos` (`surface_temperature`, now `sea_surface_temperature`); units: `cli`
    and `clw` (`Amon`, `cfDay`: `1`, now `kg kg-1`, the same dimension). The variables are the same (the later
    editions renamed them), so the series keep the variable of the KG.
  - **In the files, against their table (reported)**: CMIP5 `3hr` `rldscs` (MIROC5) and `aero` `rsdscsdiff`
    (GFDL-CM3), without the `surface_` of the table's name; `OImon` `divice` (MRI-CGCM3),
    `divergence_of_sea_ice velocity` with a space; `Lmon` `mrlso` (inmcm4), a variable outside the CMIP5 tables
    whose files give `soil_frozen_water_content` (the name of `mrfso`) while the KG has the MIP variable `mrlso`
    (`liquid_water_content_of_soil_layer`) by its name. CORDEX-CMIP5: files outside the CORDEX standard output
    (on NCI, `AUS-44` UNSW-WRF360J and `AUS-44i` CSIRO-CCAM): `alb` (standard name `alb`, no units), `apet`
    (`Morton APET`, `Kg m-2`), `u200`, `u500`, `u850`, `v200`, `v500`, `v850` (no standard name, `m/s`); the KG maps
    them to its CORDEX or MIP variables by name (`data-sources/cordex-cmip5`).
  - **No variable in the KG**: the CMIP5 fixed fields and grid specifications (`atmos` `sftlf`, `gridspec`), and the
    CORDEX-CMIP5 `emiss`, `mrsosat`, `mrsowp` (no series).

## Labels and realms (`mapping/variables-jsonld.jq`)

- **One label for a variable.** A variable with entries in several tables may
  have a different long name in each (e.g. `prra`: "Rainfall Flux", "Rainfall
  Flux over Land", ...). The shortest is its label, the others are alternative
  labels (`skos:altLabel`): before, the variable had all of them as labels
  (found by the validation, `shape:Variable-uniqueLabel`).
- **Realms.** The collections of the modeling realms (`realms/<realm>`) have a
  label and a comment, and the realm written in two ways in the tables
  (`ocnBgchem`, `ocnBgChem`) is one, `ocnBgchem`.
