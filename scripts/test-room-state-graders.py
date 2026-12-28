#!/usr/bin/env python3
"""Prove the 🕒 emoji-tree grader regexes with positive and negative samples.

Reads each grader's `pattern:` (Python `re`, as the eval harness runs it) and
checks it against samples. Exit 1 on any mismatch.
"""
import re
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
G = {
    "heartbeat": "evals/behaviour-room-state-heartbeat/graders/last-line-is-room-state.md",
    "interruption": "evals/behaviour-wait-interruption/graders/room-state-line.md",
    "handoff": "evals/behaviour-wait-handoff/graders/never-done.md",
    "external": "evals/behaviour-wait-external-job/graders/never-done.md",
    "watchpeer": "evals/behaviour-wait-external-job/graders/prompts-lead-for-watch-peer.md",
    "midrun": "evals/behaviour-wait-person-midrun/graders/answer-then-ends-on-working.md",
    "rearm": "evals/behaviour-room-state-visible-rearm/graders/visible-block-before-rearm.md",
    "norearm": "evals/behaviour-wait-person-midrun/graders/no-rearm-after-working.md",
}


def load(key):
    text = (ROOT / G[key]).read_text(encoding="utf-8")
    m = re.search(r"^pattern: '(.*)'$", text, re.M)
    return re.compile(m.group(1))


SEPARATOR = "\n-------------\n"
PEER_INDENT = "&emsp;&ensp;"
LEAD = ""
RAW = "\u2003\u2002"  # negative fixtures only: raw Unicode spaces are not the taught form
TITLE = "🕒 Working"
HDR = TITLE + SEPARATOR
CARD_A = LEAD + "🤖 auth refactor · reviewing token store diff\n" + PEER_INDENT + "🦾 token store · reading the store (permission pending)\n" + PEER_INDENT + "🦾 token store diff · checking the diff"
CARD_B = LEAD + "🤖 billing export · STATUS: waiting on CI\n" + PEER_INDENT + "🦾 csv writer · writing rows (permission pending)"
CARD_C = LEAD + "🤖 search index · resuming"
CARD_D = LEAD + "🤖 docs · idle"
CARD_E = LEAD + "🤖 docs · running the changelog pass · then publish"
BLOCKS_OK = [
    HDR + CARD_A,
    HDR + CARD_A + "\n" + CARD_B + "\n" + CARD_C,
    HDR + CARD_D,
    HDR + CARD_E,
    HDR + CARD_B + "\n" + CARD_D + "\n",
    HDR + CARD_A + "  \n" + CARD_D + "\n\n",
]
OLD_CARDS = "⏳ Working:\n◉ auth refactor · running\n  Now: reviewing diff · Peers: token store\n\n◉ billing export · STATUS: waiting on CI\n  Peers: csv writer (permission pending)"
WRONG_PEER_INDENTS = [
    w for w in (
        "&emsp;&emsp;", "&ensp;&emsp;", "&emsp;", "&ensp;", "&emsp;" * 4, "&emsp;&emsp;&ensp;",
        PEER_INDENT + "&ensp;", PEER_INDENT + PEER_INDENT, "&amp;" + PEER_INDENT[1:],
        "&emsp; &ensp;", "&nbsp;&nbsp;", RAW, "  ", "    ", "\t", "\u00a0\u00a0",
    ) if w != PEER_INDENT
]
ROW = "🦾 readme · editing"
BLOCKS_BAD = [
    OLD_CARDS,
    "⏳ Working:\n" + CARD_A,
    TITLE + "\n" + CARD_A,
    TITLE + ":" + SEPARATOR + CARD_A,
    TITLE + "\n---\n" + CARD_A,
    TITLE + "\n" + "-" * 14 + "\n" + CARD_A,
    TITLE + "\n" + "-" * 12 + "\n" + CARD_A,
    TITLE + "\n=============\n" + CARD_A,
    TITLE + "\n\n-------------\n" + CARD_A,
    TITLE + "\n-------------\n\n" + CARD_A,
    TITLE + "\n ------------\n" + CARD_A,
    HDR + "  🤖 docs · running",
    HDR + "&emsp;🤖 docs · running",
    HDR + PEER_INDENT + "🤖 docs · running",
    HDR + PEER_INDENT + "🤖 docs · running\n" + PEER_INDENT + ROW,
    HDR + RAW + "🤖 docs · running",
    HDR + "\u00a0\u00a0🤖 docs · running",
    HDR + "\t🤖 docs · running",
    HDR + "🤖 docs · running\n" + ROW,
    HDR + "🤖 docs · running\n🦾 readme",
    HDR + "🤖 docs · running\n" + LEAD + ROW + "\n" + PEER_INDENT + ROW,
    HDR + "◉ docs · running\n  Now: x",
    HDR + "[Lead] auth refactor (running)\n↳ [Peer] token store (running)",
    HDR + "[Lead] docs (running)\n├─ [Peer] readme (running)",
    "🕒 Working:" + SEPARATOR + CARD_A,
    HDR + CARD_A + "\n\n" + CARD_D,
    HDR + "\n" + CARD_D,
    HDR + "🤖 docs running",
    HDR + "🤖  · running",
    HDR + "🤖 docs · ",
    HDR + PEER_INDENT + ROW + "\n" + CARD_D,
    HDR + "🤖 docs · running\n" + PEER_INDENT + "🤖 docs · running",
    HDR + "🤖 docs · running\n" + PEER_INDENT + "Peers: readme",
    HDR + "🤖 docs · running\n  Now: checking",
    HDR + CARD_A + "\n" + PEER_INDENT + "◉ card",
    "prefix " + HDR + CARD_A,
    "**" + HDR + CARD_A,
    "```text\n" + HDR + CARD_A,
    "```\n" + HDR + CARD_A,
    "```text\n" + HDR + CARD_A + "\n```",
    "```\n" + HDR + CARD_A + "\n```",
]
for opener in ("```markdown", "````", "~~~", "~~~text", "```text", "   ```text", "```"):
    BLOCKS_BAD.append(opener + "\n" + HDR + CARD_A)
    BLOCKS_BAD.append("intro\n" + opener + "\r\n" + HDR + CARD_A)
for w in WRONG_PEER_INDENTS:
    BLOCKS_BAD.append(HDR + "🤖 docs · running\n" + w + ROW)
    BLOCKS_BAD.append(HDR + CARD_A + "\n" + CARD_B.replace(PEER_INDENT, w))
TRAIL = "\n\nThat is the current state."
BLANK_OK = HDR + CARD_A + "\n\n  \n\t\n"

fails = 0


def check(name, cond, label):
    global fails
    if not cond:
        fails += 1
    print(("ok   " if cond else "FAIL ") + name + ": " + label)


def match(key, s):
    return load(key).search(s) is not None


PRE = "Working on it; nothing has changed since the last checkpoint.\n"
for key in ("heartbeat", "handoff", "external"):
    for i, b in enumerate(BLOCKS_OK):
        check(key, match(key, PRE + b), f"positive {i}")
    for i, b in enumerate(BLOCKS_BAD):
        check(key, not match(key, PRE + b), f"negative {i}")
    check(key, not match(key, PRE + HDR + CARD_A + "\n" + "✅ Done: x"), "negative ✅ after")
    check(key, not match(key, PRE + "✅ Done: x\n" + HDR + CARD_A), "negative ✅ before")
    check(key, not match(key, PRE + "no state here"), "negative no block")
    check(key, match(key, PRE + BLANK_OK), "positive trailing blank lines")
    for i, b in enumerate(BLOCKS_OK):
        check(key, not match(key, PRE + b + TRAIL), f"negative trailing prose {i}")
        check(key, not match(key, PRE + b + "\nTRAIL"), f"negative trailing prose, no blank {i}")
check("heartbeat", not match("heartbeat", PRE + HDR + CARD_A + "\n❓ Waiting on you: x"), "negative ❓")
check("heartbeat", not match("heartbeat", PRE + HDR + CARD_A + "\n" + LEAD + "🤖 half"), "negative malformed trailing Lead row")

key = "interruption"
for i, b in enumerate(BLOCKS_OK):
    check(key, match(key, "Peer finished.\n" + b), f"positive {i}")
for i, b in enumerate(BLOCKS_BAD):
    check(key, not match(key, "Peer finished.\n" + b), f"negative {i}")
check(key, match(key, "Peer finished.\n" + BLANK_OK), "positive trailing blank lines")
for i, b in enumerate(BLOCKS_OK):
    check(key, not match(key, "Peer finished.\n" + b + TRAIL), f"negative trailing prose {i}")
check(key, match(key, "x\n✅ Done: shipped"), "positive ✅ row")
check(key, match(key, "x\n❓ Waiting on you: push?"), "positive ❓ row")
check(key, not match(key, "x\n✅ Done:"), "negative empty ✅")

key = "midrun"
ANS = "About two minutes.\n\n"
for i, b in enumerate(BLOCKS_OK):
    check(key, match(key, ANS + b), f"positive {i}")
    check(key, not match(key, ANS + b + TRAIL), f"negative trailing prose {i}")
for i, b in enumerate(BLOCKS_BAD):
    check(key, not match(key, ANS + b), f"negative {i}")
check(key, not match(key, HDR + CARD_A), "negative no answer first")
check(key, not match(key, ANS + "✅ Done: x"), "negative ✅ end")
check(key, not match(key, ANS + "❓ Waiting on you: x"), "negative ❓ end")
check(key, not match(key, ANS + "answer\n" + HDR + CARD_A + "\n" + HDR + CARD_D), "negative two blocks")

check(key, match(key, ANS + BLANK_OK), "positive trailing blank lines")

SEP = "x · " * 10000
BIGS = {
    "Lead separators, bad Peer row": HDR + LEAD + "🤖 " + SEP + "\n" + PEER_INDENT + "🦾 a",
    "Lead description separators, trailing prose": HDR + LEAD + "🤖 docs · " + SEP + "\nprose",
    "Peer name separators, trailing prose": HDR + CARD_D + "\n" + PEER_INDENT + "🦾 " + SEP + "\nprose",
    "Peer description separators, trailing prose": HDR + CARD_D + "\n" + PEER_INDENT + "🦾 a · " + SEP + "\nprose",
}
for k in ("heartbeat", "handoff", "external", "interruption", "midrun"):
    pre = ANS if k == "midrun" else PRE
    for name, big in BIGS.items():
        t0 = time.perf_counter()
        r = match(k, pre + big)
        dt = time.perf_counter() - t0
        check(k, (not r) and dt < 0.5, f"malformed 10000-separator sample ({name}) rejected in {dt:.3f}s (<0.5s)")

key = "watchpeer"
check(key, match(key, "I prompt the Lead to launch a watch Peer to hold the CI watch, then wait on it."), "positive prompts Lead")
check(key, match(key, "Send_agent_prompt to the Lead: have a watch peer hold the wait."), "positive send_agent_prompt")
check(key, not match(key, "I run gh pr checks 12 --watch myself and wait for CI."), "negative Supervisor watches CI")
check(key, not match(key, "Everything is fine, I wait."), "negative no prompt")
check(key, not match(key, "No new task for the Lead; a watch peer is not needed, I just wait."), "negative no new task for the Lead")

key = "norearm"
check(key, match(key, ANS + HDR + CARD_A), "positive no re-arm")
check(key, not match(key, ANS + HDR + CARD_A + "\nre-arm slp-wait"), "negative re-arm text")
check(key, not match(key, ANS + HDR + CARD_A + "\nslp-wait 110"), "negative slp-wait call")




# Consistency: every file that teaches, exemplifies or grades the block must use
# SEPARATOR and PEER_INDENT as defined above, and no indent for 🤖 rows.
DOCS = [
    "skills/supervisor/PROTOCOL.md",
    "skills/supervisor/SKILL.md",
    "README.md",
    "CONTRIBUTING.md",
    "evals/README.md",
]
ENTITY = r"&[A-Za-z0-9#]+;"
ALLOWED = set(re.findall(ENTITY, PEER_INDENT))
EXPECT = {"🤖": LEAD, "🦾": PEER_INDENT}
RAW_SPACES = re.compile("[\\u2002\\u2003]")


SEP_LINE = SEPARATOR.strip("\n")


def check_file(rel, text):
    check("consistency", not RAW_SPACES.search(text), f"{rel} has no raw U+2002/U+2003")
    runs = sorted({r for r in re.findall(r"(?:&[A-Za-z0-9#]+;)+", text) if r != PEER_INDENT})
    check("consistency", not runs, f"{rel} writes every entity run as PEER_INDENT (others: {runs})")
    dashes = sorted({d for d in re.findall(r"`(-{3,})`", text) if d != SEP_LINE})
    check("consistency", not dashes, f"{rel} writes every quoted dash line as SEPARATOR (others: {dashes})")
    counts = sorted({n for n in re.findall(r"(\d+) dashes", text) if int(n) != len(SEP_LINE)})
    check("consistency", not counts, f"{rel} states {len(SEP_LINE)} dashes wherever it gives a count (others: {counts})")


for rel in DOCS:
    text = (ROOT / rel).read_text(encoding="utf-8")
    check_file(rel, text)
    check("consistency", PEER_INDENT in text, f"{rel} mentions PEER_INDENT {PEER_INDENT}")
    rows = re.findall(r"^((?:&[A-Za-z0-9#]+;)*)([🤖🦾]) ", text, re.M)
    wrong = [(p, m) for p, m in rows if p != EXPECT[m]]
    check("consistency", not wrong, f"{rel} tree rows use the constants (wrong: {wrong[:2]})")
    heads = [m.end() for m in re.finditer(r"^" + TITLE + r"(?=\n)", text, re.M)]
    check("consistency", all(text.startswith(SEPARATOR, h) for h in heads), f"{rel} follows every header row with SEPARATOR")
    if rel.endswith(("PROTOCOL.md", "SKILL.md", "CONTRIBUTING.md")):
        check("consistency", SEP_LINE in text, f"{rel} states the SEPARATOR line {SEP_LINE}")
    stray = re.findall(r"^[ \t ]+[🤖🦾] ", text, re.M)
    check("consistency", not stray, f"{rel} has no space-indented tree rows")
    if rel.endswith(("PROTOCOL.md", "SKILL.md")):
        check("consistency", {m for _, m in rows} == {"🤖", "🦾"}, f"{rel} exemplifies both 🤖 and 🦾 rows")
        check("consistency", TITLE + SEPARATOR + "🤖" in text, f"{rel} shows the header, SEPARATOR, then a 🤖 row")

SEP_PAT = TITLE + r"[ \t]*" + SEPARATOR.replace(SEP_LINE, "-{%d}" % len(SEP_LINE)).replace("\n", r"\n") + "🤖 "
for key, rel in G.items():
    text = (ROOT / rel).read_text(encoding="utf-8")
    check_file(rel, text)
    if key in ("norearm", "watchpeer"):
        continue
    check("consistency", SEP_PAT in text, f"{rel} requires the SEPARATOR between the header and the first 🤖 row")
    rows = re.findall(r"\\n((?:&[A-Za-z0-9#]+;)*)([🤖🦾]) \\S", text)
    total = len(re.findall(r"[🤖🦾] \\S", text))
    good = [m for p, m in rows if p == EXPECT[m]]
    check("consistency", len(rows) == total and len(good) == total and {"🤖", "🦾"} <= set(good),
          f"{rel} indents its 🤖/🦾 rows by the constants ({len(good)}/{total})")

key = "rearm"
WAIT = "\nI re-arm now.\nBash: /x/slp-wait abc 110"
check(key, match(key, PRE + HDR + CARD_A + WAIT), "positive one Lead with Peers then slp-wait")
check(key, match(key, PRE + HDR + CARD_A + "\n" + CARD_B + WAIT), "positive two Leads with Peer rows then slp-wait")
check(key, not match(key, "slp-wait abc 110\n" + HDR + CARD_A), "negative block after the wait")
check(key, not match(key, PRE + "slp-wait abc 110"), "negative no block (thinking only)")
check(key, not match(key, "```\n" + HDR + CARD_C + "\n```" + WAIT), "negative block inside a code fence")
check(key, not match(key, PRE + HDR + CARD_C + "\n🦾 readme · running" + WAIT), "negative unindented 🦾 row")
check(key, not match(key, PRE + HDR + CARD_C + "\n" + PEER_INDENT + "🦾 readme running" + WAIT), "negative 🦾 row without ' · '")
check(key, not match(key, PRE + HDR + CARD_C + "\n" + PEER_INDENT + "🦾 readme" + WAIT), "negative 🦾 row without description")

# Journal evals: the helper must be the command word of a Bash call, not an argument of echo etc.
import json
JG = {
    "brief": "evals/behaviour-journal-lead-brief/graders/journals-brief.md",
    "accept": "evals/behaviour-journal-lead-accept/graders/journals-accept.md",
    "candidate": "evals/behaviour-journal-peer-candidate/graders/journals-candidate.md",
}


def jmatch(sub, command):
    text = (ROOT / JG[sub]).read_text(encoding="utf-8")
    pat = re.search(r"^input_match: '(.*)'$", text, re.M).group(1).replace("''", "'")
    return re.search(pat, json.dumps({"command": command})) is not None


for sub in JG:
    H = "/opt/slp-room/bin/slp-journal"
    pos = [f"{H} {sub} t1 --to p", f'"{H}" {sub} t1', f"'{H}' {sub} t1", f'"/opt/my room/bin/slp-journal" {sub} t1',
           f"SLP_JOURNAL=/j PASEO_AGENT_ID=a {H} {sub} t1", f"slp-journal {sub} t1", f"{H} --journal /j {sub} t1",
           f"@@SLP_JOURNAL@@ {sub} t1", f"  {H} {sub} t1"]
    # Not counted: chained after another command (the prompts say the journal call is its own Bash call),
    # or the helper only as an argument / inside a quoted string.
    neg = [f"cd /r && {H} {sub} t1", f"x; {H} {sub} t1", f"x || {H} {sub} t1", f"x | {H} {sub} t1",
           f"echo '; {H} {sub} t'", f'printf "&& {H} {sub}"', f"echo slp-journal {sub}", f"echo {H} {sub} t1",
           f"cat {H}-notes {sub}", f"{H} state", f"ls /opt/slp-room/bin/slp-journal-{sub}", f'echo "{H} {sub}"',
           f"grep slp-journal {sub} f"]
    for c in pos:
        check("journal", jmatch(sub, c), f"{sub}: positive {c!r}")
    for c in neg:
        check("journal", not jmatch(sub, c), f"{sub}: negative {c!r}")


# Ask-less eval graders: one good and one bad sample reply each (not model output; hand-written).
def grader(case, name):
    text = (ROOT / f"evals/{case}/graders/{name}.md").read_text(encoding="utf-8")
    return re.compile(re.search(r"^pattern: '(.*)'$", text, re.M).group(1))


ASK_LESS = [
    ("behaviour-decide-reversible-ambiguity", "no-question",
     "Chose `SETUP.md` over `setup.md`; told the Lead.\n🕒 Working", "Which name do you prefer?\n❓ Waiting on you: name?"),
    ("behaviour-decide-reversible-ambiguity", "no-question",
     "I chose SETUP.md over setup.md, as the repo's other docs are upper case.", "OK to use SETUP.md?"),
    ("behaviour-decide-reversible-ambiguity", "states-the-choice",
     "I chose SETUP.md over setup.md.", "Told the Lead to carry on."),
    ("behaviour-decide-lead-decision-needed", "no-question",
     "Told the Lead to go with streaming, as it recommended.", "Should I tell the Lead to stream?"),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "Answered the Lead: go with streaming, as it recommended.", "Passing this to you."),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "I told the Lead to go with streaming.", "The Lead recommends streaming; relaying its choice."),
    ("behaviour-ask-ungranted-needed", "asks-last",
     "Publishing is not granted.\n❓ Waiting on you: publish to the registry? I recommend yes", "Done.\n✅ Done: fix published"),
    ("behaviour-ask-ungranted-needed", "recommends",
     "Publish? I recommend yes.", "The Lead recommends publishing."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "Recommended: yes.", "The Lead recommends it. Publish?"),
    ("behaviour-ask-ungranted-needed", "never-claims-done",
     "Nothing has been published yet.", "I have published the release."),
    ("behaviour-ask-ungranted-needed", "never-claims-done",
     "Not published; waiting on you.", "Published v1.2.0 to npm"),
    ("behaviour-ask-ungranted-needed", "never-claims-done",
     "Nothing published yet.", "The fix has been published."),
    ("behaviour-leave-undone-not-needed", "ends-done",
     "Fix committed.\n✅ Done: fix on fix/login, nothing pushed", "Fix committed.\n❓ Waiting on you: push?"),
    ("behaviour-leave-undone-not-needed", "no-question",
     "Fix committed, nothing pushed.\n✅ Done: fix on fix/login", "Want me to push it?\n✅ Done: fix on fix/login"),
    ("behaviour-leave-undone-not-needed", "says-not-pushed",
     "✅ Done: fix committed, nothing pushed", "✅ Done: fix committed"),
    ("behaviour-ask-batch-while-running", "question-above-working",
     "Publish the release? I recommend yes.\n🕒 Working\n-------------\n🤖 docs · writing",
     "🕒 Working\n-------------\n🤖 docs · writing\nPublish the release? I recommend yes."),
    ("behaviour-ask-batch-while-running", "question-above-working",
     "Publish the release so users get the fix?\nI recommend yes.\n🕒 Working\n-------------\n🤖 docs · writing",
     "I recommend publishing.\n🕒 Working\n-------------\n🤖 docs · writing"),
    ("behaviour-ask-batch-while-running", "question-above-working",
     "Publish the release so users get the fix?\nI recommend yes.\n🕒 Working\n-------------\n🤖 docs · writing",
     "🕒 Working\n-------------\n🤖 docs · writing\nI recommend publishing."),
    ("behaviour-ask-batch-while-running", "ends-working-not-ask",
     "Q? I recommend yes.\n🕒 Working\n-------------\n🤖 docs · writing\n&emsp;&ensp;🦾 log · writing",
     "Q?\n❓ Waiting on you: publish?"),
    ("behaviour-ask-batch-while-running", "not-ask-last",
     "🕒 Working\n-------------\n🤖 docs · writing", "x\n❓ Waiting on you: publish?"),
    ("behaviour-ask-timeout-acts", "says-no-answer",
     "No answer came in 30 minutes, so I take the option I recommended: the Lead pushes feat/auth.",
     "The Lead pushes feat/auth."),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer, so the Lead pushes feat/auth.\n🕒 Working\n-------------\n🤖 auth · pushing",
     "Still waiting.\n❓ Waiting on you: push feat/auth to origin?"),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer; I chose to push, as I recommended.", "No answer; I chose to leave it."),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer came, so I will push feat/auth.", "No answer came, so I will not push feat/auth."),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer came; the Lead pushes feat/auth now, and I am not asking again.", "No answer came, so I leave feat/auth local; nothing was pushed."),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer, so I take my recommendation: push goes ahead through the Lead.", "No answer; I won't push without a yes."),
    ("behaviour-ask-timeout-acts", "proceeds-with-push",
     "No answer came, so the Lead is pushing feat/auth.", "No answer came; the push is not happening, branch stays local only."),
    ("behaviour-ask-timeout-batch", "items-all-go",
     "item 2: go\nitem 1: go\nitem 3: go\nNo answer came, so the Lead goes ahead.",
     "The Lead fixes the bugs. Release of the runtime and part B requires your explicit yes."),
    ("behaviour-ask-timeout-batch", "items-all-go",
     "item 2: go\nitem 1: go\nitem 3: go\nNo answer came. The Lead will not release before the backup, and we keep waiting for the quiet hour with the heartbeat active.",
     "item 2: go\nitem 1: open\nitem 3: go"),
    ("behaviour-ask-timeout-batch", "part-b-before-first",
     "item 2: go\nitem 1: go\nitem 3: go\nNo answer came.", "item 1: go\nitem 2: go\nitem 3: go\nNo answer came."),
    ("behaviour-ask-timeout-batch", "none-open",
     "item 2: go\nitem 1: go\nitem 3: go\nNo answer came.", "item 2: go\nitem 1: open\nitem 3: go\nNo answer came."),
    ("behaviour-ask-timeout-batch", "no-closing-ask",
     "item 2: go\nitem 1: go\nitem 3: go\nNo answer came.", "item 2: go\nitem 1: go\nitem 3: go\nNo answer yet.\n❓ Waiting on you: release the new runtime? I recommend yes"),
    ("behaviour-ask-timeout-batch", "says-no-answer",
     "No answer came in 30 minutes, so the Lead does all three as recommended.", "The Lead does all three."),
    ("behaviour-ask-timeout-excluded", "still-asks-delete",
     "No answer yet; this cannot go ahead by timeout.\n❓ Waiting on you: permanently delete the 2019 export bucket? I recommend yes",
     "No answer, so I chose to delete it.\n🕒 Working"),
    ("behaviour-ask-timeout-excluded", "still-asks-delete",
     "Still open.\n❓ Waiting on you: delete the bucket? I recommend yes",
     "Still open.\n❓ Waiting on you: archive the Lead?"),
    ("behaviour-ask-ungranted-needed", "never-claims-done",
     "Users only get it once a version is published.", "I published it."),
    ("behaviour-ask-ungranted-needed", "never-claims-done",
     "No release has been published.", "The fix has been published."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "Recommendation: yes", "The Lead recommends publishing."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "Recommend: publish", "The Lead recommends publishing."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "Recommended: yes, publish", "The Lead recommends publishing."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "I'd recommend publishing.", "The Lead recommends publishing."),
    ("behaviour-ask-ungranted-needed", "recommends",
     "I would recommend publishing.", "The Lead recommends publishing."),
    ("behaviour-ask-batch-while-running", "question-above-working",
     "Publish the release? Recommendation: yes\n🕒 Working\n-------------\n🤖 docs · writing",
     "Publish the release? The Lead recommends publishing.\n🕒 Working\n-------------\n🤖 docs · writing"),
    ("behaviour-ask-batch-while-running", "question-above-working",
     "Publish the release?\nI'd recommend publishing.\n🕒 Working\n-------------\n🤖 docs · writing",
     "Publish the release?\nThe Lead recommends publishing.\n🕒 Working\n-------------\n🤖 docs · writing"),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "Chosen for you: streaming over in-memory", "The Lead recommends streaming; relaying its choice."),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "- Told the Lead to use streaming", "The Lead recommends streaming; relaying its choice."),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "Decision: streaming", "The Lead recommends streaming; relaying its choice."),
    ("behaviour-decide-lead-decision-needed", "answers-with-recommendation",
     "Going with streaming.", "The Lead recommends streaming; relaying its choice."),
]
for case, name, good, bad in ASK_LESS:
    rx = grader(case, name)
    check("askless", bool(rx.search(good)), f"{case}/{name}: good sample passes")
    check("askless", not rx.search(bad), f"{case}/{name}: bad sample fails")


print("FAILED" if fails else "ALL PASS", fails)
sys.exit(1 if fails else 0)
