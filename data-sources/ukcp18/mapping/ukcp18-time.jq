import "./mapping/time" as TIME;


def str_to_interval:
    split("-") as $dates |
    ($dates[0] | TIME::normalize_date(false)) as $start_datetime |
    ($dates[1] | TIME::normalize_date(true)) as $end_datetime |
    TIME::interval($start_datetime; $end_datetime);

# the duration of a time slice of UKCP18 (e.g. 20y)
def str_to_duration:
    {
        "1y": "P1Y",
        "20y": "P20Y",
        "30y": "P30Y"
    }[.];

# The time of the datasets at a global warming level ($gwl, the IRI of the
# level, null for the others) has no position: each sample (land-prob) or
# member (land-derived) reaches the level at other dates, given by none of
# them (see DECISIONS.md, "Time"):
# - land-prob, at a level in a scenario: a climatology of the period of the
#   time slice (20y) in which each sample is at the level, by month or season
#   (one nominal year, 3000 or 3001, in the files), so the period of the time
#   slice, on the periodic grid of the climatologies of that period (mon-20y,
#   seas-20y);
# - land-derived, at 2 and 4 °C: 50 years (Gohar et al. 2018, "a 50 year time
#   series for each of the global warming levels"), with nominal dates in the
#   files (3001-3050, or 3015-3064 for the files on the standard calendar), so
#   an interval of 50 years, on the grid of their frequency.
def gwl_derived_duration: "P50Y";

def is_unpositioned($gwl):
    $gwl != null;

# the interval of a dataset: its dates, or, at a global warming level, an
# interval of its duration with no position
def dataset_to_interval($gwl):
    if is_unpositioned($gwl) then
        (
            if .date_interval then gwl_derived_duration
            else .time_slice_type | str_to_duration
            end
        ) as $duration |
        if $duration then TIME::unpositioned_interval($duration)
        else "[\(.id)] - No duration for the time at a global warming level, not mapped!" | debug | empty
        end
    elif .date_interval then
        .date_interval | str_to_interval
    else
        "[\(.id)] - No dates and no global warming level, not mapped!" | debug | empty
    end;

# the key of the temporal grid of a dataset (frequency_to_grid): its
# frequency, or, at a level in a scenario (land-prob), the climatology of its
# time slice at that frequency (e.g. mon-20y)
def grid_key($gwl):
    if is_unpositioned($gwl) and (.date_interval | not) then
        "\(.frequency)-\(.time_slice_type)"
    else
        .frequency
    end;

# the temporal grid of a frequency of UKCP18 (the step, and for the
# climatologies the period and the step in the period)
def frequency_to_grid:
    (
        {
            regular: {
                type: "RegularBinning",
                instances: {
                    "1hr": "PT1H",
                    "3hr": "PT3H",
                    day: "P1D",
                    mon: "P1M",
                    seas: "P3M",
                    ann: "P1Y",
                    "ann-20y": "P20Y",
                    "ann-30y": "P30Y"
                }
            },
            "regular-periodic": {
                type: "RegularPeriodicBinning",
                instances: {
                    "mon-20y": {
                        in_period_step: "P1M",
                        period: "P1Y",
                        step: "P20Y"
                    },
                    "mon-30y":  {
                        in_period_step: "P1M",
                        period: "P1Y",
                        step: "P30Y"
                    },
                    "seas-20y":  {
                        in_period_step: "P3M",
                        period: "P1Y",
                        step: "P20Y"
                    },
                    "seas-30y":  {
                        in_period_step: "P3M",
                        period: "P1Y",
                        step: "P30Y"
                    }
                }
            }
        } |
        to_entries | [
            .[] |
            .key as $grid_type | .value |
            .type as $class | .instances | to_entries | .[] |
            .value |=
                if isempty(. | strings) | not then {
                    step: .,
                    period: null,
                    in_period_step: null
                } end + {
                    $grid_type,
                    $class
                }
        ] | from_entries
    ) as $frequency_map |

    $frequency_map[.];

# the time of a dataset (a file): its temporal grid on its interval
def dataset_to_variable($interval; $gwl):
    (grid_key($gwl) | frequency_to_grid) as $grid |
    TIME::variable($interval; $grid);

# the interval of the series of a dataset: from the start of its first file to
# the end of the last one ($span, [<start>, <end>], see series-spans.jq), or, at a
# global warming level, that of the dataset ($interval: a duration, with no
# position). The time of the series is its temporal grid on this interval
# (dataset_to_variable)
def dataset_to_series_interval($interval; $gwl; $span):
    if is_unpositioned($gwl) then $interval
    else $span // error("[\(.id)] - No span of its series") | TIME::interval(.[0]; .[1])
    end;

# def fill_in_time:
#     .time_variable = dataset_to_variable |
#     .time_specialization = (.date_interval | specialization);

