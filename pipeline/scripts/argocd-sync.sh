#!/usr/bin/env bash
set -euo pipefail
APP="${1:?app}"; argocd app sync "$APP" --prune=false --timeout 300 && argocd app wait "$APP" --health --timeout 300
