# RBI 4.3 / PCI 6.5 — SoD: deploy approvers must differ from the author; RM != SRE Lead; two approvals.
# Input: {"change": {"author": "..", "approvals": [{"user":"..","role":"release_manager"}, ...], "environment":"production"}}
package novapay.sod

import rego.v1

default allow := false

roles contains r if {
	some a in input.change.approvals
	r := a.role
}

approvers contains u if {
	some a in input.change.approvals
	u := a.user
}

allow if {
	count(deny) == 0
}

deny contains "author may not approve own change" if input.change.author in approvers

deny contains "production requires release_manager approval" if {
	input.change.environment == "production"
	not "release_manager" in roles
}

deny contains "production requires sre_lead approval" if {
	input.change.environment == "production"
	not "sre_lead" in roles
}

deny contains "release_manager and sre_lead must be different people" if {
	some a in input.change.approvals
	some b in input.change.approvals
	a.role == "release_manager"
	b.role == "sre_lead"
	a.user == b.user
}
