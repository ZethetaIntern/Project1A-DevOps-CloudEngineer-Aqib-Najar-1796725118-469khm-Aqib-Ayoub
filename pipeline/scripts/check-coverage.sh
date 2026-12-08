#!/usr/bin/env bash
# Usage: check-coverage.sh --min-line 80 --min-branch 70 [--report build/reports/jacoco/test/jacocoTestReport.xml]
set -euo pipefail
MIN_LINE=80; MIN_BRANCH=70; REPORT="build/reports/jacoco/test/jacocoTestReport.xml"
while [[ $# -gt 0 ]]; do case "$1" in
  --min-line) MIN_LINE="$2"; shift 2;; --min-branch) MIN_BRANCH="$2"; shift 2;;
  --report) REPORT="$2"; shift 2;; *) echo "unknown arg $1" >&2; exit 64;; esac; done
[[ -f "$REPORT" ]] || { echo "coverage report not found: $REPORT" >&2; exit 66; }
python3 - "$REPORT" "$MIN_LINE" "$MIN_BRANCH" <<'PY'
import sys, xml.etree.ElementTree as ET
rep, min_l, min_b = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
root = ET.parse(rep).getroot()
def pct(t):
    c = [x for x in root.findall("counter") if x.get("type") == t][0]
    m, cv = int(c.get("missed")), int(c.get("covered"))
    return 100.0 * cv / (m + cv) if (m + cv) else 100.0
l, b = pct("LINE"), pct("BRANCH")
print(f"line={l:.1f}% (min {min_l}) branch={b:.1f}% (min {min_b})")
sys.exit(0 if l >= min_l and b >= min_b else 1)
PY
