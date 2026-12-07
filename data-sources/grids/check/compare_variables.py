"""Compare the standard name and the units of the variables read on the data files (read_variables.py) with those of
the variables of the series in the KG (series-variables.rq) and with those of the source tables (the CMIP5 CMOR
tables, the CORDEX standard output), to trace every misalignment to its origin (see README.md in this directory,
"Variables checked on the data files").

For each group read (CMIP5: table and variable; CORDEX-CMIP5: variable) and for each of the two attributes:
- `agree`: the file has the value of the variable of the KG (a standard name given by a CF alias of the standard name
  of the KG agrees, and is reported as `alias`; units agree if they are notations of the same unit of the unit table
  of the KG, or the same string once the spaces are normalised);
- `source:files`: the file differs from the table, and the table agrees with the KG: the files of that group (in the
  sample) do not follow the table (a misalignment in the source, reported);
- `source:table`: the file and the table agree, and the KG has another value, which the mapping took from another
  source on purpose (e.g. the KG variable is that of a later edition of the tables): the table of the project is
  then misaligned with the later definition (reported);
- `mapping`: the file and the table agree with each other, and the KG differs without a documented reason (to fix);
- `differ`: file, table and KG all differ (to examine);
- `no-kg`, `no-table`: the group has no variable in the KG (no series of that table and variable) or no entry in the
  table.
The verdicts are mechanical: README.md and DECISIONS.md give the reading of each misalignment.

Usage: python3 compare_variables.py observed-variables.json series-variables.tsv <cmip5 tables .json>
<CORDEX_standard_output.json> <cf-standard-name-table.json> <unit-table.json> > variables-check.json
"""

import csv
import json
import re
import sys


def table_entries(tables):
    """{(table, out_name): (standard_name, units)} of tables in the CMOR JSON format (a list of tables)"""
    result = {}
    for table in tables:
        name = re.sub(r"^Table ", "", (table.get("Header") or {}).get("table_id", ""))
        for key, entry in (table.get("variable_entry") or {}).items():
            out_name = entry.get("out_name") or key
            result[(name, out_name)] = (entry.get("standard_name") or "", entry.get("units") or "")
    return result


def main(observed_path, kg_path, cmip5_path, cordex_path, cf_path, units_path):
    observed = json.load(open(observed_path))
    kg = {}
    with open(kg_path) as rows:
        for row in csv.DictReader(rows, delimiter="\t"):
            kg.setdefault((row["project"], row["group"]), []).append(row)
    cmip5 = table_entries(json.load(open(cmip5_path)))
    cordex_by_table = table_entries(json.load(open(cordex_path)))
    cordex = {}
    for (_, out_name), value in cordex_by_table.items():
        cordex.setdefault(out_name, set()).add(value)
    cf = json.load(open(cf_path))["standard_name_table"]
    alias = {a["@id"]: a["entry_id"] for a in cf.get("alias", [])}
    unit_of = {}
    for unit in json.load(open(units_path)):
        for notation in [unit["ucum"], *unit.get("notations", [])]:
            unit_of[notation] = unit["ucum"]

    def sn(value):
        value = (value or "").strip()
        return alias.get(value, value)

    def unit(value):
        value = re.sub(r"\s+", " ", (value or "").strip())
        return unit_of.get(value, value)

    def verdict(file_value, table_values, kg_values, canon):
        f = canon(file_value)
        k = {canon(v) for v in kg_values if v}
        t = {canon(v) for v in table_values}
        if not k:
            return "no-kg"
        if f in k:
            return "agree"
        if not t:
            return "no-table"
        if f not in t and t & k:
            return "source:files"
        if f in t:
            return "source:table" if len(kg_values) and t.isdisjoint(k) else "mapping"
        return "differ"

    result = {}
    for project, groups in observed.items():
        result[project] = {}
        for group, reading in groups.items():
            if "attributes" not in reading:
                continue
            attributes = reading["attributes"]
            rows = kg.get((project, group), [])
            if project == "cmip5":
                table, variable = group.split(" ", 1)
                source = [cmip5[(table, variable)]] if (table, variable) in cmip5 else []
            else:
                source = sorted(cordex.get(group, set()))
            kg_sns = [s for r in rows for s in r["standard_names"].split("|") if s]
            kg_units = [u for r in rows for u in r["units"].split("|") if u]
            sn_verdict = verdict(attributes.get("standard_name"), [s for s, _ in source], kg_sns, sn)
            if sn_verdict == "agree" and attributes.get("standard_name", "").strip() in alias:
                sn_verdict = "alias"
            result[project][group] = {
                "file": {k: attributes.get(k) for k in ("standard_name", "units")},
                "table": [{"standard_name": s, "units": u} for s, u in source],
                "kg": [{"variable": r["variable"], "standard_names": r["standard_names"], "units": r["units"]}
                       for r in rows],
                "standard_name": sn_verdict,
                "units": verdict(attributes.get("units"), [u for _, u in source], kg_units, unit),
                "sample": reading["file"],
                "read": reading["read"],
            }
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
