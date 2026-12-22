# Time spanned by the UKCP18 series (input, read with -n: the metadata of the
# datasets, as the lines of data/ceda_ukcp18_metadata.jsonl): an object with,
# for each series with dates, the interval from the start of its first file to
# the end of the last one ([<start>, <end>], date-times), by the id of its
# files without their dates (IDS::undated_id).
#
# The only step on all the datasets together, before their mapping (one at a
# time, datasets.jq, --slurpfile series_spans). Run from data-sources/ukcp18.

import "./mapping/ukcp18-ids" as IDS;
import "./mapping/time" as TIME;

reduce (
    inputs |
    select(.collection != "marine-sim") |
    .id |
    IDS::id_dates as $dates |
    select($dates != null) |
    # (as date-times: some series have files with dates to the month and others
    # to the day)
    ($dates | split("-")) as [$start, $end] |
    {id: IDS::undated_id, start: ($start | TIME::normalize_date(false)), end: ($end | TIME::normalize_date(true))}
) as {$id, $start, $end} (
    {};
    .[$id] |= if . == null then [$start, $end] else [([.[0], $start] | min), ([.[1], $end] | max)] end
)
