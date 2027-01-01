#!/usr/bin/env bash
set -euo pipefail
if ! command -v gitleaks >/dev/null 2>&1; then echo 'Commit blocked: install the official Gitleaks CLI first.' >&2; exit 1; fi
umask 077
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/index"
git checkout-index --all --prefix="$tmp/index/"
rc=0
gitleaks dir "$tmp/index" --redact=100 --no-banner --exit-code 42 >"$tmp/scan.log" 2>&1 || rc=$?
case "$rc" in
  0) echo 'Gitleaks: staged tree scan passed.' ;;
  42) echo 'Commit blocked: potential credential leak. Investigate privately; never share raw secrets.' >&2; exit 1 ;;
  *) echo 'Commit blocked: Gitleaks scan could not complete.' >&2; exit 1 ;;
esac
