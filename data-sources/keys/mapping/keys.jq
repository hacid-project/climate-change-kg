# IRIs, notations and labels of the entities the KG composes (simulations,
# ensembles, downscalings, products, experiments, their outputs and series):
# Matrix IRIs, `<kind>;<key>=<value>;...`, with the keys in one fixed order,
# see data-sources/keys/DECISIONS.md.
#
# The input of the functions is an object of keys (those of keys_order, or of
# series_keys_order for a series), with string values; null or missing keys
# are not written. Keys not in the order are an error.
#
# No dependencies: include it ("include \"keys\";") with data-sources/keys/mapping
# in the library path (-L).

# Namespace of the IRIs
def keys_ns: "https://w3id.org/climate-change-kg/data/";

# The keys of a simulation, downscaling, product or experiment, in their order
def keys_order:
    ["project", "collection", "domain", "institution", "driving_source", "driving_variant",
     "source", "version", "experiment", "gwl", "variant", "member"];

# The keys of a series, in their order
def series_keys_order:
    ["table", "variable", "frequency", "domain", "grid", "return_period", "method", "baseline", "period"];

# The kinds of the first segment
def keys_kinds: ["simulation", "downscaling", "projection", "experiment"];

# A segment: <name>;<key>=<value>;... (input: the keys)
def _keys_segment($name; $order):
    . as $keys |
    ([keys[] | . as $k | select(($order | index($k)) == null)]) as $unknown |
    if $unknown != [] then error("keys: unknown keys \($unknown) for \($name)") else . end |
    [$name, ($order[] as $k | $keys[$k] | select(. != null and . != "") | "\($k)=\(tostring | @uri)")] |
    join(";");

# Path (relative to keys_ns) of an entity of a kind (input: its keys)
def keys_path($kind):
    if (keys_kinds | index($kind)) == null then error("keys: unknown kind \($kind)") else . end |
    _keys_segment($kind; keys_order);

# Segment of a series (input: its keys)
def series_segment: _keys_segment("series"; series_keys_order);

# Path of the output of an entity (input: the path of the entity)
def output_path: . + "/output";

# Path of a series of an output (input: the keys of the series; $output: the
# path of the output)
def series_path($output): $output + "/" + series_segment;

# Path of a part of a series for an experiment (input: the path of the series;
# $experiment, e.g. historical): the UKCP18 EuroCORDEX series, made of a part
# for each period of its CORDEX-CMIP5 runs
def part_path($experiment): . + "/" + ({experiment: $experiment} | _keys_segment("part"; ["experiment"]));

# Path of the rescaled version of an output on a grid (input: the path of the
# output; $keys: domain and grid, as the keys of a series): the outputs of the
# UKCP18 ensembles on the grids of their series other than the grid of the
# model
def rescaled_path($keys): . + "/" + ($keys | _keys_segment("rescaled"; ["domain", "grid"]));

# IRI of a path
def keys_iri: keys_ns + .;

# --- Labels (rdfs:label, in English, see data-sources/keys/DECISIONS.md)

def _project_label:
    {"cmip5": "CMIP5", "cordex-cmip5": "CORDEX-CMIP5", "ukcp18": "UKCP18"}[.] // ascii_upcase;

def _words: map(select(. != null and . != "")) | join(" ");

# The experiment and the warming level of UKCP18 (e.g. "rcp26 GWL 1.5 °C")
def _ukcp18_scenario: [.experiment, (.gwl | values | "GWL \(.) °C")] | _words;

# Label of an entity of a kind (input: its keys)
def keys_label($kind):
    . as $keys |
    (.project | _project_label) as $p |
    if $kind == "experiment" then
        if .experiment then
            "\(.experiment)\(if .domain then " on \(.domain)" else "" end) (\($p))"
        else
            "experiments on \(.domain) (\($p))"
        end
    elif .project == "cmip5" then
        if .variant then "\(.source) \(.experiment) \(.variant) (\($p), \(.institution))"
        else "\(.source) \(.experiment) ensemble (\($p))"
        end
    elif .project == "cordex-cmip5" then
        ["\(.source) \(.version) on \(.domain)",
         (.driving_source | values | "driven by \(.)"),
         .experiment,
         (.driving_variant // "ensemble")] | _words |
        if $keys.driving_variant then "\(.) (\($p), \($keys.institution))" else "\(.) (\($p))" end
    elif .project == "ukcp18" then
        [.collection, _ukcp18_scenario, (.member | values | "member \(.)")] | _words |
        "\(.) (\($p))"
    else
        error("keys: no label for \(.)")
    end;

# Label of the output of an entity (input: the label of the entity)
def output_label: "output of \(.)";

# Label of a part of a series for an experiment (input: the label of the
# series)
def part_label($experiment): "\(.), \($experiment) part";

# Label of the rescaled version of an output (input: the label of the output;
# $keys: domain and grid)
def rescaled_label($keys): "\(.) on \([$keys.domain, $keys.grid] | _words)";

# Label of a series (input: its keys; $label: the label of the entity whose
# output it is part of)
def series_label($label):
    . as $keys |
    [.variable, (series_keys_order[] | select(. != "variable") as $k | $keys[$k])] | _words |
    "\(.) of \($label)";
