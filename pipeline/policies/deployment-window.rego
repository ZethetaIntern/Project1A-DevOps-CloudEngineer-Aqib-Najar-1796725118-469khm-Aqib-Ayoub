# Blackout enforcement (SBI YONO lesson). The CI step computes `window` using scripts/deployment_window_check.py
# and passes it in: {"window":{"status":"allowed|blocked|perf_required"},"emergency":{"approved":true,"expires":"..."},"perf_test":{"fresh":true}}
package novapay.window

import rego.v1

default allow := false

allow if input.window.status == "allowed"

allow if {
	input.window.status == "perf_required"
	input.perf_test.fresh == true
}

allow if {
	input.emergency.approved == true
	input.emergency.cisos_and_rm == true
}

deny contains "deployment in blackout window" if {
	input.window.status == "blocked"
	not input.emergency.approved
}

deny contains "fresh performance test required within 48h of high-traffic window" if {
	input.window.status == "perf_required"
	not input.perf_test.fresh
}
