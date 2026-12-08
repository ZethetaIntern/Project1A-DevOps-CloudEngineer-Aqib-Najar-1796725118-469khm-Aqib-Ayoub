#!/usr/bin/env bash
set -euo pipefail
RANGE="${1:-HEAD~1}..${2:-HEAD}"
bad=$(git log --format='%H %G?' "$RANGE" | awk '$2 != "G" && $2 != "U" {print $1}')   # G good, U good-untrusted(allow-list checked by CI)
[[ -z "$bad" ]] || { echo "Unsigned/invalid commits:"; echo "$bad"; exit 1; }
