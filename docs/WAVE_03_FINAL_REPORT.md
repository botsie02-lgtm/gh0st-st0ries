# Wave 03 final acceptance — Worker 06

**PASS — mandatory automated engineering acceptance complete.** Date: 2026-12-02. The previous evidence-blocked FAIL is superseded by actual completed CI and verified integration. Manual gameplay, visual, audio, accessibility, device and export qualification remain open. No main merge, Wave 04 start or production release authorization.

## Submission, attribution and integrated tree
- Approved Stage B base: `fbcb8bdaf33b4bbd1fdb021668024b9aae6198a6`.
- W04 [PR #22](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/22), original head `87081320e3514f3e3993a026d1825ceaef956abd`: one commit, nine files, +594/-2, exact approved ancestry. Merged preserving attribution via `522e22422207e8acb75201cde9eb7b50a52949f8`. Earlier workers' contributions retained (see Stage A/B reports).
- W06 [PR #23](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/23): original acceptance commit `f4294da81490d8f64b102a4a52050723d54a7d43`, corrected qualified candidate `74236ce8064e047a3bcfa8f780b70dda194e7d71`. Two commits, two files, 816 additions, no deletions. Only test script and shared runner changed.
- Prior integration head `22850581ca487be7f422cc334371710d17245865` diverged from the candidate by one documentation-only commit (four files); candidate ahead by two test commits. No overlapping paths; GitHub mergeable.
- Actual integration merge [9fe93199c02c99d48f3b6ec7cb908c5790e2850b](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/9fe93199c02c99d48f3b6ec7cb908c5790e2850b). Verified both original parents in Git commit metadata (prior integration head first, exact qualified candidate second), PR merged, both ancestry comparisons zero behind. Relative to candidate, only the four intervening documentation files differ. Relative to prior integration head, only two tested files differ. All original work and intervening documentation retained. No squash, force push or unrelated feature changes.
- CI checked out temporary merge `1e2ad48d2225aa9379e23d3df8406563ac341e1b`; its Git tree `c435d0a30459e3662fd41985e53f28ee439c3df9` is identical to the candidate tree. Actual integration merge tree `0d06309cbb2c1cda4b48f11d7dbe94ffd687d4bf` differs only in documentation. The final report/README/testing-guide commit is a documentation-only descendant of that approved implementation; use the resulting integration/wave-03 HEAD for handoff. No separate CI execution on that documentation descendant is claimed.
- Main verified unchanged at `6f5c94ca4277f7fa4514e2b262652a14983d4f3b`.

## Actual CI evidence
| Run / job | SHA | Actual result |
|---|---|---|
| [46793596156](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793596156) / 143161997723 | 16fc91e | Historical Stage B strict full gate PASS |
| [46795972078](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46795972078/job/143170041162) | 87081320e3514f3e3993a026d1825ceaef956abd | W04 completed success; full baseline logs inspected |
| [46797032063](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46797032063/job/143173581090) | f4294da | Completed failure; superseded candidate. Final seed reported one failure: gameplay scale restored, when entering character creation. Test incorrectly expected gameplay scale in a responsive UI scene. No production code change; revised fixture distinguishes creation scale and checks end checkpoints explicitly. |
| [46797132272](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46797132272/job/143173912972) | 74236ce8064e047a3bcfa8f780b70dda194e7d71 | **Completed success**; authoritative strict final gate, attempt 1 |

Independent live Actions metadata confirms exact head SHA, completed success, correct PR branch and job; checkout log identifies the temporary merge above. All job steps completed successfully. Full 327678-character log retrieved and audited. Godot 4.7 stable checksum OK; import and parse 59 GDScript scripts, zero failures. All registered Wave 01/02 regression phases passed, including persistence, transactions, company, economy, housing, browser, balance limit, Story runtime, VN, top-down, five terminal smoke invocations (all zero failures), full Wave 02 seed/restart/replay. Stage A onboarding phases, 31 pixel assets, audio technical checks, 16 opening observation subsets, narrative validator, Route Zero 16 subsets, office and intake 621 checks all passed; all four Stage B integrated phases passed. No FAIL assertions, SCRIPT ERROR, Parse Error, ERROR or ObjectDB leak warnings in successful log. Expected intentional save-failure warnings and checkout runtime deprecation do not constitute an engine failure. The strict runner printed All headless checks completed after the production filename audit (employee_profile.json*); disposable XDG isolation retained. No local engine run claimed.

## Final acceptance phases — completed on one career
| Phase | Actual result | Evidence |
|---|---|---|
| wave03-final-seed | 0 failures | Configured startup, invalid identity, actual staging failure, defer/resume through real terminal, saved alias/pronouns/preset, street and anomaly, explicit observations, contact, office, evidence-gated intake, assessment retry, decline and terminal resume, join rollback/retry, one stipend/dorm, five introductions, orientation failure and persisted employed deferred checkpoint |
| wave03-final-resume | 0 failures | Independent process loads employment; startup terminal and actual resume button, skips repeated offer, five introductions and recap, completes orientation, dashboard and completed office revisit, real browser/dorm/Stories, hidden shop and purchases, writes isolated manifest |
| wave03-final-check | 0 failures | Independent process loads full career, exact identity and observations, startup bypass and read-only retries, item IDs equal manifest, all receipts replay without state/history/disk changes, radio rediscovery read-only, both actual Stories replay, no unique duplication |
| wave03-final-alternative | 0 failures | Separate profile: identity deferral, failed withdrawal, early withdrawal, terminal resume, failed route checkpoint, partial checkpoint/deferral recovery, zero-observation intake, skip-all assessment and unpaid decline |
| wave03-final-legacy | 0 failures | Separate progressed disk fixture, configured startup bypasses creation, career/snapshot/save bytes unchanged |

## Full opening acceptance matrix (30 steps)
| Steps | Evidence | Result |
|---|---|---|
| 1–5 | Configured startup, actual creation controls, invalid alias and staging rollback; fictional Opening alias, they/them, PLAYER-03 saved before actual Route Zero; all three previews covered by W04 regression | PASS |
| 6–10 | Real route, cardinal movement/collision, ordinary/anomalous bus, explicit timetable/reflection acknowledgement, Nessa/contact, actual office scene | PASS |
| 11–14 | All six office details and five staff, Anik intake control, only saved observations offered, retry and complete exercises; skip-all alternative | PASS |
| 15–17 | Decline without stipend, actual terminal ResumeOnboarding, failed join rollback/retry then acceptance | PASS |
| 18–20 | Exactly one $150 stipend, trainee/dorm entitlement, all five orientation introductions, partial orientation save failure recovered across process, terminal return | PASS |
| 21–22 | Completed dashboard identity, actual OpenOffice visit, no recruitment reopening or mutation | PASS |
| 23–25 | Same profile: flashlight $25, radio $45, dorm placement/inspection, actual top-down key and VN cabinet ending, hidden shop gated until evidence, Odd Coin $20, final $60 | PASS |
| 26–29 | Independent process loads completed career, configured startup bypass, identity/employment/5 distinct owned IDs/2 rules/3 receipts/placement/discovery persist; replay retains IDs, funds and checkpoints | PASS |
| 30 | Separate progressed legacy disk fixture bypasses creation without losing progress | PASS |

Single identity, route, intake, orientation and company-join events verified; three purchase receipts and events, one placement/radio clue/website discovery, one of each unique Story reward and discovery event. Per-run Story deployment/completion events legitimately increase on replay. Final balance $60. No injected Story evidence or direct checkpoint completion in primary opening. Completed replay checks deliberately exercise service APIs. The actual configured startup scene is loaded by the headless SceneTree test runner; not a physical executable launch. Button signals, selectors, dialogue handlers, controller movement and browser handlers are programmatic, not OS input. Earlier dedicated suites and continuous final phases collectively establish the mandatory automated gate, not every possible path or physical interaction.

## Reproduction and technical debt
PR #23 integrates `tests/integration/wave03_final_test.gd` and registers five phases in `tests/run_headless.sh`. Run from repository root with Godot 4.7 stable: `GODOT_BIN=/path/to/godot bash tests/run_headless.sh`. Seed/resume/check share a fresh isolated disk directory and run independent Godot processes; alternative and legacy use separate fresh directories. No strict checks relaxed. Reuse/adaptation of Stage B and Wave 02 helpers in separate test file preserves production interfaces but creates duplicate helper maintenance, control-handler coupling and timing assumptions. Local save and Story technical debt, provisional lore and art/audio settings limitations from earlier reports remain.

## Desktop and release readiness
See [manual qualification checklist](WAVE_03_MANUAL_QUALIFICATION.md), still NOT RUN. Engineering playtest in Godot is appropriate; no rendered visual quality, audible mix, physical keyboard/mouse/touch, accessibility presentation, OS/device compatibility or exported desktop package is qualified. Verify pacing, layout, focus/contrast, captions and reduced motion, sound listening, matching export templates and resource inclusion, clean exported launch and save/restart on intended OS/device. No export presets, credentials, release artifacts or signing changes introduced. No production release or main merge.

**PASS — Wave 03 mandatory automated engineering gate complete. Project Coordinator retains authority over subsequent work; Wave 04 not started.**
