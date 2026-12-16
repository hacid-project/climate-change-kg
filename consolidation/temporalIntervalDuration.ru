# The duration of each temporal interval with a start and an end
# (vds:hasDurationValue, an xsd:duration), in the graphs where it has them: the
# difference between its end and its start in the Gregorian calendar, in years,
# months, days, hours, minutes and seconds, borrowing as in a subtraction (a
# day borrowed is a day of the month before the month of the end), e.g. P20Y,
# P94Y11M30D. The intervals with no position (dimensions/time/regions/...) have
# their duration from the mappings, and no start and end. Run after the updates
# that make intervals (simTimeCoverage-local.ru). The times of the KG are all at
# 00:00:00Z: an interval whose difference cannot be computed so (a negative
# part) is left without a duration, and the validation reports it
# (shape:TemporalInterval).

PREFIX vds: <https://w3id.org/vds/>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>

INSERT {
    GRAPH ?graph {
        ?interval vds:hasDurationValue ?duration
    }
}
WHERE {
    GRAPH ?graph {
        ?interval
            vds:hasStartDateTime ?start;
            vds:hasEndDateTime ?end.
    }
    FILTER NOT EXISTS { ?interval vds:hasDurationValue ?anyDuration }

    BIND(SECONDS(?end) - SECONDS(?start) AS ?seconds0)
    BIND(IF(?seconds0 < 0, 1, 0) AS ?borrowMinute)
    BIND(?seconds0 + 60 * ?borrowMinute AS ?seconds)

    BIND(MINUTES(?end) - MINUTES(?start) - ?borrowMinute AS ?minutes0)
    BIND(IF(?minutes0 < 0, 1, 0) AS ?borrowHour)
    BIND(?minutes0 + 60 * ?borrowHour AS ?minutes)

    BIND(HOURS(?end) - HOURS(?start) - ?borrowHour AS ?hours0)
    BIND(IF(?hours0 < 0, 1, 0) AS ?borrowDay)
    BIND(?hours0 + 24 * ?borrowDay AS ?hours)

    # the days of the month before the month of the end
    BIND(IF(MONTH(?end) = 1, 12, MONTH(?end) - 1) AS ?previousMonth)
    BIND(IF(MONTH(?end) = 1, YEAR(?end) - 1, YEAR(?end)) AS ?previousMonthYear)
    BIND(
        FLOOR(?previousMonthYear / 4) * 4 = ?previousMonthYear &&
        (FLOOR(?previousMonthYear / 100) * 100 != ?previousMonthYear || FLOOR(?previousMonthYear / 400) * 400 = ?previousMonthYear)
        AS ?leapYear
    )
    BIND(
        IF(?previousMonth = 2, IF(?leapYear, 29, 28), IF(?previousMonth IN (4, 6, 9, 11), 30, 31))
        AS ?daysInPreviousMonth
    )
    BIND(DAY(?end) - DAY(?start) - ?borrowDay AS ?days0)
    BIND(IF(?days0 < 0, 1, 0) AS ?borrowMonth)
    BIND(?days0 + ?daysInPreviousMonth * ?borrowMonth AS ?days)

    BIND(MONTH(?end) - MONTH(?start) - ?borrowMonth AS ?months0)
    BIND(IF(?months0 < 0, 1, 0) AS ?borrowYear)
    BIND(?months0 + 12 * ?borrowYear AS ?months)

    BIND(YEAR(?end) - YEAR(?start) - ?borrowYear AS ?years)

    FILTER(?years >= 0 && ?days >= 0)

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
    BIND(STRDT(IF(?lexical = "P", "PT0S", ?lexical), xsd:duration) AS ?duration)
}
