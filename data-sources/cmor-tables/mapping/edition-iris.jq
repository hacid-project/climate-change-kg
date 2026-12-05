# IRIs and JSON-LD context of the editions of the CMOR tables (module, used by
# editions.jq and edition-members.jq; see ../DECISIONS.md).

def _vocabularies_base: "https://w3id.org/climate-change-kg/data/vocabularies/";

# The CMOR tables (all the editions)
def cmor_tables_iri: _vocabularies_base + "cmor-tables";

# An era of the CMOR tables (input: its id, e.g. "cmip6")
def cmor_era_iri: cmor_tables_iri + "/" + @uri "\(.)";

# An edition (input: {era, version}), e.g. .../vocabularies/cmor-tables/cmip6/6.9.33
def edition_iri: (.era | cmor_era_iri) + "/" + @uri "\(.version)";

# The datatype of the names of the variables in an edition (input: {era, version})
def edition_name_datatype: edition_iri + "/out-name";

def era_label: {cmip5: "CMIP5", cmip6: "CMIP6", cmip6plus: "CMIP6Plus"}[.] // .;

def editions_context:
    {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        xsd: "http://www.w3.org/2001/XMLSchema#",
        skos: "http://www.w3.org/2004/02/skos/core#",
        dcat: "http://www.w3.org/ns/dcat#",
        dcterms: "http://purl.org/dc/terms/",
        label: {"@id": "rdfs:label", "@language": "en"},
        comment: {"@id": "rdfs:comment", "@language": "en"},
        isDefinedBy: {"@id": "rdfs:isDefinedBy", "@type": "@id"},
        hasPart: {"@id": "dcterms:hasPart", "@type": "@id"},
        isPartOf: {"@id": "dcterms:isPartOf", "@type": "@id"},
        hasVersion: {"@id": "dcat:hasVersion", "@type": "@id"},
        hasCurrentVersion: {"@id": "dcat:hasCurrentVersion", "@type": "@id"},
        isVersionOf: {"@id": "dcterms:isVersionOf", "@type": "@id"},
        previousVersion: {"@id": "dcat:previousVersion", "@type": "@id"},
        version: "dcat:version",
        issued: {"@id": "dcterms:issued", "@type": "xsd:date"},
        source: {"@id": "dcterms:source", "@type": "@id"},
        landingPage: {"@id": "dcat:landingPage", "@type": "@id"},
        inScheme: {"@id": "skos:inScheme", "@type": "@id"},
        notation: "skos:notation"
    };
