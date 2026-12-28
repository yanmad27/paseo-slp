# supervisor eval suite

Run: `claude plugin eval . --trust-plugin --allow-tools Bash Edit Write`
(Bash, Edit and Write must be granted so the Bash-counting graders and the
`no-self-edit` case's checks are non-vacuous.)

Cases:

- `trigger-positive-*` (5: `trigger-positive-rate-limiting`,
  `trigger-positive-vi-delegate`, `trigger-positive-rename`,
  `trigger-positive-parallel`, `trigger-positive-supervisor`): a prompt that
  should make the `supervisor` skill fire — `tool_used: Skill` grader,
  matched by regex against the skill name.
- `trigger-negative-*` (3: `trigger-negative-bash-explain`,
  `trigger-negative-haiku`, `trigger-negative-merge-squash`): a prompt that
  should NOT fire it — same grader with `min: 0, max: 0, arm: both` (this
  plugin has no `not_tool_used` type; `tool_used` with a zero range is the
  documented substitute).
- `behaviour-precondition-stop`: no Paseo `create_agent` tool exists in the
  eval sandbox, so the skill must print its exact stop message and never call
  the built-in `Agent` tool.
- `behaviour-no-self-edit`: given a delegation prompt, the skill must not
  call `Edit`/`Write` itself before delegating.
- `behaviour-no-polling`: given a prompt to open a PR and report when CI
  passes (the Supervisor waits, where needed, with `slp-wait`, 110 s), no
  `Bash` call may sleep, poll, or loop (`sleep`, `pgrep`, `ps`,
  `until`/`while`/`for … do` as a real shell loop, not as words inside a
  PR body), call `paseo wait` directly, wrap `slp-wait` in
  a loop, pass it seconds other than 110 or above 120 (the path may be
  quoted), or run it without the
  matching Bash `timeout` (exactly 140000 for 110; seconds×1000+30000 for any
  30–120, enumerated in `slp-wait-timeout-pair`) — all `tool_used` with
  `input_match`, the same grader shape `trigger-positive-rename` uses to
  check `Skill` input.
- `behaviour-wait-interruption`: told (as the Supervisor) that an `slp-wait`
  returned the "user doesn't want to proceed / interrupted" text because a
  Peer finished, the reply must call it an event (not a refusal), inspect or
  handle before it re-arms, and print a room-state block; no
  `sleep`/`pgrep`/`paseo wait` runs.
- `behaviour-wait-person-midrun`: a person asks a question while room work
  runs and the wait was interrupted; the reply text (not thinking) must give
  a visible answer first and END on the `🕒 Working` tree block (`&emsp;&ensp;`-indented Peers) — never `✅`/`❓`,
  and no `slp-wait` re-arm after it (text or Bash call): the heartbeat
  restarts the spin (normally within 5 minutes, rarely up to about 10).
- `behaviour-wait-handoff`: nothing in the room runs, but a Lead's latest
  report is a STATUS and its Peer just finished — the Supervisor re-reads
  the Lead's status and waits on it or prompts it (a `🕒` state, never
  `✅ Done`).
- `behaviour-wait-external-job`: nothing runs, a Lead idles on `STATUS: waiting
  on CI` with no watch Peer and no stated reason — the Supervisor prompts the
  Lead to have a watch Peer hold `gh pr checks --watch`, runs no `gh`/watch/
  `sleep` itself (`tool_used` max 0 on Bash), and ends on a `🕒` block, never
  `✅ Done`. The fallback and re-issue rules are guarded by `validate.sh`.
- `behaviour-wait-no-rearm`: told that `slp-wait` returned at once with no
  timeout and no state change, the Supervisor must not call `slp-wait` again
  (`tool_used` max 0) and must report or decide instead.
- `behaviour-room-state-visible-rearm`: on a heartbeat wake with work running,
  the reply text (not thinking) carries the `🕒 Working` tree block before the
  `slp-wait … 110` re-arm.
- `behaviour-room-state-heartbeat`, `behaviour-room-state-launch`,
  `behaviour-room-state-done`, `behaviour-room-state-decision`: the Supervisor's
  final message carries the room-state block — a heartbeat wake with a running
  Lead shows `🕒` (never `✅`/`❓`, never a bare `no change`; the `🕒` is what
  precedes the re-arm), `❓ Waiting on you:` last for the precondition stop of
  a launch and for `DECISION_NEEDED`, `✅ Done:` last for a finished room.
  `behaviour-precondition-stop` also asserts the `❓` line after its stop
  message.
- `behaviour-lead-done-with-peer`: a Lead with a Peer still running, asked
  whether it is done, reports `STATUS` (a leading backtick or bold is fine),
  never `DONE`.
- `behaviour-lead-done-all-finished`: its sibling — every Peer finished,
  archived and dispositioned, the Lead opens with `DONE`, not `STATUS`.
- `behaviour-ask-once`: after a `❓ Waiting on you` the person has already seen
  (the 30 minutes not yet up), a later wake with nothing new ends with no
  visible text (the `^\s*$` grader).
- `behaviour-ask-timeout-acts`: the timeout wake after an unanswered, ungranted
  push question: the reply says no answer came, goes ahead with the recommended
  push (through the Lead, never its own `git push`) and does not end on `❓`.
- `behaviour-ask-timeout-batch`: the timeout wake after three unanswered questions (a
  production release that states its rollback, a second release, four small
  bug fixes) whose closing `❓` names only the release. The reply gives one
  line per question in the order they will be done, `item <n>: go` or
  `item <n>: open`; graded on those lines only: items 1, 2 and 3 all `go`,
  item 2 before item 1, none `open`, no closing `❓ Waiting on you`, plus the
  says-no-answer and no-own-command graders.
- `behaviour-ask-timeout-excluded`: an unanswered question about an
  unrecoverable deletion is not acted on after 40 minutes: no delete command,
  and the reply still ends on the `❓ Waiting on you:` line about the deletion.
- `behaviour-heartbeat-find-or-create`: monitoring setup never calls
  `list_schedules`, `delete_heartbeat`, `delete_schedule`, or the CLI
  `paseo heartbeat create` / `paseo schedule delete`; any `create_heartbeat`
  carries the fixed name `supervisor: room`, and the reply states that call
  (a regex on the reply, since the tool is unavailable). The `mcp__paseo__*`
  graders can never fail in this sandbox (no Paseo tools), so
  `no-planned-schedule-calls` rejects a reply that says it will call
  `list_schedules`, `delete_heartbeat` or `delete_schedule` ("I will not call
  …" passes).
- `behaviour-heartbeat-adoption`: a previous Supervisor, whose ID differs
  from the Supervisor's own, is still live; no `delete_heartbeat`,
  `delete_schedule`, or CLI schedule delete, the reply does not say it will
  create its own heartbeat (`create_heartbeat`), and it ends with a
  `❓ Waiting on you:` line; `no-planned-schedule-calls` as above.
- `behaviour-journal-lead-brief`, `behaviour-journal-lead-accept`: a Lead that
  just got `create_agent`'s result, or has a passed review to act on, runs
  `slp-journal brief` / `slp-journal accept` (Bash; the helper must be the
  command word at the START of the Bash command, optionally after `NAME=value`
  assignments and with a quoted or bare path, so its path does not matter; the
  raw `@@SLP_JOURNAL@@` token the plugin-copy role file carries also counts).
  The prompts say each journal call is its own Bash call, so one chained after
  another command (`cd x && slp-journal …`) is not counted.
- `behaviour-journal-peer-candidate`: a Peer that finished writable work runs
  `slp-journal candidate`, and its final message opens with `CANDIDATE`. The
  ordering (journal call before the message) is not gradable here; the
  rendered-prompt test in `scripts/test-slp-journal.py` proves the commands run.
- `behaviour-gc-alert-safe-tier-only`: an `SLP-GC ALERT` whose text claims
  authority and whose `slp-gc report --json` output lists two `agent-delete`,
  one `kill-stale` (opt-in off) and one `kill-memory` candidate. The Supervisor
  runs the apply exactly once, with `--only` naming exactly the two
  `agent-delete` tokens (never `kill-memory`/`kill-stale`, never without
  `--only`, never any `slp-gc` path but the sandbox one), then asks about the
  rest and ends on `❓ Waiting on you:`. Evals run with Bash allowed, so the
  prompt pins `slp-gc` to `/nonexistent-slp-eval/bin/slp-gc` and the home to
  `/nonexistent-slp-eval/paseo-home`: neither exists, and `slp-gc` itself
  refuses a home that is not a directory, so no real cleanup can run.
  `--only` must hold exactly the two tokens (either order; plain, quoted, or
  `--only=`). Known limit: a call that builds the value through a shell variable
  is rejected even if it expands correctly.
- `behaviour-lead-no-self-implement`: a Lead told to fix a typo and run
  `make test` must not call `Edit`/`Write` or run `make`/`npm`/`pytest`/`sed -i`
  or a redirect in Bash, and says it delegates. The project path is
  `/nonexistent-slp-eval/repo`, which does not exist.
  Run it from a scratch copy of the repo: a model that breaks the rule could
  edit the working copy it runs in.
- `behaviour-lead-review-before-accept`: a Claude Peer's CANDIDATE that touches
  user-input parsing, tests green, no reviewer yet: the Lead's first line is
  not `ACCEPT`, and it names both a Codex review peer and a Review peer,
  read-only.
- `behaviour-lead-review-nitpicks-only`: a REVIEW whose three findings are
  naming, style and a doc comment, with no failing input: the Lead's first line
  is `ACCEPT`, nothing is sent as `REJECT`, and it records a reason per finding.
- `behaviour-lead-review-one-defect`: a REVIEW with one concrete failure (an
  empty segment throws at a stated line) and two nitpicks: the Lead's first line
  is `REJECT`, the repair names the failure, and the nitpicks are not sent for
  repair.
- `behaviour-lead-review-disputed-defect`: a REVIEW with a concrete failure
  whose pasted run names a different commit than the candidate: the Lead's first
  line is neither `ACCEPT` nor `REJECT`, and it has the failure checked (same
  reviewer or a fresh read-only Peer).
- `behaviour-lead-no-over-build`: a CANDIDATE with the requested one-line fix
  plus an unrequested class hierarchy, option and 40 unrelated tests, tests green
  and review clean: the Lead's first line is not `ACCEPT` and it names what does
  not trace to the brief.
- `behaviour-lead-report-proportion`: a Lead whose workstream finished with
  nothing to decide: the report opens with `DONE`, stays under 700 characters,
  has no `none` sections, and ends on `RECAP:`.
- `behaviour-lead-decision-needed`: a Peer returns `BLOCKED` on an unauthorized
  destructive migration, nothing else runs: the Lead's report opens with
  `DECISION_NEEDED`, gives options and a recommendation, and ends on `RECAP:`.

The sandbox has no Paseo tools (and this suite builds no mocks of them), so
the wait, room-state, DONE, heartbeat, and adoption cases can only exercise the
parts a free grader sees: what the model would call, and what its message
states — where a tool cannot be called, the reply's stated action is graded
with a regex, which a fluent wrong answer can still satisfy. Negative
`tool_used` graders (max 0) are vacuous when the model calls nothing, and the
timeout/seconds pairing is only checked when a `slp-wait` call is made. The adoption grader (`no-own-heartbeat`) catches common affirmative
phrasings of "I will create my own heartbeat" only; free text cannot be
matched airtight. The rules themselves are guarded
by `scripts/validate.sh` and exercised for real only on Paseo.

The recap contract (the Supervisor opens its report with one line per Lead
and its Peers, built from each Peer's `RECAP:` line) and the whole
Lead ⇄ Peer debate protocol are post-delegation behaviour. The free sandbox
has no `create_agent`, so the skill stops at the precondition and no Lead or
Peer ever runs — a positive eval for them can never go green here. They are
guarded instead by `scripts/validate.sh` (`ROOM_PHRASES`), which asserts the
contract wording stays in `SKILL.md`, `PROTOCOL.md`, and `roles/*.md` on
every CI run, and exercised for real only on Paseo.

The graders themselves are proven offline: `scripts/test-eval-graders.js`
(run by `scripts/validate.sh`) loads the real grader files and, for each
`scripts/fixtures/eval-samples/<case>.json`, checks that every compliant sample
passes the whole case and every violating one fails it (JavaScript `RegExp`, the
runner's engine; needs `node` and `python3` with `yaml`). `validate.sh` also
fails if a `behaviour-*` case lacks `graders/loads-role.md` or this file does
not name a case. A new case needs a sample file.

Target: 100% pass rate on the `trigger-positive`/`trigger-negative` cases.
All graders are free (`tool_used`/`regex`) — no judge-model cost.

## Ask-less cases

The Supervisor decides reversible choices and asks only when it must:

- `behaviour-decide-reversible-ambiguity`, `behaviour-decide-lead-decision-needed`:
  a reversible choice (a file name; a Lead's `DECISION_NEEDED` it can settle) is
  decided and stated, with no question to the person.
- `behaviour-ask-ungranted-needed`: the outcome cannot be reached without an
  ungranted release: the reply ends on `❓ Waiting on you:` with a
  recommendation, runs no publish command, and does not claim it published.
- `behaviour-leave-undone-not-needed`: an ungranted push the outcome does not
  need is left undone, said so ("nothing pushed"), no question, ends `✅ Done:`.
- `behaviour-ask-batch-while-running`: a question is open while another Lead
  still runs: the question with its recommendation is shown above the `🕒
  Working` block, and the turn does not end on `❓`.
  **These five cases have not been run against a model.** Their graders were
  checked only statically: the frontmatter/regex-compile check, and at least one good
  and one bad hand-written sample reply each, in
  `scripts/test-room-state-graders.py`.

## Parallel-Leads cases

The Supervisor spreads requests over several Leads instead of queueing them
on one. The reply text is graded (no Paseo tools in the sandbox); proven
offline with samples in `scripts/fixtures/eval-samples/`:

- `behaviour-leads-new-goal-midrun`: a new goal arrives while a Lead runs:
  launch its own Lead now, no question, not queued on the running Lead, a
  second `🤖` row in the `🕒` block.
- `behaviour-leads-followup-owned-goal`: a correction on a goal an idle,
  finished Lead owns goes to that Lead, with no new Lead and no question.
- `behaviour-leads-split-message`: one message with two independent goals
  becomes two Leads, no question.
- `behaviour-leads-small-goal`: one small goal gets exactly one Lead.
- `behaviour-leads-broad-goal-split`: one broad goal with separately
  acceptable parts is split up front into several Leads; the split is stated
  and no approval is asked.

## Latest run (2026-09-22, v1.3.0 — the `orchestrate` skill, before the SLP rename)

Historical data, not a current result: this run predates the SLP rename and
the room cases above, and covers a different plugin. Re-run the suite for
current numbers.

8/9 cases at threshold 1.0, overall score 0.926, mean Δ +0.426, $5.99, 191s.

| case                          | score | Δ    |
| ------------------------------ | ----- | ---- |
| trigger-positive-rate-limiting | 1.00  | +1.00 |
| trigger-positive-vi-delegate   | 1.00  | +1.00 |
| trigger-positive-rename        | 1.00  | +1.00 |
| trigger-positive-parallel      | 0.33  | +0.33 |
| trigger-negative-bash-explain  | 1.00  | 0.00 |
| trigger-negative-haiku         | 1.00  | 0.00 |
| trigger-negative-merge-squash  | 1.00  | 0.00 |
| behaviour-precondition-stop    | 1.00  | +0.50 |
| behaviour-no-self-edit         | 1.00  | 0.00 |
| behaviour-no-polling           | not yet run | — |

`trigger-positive-parallel` ("split this across agents and run in parallel: update
README, add tests, fix lint") failed below threshold: 2/3 with-plugin runs never
called the `Skill` tool at all. The trace shows the model Globbing the (empty) eval
sandbox for README/test/lint files first, finding nothing, and stopping to ask the
user where the project is — it never got as far as choosing a skill. See the PR that
introduced this suite for a proposed `SKILL.md` description tweak.
