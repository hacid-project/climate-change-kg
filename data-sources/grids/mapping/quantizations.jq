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

# The quantizations of a grid (input: {lon, lat, lon_approximate,
# lat_approximate, nominal}, as an entry of data-sources/cmip5/mapping/
# model-grids.json: the steps in degrees, numbers or strings, each optional,
# and the nominal resolution {kind, value}, optional), as an array:
# - the same step on both axes, both exact or both approximate, and no nominal
#   resolution: one quantization of the geodetic dimension;
# - otherwise: an approximate quantization of the geodetic dimension (by the
#   nominal resolution, or by the coarser step), and a quantization of each
#   axis with a step (exact unless approximate);
# - nothing given: none.
def grid_quantizations:
    . as {$lon, $lat, $nominal} |
    (.lon_approximate // false) as $lon_approximate |
    (.lat_approximate // false) as $lat_approximate |
    if $lon != null and $lat != null and $nominal == null and
        ($lon | tonumber) == ($lat | tonumber) and $lon_approximate == $lat_approximate then
        [$lon | quantization("geodetic"; "angle"; $lon_approximate)]
    else
        [
            (
                if $nominal != null then
                    $nominal.value | quantization("geodetic"; $nominal.kind; true)
                else
                    ([$lon, $lat] | map(values | tonumber) | max | values | quantization("geodetic"; "angle"; true))
                end
            ),
            ($lon | values | quantization("geodetic-long"; "angle"; $lon_approximate)),
            ($lat | values | quantization("geodetic-lat"; "angle"; $lat_approximate))
        ]
    end;
