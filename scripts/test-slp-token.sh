#!/usr/bin/env bash
# End-to-end test of paseo/bin/slp-token in a temp HOME / PASEO_HOME with a stub `paseo`.
# Prints a readable transcript; exits non-zero on the first failed check. Fake tokens only.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SLP="$REPO_ROOT/paseo/bin/slp-token"
W="$(mktemp -d)"; trap 'chmod -R u+w "$W" 2>/dev/null; rm -rf "$W"' EXIT
export HOME="$W/home" PASEO_HOME="$W/paseo" SLP_ROOM_HOME="$W/home/.config/slp-room"
unset SLP_TOKEN_NO_RELOAD
mkdir -p "$HOME" "$PASEO_HOME" "$SLP_ROOM_HOME" "$W/bin"
RELOADS="$W/reloads"
printf '#!/bin/sh\necho reload >> "%s"\n' "$RELOADS" > "$W/bin/paseo"; chmod 755 "$W/bin/paseo"
export PATH="$W/bin:$PATH"

T_OLD="sk-ant-oat01-FAKE-OLD-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA-old1"
T_WORK="sk-ant-oat01-FAKE-WORK-BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB-wrk2"
AUTH="$SLP_ROOM_HOME/auth"; CFG="$PASEO_HOME/config.json"

n=0
check() { n=$((n + 1)); if "$@"; then echo "  ok $n"; else echo "FAIL $n: $*" >&2; exit 1; fi; }
mode_is() { [ "$(stat -c %a "$2" 2>/dev/null || stat -f %Lp "$2")" = "$1" ]; }
no_full_token() { ! grep -qF -e "$T_OLD" -e "$T_WORK" "$1"; }
seat_tokens() { jq -r '[.agents.providers[] | select((.env // {}) | has("CLAUDE_CODE_OAUTH_TOKEN")) | .env.CLAUDE_CODE_OAUTH_TOKEN] | unique | join(",")' "$CFG"; }
run() {
  local rc=0
  echo "\$ slp-token $*"
  "$SLP" "$@" > "$W/last" 2>&1 || rc=$?
  cat "$W/last" >> "$W/out"; sed 's/^/  /' "$W/last"
  return "$rc"
}

mkcfg() {
  jq -n --arg t "$1" '{version:1, daemon:{x:1}, agents:{providers:{
    "claude-lead":{env:{CLAUDE_CODE_OAUTH_TOKEN:$t, SLP_JOURNAL:"j"}, disallowedTools:["Bash(x:*)"]},
    "claude-peer":{env:{CLAUDE_CODE_OAUTH_TOKEN:$t}},
    "codex-peer":{env:{SLP_JOURNAL:"j"}}}}}' > "$CFG"; chmod 600 "$CFG"
}
mkcfg "$T_OLD"; printf 'mode=token\ntoken=%s\nextra=keepme\n' "$T_OLD" > "$AUTH"; chmod 600 "$AUTH"

echo "# legacy single-token install migrates to 'default'"
run list; cp "$W/last" "$W/l1"
check grep -q '^\* default ' "$W/l1"
check no_full_token "$W/l1"

echo "# add a second token via stdin; list masks values and marks the active one"
echo "\$ printf <token> | slp-token add work"
printf '%s\n' "$T_WORK" | "$SLP" add work | tee -a "$W/out" | sed 's/^/  /'
check test -f "$SLP_ROOM_HOME/tokens/work"
run list; cp "$W/last" "$W/l2"
check grep -q '^\* default ' "$W/l2"
check grep -q '^  work ' "$W/l2"
check no_full_token "$W/l2"
echo "\$ slp-token add work   (duplicate)"
check bash -c "! printf x%s '$T_WORK' | '$SLP' add work 2>&1 | grep -q Saved"
check bash -c "! printf 'two words\n' | '$SLP' add bad 2>/dev/null"
check bash -c "! printf '%s\n' '$T_WORK' | '$SLP' add .hidden 2>/dev/null"

echo "# use switches every seat and auth; other lines and keys survive"
run use work
check test "$(seat_tokens)" = "$T_WORK"
check test "$(jq -r '.agents.providers["codex-peer"].env | has("CLAUDE_CODE_OAUTH_TOKEN")' "$CFG")" = false
check test "$(jq -c '.agents.providers["claude-lead"].disallowedTools' "$CFG")" = '["Bash(x:*)"]'
check grep -qxF "token=$T_WORK" "$AUTH"
check grep -qx 'extra=keepme' "$AUTH"
check test "$(wc -l < "$RELOADS")" -eq 1
run list; cp "$W/last" "$W/l3"
check grep -q '^\* work ' "$W/l3"
echo "# permissions"
check mode_is 600 "$CFG"; check mode_is 600 "$AUTH"
check mode_is 700 "$SLP_ROOM_HOME/tokens"
for f in "$SLP_ROOM_HOME"/tokens/*; do check mode_is 600 "$f"; done
check no_full_token "$W/out"

echo "# failures leave config and auth byte-identical"
cp "$CFG" "$W/cfg.0"; cp "$AUTH" "$W/auth.0"
unchanged() { cmp -s "$CFG" "$W/cfg.0" && cmp -s "$AUTH" "$W/auth.0"; }
run use nosuch || true
check unchanged
printf '{ not json' > "$CFG"; cp "$CFG" "$W/cfg.0"
run use default || true
check unchanged
mkcfg "$T_WORK"; cp "$CFG" "$W/cfg.0"
if [ "$(id -u)" -ne 0 ]; then
  chmod 500 "$PASEO_HOME"; run use default || true; chmod 700 "$PASEO_HOME"
  check unchanged
fi
jq 'del(.agents.providers[].env.CLAUDE_CODE_OAUTH_TOKEN)' "$CFG" > "$W/c" && cat "$W/c" > "$CFG"; cp "$CFG" "$W/cfg.0"
run use default || true
check unchanged
mkcfg "$T_WORK"; cp "$CFG" "$W/cfg.0"

echo "# endpoint mode refuses"
cp "$AUTH" "$W/auth.tok"
printf 'mode=endpoint\nurl=https://example.invalid\nkey=fake\n' > "$AUTH"; chmod 600 "$AUTH"; cp "$AUTH" "$W/auth.0"
run use default || true
check unchanged
cp "$W/auth.tok" "$AUTH"; cp "$AUTH" "$W/auth.0"

echo "# remove: refuses the active one, removes another"
run remove work || true
check test -f "$SLP_ROOM_HOME/tokens/work"
run remove default
check test ! -f "$SLP_ROOM_HOME/tokens/default"
check no_full_token "$W/out"
echo "all $n checks passed"
