# ESGF metadata harvest: decisions

The source of the CMIP5 and CORDEX-CMIP5 datasets since release 3.0.0: the ESGF metadata harvest, Zenodo
[10.5281/zenodo.24832104](https://doi.org/10.5281/zenodo.24832104), version 2026-12-04 (`config/config.yaml`,
`esgf_harvest`; built with `esgf-metadata-harvest`). It holds, for each project, the dataset records of every harvest,
the file records of the last one, a ledger of every dataset version seen, and probes of the availability of the data
nodes. Its first harvest of each project is the snapshot used by the earlier releases (CMIP5, CEDA index, 2024-09-18:
[10.5281/zenodo.23363413](https://doi.org/10.5281/zenodo.23363413); CORDEX-CMIP5, CEDA index, 2025-05-08:
[10.5281/zenodo.23477951](https://doi.org/10.5281/zenodo.23477951)), imported as it was; the record replaces them as
the input of the KG (decision of M. Ceriani, 2026-12-04: "Pin the current published harvest and map the CMIP5 and
CORDEX-CMIP5 metadata from there", with all the harvests, their union, as the datasets to map).

Checked on 2026-12-04 against the files of the record (md5 of `md5sums.txt` verified).

## Datasets and records (`workflow/scripts/esgf_harvest_records.py`)

The script writes the dataset records as the mappings read them (an ESGF search response, `{"response": {"docs":
[...]}}`): `data-sources/cmip5/data/cmip5.json`, and `data-sources/cordex-cmip5/data/cordex-<n>.json` in pages of
10,000 records; with a summary in `logs/<source>/metadata-summary.json`.

- **Datasets: the union of the harvests.** Every dataset (`master_id`) of the ledger with a version that was the
  latest and not retracted in some harvest, the snapshot included. A dataset no longer listed stays in the KG, with
  its status (below): the KG describes what was published, and the earlier releases described it.
- **One version per dataset**: the version listed at the last harvest as the latest and not retracted (an original
  if there is one, then the highest version); otherwise the most recent version that was the latest and not
  retracted when seen (by version, then by last seen). The KG describes the dataset as that version
  (`dcat:version`).
- **One record per version**: the record of the snapshot if the version is in it, so that the datasets of the
  snapshots are mapped from the same metadata as before (their facets are those of the CEDA index); otherwise the
  record of an original of the latest harvest that saw it, otherwise of a replica; ties broken by index and data
  node. The facets of the records of the indices differ slightly (e.g. the US index); the mappings use only the
  facets that all of them have.
- **Missing facets.** The CORDEX-CMIP5 records of the 2026-12-04 harvest (NCI index) have no `rcm_name` for 980 of
  the chosen versions: the name is taken from the dataset id (component 8, after the ensemble), which follows the DRS
  of CORDEX.
- **Counts** (2026-12-04): CMIP5, 7,703 datasets in the ledger, 7,683 mapped (20 never valid: retracted or never
  the latest): the 6,365 datasets of the snapshot (6,445 records), 6,337 of them with the version of the snapshot and
  28 with a newer version, listed only as replicas; and 1,318 new ones, all listed only as replicas (the originals of
  their data nodes are no longer listed); 10 new models (BCC-CSM1.1, BCC-CSM1.1(m), BNU-ESM, CCSM4, CESM1(BGC), CESM1(CAM5),
  CESM1(CAM5.1,FV2), CESM1(FASTCHEM), CESM1(WACCM), FIO-ESM). CORDEX-CMIP5, 148,638 datasets in the ledger, 146,413
  mapped (2,225 never valid), 145,433 of them with their version from the snapshot, 980 new ones.

## Model of the copies (`esgf_dataset_properties`, `esgf_copies_jsonld` in `data-sources/cmip5/mapping/esgf.jq`)

A dataset is published on ESGF by the data node of its modelling centre (the original) and copied to other data
nodes (replicas). The KG describes each copy of the version mapped:

```turtle
<datasets/cmip5.output1.CCCma.CanCM4.historical.day.atmos.day.r10i1p1>
    dcat:version "20130331" ;
    adms:status <esgf/statuses/listed> ;
    vds:hasDataSerialization <datasets/cmip5.output1.CCCma.CanCM4.historical.day.atmos.day.r10i1p1/copies/esgf.nci.org.au> .

<datasets/cmip5.output1.CCCma.CanCM4.historical.day.atmos.day.r10i1p1/copies/esgf.nci.org.au> a vds:DataSource ;
    dcterms:type <esgf/copy-roles/replica> ;
    adms:status <esgf/statuses/listed> ;
    dcat:accessService <esgf/data-nodes/esgf.nci.org.au/cmip5> ;
    vds:hasURL "https://esgf.nci.org.au/thredds/catalog/esgcet/replica/CMIP5/...xml#..."^^xsd:anyURI ;
    dcat:byteSize "3231740388"^^xsd:nonNegativeInteger .

<esgf/data-nodes/esgf.nci.org.au/cmip5> a dcat:DataService ;
    rdfs:label "esgf.nci.org.au, CMIP5" ;
    dcterms:isPartOf <esgf/data-nodes/esgf.nci.org.au> ;
    adms:status <esgf/availability/serving> .
```

- **A copy is a data source of VDS** (`vds:DataSource`, linked by `vds:hasDataSerialization`): VDS defines it as a
  location holding a dataset with the technical means to access it, which is what a copy on a data node is. Its URL
  (`vds:hasURL`) is the THREDDS catalogue of the copy, which lists its files with their download URLs, checksums and
  sizes: the entry point to the files (CMIP5: 10,775 of 21,301 copies have one, as the records of the US index give
  no THREDDS URL; CORDEX-CMIP5: 143,225 of 146,419). The DCAT terms give what VDS has no term for: the size
  (`dcat:byteSize`, the sum of the sizes of the files, as ESGF lists it) and the service (`dcat:accessService`). The
  copy is not also typed `dcat:Distribution` (one type per node, the one of the ontology of the KG).
- **Role and status as concepts** (`data-sources/esgf-harvest/esgf.ttl`, in the common graph): the role of a copy
  (`dcterms:type`: original or replica) and the status of a dataset version and of a copy at the last harvest
  (`adms:status`: listed, as the latest version and not retracted; no longer listed; retracted). Concepts rather
  than booleans, as DCAT and ADMS do, so that the status can be read and extended (e.g. a status per harvest).
- **Data nodes as data services** (`dcat:DataService`), one per host, and one per host and project for the service of
  the files of the project, with its availability at the last harvest (`adms:status`: serving, partly serving, not
  serving; mapped from the probes summaries by `mapping/data-nodes.jq` into `rdf/data-nodes.jsonld`, common graph).
  Per project because the availability differs: esgf1.dkrz.de served its CORDEX-CMIP5 files but not its CMIP5 files
  (HTTP 404) on 2026-12-04. Listed is not downloadable: 6 of the 15 CMIP5 data nodes and 8 of the 14 CORDEX-CMIP5
  data nodes probed served none of the files probed. The data nodes of copies no longer listed (aims3.llnl.gov,
  esg.lasg.ac.cn for CMIP5) were not probed and have no availability.
- **Not mapped**: the first and last seen dates (in the ledger of the record), the number of files of a copy (no
  term in VDS or DCAT; it is in the records), the indices that list a copy, the older versions of a dataset.
- **Counts**: CMIP5, 7,683 datasets (7,670 listed, 13 no longer listed: NorESM1 versions listed but not as the
  latest), 21,301 copies (6,739 originals, 14,562 replicas) on 17 data nodes; CORDEX-CMIP5, 146,413 datasets (145,231
  listed, 1,175 no longer listed, 7 retracted), 146,419 copies (all originals) on 14 data nodes.

## Files: evaluation (not mapped)

Question (M. Ceriani, 2026-12-04): is it feasible to also represent the per-file information, or would it take too
much space, and how should it be modelled? Measured on the file records of the record (2026-12-04 harvests: CMIP5
NCI and US indices, CORDEX-CMIP5 NCI index), restricted to the dataset versions mapped by the KG
(`analysis/files_eval.py`, results in `analysis/files-cmip5.json` and `analysis/files-cordex-cmip5.json`):

| | CMIP5 | CORDEX-CMIP5 | Total |
|---|---:|---:|---:|
| Dataset versions mapped | 7,683 | 146,413 | 154,096 |
| ... with file records | 7,619 | 145,237 | 152,856 |
| Files (distinct file versions) | 1,103,402 | 5,193,514 | 6,296,916 |
| File copies (file × data node) | 2,721,479 | 5,193,514 | 7,914,993 |
| Size of the files (one copy each) | 664 TB | 1,218 TB | 1.9 PB |
| With checksum | 1,103,087 (921,372 SHA256, 181,715 MD5) | all (SHA256) | |
| With tracking id | all | 4,334,489 | |
| HTTPServer URLs ending with the file name | 2,720,073 of 2,721,479 | all | |

The KG has 7.2 million triples with the copies (5.7 million without them and the new datasets; local build of
2026-12-04, without inference; 47 MB as gzipped N-Quads, TDB2 store 3.0 GB).
**Where the files come from** (2026-12-07, `analysis/files_breakdown.py`, results in
`analysis/files-breakdown-*.json`; distinct file names per dataset version of the KG, so the 1,103,402 file ids of
CMIP5 above include 91,904 file versions within a dataset version, ids ending `.nc_1`, of the same file). A file is
one variable over one time chunk; a CORDEX-CMIP5 dataset is one variable, so its files are its time chunks; a CMIP5
dataset holds several variables, each split in its own chunks. The number of files is driven by the chunking of the
high frequencies, not by the copies:

| | CMIP5 | CORDEX-CMIP5 |
|---|---|---|
| Files per dataset (median, mean, 90th percentile, max) | 30, 133, 304, 8,120 | 10, 36, 94, 1,140 |
| Variables per dataset (median, mean) | 6, 15 (113,956 dataset-variable series) | 1 (145,238 series) |
| Files per variable of a dataset (median by frequency) | mon 1, day 6, 3hr 10, 6hr 56 | mon 10, day 19, 6hr, 3hr and 1hr 94 |
| Years per file (median by frequency) | mon 10, day 4, 3hr 1, 6hr 0.17 | mon 1, day 1, 6hr, 3hr and 1hr 1, sem 10 |
| Files by frequency | mon 454 k, 6hr 238 k, day 186 k, 3hr 112 k, yr 20 k | day 1.96 M, 3hr 0.98 M, 6hr 0.97 M, mon 0.78 M, sem 0.42 M, 1hr 0.08 M |
| Copies per file (data nodes; mean) | 2.5 (1 to 5) | 1 |
| File records per dataset in the harvest (mean) | 380 (copies, and the same copy from both indices) | 36 |

So CMIP5 has many files per dataset mostly because of its variables (a monthly dataset: 17 variables, one or a few
files each), and in 6hr because of its chunks (1,803 series of 3-D fields on model levels, in files of two months:
238,364 files); CORDEX-CMIP5 because of its chunks (sub-daily data in yearly files over 95 years). The copies matter
only for F1 below: 2.7 million file copies in CMIP5 for 1.1 million files, none in CORDEX-CMIP5.

Two models were written as N-Triples for samples of 200,000 file records of each project
(`analysis/files_sample_rdf.py`), to measure them:

- **F1, files and file copies**: a node per file version, location-independent (`<dataset>/files/<file name>`:
  type, link from the dataset, file name, size, checksum as `spdx:checksum` with algorithm and value, tracking id,
  start and end dates from the file name: about 10 triples), and a node per copy of a file on a data node (type, its
  file, its dataset copy, download and OPeNDAP URLs: about 5 triples).
- **F2, files only**: the file nodes of F1, without the copies (the download URL of a file on a data node is not
  stored).

| | Triples | Gzipped N-Triples | Times the KG |
|---|---:|---:|---:|
| F1 (CMIP5 24.5 M, CORDEX-CMIP5 76.5 M) | about 101 million | about 1.0 GB | 14 |
| F2 (CMIP5 10.9 M, CORDEX-CMIP5 50.5 M) | about 61 million | about 0.74 GB | 8.4 |
| Versions and copies (what is mapped) | 1.47 million (CMIP5 0.15 M, CORDEX-CMIP5 1.31 M) | | 0.2 |

(Gzipped bytes per triple measured on the samples: F1 8.8 for CMIP5 and 10.2 for CORDEX-CMIP5; F2 12.2 and 12.0;
the file triples hold incompressible values, checksums, tracking ids and long URLs. The TDB2 store of the KG is
3.0 GB for 7.2 million triples: F1 would take tens of GB.)

**Decision (M. Ceriani, 2026-12-04): the files are not mapped, for their size.** The evaluation follows.

**Conclusion: feasible in principle, too large for the KG as it is published.** The files would make the KG 9 to
15 times larger, for metadata that answers no competency question of the KG (which is about variables, simulations
and datasets, not files), would be stale as soon as a data node moves its files, and is already served by the THREDDS
catalogues of the copies and kept in the record. The KG keeps the dataset level: the copies with their size, status,
service and THREDDS catalogue.

**How to model them, if needed** (e.g. as a separate, optional graph and dump, not loaded in the endpoint):

- A file is a part of a dataset version, location-independent, identified within it by its name:
  `<dataset>/files/<file name>` while the KG maps one version per dataset (with several versions,
  `<dataset>/versions/<version>/files/<file name>`). In VDS a file of a CMIP5 or CORDEX dataset is itself a dataset
  (one variable over a time chunk), a component of the dataset (`dul:hasComponent`), specialized on a temporal region;
  describing it as such would add the variable and the time region (and their specializations) to every file, more
  than F1. The lighter choice is a part of the serialization rather than of the dataset: a data source
  (`vds:DataSource`) holding a part of the dataset, with `dcterms:title` (the file name), `dcat:byteSize`,
  `spdx:checksum` (`spdx:algorithm`, `spdx:checksumValue`) and the tracking id (`dcterms:identifier`), so that the
  same file on several data nodes is one node, recognised by its checksum.
- The copies of a file need not be nodes: all the HTTPServer URLs but 1,406 end with the file name, after a prefix
  that is the same for all the files of a copy and variable (CMIP5: `.../v<version>/<variable>/`; CORDEX-CMIP5:
  `.../v<version>/`). A copy of a dataset could give that prefix, and a file its relative path, so that F2 (with 1
  triple more per file) gives the download URLs without F1's file copies.
- The alternative kept now: no file in the KG, the copies linked to their THREDDS catalogues, and the file records in
  the Zenodo record for whoever needs them in bulk.
