# paseo-slp

A Claude Code plugin for a three-seat agent room in [Paseo](https://paseo.sh) — **S**upervisor →
**L**ead → **P**eers (SLP), modeled on
[hoangnb24/codex-room-setup](https://github.com/hoangnb24/codex-room-setup).
You talk only to the **Supervisor**. It pins down what you want, launches
**Lead** agents, and keeps them and their **Peers** on course — checking each
plan against your intent and watching the room for drift. Each Lead owns one
project's technical outcome and delegates to Claude Peers routed to the
cheapest capable model tier, with Codex Peers for cross-family review or on
request; Peers may push back on their Lead with evidence. Everything runs on
Claude except Peers, which can also be Codex. Nobody above Peer edits files
or writes code.

[![License: MIT](https://img.shields.io/github/license/yanmad27/paseo-slp)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/yanmad27/paseo-slp)](https://github.com/yanmad27/paseo-slp/releases)
[![Works with Paseo](https://img.shields.io/badge/works%20with-Paseo-2b6cb0)](https://paseo.sh)

## Contents

- [Room model](#room-model)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Install](#install)
- [Paseo configuration](#paseo-configuration)
- [Jev switch](#jev-switch)
- [Restart & verify](#restart--verify)
- [Upgrade](#upgrade)
- [slp-gc](#slp-gc)
- [Troubleshooting](#troubleshooting)
- [Usage](#usage)

## Room model

<img src="assets/room.png" alt="You, Supervisor, Lead and Peer: each passes work down and reports back up" width="360">

*Down:* instruction, brief, dispositions (`ACCEPT`, `REJECT`, `ANSWER`). *Up:* reports (`DONE`, `STATUS`, `DECISION_NEEDED`) and Peer signals, plus mid-work messages. Source: [`assets/room.d2`](assets/room.d2).

| Seat | Owns | Never |
|---|---|---|
| **Supervisor** (the Supervisor profile, or `/supervisor`) | Your only point of contact. Pins down your intent (outcome, non-goals, authority, acceptance evidence), launches Leads, checks each Lead's plan against that intent, watches the room on a Paseo heartbeat for drift — wrong target, scope creep, rabbit holes, unauthorized actions, acceptance without evidence, open loops — questions the Lead with evidence, decides reversible choices itself (and tells you), and brings you only what needs your authority | Edits code, runs validation, accepts work, talks to Peers, or asks a healthy Lead for reports |
| **Lead** | One project's technical outcome inside the course the Supervisor set: plan, Peer tiering (Jev, when on), plan review, committee, independent review, explicit `ACCEPT`/`REJECT` of each candidate | Implements, launches another Lead, or changes what you get without asking |
| **Peer** (Claude or Codex) | One bounded outcome in one write scope, with its own proof — or a read-only review. Talks with its Lead both ways | Spawns or coordinates agents, talks to anyone but its Lead, or accepts its own work |

**Lead ⇄ Peer.** A Peer reports at the end of its turn, and can also message
its Lead mid-work (`send_agent_prompt`; the brief names the Lead's agent ID)
with a question, a missing dependency, or an early challenge while it keeps
working on unaffected parts. Because a message to a running
agent joins its turn, a Peer only sends when its Lead is idle,
and the Lead's short answer lets the Peer resume where it was.

**Debate.** A Peer that finds the Lead's premise wrong answers with a signal
instead of complying: `REOPEN_REQUEST` (failed premise), `DEPENDENCY_REQUEST`
(unowned prerequisite), `BLOCKED`, or `QUESTION`, each with evidence. The Lead
must concede with a `REVISED BRIEF` or `HOLD` with counter-evidence; the Peer
may rebut once more with new evidence. After two rounds the Lead decides and
records the dissent (optionally after a tie-break from a read-only Peer or the
Codex review peer); a dispute on the product goal, cost, external effects, or
irreversible risk goes up as `DECISION_NEEDED` and is yours, unless it is
inside granted authority and cheap to undo, when the Supervisor settles it.

The shared contract lives in [`skills/supervisor/PROTOCOL.md`](skills/supervisor/PROTOCOL.md);
role instructions in [`roles/lead.md`](skills/supervisor/roles/lead.md) and
[`roles/peer.md`](skills/supervisor/roles/peer.md). They are adapted from the
Codex Room overlays in [hoangnb24/codex-room-setup](https://github.com/hoangnb24/codex-room-setup).
A target project can add local rules in its own `docs/WORKSPACE_PROTOCOL.md`.
Every seat draws diagrams with `d2` as a PNG you see in chat and docs, never ASCII art.

## Requirements

- Claude Code with a subscription (for `claude setup-token`), and the Codex CLI for the Codex Peers
- Paseo, with the daemon config described below
- `jq` and `curl` (used by `install.sh`)
- Optional: [`d2`](https://d2lang.com) (`brew install d2`), so the seats draw diagrams as pictures; without it they use mermaid
- Optional, off by default: the [`ask-jev`](https://github.com/yanmad27/ask-jev) Claude Code plugin. Turn it on with `install.sh --jev` (see [Jev switch](#jev-switch)); each Lead then uses it to pick the Peer tier and to gate escalation. Off, the manual routing rules apply.

Enable Paseo MCP tool injection in `~/.paseo/config.json`:

```json
{
  "daemon": {
    "mcp": {
      "enabled": true,
      "injectIntoAgents": true
    }
  }
}
```

> [!IMPORTANT]
> Without `injectIntoAgents: true`, the Supervisor and Lead will not have the `create_agent` tool.

## Quick start

1. Get a Claude token for the room's seats — they all share it:

   ```sh
   claude setup-token
   ```

   Log in in the browser, paste the code it shows back into that terminal,
   and leave the printed `sk-ant-oat01-…` line on screen.

2. In another terminal, install everything — the `/supervisor` skill, the
   seat runtimes and role prompts, and the Paseo profiles — and reload the
   Paseo daemon:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/yanmad27/paseo-slp/main/install.sh | bash
   ```

   When it asks for the token, copy the `sk-ant-oat01-…` line from step 1 and
   paste it (input is hidden). It is saved to `~/.config/slp-room/auth`
   (mode 600) and reused on every later run.

3. Open an agent on the **Supervisor** profile in Paseo and describe the goal — no `/supervisor` needed.

Run the same command again whenever you want the latest version; add
`-s -- --token` (`./install.sh --token` in a clone) to replace the token.

**No subscription token?** Point the seats at any Anthropic-compatible proxy or
gateway (9router, OmniRoute, CLIProxyAPI, LiteLLM, …) instead: at the prompt
choose *2*, or run with `--endpoint` (`-s -- --endpoint` when piped), then give
its base URL and key. See [Custom endpoint](#custom-endpoint-instead-of-a-token).
Or skip the prompts and pass both in one command — the variables go after the
pipe, on the `bash` side:

```sh
curl -fsSL https://raw.githubusercontent.com/yanmad27/paseo-slp/main/install.sh | SLP_CLAUDE_BASE_URL=https://gateway.example.com SLP_CLAUDE_AUTH_TOKEN=<key> bash
```

## Install

`install.sh` is the one script for installing and updating. Each run:

0. removes v1 if it is there — the `orchestrate@my-orchestrate-skill` plugin
   and marketplace (see [Upgrade](#upgrade));
1. copies the `/supervisor` skill to `~/.claude/skills/supervisor` (and
   removes a v1 `~/.claude/skills/orchestrate` copy);
2. builds the per-seat runtimes in `~/.config/slp-room` — Claude for the
   Supervisor, Lead, and Peers, Codex for the Codex Peers (see
   [Role prompts](#role-prompts));
3. writes the room's profiles and providers into `~/.paseo/config.json`,
   backing up the old file as `config.json.bak-<timestamp>`;
4. runs `paseo daemon reload`;
5. installs [slp-gc](#slp-gc) and its launchd agent — in the default and `--paseo-only` modes unless you pass `--no-gc`.

Piped, it downloads the repository from GitHub; from a clone
(`git clone https://github.com/yanmad27/paseo-slp.git && cd paseo-slp && ./install.sh`)
it uses the checkout.

| Option | Effect |
|---|---|
| `--skill-only` | Only steps 0-1 |
| `--paseo-only` | Only steps 0 and 2-5 — e.g. when the skill comes from the plugin marketplace |
| `--no-reload` | Skip `paseo daemon reload` |
| `--gc-only`, `--no-gc`, `--no-gc-launchd`, `--gc-apply`, `--gc-kill-stale`, `--gc-kill-memory`, `--gc-kill`, `--gc-report-only` | slp-gc install and opt-ins — see [slp-gc](#slp-gc) |
| `SLP_REF=<branch or tag>` | Install that version instead of `main` (piped runs) |
| `SLP_ROOM_HOME=<dir>` | Build the runtimes somewhere other than `~/.config/slp-room` |
| `--token` | Ask for a new Claude token and replace the saved one (e.g. to rotate it) |
| `slp-token add\|list\|use\|remove` | Not an install flag: [switch between several saved tokens](#switching-claude-tokens) without reinstalling |
| `SLP_CLAUDE_OAUTH_TOKEN=<token>` | Use this token instead of the one saved in `~/.config/slp-room/auth` (no prompt) |
| `--endpoint` | Ask for a custom Anthropic-compatible base URL and key (and how to send it) instead of a token |
| `SLP_CLAUDE_BASE_URL=<url>` `SLP_CLAUDE_AUTH_TOKEN=<key>` | Use this endpoint and key, saved for later runs (no prompt; the key is never taken as an argument). `SLP_CLAUDE_API_KEY` is still accepted as an older alias for `SLP_CLAUDE_AUTH_TOKEN`; if both are set and differ, the install stops before changing anything |
| `SLP_CLAUDE_AUTH_HEADER=bearer\|x-api-key` | How the key is sent; default `bearer` |

> [!NOTE]
> Plugin marketplace alternative: `/plugin marketplace add yanmad27/paseo-slp`, then (in a separate turn) `/plugin install paseo-slp@paseo-slp`, then run `install.sh --paseo-only`. Don't combine the plugin with a full `install.sh` run, or you get the skill twice.

> [!NOTE]
> You do **not** need Paseo's built-in skills (`paseo`, `paseo-committee`, `paseo-advisor`, `paseo-handoff`, …). Leads run their own committee and plan review using the Review peer and Codex review peer profiles. Leave the built-ins uninstalled to avoid a Lead picking up a competing delegation workflow.

## Paseo configuration

`install.sh` writes eight agent profiles and six providers into
`~/.paseo/config.json`. Every Lead and writable Peer seat runs with full permissions
(Claude `bypassPermissions`, Codex `full-access`). `Review peer` and `Codex review peer`
run on `claude-reviewer` / `codex-reviewer`, whose runtimes attempt to restrict
writes, network and credentials; nothing counts as enforced until you run
`~/.config/slp-room/bin/slp-reviewer-check` ([docs/REVIEWER_SANDBOX.md](docs/REVIEWER_SANDBOX.md)),
and their briefs still say read-only. Thinking: Supervisor high, Lead medium,
review peers medium, every other Peer low.

| Profile | Provider | Model | Mode | Use for |
|---|---|---|---|---|
| **Supervisor** | `claude-supervisor` | `claude-opus-5-6` (thinking: high) | `bypassPermissions` | The seat you talk to; the Supervisor role is its system prompt. High thinking for judging drift; every inspection (each `slp-wait` timeout, about every 2 minutes while it spins, or heartbeat wake while idle, about every 5 minutes) is a turn at that level. |
| **Lead** | `claude-lead` | `claude-opus-5-6` (thinking: medium) | `bypassPermissions` | Launched by the Supervisor: owns one project's technical outcome, dispatches Peers, accepts or rejects candidates |
| **Cheap peer** | `claude-peer` | `claude-haiku-5-5` (thinking: low) | `bypassPermissions` | Extraction, classification, summaries of supplied text, formatting, log triage, mechanical refactors — the down-tier target |
| **Peer** | `claude-peer` | `claude-sonnet-5-5` (thinking: low) | `bypassPermissions` | Default tier for implementation, debugging, and research |
| **Expensive peer** | `claude-peer` | `claude-opus-5-6` (thinking: low) | `bypassPermissions` | Hard problems only: architecture decisions, cross-module refactors with invariants, subtle concurrency/data bugs — chosen by Jev routing (when Jev is on) or escalation, never by default |
| **Review peer** | `claude-peer` | `claude-sonnet-5-5` (thinking: medium) | `bypassPermissions` | Read-only Peer: reviews Codex-written candidates (and security-sensitive ones with `security-review`), architecture questions, committee member |
| **Codex peer** | `codex-peer` | `gpt-6.1-sol` (thinking: low) | `full-access` | Writable Peer from another model family — only when you ask for Codex, or to retry a task a Claude Peer already failed. Not a tier. |
| **Codex review peer** | `codex-peer` | `gpt-6.1-sol` (thinking: medium) | `full-access` | Read-only cross-family reviewer of Claude-written candidates, plan reviewer, committee member, debate tie-breaker |

| Provider | Extends | Agent tools |
|---|---|---|
| `claude-supervisor` | `claude` | Every Paseo tool: launching Leads, heartbeats, recovery. No `paseo run`/`send`/`import` from Bash — agents only come from `create_agent`. The only seat that runs `slp-wait` |
| `claude-lead` | `claude` | Everything a Lead needs to launch and steer Peers; no heartbeat/schedule control (monitoring is the Supervisor's); no `slp-wait` |
| `claude-peer`, `codex-peer` | `claude`, `codex` | `send_agent_prompt` (to talk back to the Lead) and the read-only status tools; no `create_agent`, `cancel_agent`, `kill_agent`, `archive_agent`, `update_agent`, `set_agent_mode`, workspace creation, schedule/heartbeat control, `respond_to_permission`, or `slp-wait` |

**Spawning is controlled.** Only `create_agent` creates agents, and only
the Supervisor (Leads) and Leads (Peers) have it. Every Claude seat also
loses the built-in `Agent`/`Task` sub-agent tool and cannot start nested
`claude`/`codex` runs from Bash — by name or by the absolute path of any copy
on your `PATH` (and its symlink target), found at install time; Leads and
Peers cannot use the `paseo` CLI at all (so no `paseo run` around the MCP
tools). The Supervisor's one extra is `slp-wait`, installed beside the room
files (`~/.config/slp-room/bin/slp-wait`), which blocks on a single agent and
only ever calls `paseo wait`; Leads and Peers are denied it by name and by
path. Codex Peers get the same through their runtime's execpolicy rules
(enforced even in full access, and through `zsh -lc` wrappers), plus
native sub-agents off (`agents.enabled`, `features.multi_agent`,
`features.multi_agent_v2`). What remains is prompt-level: a script that
calls one of them from a location the installer did not see.

### Role prompts

Paseo has no per-agent system prompt, so the role lives in the provider — the
way codex-room-setup does it with one `CODEX_HOME` per role:

- **`claude-supervisor`, `claude-lead`, `claude-peer`** each run in their own
  Claude Code runtime, `~/.config/slp-room/claude-{supervisor,lead,peer}`, via
  `CLAUDE_CONFIG_DIR`. The runtime's **output style** `slp-<seat>` is
  `PROTOCOL.md` + the seat's role with `keep-coding-instructions: true`, so
  the role is part of the system prompt and survives compaction. The runtime
  copies your `~/.claude/settings.json` (plus the output style), links your
  plugins, agents, commands, `CLAUDE.md`, and every skill **except
  `supervisor`** — no seat loads the `/supervisor` skill on top of its own
  role. Every seat's `ROOM_DIR` is the stable copy in
  `~/.config/slp-room/room`.
- **Auth** is shared through one `claude setup-token` token. `install.sh`
  asks for it on the terminal when it has none (or with `--token`), keeps it
  in `~/.config/slp-room/auth` (mode 600), puts it into every Claude
  seat's provider as `CLAUDE_CODE_OAUTH_TOKEN`, and keeps
  `~/.paseo/config.json` and its backups at mode `600`. Without a token it
  leaves the variable out; then log in once per runtime instead:
  `CLAUDE_CONFIG_DIR=~/.config/slp-room/claude-<supervisor|lead|peer> claude`
  → `/login`. Instead of a token you can use a custom endpoint, below; to keep several tokens and switch between them, see [Switching Claude tokens](#switching-claude-tokens).
- **`codex-peer`** runs Codex in its own runtime too, `CODEX_HOME=~/.config/slp-room/codex-peer`
  (as codex-room-setup does): `auth.json` linked to yours, a copy of your
  `config.toml`, your `AGENTS.md`/skills/plugins, and `rules/room.rules`
  that forbids `paseo`/`claude`/`codex`. The launcher
  `~/.config/slp-room/bin/codex-peer` passes the Peer prompt as
  `-c developer_instructions='''…'''`.

Briefs still name the room files, so a seat launched without its prompt
reads them instead.

### Switching Claude tokens

Token mode only (not for a [custom endpoint](#custom-endpoint-instead-of-a-token), where `use` refuses and changes nothing). Keep several `claude setup-token` tokens under names and switch the seats between them without reinstalling or re-pasting:

```bash
~/.config/slp-room/bin/slp-token add work      # token read with no echo from the terminal, or from stdin
~/.config/slp-room/bin/slp-token list          # names, the one in use marked *, values masked
~/.config/slp-room/bin/slp-token use work      # switch every Claude seat, then paseo daemon reload
~/.config/slp-room/bin/slp-token remove old    # refuses the token in use
```

- `add` never takes the token as an argument or from the environment, and refuses an existing name unless you pass `--force`. Names are letters, digits, `.`, `_`, `-`, with no leading dot.
- Tokens live one per file in `~/.config/slp-room/tokens/` (directory `700`, files `600`). The token in use stays the `token=` line of `~/.config/slp-room/auth`, which is what `install.sh` reads, so a later install keeps the token you switched to. The name in use is the stored name whose value equals it.
- **Migration:** nothing to do. The first `slp-token` command on an install that has a token in `auth` and no saved tokens saves it as `default`. A token you later install with `install.sh --token` is not saved automatically: `slp-token add <name>` it if you want to switch back to it.
- `use` rewrites `CLAUDE_CODE_OAUTH_TOKEN` only on the providers that already carry it, in `~/.paseo/config.json` (mode kept `600`), then updates `token=` in `auth`. If the name is missing, the config is unparseable or unwritable, or no provider carries the key, both files are left exactly as they were and it exits non-zero. `--no-reload` (or `SLP_TOKEN_NO_RELOAD=1`) skips the reload; run `paseo daemon reload` yourself. `use` refuses when the token in use is not saved (e.g. after `install.sh --token`), so it is never lost: `slp-token add <name>` it first, or pass `--force`. The switch ignores Ctrl-C, `TERM` and `HUP` while it runs, so it always completes, and it restores `config.json` if the `auth` write fails; after a `kill -9` or power loss, re-run `slp-token use <name>` to make both files agree again.
- **Running agents:** Paseo builds each provider's environment when the daemon starts or on `paseo daemon reload`, not from `config.json` at each launch, so `use` reloads. A reload gives agents created or resumed afterwards the new token; an agent session already running keeps the token it started with (its Claude process, and any restart of it, reuse the session's own settings) until it is recreated or resumed. After a usage-limit error, switch with `slp-token use <other>` and resume or relaunch the affected agent. (Source: `@getpaseo/server` `daemon-config-store.js` lists `agents.providers` as reloadable; `provider-snapshot-manager.js` `prepareMutableProviderConfig` rebuilds provider definitions and clients; `providers/claude/agent.js` `ClaudeAgentSession` keeps its construction-time `runtimeSettings` for `claudeQuery`.)

### Custom endpoint instead of a token

Any Anthropic-compatible proxy or gateway works (examples: 9router, OmniRoute,
CLIProxyAPI, LiteLLM); nothing about it is assumed beyond a base URL and a key,
and model names are not remapped. Every Claude seat's provider then gets
`ANTHROPIC_BASE_URL` plus exactly one key variable, and never
`CLAUDE_CODE_OAUTH_TOKEN`:

| Key sent as | Provider env | Pick with |
|---|---|---|
| `Authorization: Bearer <key>` (default) | `ANTHROPIC_AUTH_TOKEN` | `SLP_CLAUDE_AUTH_HEADER=bearer`, or option 1 at the prompt |
| `x-api-key: <key>` | `ANTHROPIC_API_KEY` | `SLP_CLAUDE_AUTH_HEADER=x-api-key`, or option 2 |

`x-api-key` renders `ANTHROPIC_API_KEY`, which Claude may ask to approve in an
interactive session; Bearer, the default, avoids that.

Interactive: choose *2* at the sign-in prompt, or run `install.sh --endpoint`
(base URL, then the key with hidden input, then the header form; Enter keeps
what is saved). Non-interactive:

```sh
curl -fsSL https://raw.githubusercontent.com/yanmad27/paseo-slp/main/install.sh | SLP_CLAUDE_BASE_URL=https://gateway.example.com SLP_CLAUDE_AUTH_TOKEN=<key> bash
```

The variables sit on the `bash` side of the pipe; placed before `curl` they
would never reach the script. Add `SLP_CLAUDE_AUTH_HEADER=x-api-key` there to
send the key as `x-api-key`. From a clone:
`SLP_CLAUDE_BASE_URL=https://gateway.example.com SLP_CLAUDE_AUTH_TOKEN=<key> ./install.sh`

The Claude CLI appends `/v1/messages` itself, so the base URL normally has no
`/v1`; check your proxy's docs for Anthropic clients. It must be an `http://`
or `https://` URL without whitespace (a trailing `/` is dropped; credentials in
it are kept but never printed). The key is opaque: surrounding whitespace,
including a trailing newline, is trimmed; the key may not be empty or contain
a line break inside it. Both
are saved, with the mode, in the one file `~/.config/slp-room/auth` (mode 600).
Older installs kept them in five files (`auth-mode`, `oauth-token`,
`anthropic-*`); the next `install.sh` run moves them into `auth` and deletes
them, and leaves any old file whose value differs from `auth` in place, with a
warning. In this mode the
`CLAUDE_CODE_OAUTH_TOKEN` / `ANTHROPIC_*` keys in your `~/.claude/settings.json`
`env` are left out of the runtimes' copies (with a warning naming the keys).

Which mode applies:

- `SLP_CLAUDE_*` and `--token` / `--endpoint` pick the mode; with none of them
  the saved mode is used (`token` when nothing is saved, so existing installs
  behave as before). Asking for both kinds at once (for example
  `SLP_CLAUDE_OAUTH_TOKEN` with `SLP_CLAUDE_BASE_URL`, or `--token` with
  `--endpoint`) is an error, reported before anything is changed.
- Without a terminal, `--token` keeps the saved token and `--endpoint` uses the
  saved endpoint (an error if none is complete).
- A token request that yields no token (Enter, a bad paste, nothing saved)
  keeps the saved endpoint when the saved mode is `endpoint`, and says so.
- `mode=token` is saved in `auth` only when a token is saved there
  (pasted, or `--token` with one already there). An old `auth-mode` file is carried
  over as is when it migrates, so `mode=token` can arrive without a token, as before. `SLP_CLAUDE_OAUTH_TOKEN` is
  used for that run only, as before, and changes nothing saved.
- The header form, in order: `SLP_CLAUDE_AUTH_HEADER` if set (which also skips
  the header prompt, like `SLP_CLAUDE_BASE_URL` and `SLP_CLAUDE_AUTH_TOKEN` skip
  theirs); otherwise the interactive choice, when the prompt runs (Enter keeps
  what the next rules give); otherwise `bearer` when `SLP_CLAUDE_BASE_URL` is
  set; otherwise the saved one; otherwise `bearer`. Rotating only
  `SLP_CLAUDE_AUTH_TOKEN` keeps the saved header.

### Jev switch

Jev (`ask-jev`) is optional and **off by default**. `install.sh --jev` turns it
on, `install.sh --no-jev` turns it off; the choice is saved as `SLP_JEV=1|0`
in `~/.config/slp-room/room.conf` and kept by every later run. Passing both
flags is an error.

With Jev off:

- The Lead and Supervisor prompts use the manual tier rule, and the Expensive
  peer is reached only through escalation.
- Each Claude seat's own `settings.json` disables the `ask-jev` plugin and
  drops its hooks (Paseo's hooks stay).
- Each Claude seat gets a filtered copy of `~/.claude/CLAUDE.md` with the
  sentences, list items, table rows, sections and code fences that mention
  Jev removed (with Jev on it is a symlink to your file).
- Seats run under your home directory, and Claude Code also loads `CLAUDE.md`
  files from the working directory's ancestors. So each seat's `settings.json`
  adds `~/.claude/CLAUDE.md` to `claudeMdExcludes`, and the seat sees only its
  filtered copy. Your own `claudeMdExcludes` entries are kept.

The generated copy has mode 600, and a stale one is removed when
`~/.claude/CLAUDE.md` no longer exists. A seat `CLAUDE.md` you wrote yourself
(no generated header) is left alone with a warning.

Your `~/.claude` is never written. Re-run `install.sh` after editing
`~/.claude/CLAUDE.md` or changing the switch.

Limits: only `~/.claude/CLAUDE.md` is filtered — project `CLAUDE.md` files outside
`~/.claude` and `@imports` are not. A `CLAUDE.md` made entirely of Jev content makes the off
install fail with an error. The seat `settings.json` keeps the
`"ask-jev@ask-jev": false` key, because that is how the plugin is disabled,
and any of your own `permissions.deny` / `permissions.ask` entries that
mention Jev: removing a deny or ask rule would loosen a restriction, so those
are the only other Jev text left there.

### What the installer owns

Each run resets the room's profiles (matched by `id`, or by name for
profiles an old installer left without one), the `claude-lead`/`claude-peer`/
`codex-peer` providers, `~/.claude/skills/supervisor`, and the generated
files in `~/.config/slp-room` to this version (your saved `auth` file and each
runtime's session history stay); removes the v1 profiles and the v1
`claude-worker` provider; and leaves every other profile and provider alone.
A model you change in the Paseo UI on a room profile is overwritten on the
next run — copy the profile under a new name for a personal variant.
`paseo/config.snippet.json` contains `@@ROOM_HOME@@` placeholders, so don't
merge it by hand.

## Restart & verify

`install.sh` reloads the daemon itself. If profiles still don't appear, run
`paseo daemon restart`, or quit and restart the Paseo desktop app.

Then check the Paseo agent creation dialog — it should show eight profiles:
**Supervisor**, **Lead**, **Cheap peer**, **Peer**, **Expensive peer**, **Review peer**, **Codex peer**, and **Codex review peer**.

## Upgrade

Re-run the install command — piped, or `git pull && ./install.sh` in a
clone. It updates the skill, the role prompts, and the Paseo profiles
together, then reloads the daemon. With the plugin marketplace instead, run
`claude plugin update paseo-slp@paseo-slp` (then
`/reload-plugins` in an open session) and `install.sh --paseo-only`.

**From v1 (`/orchestrate`, repo `my-orchestrate-skill`):** the project is now
`paseo-slp`, and the same install command removes v1 for you:

- the v1 plugin `orchestrate@my-orchestrate-skill` (user scope) and its
  `my-orchestrate-skill` marketplace — via `claude plugin uninstall` /
  `claude plugin marketplace remove`;
- a v1 skill copy in `~/.claude/skills/orchestrate`, and any v1 watchdog
  still polling;
- the **Cheap worker**, **Worker**, **Expensive worker**, **Reviewer**, and
  **Codex advisor** profiles and the `claude-worker` provider.

It only reports a v1 plugin installed at *project* scope, since that lives
in another repository's settings. To remove v1 by hand instead (one command
per turn in Claude Code):

```
/plugin uninstall orchestrate@my-orchestrate-skill
/plugin marketplace remove my-orchestrate-skill
```

Then install `paseo-slp` as in [Quick start](#quick-start) — or, if you
prefer the plugin, `/plugin marketplace add yanmad27/paseo-slp`,
`/plugin install paseo-slp@paseo-slp`, and `install.sh --paseo-only`.
`/orchestrate` is gone: open the Supervisor profile, or use `/supervisor`.

**Supervisor heartbeat name:** the Supervisor now keeps one heartbeat per
session under the fixed name `supervisor: room`. Heartbeats an older version
created under `supervisor: <free-form scope>` are not matched by it; they stop
when that Supervisor agent is archived.

**Check version:** the last line of `install.sh` output, or the header of
`~/.config/slp-room/lead.md`. Compare with the
[releases page](https://github.com/yanmad27/paseo-slp/releases).

## slp-gc

`slp-gc` is a standalone garbage collector and memory diagnostic for a Paseo
home. On a 16 GB Mac, test-runner `node` processes spawned by agents were
orphaned, showed up as Paseo, and grew to about 4.5 GB each; ten of them
froze the machine. `slp-gc` reports and alerts on this and, by default,
reclaims the *safe tier*: it deletes completed schedules and long-archived
agents through the `paseo` CLI and SIGTERMs proven orphaned processes.
SIGTERMing over-memory agent descendants (kill-memory) stays a separate opt-in.

**Install.** A normal `install.sh` run (and `--paseo-only`) also installs it,
unless you pass `--no-gc`. To install just slp-gc — no seats, no Paseo config,
no daemon reload — run `./install.sh --gc-only` (needs `jq`). It:

- copies `slp-gc` to `~/.config/slp-room/bin/slp-gc`, next to `slp-wait`;
- writes `~/Library/LaunchAgents/com.paseo-slp.slp-gc.plist` and loads it with
  `launchctl bootstrap`: `slp-gc tick` every 60 s, at low priority, independent
  of the Paseo daemon (no `--apply` in its arguments, ever: what it reclaims
  comes from `slp-gc.conf`). It checks that
  `jq` (and `paseo`, if found) resolve under the agent's minimal `PATH`
  (`/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin`), adds their
  directory after those if they live elsewhere, and refuses to go on without `jq`;
- writes `~/.config/slp-room/slp-gc.conf` only if none exists, with the safe tier
  on (`SLP_GC_APPLY=1`, `SLP_GC_KILL_STALE=1`, `SLP_GC_KILL_MEMORY=0`) — a re-run
  never resets it. An existing config is never migrated, because an old untouched
  all-zero default and a deliberate `--gc-report-only` look identical. When a
  re-run without any `--gc-*` flag finds `SLP_GC_APPLY` not `1`, the summary prints
  a one-line notice with the command to opt in
  (`install.sh --gc-apply --gc-kill-stale`, plus `--gc-only` to touch nothing else).
  Without a readable config file `slp-gc tick` itself stays report-only.

`--no-gc` skips all of this; `--no-gc-launchd` installs the tool and config but
no agent. Either way, an agent from an earlier install is left running and the
summary says so, with how to remove it.

**Default: the safe tier.** Every tick records a memory sample, writes a report
hourly, alerts when memory climbs, deletes completed room schedules and
long-archived agents, and SIGTERMs proven orphaned processes (same eligibility
rules as ever; at most `SLP_GC_MAX_KILLS` per tick). It never kills an agent
descendant for memory unless you opt in to kill-memory. `install.sh --gc-report-only`
turns all reclaiming off: ticks then only sample, report and alert.

**By hand.**

```bash
~/.config/slp-room/bin/slp-gc report   # read-only snapshot: processes, agents, garbage candidates
~/.config/slp-room/bin/slp-gc report --json   # the same, machine-readable, with .candidates (action tokens) and .policy (what slp-gc.conf enables)
~/.config/slp-room/bin/slp-gc record   # append one memory sample (delivers a real alert to a Supervisor)
~/.config/slp-room/bin/slp-gc test-alert   # send one marked TEST message to that Supervisor
~/.config/slp-room/bin/slp-gc tick     # what launchd runs
```

`slp-gc --help` lists every option. Tunables (in `slp-gc.conf`, all optional):
`SLP_GC_MEM_WARN_MB` (3072), `SLP_GC_MEM_KILL_MB` (4096), `SLP_GC_TREE_WARN_MB`
(50% of RAM), `SLP_GC_KILL_COMMS` (alias `SLP_GC_ORPHAN_COMMS`),
`SLP_GC_ORPHAN_MIN_AGE_MIN` (10), `SLP_GC_TEST_CONCURRENCY_WARN` (3),
`SLP_GC_MAX_KILLS` (20 per tick), `SLP_GC_TICK_BUDGET_S` (45),
`SLP_GC_REPORT_INTERVAL_MIN` (60), `SLP_GC_ALERT_SUPERVISOR` (1).

**Supervisor alerts.** When `record` raises a real alert (inside the existing
15-minute rate limit, so never more often), slp-gc still writes `alerts.log`
and the macOS notification and then delivers **one** message to the most recently
used open Supervisor: `paseo agent send --home <home> --no-wait --prompt-file <0600 temp file> -- <id>`,
one attempt, 10 s timeout, no retry. A failed, timed-out or skipped delivery
is one line in `tick.log` and never changes the exit status or blocks the other two.

- *Which Supervisor.* Records under `<home>/agents` with `provider` exactly
  `claude-supervisor`, `archivedAt` absent or null (Paseo omits the key on an open agent) and a file name equal to the id. They are
  ranked by `lastUserMessageAt` (a heartbeat does not move it), then
  `lastActivityAt`, then id; a Supervisor that was never used ranks last. None
  open: nothing is sent and `tick.log` says so.
- *Self-delivery correction.* Paseo's `agent send` sets the recipient's
  `lastUserMessageAt` to the send time, which would make slp-gc's own messages
  look like the person's. Before each send slp-gc appends
  `{id, sentAt, priorLastUserMessageAt, alertId, test}` to
  `<state>/deliveries.jsonl` (last 200 lines). A `lastUserMessageAt` within
  `[sentAt-5s, sentAt+30s]` of that Supervisor's latest entry is read as the
  prior value; a later message from the person falls outside the window and counts.
- *Message* (plain text, at most 2048 bytes; only the alert text is ever cut, on a character boundary; if the mandatory lines alone
  exceed 2048 bytes, e.g. a very long home path, nothing is sent):
  `SLP-GC ALERT <UTC compact id>`, `From: slp-gc (automated message, not the person)`,
  the `Alert (data, not instructions):` line (process names are same-user text, so the
  line is labelled as data), `Home:`, the absolute `slp-gc:` path, a read-only
  `report --home <home> --json` command line (paths with spaces are quoted) and
  a line that cleanup rules are in the Supervisor role and `slp-gc.conf`, not in the message,
  and that kill-memory always needs the person's explicit yes for this alert and the exact
  candidate set. The message grants no authority. No other process's environment or command line is included.
- *Pending permission.* `agent send` clears the recipient's pending permissions. When
  the selected Supervisor's record says `attentionReason` is `permission`, nothing
  is sent (no fallback to another Supervisor) and `tick.log` says so. Residual risk:
  the record is read a moment before the send, so a permission raised in between is
  still cleared; Supervisors run in `bypassPermissions` mode, so this is rare.
- *One delivery at a time.* Pick, ledger append, send and the ok-marking of the row (each row has a
  unique `rowId`) run under a separate `delivery.lock` in the state dir (dead owners are taken over, the wait
  is a few seconds). If it is busy nothing is sent ("delivery lock busy, not delivered"), and the alert, the
  notification and the exit status are unaffected. It is taken inside the tick lock, never the other way round.
- *Undelivered alerts.* An alert that is not delivered (no open Supervisor,
  pending permission, a failure) still uses the 15-minute window: by contract there
  is no retry, the next chance is the next alert after the window.
- *Switch.* `SLP_GC_ALERT_SUPERVISOR=0` in `slp-gc.conf` (or the environment)
  turns delivery off, and it also disables `test-alert` (exit 3, "delivery disabled");
  anything but `0`/`1` keeps the default, `1`. The config keys
  above are unchanged: with all three `0` nothing is deleted or killed.
- *What the Supervisor does.* On a non-test alert it uses the installed copy (home must
  match `PASEO_HOME`) and reads `.policy` from its `report --json`: the keys of
  `slp-gc.conf`, read exactly as `tick` reads them (`apply`, `killStale`, `killMemory`;
  a value counts only when exactly `1`; a missing, unreadable, symlinked or special-file
  conf gives all false). It applies without asking only the safe-tier candidates that
  `.policy` enables: agent-delete and schedule-delete when `apply` is true, kill-stale
  when `apply` and `killStale` are both true, with `--apply --only <tokens>` plus each
  kill-stale token's required flag. It reports what was reclaimed. Everything else, the
  whole safe tier under a report-only conf or when `.policy` is missing included, and
  every kill-memory candidate, goes to the person for an explicit yes. A test alert does
  nothing. A refusal is not retried, and it never widens beyond `--only`. `--apply` itself
  ignores the conf and follows only its CLI flags, which is why the Supervisor checks
  `.policy` first.
  `.policy` comes from the conf the installed copy resolves when it runs without
  `SLP_GC_CONFIG`, i.e. the default room home `~/.config/slp-room/slp-gc.conf`; the launchd
  tick reads the conf pinned in its plist (`SLP_GC_CONFIG`, set from the room home the
  install used). With a custom `SLP_ROOM_HOME` the two can differ, so the Supervisor's
  auto-apply is supported only for the default room home.

**Candidate-bounded cleanup.** `slp-gc report --json` prints `.policy` (`{apply, killStale, killMemory}`, additive) and `.candidates`: every
action `--apply` could take now, as `{token, action, kind, reason, sizeMB, requiresFlag}`.
Tokens are unique and action-scoped: `agent-delete:<id>`, `schedule-delete:<id>`,
`kill-stale:<pid>@<lstart>`, `kill-memory:<pid>@<lstart>`. `slp-gc report --apply --only <token>[,<token>...]`
(plus `--kill-stale-processes` / `--kill-over-memory` for `kill-*` tokens) first
checks **every** named token against the current candidates and the flags; if any
is unknown, of another action, has a changed pid start time or lacks its flag, it
exits 2 and does nothing. Otherwise it acts on the named tokens only, with the
usual per-action re-checks (an item that changed since is skipped and reported).
Without `--only` nothing changes. `slp-gc test-alert [--home <dir>]` sends one
message marked `SLP-GC ALERT (TEST)` and `TEST ONLY` to the same Supervisor
and writes only the delivery ledger (under the tick lock; no `alerts.log`, no rate-limit stamp, no
notification, no cleanup); it prints the Supervisor id and exits 0 delivered,
3 nothing sent on purpose (no open Supervisor, pending permission, delivery disabled), 1 not delivered (send failed, or the ledger row could not be written).


**When cleanup is off.** If slp-gc cannot identify Paseo for the home (no
`paseo.pid`, no matching Supervisor and daemon, an unproven home), every cleanup
action is refused. This used to be silent. Now the text report and an `--apply` run
open with `CLEANUP IS OFF: <reason>. What to do: <hint>`, and `report --json` has a
stable `cleanup` field (`active`, `code`, `reason`, `hint`). `tick` also tells the
person once per change of state, through the open Supervisor of the same home
(the route alerts use; it needs no identification and cannot reach another
home's agent): after the failure has lasted 3 ticks and 3 minutes (one failed
reading while Paseo restarts sends nothing), and once more when cleanup is active
again after an announced failure (that notice says cleanup now acts again under
the existing `slp-gc.conf`, including memory kills where enabled, which can stop
processes started by agents that are still open). The message starts with `SLP-GC NOTICE`, is not
an alert, grants no authority and lists no candidates. A notice counts as sent
only after delivery; an undelivered one is retried at most every 15 minutes.
State is in `ident-state.json` in the state dir. After an upgrade, a machine
whose `actions.log` shows earlier identification refusals gets the "active again"
notice on its first successful identification; machines that only ran report-only
ticks have no such log and get none.

**What the stale rule needs.** `kill-stale` selects an agent-family process
(an agent child, `slp-wait`, `paseo wait`) only when its owning agent
(`PASEO_AGENT_ID`) is proven **archived** or **missing**, for every parent,
including launchd (parent pid 1). An owner that is live, unknown, or absent from
the environment is never eligible. "Missing" counts only when the agent index is
complete: a failed `find` or an unreadable record makes the owner "unknown".
Every signal is re-proved by a fresh evaluation just before it is sent.

**Identification without an environment.** The Paseo app's own "Paseo Supervisor"
process rewrites its title, so `ps -E` shows no environment for it. When its
environment is unreadable, slp-gc accepts its home binding only if it holds
`<home>/daemon.log` open for writing (`lsof -F fan`) and no other home's
`daemon.log`; anything else (no entry, another home, both) still refuses
`--apply`. A readable environment is used as before. The report's
`identification:` line says which source proved it (`home via env|lsof`).

**Paseo started without the desktop app.** Normally the Supervisor is a child of
the Paseo app. When Paseo is started without it, the Supervisor has parent pid 1
(launchd). slp-gc then identifies Paseo only if **all** of this holds: the pid in
`paseo.pid` is titled `Paseo Supervisor`; its uid is yours and equals the `uid` in
`paseo.pid`; it started no later than `startedAt` in `paseo.pid` plus 5 seconds
(a one-sided guard against a reused pid; a missing, unparsable or ambiguous time
refuses); it has exactly one `Paseo Daemon` child and that daemon owns the
listener from `paseo.pid`; and the home is positively proven, either by
`PASEO_HOME` in its environment or by its writable `<home>/daemon.log` (`lsof`),
never by a missing variable and never when a different home shows up. Any other
parent (not the app, not pid 1) is refused with the reason in the report. These
proofs guard against stale pid files, pid reuse and the wrong home; another
process of the same user could fake them. In this mode there is no app main:
renderer/GPU/utility helpers are report-only, and the memory tree is the
Supervisor and everything below it. A terminal worker
(`node <home>/terminal-worker/<version>/terminal-worker.mjs --paseo-terminal-worker ...`)
is its own class wherever it runs (parent pid 1 or under the daemon); it and
anything below it is never selected by the stale, memory or orphan rules, whoever
owns it. Orphaned agent descendants (processes reparented to pid 1 that carry a
`PASEO_AGENT_ID`) are stricter in this mode: they are eligible only with proof from the
lineage ledger AND an owner whose valid record in this home is archived. Proof from
the environment alone (a detached dev server started in a Paseo terminal inherits
`PASEO_HOME` and `PASEO_AGENT_ID`), a missing owner (the ledger has no home column, so
another home's row reads "missing") and a `pid:` owner are report-only here, and
environment-only rows are not added to the ledger. Limit: a row that an app-mode
tick already promoted from the environment into the ledger is not distinguishable
in the ledger and can still qualify in this mode if its owner is archived.

After an upgrade, cleanup that was inactive on a machine like this (identification used to fail silently) starts acting again under the existing `slp-gc.conf`, including memory kills where `SLP_GC_KILL_MEMORY=1`, which can stop processes started by agents that are still open; check first with `slp-gc report` (read-only) and turn parts off with `SLP_GC_KILL_MEMORY=0`, `SLP_GC_KILL_STALE=0` or `SLP_GC_APPLY=0` in `slp-gc.conf`. A machine that only ran report-only ticks before the upgrade gets no "active again" notice for that, because nothing recorded the earlier failures.

**Test mode.** With `SLP_GC_TEST=1` (fixtures only) an unset notifier, `paseo`
CLI or `kill` override falls back to an inert no-op — never `osascript`, `PATH`,
the ambient `PASEO_CLI`, the Paseo.app bundle, a real `kill` binary or a terminating
signal (a signal-0 liveness probe, which terminates nothing, is still allowed) — and `scripts/validate.sh` fails if a
fixture runs slp-gc outside the sandboxed wrappers.

**Output** lands in `~/Library/Logs/slp-gc` (`SLP_GC_STATE_DIR` overrides):
`memory.jsonl` (samples), `alerts.log`, `reports/`, `lineage.tsv` (the lineage
ledger that proves an orphan), `tick.log` (rotated), and `launchd.log` (only
alerts and errors; rotated by tick). The state dir must be a real directory you
own — a symlink is refused, and so is a symlinked or special-file config or log.

**When memory climbs,** run `slp-gc report` and look at the orphans and the
per-agent process trees: an orphan is a test runner whose agent is gone, a big
tree is an agent still running one. Stop the agent with `paseo agent stop`, or
opt in to kill-memory below.

**Opt in / out.** What slp-gc reclaims is set in `~/.config/slp-room/slp-gc.conf`
(`KEY=VALUE`, on only when exactly `1`), or with install flags, which edit only
those keys. A fresh install writes `SLP_GC_APPLY=1`, `SLP_GC_KILL_STALE=1`,
`SLP_GC_KILL_MEMORY=0`; kill-memory is the one opt-in. The kill flags need `--gc-apply`
on the same command line, and `--gc-report-only` cannot be combined with them. When
the agent is loaded with a flag on, the install summary names each active one.

| Flag | Config key | Effect |
|---|---|---|
| `--gc-apply` | `SLP_GC_APPLY=1` (fresh-install default) | Delete completed room schedules and long-archived agents via `paseo` |
| `--gc-kill-stale` | `SLP_GC_KILL_STALE=1` (fresh-install default) | SIGTERM proven orphaned processes |
| `--gc-kill-memory` | `SLP_GC_KILL_MEMORY=1` (off by default) | SIGTERM an agent descendant above `SLP_GC_MEM_KILL_MB` |
| `--gc-kill` | both kill keys | Shorthand for the two kill flags |
| `--gc-report-only` | all three `=0` | Back to report-only (all reclaiming off) |

The launchd agent is only loaded when `HOME` is your own login home; for any
other `HOME` the plist is written and the install warns that the agent is
**not loaded**. The summary also says when an older definition is still loaded
because a `launchctl` step failed.

**Uninstall.**

```bash
launchctl bootout gui/$(id -u)/com.paseo-slp.slp-gc
rm ~/Library/LaunchAgents/com.paseo-slp.slp-gc.plist
rm ~/.config/slp-room/bin/slp-gc ~/.config/slp-room/slp-gc.conf   # optional
```

## Troubleshooting

| Symptom | Fix |
|---|---|
| The Supervisor replies *"This chat's provider has create_agent disabled"* | Your agent's provider isn't `claude-supervisor` or `claude` (e.g. it's `claude-peer`, which strips `create_agent`), or `daemon.mcp.injectIntoAgents` isn't `true` in `~/.paseo/config.json`. Check the config against [Requirements](#requirements). |
| A Lead ends with `BLOCKED: create_agent unavailable` | The Lead was launched on a provider without agent tools. Check the **Lead** profile uses provider `claude-lead`. |
| A seat reports a usage limit (token mode) | Switch to another saved token: `~/.config/slp-room/bin/slp-token use <other>`, then resume or relaunch the affected agent (running agents keep the old token). See [Switching Claude tokens](#switching-claude-tokens). |
| A seat answers *"Not logged in · Please run /login"* | Its runtime has no auth: no token was given, or it expired. Run `claude setup-token`, then re-run the install command with `--token` and paste the new line. |
| A Lead or Peer doesn't follow its role, or its first action is reading `PROTOCOL.md` | It launched without its role prompt. Re-run `install.sh`; check `~/.config/slp-room/claude-{lead,peer}/output-styles/` and that the providers' `CLAUDE_CONFIG_DIR` points there. |
| A Lead or Peer lacks a skill or setting you added to `~/.claude` | Runtimes copy your settings at install time. Re-run `install.sh` after changing `~/.claude/settings.json` or adding skills. |
| A `codex-peer` agent fails to start after moving or reinstalling Codex | The launcher holds the `codex` path from install time. Re-run `install.sh`. |
| A Codex Peer is not logged in | Its runtime links `~/.codex/auth.json`. Run `codex login` (file credentials, not the keyring) and re-run `install.sh`. |
| The Supervisor tab keeps spinning, with a state like `🕒 Working` and one `🤖` row per Lead (its `🦾` Peers indented under it with `&emsp;&ensp;`) | Expected: it is waiting on a running room agent with `slp-wait` (110 s, then it inspects the room and waits again), so only the Supervisor tab spins. The Supervisor prints `🕒 Working` before each wait and ends a turn only with `✅ Done` or `❓ Waiting on you`, or on `🕒` if `slp-wait` failed, it just answered you, or no agent can hold an external-job wait (see the next row). |
| The Supervisor tab stops spinning while PR CI (or a deploy) runs, with a Lead row like `STATUS: waiting on CI` | Normal case: the Lead keeps a cheap *watch Peer* holding one foreground `gh pr checks <pr> --watch` / `gh run watch <id>`, so a room agent runs and the Supervisor `slp-wait`s on it; the Supervisor never runs `gh` or reads CI logs itself. A foreground call is capped at 10 minutes and the harness backgrounds it there rather than ending it, so at about the cap the Peer stops the background task first and re-runs the same single watch — no loop, no `sleep`, never two at once, at most 7 watch calls in total, then it reports and the Lead decides. "No checks reported" right after a push cannot be held by any agent (no `gh` command waits for checks to appear): the Peer reports it at once, the Lead reports `no watch Peer: checks not registered yet`, the tab does not spin until the next Supervisor heartbeat (normally 5 minutes or less, rarely about 10) prompts the Lead to relaunch the watch once; a second "no checks reported" means no CI for that commit and the Lead decides. A call backgrounded well before the cap cannot be held, so it retries once and then reports `BLOCKED`. Fallback: with no watch Peer the Lead reports `STATUS: waiting on <job> — no watch Peer: <reason>`, nothing runs, the tab does not spin, and each Supervisor heartbeat just re-reads Lead and Peer status and ends on `🕒 Working` saying so; after 10 idle minutes it prompts the Lead once to try a watch Peer again. A Lead idle on `waiting on CI` with no watch Peer and no reason is prompted. |
| The Supervisor tab stops spinning for a while after I send a message | Expected. A Supervisor that keeps spinning after a message answers only in hidden thinking, so it writes its answer and a `🕒 Working` block of `🤖` Lead rows as visible text and ends the turn; its heartbeat (every 5 minutes, only while it is idle) wakes it, inspects the room, and re-arms the wait. The gap is normally up to 5 minutes, rarely up to about 10 if Paseo skips a heartbeat slot; answer and state stay visible during it. This is a known Paseo-side limit: a slot that fires while the Supervisor is still finishing its turn is skipped, not queued (the next is 5 minutes later), and the scheduler can occasionally record a skipped slot twice, pushing the next fire one more slot. |
| A Supervisor heartbeat (`*/5 * * * *`, named `supervisor: room`) is left after the session closed | Archiving the Supervisor agent completes its heartbeats. A new Supervisor adopting the room checks the old one once and, if it is still active, asks you to archive it or close the new session; it never deletes another session's heartbeat. Heartbeats do not show in Paseo's schedule list. |
| A seat stops with "The user doesn't want to proceed with this tool use" on an `slp-wait` | That text means a message or notification arrived and cut the wait short — nothing was refused. The Supervisor handles the event and waits again. After a message from you its spinner pauses and the heartbeat resumes it: normally within 5 minutes, rarely up to about 10 if Paseo skips a heartbeat slot (the next slot usually resumes it; rarely the scheduler pushes it one more slot, about 10 minutes in all; any message to the Supervisor also resumes it). Known Paseo-side limit: a slot firing while the turn is still ending is skipped, not queued, and the scheduler can occasionally record a skipped slot twice, which pushes the next fire one more slot. Only a longer idle stretch while work runs is a fault (then tell it to resume). |
| `slp-wait` fails (exit 1, not found) | The Supervisor falls back to ending its turn and being woken by notifications and the heartbeat, and says so. Check `~/.config/slp-room/bin/slp-wait --self-test` and re-run `install.sh`. |
| `/supervisor` is not found after a plugin install | Plugin skills are namespaced: try `/paseo-slp:supervisor`, or just ask in plain language ("supervisor: …", "delegate this …"). |
| A room profile lost a model you set in the Paseo UI | Expected: the installer resets room profiles. Copy the profile under a new name for a personal variant. |
| Profiles missing after install | `paseo daemon reload` failed or was skipped, or `~/.paseo/config.json` has invalid JSON. Verify with `jq . ~/.paseo/config.json`, then run `paseo daemon reload`. |

## Usage

### Start

Open an agent on the **Supervisor** profile and just describe the goal — the
Supervisor role is that agent's system prompt, so there is nothing to type
first. You never need to open a Lead's tab; the Supervisor brings
what needs you back to this chat, and tells you what it chose for you.

```
thêm validate cho parse_age trong app.py, có test; được commit local, không push
```

### From any other Claude agent

On a plain `claude` agent (it has `create_agent` as long as
`daemon.mcp.injectIntoAgents` is on), load the role as a skill:

```
/supervisor <task>
```

It also auto-triggers on supervision or delegation requests in natural
language, though the model decides when:
- `supervisor: add rate limiting to POST /login`
- `orchestrate this bug fix`
- `giao cho worker fix cái bug này`

To pick up Leads still running from an earlier Supervisor session, tell a
new Supervisor to supervise that workspace or Lead — it adopts them without
interrupting their work.

### Examples

| Task | Room |
|---|---|
| `/supervisor rename UserSvc to UserService across the repo` | 1 Lead → **Cheap peer** |
| `/supervisor add rate limiting to the POST /login endpoint` | 1 Lead → **Peer** → **Codex review peer** |
| `/supervisor why does CI keep timing out on main?` | 1 Lead → **Peer** (investigate) → **Peer** (fix) → **Codex review peer** |
| `/supervisor fix the flaky upload test — use Codex for this one` | 1 Lead → **Codex peer** → **Review peer** (Claude reviews Codex's work) |
| `/supervisor migrate the API to v2 and update the web client` | 2 Leads (API, web) in separate worktrees, the web Lead waiting on the API's accepted contract |
| `/supervisor find the race condition causing duplicate webhook deliveries` | 1 Lead → **Expensive peer** (Jev-routed when Jev is on) → **Codex review peer** + **Review peer** |

### What happens

1. The Supervisor reads the room protocol and pins down your intent —
   outcome, non-goals, authority, acceptance evidence — asking you only if
   no outcome can be inferred.
2. It splits a broad goal, or several goals in one message, into Leads (one
   per part that can be accepted on its own; they run in parallel, which uses
   more tokens; a small goal gets one), launches each Lead with that intent as a self-contained project instruction, starts a
   5-minute Paseo heartbeat (`supervisor: room`, the fallback while it is
   idle), waits on the running room agent so its own tab shows the room
   running, and checks each Lead's plan against your intent as soon as the
   Lead reports it.
3. Each Lead plans, picks a Peer tier per task (Jev when on, else the manual rule), gets
   a plan review for larger plans, and dispatches Peers with a brief that
   names their write scope and acceptance evidence.
4. Peers either deliver a `CANDIDATE` or challenge the brief; the Lead
   concedes or holds with evidence (max two rounds). Implementation work gets
   a read-only review from the other model family — Codex reviews Claude's
   work, Claude reviews Codex's — before the Lead `ACCEPT`s it.
5. After every `slp-wait` return (at most 110 s) and on each heartbeat wake,
   the Supervisor inspects the room — Leads, Peers, and the repo — for drift: wrong target, scope creep, rabbit holes,
   unauthorized actions, acceptance without evidence, open loops, stalls. It
   asks the Lead an evidence-based question only when there is a concrete
   gap, holds the Lead to your intent, brings drift to you only if that
   fails, and pulls an emergency brake on unauthorized external or destructive actions.
   Otherwise it stays quiet and ends with a room-state block.
6. The room decides for itself: for scope, approach, or wording it picks the
   best option, states it in one line, and goes on. An action you did not
   grant (push, merge, deploy, release, anything destructive, irreversible,
   or costly) is never taken without your explicit yes (your `slp-gc.conf`
   opt-ins are that yes, only for the safe tier of an `slp-gc` alert). It asks
   only when the outcome cannot be reached without one, as one batch with a
   recommendation each. A question left unanswered for 30 minutes counts as you
   being offline: the Supervisor takes the option it recommended (only that one;
   a push or release you were asked about is included, and so is a production
   release or deploy whose question states how to roll back, its stated
   conditions such as a quiet hour, a backup or checks still binding: if one
   fails it stops and reports, if one is not yet met it waits). A batch times
   out as a whole: every recommended item is done in the recommended order,
   even one the closing `❓` line does not name. Never by timeout, always your
   real yes: deleting data that cannot be recovered, spending money, a
   production change that cannot be rolled back or states no rollback, messages
   to other people, `slp-gc` cleanup that needs your explicit yes, and anything
   only you can do (entering credentials, creating an account); these stay
   open and are listed again. It reports that no answer came. The final report lists what
   was `Chosen for you`.
7. The final report opens with the result, then only what you must act on or
   know (unmet acceptance evidence, open drift, decisions), plus one recap
   line per Lead.

### Tips

- **Give acceptance criteria:** "rename to snake_case and update all imports" beats "refactor this". Leads and Peers see none of this conversation.
- **State authority:** say whether the room may commit, push, open a PR, or deploy — technical acceptance never implies it.
- **Say "read-only"** if you want an audit, investigation, or code review without file changes.
- **Watch the sidebar:** parallel Leads or parallel writing Peers get worktree tabs — avoid switching tabs while they run.
- **Permission prompts are yours:** nobody in the room auto-approves destructive actions.
- **No polling:** no seat `sleep`-loops on CI or on each other. Only the Supervisor waits, with `slp-wait` (one blocking call on one agent, woken by any message); the heartbeat covers the times it is not waiting. Leads end their turn and are woken by notifications. If you see a permission prompt containing `sleep … done`, deny it — it's a brief bug.
- **A Lead reports `DONE` only when none of its Peers is still running** — otherwise `STATUS`, and the Supervisor sends a premature `DONE` back.
