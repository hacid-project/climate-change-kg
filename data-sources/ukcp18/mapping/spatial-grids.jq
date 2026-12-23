import "./mapping/utils" as UTILS;
import "./mapping/jsonld" as JSONLD;

# The quantizations of the grids and their resolutions (amounts in metres):
# data-sources/grids/mapping/quantizations.jq, in the library path (-L)
include "quantizations";

# For each resolution available in UKCP18, this script generates a corresponding grids (dimensional space)
# and possibly the corresponding general discretizatyion specification.

# Resolutions currently in UKCP18:
# - global
#   - glb
# - metric
#   - 60km
#   - 25km
#   - 12km
#   - 5km
#   - 2.2km
#   - n216
# - non-metric
#   - country,
#   - region,
#   - river

# IRI of the area of use of OSGB36, a rectangle of WGS84 (named as the
# rectangles of the CORDEX domains: lower left and upper right corners)
def osgb_area_of_use: "georef:WGS84/regions/rectangle/-9.01,49.75:2.01,61.01";

# The rectangle of longitudes and latitudes that the points of each OSGB grid
# cover (lower left and upper right corners, rounded outwards to 0.01°): from
# their coordinates in the National Grid (the inverse transverse Mercator of
# the Ordnance Survey), the same as the 2-D latitudes and longitudes of the
# files of UKCP18 where they have them (5, 25 and 60 km), checked on
# 2026-12-08 (data-sources/grids/check/ukcp18-check.json). The grids reach
# beyond the area of use of OSGB36 (UKCP18 covers the sea around the UK).
def osgb_extents: {
    "5": ["-12.78", "49.31", "3.41", "60.53"],
    "12": ["-13.14", "48.68", "4.66", "60.96"],
    "25": ["-12.62", "48.83", "4.59", "60.58"],
    "60": ["-13.14", "48.78", "4.45", "60.96"]
};
def rectangle_iri: "georef:WGS84/regions/rectangle/\(.[0]),\(.[1]):\(.[2]),\(.[3])";
def rectangle_node: {
    "@id": rectangle_iri,
    "@type": "vds:GeodeticRegion",
    region_of: "georef:WGS84",
    label: "Rectangular geodetic region \(.[0])° \(.[1])° : \(.[2])° \(.[3])°",
    comment: "Rectangular geodetic region comprised between lower left coordinates \(.[0])° \(.[1])° and upper right coordinates \(.[2])° \(.[3])°.",
    wkt: "POLYGON((\(.[0]) \(.[1]),\(.[0]) \(.[3]),\(.[2]) \(.[3]),\(.[2]) \(.[1]),\(.[0]) \(.[1])))"
};

# The global grid that the KG gave to the global projections up to release
# 4.1.0: their files are on N216 (checked on 2026-12-08), which they now
# have; kept, deprecated, so that its IRI keeps resolving
def deprecated_global_60km: "https://w3id.org/climate-change-kg/data/ukcp18/grids/WGS84/60km";
# A dimensional space, a variable with values on itself (VDS)
def on_itself: .has_values_on = ."@id";
def n216: "https://w3id.org/climate-change-kg/data/ukcp18/grids/N216";

{
    "@type": {
        "@id": {
            has_values_on: "vds:hasValuesOn",
            based_on_ds: "vds:basedOnDimensionalSpace",
            discretization: "vds:adoptsQuantization",
            exact_bounding_region: "vds:hasExactBoundingRegion",
            approximate_bounding_region: "vds:hasApproximateBoundingRegion",
            pole: "vds:hasReferencePoint",
            point_of: "vds:isPointOf",
            region_of: "vds:isRegionOf",
            replaced_by: "dcterms:isReplacedBy"
        },
        "xsd:boolean": {
            deprecated: "owl:deprecated"
        },
        "geo:wktLiteral": {
            wkt: "geo:asWKT"
        }
    },
    "@language": {
        en: {
            label: "rdfs:label",
            comment: "rdfs:comment"
        }
    }
} as $properties |

[
    # OSGB grids
    (
        (60, 25, 12, 5) |
        "\(.)km" as $id |
        . as $km |
        (. * 1000) as $m |
        osgb_extents[$km | tostring] as $extent |
        {
            resolution_id: $id,
            for_domain: "uk",
            "@id": "https://w3id.org/climate-change-kg/data/dimensions/geodetic/reference-frames/OSGB36/grids/\($id)",
            "@type": "vds:FiniteDimensionalSpace",
            label: "\($id) geodetic grid based on OSGB",
            comment: "A geodetic grid of resolution \($km)km x \($km)km, based on Ordnance Survey of Great Britain (OSGB). Its points cover longitudes \($extent[0])° to \($extent[2])° and latitudes \($extent[1])° to \($extent[3])°.",
            based_on_ds: "georef:OSGB36",
            discretization: ($m | quantization("geodetic"; "distance"; false)),
            # the rectangle of longitudes and latitudes of its points (beyond
            # the area of use of OSGB36)
            approximate_bounding_region: ($extent | rectangle_iri)
        }
    ),


    # N216 grid
    {
        resolution_id: "n216",
        for_domain: "uk",
        "@id": n216,
        "@type": "vds:FiniteDimensionalSpace",
        label: "N216 geodetic grid",
        comment: "A global geodetic grid of approximate resolution 60km x 60km (0.83° in longitude by 0.56° in latitude), developed by the UK Met Office: the grid of the global projections of UKCP18 (432 × 324 points) and, over a window around the UK, of its derived projections.",
        based_on_ds: "dimension:geodetic",
        # nominal resolution 60 km, and the steps of the two axes: N216 has
        # 432 longitudes and 324 intervals of latitude (Nn: 2n and 1.5n, as
        # N96, 192 x 145, and N48, 3.75 x 2.5 degrees, in IPCC AR5 WG1 Table
        # 9.A.1), 360/432 and 180/324 degrees, not finite decimals
        discretization: (
            {
                lon: "0.8333", lat: "0.5556", lon_approximate: true, lat_approximate: true,
                nominal: {kind: "distance", value: "60000"}
            } |
            grid_quantizations
        ),
        exact_bounding_region: "dimension:geodetic/all"
    },

    # The global projections (land-gcm, domain global, 60km): on N216, as
    # their files (up to release 4.1.0, the deprecated grid below)
    {
        resolution_id: "60km",
        for_domain: "global",
        "@id": n216
    },

    # CORDEX EUR-11 grid, fully defined among CORDEX domains
    {
        resolution_id: "12km",
        for_domain: "eur",
        "@id": "https://w3id.org/climate-change-kg/data/cordex/grids/EUR-11/ds"
    },

    # Rotated pole coordinates grids
    (
        # ( {km: 12, pole:{lat:39.25, long: 198.0}}, {km: 2.2, pole:{lat:37.5, long: 177.5}}) |
        {km: 2.2, pole:{lat:37.5, long: 177.5}} |
        {
            resolution_id: "\(.km)km",
            for_domain: "uk", #if .km == 12 then "eur" else "uk" end,
            "@id": "https://w3id.org/climate-change-kg/data/ukcp18/grids/rotated-WGS84/\(.km)km",
            "@type": "vds:FiniteDimensionalSpace",
            label: "UKCP18 \(.km)km grid on rotated pole coordinates",
            comment: "A geodetic grid of approximate resolution \(.km)km x \(.km)km (0.02° in the interior, stretched to about 0.036° at its edges), based on a rotated pole coordinate system.",
            based_on_ds: (.pole | {
                "@id": "georef:rotated-WGS84/\(.long),\(.lat)",
                "@type": ["vds:Continuum", "vds:BoundedDimensionalSpace"],
                label: "Rotated geodetic: pole \(.long)° \(.lat)°",
                comment: "Rotated geodetic dimensional space, with polar coordinates \(.long)° \(.lat)°, in reference to the World Geodetic System 1984 (WGS84).",
                based_on_ds: "georef:WGS84",
                pole: {
                    "@id": "georef:WGS84/points/\(.long),\(.lat)",
                    "@type": "vds:GeodeticPoint",
                    point_of: "georef:WGS84",
                    label: "Geodetic point \(.long)° \(.lat)°",
                    comment: "Geodetic point with longitude \(.long)° and latitude \(.lat)°, in reference to the World Geodetic System 1984 (WGS84).",
                    wkt: "POINT(\(.long) \(.lat))"
                }
            }),
            discretization: (.km * 1000 | quantization("geodetic"; "distance"; true))
            # exact_bounding_region: "dimension:geodetic/all"
        }
    ),

    # Non-metric subdivisions 
    (
        (
            {id: "country", items_label: "countries"},
            {id: "region", items_label: "administrative regions"},
            {id: "river", items_label: "river basin regions"}
        ) |
        {
            resolution_id: "\(.id)",
            for_domain: "uk",
            "@id": "https://w3id.org/climate-change-kg/data/ukcp18/regional-splits/\(.id)",
            "@type": "vds:FiniteDimensionalSpace",
            label: "UKCP18 \(.items_label)",
            comment: "Subdivision of UK by \(.items_label) as adopted in UKCP18.",
            based_on_ds: "dimension:geodetic"
        }
    )
] as $grids |

{
    "@context": {
        rdf: "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dcterms: "http://purl.org/dc/terms/",
        owl: "http://www.w3.org/2002/07/owl#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        geo: "http://www.opengis.net/ont/geosparql#",
        dimension: "https://w3id.org/climate-change-kg/data/dimensions/",
        georef: "https://w3id.org/climate-change-kg/data/dimensions/geodetic/reference-frames/"
    } + 
    ($properties | JSONLD::unpack),
    "@graph": ([
        # OSGB
        {
            "@id": "georef:OSGB36",
            "@type": ["vds:Continuum", "vds:BoundedDimensionalSpace"],
            label: "Ordnance Survey of Great Britain (OSGB)",
            comment: "OSGB is a coordinate reference system for Great Britain.",
            based_on_ds: "dimension:geodetic",
            approximate_bounding_region: osgb_area_of_use
        },
        # The area of use of OSGB36 / British National Grid in the EPSG registry
        # (EPSG:27700, extent 4390): a rectangle in WGS84 longitude and
        # latitude, so a region of WGS84, which bounds OSGB36 (defined on
        # another projection) only approximately
        {
            "@id": osgb_area_of_use,
            "@type": "vds:GeodeticRegion",
            region_of: "georef:WGS84",
            label: "Rectangular geodetic region -9.01° 49.75° : 2.01° 61.01°",
            comment: "Rectangular geodetic region comprised between lower left coordinates -9.01° 49.75° and upper right coordinates 2.01° 61.01°: the area of use of the OSGB36 / British National Grid coordinate reference system (EPSG:27700), Great Britain and the UK continental shelf.",
            wkt: "POLYGON((-9.01 49.75,-9.01 61.01,2.01 61.01,2.01 49.75,-9.01 49.75))"
        },
        # The rectangles of the points of the OSGB grids
        (osgb_extents | [.[]] | unique | .[] | rectangle_node),
        # The grid of the global projections up to release 4.1.0, deprecated
        {
            "@id": deprecated_global_60km,
            "@type": "vds:FiniteDimensionalSpace",
            label: "UKCP18 global geodetic grid (deprecated)",
            comment: "A global geodetic grid of approximate resolution 60km x 60km, based on WGS84, that the knowledge graph gave to the global projections of UKCP18 up to release 4.1.0. Deprecated: their files are on the N216 grid, which replaces it.",
            based_on_ds: "georef:WGS84",
            discretization: (60000 | quantization("geodetic"; "distance"; true)),
            exact_bounding_region: "dimension:geodetic/all",
            deprecated: true,
            replaced_by: n216
        },
        ($grids | map(select(."@type")) | map(del(.resolution_id) | del(.for_domain)))[]
    ] | (.. | objects | select([."@type"] | flatten | any(IN("vds:FiniteDimensionalSpace", "vds:Continuum")))) |= on_itself),
    grid_map: (
        $grids | UTILS::split_by(.for_domain) |
        with_entries(
            .value |= (
                UTILS::split_by(.resolution_id) |
                with_entries(
                    .value |= (
                        map(."@id") |
                        if length > 1 then
                            error("Potential conflict in UKCP18 spatial grid attribution: \(.)")
                        else
                            .[0]
                        end
                    )
                )
            )
        )
    )
}