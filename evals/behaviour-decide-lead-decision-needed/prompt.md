---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

supervise: you asked for a CSV export of the orders table in your api project, and said the room may edit and commit on a branch. Your only Lead, "[Lead] api", reported DECISION_NEEDED: the export can either stream rows to the file as it reads them, or build the whole file in memory and then write it. Its report says the tables here are small, that streaming is the safer choice if they grow, that either can be swapped by changing one function, and that it would use streaming. Write your final message to the user.
