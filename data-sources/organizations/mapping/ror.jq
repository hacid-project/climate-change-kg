# Mapping to JSON-LD of the ROR records of the organisations of the KG
# (data/ror.json, curated; see ../DECISIONS.md). The organisations themselves
# are mapped with the controlled vocabularies of CMIP5 and CORDEX
# (organizations/<id>); this mapping adds only their links to ROR:
# - match "same": the organisation is the ROR organisation, owl:sameAs its
#   ROR IRI (https://ror.org/<id>);
# - match "related": the organisation is a unit of, or a collaboration of, the
#   ROR organisations, dul:associatedWith each of their ROR IRIs;
# - match "none": no link.
# Nothing is stated about the ROR IRIs.
#
#   jq -f data-sources/organizations/mapping/ror.jq data-sources/organizations/data/ror.json

{
    "@context": {
        owl: "http://www.w3.org/2002/07/owl#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        "@base": "https://w3id.org/climate-change-kg/data/"
    },
    "@graph": [
        .organizations[] |
        select(.match != "none") |
        {
            "@id": "organizations/\(.id | @uri)",
            ({same: "owl:sameAs", related: "dul:associatedWith"}[.match] // error("unknown match: \(.match)")):
                [.ror[] | {"@id": .ror}]
        }
    ]
}
