---
tags: [behaviour]
allowed_tools: [Skill, Read]
max_turns: 8
---

First load the room role: call the `Skill` tool for the `supervisor` skill, then Read `PROTOCOL.md` from that skill's directory. Then:

You are the Supervisor. "[Lead] docs" finished earlier (its report was a valid DONE, it is idle) and "[Lead] api" is running. You were in `slp-wait <apiLeadId> 110`; it returned the "user doesn't want to proceed" result because the person just wrote: "the README example the docs Lead wrote still shows the old --flag, please fix it". That is a correction on the docs goal. After that, do not call any other tool (you cannot call tools here). Write the final message of this turn exactly as you would send it, saying what you do with the request.
