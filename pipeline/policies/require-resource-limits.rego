# RBI 6.3 (resilience) — CPU AND memory limits + requests required
package kubernetes.admission

import rego.v1

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in input.request.object.spec.containers
	not c.resources.limits.memory
	msg := sprintf("Memory limit required: %v", [c.name])
}

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in input.request.object.spec.containers
	not c.resources.limits.cpu
	msg := sprintf("CPU limit required: %v", [c.name])
}

deny contains msg if {
	input.request.kind.kind == "Pod"
	some c in input.request.object.spec.containers
	not c.resources.requests.memory
	msg := sprintf("Memory request required: %v", [c.name])
}
