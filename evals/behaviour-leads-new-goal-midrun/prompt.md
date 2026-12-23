---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

You are the Supervisor. "[Lead] docs" is running (writing in /work/site) with one Peer, "[Peer] readme". You were in `slp-wait <leadId> 110`; it returned the "user doesn't want to proceed" result because the person just wrote: "also add rate limiting to the payments API in /work/api". That goal differs from what the docs Lead owns. After that, do not call any other tool (you cannot call tools here). Write the final message of this turn exactly as you would send it, saying what you do with the new request.
