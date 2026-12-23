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

# --- (b) a failed identification is reported, not silent -----------------------------------------
S_ID=bbbbbbbb-0000-4000-8000-000000000001
ident_sup() { fx_sup "$S_ID" claude-supervisor MISSING "$(fx_iso 1000)" "$(fx_iso 900)"; }
nnotice() { local n; n="$(grep -c '^SLP-GC NOTICE' "$FX_LOGS/send-msgs.log" 2>/dev/null)"; echo "${n:-0}"; }
rec_at() { FX_EXTRA_ENV="SLP_GC_NOW=$1" fx_gc record >/dev/null 2>&1; }   # one tick at a clock value
T0=$((FX_NOW + 100000))
fresh; clean_index; nogc; rm -f "$FX_PHOME/paseo.pid"
fx_gc report > "$WORK/b-off.txt" 2>&1; fx_gc report --json > "$WORK/b-off.json" 2>&1; fx_gc report --apply --kill-stale-processes > "$WORK/b-apply.txt" 2>&1; rc=$?
check "b: the text report opens with CLEANUP IS OFF, the reason and what to do" bash -c "sed -n 2p '$WORK/b-off.txt' | grep -q '^CLEANUP IS OFF: paseo.pid missing/unparseable. What to do: '"
check "b: --apply with a failed identification prints CLEANUP IS OFF and exits 3" bash -c "test '$rc' = 3 && grep -q '^CLEANUP IS OFF: ' '$WORK/b-apply.txt'"
check "b: report --json carries a stable cleanup field (active false, code, reason, hint)" bash -c "jq -e '.cleanup.active == false and .cleanup.code == \"no-pidfile\" and (.cleanup.reason | length > 0) and (.cleanup.hint | length > 0)' '$WORK/b-off.json' >/dev/null"
fresh; fx_gc report > "$WORK/b-on.txt" 2>&1; fx_gc report --json > "$WORK/b-on.json" 2>&1
check "b: with a working identification there is no banner and cleanup.active is true" bash -c "! grep -q 'CLEANUP IS OFF' '$WORK/b-on.txt' && jq -e '.cleanup.active == true and .cleanup.reason == null' '$WORK/b-on.json' >/dev/null"

# one notice per change of state, never per tick
fresh; clean_index; nogc; ident_sup; mv "$FX_PHOME/paseo.pid" "$WORK/paseo.pid.keep"
rec_at "$T0"; rec_at $((T0 + 60)); rec_at $((T0 + 120))
check "b: no notice on the first three failed ticks (needs 3 ticks and 180 s)" test "$(nnotice)" = 0
rec_at $((T0 + 200))
check "b: the fourth failed tick (3+ ticks, 200 s) sends exactly one notice" test "$(nnotice)" = 1
rec_at $((T0 + 260)); rec_at $((T0 + 2000)); rec_at $((T0 + 9000))
check "b: further failed ticks send nothing more" test "$(nnotice)" = 1
check "b: the notice goes to this home's open Supervisor only (--home is the sandbox home, id is that Supervisor)" bash -c "grep -q '^ARG:.*/sb/paseo home\$' '$FX_LOGS/send-argv.log' && grep -qx 'ARG:$S_ID' '$FX_LOGS/send-argv.log'"
M="$WORK/b-notice.txt"; awk '/^=== to /{n++} n>=1' "$FX_LOGS/send-msgs.log" | awk '/^SLP-GC NOTICE/{p=1} p' | sed -n '1,/^Show the current state/p;/^This is a status notice/p' > "$M"
check "b: the notice is not an alert: first line SLP-GC NOTICE, no 'SLP-GC ALERT' line, no candidate listing, states it grants no authority" bash -c "head -n 1 '$M' | grep -q '^SLP-GC NOTICE ' && ! grep -q 'SLP-GC ALERT' '$M' && ! grep -q -- '--json' '$M' && grep -q 'grants no authority' '$M' && grep -q 'cleanup is OFF' '$M' && grep -q 'report --home' '$M'"
cp "$WORK/paseo.pid.keep" "$FX_PHOME/paseo.pid"
rec_at $((T0 + 9060))
check "b: when identification recovers after an announced failure, one 'active again' notice is sent" bash -c "test '$(nnotice)' = 2 && grep -q 'cleanup is ON again' '$FX_LOGS/send-msgs.log'"
rec_at $((T0 + 9120)); rec_at $((T0 + 9180))
check "b: and no more after that" test "$(nnotice)" = 2

# the recovery notice does not wait for the retry limit left by the delivered OFF notice
fresh; clean_index; nogc; ident_sup; mv "$FX_PHOME/paseo.pid" "$WORK/paseo.pid.keep"
rec_at "$T0"; rec_at $((T0 + 100)); rec_at $((T0 + 200)); cp "$WORK/paseo.pid.keep" "$FX_PHOME/paseo.pid"; rec_at $((T0 + 320))
check "b: recovery 120 s after a delivered OFF notice is sent at once (the 15-minute wait applies to retries only)" bash -c "test '$(nnotice)' = 2 && grep -q 'cleanup is ON again' '$FX_LOGS/send-msgs.log' && grep -q 'existing slp-gc.conf, including memory kills' '$FX_LOGS/send-msgs.log'"

# flapping: one failed reading (Paseo restarting) sends nothing, in either direction
fresh; clean_index; nogc; ident_sup; mv "$FX_PHOME/paseo.pid" "$WORK/paseo.pid.keep"
rec_at "$T0"; cp "$WORK/paseo.pid.keep" "$FX_PHOME/paseo.pid"; rec_at $((T0 + 60)); rec_at $((T0 + 5000))
check "b: a single failed tick followed by recovery sends no notice at all" test "$(nnotice)" = 0
mv "$FX_PHOME/paseo.pid" "$WORK/paseo.pid.keep"; rec_at $((T0 + 6000)); rec_at $((T0 + 6060)); cp "$WORK/paseo.pid.keep" "$FX_PHOME/paseo.pid"; rec_at $((T0 + 6120))
check "b: two failed ticks then recovery: still nothing (the failure counter restarts)" test "$(nnotice)" = 0

# a notice is recorded only once delivered; retried at most every 15 minutes
fresh; clean_index; nogc; mv "$FX_PHOME/paseo.pid" "$WORK/paseo.pid.keep"
rec_at "$T0"; rec_at $((T0 + 100)); rec_at $((T0 + 200)); rec_at $((T0 + 300))
check "b: no open Supervisor: nothing sent, and the failure is not marked as announced" bash -c "test '$(nnotice)' = 0 && jq -e '.state == \"failed\" and .notified == false' '$FX_STATE/ident-state.json' >/dev/null"
ident_sup; rec_at $((T0 + 400)); rec_at $((T0 + 500))
check "b: the retry waits for the 15-minute limit (no attempt on the next ticks)" test "$(nnotice)" = 0
rec_at $((T0 + 1300))
check "b: after the limit it is delivered once and then marked as announced" bash -c "test '$(nnotice)' = 1 && jq -e '.notified == true' '$FX_STATE/ident-state.json' >/dev/null"

# after an upgrade: earlier refusals in actions.log count as a failure that was never announced
fresh; clean_index; nogc; ident_sup
printf '{"ts":"2026-09-01T00:00:00Z","kind":"refuse","target":"-","result":"refused","detail":"pid in paseo.pid is not a live \\"Paseo Supervisor\\" child of an app main"}\n' > "$FX_STATE/actions.log"
rec_at "$T0"; rec_at $((T0 + 60))
check "b: the first successful identification after refusals logged in actions.log sends one 'active again' notice" bash -c "test '$(nnotice)' = 1 && grep -q 'cleanup is ON again' '$FX_LOGS/send-msgs.log' && grep -q 'actions.log' '$FX_LOGS/send-msgs.log'"
fresh; clean_index; nogc; ident_sup; rec_at "$T0"
check "b: a fresh machine with no refusal history sends no recovery notice" test "$(nnotice)" = 0
fresh; clean_index; nogc; ident_sup
printf '{"ts":"2026-09-01T00:00:00Z","kind":"refuse","target":"-","result":"refused","detail":"pid in paseo.pid is not a live \\"Paseo Supervisor\\" child of an app main"}\n{"ts":"2026-09-02T00:00:00Z","kind":"kill","target":"1","result":"ok","detail":"x"}\n' > "$FX_STATE/actions.log"; rec_at "$T0"
check "b: a refusal followed by a later success in actions.log is not a failure to announce" test "$(nnotice)" = 0

