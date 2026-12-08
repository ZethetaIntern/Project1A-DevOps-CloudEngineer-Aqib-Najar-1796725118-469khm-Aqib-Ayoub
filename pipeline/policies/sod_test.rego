package novapay.sod_test

import rego.v1

import data.novapay.sod

good := {"change": {"author": "dev1", "environment": "production", "approvals": [
	{"user": "rm1", "role": "release_manager"}, {"user": "sre1", "role": "sre_lead"}]}}

test_allow_good if sod.allow with input as good
test_deny_self_approval if {
	not sod.allow with input as {"change": {"author": "rm1", "environment": "production", "approvals": [
		{"user": "rm1", "role": "release_manager"}, {"user": "sre1", "role": "sre_lead"}]}}
}
test_deny_same_person_two_roles if {
	not sod.allow with input as {"change": {"author": "dev1", "environment": "production", "approvals": [
		{"user": "x", "role": "release_manager"}, {"user": "x", "role": "sre_lead"}]}}
}
test_deny_missing_sre if {
	not sod.allow with input as {"change": {"author": "dev1", "environment": "production", "approvals": [
		{"user": "rm1", "role": "release_manager"}]}}
}
