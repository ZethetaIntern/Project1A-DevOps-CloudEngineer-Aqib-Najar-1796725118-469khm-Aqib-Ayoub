#!/usr/bin/env bash
# Pulls canary + 7-day-baseline samples from Prometheus and emits the JSON consumed by canary_analysis.py
set -euo pipefail
PHASE="${1:?phase}"; PROM="${PROM_URL:-http://prometheus.monitoring:9090}"; APP="${APP:-payments-api}"
q() { curl -fsS --data-urlencode "query=$1" "$PROM/api/v1/query" | jq -r '.data.result[0].value[1] // "0"'; }
qr() { curl -fsS --data-urlencode "query=$1" --data-urlencode "start=$(date -d '-5 min' +%s)" --data-urlencode "end=$(date +%s)" --data-urlencode "step=5" "$PROM/api/v1/query_range" | jq '[.data.result[0].values[]?[1]|tonumber*1000]'; }
jq -n --arg phase "$PHASE" \
 --argjson clat "$(qr "histogram_quantile(0.5,sum(rate(http_server_requests_seconds_bucket{app=\"$APP\",track=\"canary\"}[1m])) by (le))")" \
 --argjson blat "$(qr "histogram_quantile(0.5,sum(rate(http_server_requests_seconds_bucket{app=\"$APP\",track=\"stable\"}[1m])) by (le))")" \
 --argjson creq "$(q "sum(increase(http_server_requests_seconds_count{app=\"$APP\",track=\"canary\"}[5m]))")" \
 --argjson cerr "$(q "sum(increase(http_server_requests_seconds_count{app=\"$APP\",track=\"canary\",status=~\"5..\"}[5m]))")" \
 --argjson breq "$(q "sum(increase(http_server_requests_seconds_count{app=\"$APP\",track=\"stable\"}[7d]))")" \
 --argjson berr "$(q "sum(increase(http_server_requests_seconds_count{app=\"$APP\",track=\"stable\",status=~\"5..\"}[7d]))")" \
 '{phase:$phase,canary:{latency_ms:$clat,requests:$creq,errors:$cerr,cpu:0},baseline:{latency_ms:$blat,requests:$breq,errors:$berr,cpu:0}}'
