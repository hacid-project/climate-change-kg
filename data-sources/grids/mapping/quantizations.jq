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
# with /approximate. A quantization of the geodetic dimension by angle comes
# with an approximate quantization by distance (geodetic_quantizations), so
# that every grid has a resolution in metres.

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
        # (bounded, as the surface of the Earth is)
        "@type": ["\(_vds)SimpleRegularBinning", "\(_vds)BoundedDimensionalSpace"],
        # (a dimensional space has values on itself)
        "\(_vds)hasValuesOn": {"@id": quantization_iri($dimension; $kind; $approximate)},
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

# Approximate size in metres of an angle in degrees (input: a number, or its
# string): its length along a great circle (the equator, a meridian, or the
# equator of a rotated grid) of a sphere of the mean radius of the Earth
# (6,371,008.8 m, IUGG), i.e. the longest side that a cell of that angle can
# have, rounded to three significant figures (the length of a degree on the
# ellipsoid varies by about 1%): e.g. 0.11 degrees, 12,200 m
def angle_to_distance:
    (tonumber * 6371008.8 * 3.141592653589793 / 180) as $m |
    ($m | log10 | floor) as $e |
    if $e >= 3 then (pow(10; $e - 2)) as $u | (($m / $u | round) * $u | round)
    else $m | round
    end;

# The quantizations of the geodetic dimension of a grid (input: its
# resolution, a number or its string, by angle or distance, $kind, approximate
# or not, $approximate), as an array: the quantization, and, if by angle, the
# approximate quantization by distance of the same cells (angle_to_distance)
def geodetic_quantizations($kind; $approximate):
    [
        quantization("geodetic"; $kind; $approximate),
        (select($kind == "angle") | angle_to_distance | quantization("geodetic"; "distance"; true))
    ];

# The quantizations of a grid (input: {lon, lat, lon_approximate,
# lat_approximate, nominal}, as an entry of data-sources/cmip5/mapping/
# model-grids.json: the steps in degrees, numbers or strings, each optional,
# and the nominal resolution {kind, value}, optional), as an array:
# - the same step on both axes, both exact or both approximate, and no nominal
#   resolution: the quantizations of the geodetic dimension by that step
#   (geodetic_quantizations);
# - otherwise: the approximate quantizations of the geodetic dimension (by the
#   nominal resolution, or by the coarser step; geodetic_quantizations), and a
#   quantization of each axis with a step (exact unless approximate);
# - nothing given: none.
def grid_quantizations:
    . as {$lon, $lat, $nominal} |
    (.lon_approximate // false) as $lon_approximate |
    (.lat_approximate // false) as $lat_approximate |
    if $lon != null and $lat != null and $nominal == null and
        ($lon | tonumber) == ($lat | tonumber) and $lon_approximate == $lat_approximate then
        ($lon | geodetic_quantizations("angle"; $lon_approximate))
    else
        [
            (
                if $nominal != null then
                    $nominal.value | geodetic_quantizations($nominal.kind; true)[]
                else
                    ([$lon, $lat] | map(values | tonumber) | max | values | geodetic_quantizations("angle"; true)[])
                end
            ),
            ($lon | values | quantization("geodetic-long"; "angle"; $lon_approximate)),
            ($lat | values | quantization("geodetic-lat"; "angle"; $lat_approximate))
        ]
    end;
