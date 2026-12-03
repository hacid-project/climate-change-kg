def interpolate($str):
    . as $input |
    [$str | match("\\\\\\(([^)]+)\\)"; "g")] as $matches |
    [$matches.[].offset, $str | length] as $str_end |
    [0, ($matches.[] | .offset + .length)] as $str_start |
    [
        range($str_start | length) |
        $str[$str_start[.]:$str_end[.]]
    ] as $str_parts |
    [
        (
            range($str_parts | length - 1) |
            ($str_parts[.], $input)
        ),
        $str_parts[-1]
    ] | join("");

def member_spec($scheme_id):
    {
        "@id": @uri "schemes:\($scheme_id)/\(.)",
        "@type": "dul:Concept",
        label: .
    };

{
    "@context": {
        rdfs: "http://www.w3.org/2000/01/rdf-schema#",
        dul: "http://www.ontologydesignpatterns.org/ont/dul/DUL.owl#",
        skos: "http://www.w3.org/2004/02/skos/core#",
        vds: "https://w3id.org/vds/",
        cliso: "https://w3id.org/cliso/",
        dnswf: "https://w3id.org/dnswf/",
        dcterms: "http://purl.org/dc/terms/",
        schemes: "https://w3id.org/climate-change-kg/data/wf/schemes/",
        label: {"@id": "rdfs:label", "@language": "en"},
        members: {
            "@reverse": "skos:inScheme"
        }
    },
    "@graph": [
        to_entries | .[].value.scheme | select(.id?) |
        .id as $id |
        {
            "@id": @uri "schemes:\($id)",
            "@type": "skos:ConceptScheme",
            # (the id in words: "Confidence level" for ConfidenceLevel)
            label: ($id | gsub("(?<a>[a-z])(?<b>[A-Z])"; "\(.a) \(.b)") | ascii_downcase | (.[:1] | ascii_upcase) + .[1:])
        } +
        if .members then
            {members: .members | map(member_spec($id))}
        elif .range then
            {
                members: [
                    . as $ctxt |
                    .range |
                    range(.min // 0; .max + (.step // 1); .step // 1) |
                    interpolate($ctxt.labelTemplate // "\\(.)") | 
                    member_spec($id)
                ]
            }
        end
    ]
}