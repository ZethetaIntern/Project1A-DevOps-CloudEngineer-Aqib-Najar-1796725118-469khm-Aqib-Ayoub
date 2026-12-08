#!/usr/bin/env bash
set -euo pipefail
FILE="${1:?k6 json}"; MAX="${3:-500}"
P99=$(jq -s '[.[]|select(.type=="Point" and .metric=="http_req_duration")|.data.value]|sort|.[(length*0.99|floor)]' "$FILE")
echo "p99=${P99}ms (max ${MAX}ms)"; awk "BEGIN{exit !($P99 < $MAX)}"
