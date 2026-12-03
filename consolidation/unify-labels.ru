PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>

DELETE {
    GRAPH ?g {?s rdfs:label ?other_label}
}
WHERE {
  	{
		SELECT ?s (COUNT(1) AS ?num_labels) #(GROUP_CONCAT(?l; separator=",") AS ?labels)
		WHERE {
    		?s rdfs:label ?l.
  		FILTER(LANG(?l) = "en")
		}
		GROUP BY ?s
		HAVING (?num_labels > 1)
	}
  	OPTIONAL {
    	?s rdfs:label ?common_label.
    	# Only an English or untagged label can be kept as the common one, and only those are deleted: labels in other
    	# languages (e.g. the Italian ones of DUL) are left as they are. Without this, a label in another language could
    	# be taken as common (its comparison with English labels is an error, so it passes the test below) and all the
    	# English labels deleted, as happened to dul:Classification.
    	FILTER(LANG(?common_label) IN ("en", ""))
    	FILTER NOT EXISTS {
      		?s rdfs:label ?non_derived_label.
      		FILTER(!CONTAINS(?non_derived_label, ?common_label))
    	}
        GRAPH ?g {?s rdfs:label ?other_label}.
    	FILTER(?other_label != ?common_label && LANG(?other_label) IN ("en", ""))
  	}
}

