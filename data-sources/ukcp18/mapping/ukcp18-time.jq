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
#   slice, on the periodic grid of the months or seasons of the year (mon-gwl,
#   seas-gwl);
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
# frequency, with (see DECISIONS.md, "Time"):
# - the time slice of the climatologies of land-prob (e.g. mon-20y), which their
#   metadata give apart (time_slice_type), as in the frequency of the other
#   collections;
# - at a global warming level in a scenario (land-prob), the climatology of the
#   single period in which each sample is at the level (e.g. mon-gwl);
# - for the North Atlantic Oscillation index of the winter, naodjf, its season
def grid_key($gwl):
    if is_unpositioned($gwl) and (.date_interval | not) then
        "\(.frequency)-gwl"
    elif .collection == "land-prob" and (.time_slice_type | IN("20y", "30y")) then
        "\(.frequency)-\(.time_slice_type)"
    elif .variable == "naodjf" then
        "\(.frequency)-djf"
    else
        .frequency
    end;

# the temporal grid of a frequency of UKCP18: the distance between the starts
# of its bins (step) and the length of the span each has the values of
# (window_length), and for the climatologies by month or season the period and
# the step in the period
def frequency_to_grid:
    # bins one after the other
    def steps($step): {$step, window_length: $step};
    # climatologies of periods of a length, one every 10 years (the ones of a
    # file overlap: 2009-2029, 2019-2039...)
    def climatology($window_length): {step: "P10Y", $window_length};
    # by month or season of the year
    def of_year($in_period_step): . + {period: "P1Y", $in_period_step};
    {
        "1hr": steps("PT1H"),
        "3hr": steps("PT3H"),
        day: steps("P1D"),
        mon: steps("P1M"),
        seas: steps("P3M"),
        ann: steps("P1Y"),
        # a winter (December to February) of each year
        "ann-djf": {step: "P1Y", window_length: "P3M"},
        "ann-20y": climatology("P20Y"),
        "ann-30y": climatology("P30Y"),
        "mon-20y": (climatology("P20Y") | of_year("P1M")),
        "mon-30y": (climatology("P30Y") | of_year("P1M")),
        "seas-20y": (climatology("P20Y") | of_year("P3M")),
        "seas-30y": (climatology("P30Y") | of_year("P3M")),
        # on a single period, the interval of the dataset
        "mon-gwl": ({} | of_year("P1M")),
        "seas-gwl": ({} | of_year("P3M"))
    }[.] |
    values |
    {step: null, window_length: null, period: null, in_period_step: null} + . |
    if .period then
        .grid_type = "regular-periodic" | .class = "RegularPeriodicBinning"
    else
        .grid_type = "regular" | .class = "SimpleRegularBinning"
    end;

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

