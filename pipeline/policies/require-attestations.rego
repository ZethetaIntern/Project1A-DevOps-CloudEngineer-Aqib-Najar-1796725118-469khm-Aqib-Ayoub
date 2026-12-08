# Hotfix cannot bypass staging: production deploy requires every attestation (A2.3, Part B5 incident).
package novapay.attestations

import rego.v1

required := {"sast-pass", "sca-pass", "dast-pass", "sbom-cyclonedx", "staging-verified", "policy-gate-pass"}

present contains t if {
	some a in input.image.attestations
	t := a.type
}

missing := required - present

deny contains msg if {
	count(missing) > 0
	msg := sprintf("missing attestations: %v", [missing])
}

deny contains "image signature not verified against NovaPay key" if not input.image.signature_verified
