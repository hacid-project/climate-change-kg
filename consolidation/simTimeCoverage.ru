PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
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
        ?simulationTemporalGrid a vds:DimensionalSpace;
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
            vds:hasEndDateTime ?simulationEndTime.
        ?simulationQuantization
#            a ?finestTemporalQuantizationType;
            a vds:SimpleRegularBinning;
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
            (MIN(?resolution) AS ?minResolution)
#            (MIN(?gridPeriod) AS ?minGridPeriod)
        WHERE {
            ?simulation a cliso:Simulation.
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
            OPTIONAL {?quantization vds:hasResolutionValue ?resolution}.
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
    BIND(
        CONCAT(
#            ?mostFineGrainedQuantizationTypeId,
            'regular',
            COALESCE(CONCAT ('/', STR(?minResolution)), '')
#            COALESCE(CONCAT ('/', STR(?minGridPeriod)), '')
        ) AS ?gridTypeId
    ).
    BIND(
        IRI(
            CONCAT(
                REPLACE(
                    ?simInterval, ?re,
                    "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/$1-$2/"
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
    # VALUES (?finestTemporalQuantizationType ?mostFineGrainedQuantizationTypeId) {
    #     (vds:RollingRegularGrid 'rolling')
    #     (vds:PeriodicRegularGrid 'periodic')
    #     (vds:ConstantDimensionalSpace 'constant')
    # }.
}
