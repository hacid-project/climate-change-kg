# Grids checked on the data files

The spatial grids of the KG are stated by documents: the CORDEX domain tables of WCRP-CORDEX for the CORDEX-CMIP5
domains, IPCC AR5 WG1 Table 9.A.1 for the atmospheric grids of the CMIP5 models (curated in
`data-sources/cmip5/mapping/model-grids.json`), the documentation of UKCP18. The ESGF records give no grid (only a
bounding box, often incomplete). Since 2026-12-07 (decision of M. Ceriani, lifting that of 2026-12-03 that no metadata
of the KG come from the data files) the stated grids are **checked against the data files, which also integrate them**
where the documents are silent or wrong:

- **verify**: the grid of a sample file of each CMIP5 model and of each CORDEX-CMIP5 domain as used by each regional
  model is compared with the stated one;
- **integrate**: where no document states the grid (the CMIP5 models that AR5 gives only by their spectral truncation,
  or not at all; the CORDEX domains AUS and SAM-20, not in the domain tables), the grid of the files is taken, and
  where a stated step disagrees with the files beyond its stated precision, the step of the files replaces it.

Only the header and the coordinate axes of a file are read, through OPeNDAP (`.dds`, `.das`, `.ascii?<axis>`): no
data. This is a curation step, run by hand, not by the build of the KG (the data nodes come and go): its results are
committed, and the build reads the curated tables only.

## Steps

1. `candidates.py` samples, from the file records of the pinned ESGF metadata harvest
   (`harvest_<date>_<project>_<index>_files.jsonl.gz`, see `config/config.yaml`, `esgf_harvest`), the OPeNDAP URLs of a few
   files per group: per CMIP5 model (tables `Amon` and `day`, `tas` first), per CORDEX-CMIP5 domain, institute and
   regional model (`tas` first, no fixed fields); up to 3 files on each of up to 4 data nodes; then the copies of
   `extra-candidates.json` (the same files outside ESGF, for a domain whose data nodes do not answer).
2. `read_grids.py` reads the horizontal axes (`rlon`/`rlat`, `lon`/`lat`, or `x`/`y` for other projections) of the
   first file of each group that answers, with the grid mapping (e.g. the rotated pole): `observed-grids.json`.
3. `integrate_cmip5.py` checks and integrates the table of the CMIP5 model grids
   (`data-sources/cmip5/mapping/model-grids.json`, rewritten in place: for each model the steps stated by AR5, the
   grid of the files, the verdict per axis and the resulting steps; rules in `data-sources/cmip5/DECISIONS.md`).
4. `check_cordex.py` checks the CORDEX grids (the domain tables and
   `data-sources/cordex-domains/mapping/supplementary-grids.json`) against the files: `cordex-check.json`.
5. `report.py` summarises both: `report.md`.

```bash
python3 candidates.py <harvest>/harvest_2026-12-04_*_files.jsonl.gz > candidates.json
python3 read_grids.py candidates.json [observed-grids.json] > observed.json && mv observed.json observed-grids.json
python3 integrate_cmip5.py ../../cmip5/mapping/model-grids.json observed-grids.json > model-grids.json && mv model-grids.json ../../cmip5/mapping/
python3 check_cordex.py ../../cordex-domains/data/CORDEX-CMIP5_rotated_grids.json ../../cordex-domains/data/CORDEX-CMIP5_regular_grids.json ../../cordex-domains/mapping/supplementary-grids.json observed-grids.json > cordex-check.json
python3 report.py > report.md
```

`read_grids.py` given a previous output keeps the groups already read and tries the others again. Python 3 standard
library only. Runs: 2026-12-06/07 (68 of the 137 CORDEX groups read, all the 51 CMIP5 models), the evening of
2026-12-07 (no change), 2026-12-09 (2 more CORDEX groups, `SEA-22` RU-CORE RegCM4-3 and RegCM4-7; 67 not read, see
`data-sources/cordex-domains/DECISIONS.md`), 2026-12-21 (the 67 nodes as before; 10 more groups of `NAM-22` and
`NAM-44` read on the copies of the NA-CORDEX archive of NCAR, and `EUR-11` MOHC HadREM3-GA7-05 on the archive of
CEDA, with a CEDA access token, `extra-candidates.json`; 56 not read), 2026-12-23 (no change: none of the 56 read); after a run, `check_cordex.py`, `integrate_cordex.py` and `report.py`
are run again (`integrate_cmip5.py` only if a CMIP5 model was read).

## UKCP18 (since 2026-12-08)

The grids of UKCP18 (`data-sources/ukcp18/mapping/spatial-grids.jq`) are checked the same way, on its files in the
archive of CEDA, which gives them to registered users only: the scripts send `Authorization: Bearer $CEDA_TOKEN` when
that variable holds a CEDA access token (created at <https://services.ceda.ac.uk/account/token/>, valid 3 days; see
<https://help.ceda.ac.uk/article/5100-archive-access-tokens>), or rely on a proxy that adds it. Verdicts and remarks in
`data-sources/grids/DECISIONS.md`.

1. `candidates_ukcp18.py` samples, from the metadata of the UKCP18 files (`ceda_ukcp18_metadata.jsonl`), up to 3
   files of different variables for each group on a spatial grid (collection, domain, resolution; not the regional
   splits, nor the circulation indices), and finds their paths by walking the listing of the archive
   (`https://dap.ceda.ac.uk/badc/ukcp18/data/`): `candidates-ukcp18.json`.
2. `read_grids.py` reads their axes (it knows the names of UKCP18: `projection_x_coordinate`, `grid_longitude`,
   `longitude`): `observed-ukcp18.json`.
3. `check_ukcp18.py` compares them with the stated grids: `ukcp18-check.json`.

```bash
python3 candidates_ukcp18.py ../../ukcp18/data/ceda_ukcp18_metadata.jsonl > candidates-ukcp18.json
python3 read_grids.py candidates-ukcp18.json > observed-ukcp18.json
python3 check_ukcp18.py observed-ukcp18.json > ukcp18-check.json
```

Run on 2026-12-08: all the 11 groups read (the global means of `land-prob`, `glb`, have no horizontal axes); the
versions of the metadata were in the archive but one (`land-gcm global 60km`: v20200110 in the metadata, only
v20200302 in the archive; the file of `latest/` read). The check is rerun on the grids as changed after it (same
day: each OSGB grid bounded by the rectangle of its points, the global projections on N216): all agree, the points of
the 5, 25 and 60 km grids within their rectangles (the 12 km files have no 2-D latitudes and longitudes: its rectangle
is computed from its coordinates in the National Grid).

## Variables checked on the data files (action 34 of the paper, step 4; since 2026-12-07)

The same tool reads the standard name and the units of the variable of one sample file per group (CMIP5: table and
variable; CORDEX-CMIP5: variable), and compares them with those of the variable of the series in the KG (its MIP or
CORDEX variable, the unit it has values on, the CF variable it specializes) and with those of the table of the project
(the CMIP5 CMOR tables, `cmor-tables/data/cmip5/5.0.json`; the CORDEX standard output,
`cordex-cmip5/CORDEX_standard_output.json`). Every misalignment is traced to its origin (decision of M. Ceriani,
2026-12-07): in the source (the files against their table, or the table against the later definition the KG uses), it
is reported (here and in `DECISIONS.md` of the project); in the mapping, it is fixed. Only the attributes are read
(`.das`), no data. Run by hand, not by the build; results committed with their dates.

1. `variable_candidates.py` samples, from the file records of the pinned harvest, up to 2 OPeNDAP URLs on each of up
   to 3 data nodes per group, the nodes that answered the reading of the grids first (`observed-grids.json`); the
   variable is that of the file name.
2. `read_variables.py` reads the `standard_name`, `units` and `long_name` of the variable of the first file that
   answers: `observed-variables.json`.
3. `series-variables.rq`, run on the dump of the release (default graph as the union of the named graphs, no
   inference), gives the variable of each group in the KG: `series-variables.tsv`.
4. `compare_variables.py` compares them: `variables-check.json` (verdicts `agree`, `alias`, `source:files`,
   `source:table`, `mapping`, `differ`, `no-kg`, `no-table`; see the script), summarised in `report.md` by
   `report.py`.

```bash
python3 variable_candidates.py observed-grids.json <harvest>/harvest_2026-12-04_*_files.jsonl.gz > variable-candidates.json
python3 read_variables.py variable-candidates.json [observed-variables.json] > observed.json && mv observed.json observed-variables.json
python3 compare_variables.py observed-variables.json series-variables.tsv ../../cmor-tables/data/cmip5/5.0.json ../../cordex-cmip5/CORDEX_standard_output.json ../../cf-standard-names/data/cf-standard-name-table.json ../../units/mapping/unit-table.json > variables-check.json
```
