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

# the interval of a dataset: its dates or, for a dataset at a global warming
# level in a scenario (land-prob, e.g. gwl2.0 in rcp85), whose metadata give no
# dates, the period of its time slice (20 years) at that level in that scenario
# (see DECISIONS.md); none for any other dataset, which is not mapped
# ($scenario, $gwl: the IRIs of its scenario and of its level, or null; they
# are given by datasets.jq, as simulations.jq imports this module)
def dataset_to_interval($scenario; $gwl):
    if .date_interval then
        .date_interval | str_to_interval
    else
        (.time_slice_type | str_to_duration) as $duration |
        if $scenario and $gwl and $duration then
            TIME::warming_level_period($scenario; $gwl; $duration)
        else
            "[\(.id)] - No dates, and no global warming level in a scenario with a time slice, not mapped!" | debug | empty
        end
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
def dataset_to_variable($interval):
    (.frequency | frequency_to_grid) as $grid |
    TIME::variable($interval; $grid);

# the time of a series: the temporal grid of its frequency, with no interval
# (the series spans the intervals of its files)
def dataset_to_series_variable:
    (.frequency | frequency_to_grid) as $grid |
    TIME::unbounded_variable($grid);

# def fill_in_time:
#     .time_variable = dataset_to_variable |
#     .time_specialization = (.date_interval | specialization);

