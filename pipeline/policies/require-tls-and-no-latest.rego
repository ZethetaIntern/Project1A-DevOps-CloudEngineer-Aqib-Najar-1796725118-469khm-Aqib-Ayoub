# RBI 5.4 (encryption in transit), A2.4 (never use :latest)
package kubernetes.admission

import rego.v1

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in input.request.object.spec.containers
	endswith(c.image, ":latest")
	msg := sprintf("Image tag 'latest' forbidden: %v", [c.image])
}

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in input.request.object.spec.containers
	not contains(c.image, "@sha256:")
	not regex.match(`:[0-9]+\.[0-9]+\.[0-9]+`, c.image)
	msg := sprintf("Image must be pinned by digest or SemVer tag: %v", [c.image])
}

# Istio Gateway: external TLS must be >= 1.3 (A4.1 row 5.4)
deny contains msg if {
	input.request.kind.kind == "Gateway"
	some s in input.request.object.spec.servers
	s.port.protocol == "HTTPS"
	s.tls.minProtocolVersion != "TLSV1_3"
	msg := sprintf("Gateway %v: tls.minProtocolVersion must be TLSV1_3", [input.request.object.metadata.name])
}
