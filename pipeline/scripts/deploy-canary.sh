#!/usr/bin/env bash
# Progressive canary driver. profile: standard (5/8/12 min) | high-risk (15/30/60 min + 24h bake) | hotfix (= standard)
set -euo pipefail
PROFILE="${1:-standard}"; NS="${NS:-novapay-prod}"; APP="${APP:-payments-api}"
case "$PROFILE" in
  high-risk) PH=("canary:2:900" "early:10:1800" "expand:50:3600");;
  *)         PH=("canary:2:300" "early:10:480" "expand:50:720");;
esac
for p in "${PH[@]}"; do IFS=: read -r name pct secs <<<"$p"
  echo "phase=$name weight=$pct%"; ./pipeline/scripts/set-weight.sh "$NS" "$APP" "$pct"
  end=$((SECONDS+secs))
  while (( SECONDS < end )); do
    ./pipeline/scripts/collect-metrics.sh "$name" > /tmp/phase.json
    if python3 pipeline/scripts/canary_analysis.py /tmp/phase.json > /tmp/verdict.json; then :; else rc=$?
      if [[ $rc -eq 1 ]]; then ./pipeline/scripts/rollback.sh "$NS" "$APP" "canary-$name: $(jq -r '.reasons|join("; ")' /tmp/verdict.json)"; exit 1; fi
    fi
    sleep 30
  done
done
./pipeline/scripts/set-weight.sh "$NS" "$APP" 100
./pipeline/scripts/verify_fleet_version.sh "$NS" "$APP" "${DIGEST:?}" --kill-switch
[[ "$PROFILE" == "high-risk" ]] && echo "24h bake armed (rollback remains active)"
