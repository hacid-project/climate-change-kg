PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX dul: <http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#>
PREFIX vds: <https://w3id.org/vds/>
PREFIX cliso: <https://w3id.org/cliso/>
PREFIX dimension: <https://w3id.org/climate-change-kg/data/dimensions/>
PREFIX time: <https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/>

INSERT {
    GRAPH ?simulationGraph {
        ?simulationOutput
            vds:dependsOnVariable ?simulationTemporalGrid;
            vds:isSpecializedAccordingTo ?simulationTemporalSpecialization.
        # (a dimensional space has values on itself)
        ?simulationTemporalGrid a vds:FiniteDimensionalSpace;
            vds:hasValuesOn ?simulationTemporalGrid;
            vds:basedOnDimensionalSpace time:gregorian;
            vds:hasExactBoundingRegion ?simulationTemporalRegion;
            vds:adoptsQuantization ?simulationQuantization.
        ?simulationTemporalSpecialization a vds:VariableSpecialization;
            vds:isSpecializationOn dimension:time;
            vds:hasSelectedRegion ?simulationTemporalRegion.
        ?simulationTemporalRegion a vds:TemporalInterval;
            rdfs:label ?simulationTemporalRegionLabel;
            rdfs:comment ?simulationTemporalRegionComment;
            vds:hasStartDateTime ?simulationStartTime;
            vds:hasEndDateTime ?simulationEndTime;
            vds:hasDurationValue ?simulationDuration.
        ?simulationQuantization
#            a ?finestTemporalQuantizationType;
            a vds:SimpleRegularBinning, vds:UnboundedDimensionalSpace;
            vds:hasValuesOn ?simulationQuantization;
            vds:hasResolutionValue ?minResolution.
#           vds:hasPeriodValue ?minGridPeriod.
    }
}
WHERE {
    {
        SELECT
            ?simulationGraph ?simulationOutput
            (MIN(?startTime) AS ?simulationStartTime)
            (MAX(?endTime)AS ?simulationEndTime) 
#            (MAX(?quantizationTypeId) AS ?mostFineGrainedQuantizationTypeId)
            # The finest resolution: the durations are not ordered in SPARQL
            # (MIN gives an arbitrary one), so the minimum is taken on a key
            # that sorts as their approximate length in seconds. A quantization
            # without resolution (e.g. a periodic one) has the key "none",
            # which sorts last: MIN gives no value at all if the expression is
            # unbound for a solution of the group
            (MIN(COALESCE(?resolutionKey, "none")) AS ?minResolutionKey)
#            (MIN(?gridPeriod) AS ?minGridPeriod)
        WHERE {
	        # (the simulations, and the statistical downscalings, which are not
	        # simulations: their runs and ensembles, see
	        # data-sources/cordex-cmip5/DECISIONS.md)
	        { ?simulation rdf:type/rdfs:subClassOf cliso:Simulation }
	        UNION
	        { ?simulation rdf:type cliso:StatisticalDownscaling }
            GRAPH ?simulationGraph {
                ?simulation vds:hasOutput ?simulationOutput
            }
            # (the datasets and files below the outputs; a CMIP5 series is part of
            # its datasets, or overlaps them, which hold the temporal grid)
            ?simulationOutput dul:hasComponent+/(^dul:hasPart|^dul:overlaps)?/vds:dependsOnVariable ?temporalDS.
            ?temporalDS
                vds:basedOnDimensionalSpace+ dimension:time;
                vds:hasExactBoundingRegion [
                    vds:hasStartDateTime ?startTime;
                    vds:hasEndDateTime ?endTime
                ];
                vds:adoptsQuantization ?quantization.
            ?quantization a ?quantizationType.
            OPTIONAL {
                ?quantization vds:hasResolutionValue ?resolution.
                BIND(STR(?resolution) AS ?duration)
                BIND(
                    COALESCE(xsd:integer(REPLACE(?duration, "^P([0-9]+)Y.*$", "$1")), 0) * 31556952 +
                    COALESCE(xsd:integer(REPLACE(?duration, "^P([0-9]+Y)?([0-9]+)M.*$", "$2")), 0) * 2629746 +
                    COALESCE(xsd:integer(REPLACE(?duration, "^P([0-9]+Y)?([0-9]+M)?([0-9]+)D.*$", "$3")), 0) * 86400 +
                    COALESCE(xsd:integer(REPLACE(?duration, "^.*T([0-9]+)H.*$", "$1")), 0) * 3600 +
                    COALESCE(xsd:integer(REPLACE(?duration, "^.*T([0-9]+H)?([0-9]+)M.*$", "$2")), 0) * 60 +
                    COALESCE(xsd:integer(REPLACE(?duration, "^.*T([0-9]+H)?([0-9]+M)?([0-9]+)S$", "$3")), 0)
                    AS ?seconds
                )
                BIND(CONCAT(SUBSTR("000000000000", STRLEN(STR(?seconds)) + 1), STR(?seconds), " ", ?duration) AS ?resolutionKey)
            }.
#                OPTIONAL {?quantization vds:hasPeriodValue ?gridPeriod}.
            VALUES (?quantizationType ?quantizationTypeId) {
                (vds:SimpleRegularBinning 'regular')
                (vds:SinglePeriodicBinning 'periodic')
                (vds:RegularPeriodicBinning 'regular-periodic')
                (vds:SingleBinBinning 'constant')
            }.
            FILTER NOT EXISTS {
                ?simulationOutput vds:dependsOnVariable [
                    vds:basedOnDimensionalSpace+ dimension:time;
                    vds:hasExactBoundingRegion ?simulationTemporalRegion
                ]
            }
        }
        GROUP BY ?simulationGraph ?simulationOutput
    }
    BIND(IF(?minResolutionKey != "none", STRDT(STRAFTER(?minResolutionKey, " "), xsd:duration), ?none) AS ?minResolution)
    BIND(CONCAT(STR(?simulationStartTime), " ", STR(?simulationEndTime)) AS ?simInterval)
    BIND("(.*) (.*)" AS ?re)
    BIND(
        IRI(REPLACE(?simInterval, ?re,
            "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/$1-$2"
        )) AS ?simulationTemporalRegion
    ).
    BIND(
        STRLANG(REPLACE(?simInterval, ?re,
            "Time interval $1 - $2"
        ), "en") AS ?simulationTemporalRegionLabel
    ).
    BIND(
        STRLANG(REPLACE(?simInterval, ?re,
            "Time interval starting at date time $1 and ending at date time $2."
        ), "en") AS ?simulationTemporalRegionComment
    ).
    BIND(
        IRI(REPLACE(?simInterval, ?re,
            "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/$1-$2/specialization"
        )) AS ?simulationTemporalSpecialization
    ).
    # Without a resolution (no component with a regular temporal grid), the
    # output has only its temporal region and specialization: the grid and its
    # quantization are left unbound, and their triples are not inserted
    BIND(
        CONCAT(
#            ?mostFineGrainedQuantizationTypeId,
            'regular',
            CONCAT ('/', STR(?minResolution))
#            COALESCE(CONCAT ('/', STR(?minGridPeriod)), '')
        ) AS ?gridTypeId
    ).
    # The temporal grid has the IRI given by the mappings to the grid of the
    # same region and quantization (<region>/quantized/<quantization>, see
    # temporal_iris in data-sources/cmip5/mapping/esgf.jq), so that it is the
    # same node
    BIND(
        IRI(
            CONCAT(
                REPLACE(
                    ?simInterval, ?re,
                    "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/$1-$2/quantized/"
                ),
                ?gridTypeId
            )
        ) AS ?simulationTemporalGrid
    ).
    BIND(
        IRI(
            CONCAT(
                "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/",
                ?gridTypeId
            )
        ) AS ?simulationQuantization
    ).

    # The duration of the interval: the difference between its end and its start
    # in the Gregorian calendar, in years, months, days, hours, minutes and
    # seconds, borrowing as in a subtraction, as the mappings give it to theirs
    # (data-sources/units/mapping/durations.jq)
    BIND(SECONDS(?simulationEndTime) - SECONDS(?simulationStartTime) AS ?seconds0)
    BIND(IF(?seconds0 < 0, 1, 0) AS ?borrowMinute)
    BIND(?seconds0 + 60 * ?borrowMinute AS ?seconds)

    BIND(MINUTES(?simulationEndTime) - MINUTES(?simulationStartTime) - ?borrowMinute AS ?minutes0)
    BIND(IF(?minutes0 < 0, 1, 0) AS ?borrowHour)
    BIND(?minutes0 + 60 * ?borrowHour AS ?minutes)

    BIND(HOURS(?simulationEndTime) - HOURS(?simulationStartTime) - ?borrowHour AS ?hours0)
    BIND(IF(?hours0 < 0, 1, 0) AS ?borrowDay)
    BIND(?hours0 + 24 * ?borrowDay AS ?hours)

    # the days of the month before the month of the end
    BIND(IF(MONTH(?simulationEndTime) = 1, 12, MONTH(?simulationEndTime) - 1) AS ?previousMonth)
    BIND(IF(MONTH(?simulationEndTime) = 1, YEAR(?simulationEndTime) - 1, YEAR(?simulationEndTime)) AS ?previousMonthYear)
    BIND(
        FLOOR(?previousMonthYear / 4) * 4 = ?previousMonthYear &&
        (FLOOR(?previousMonthYear / 100) * 100 != ?previousMonthYear || FLOOR(?previousMonthYear / 400) * 400 = ?previousMonthYear)
        AS ?leapYear
    )
    BIND(
        IF(?previousMonth = 2, IF(?leapYear, 29, 28), IF(?previousMonth IN (4, 6, 9, 11), 30, 31))
        AS ?daysInPreviousMonth
    )
    BIND(DAY(?simulationEndTime) - DAY(?simulationStartTime) - ?borrowDay AS ?days0)
    BIND(IF(?days0 < 0, 1, 0) AS ?borrowMonth)
    BIND(?days0 + ?daysInPreviousMonth * ?borrowMonth AS ?days)

    BIND(MONTH(?simulationEndTime) - MONTH(?simulationStartTime) - ?borrowMonth AS ?months0)
    BIND(IF(?months0 < 0, 1, 0) AS ?borrowYear)
    BIND(?months0 + 12 * ?borrowYear AS ?months)

    BIND(YEAR(?simulationEndTime) - YEAR(?simulationStartTime) - ?borrowYear AS ?years)

    BIND(
        CONCAT(
            "P",
            IF(?years > 0, CONCAT(STR(?years), "Y"), ""),
            IF(?months > 0, CONCAT(STR(?months), "M"), ""),
            IF(?days > 0, CONCAT(STR(?days), "D"), ""),
            IF(
                ?hours > 0 || ?minutes > 0 || ?seconds > 0,
                CONCAT(
                    "T",
                    IF(?hours > 0, CONCAT(STR(?hours), "H"), ""),
                    IF(?minutes > 0, CONCAT(STR(?minutes), "M"), ""),
                    IF(?seconds > 0, CONCAT(STR(?seconds), "S"), "")
                ),
                ""
            )
        )
        AS ?lexical
    )
    # (none if it cannot be computed so, a negative number of days: the validation
    # reports it, shape:TemporalInterval)
    BIND(IF(?days >= 0, STRDT(IF(?lexical = "P", "PT0S", ?lexical), xsd:duration), ?none) AS ?simulationDuration)
}
