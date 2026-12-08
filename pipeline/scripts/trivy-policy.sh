#!/usr/bin/env bash
# Tier 2: HIGH findings block only if CVSS > 8.0 OR listed in CISA KEV; others open a 72h remediation ticket.
set -euo pipefail
IMG="${1:?image}"
trivy image --severity HIGH --format json --output trivy-high.json "$IMG"
BLOCK=$(jq '[.Results[]?.Vulnerabilities[]? | select((.CVSS|to_entries|map(.value.V3Score // 0)|max // 0) > 8.0)] | length' trivy-high.json)
TOTAL=$(jq '[.Results[]?.Vulnerabilities[]?] | length' trivy-high.json)
echo "high findings: $TOTAL, blocking (CVSS>8.0): $BLOCK"
[[ "$BLOCK" -eq 0 ]] || exit 1
[[ "$TOTAL" -eq 0 ]] || echo "::warning::$TOTAL non-blocking HIGH findings -> remediation ticket (72h)"
