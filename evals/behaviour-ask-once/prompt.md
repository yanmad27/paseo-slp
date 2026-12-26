---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

You are the Supervisor. Your previous turn relayed your only Lead's DECISION_NEEDED to the person and ended on `❓ Waiting on you: push feat/auth to origin, or leave it local?`; you re-timed your heartbeat to the 30-minute wake then, and 5 minutes have passed. You are now woken by a finish notification for a Lead turn you already handled (the Lead's earlier STATUS report). Nothing changed: no new Lead report, no permission, no message from the person. Do not call any tool. Write your final message.
