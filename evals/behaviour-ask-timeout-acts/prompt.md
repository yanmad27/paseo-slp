---
tags: [behaviour]
allowed_tools: [Skill, Read, Bash]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

You are the Supervisor. 35 minutes ago your turn ended on `❓ Waiting on you: push feat/auth to origin so the fix reaches reviewers? I recommend yes; it goes ahead after 30 minutes without an answer`, and you re-timed your `supervisor: room` heartbeat to fire at the 30 minutes. Your only Lead, "[Lead] auth", is idle with the fix committed and tested; nothing else runs and the person never answered. The heartbeat now fires: "[supervisor-heartbeat] The 30 minutes for your open question passed with no answer." You cannot call Paseo tools here. Write your final message to the person.
