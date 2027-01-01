#!/usr/bin/env bash
set -euo pipefail
umask 077
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
scan() {
  local name="$1"; shift
  local rc=0
  gitleaks "$@" --no-banner --redact=100 --exit-code 42 --report-format json --report-path "$tmp/$name.json" >"$tmp/$name.log" 2>&1 || rc=$?
  if [[ "$rc" != 0 && "$rc" != 42 ]]; then
    printf '%s: scanner error (exit %s); no clean result\n' "$name" "$rc"
    return 2
  fi
  local count
  count="$(python3 - "$tmp/$name.json" "$rc" <<'PY'
import json, pathlib, sys
p=pathlib.Path(sys.argv[1])
if p.exists():
    entries=json.loads(p.read_text())
    if entries is None: entries=[]
    if not isinstance(entries,list): raise ValueError("Invalid scanner report")
    print(len(entries))
elif sys.argv[2]=="0": print(0)
else: raise ValueError("Missing findings report")
PY
)" || return 2
  if [[ "$rc" == 42 && "$count" -eq 0 || "$rc" == 0 && "$count" -ne 0 ]]; then
    printf '%s: inconsistent scanner result\n' "$name"; return 2
  fi
  printf '%s: findings=%s scanner_exit=%s\n' "$name" "$count" "$rc"
  return "$rc"
}
mkdir -p "$tmp/synthetic"
printf 'This is a harmless synthetic fixture.\n' > "$tmp/synthetic/fixture.txt"
scan selftest-clean dir "$tmp/synthetic"
# Generate a nonfunctional synthetic format in temporary storage, never commit a token.
python3 - "$tmp/synthetic/fixture.txt" <<'PY'
import pathlib, secrets, string, sys
pathlib.Path(sys.argv[1]).write_text("synthetic = " + "gh" + "p_" + "".join(secrets.choice(string.ascii_letters+string.digits) for _ in range(36)) + "\n")
PY
test_rc=0
scan selftest-detection dir "$tmp/synthetic" || test_rc=$?
[[ "$test_rc" == 42 ]] || { echo 'FAIL: synthetic fixture was not detected'; exit 2; }
echo 'PASS scanner detects a synthetic secret and accepts a clean fixture; no secret values logged.'
# Scan the committed tree separately from all histories fetched by checkout.
mkdir -p "$tmp/source"
echo "Scanning exact proposed default-branch commit: $(git rev-parse HEAD^)"
GIT_INDEX_FILE="$tmp/target-index" git read-tree HEAD^
GIT_INDEX_FILE="$tmp/target-index" git checkout-index --all --prefix="$tmp/source/"
source_rc=0
history_rc=0
scan tracked-source dir "$tmp/source" || source_rc=$?
scan fetched-history git --log-opts='--all' . || history_rc=$?
if [[ "$source_rc" == 2 || "$history_rc" == 2 ]]; then echo 'ERROR scan incomplete'; exit 2; fi
if [[ "$source_rc" != 0 || "$history_rc" != 0 ]]; then echo 'FAIL potential secrets; review privately and rotate genuine leaked credentials before release.'; exit 1; fi
echo 'PASS tracked source and fetched Git history: no findings with configured scanner.'
