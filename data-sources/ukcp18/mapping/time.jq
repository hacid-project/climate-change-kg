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
        "@type": "vds:TemporalInterval",
        $start_datetime,
        $end_datetime,
        label: "Time interval \($start_datetime) - \($end_datetime)",
        coment: "Time interval starting at date time \($start_datetime) and ending at date time \($end_datetime)."
    };

# the interval of the datasets at a global warming level in a scenario
# (land-prob), whose metadata give no dates: one for all the levels and
# scenarios, with made-up dates (from 0000-01-01). Still a vds:TemporalRegion,
# and flagged by the validation (shape:TemporalRegion), until their modelling
# is decided (see DECISIONS.md)
def mobile_interval($duration):
    (
        $duration |
        capture("P((?<years>[0-9]+)Y)?((?<months>[0-9]+)M)?((?<days>[0-9]+)D)?") |
        with_entries(.value |= if . then tonumber else 0 end) |
        { year: .years, month: .months + 1, day: .days + 1 } |
        datetime_string
    ) as $end_datetime |
    {
        "@id": "https://w3id.org/climate-change-kg/data/dimensions/time/reference-frames/gregorian/mobile-regions/\($duration)",
        "@type": "vds:TemporalRegion",
        start_datetime: "0000-01-01T00:00:00Z",
        $end_datetime,
        label: "Mobile temporal interval with duration \($duration)",
        coment: "Time interval with no fixed starting date time and a duration of \($duration)."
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

