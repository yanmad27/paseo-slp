#!/usr/bin/env bash
# slp-gc identification and stale-rule tests. Sourced by run-tests.sh (uses its helpers: fresh, check, ok, fail, fx_gc, ...).
# Fixtures use invented names and paths only; everything runs in the sandbox with stubbed ps/kill/paseo/lsof.

# --- helpers: extra processes and env lines in a fresh sandbox ----------------------------------
CLX="/opt/homebrew/bin/claude --output-format stream-json --input-format stream-json --permission-prompt-tool stdio --mcp-config {}"
LX="Wed Sep 30 09:00:00 2026"
# a complete agent index: drop the deliberately malformed records and the symlink of the base sandbox
clean_index() { rm -f "$FX_PHOME/agents/slug-a/bad.json" "$FX_PHOME/agents/slug-a/link.json"
  find "$FX_PHOME/agents" -mindepth 1 -maxdepth 1 -name 'odd*' -exec rm -rf {} + ; }
add_ps() { fx_psrow "$@" >> "$FX_FIX/ps.txt"; fx_psrow "$@" >> "$FX_FIX/ps.recheck"; }   # pid ppid etime rssKB lstart cmd
# add_agent_env <pid> <agent id or -> [home]
add_agent_env() { local h="${3:-$FX_PHOME}" a=""; [ "$2" = - ] || a="PASEO_AGENT_ID=$2"
  echo "  $1 /opt/homebrew/bin/claude --output-format stream-json PATH=/usr/bin $a PASEO_HOME=$h" >> "$FX_FIX/env.txt"; }
# an extra claude child at a given parent with a given owner
add_claude() { add_ps "$1" "$2" 03:00:00 200000 "$LX" "$CLX"; add_agent_env "$1" "$3"; }
# the stale verdict of one pid from the JSON report
stale_of() { fx_gc report --json 2>/dev/null | jq -r --argjson p "$1" '(.procs.procs + .procs.orphans)[] | select(.pid == $p) | "\(.stale.eligible) \(.stale.why)"'; }
is_elig() { [ "$(stale_of "$1" | cut -d' ' -f1)" = true ]; }
not_elig() { [ "$(stale_of "$1" | cut -d' ' -f1)" = false ]; }
A_RUN=aaaaaaaa-0000-4000-8000-0000000000a1; A_BADREC=aaaaaaaa-0000-4000-8000-0000000000a2; A_ARCH2=aaaaaaaa-0000-4000-8000-0000000000a3

# --- (a) the stale rule needs an archived or missing owner, also at ppid 1 ----------------------
fresh; clean_index; nogc
fx_agent "$FX_PHOME/agents/slug-a" "$A_RUN" running - claude
fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude
add_claude 400 1 "$A_LIVE"; add_claude 401 1 "$A_RUN"; add_claude 402 1 -; add_claude 403 1 "$A_ARCH2"; add_claude 404 1 "$A_MISSING"
check "a: ppid 1, owner live (idle): never eligible" not_elig 400
check "a: ppid 1, owner running: never eligible" not_elig 401
check "a: ppid 1, no PASEO_AGENT_ID: never eligible" not_elig 402
check "a: ppid 1, owner archived: still eligible" is_elig 403
check "a: ppid 1, owner missing with a complete index: still eligible" is_elig 404
fx_gc report --apply --kill-stale-processes >/dev/null 2>&1
check "a: --apply signals the archived and missing owners' processes and never the live, running or ownerless ones" bash -c "for p in 403 404; do grep -qx -- \"-TERM \$p\" '$FX_LOGS/kill.log' || exit 1; done; ! grep -qE ' (400|401|402)\$' '$FX_LOGS/kill.log'"

fresh; nogc   # the base sandbox has unreadable records: the index is not complete
add_claude 404 1 "$A_MISSING"
check "a: ppid 1, owner id absent while an unreadable record exists: unknown, never eligible" not_elig 404
fresh; clean_index; nogc; printf '{not json\n' > "$FX_PHOME/agents/slug-a/$A_BADREC.json"
add_claude 405 1 "$A_BADREC"; add_claude 406 1 "$A_MISSING"
check "a: ppid 1, owner whose record is unreadable: never eligible" not_elig 405
check "a: an unreadable record elsewhere makes every absent owner unknown" not_elig 406
if [ "$(id -u)" != 0 ]; then   # a directory mode 000 stops nothing for root
fresh; clean_index; nogc; mkdir -p "$FX_PHOME/agents/slug-hidden"; chmod 000 "$FX_PHOME/agents/slug-hidden"
add_claude 407 1 "$A_MISSING"
fx_gc report --json > "$WORK/a-incomplete.json" 2>/dev/null
check "a: a failed find over agents/ (incomplete index): the absent owner is unknown, never eligible; --apply is refused" bash -c "jq -e '(.index.ok | not) and ((.procs.procs[] | select(.pid == 407) | .stale.eligible) == false) and ((.procs.procs[] | select(.pid == 407) | .ownerState) == \"unknown\")' '$WORK/a-incomplete.json' >/dev/null"
chmod 755 "$FX_PHOME/agents/slug-hidden"
else ok "a: (skipped as root) a failed find over agents/ makes the index incomplete"; fi

# the evaluation the recheck repeats: the owner is un-archived between evaluation and signal
fresh; nogc
cat > "$FX_SB/hook-live.sh" <<H
#!/bin/sh
f="\$(find "\$PASEO_HOME/agents" -type f -name '$A_STALE.json' | head -n 1)"; jq '.archivedAt = null' "\$f" > "\$f.tmp" && mv "\$f.tmp" "\$f"
H
chmod +x "$FX_SB/hook-live.sh"; FX_HOOK="$FX_SB/hook-live.sh"
fx_gc report --apply --kill-stale-processes >/dev/null 2>&1
check "a: the owner becomes live between evaluation and signal: the recheck refuses every ppid-1 kill (122, 130, 190)" bash -c "! test -s '$FX_LOGS/kill.log'"
unset FX_HOOK

# an open agent must never look archived or missing: empty, whitespace-only and multi-value records, odd archivedAt values, duplicate ids
A_OPEN=aaaaaaaa-0000-4000-8000-0000000000b1
open_scn() { fresh; clean_index; nogc; fx_agent "$FX_PHOME/agents/slug-a" "$A_OPEN" idle - claude; add_claude 440 1 "$A_OPEN"; add_claude 441 999 "$A_OPEN"; }
OREC() { echo "$FX_PHOME/agents/slug-a/$A_OPEN.json"; }
open_never() { not_elig 440 && not_elig 441; }   # at parent 1 and under a non-Paseo parent
open_scn; : > "$(OREC)"
check "a: a zero-byte record of an open agent: its processes (parent 1 and a non-Paseo parent) are never eligible" open_never
open_scn; printf ' \n\t \n' > "$(OREC)"
check "a: a whitespace-only record: never eligible" open_never
open_scn; printf '%s\n%s\n' "$(cat "$(OREC)")" "$(cat "$(OREC)")" > "$WORK/two.json"; cp "$WORK/two.json" "$(OREC)"
check "a: a record with several JSON values: never eligible" open_never
open_scn; fx_gc report --json 2>/dev/null | jq -e --arg id "$A_OPEN" '[.procs.procs[] | select(.pid == 440) | .ownerState] == ["live"]' >/dev/null
check "a: control: the same open agent with an intact record is live" test "$?" = 0
for v in '""' 0 true '{}' '"2026-13-45"' '"yesterday"'; do
  open_scn; jq ".archivedAt = $v" "$(OREC)" > "$WORK/rec.json" && cp "$WORK/rec.json" "$(OREC)"
  open_never && ok "a: archivedAt $v: processes at parent 1 and under a non-Paseo parent are never eligible" || fail "a: archivedAt $v: processes at parent 1 and under a non-Paseo parent are never eligible"
done
# duplicate ids, in both file orders (the find order is not assumed)
for first in slug-a slug-z; do
  second=slug-z; [ "$first" = slug-z ] && second=slug-a
  open_scn; rm -f "$(OREC)"; fx_agent "$FX_PHOME/agents/$first" "$A_OPEN" closed 30 claude; fx_agent "$FX_PHOME/agents/$second" "$A_OPEN" idle - claude
  open_never && ok "a: the same id archived in $first and live in $second: live, never eligible" || fail "a: the same id archived in $first and live in $second: live, never eligible"
done
open_scn; rm -f "$(OREC)"; fx_agent "$FX_PHOME/agents/slug-a" "$A_OPEN" closed 30 claude; fx_agent "$FX_PHOME/agents/slug-z" "$A_OPEN" closed 20 claude
is_elig 440 && is_elig 441 && ok "a: the same id archived in both records: archived, eligible" || fail "a: the same id archived in both records: archived, eligible"
open_scn; rm -f "$(OREC)"; fx_agent "$FX_PHOME/agents/slug-a" "$A_OPEN" closed 30 claude; fx_agent "$FX_PHOME/agents/slug-z" "$A_OPEN" closed 30 claude; jq '.archivedAt = 0' "$FX_PHOME/agents/slug-z/$A_OPEN.json" > "$WORK/rec.json" && cp "$WORK/rec.json" "$FX_PHOME/agents/slug-z/$A_OPEN.json"
open_never && ok "a: the same id archived and with an invalid archivedAt: unknown, never eligible" || fail "a: the same id archived and with an invalid archivedAt: unknown, never eligible"
# a file that is briefly empty during a rewrite only delays cleanup
open_scn; fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude; add_claude 442 1 "$A_ARCH2"; : > "$FX_PHOME/agents/slug-a/$A_ARCH2.json"
check "a: an archived agent's record that is empty at this moment delays the cleanup (not eligible now)" not_elig 442
fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude
check "a: ... and is eligible again once the record is whole" is_elig 442
# the schedules index has the same guarantee
fresh; : > "$FX_PHOME/schedules/00000012.json"; fx_gc report --json > "$WORK/a-sched.json" 2>/dev/null
check "a: an empty schedule file yields an unreadable row, not silence" jq -e '[.schedules[] | select(.path | endswith("00000012.json")) | .garbage] == [false]' "$WORK/a-sched.json"

