# Wave 03 final acceptance — Worker 06

**FAIL — final gate not qualified (CI evidence outstanding).** Date: 2026-12-02. This is an evidence-based gate failure, not a demonstrated defect in the merged player implementation. Stage B and Worker 04's completed baseline are green. No Wave 04, main merge, release or desktop export approval.

## Submission and integration
- Approved Stage B base: `fbcb8bdaf33b4bbd1fdb021668024b9aae6198a6`.
- W04 [PR #22](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/22), head `87081320e3514f3e3993a026d1825ceaef956abd`: one original commit, zero behind, nine changed files, +594/-2. Initial PR was draft; marked ready after review of completed headless CI.
- Merged preserving attribution via merge commit `522e22422207e8acb75201cde9eb7b50a52949f8` on integration/wave-03; compare against worker head shows zero tree differences and one additional commit. Earlier workers' contributions retained (see WAVE_03_STAGE_B_REPORT.md and WAVE_03_STAGE_A_REPORT.md).
- Main verified unchanged at `6f5c94ca4277f7fa4514e2b262652a14983d4f3b`.
- W06 [PR #23](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/23) adds continuous disk-backed acceptance and registers five phases in the shared runner. Initial test commit f4294da81490d8f64b102a4a52050723d54a7d43; revised candidate `74236ce8064e047a3bcfa8f780b70dda194e7d71`. **Not merged or qualified at time of this report.** The report is a documentation-only descendant of the merged implementation, not a final qualified code SHA.

## Completed CI evidence
| Run / job | SHA | Result |
|---|---|---|
| [46793596156](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793596156) / 143161997723 | 16fc91e | Stage B strict full gate passed, historical evidence documented in Stage B report |
| [46795972078](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46795972078/job/143170041162) | 87081320e3514f3e3993a026d1825ceaef956abd | W04 completed success; full job log inspected |
| [46797032063](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46797032063) | f4294da | Queued at inspection; superseded candidate |
| [46797132272](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46797132272) | 74236ce | Queued at inspection; not a completed result |

W04 CI ran Godot 4.7 stable, import/parse, full previous Wave 01/02 suites (including full Wave 02 seed/restart/replay), Stage A onboarding/assets/audio/narrative checks, dedicated Route Zero, office, intake and all four Stage B integrated phases, expanded terminal memory smoke. Five terminal smoke invocations reported zero failures; Stage B alternative ended zero failures and the harness printed All headless checks completed. Raw job log scan found no SCRIPT ERROR, Parse Error, ERROR or ObjectDB leak messages. Expected transaction failure warnings and checkout runtime deprecation present. The strict runner uses disposable XDG directories and audits against employee_profile.json*. Production profile not used by that CI. No local Godot executable available; new final phases have not been independently executed here.

## Acceptance matrix (30 steps)
P = verified in completed existing tests, not continuous final-profile certification. U = unqualified for the required single-profile scenario. Every group remains U for the final continuous test until PR #23 is green.
| Steps | Existing evidence | Final |
|---|---|---|
| 1–5 | Actual configured startup scene loaded by W04 memory runner; invalid input, all appearance previews, optional pronouns, saved identity and Route Zero arrival | U |
| 6–10 | Stage B real route, collision, anomalies, explicit timetable/reflection acknowledgement, Nessa, office | U |
| 11–14 | Stage B real office interactions, gated observed evidence, assessment retry/skip | U |
| 15–17 | Stage B decline and resume via service; W04 tests terminal resume independently. Unified test uses ResumeOnboarding | U |
| 18–20 | Stage B actual join, 150 stipend/dorm, five introductions, orientation save failure/recovery, boot | U |
| 21–22 | W04 completed fixture dashboard and office visit, Stage B completed revisit; W06 candidate uses actual terminal button after orientation | U |
| 23–25 | Wave 02 actual terminal/dorm/browser/Stories on separate disk profile; $60 balance, five distinct items, two rules, three purchases and single hidden discovery | U |
| 26–29 | Existing separate Stage B and Wave 02 restart/replay checks. W06 candidate uses same profile across seed/resume/check and records item IDs | U |
| 30 | W04 memory legacy bypass and voluntary opt-in. W06 candidate adds separate disk-backed legacy fixture | U |

Alternative paths, zero evidence, write failures, employed incomplete orientation and checkpoints passed existing isolated suites. Candidate final test adds identity staging obstruction, deferred identity and actual terminal resume; uses Stage B real scene handlers and Wave 02 real gameplay helpers. No injected Story evidence or direct checkpoint completion during the primary opening; completed retry checks deliberately exercise service APIs. Startup is loaded from the configured main-scene setting by the headless SceneTree runner, not a physical OS launch. Button signals, selectors, dialogue handlers, controller movements and browser handlers are programmatic; not physical input. No rendered or audible claims.

## Candidate execution and limitations
PR #23 adds `tests/integration/wave03_final_test.gd`, registered by `tests/run_headless.sh`. Five phases: seed, resume (independent employed orientation recovery then full career), check (independent completed startup and replay), alternative, legacy. Seed/resume/check share a fresh directory; alternatives and legacy get separate dirs. Existing strict checks retained. The fixture intentionally reuses/adapts earlier tested helpers in a separate test script to avoid changing production interfaces. Duplicate test helper maintenance, control-handler coupling, timing assumptions, and physical input coverage remain technical debt. Initial candidate corrected for creation-specific scale; revised test remains unexecuted at report time. No assertion or compile success is inferred. Require successful actual CI logs for all phases, no engine errors/leaks, isolation audit and exact head, then merge PR #23 preserving attribution and update this report with final tested and integrated SHAs.

## Desktop and release readiness
See [manual qualification checklist](WAVE_03_MANUAL_QUALIFICATION.md). The current integration branch is suitable for an engineering playtest attempt in Godot, not a qualified playable desktop export. Rendered appearance, captions/accessibility, physical input, audio mixing/listening, device compatibility and packaged build all unverified. No export presets or signing changes made because target/platform requirements and matching templates have not been verified. Prior technical debt and provisional lore remain.

**FAIL — do not authorize Wave 04 or merge into main.**
