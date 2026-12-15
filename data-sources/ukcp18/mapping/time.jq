import "./mapping/utils" as UTILS;

def is_leap_year:
    . % 4 == 0 and (. % 100 !=0 or . % 400 == 0);

def days_in_month($year):
    [31,28,31,30,31,30,31,31,30,31,30,31] as $days_by_month |
    if . == 1 and ($year | is_leap_year) then 29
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
                    month: $month | if $roundUp and $month < 12 then . + 1 end,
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

def quantization($grid):
    ($grid | grid_type_id) as $grid_type_id |
    {
        grid: $grid,
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantizations/\($grid_type_id)",
        based_on_ds: {
            "@id": "dimension:time" # xsd:duration
        },
        "@type":  @uri "https://w3id.org/vds/\($grid.class)",
        resolution_value: $grid.step,
        period_value: $grid.period,
        in_period_resolution_value: $grid.in_period_step
    };

# the Gregorian calendar on a temporal grid, with no bounding region: the time
# of a series, which spans the intervals of its files
def unbounded_variable($grid):
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/quantized/\($grid | grid_type_id)",
        "@type": "vds:DimensionalSpace",
        based_on_ds: {
            "@id": "time:gregorian"
        },
        discretization: quantization($grid)
    };

def variable($interval; $grid):
    {
        "@id": "\($interval."@id")/quantized/\($grid | grid_type_id)",
        "@type": "vds:DimensionalSpace",
        based_on_ds: {
            "@id": "time:gregorian"
        },
        discretization: quantization($grid),
        exact_bounding_region: $interval."@id"
    };

def interval($start_datetime; $end_datetime):
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/regions/\($start_datetime)-\($end_datetime)",
        "@type": "vds:TemporalRegion",
        $start_datetime,
        $end_datetime,
        label: "Time interval \($start_datetime) - \($end_datetime)",
        coment: "Time interval starting at date time \($start_datetime) and ending at date time \($end_datetime)."
    };

# the period of a duration in which global warming is at a level in a scenario
# (e.g. the 20 years of the probabilistic projections of UKCP18 at a level in a
# scenario): a temporal interval (vds:TemporalInterval) of which only the
# duration (vds:hasDurationValue) is given, not the start and the end
# ($scenario, $gwl: the IRIs of the scenario and of the level; $duration: an
# xsd:duration of years, e.g. P20Y). It replaces the mobile interval of the
# duration up to release 4.3.0 (deprecated_mobile_interval_iri), one for all the
# levels and scenarios, with made-up dates (from 0000-01-01)
def warming_level_period($scenario; $gwl; $duration):
    ($scenario | split("/") | last) as $scenario_name |
    ($gwl | split("/") | last) as $gwl_name |
    ($duration | capture("^P(?<years>[0-9]+)Y$").years // null) as $years |
    (if $years then "\($years) years" else $duration end) as $duration_label |
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/gwl-periods/\($scenario_name)/\($gwl_name)/\($duration)",
        "@type": "vds:TemporalInterval",
        duration_value: $duration,
        label: "Period of \($duration_label) at \($gwl_name) in \($scenario_name)",
        comment: "Period of \($duration_label) in which global warming is at the level \($gwl_name) in the scenario \($scenario_name): its duration is given, not its start and end."
    };

# the IRI of the mobile interval of a duration up to release 4.3.0, deprecated
def deprecated_mobile_interval_iri($duration):
    "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/mobile-regions/\($duration)";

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

