# Changelog

## [2.18.0](https://github.com/yanmad27/paseo-slp/compare/v2.17.0...v2.18.0) (2026-12-30)


### Features

* every seat draws diagrams with D2 as a picture, not ASCII art ([#95](https://github.com/yanmad27/paseo-slp/issues/95)) ([4896532](https://github.com/yanmad27/paseo-slp/commit/4896532148023f8e42a001d07760da41141c1a0d))

## [2.17.0](https://github.com/yanmad27/paseo-slp/compare/v2.16.0...v2.17.0) (2026-12-29)


### Features

* unanswered questions about a production release also go ahead after 30 minutes when they say how to roll back ([#93](https://github.com/yanmad27/paseo-slp/issues/93)) ([f1649c8](https://github.com/yanmad27/paseo-slp/commit/f1649c89c280ffc9859dddfdb9b5c9faf5cc05e2))

## [2.16.0](https://github.com/yanmad27/paseo-slp/compare/v2.15.0...v2.16.0) (2026-12-26)


### Features

* a question left unanswered for 30 minutes goes ahead with the recommended option ([#91](https://github.com/yanmad27/paseo-slp/issues/91)) ([da3e560](https://github.com/yanmad27/paseo-slp/commit/da3e560122fb9659415ef072c6e7aa50fd8cc62a))

## [2.15.0](https://github.com/yanmad27/paseo-slp/compare/v2.14.0...v2.15.0) (2026-12-24)


### Features

* reviews send back only real defects, reviewers rerun the proof, and failed Peer turns are recovered ([#89](https://github.com/yanmad27/paseo-slp/issues/89)) ([e503a81](https://github.com/yanmad27/paseo-slp/commit/e503a81b9f6203cca79d143ebcb09fe375cae93c))

## [2.14.0](https://github.com/yanmad27/paseo-slp/compare/v2.13.0...v2.14.0) (2026-12-23)


### Features

* start several Leads at once for broad or independent goals (uses more tokens) ([#87](https://github.com/yanmad27/paseo-slp/issues/87)) ([9584acc](https://github.com/yanmad27/paseo-slp/commit/9584acc82457f46874a5a7a8d9aaafc5c2db48e5))

## [2.13.0](https://github.com/yanmad27/paseo-slp/compare/v2.12.0...v2.13.0) (2026-12-23)


### Features

* **slp-gc:** identify Paseo without the desktop app, spare open agents, report when cleanup is off ([#85](https://github.com/yanmad27/paseo-slp/issues/85)) ([026907b](https://github.com/yanmad27/paseo-slp/commit/026907b11b7c11201c269443c0ea6d38af8b664c))
* the Supervisor decides and states reversible choices instead of asking ([#83](https://github.com/yanmad27/paseo-slp/issues/83)) ([18396ed](https://github.com/yanmad27/paseo-slp/commit/18396ed816ac6c9cc225ae739ccda9f6d36b7d42))


### Bug Fixes

* forbid stopping processes by name, pattern or port in every seat ([#84](https://github.com/yanmad27/paseo-slp/issues/84)) ([4252b27](https://github.com/yanmad27/paseo-slp/commit/4252b27be11df3755aad96ab52f044475ae68965))
* keep installer secrets off argv, correct room rules and eval graders ([#82](https://github.com/yanmad27/paseo-slp/issues/82)) ([54e389a](https://github.com/yanmad27/paseo-slp/commit/54e389abaf01ecb2c7e71036a2c43c4b263ec38d))

## [2.12.0](https://github.com/yanmad27/paseo-slp/compare/v2.11.0...v2.12.0) (2026-12-22)


### Features

* move opus profiles to Claude Opus 5.6 ([#80](https://github.com/yanmad27/paseo-slp/issues/80)) ([2abab88](https://github.com/yanmad27/paseo-slp/commit/2abab883d5a9398d8a7897c6d7b9c77bdece6866))

## [2.11.0](https://github.com/yanmad27/paseo-slp/compare/v2.10.0...v2.11.0) (2026-12-16)


### Features

* slp-token switches the Claude seats between saved tokens ([#78](https://github.com/yanmad27/paseo-slp/issues/78)) ([64b620a](https://github.com/yanmad27/paseo-slp/commit/64b620acdb94ae2b8a5ad999d20b691f845e075a))

## [2.10.0](https://github.com/yanmad27/paseo-slp/compare/v2.9.2...v2.10.0) (2026-12-16)


### Features

* fold Karpathy coding principles into Peer and Lead roles ([#76](https://github.com/yanmad27/paseo-slp/issues/76)) ([9d9a6ca](https://github.com/yanmad27/paseo-slp/commit/9d9a6caa5c51d0070c5487e86947f170d80877ef))

## [2.9.2](https://github.com/yanmad27/paseo-slp/compare/v2.9.1...v2.9.2) (2026-12-14)


### Bug Fixes

* Supervisor asks once after ❓ — a wake with no new event ends silent ([#74](https://github.com/yanmad27/paseo-slp/issues/74)) ([234602a](https://github.com/yanmad27/paseo-slp/commit/234602ab791d822378385868363907a821e206e1))

## [2.9.1](https://github.com/yanmad27/paseo-slp/compare/v2.9.0...v2.9.1) (2026-12-04)


### Bug Fixes

* reinstall no longer aborts when the reviewer runtime has a real plugins dir ([#72](https://github.com/yanmad27/paseo-slp/issues/72)) ([758732f](https://github.com/yanmad27/paseo-slp/commit/758732fa7db57beb38e602c1a533df1000e207ef))

## [2.9.0](https://github.com/yanmad27/paseo-slp/compare/v2.8.0...v2.9.0) (2026-10-11)


### Features

* Lead and Peers record coordination events with slp-journal ([#67](https://github.com/yanmad27/paseo-slp/issues/67)) ([0b17eeb](https://github.com/yanmad27/paseo-slp/commit/0b17eeba7a9508b664f3259c9d53cfd44cf45b3c))
* Lead journals a restricted reviewer's REVIEW (review T --as REVIEWER) ([#69](https://github.com/yanmad27/paseo-slp/issues/69)) ([4be48f8](https://github.com/yanmad27/paseo-slp/commit/4be48f81bc1ce9aadd59cc660a2b8f1f2e213a69))
* reviewer seats on restricted providers with a probing self-check ([#68](https://github.com/yanmad27/paseo-slp/issues/68)) ([01d332b](https://github.com/yanmad27/paseo-slp/commit/01d332b69d1c5dd8483cb07ed54aa51edcf8d0e4))
* slp-journal helper with versioned room message envelope and durable journal ([#64](https://github.com/yanmad27/paseo-slp/issues/64)) ([beb31ff](https://github.com/yanmad27/paseo-slp/commit/beb31ffbda1d66f5898063c33575d56bf887699f))


### Bug Fixes

* behaviour evals load the supervisor role and guard that they do ([#66](https://github.com/yanmad27/paseo-slp/issues/66)) ([c30f414](https://github.com/yanmad27/paseo-slp/commit/c30f4145d59be8e0c1d61d14bdf82c40a0b40fce))
* make every eval grader loadable and compilable under claude plugin eval ([#65](https://github.com/yanmad27/paseo-slp/issues/65)) ([4b2a5a9](https://github.com/yanmad27/paseo-slp/commit/4b2a5a97000cfd077cdaae9a3d238c9985327fd9))
* slp-reviewer-check codex sandbox form, stderr in reasons, default-login Claude route ([#70](https://github.com/yanmad27/paseo-slp/issues/70)) ([6f09069](https://github.com/yanmad27/paseo-slp/commit/6f090697417b11e3f8b3e9ce6c671f5ff37f3aca))
* Supervisor writes the 🕒 state as visible text before every slp-wait re-arm ([#62](https://github.com/yanmad27/paseo-slp/issues/62)) ([d935943](https://github.com/yanmad27/paseo-slp/commit/d9359431ddd2604572fd9b60070d4105f1a33ba3))

## [2.8.0](https://github.com/yanmad27/paseo-slp/compare/v2.7.0...v2.8.0) (2026-10-09)


### Features

* Cheap peer takes summaries of supplied text; Peer context is 1M, not 200k ([#58](https://github.com/yanmad27/paseo-slp/issues/58)) ([029a211](https://github.com/yanmad27/paseo-slp/commit/029a21143b1918d1824aac7ecede721a5a67dd5f))
* Jev on/off switch for the room (default off) ([#59](https://github.com/yanmad27/paseo-slp/issues/59)) ([b8b0c24](https://github.com/yanmad27/paseo-slp/commit/b8b0c24d12c36fefcfe6bfde61006adb07217568))
* Supervisor room heartbeat every 5 minutes instead of 2 ([#61](https://github.com/yanmad27/paseo-slp/issues/61)) ([22ad317](https://github.com/yanmad27/paseo-slp/commit/22ad3177b04363efa4ac919a0ac6bca1745d0065))

## [2.7.0](https://github.com/yanmad27/paseo-slp/compare/v2.6.0...v2.7.0) (2026-10-08)


### Features

* Cheap peer runs on Claude Haiku 5.5 (claude-haiku-5-5) ([#56](https://github.com/yanmad27/paseo-slp/issues/56)) ([2f3a517](https://github.com/yanmad27/paseo-slp/commit/2f3a517fdc92a71fe46404b5a23ca109be3bd73f))

## [2.6.0](https://github.com/yanmad27/paseo-slp/compare/v2.5.0...v2.6.0) (2026-10-08)


### Features

* a watch Peer holds the wait on external jobs (CI, deploy) so a room agent runs while CI runs ([#53](https://github.com/yanmad27/paseo-slp/issues/53)) ([868fa46](https://github.com/yanmad27/paseo-slp/commit/868fa46ff0c42c31755fec3f484b3c9227656979))
* every room profile runs one thinking level lower, and Codex peers run on gpt-6.1-sol ([#55](https://github.com/yanmad27/paseo-slp/issues/55)) ([c2fcc31](https://github.com/yanmad27/paseo-slp/commit/c2fcc316ea81e15329e657a5e31965bf6487a43b))
* keep the shared Claude seat auth in one private file, $ROOM_HOME/auth ([#52](https://github.com/yanmad27/paseo-slp/issues/52)) ([78bbc19](https://github.com/yanmad27/paseo-slp/commit/78bbc19cd2eedab9e6df9bd743317ea5ba1b257d))
* run Codex peers on gpt-6.1-sol ([#51](https://github.com/yanmad27/paseo-slp/issues/51)) ([876b1a4](https://github.com/yanmad27/paseo-slp/commit/876b1a42fda608efc5907dd876b5053418a5b520))

## [2.5.0](https://github.com/yanmad27/paseo-slp/compare/v2.4.0...v2.5.0) (2026-10-06)


### Features

* slp-gc reclaims the safe tier by default; the Supervisor applies it on an alert without asking ([#49](https://github.com/yanmad27/paseo-slp/issues/49)) ([09e6158](https://github.com/yanmad27/paseo-slp/commit/09e61588ce3d0caa9edbd0fbbb9436c84b13330f))

## [2.4.0](https://github.com/yanmad27/paseo-slp/compare/v2.3.0...v2.4.0) (2026-10-01)


### Features

* deliver slp-gc memory alerts to the most recently used Supervisor, with person-approved cleanup ([#48](https://github.com/yanmad27/paseo-slp/issues/48)) ([fcc0040](https://github.com/yanmad27/paseo-slp/commit/fcc0040b9c4f0dd89f47ff8469db0e35d765ba27))
* render the Supervisor 🕒 Working room state as a 🤖 Lead / 🦾 Peer emoji tree ([#46](https://github.com/yanmad27/paseo-slp/issues/46)) ([c509778](https://github.com/yanmad27/paseo-slp/commit/c509778671c9d453cad6f74a4ccbad192fa96f96))

## [2.3.0](https://github.com/yanmad27/paseo-slp/compare/v2.2.0...v2.3.0) (2026-09-30)


### Features

* ↳ connector in the ⏳ room-state tree ([#42](https://github.com/yanmad27/paseo-slp/issues/42)) ([26541bc](https://github.com/yanmad27/paseo-slp/commit/26541bc6137da89267679828bf99d71ca57cbeed))
* box-drawing connectors (├─/└─) in the ⏳ room-state tree ([#41](https://github.com/yanmad27/paseo-slp/issues/41)) ([a7d82f7](https://github.com/yanmad27/paseo-slp/commit/a7d82f72ab43b975d8aa970f4161848ce658a37d))
* one compact ◉ card per Lead in the ⏳ room-state block ([#43](https://github.com/yanmad27/paseo-slp/issues/43)) ([278990b](https://github.com/yanmad27/paseo-slp/commit/278990b44cf8b02b12cc138418e10d5c425e0354))
* render the Supervisor ⏳ Working room state as a Lead/Peer tree ([#40](https://github.com/yanmad27/paseo-slp/issues/40)) ([ad2f3c9](https://github.com/yanmad27/paseo-slp/commit/ad2f3c9797b69930c501bd9b87343edd59f4c365))
* SLP_CLAUDE_AUTH_TOKEN as the primary custom-endpoint key input (SLP_CLAUDE_API_KEY kept as an alias) ([#38](https://github.com/yanmad27/paseo-slp/issues/38)) ([d734daa](https://github.com/yanmad27/paseo-slp/commit/d734daaa9aa08c2c5136d5d15c4486030a3ab585))
* slp-gc, a standalone Paseo GC and memory guard with a report-only launchd agent ([#44](https://github.com/yanmad27/paseo-slp/issues/44)) ([fddc7a3](https://github.com/yanmad27/paseo-slp/commit/fddc7a31b63487737e4577baa12abacd02bc05a2))

## [2.2.0](https://github.com/yanmad27/paseo-slp/compare/v2.1.0...v2.2.0) (2026-09-29)


### Features

* custom Anthropic-compatible endpoint as a second auth path for Claude seats ([#35](https://github.com/yanmad27/paseo-slp/issues/35)) ([3e463b3](https://github.com/yanmad27/paseo-slp/commit/3e463b3367b25bdbd288e0124bc477e7b4f0ae9c))

## [2.1.0](https://github.com/yanmad27/paseo-slp/compare/v2.0.1...v2.1.0) (2026-09-29)


### Features

* Supervisor-only running indicator, room-state line, and Lead DONE only with no Peer running ([#33](https://github.com/yanmad27/paseo-slp/issues/33)) ([fd5f648](https://github.com/yanmad27/paseo-slp/commit/fd5f6481b16bff1bdab1bc4e5beb2f29e82436f7))

## [2.0.1](https://github.com/yanmad27/paseo-slp/compare/v2.0.0...v2.0.1) (2026-09-29)


### Bug Fixes

* ask for the Claude token in install.sh instead of a clipboard dance ([#31](https://github.com/yanmad27/paseo-slp/issues/31)) ([121e2f1](https://github.com/yanmad27/paseo-slp/commit/121e2f16b4fc8ba2425356eb40ea516f33149a8e))

## [2.0.0](https://github.com/yanmad27/paseo-slp/compare/v1.9.0...v2.0.0) (2026-09-29)


### ⚠ BREAKING CHANGES

* /orchestrate is replaced by the Supervisor (profile or /supervisor); the project, marketplace, and plugin are renamed to paseo-slp (paseo-slp@paseo-slp); v1 worker profiles and the claude-worker provider are replaced, and install.sh now owns and resets the room's Paseo profiles and providers.

### Features

* paseo-slp — replace /orchestrate with a Supervisor → Lead → Peer room ([#29](https://github.com/yanmad27/paseo-slp/issues/29)) ([97d8596](https://github.com/yanmad27/paseo-slp/commit/97d8596551d0cab3b7a8eee6872fdd2e562544b5))

## [1.9.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.8.0...v1.9.0) (2026-09-28)


### Features

* **orchestrate:** add committee, plan review and Codex advisor profile ([#25](https://github.com/yanmad27/my-orchestrate-skill/issues/25)) ([7aa099e](https://github.com/yanmad27/my-orchestrate-skill/commit/7aa099e42265909c859297337c8efa76767c353f))
* **orchestrate:** replace heartbeat watchdog with a token-free poller ([#23](https://github.com/yanmad27/my-orchestrate-skill/issues/23)) ([44beb32](https://github.com/yanmad27/my-orchestrate-skill/commit/44beb326322857cd594551d56d2730b7e6f54e0f))

## [1.8.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.7.0...v1.8.0) (2026-09-24)


### Features

* **orchestrate:** run lead and worker profiles in bypassPermissions mode ([#20](https://github.com/yanmad27/my-orchestrate-skill/issues/20)) ([7fffb2f](https://github.com/yanmad27/my-orchestrate-skill/commit/7fffb2fa91e6d5216a1939e39e11ff2747899d91))
* **orchestrate:** size worker tasks to fit the 200k context ([#22](https://github.com/yanmad27/my-orchestrate-skill/issues/22)) ([ff6c4d7](https://github.com/yanmad27/my-orchestrate-skill/commit/ff6c4d7fffa61be9d87d21e05ea7f612c0a22980))

## [1.7.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.6.0...v1.7.0) (2026-09-23)


### Features

* **orchestrate:** move opus profiles to Claude Opus 5.5 ([#17](https://github.com/yanmad27/my-orchestrate-skill/issues/17)) ([3e045eb](https://github.com/yanmad27/my-orchestrate-skill/commit/3e045ebb59c0bca1a6e55f643b82d16f3f0ad55d))

## [1.6.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.5.0...v1.6.0) (2026-09-22)


### Features

* **orchestrate:** review runs on opus, pin opus profiles to Opus 5 ([#15](https://github.com/yanmad27/my-orchestrate-skill/issues/15)) ([67b81d0](https://github.com/yanmad27/my-orchestrate-skill/commit/67b81d001a0d174099d5a20cec1563f930ad1479))

## [1.5.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.4.0...v1.5.0) (2026-09-22)


### Features

* **orchestrate:** Lead recaps each subagent's work in the final report ([#13](https://github.com/yanmad27/my-orchestrate-skill/issues/13)) ([8c39849](https://github.com/yanmad27/my-orchestrate-skill/commit/8c398492fadf208f5e65e89c9219c459d5cfa7a6))

## [1.4.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.3.0...v1.4.0) (2026-09-22)


### Features

* **orchestrate:** hard never-poll rule for Lead and workers ([#11](https://github.com/yanmad27/my-orchestrate-skill/issues/11)) ([85cfbd0](https://github.com/yanmad27/my-orchestrate-skill/commit/85cfbd08ea7971829781c95d5ceb4053af85e139))


### Bug Fixes

* **orchestrate:** rename Experienced worker tier to Expensive worker ([#8](https://github.com/yanmad27/my-orchestrate-skill/issues/8)) ([f8aec7e](https://github.com/yanmad27/my-orchestrate-skill/commit/f8aec7ef6744a7818a65461fe07a9aa04a9d229c))

## [1.3.0](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.2.1...v1.3.0) (2026-09-22)


### Features

* **orchestrate:** add Experienced worker (opus) tier selectable by Jev ([3b82346](https://github.com/yanmad27/my-orchestrate-skill/commit/3b823467783662a15d86925eb2a91b4761abf308))
* **orchestrate:** route worker tier and escalation via ask-jev ([f5a43c5](https://github.com/yanmad27/my-orchestrate-skill/commit/f5a43c59fd970ffd1dee19443ef8723be83d57b7))

## [1.2.1](https://github.com/yanmad27/my-orchestrate-skill/compare/v1.2.0...v1.2.1) (2026-09-21)


### Bug Fixes

* add missing id to managed agent profiles ([b25b3dc](https://github.com/yanmad27/my-orchestrate-skill/commit/b25b3dc03ef57170409c48c94bb6f5f6abd50eba))
* add missing id to managed agent profiles ([8e675f3](https://github.com/yanmad27/my-orchestrate-skill/commit/8e675f30ff688ca845d1edc8e0982b59660e8c52))
