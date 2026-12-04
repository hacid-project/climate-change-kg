# Organisations: decisions

Decisions taken in linking the organisations of the KG (`organizations/<id>`,
the modelling centres of CMIP5 and CORDEX and the Met Office Hadley Centre) to
the Research Organization Registry (ROR). Action 18 of the further actions of
the KG.

## Source data

- **Curated file as source** (`data/ror.json`). One entry per organisation of
  the KG, with its id, its label in the KG, a match (`same`, `related` or
  `none`), the ROR records (id, name, country and status as returned by ROR)
  and, where useful, a note on the choice. The organisations were matched with
  the ROR API v2 (`https://api.ror.org/v2/organizations`): affiliation matching
  on the label, then queries and record lookups for the ones with no clear
  match. Each choice was checked by hand. Last checked: 2026-12-04.
- **Not generated at build time.** ROR changes, and its matching is not exact:
  the curated file keeps the build reproducible and the choices reviewable.
  Re-checking it against ROR is a manual step.

## Links (`mapping/ror.jq`)

- **`skos:exactMatch` for the same organisation** (`same`, 51 organisations).
  Used only when the organisation of the KG is the organisation of the ROR
  record, possibly under an older name (e.g. CSIRO-BOM, the CAWCR, whose
  record has the newer name). The same property links the CF variables to the
  NERC Vocabulary Server and the units to QUDT.
- **Not `owl:sameAs`** (decision of M. Ceriani, 2026-12-04, after a first
  build): the consolidation takes `owl:sameAs` as an alias within the KG
  (`consolidation/replace-URI-aliases.ru` moves every statement of the subject
  to the object and drops the link), so the organisations would have been
  renamed to their ROR IRIs. With the inference of the endpoint, `owl:sameAs`
  could also duplicate the organisations in the results of queries.
- **`dul:associatedWith` for the others** (`related`, 35 organisations), a
  weaker link that does not merge the two identities:
  - **units** with no ROR record of their own: linked to their parent
    organisation (e.g. MOHC to the Met Office, CCCma to Environment and
    Climate Change Canada, NASA-GMAO to NASA Goddard, a department to its
    university);
  - **collaborations** (composite ids such as MIROC, NSF-DOE-NCAR, CNRM-CERFACS
    and the CLMcom-X institutes): linked to each member that has a ROR record.
    The CLM-Community itself has no ROR record.
- **No link** (`none`, 3 organisations): CLMcom, NCC (the Norwegian Climate
  Centre, a consortium) and NICAM (a model development group). Their entries
  are kept in the file, so that it covers every organisation of the sources.
- **The publisher of the KG**, CNR-ISTC (`organizations/CNR-ISTC`), is
  described in the metadata of the KG (`metadata/kg.ttl`), with its ROR record
  (`skos:exactMatch` https://ror.org/05w9g2j85, checked 2026-12-04).
- **Inactive ROR records** are linked anyway (4 records: CRP-GL, ZAMG, Uni
  Research of BCCR and QCCCE): they are the organisations that produced the
  data, at the time. ROR links each to its successor.
- **Into the default graph** of the data
  (`https://w3id.org/climate-change-kg/data`), with the organisations.
