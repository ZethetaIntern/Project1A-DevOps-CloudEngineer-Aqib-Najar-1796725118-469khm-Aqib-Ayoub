#!/usr/bin/env bash
# Knight Capital lesson: verify EVERY pod runs the target image digest and identical config hash.
# Usage: verify_fleet_version.sh <namespace> <deployment-label> <expected-image-digest> [--kill-switch]
# Exit: 0 consistent, 3 mismatch (kill-switch triggers traffic freeze + rollback), 64 usage.
set -euo pipefail
NS="${1:?namespace}"; APP="${2:?app label}"; WANT="${3:?sha256:digest}"; KILL="${4:-}"
PODS_JSON=$(kubectl -n "$NS" get pods -l "app=$APP" -o json)
# (a) image digest of every running container; (b) config hash annotation; (d) inventory
MISMATCH=$(echo "$PODS_JSON" | jq -r --arg want "$WANT" '
  .items[] | select(.status.phase=="Running") |
  . as $p | .status.containerStatuses[] | select(.name=="app") |
  select(.imageID | endswith($want) | not) | "\($p.metadata.name) \(.imageID)"')
CFG=$(echo "$PODS_JSON" | jq -r '[.items[].metadata.annotations["novapay.io/config-hash"]] | unique | length')
echo "inventory:"; echo "$PODS_JSON" | jq -r '.items[] | "\(.metadata.name) \(.status.containerStatuses[0].imageID) cfg=\(.metadata.annotations["novapay.io/config-hash"])"'
if [[ -n "$MISMATCH" || "$CFG" != "1" ]]; then
  echo "VERSION/CONFIG MISMATCH DETECTED"; echo "$MISMATCH"; echo "distinct config hashes: $CFG"
  if [[ "$KILL" == "--kill-switch" ]]; then   # (c) automated kill-switch: freeze traffic to mismatched pods, trigger rollback
    "$(dirname "$0")/rollback.sh" "$NS" "$APP" "fleet-version-mismatch"
  fi
  exit 3
fi
echo "OK: all pods on $WANT with a single config hash"
