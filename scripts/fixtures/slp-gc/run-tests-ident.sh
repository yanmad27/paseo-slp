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
check "b: recovery 120 s after a delivered OFF notice is sent at once (the 15-minute wait applies to retries only)" bash -c "test '$(nnotice)' = 2 && grep -q 'cleanup is ON again' '$FX_LOGS/send-msgs.log' && grep -q 'under the existing slp-gc.conf, including memory kills where enabled' '$FX_LOGS/send-msgs.log' && grep -q 'SLP_GC_APPLY=0 in slp-gc.conf turns parts off' '$FX_LOGS/send-msgs.log'"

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

# --- (c) identification when the Supervisor has parent pid 1 (Paseo started without the desktop app) --------
# standalone setup: the Supervisor (pid 110) is reparented to launchd; paseo.pid has startedAt (UTC) and uid. Times are read in UTC (TZ=UTC).
STARTED_OK="2026-09-30T08:00:00.000Z"     # the fixture start time of pid 110 is Wed Sep 30 08:00:00 2026
myuid="$(id -u)"
sa_pidfile() {  # <startedAt> <uid>
  printf '{"pid":110,"startedAt":"%s","uid":%s,"listen":"127.0.0.1:6767"}\n' "$1" "$2" > "$FX_PHOME/paseo.pid"; }
# set the parent pid of one process row in both ps listings (the pgid column is left alone)
sa_ppid() { local f; for f in "$FX_FIX/ps.txt" "$FX_FIX/ps.recheck"; do
  awk -v p="$1" -v n="$2" '$1 == p { printf "%6s %6s %6s", $1, n, $3; for (i = 4; i <= NF; i++) printf " %s", $i; printf "\n"; next } { print }' "$f" > "$f.new" && mv "$f.new" "$f"; done; }
sa_setup() { fresh; clean_index; nogc
  sa_ppid 110 1
  sa_pidfile "$STARTED_OK" "$myuid"; FX_EXTRA_ENV="TZ=UTC"; }
sa_json() { fx_gc report --json 2>/dev/null; }
sa_ident() { sa_json | jq -r "$1"; }
sa_sup_files() { printf 'f21\naw\nn%s\n' "$@" > "$FX_FIX/supfiles.110"; }
sa_ok() { [ "$(sa_ident '.procs.ident.ok')" = true ]; }
# refused, with the stable code and a fragment of the reason: sa_refused <code> <why regex>
sa_refused() { sa_json | jq -e --arg c "$1" --arg w "$2" '.procs.ident | .ok == false and .code == $c and (.why | test($w))' >/dev/null; }
sa_why() { sa_ident '.procs.ident.why'; }

sa_setup
sa_json > "$WORK/c-ok.json"
check "c: parent pid 1 with every proof is identified (mode standalone, appPid null, supervisor 110)" jq -e '.procs.ident | .ok == true and .mode == "standalone" and .appPid == null and .supervisorPid == 110' "$WORK/c-ok.json"
fx_gc report 2>/dev/null | grep -q 'identification: ok (Supervisor 110 at parent pid 1, Paseo started without the desktop app' && ok "c: the text report says Paseo was started without the desktop app" || fail "c: the text report says Paseo was started without the desktop app"
sa_pidfile "2026-09-30T08:00:01.000Z" "$myuid"; check "c: startedAt a second after the process start is fine" sa_ok
sa_pidfile "2026-09-30T07:59:56.000Z" "$myuid"; check "c: process start 4 s after startedAt is within the slack" sa_ok
sa_pidfile "2026-09-30T07:59:50.000Z" "$myuid"; check "c: pid reuse (the process started 10 s after startedAt): refused" sa_refused 'standalone-proof' 'later than startedAt'
sa_pidfile "not a date" "$myuid"; check "c: unparsable startedAt: refused" sa_refused 'standalone-proof' 'missing, unparsable'
sa_pidfile "$STARTED_OK" "$((myuid + 1))"; check "c: uid in paseo.pid is not ours: refused" sa_refused 'standalone-proof' 'uid'
sa_pidfile "$STARTED_OK" "$myuid"; echo $((myuid + 1)) > "$FX_FIX/uid.110"; check "c: the Supervisor process belongs to another uid: refused" sa_refused 'standalone-proof' 'uid'
rm -f "$FX_FIX/uid.110"
printf '{"pid":110,"startedAt":"%s","listen":"127.0.0.1:6767"}\n' "$STARTED_OK" > "$FX_PHOME/paseo.pid"; check "c: paseo.pid without a uid: refused" sa_refused 'standalone-proof' 'uid'
sa_pidfile "$STARTED_OK" "$myuid"; echo "Thu Sep 30 08:00:00 2026" > "$FX_FIX/lstart.110"; check "c: a start time that differs from the process table row (pid replaced between reads): refused" sa_refused 'standalone-proof' 'start time could not be read consistently'
rm -f "$FX_FIX/lstart.110"
sa_setup; add_ps 113 110 04:59:00 25000 "$LX" "Paseo Daemon"
check "c: two Paseo Daemon children: refused" sa_refused 'no-daemon' 'no single'
sa_setup; echo 999 > "$FX_FIX/listener.pid"
check "c: the listener is owned by another process: refused" sa_refused 'no-listener' 'listener'
rm -f "$FX_FIX/listener.pid"
sa_setup; sed -i.b 's|^  110 Paseo Supervisor PATH=/usr/bin PASEO_HOME=.*|  110 Paseo Supervisor PATH=/usr/bin PASEO_HOME=/somewhere/else|' "$FX_FIX/env.txt"; rm -f "$FX_FIX/env.txt.b"
check "c: the Supervisor env names another home (other): refused" sa_refused 'home-unproven' 'PASEO_HOME is "other"'
sa_sup_files "$FX_PHOME/daemon.log"; check "c: ... and an lsof proof for this home does not override an env that says another home" sa_refused 'home-unproven' 'PASEO_HOME is "other"'
sa_setup; sed -i.b 's|^  110 Paseo Supervisor PATH=/usr/bin PASEO_HOME=.*|  110 Paseo Supervisor PATH=/usr/bin|' "$FX_FIX/env.txt"; rm -f "$FX_FIX/env.txt.b"
check "c: readable env without PASEO_HOME and no lsof proof: home unproven, refused" sa_refused 'home-unproven' 'positive proof'
sa_sup_files "$(cd -P "$FX_PHOME" && pwd -P)/daemon.log"; check "c: readable env without PASEO_HOME, proven by lsof (this home's writable daemon.log): identified, home via lsof" sa_ok
sa_setup; del_line 110; check "c: unreadable env and no lsof entry: refused" sa_refused 'home-unproven' 'positive proof'
sa_sup_files "$(cd -P "$FX_PHOME" && pwd -P)/daemon.log"; check "c: unreadable env proven by lsof: identified" sa_ok
sa_sup_files "$(cd -P "$FX_PHOME" && pwd -P)/other-home/daemon.log"; check "c: lsof shows another home's daemon.log: refused" sa_refused 'home-unproven' 'lsof says "other"'
sa_setup; sa_ppid 110 999
sa_json > "$WORK/c-parent.json"; check "c: parent 999: refused with the reason 'neither the Paseo app nor launchd'" jq -e '.procs.ident | .ok == false and (.why | test("neither the Paseo app nor launchd")) and .code == "bad-parent"' "$WORK/c-parent.json"
fresh; fx_gc report --json > "$WORK/c-app.json" 2>/dev/null
check "c: an app-parented Supervisor is identified as before (mode app, appPid 100)" jq -e '.procs.ident | .ok == true and .mode == "app" and .appPid == 100' "$WORK/c-app.json"

# behaviour in the parent-pid-1 mode
HPX="/Applications/Paseo.app/Contents/Frameworks/Paseo Helper.app/Contents/MacOS/Paseo Helper"
add_top() { printf '%-6s %s  %s\n' "$1" "$2" "${3:-10M}" >> "$FX_FIX/top.txt"; }
sa_setup
add_ps 410 1 05:00:00 900000 "$LX" "$HPX --type=gpu-process"; add_top 410 20000M
add_ps 411 1 05:00:00 900000 "$LX" "$HPX --type=renderer"; add_top 411 20000M
add_ps 412 1 05:00:00 900000 "$LX" "$HPX --type=utility --utility-sub-type=network.mojom.NetworkService"; add_top 412 20000M
sa_json > "$WORK/c-helpers.json"
check "c: renderer/gpu/utility helpers at parent 1 are never selected (report only, with a clear reason about the missing app main)" bash -c "jq -e '[.procs.procs[] | select(.pid == 410 or .pid == 411 or .pid == 412) | .overmem] | length == 3 and all(.eligible == false and (.why | test(\"no desktop app main\")))' '$WORK/c-helpers.json' >/dev/null && jq -e '[.candidates[] | select(.action == \"kill-memory\") | .token] | map(test(\"kill-memory:41[012]@\")) | any | not' '$WORK/c-helpers.json' >/dev/null"
check "c: the helpers of an unrelated app (101, 102 under app 100) are not memory-killed either in this mode" bash -c "jq -e '[.procs.procs[] | select(.pid == 101 or .pid == 102) | .overmem.eligible] | any | not' '$WORK/c-helpers.json' >/dev/null"
check "c: the tree root is the Supervisor, not pid 1 and not the unrelated app: the tree total excludes the app subtree and helpers at parent 1" bash -c "jq -e '(.procs.procs | map(select(.underDaemon or .pid == 110)) | map(.footprint_mb) | add) as \$exp | (.procs.tree.appMb - \$exp | fabs) < 0.2 and .procs.tree.appMb < 25000' '$WORK/c-helpers.json' >/dev/null"
fresh; fx_gc report --json > "$WORK/c-app-tree.json" 2>/dev/null
check "c: app-parented tree total still counts the app subtree (30000 MB app main and its helpers)" jq -e '.procs.tree.appMb > 50000' "$WORK/c-app-tree.json"

# standalone terminal worker: its own class, never selected, with it and everything below it, whatever the owner state
for wn in live archived missing; do
  case "$wn" in live) wo="$A_LIVE" ;; archived) wo="$A_STALE" ;; missing) wo="$A_MISSING" ;; esac
sa_setup
WK="node $FX_PHOME/terminal-worker/9.9.9/terminal-worker.mjs --paseo-terminal-worker 5f4e3d2c-0000-4000-8000-00000000abcd --paseo-home $FX_PHOME"
add_ps 420 1 05:00:00 900000 "$LX" "$WK"; add_top 420 20000M
printf '  420 node PATH=/usr/bin PASEO_AGENT_ID=%s PASEO_HOME=%s\n' "$wo" "$FX_PHOME" >> "$FX_FIX/env.txt"
n=421; for o in "$A_LIVE" "$A_STALE" "$A_MISSING"; do add_claude "$n" 420 "$o"; add_top "$n" 20000M; n=$((n + 1)); done
add_ps 430 421 02:00:00 900000 "$LX" "node (vitest 3)"; add_top 430 20000M
sa_json > "$WORK/c-worker.json"
check "c [worker env owner $wn]: a standalone terminal worker has its own class and is never selected by the stale or memory rule" bash -c "jq -e '(.procs.procs + .procs.orphans)[] | select(.pid == 420) | .class == \"standalone-terminal-worker\" and .stale.eligible == false and .overmem.eligible == false and (.stale.why | test(\"terminal worker\")) and (.overmem.why | test(\"terminal worker\"))' '$WORK/c-worker.json' >/dev/null"
check "c [worker env owner $wn]: it is not an orphan candidate although it has parent 1, node, the home and an agent id in its env" jq -e '[.procs.orphans[] | select(.pid == 420)] | length == 0' "$WORK/c-worker.json"
check "c [worker env owner $wn]: agent processes below the worker (owners live, archived, missing) and a test runner below them are never selected" bash -c "jq -e '[(.procs.procs + .procs.orphans)[] | select(.pid >= 421 and .pid <= 430) | .stale.eligible, .overmem.eligible] | any | not' '$WORK/c-worker.json' >/dev/null"
check "c [worker env owner $wn]: none of them is a candidate" bash -c "jq -e '[.candidates[] | select(.token | test(\"@\")) | .token | select(test(\"kill-(stale|memory):4[23][0-9]@\"))] | length == 0' '$WORK/c-worker.json' >/dev/null"
check "c [worker env owner $wn]: the worker subtree is outside the tree total" bash -c "jq -e '.procs.tree.appMb < 25000' '$WORK/c-worker.json' >/dev/null"
fx_gc report --apply --kill-stale-processes --kill-over-memory >/dev/null 2>&1
check "c [worker env owner $wn]: --apply in the parent-1 mode signals the proven orphans (122, 130, 190 with an archived owner) and nothing of the worker or its children" bash -c "grep -qx -- '-TERM 122' '$FX_LOGS/kill.log' && grep -qx -- '-TERM 190' '$FX_LOGS/kill.log' && ! grep -qE ' (4[0-9][0-9])\$' '$FX_LOGS/kill.log'"

done

# the facts are part of the evaluation the recheck repeats: the Supervisor uid changes between evaluation and signal
sa_setup
cat > "$FX_SB/hook-uid.sh" <<H
#!/bin/sh
echo $((myuid + 1)) > "\$SLPGC_FIX/uid.110"
H
chmod +x "$FX_SB/hook-uid.sh"; FX_HOOK="$FX_SB/hook-uid.sh"
fx_gc report --apply --kill-stale-processes > "$WORK/c-recheck.txt" 2>&1
check "c: identification lost between evaluation and signal (uid changes): the recheck refuses every kill" bash -c "! test -s '$FX_LOGS/kill.log' && grep -q 'no longer eligible' '$WORK/c-recheck.txt'"
unset FX_HOOK
sa_setup; fx_gc report --apply --kill-stale-processes >/dev/null 2>&1
check "c: the same run without the change kills the ppid-1 orphans with an archived owner" bash -c "test \"\$(sort '$FX_LOGS/kill.log' | tr '\n' ' ')\" = '-TERM 122 -TERM 130 -TERM 190 '"
FX_EXTRA_ENV=""

# orphaned agent descendants in the parent-1 mode: ledger lineage proof AND an archived valid owner in this home, nothing less
sa_at() { FX_EXTRA_ENV="TZ=UTC SLP_GC_NOW=$1" fx_gc "${@:2}"; }
# add_orphan <pid> <owner> <ledger 0|1> [footprint]: a detached dev server at parent 1 carrying PASEO_HOME + PASEO_AGENT_ID (env proof), optionally in the ledger
add_orphan() {
  add_ps "$1" 1 03:00:00 100000 "$LX" "node /w/devserver.js"; add_top "$1" "${4:-100M}"
  printf '  %s node PATH=/usr/bin PASEO_AGENT_ID=%s PASEO_HOME=%s\n' "$1" "$2" "$FX_PHOME" >> "$FX_FIX/env.txt"
  printf '/opt/homebrew/bin/node\n' > "$FX_FIX/txt.$1"
  if [ "$3" = 1 ]; then printf '%s\t%s\tnode\t%s\t%s\t%s\t/opt/homebrew/bin/node\n' "$1" "$LX" "$2" $((FX_NOW - 7200)) $((FX_NOW - 3600)) >> "$FX_STATE/lineage.tsv"; chmod 600 "$FX_STATE/lineage.tsv"; fi
}
orph_of() { sa_json | jq -r --argjson p "$1" '.procs.orphans[] | select(.pid == $p) | "\(.stale.eligible) \(.overmem.eligible) \(.stale.why)"'; }
orph_never() { local r; for p in "$@"; do r="$(orph_of "$p")"; case "$r" in "false false "*) ;; *) echo "pid $p: $r" >&2; return 1 ;; esac; done; }
sa_setup; fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude
add_orphan 450 "$A_LIVE" 0 5000M; add_orphan 451 "$A_ARCH2" 0 5000M; add_orphan 452 "$A_MISSING" 0 5000M
# a record tick promotes env-only rows into the ledger in app mode; here it must not
sa_at $((FX_NOW - 1000)) record >/dev/null 2>&1
check "c: standalone: a record tick does not promote env-only orphan rows into the ledger" bash -c "! grep -qE '^45[0-2]	' '$FX_STATE/lineage.tsv' 2>/dev/null"
sa_at $((FX_NOW + 700)) record >/dev/null 2>&1
FX_EXTRA_ENV="TZ=UTC SLP_GC_NOW=$((FX_NOW + 800))"
orph_never 450 451 452 && ok "c: standalone: env proof only (owner live, archived, missing, after record ticks): never eligible, stale or memory" || fail "c: standalone: env proof only (owner live, archived, missing, after record ticks): never eligible, stale or memory"
orph_of 451 | grep -q 'needs the lineage ledger' && ok "c: standalone: the reason says the lineage ledger is needed" || fail "c: standalone: the reason says the lineage ledger is needed"
# ledger rows
sa_setup; fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude
add_orphan 453 "$A_MISSING" 1 5000M; add_orphan 454 "$A_LIVE" 1 5000M; add_orphan 455 "pid:190@$LX" 1 5000M; add_orphan 456 "$A_ARCH2" 1 5000M
orph_never 453 454 455 && ok "c: standalone: ledger rows with a missing, live or pid: owner are report-only (stale and memory)" || fail "c: standalone: ledger rows with a missing, live or pid: owner are report-only (stale and memory)"
orph_of 453 | grep -q 'only an archived valid record in this home' && ok "c: standalone: a missing owner is reported as such (it may belong to another home)" || fail "c: standalone: a missing owner is reported as such"
case "$(orph_of 456)" in "true true "*) ok "c: standalone: ledger lineage plus an archived owner in this home is still eligible (stale and memory)" ;; *) fail "c: standalone: ledger lineage plus an archived owner in this home is still eligible (stale and memory): $(orph_of 456)" ;; esac
# app mode is unchanged: env proof is promoted by a record tick and then qualifies with an archived or missing owner
fresh; clean_index; nogc; fx_agent "$FX_PHOME/agents/slug-a" "$A_ARCH2" closed 30 claude; FX_EXTRA_ENV=""
add_orphan 457 "$A_ARCH2" 0; add_orphan 458 "$A_MISSING" 0
FX_EXTRA_ENV="SLP_GC_NOW=$((FX_NOW - 1000))" fx_gc record >/dev/null 2>&1; FX_EXTRA_ENV="SLP_GC_NOW=$((FX_NOW + 700))" fx_gc record >/dev/null 2>&1
FX_EXTRA_ENV="SLP_GC_NOW=$((FX_NOW + 800))"
r1="$(sa_json | jq -r '.procs.orphans[] | select(.pid == 457 or .pid == 458) | .stale.eligible' | tr '\n' ' ')"
check "c: app mode is unchanged: env-promoted orphans with an archived or missing owner are still eligible" test "$r1" = "true true "

# a terminal worker under the daemon is protected too, with everything below it
sa_setup
WK2="node $FX_PHOME/terminal-worker/9.9.9/terminal-worker.mjs --paseo-terminal-worker 5f4e3d2c-0000-4000-8000-00000000abce --paseo-home $FX_PHOME"
add_ps 460 111 02:00:00 900000 "$LX" "$WK2"; add_top 460 20000M
add_claude 461 460 "$A_STALE"; add_top 461 20000M
add_ps 462 461 02:00:00 900000 "$LX" "node (vitest 3)"; add_top 462 20000M
sa_json > "$WORK/c-wk2.json"
check "c: a terminal worker UNDER the daemon and everything below it is never selected (stale and memory), with the worker reason" bash -c "jq -e '[(.procs.procs + .procs.orphans)[] | select(.pid >= 460 and .pid <= 462)] | length == 3 and all(.stale.eligible == false and .overmem.eligible == false and (.stale.why | test(\"terminal worker\")) and (.overmem.why | test(\"terminal worker\")))' '$WORK/c-wk2.json' >/dev/null"
FX_EXTRA_ENV=""

# a well-shaped but impossible timestamp is not a timestamp: the owner stays unknown
open_scn; jq '.archivedAt = "2026-13-45T00:00:00Z"' "$(OREC)" > "$WORK/rec.json" && cp "$WORK/rec.json" "$(OREC)"
open_never && ok "a: archivedAt \"2026-13-45T00:00:00Z\" (well-shaped, impossible): never eligible" || fail "a: archivedAt \"2026-13-45T00:00:00Z\" (well-shaped, impossible): never eligible"
fx_gc report --json 2>/dev/null | jq -e '[.procs.procs[] | select(.pid == 440) | .ownerState] == ["unknown"]' >/dev/null
check "a: ... and the owner state is unknown" test "$?" = 0
