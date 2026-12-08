"""Read the standard name, the units and the long name of the variable of sample files through OPeNDAP (see README.md
in this directory, "Variables checked on the data files"): only the attributes (.das), no data.

Input: variable-candidates.json (variable_candidates.py). Output (stdout): JSON, for each project and group the
attributes of the variable of the first file that answers (the variable is the first part of the file name), with
the file, its data node and the date of the reading; or the errors of every URL tried.

Usage: python3 read_variables.py variable-candidates.json [previous.json [checkpoint.json]] > observed-variables.json
(a previous output: the groups it has read are kept, the others tried again; a checkpoint: written after each group)
"""

import datetime
import json
import re
import sys
import urllib.parse
import urllib.request

TIMEOUT = 60
ATTRIBUTES = ("standard_name", "units", "long_name")


def get(url):
    with urllib.request.urlopen(url, timeout=TIMEOUT) as response:
        return response.read().decode("utf-8", "replace")


def attributes(das, variable):
    match = re.search(r"^\s*" + re.escape(variable) + r" \{\n(.*?)^\s*\}", das, re.M | re.S)
    if not match:
        return None
    result = {}
    for name, value in re.findall(r"^\s*String (\w+) \"(.*)\";$", match.group(1), re.M):
        if name in ATTRIBUTES:
            result[name] = value
    return result


def read(url):
    variable = url.rpartition("/")[2].split("_")[0]
    das = get(url + ".das")
    found = attributes(das, variable)
    if found is None:
        raise ValueError(f"no attributes of {variable} in the .das")
    return {"variable": variable, **found}


def main(candidates_path, previous_path=None, checkpoint=None):
    candidates = json.load(open(candidates_path))
    previous = json.load(open(previous_path)) if previous_path else {}
    today = datetime.date.today().isoformat()
    # data nodes that failed 3 times without answering once are not tried again in this run
    failures, answers = {}, {}
    result = {}
    for project, groups in candidates.items():
        result[project] = {}
        for group, urls in groups.items():
            done = previous.get(project, {}).get(group)
            if done and "attributes" in done:
                result[project][group] = done
                continue
            errors = []
            for url in urls:
                node = urllib.parse.urlparse(url).hostname
                if sum(e.startswith(node + ":") for e in errors) >= 2:
                    continue
                if failures.get(node, 0) >= 3 and not answers.get(node):
                    errors.append(f"{node}: skipped (failed {failures[node]} times in this run)")
                    continue
                try:
                    result[project][group] = {"attributes": read(url), "file": url, "data_node": node, "read": today}
                    answers[node] = answers.get(node, 0) + 1
                    break
                except Exception as error:
                    failures[node] = failures.get(node, 0) + 1
                    errors.append(f"{node}: {type(error).__name__}: {error}")
            else:
                result[project][group] = {"errors": errors, "read": today}
            print(project, group, "ok" if "attributes" in result[project][group] else "FAILED", file=sys.stderr)
            if checkpoint:
                json.dump(result, open(checkpoint, "w"), indent=1, sort_keys=True)
    json.dump(result, sys.stdout, indent=1, sort_keys=True)
    print()


if __name__ == "__main__":
    main(*sys.argv[1:])
