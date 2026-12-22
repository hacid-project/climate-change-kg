# Mapping of variable definitions of the CMOR tables to JSON-LD (module, used
# by variables.jq and mip-previous-variables.jq, and for the tables in the same
# format of other sources, as data-sources/cordex-cmip5/mapping/variables.jq).
#
# The tables of an edition have the shape of CMOR 3 JSON tables (legacy CMOR 2
# tables are converted by cmor2-tables.jq)
#   [{"Header": {...}, "variable_entry": {"tas": {...}, ...}, ...}, ...]
# Tables without variable entries (e.g. CV or coordinates) are ignored.
#
# Port of the RML mapping in ../rml/variables.ttl (same IRIs and triples), except
# that a variable in multiple realms (e.g. "atmos atmosChem") is now a member of
# each of them, instead of a single realm named after the whole string.
#
# The units of measure are the canonical units of data-sources/units (jq -L
# data-sources/units/mapping, or the relative path from where jq runs).

include "units";

# Lists in the tables are either space-separated strings (CMIP5/CMIP6) or arrays (MIP tables)
def words:
    if type == "array" then .[]
    elif type == "string" then splits("\\s+") | select(. != "")
    else empty
    end;

# Missing values are not mapped
def present: select(. != null and . != "");

# CF standard names, to link the variables to the CF variables of the KG only
# by names of the CF standard name table: {names, fixes}, from the names of the
# table ($names, data-sources/cf-standard-names/data/standard-names.json, its
# entries and aliases) and the corrections of the names of the CMOR tables that
# are not in it ($fixes, cf-standard-name-fixes.json, {<name>: {standard_name,
# note}})
def cf_standard_names($names; $fixes):
    {names: ($names | map({key: ., value: true}) | from_entries), fixes: $fixes};

# The CF standard name of a standard name of the CMOR tables (input), given the
# CF standard names ($cf, see cf_standard_names): the name or its correction,
# if in the table, otherwise none (e.g. placeholders as "missing")
def cf_standard_name($cf):
    ($cf.fixes[.].standard_name // .) | select($cf.names[.]);

# Dimensions (CMOR axes) to dimensional spaces (see data-sources/common-spacetime.ttl)
def _dimension_map:
    {
        "longitude": ["geodetic"],
        "xant": ["geodetic"],
        "xgre": ["geodetic"],
        # latitude without longitude (zonal means): the latitude only (with
        # longitude, it is part of geodetic, see _dependencies)
        "latitude": ["geodetic-lat"],
        "gridlatitude": ["geodetic-lat"],
        # (the ocean meridional overturning on the latitudes of the model grid)
        "grid_latitude": ["geodetic-lat"],
        # stations (CFsubhr, CF3hr, ...; location in the CMIP5 tables): points
        # of the geodetic space
        "site": ["geodetic"],
        "location": ["geodetic"],
        "time": ["time"],
        "time1": ["time"],
        "time2": ["time"],
        "time3": ["time"],
        # rotated grids of the CORDEX tables (rlon rlat, as longitude latitude)
        "rlon": ["geodetic"],
        "alevel": ["elevation"],
        "alevhalf": ["elevation"],
        "olevel": ["elevation"],
        "olevhalf": ["elevation"],
        # altitude levels (CFMIP: the CALIPSO and CloudSat levels)
        "alt16": ["elevation"],
        "alt40": ["elevation"],
        # soil and snow levels (depths below the surface)
        "sdepth": ["elevation"],
        "snowdepth": ["elevation"],
        # ocean density levels: the vertical coordinate of the sea water
        # potential density (as the pressure levels in the atmosphere)
        "rho": ["sea-water-potential-density"],
        # categorical axes: regions (ocean basins, transport lines), area
        # types (land use, vegetation types), soil carbon pools
        "basin": ["region"],
        "oline": ["region"],
        "siline": ["region"],
        "landUse": ["area-type"],
        "vegtype": ["area-type"],
        "soilpools": ["soil-pool"],
        # bins of a quantity (histograms, size or thickness distributions,
        # spectral bands): the dimension of that quantity
        "tau": ["atmosphere-optical-thickness-due-to-cloud"],
        "dbze": ["equivalent-reflectivity-factor"],
        "scatratio": ["backscattering-ratio"],
        "effectRadLi": ["effective-radius-of-cloud-liquid-water-particle"],
        "effectRadIc": ["effective-radius-of-convective-cloud-ice-particle"],
        "sza5": ["solar-zenith-angle"],
        "spectband": ["sensor-band-central-radiation-wavenumber"],
        "iceband": ["sea-ice-thickness"],
        # pressure levels: the vertical coordinate of air pressure
        "plevs": ["air-pressure"],
        "plev3": ["air-pressure"],
        "plev4": ["air-pressure"],
        "plev7": ["air-pressure"],
        "plev7c": ["air-pressure"],
        "plev7h": ["air-pressure"],
        "plev8": ["air-pressure"],
        "plev17": ["air-pressure"],
        "plev19": ["air-pressure"],
        "plev23": ["air-pressure"],
        "plev27": ["air-pressure"],
        "plev39": ["air-pressure"]
    };

# Dimensions a variable entry depends on (input: the entry): those of its axes
# (_dimension_map; the singleton axes, e.g. height2m, p850 or typesi, are
# scalar coordinates and are not mapped, nor are the vertices of the cells, nor
# yant and ygre, which come with xant and xgre)
def _dependencies:
    [.dimensions | words | _dimension_map[.] // [] | .[]] | unique;

# Dimensions (input: an array of names of dimensions) without the axes of the
# geodetic dimension (latitude, of the zonal means) when the geodetic dimension
# itself is there
def without_geodetic_axes:
    if index("geodetic") then map(select(IN("geodetic-lat", "geodetic-long") | not)) end;

# The nodes of the variables (input: an array of nodes) without the
# dependencies on an axis of the geodetic dimension (latitude, of the zonal
# means) when a node of the same variable (another entry, e.g. of another
# table) depends on the geodetic dimension itself
def _no_geodetic_axes:
    "https://w3id.org/climate-change-kg/data/dimensions/" as $dim |
    group_by(."@id") |
    map(
        if any(.[]; .dependsOnVariable // [] | index("\($dim)geodetic")) then
            map(
                if .dependsOnVariable then
                    .dependsOnVariable |= map(select(IN("\($dim)geodetic-lat", "\($dim)geodetic-long") | not)) |
                    if .dependsOnVariable == [] then del(.dependsOnVariable) end
                end
            )
        end |
        .[]
    ) | unique;

# Variable entries of all the tables, with their out_name and table
# (table_id without the "Table " prefix of the CMIP5/CMIP6 tables)
def variable_entries:
    [
        .[] |
        ((.Header.table_id // "") | sub("^Table "; "")) as $table |
        .variable_entry // {} | to_entries.[] |
        .value + {out_name: ((.value.out_name | present) // .key), table: $table}
    ];

# The modeling realms of an entry, by their id (input: the entry), with the
# one spelling of the ids differing by case in the tables (ocnBgChem)
def _realms: .modeling_realm | words | if ascii_downcase == "ocnbgchem" then "ocnBgchem" else . end;

# Names of the modeling realms (the others are named by their id)
def _realm_names:
    {
        aerosol: "Aerosol",
        atmos: "Atmosphere",
        atmosChem: "Atmospheric chemistry",
        land: "Land",
        landIce: "Land ice",
        ocean: "Ocean",
        ocnBgchem: "Ocean biogeochemistry",
        seaIce: "Sea ice"
    };

# The nodes of the variables (input: an array), with one label for each
# variable: an entry of each table of a variable gives a node with the same
# IRI, and their long names may differ (e.g. prra, "Rainfall Flux", "Rainfall
# Flux over Land", ...). The shortest label is kept, the others are alternative
# labels.
def _one_label:
    group_by(."@id") |
    map(
        ([.[].label | values] | unique | sort_by([length, .])) as $labels |
        if ($labels | length) > 1 then
            map(.label = $labels[0]) + [{"@id": .[0]."@id", altLabel: $labels[1:]}]
        end |
        .[]
    ) | unique;

# JSON-LD document of variable entries (as given by variable_entries), with the
# IRI and the label of each variable given by iri_of and label_of (applied to
# the entry; the label only if the entry has a long_name), members of the
# collection $collection, if not null, and of their realms, specializations of the CF
# variables of their standard names ($cf, see cf_standard_names and
# cf_standard_name)
def variables_jsonld(iri_of; label_of; $collection; $cf):
    . as $entries |
    {
        "@context": {
            rdfs: "http://www.w3.org/2000/01/rdf-schema#",
            dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
            vds: "https://w3id.org/vds/",
            skos: "http://www.w3.org/2004/02/skos/core#",
            cliso: "https://w3id.org/cliso/",
            dnswf: "https://w3id.org/dnswf/",
            dcterms: "http://purl.org/dc/terms/",
            label: {"@id": "rdfs:label", "@language": "en"},
            comment: {"@id": "rdfs:comment", "@language": "en"},
            acronym: "skos:notation",
            altLabel: {"@id": "skos:altLabel", "@language": "en"},
            isMemberOf: {"@id": "dul:isMemberOf", "@type": "@id"},
            isSpecializationOfVariable: {"@id": "vds:isSpecializationOfVariable", "@type": "@id"},
            dependsOnVariable: {"@id": "vds:dependsOnVariable", "@type": "@id"},
            hasValuesOn: {"@id": "vds:hasValuesOn", "@type": "@id"}
        },
        "@graph": [
            # Variables
            (
                [
                    $entries.[] |
                    .out_name as $out_name |
                    ((.units | present | unit_iri) // null) as $unit |
                    [_dependencies | without_geodetic_axes | .[]] as $dependencies |
                    {
                        "@id": iri_of,
                        # dependent on its dimensions, if any is mapped
                        "@type": ["vds:DeterministicVariable", (if $dependencies != [] then "vds:DependentVariable" else empty end)],
                        isMemberOf: [
                            ($collection | values),
                            (_realms | @uri "https://w3id.org/climate-change-kg/data/realms/\(.)")
                        ],
                        label: (((.long_name | present) as $long_name | label_of) // null),
                        isSpecializationOfVariable: (
                            (
                                .standard_name | present | cf_standard_name($cf) |
                                @uri "https://w3id.org/climate-change-kg/data/variables/cf/\(.)"
                            ) // null
                        ),
                        dependsOnVariable: [
                            $dependencies[] |
                            @uri "https://w3id.org/climate-change-kg/data/dimensions/\(.)"
                        ],
                        comment: ((.comment | present) // null),
                        acronym: $out_name,
                        hasValuesOn: $unit
                    } |
                    with_entries(select(.value != null and .value != []))
                ] | unique | _one_label | _no_geodetic_axes | .[]
            ),
            # Realms
            (
                [$entries.[] | _realms] | unique | .[] |
                (_realm_names[.] // .) as $name |
                {
                    "@id": @uri "https://w3id.org/climate-change-kg/data/realms/\(.)",
                    "@type": "dul:Collection",
                    label: "\($name) variables",
                    comment: "Collection of the variables of the modeling realm \(.) in the CMOR tables."
                }
            ),
            # Units of measure not in the table of data-sources/units
            ([$entries.[] | .units | present] | unique | .[] | unknown_unit_node)
        ]
    };

# JSON-LD document of variable entries of the CMOR tables: members of their
# realms only, their editions being concept schemes (edition-members.jq)
def variables_jsonld(iri_of; label_of; $cf):
    variables_jsonld(iri_of; label_of; null; $cf);
