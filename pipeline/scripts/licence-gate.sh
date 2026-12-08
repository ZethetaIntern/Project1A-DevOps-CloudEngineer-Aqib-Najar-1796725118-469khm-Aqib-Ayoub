#!/usr/bin/env bash
set -euo pipefail
DENY="${2:-GPL-3.0,AGPL-3.0,SSPL-1.0}"
./gradlew -q generateLicenseReport --no-daemon
python3 - "$DENY" <<'PY'
import json, sys, glob
deny = set(sys.argv[1].split(","))
bad = []
for f in glob.glob("build/reports/dependency-license/*.json"):
    for d in json.load(open(f)).get("dependencies", []):
        for l in d.get("licenses", []):
            if any(x in l.get("license_name", "") or x == l.get("license_id") for x in deny):
                bad.append((d.get("moduleName"), l.get("license_name")))
if bad:
    print("Denied licences:", bad); sys.exit(1)
PY
