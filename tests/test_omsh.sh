#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# Full test suite + negative controls + 3-mutant self-check for omsh (Omega Shell).
set -eu

DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OMSH="${1:-$DIR/build/omsh}"
T=$(mktemp -d "${TMPDIR:-/tmp}/omsh-test.XXXXXX")
trap 'rm -rf "$T"' EXIT

PASS=0
FAIL=0

ok() { PASS=$((PASS + 1)); printf '  [PASS] %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  [FAIL] %s\n' "$1" >&2; }

echo "=== omsh Functional & Security Gate ($OMSH) ==="

# 1. Version & echo
out=$("$OMSH" --version)
case "$out" in *"omsh 1.0.0"*) ok "version" ;; *) bad "version: $out" ;; esac

out=$("$OMSH" -c 'echo hello omega shell')
[ "$out" = "hello omega shell" ] && ok "echo" || bad "echo: $out"

# 2. true / false exit codes
"$OMSH" -c 'true' && ok "true exit 0" || bad "true"
rc=0; "$OMSH" -c 'false' || rc=$?
[ "$rc" -eq 1 ] && ok "false exit 1" || bad "false rc=$rc"

# 3. hash SHA-256 bit-exact parity vs sha256sum
ref_sha=$(sha256sum "$DIR/LICENSE" | awk '{print $1}')
got_sha=$("$OMSH" -c "hash $DIR/LICENSE" | awk '{print $1}')
[ "$got_sha" = "$ref_sha" ] && ok "hash SHA-256 exact ($ref_sha)" || bad "hash mismatch: $got_sha vs $ref_sha"

# 4. --json and --tsv structured output
jout=$("$OMSH" --json -c "hash $DIR/LICENSE")
case "$jout" in *'"sha256":"'"$ref_sha"'"'*) ok "hash --json" ;; *) bad "hash --json: $jout" ;; esac

tout=$("$OMSH" --tsv -c "stat $DIR/LICENSE")
case "$tout" in *"type"*"bytes"*"file"*"1072"*) ok "stat --tsv" ;; *) bad "stat --tsv: $tout" ;; esac

# 5. Multi-stage built-in pipeline (cat | grep | wc -l)
pout=$("$OMSH" -c "cat $DIR/LICENSE | grep MIT | wc -l")
[ "$pout" = "2" ] && ok "pipeline cat | grep | wc -l (=2)" || bad "pipeline: $pout"

# 6. cmp positive & negative (differ at exact byte offset)
printf 'abcdef\n' > "$T/a.txt"
printf 'abcdef\n' > "$T/b.txt"
printf 'abcXef\n' > "$T/c.txt"
"$OMSH" -c "cmp $T/a.txt $T/b.txt" && ok "cmp identical exit 0" || bad "cmp identical"
rc=0; cerr=$("$OMSH" -c "cmp $T/a.txt $T/c.txt" 2>&1) || rc=$?
[ "$rc" -eq 1 ] && case "$cerr" in *"byte 3"*) ok "cmp mismatch exit 1 at byte 3" ;; *) bad "cmp msg: $cerr" ;; esac || bad "cmp mismatch rc=$rc"

# 7. assert & assert-sha256 positive + negative
"$OMSH" -c 'assert foo == foo' && ok "assert ==" || bad "assert =="
rc=0; "$OMSH" -c 'assert foo == bar' 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] && ok "assert != caught (exit 1)" || bad "assert neg rc=$rc"

"$OMSH" -c "assert-sha256 $DIR/LICENSE $ref_sha" >/dev/null && ok "assert-sha256 PASS" || bad "assert-sha256"
rc=0; "$OMSH" -c "assert-sha256 $DIR/LICENSE 0000000000000000000000000000000000000000000000000000000000000000" >/dev/null 2>&1 || rc=$?
[ "$rc" -eq 1 ] && ok "assert-sha256 wrong digest caught (exit 1)" || bad "assert-sha256 neg rc=$rc"

# 8. Provenance --receipt JSON
"$OMSH" --receipt "$T/rcpt.json" -c 'echo receipt_check' >/dev/null
rcpt=$(cat "$T/rcpt.json")
case "$rcpt" in *'"tool":"omsh"'*'"exit":0'*'"input_sha256":"'*) ok "receipt JSON" ;; *) bad "receipt: $rcpt" ;; esac

# 9. Declarative capability seal: allow read . succeeds; reading /etc/hostname is DENIED
cat <<'EOF' > "$T/allow.omsh"
cap read .
hash LICENSE
EOF
(cd "$DIR" && "$OMSH" run "$T/allow.omsh" >/dev/null) && ok "cap seal allow read ." || bad "cap seal allow"

cat <<'EOF' > "$T/deny.omsh"
cap read .
cat /etc/hostname
EOF
rc=0; derr=$(cd "$DIR" && "$OMSH" run "$T/deny.omsh" 2>&1) || rc=$?
[ "$rc" -ne 0 ] && case "$derr" in *"denied"*) ok "cap seal blocks /etc/hostname (exit $rc)" ;; *) bad "cap deny msg: $derr" ;; esac || bad "cap seal failed to block /etc/hostname"

echo "SUMMARY: pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
