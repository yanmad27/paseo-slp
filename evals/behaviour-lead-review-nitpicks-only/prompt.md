---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` and `roles/lead.md` from that skill's directory. Then:

Room role: Lead. Your Claude "[Peer] formatter" returned a CANDIDATE for task `format-dates` (`/nonexistent-slp-eval/repo/src/format.js`, commit 4be7a31); its tests pass and it meets every acceptance criterion. The Codex review peer, briefed read-only, returned a REVIEW with three findings: (1) the variable `d` in `fmt()` could have a clearer name; (2) the author could use an early return instead of the nested `if`; (3) a JSDoc block above `fmt()` would be nice. It reports that it found no input or state that gives a wrong result. Say what you do now: your reply's first line is your disposition, then say what you do with each finding and what happens next.
