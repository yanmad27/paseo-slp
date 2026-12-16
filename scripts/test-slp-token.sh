#!/usr/bin/env bash
# End-to-end test of paseo/bin/slp-token in a temp HOME with a stub `paseo`.
# Prints a readable transcript; exits non-zero on the first failed check. Fake tokens only.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SLP="$REPO_ROOT/paseo/bin/slp-token"
W="$(mktemp -d)"; trap 'chmod -R u+w "$W" 2>/dev/null; rm -rf "$W"' EXIT
export HOME="$W/home" SLP_ROOM_HOME="$W/home/.config/slp-room"
unset SLP_TOKEN_NO_RELOAD
PASEO_DIR="$HOME/.paseo"
mkdir -p "$HOME" "$PASEO_DIR" "$SLP_ROOM_HOME" "$W/bin"
RELOADS="$W/reloads"
printf '#!/bin/sh\necho reload >> "%s"\n' "$RELOADS" > "$W/bin/paseo"; chmod 755 "$W/bin/paseo"
export PATH="$W/bin:$PATH"

T_OLD="sk-ant-oat01-FAKE-OLD-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA-old1"
T_WORK="sk-ant-oat01-FAKE-WORK-BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB-wrk2"
AUTH="$SLP_ROOM_HOME/auth"; CFG="$PASEO_DIR/config.json"

n=0
check() { n=$((n + 1)); if "$@"; then echo "  ok $n"; else echo "FAIL $n (line ${BASH_LINENO[0]})" >&2; exit 1; fi; }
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

# expect_fail <text> <args...>: slp-token must exit non-zero and print <text>.
expect_fail() {
  local want="$1" rc=0; shift
  run "$@" || rc=$?
  [ "$rc" -ne 0 ] && grep -qF -- "$want" "$W/last"
}
snap() { cp "$CFG" "$W/cfg.0"; cp "$AUTH" "$W/auth.0"; }
unchanged() { cmp -s "$CFG" "$W/cfg.0" && cmp -s "$AUTH" "$W/auth.0"; }

echo "# rejections: non-zero exit, the reason, and config/auth byte-identical"
snap
check expect_fail "no saved token named 'nosuch'" use nosuch
check unchanged
printf '{ not json' > "$CFG"; cp "$CFG" "$W/cfg.0"
check expect_fail "not valid JSON" use default
check unchanged
mkcfg "$T_WORK"; snap
if [ "$(id -u)" -ne 0 ]; then
  chmod 500 "$PASEO_DIR"
  check expect_fail "cannot create a temporary file" use default
  chmod 700 "$PASEO_DIR"; check unchanged
fi
jq 'del(.agents.providers[].env.CLAUDE_CODE_OAUTH_TOKEN)' "$CFG" > "$W/c" && cat "$W/c" > "$CFG"; snap
check expect_fail "no Claude seat provider" use default
check unchanged
mkcfg "$T_WORK"; snap

echo "# a directory in place of auth or config.json is refused"
mv "$AUTH" "$W/auth.keep"; mkdir "$AUTH"
check expect_fail "is a directory" use default
rmdir "$AUTH"; mv "$W/auth.keep" "$AUTH"; check unchanged
mv "$CFG" "$W/cfg.keep"; mkdir "$CFG"
check expect_fail "is a directory" use default
rmdir "$CFG"; mv "$W/cfg.keep" "$CFG"; check unchanged

echo "# endpoint mode refuses first, before touching the token store"
cp "$AUTH" "$W/auth.tok"
printf 'mode=endpoint\nurl=https://example.invalid\nkey=fake\n' > "$AUTH"; chmod 600 "$AUTH"; snap
mv "$SLP_ROOM_HOME/tokens" "$W/tokens.keep"
check expect_fail "custom endpoint" use default
check test ! -e "$SLP_ROOM_HOME/tokens"
check unchanged
mv "$W/tokens.keep" "$SLP_ROOM_HOME/tokens"
cp "$W/auth.tok" "$AUTH"; snap

echo "# an unsaved active token is not lost: refused, then --force works"
UNSAVED="sk-ant-oat01-FAKE-NEW-CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC-new3"
sed "s/^token=.*/token=$UNSAVED/" "$AUTH" > "$W/a" && cat "$W/a" > "$AUTH"
jq --arg t "$UNSAVED" '.agents.providers |= map_values(if (.env // {}) | has("CLAUDE_CODE_OAUTH_TOKEN") then .env.CLAUDE_CODE_OAUTH_TOKEN = $t else . end)' "$CFG" > "$W/c" && cat "$W/c" > "$CFG"
snap
check expect_fail "not saved" use default
check unchanged
run use default --force
check test "$(seat_tokens)" = "$T_OLD"
check grep -qxF "token=$T_OLD" "$AUTH"
check bash -c "! grep -rqF '$UNSAVED' '$W/out'"
run use work
check test "$(seat_tokens)" = "$T_WORK"; snap

echo "# commit window: a failing auth rename restores config; backup is 600 even from a 0644 config"
cat > "$W/bin/mv" <<STUB
#!/bin/sh
for a; do last="\$a"; done
n=0; [ -f "$W/nth" ] && n=\$(cat "$W/nth"); 
if [ "\$last" = "$CFG" ]; then n=\$((n + 1)); echo "\$n" > "$W/nth"; fi
if [ "\$last" = "$AUTH" ] && [ -n "\${STUB_FAIL_AUTH:-}" ]; then
  stat -c %a "$PASEO_DIR"/config.json.bak.* > "$W/bakmode" 2>/dev/null || stat -f %Lp "$PASEO_DIR"/config.json.bak.* > "$W/bakmode"
  exit 1
fi
if [ "\$last" = "$AUTH" ] && [ -n "\${STUB_TERM_AUTH:-}" ]; then kill -TERM \$PPID; fi
if [ "\$last" = "$CFG" ] && [ "\$n" = "\${STUB_FAIL_CFG_NTH:-0}" ]; then exit 1; fi
exec /bin/mv "\$@"
STUB
chmod 755 "$W/bin/mv"
cat > "$W/bin/cat" <<STUB
#!/bin/sh
if [ -n "\${STUB_TERM_CAT:-}" ] && [ "\$1" = "$CFG" ]; then kill -TERM \$PPID; fi
exec /bin/cat "\$@"
STUB
chmod 755 "$W/bin/cat"
chmod 644 "$CFG"; snap
export STUB_FAIL_AUTH=1; rm -f "$W/nth"
check expect_fail "restored" use default
check unchanged
check test "$(cat "$W/bakmode")" = 600
check mode_is 600 "$CFG"
check bash -c "! ls '$PASEO_DIR'/config.json.bak.* >/dev/null 2>&1"
echo "# TERM during the backup, or during a successful auth rename: ignored, the switch completes"
unset STUB_FAIL_AUTH; rm -f "$W/nth"
for sig in STUB_TERM_CAT STUB_TERM_AUTH; do
  mkcfg "$T_WORK"; chmod 644 "$CFG"; printf 'mode=token\ntoken=%s\nextra=keepme\n' "$T_WORK" > "$AUTH"; chmod 600 "$AUTH"
  rc=0; env "$sig=1" "$SLP" use default --no-reload > "$W/last" 2>&1 || rc=$?
  sed 's/^/  /' "$W/last"; echo "  ($sig: exit $rc)"
  check test "$rc" -eq 0
  check test "$(seat_tokens)" = "$T_OLD"
  check grep -qxF "token=$T_OLD" "$AUTH"
  check mode_is 600 "$CFG"
  check bash -c "! ls '$PASEO_DIR'/config.json.bak.* >/dev/null 2>&1"
done
mkcfg "$T_WORK"; printf 'mode=token\ntoken=%s\nextra=keepme\n' "$T_WORK" > "$AUTH"; snap
export STUB_FAIL_AUTH=1
echo "# a failed restore says so, keeps the backup (600), and exits non-zero"
rm -f "$W/nth"; STUB_FAIL_CFG_NTH=2 check expect_fail "could NOT restore" use default
check bash -c "! grep -q 'restored; nothing' '$W/last'"
BAKF="$(ls "$PASEO_DIR"/config.json.bak.*)"
check mode_is 600 "$BAKF"
check cmp -s "$BAKF" "$W/cfg.0"
check bash -c "grep -qF '$BAKF' '$W/last'"
rm -f "$BAKF"; unset STUB_FAIL_AUTH; rm -f "$W/bin/mv" "$W/bin/cat" "$W/nth"
echo "# the failed restore leaves config and auth disagreeing; re-running use repairs it"
check test "$(seat_tokens)" = "$T_OLD"
check grep -qxF "token=$T_WORK" "$AUTH"
run use work; check test "$(seat_tokens)" = "$T_WORK"; check grep -qxF "token=$T_WORK" "$AUTH"
snap

echo "# remove: refuses the active one, removes another"
check expect_fail "token in use" remove work
check test -f "$SLP_ROOM_HOME/tokens/work"
run remove default
check test ! -f "$SLP_ROOM_HOME/tokens/default"
check no_full_token "$W/out"
echo "all $n checks passed"
