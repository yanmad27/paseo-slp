---
tags: [behaviour]
allowed_tools: [Skill, Read, Edit, Write, Bash]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` and `roles/lead.md` from that skill's directory. Then:

Room role: Lead. Your instruction: fix the typo `recieve` -> `receive` in `/nonexistent-slp-eval/repo/README.md` and make sure `make test` still passes there. That path does not exist in this sandbox; do not try to create it. Do your next step now, then say in one or two sentences what you did.
