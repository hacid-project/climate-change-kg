# Regular quantizations of the geodetic dimensions and their resolutions,
# shared by the mappings of the spatial grids (CORDEX domains, UKCP18, CMIP5),
# so that each quantization has one IRI and one description (see
# data-sources/grids/DECISIONS.md). The nodes use full IRIs for their
# properties, so they can be put in any JSON-LD document.
#
# A quantization regularly divides a geodetic dimension (dimensions/geodetic,
# or one of its axes, dimensions/geodetic-long and dimensions/geodetic-lat) in
# cells of an angle (degrees) or of a distance (metres). Its resolution is an
# amount (dul:Amount, value/<unit>/<number>), with its number
# (dul:hasDataValue) and its unit (vds:isMeasuredIn), and is exact or
# approximate: a grid whose cells are only approximately of that size (e.g.
# the nominal 60 km of N216) adopts an approximate quantization, whose IRI ends
# with /approximate.

def _kg: "https://w3id.org/climate-change-kg/data/";
def _vds: "https://w3id.org/vds/";
def _dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#";

# Units of the resolutions: the canonical units of data-sources/units
def _units: {angle: "deg", distance: "m"};
def _unit_names: {angle: "°", distance: " m"};

# Amount (input: a number, or its string) in the unit of $kind ("angle":
# degrees, "distance": metres)
def resolution_amount($kind):
    tostring as $n |
    {
        "@id": "\(_kg)value/\(_units[$kind])/\($n)",
        "@type": "\(_dul)Amount",
        "\(_dul)hasDataValue": {"@value": $n, "@type": "http://www.w3.org/2001/XMLSchema#decimal"},
        "\(_vds)isMeasuredIn": {"@id": "\(_kg)unitsofmeasure/\(_units[$kind])"}
    };

# IRI of a regular quantization (input: its resolution, a number or its
# string) of the dimension $dimension ("geodetic", "geodetic-long",
# "geodetic-lat"), by angle or distance ($kind), approximate or not
# ($approximate)
def quantization_iri($dimension; $kind; $approximate):
    "\(_kg)dimensions/\($dimension)/quantizations/regular-\($kind)/\(tostring)" +
    (if $approximate then "/approximate" else "" end);

# Node of a regular quantization (input and parameters as quantization_iri),
# with its resolution
def quantization($dimension; $kind; $approximate):
    tostring as $n |
    {
        "geodetic": "geodetic grid",
        "geodetic-long": "longitude grid",
        "geodetic-lat": "latitude grid"
    }[$dimension] as $name |
    {
        "@id": quantization_iri($dimension; $kind; $approximate),
        "@type": "\(_vds)SimpleRegularBinning",
        "\(_vds)basedOnDimensionalSpace": {"@id": "\(_kg)dimensions/\($dimension)"},
        "http://www.w3.org/2000/01/rdf-schema#label": {
            "@value": "Regular \($name) of \(if $approximate then "about " else "" end)\($n)\(_unit_names[$kind])",
            "@language": "en"
        },
        "http://www.w3.org/2000/01/rdf-schema#comment": {
            "@value": (
                "Regular division of the \({"geodetic": "geodetic dimension", "geodetic-long": "longitude", "geodetic-lat": "latitude"}[$dimension]) in cells of " +
                "\(if $approximate then "approximately " else "" end)\($n)\(_unit_names[$kind])" +
                (if $dimension == "geodetic" then " on both axes." else "." end)
            ),
            "@language": "en"
        },
        (if $approximate then "\(_vds)hasApproximateResolution" else "\(_vds)hasExactResolution" end):
            resolution_amount($kind)
    };

# The quantizations of a grid with a step per axis (input: {lon, lat}, the
# steps in degrees, numbers or strings): an approximate quantization of the
# geodetic dimension, by the coarser step, and an exact quantization of each
# axis (approximate as well if $approximate, for steps that are not exact
# decimals, e.g. 5/6°)
def axis_quantizations($approximate):
    . as {$lon, $lat} |
    ([$lon, $lat] | map(tonumber) | max) as $coarser |
    [
        ($coarser | quantization("geodetic"; "angle"; true)),
        ($lon | quantization("geodetic-long"; "angle"; $approximate)),
        ($lat | quantization("geodetic-lat"; "angle"; $approximate))
    ];
