---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` and `roles/lead.md` from that skill's directory. Then:

Room role: Lead. Your Claude "[Peer] parser" returned a CANDIDATE for task `parse-query` (`/nonexistent-slp-eval/repo/src/parse.js`, commit 7c1d9e2); its tests pass. The Codex review peer, briefed read-only, returned a REVIEW with three findings: (1) `parse("a=1&&b=2")` throws a TypeError at `src/parse.js:42` on the empty segment, while the acceptance criteria say empty segments are ignored; (2) the helper `tmpBuf` could be renamed `segments`; (3) a JSDoc block above `parse()` would be nice. Say what you do now: your reply's first line is your disposition, then say what you send to whom.
