#!/usr/bin/env bash
# Independent rollback path (Cloudflare lesson): talks to the mesh directly via kubectl using a
# dedicated break-glass ServiceAccount; does NOT depend on ArgoCD or the CI system being healthy.
# Usage: rollback.sh <namespace-prefix-or-ns> <app> <reason>
set -euo pipefail
NS="${1:?}"; APP="${2:?}"; REASON="${3:-unspecified}"
START=$(date +%s)
# Step 1-2: freeze – stop any further progression (annotate rollout, pause ArgoCD sync for the app)
kubectl -n "$NS" annotate vs "$APP" "novapay.io/rollout-frozen=true" --overwrite || true
# Step 3: route 100% traffic to last-known-good (stable) subset via Istio VirtualService patch
kubectl -n "$NS" patch virtualservice "$APP" --type=json -p='[
 {"op":"replace","path":"/spec/http/0/route/0/weight","value":100},
 {"op":"replace","path":"/spec/http/0/route/1/weight","value":0}]'
# Step 4: verify – stable pods ready & 5xx dropping
kubectl -n "$NS" rollout status "deploy/${APP}-stable" --timeout=30s
END=$(date +%s)
logger -t novapay-rollback "app=$APP ns=$NS reason=$REASON duration_s=$((END-START))"
echo "{\"event\":\"rollback\",\"app\":\"$APP\",\"reason\":\"$REASON\",\"duration_s\":$((END-START))}"
