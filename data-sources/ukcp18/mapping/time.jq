import "./mapping/utils" as UTILS;
include "durations";

def is_leap_year:
    . % 4 == 0 and (. % 100 !=0 or . % 400 == 0);

def days_in_month($year):
    [31,28,31,30,31,30,31,31,30,31,30,31] as $days_by_month |
    if . == 2 and ($year | is_leap_year) then 29
    else $days_by_month[. - 1]
    end;

def date_add_day:
    .year as $year |
    (.month | days_in_month($year)) as $days_in_month |
    .day += 1 |
    if .day > $days_in_month then
        .day = 1 |
        .month += 1 |
        if .month > 12 then
            .month = 1 |
            .year += 1
        end
    end;

def number_tostring($digits):
    tostring |
    "0" * ([$digits - length, 0] | max) + .;

def datetime_string:
    "\(.year | number_tostring(4))-\(.month | number_tostring(2))-\(.day | number_tostring(2))T00:00:00Z";

def normalize_date($roundUp):
    (.[0:4] | tonumber) as $year |
    (
        if length > 4 then
            (.[4:6] | tonumber) as $month |
            if length > 6 then 
                (.[6:8] | tonumber) as $day |
                {$year, $month, $day} |
                if $roundUp then date_add_day end
            else
                {
                    year: $year | if $roundUp and $month == 12 then . + 1 end,
                    month: $month | if $roundUp then (if . == 12 then 1 else . + 1 end) end,
                    day: 1
                }
            end
        else
            {
                year: $year | if $roundUp then . + 1 end,
                month: 1,
                day: 1
            }
        end
    ) |
    datetime_string;

def grid_type_id:
    [.grid_type, .step, .period, .in_period_step | strings] | join("/");

# A dimensional space, a variable with values on itself (VDS)
def on_itself: .has_values_on = ."@id";

def quantization($grid):
    ($grid | grid_type_id) as $grid_type_id |
    {
        grid: $grid,
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/\($grid_type_id)",
        based_on_ds: {
            "@id": "dimension:time" # xsd:duration
        },
        # (of the whole time, so unbounded)
        "@type": [@uri "https://w3id.org/vds/\($grid.class)", "vds:UnboundedDimensionalSpace"],
        resolution_value: $grid.step,
        period_value: $grid.period,
        in_period_resolution_value: $grid.in_period_step
    } |
    on_itself;

# a temporal grid with no bounding region: the time of a series, which spans
# the intervals of its files. In the Gregorian calendar, or, for the series
# whose files are on intervals with no position (unpositioned_interval), in
# time ($positioned false)
def unbounded_variable($grid; $positioned):
    if $positioned then
        {
            "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantized/\($grid | grid_type_id)",
            based_on_ds: {"@id": "time:gregorian"}
        }
    else
        {
            "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/quantized/\($grid | grid_type_id)",
            based_on_ds: {"@id": "dimension:time"}
        }
    end + {
        "@type": ["vds:DiscreteDimensionalSpace", "vds:UnboundedDimensionalSpace"],
        discretization: quantization($grid)
    } |
    on_itself;

def unbounded_variable($grid):
    unbounded_variable($grid; true);

def variable($interval; $grid):
    {
        "@id": "\($interval."@id")/quantized/\($grid | grid_type_id)",
        "@type": "vds:FiniteDimensionalSpace",
        # in the Gregorian calendar if the interval has a start (and an end),
        # in time if it has no position (unpositioned_interval)
        based_on_ds: {
            "@id": (if $interval.start_datetime then "time:gregorian" else "dimension:time" end)
        },
        discretization: quantization($grid),
        exact_bounding_region: $interval."@id"
    } |
    on_itself;

def interval($start_datetime; $end_datetime):
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/\($start_datetime)-\($end_datetime)",
        "@type": "vds:TemporalInterval",
        $start_datetime,
        $end_datetime,
        duration_value: duration_between($start_datetime; $end_datetime),
        label: "Time interval \($start_datetime) - \($end_datetime)",
        comment: "Time interval starting at date time \($start_datetime) and ending at date time \($end_datetime)."
    };

# an interval of time of a duration (an xsd:duration of years, e.g. P20Y)
# with no position: a region of time (dimension:time), not of the Gregorian
# calendar, with its duration and no start and end. One for each duration: the
# context that places it (e.g. a global warming level, which each sample or
# member of an ensemble reaches at other dates) is given by the dataset whose
# time it bounds, not by the interval
def unpositioned_interval($duration):
    ($duration | capture("^P(?<years>[0-9]+)Y$").years // null) as $years |
    (if $years then "\($years) years" else $duration end) as $duration_label |
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/regions/\($duration)",
        "@type": "vds:TemporalInterval",
        duration_value: $duration,
        label: "Time interval of \($duration_label)",
        comment: "Time interval of \($duration_label), with no position in time (no start and end): the dataset whose time it bounds gives what places it, e.g. a global warming level."
    };

def specialization:
    {
        "@id": "\(."@id")/specialization",
        "@type": "vds:VariableSpecialization",
        specialization_on: {
            "@id": "dimension:time"
        },
        selected_region: .
    };

# def fill_in_time:
#     .time_variable = dataset_to_variable |
#     .time_specialization = (.date_interval | specialization);

