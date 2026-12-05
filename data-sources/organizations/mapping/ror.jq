# Mapping to JSON-LD of the ROR records of the organisations of the KG
# (data/ror.json, curated; see ../DECISIONS.md). The organisations themselves
# are mapped with the controlled vocabularies of CMIP5 and CORDEX
# (organizations/<id>); this mapping adds only their links to ROR:
# - match "same": the organisation is the ROR organisation, skos:exactMatch
#   its ROR IRI (https://ror.org/<id>; not owl:sameAs, which the consolidation
#   takes as an alias within the KG: consolidation/replace-URI-aliases.ru);
# - match "related": the organisation is a unit of, or a collaboration of, the
#   ROR organisations, dul:associatedWith each of their ROR IRIs;
# - match "none": no link.
# Nothing is stated about the ROR IRIs.
#
#   jq -f data-sources/organizations/mapping/ror.jq data-sources/organizations/data/ror.json

{
    "@context": {
        skos: "http://www.w3.org/2004/02/skos/core#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        "@base": "https://w3id.org/climate-change-kg/data/"
    },
    "@graph": [
        .organizations[] |
        select(.match != "none") |
        {
            "@id": "organizations/\(.id | @uri)",
            ({same: "skos:exactMatch", related: "dul:associatedWith"}[.match] // error("unknown match: \(.match)")):
                [.ror[] | {"@id": .ror}]
        }
    ]
}
