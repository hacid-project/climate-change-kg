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
library only.
