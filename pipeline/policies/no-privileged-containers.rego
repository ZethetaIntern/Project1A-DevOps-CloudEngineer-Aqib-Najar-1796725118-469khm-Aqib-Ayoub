# RBI 5.1/4.2, PCI 6.5 — no privileged containers (covers init + ephemeral containers)
package kubernetes.admission

import rego.v1

all_containers contains c if some c in input.request.object.spec.containers
all_containers contains c if some c in input.request.object.spec.initContainers
all_containers contains c if some c in input.request.object.spec.ephemeralContainers

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in all_containers
	c.securityContext.privileged == true
	msg := sprintf("Privileged container not allowed: %v", [c.name])
}

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in all_containers
	c.securityContext.allowPrivilegeEscalation != false
	msg := sprintf("allowPrivilegeEscalation must be false: %v", [c.name])
}

deny contains msg if {
	input.request.kind.kind == "Pod"
	not input.request.object.spec.securityContext.runAsNonRoot == true
	msg := "Pod must set securityContext.runAsNonRoot=true"
}
