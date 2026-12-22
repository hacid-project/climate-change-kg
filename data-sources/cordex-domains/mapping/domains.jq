# Mapping of the CORDEX-CMIP5 domains and grids (data/CORDEX-CMIP5.json, the
# rotated and regular grids of the domain tables of WCRP-CORDEX, merged, and
# the grids of mapping/supplementary-grids.json, with their source) to
# JSON-LD: for each grid (CORDEX_domain, e.g. EUR-11 or EUR-44i) its
# dimensional space, part of the domain (area_id, e.g. EUR), with its
# discretization (the resolution), its bounding region and its specialization
# (to the region), and the rotated dimensional spaces (by their pole) of the
# rotated grids. The quantizations (with their resolution, an amount in
# degrees) are those of data-sources/grids/mapping/quantizations.jq (in the
# library path, -L).

include "quantizations";

def cs: "https://w3id.org/climate-change-kg/data/";
def geodetic: cs + "dimensions/geodetic";
def wgs84: geodetic + "/reference-frames/WGS84";
def wkt: {"@value": ., "@type": "geo:wktLiteral"};

def rotated_space: "\(geodetic)/reference-frames/rotated-WGS84/\(.pollon),\(.pollat)";
def pole: "\(wgs84)/points/\(.pollon),\(.pollat)";
def rectangle: "\(.ll_lon),\(.ll_lat):\(.ur_lon),\(.ur_lat)";
def polygon: "POLYGON((\(.ll_lon) \(.ll_lat),\(.ll_lon) \(.ur_lat),\(.ur_lon) \(.ur_lat),\(.ur_lon) \(.ll_lat),\(.ll_lon) \(.ll_lat)))";
def coordinates: "\(.ll_lon)° \(.ll_lat)°";
def region:
    if .type == "rotated"
    then "\(rotated_space)/regions/rectangle/\(rectangle)"
    else "\(wgs84)/regions/rectangle/\(rectangle)"
    end;
# The quantizations of a grid (nodes): the steps of the grids of the domain
# tables are the same on both axes (dlon = dlat), exact; a grid of the files of
# a regional model (mapping/rcm-grids.json) can have different steps
# (quantizations of each axis, grid_quantizations of the module), or steps
# that are not exact (approximate), or be projected (a step in metres, dx, on
# the plane of the projection)
def cordex_quantizations:
    (.approximate // false) as $approximate |
    if .type == "projected" then
        if .dx == .dy then .dx | geodetic_quantizations("distance"; $approximate)[]
        else ([.dx, .dy] | map(tonumber) | max | geodetic_quantizations("distance"; true)[])
        end
    elif (.dlon | tonumber) == (.dlat | tonumber) then .dlon | geodetic_quantizations("angle"; $approximate)[]
    else {lon: .dlon, lat: .dlat, lon_approximate: $approximate, lat_approximate: $approximate} | grid_quantizations[]
    end;
# The grid of a domain (CORDEX_domain, e.g. EUR-11), or of the files of a
# regional model on a domain (<domain>/<rcm_name>, e.g. AUS-44/WRF360J)
def grid_key: .CORDEX_domain + (if .rcm_name then "/\(.rcm_name)" else "" end);
def grid: "\(cs)cordex/grids/\(grid_key)";
def domain: "\(cs)cordex/domains/\(.area_id)";
def grid_comment:
    if .rcm_name then
        "Grid of the output files of the regional model \(.rcm_name) (\(.institute)) on the CORDEX domain \(.CORDEX_domain), " +
        "not the grid of the domain in the CORDEX domain tables: " +
        (if .type == "projected" then
            "\(.projection), \(.nx) × \(.ny) points \(.dx) m apart" +
            (if .dx != .dy then " in x and \(.dy) m in y" else "" end) +
            ", covering longitudes \(.ll_lon)° to \(.ur_lon)° and latitudes \(.ll_lat)° to \(.ur_lat)°"
        else
            "\(.type) coordinates" +
            (if .type == "rotated" then " (pole \(.pollon)° \(.pollat)°)" else "" end) +
            ", \(.nlon) × \(.nlat) points, \(if .approximate then "about " else "" end)\(.dlon)°" +
            (if .dlon != .dlat then " × \(.dlat)°" else "" end) + " apart"
        end) +
        ". Source: \(.source)"
    else
        "CORDEX geographic grid for \(.area_id), with \(.type) coordinates and a resolution of \(.dlon)° degrees (\(.CORDEX_domain))." +
        # a grid not in the domain tables (mapping/supplementary-grids.json)
        (if .source then " Not in the CORDEX domain tables. Source: \(.source)" else "" end)
    end;

. as $grids |
{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        geo: "http://www.opengis.net/ont/geosparql#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dcterms: "http://purl.org/dc/terms/",
        label: {"@id": "rdfs:label", "@language": "en"},
        name: "rdfs:label",
        comment: {"@id": "rdfs:comment", "@language": "en"},
        asWKT: "geo:asWKT",
        inScheme: {"@id": "skos:inScheme", "@type": "@id"},
        isConstituentOf: {"@id": "dul:isConstituentOf", "@type": "@id"},
        hasValuesOn: {"@id": "vds:hasValuesOn", "@type": "@id"},
        basedOnDimensionalSpace: {"@id": "vds:basedOnDimensionalSpace", "@type": "@id"},
        adoptsQuantization: {"@id": "vds:adoptsQuantization", "@type": "@id"},
        hasExactBoundingRegion: {"@id": "vds:hasExactBoundingRegion", "@type": "@id"},
        hasApproximateBoundingRegion: {"@id": "vds:hasApproximateBoundingRegion", "@type": "@id"},
        hasSelectedRegion: {"@id": "vds:hasSelectedRegion", "@type": "@id"},
        isSpecializationOn: {"@id": "vds:isSpecializationOn", "@type": "@id"},
        hasReferencePoint: {"@id": "vds:hasReferencePoint", "@type": "@id"},
        isPointOf: {"@id": "vds:isPointOf", "@type": "@id"},
        isRegionOf: {"@id": "vds:isRegionOf", "@type": "@id"}
    },
    "@graph": ([
        # The scheme of the domains (until release 2.0.0, a collection)
        {
            "@id": "\(cs)cordex/domains",
            "@type": "skos:ConceptScheme",
            label: "CORDEX domains",
            comment: "The geographic domains of CORDEX."
        }
    ] + [
        $grids[] |
        # Domain
        {
            "@id": domain,
            "@type": "dul:Concept",
            inScheme: "\(cs)cordex/domains",
            name: "CORDEX:\(.area_id)",
            comment: "CORDEX geographic domain for \(.domain) (\(.area_id))."
        },
        # Grid
        {
            "@id": "\(grid)/ds",
            "@type": "vds:FiniteDimensionalSpace",
            # (a dimensional space has values on itself)
            hasValuesOn: "\(grid)/ds",
            isConstituentOf: domain,
            name: "CORDEX:\(grid_key)",
            comment: grid_comment,
            basedOnDimensionalSpace: (if .type == "rotated" then rotated_space else wgs84 end),
            adoptsQuantization: [cordex_quantizations | .["@id"]],
            # (a projected grid: the region in longitude and latitude that its
            # points cover, which bounds it only approximately)
            (if .type == "projected" then "hasApproximateBoundingRegion" else "hasExactBoundingRegion" end): region
        },
        {
            "@id": "\(grid)/specialization",
            "@type": "vds:VariableSpecialization",
            isSpecializationOn: geodetic,
            hasSelectedRegion: region
        },
        # Discretization: cells of dlon degrees on both axes, and approximately
        # of their size in metres (cordex_quantizations)
        cordex_quantizations,
        # Bounding region
        if .type == "rotated" then
            {
                "@id": region,
                "@type": "vds:GeodeticRegion",
                isRegionOf: rotated_space,
                label: "Rectangular geodetic region \(coordinates) : \(.ur_lon)° \(.ur_lat)° on rotated coordinates (pole: \(.pollon)° \(.pollat)°)",
                comment: "Rectangular geodetic region comprised between lower left coordinates \(coordinates) and upper right coordinates \(.ur_lon)° \(.ur_lat)°, based on rotated coordinates from WGS84 (pole has coordinates \(.pollon)° \(.pollat)°).",
                asWKT: ("SRID=ROTATED_POLAR:\(.pollon) \(.pollat);\(polygon)" | wkt)
            },
            # Rotated dimensional space
            {
                "@id": rotated_space,
                "@type": ["vds:Continuum", "vds:BoundedDimensionalSpace"],
                hasValuesOn: rotated_space,
                basedOnDimensionalSpace: wgs84,
                hasReferencePoint: pole,
                label: "Rotated geodetic: pole \(.pollon)° \(.pollat)°",
                comment: "Rotated geodetic dimensional space, with polar coordinates \(.pollon)° \(.pollat)°, in reference to the World Geodetic System 1984 (WGS84)."
            },
            {
                "@id": pole,
                "@type": "vds:GeodeticPoint",
                isPointOf: wgs84,
                label: "Geodetic point \(.pollon)° \(.pollat)°",
                comment: "Geodetic point with longitude \(.pollon)° and latitude \(.pollat)°, in reference to the World Geodetic System 1984 (WGS84).",
                asWKT: ("POINT(\(.pollon) \(.pollat))" | wkt)
            }
        else
            {
                "@id": region,
                "@type": "vds:GeodeticRegion",
                isRegionOf: wgs84,
                label: "Rectangular geodetic region \(coordinates) : \(.ur_lon)° \(.ur_lat)°",
                comment: "Rectangular geodetic region comprised between lower left coordinates \(coordinates) and upper right coordinates \(.ur_lon)° \(.ur_lat)°, based on WGS84.",
                asWKT: (polygon | wkt)
            }
        end
    ] | unique)
}
