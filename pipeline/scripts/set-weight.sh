#!/usr/bin/env bash
set -euo pipefail
NS="$1"; APP="$2"; PCT="$3"
kubectl -n "$NS" patch virtualservice "$APP" --type=json -p="[
 {\"op\":\"replace\",\"path\":\"/spec/http/0/route/0/weight\",\"value\":$((100-PCT))},
 {\"op\":\"replace\",\"path\":\"/spec/http/0/route/1/weight\",\"value\":$PCT}]"
