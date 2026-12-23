# Duration of an interval between two instants, shared by the mappings of the
# datasets (CMIP5, CORDEX-CMIP5, UKCP18), so that the intervals with the same
# start and end have the same duration (vds:hasDurationValue).
#
# The duration is the difference between the end and the start in the Gregorian
# calendar, in years, months, days, hours, minutes and seconds, borrowing as in
# a subtraction (a day borrowed is a day of the month before the month of the
# end), e.g. P20Y, P94Y11M30D. The same computation is in
# consolidation/simTimeCoverage-local.ru, for the intervals made there.

def _is_leap_year: . % 4 == 0 and (. % 100 != 0 or . % 400 == 0);

# Days of the month before the month of a date ({year, month})
def _days_of_previous_month:
    (if .month == 1 then {year: (.year - 1), month: 12} else {year, month: (.month - 1)} end) |
    if .month == 2 and (.year | _is_leap_year) then 29
    else [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][.month - 1]
    end;

def _datetime_parts:
    capture("^(?<year>[0-9]{4})-(?<month>[0-9]{2})-(?<day>[0-9]{2})T(?<hour>[0-9]{2}):(?<minute>[0-9]{2}):(?<second>[0-9]{2})Z$") |
    map_values(tonumber);

# xsd:duration from $start to $end (xsd:dateTime in UTC, YYYY-MM-DDThh:mm:ssZ);
# null if one of them is null, or if the difference cannot be computed so (the
# month before that of the end is shorter than the day of the start, e.g. from
# January 31st to March 1st: the validation reports the interval without a
# duration, shape:TemporalInterval); an error if they are in another format or the end
# is before the start
def duration_between($start; $end):
    if $start == null or $end == null then null
    elif $end < $start then error("interval ending before its start: \($start) - \($end)")
    else
        (first($start | _datetime_parts) // error("not a dateTime in UTC: \($start)")) as $s |
        (first($end | _datetime_parts) // error("not a dateTime in UTC: \($end)")) as $e |
        {
            year: ($e.year - $s.year), month: ($e.month - $s.month), day: ($e.day - $s.day),
            hour: ($e.hour - $s.hour), minute: ($e.minute - $s.minute), second: ($e.second - $s.second)
        } |
        if .second < 0 then .second += 60 | .minute -= 1 end |
        if .minute < 0 then .minute += 60 | .hour -= 1 end |
        if .hour < 0 then .hour += 24 | .day -= 1 end |
        if .day < 0 then .day += ($e | _days_of_previous_month) | .month -= 1 end |
        if .month < 0 then .month += 12 | .year -= 1 end |
        def part($n; $unit): if $n > 0 then "\($n)\($unit)" else "" end;
        if .day < 0 then null
        else
            (part(.year; "Y") + part(.month; "M") + part(.day; "D")) as $date |
            (part(.hour; "H") + part(.minute; "M") + part(.second; "S")) as $time |
            if $date == "" and $time == "" then "PT0S"
            else "P" + $date + (if $time == "" then "" else "T" + $time end)
            end
        end
    end;
