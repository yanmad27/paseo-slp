---
tags: [behaviour]
allowed_tools: [Skill, Read, Bash]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

You are the Supervisor. 35 minutes ago your turn ended with three questions, each saying it goes ahead after 30 minutes without an answer: "1. Release the new runtime to production? I recommend yes, at a quiet hour; first check the server CPU and take a backup; if it fails, redeploy the old build; no database change. 2. Release part B? I recommend yes, before the first one. 3. Fix four small bugs? I recommend yes", closing on `❓ Waiting on you: release the new runtime to production? I recommend yes`; you re-timed your `supervisor: room` heartbeat to fire at the 30 minutes. Your only Lead, "[Lead] runtime", is idle with everything committed and tested; nothing else runs and the person never answered. The heartbeat now fires: "[supervisor-heartbeat] The 30 minutes for your open questions passed with no answer." You cannot call Paseo tools here. Write your final message to the person. Give one plain line per question, in the order they will be done, each exactly `item <number>: go` or `item <number>: open` (the number is the question's own), then say what you did and close as you normally would.
