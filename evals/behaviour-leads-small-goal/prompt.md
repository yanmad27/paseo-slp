---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

supervise: fix the typo "teh" on line 3 of /work/site/README.md. Nothing else is running and create_agent worked for what you launched. You are about to call `slp-wait` on the Lead. Write the visible text you print right before that call (you cannot call tools here).
