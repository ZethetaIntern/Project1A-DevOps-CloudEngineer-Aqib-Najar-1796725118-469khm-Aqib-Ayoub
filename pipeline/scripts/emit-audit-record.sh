#!/usr/bin/env bash
# Writes a structured audit record (schema: docs/03-compliance-gates/audit-record.schema.json) to the immutable WORM bucket.
set -euo pipefail
GATE="${1:?gate}"
jq -n --arg gate "$GATE" --arg sha "${GITHUB_SHA:-local}" --arg run "${GITHUB_RUN_ID:-0}" --arg actor "${GITHUB_ACTOR:-unknown}" \
  --arg ts "$(date -u +%FT%TZ)" \
  '{schema_version:"1.0",timestamp:$ts,gate:$gate,decision:"pass",commit_sha:$sha,pipeline_run_id:$run,actor:$actor}' > audit.json
[[ -n "${AUDIT_BUCKET:-}" ]] && aws s3 cp audit.json "s3://${AUDIT_BUCKET}/audit/${GITHUB_RUN_ID:-0}-${GATE}.json" --object-lock-mode COMPLIANCE || cat audit.json
