# Wave 03 Stage B — Integration, Build & QA gate (Worker 06)

**FAIL — Stage C readiness not yet qualified.** All three submissions integrated, previous regressions passed on first combined dedicated-suite run, but that run failed the strict engine log audit during Route Zero. Corrective changes are committed; the corrected candidate run was queued at inspection. Do not begin Stage C on this report. Date 2026-12-02.

## Branch and attribution
Approved Stage A base e76a44289bed835df544c8158ba909d12e4f97fe on integration/wave-03.
| Worker | PR | Original commits / head |
| --- | --- | --- |
| W07 Starter office | [#19](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/19) | 69a61b76dd227576e65bb146da2ed05e06032925, 652682e5e06edddb6168c4af5d047c2c52684e3d |
| W05 Route Zero | [#20](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/20) | 333952c5f3e086490a15015c0f0b60383fc2a220 |
| W03 Intake and orientation | [#21](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/21) | 608160ebb5f986053b334b942c37ce6f0898d6dc |

Verified complete trees, exact approved ancestry (W07 two commits, W05/W03 one each); 23 disjoint additions and no deletions. Four-parent merge c311e77778383af12f257383b8f5872d7f867f90 preserves all original commits. W06 integration interfaces, harness and genuine scene acceptance fixture a17a4d9c11811901683b0a8b197a75949ef9b49f. Candidate correction 16fc91ef237466acb0ddd43411c60211dd8cbfcb. This report is a documentation-only descendant; no final approved Stage B SHA yet. Main and prior integrations verified unchanged (main 6f5c94ca4277f7fa4514e2b262652a14983d4f3b, wave-01 a80055d33c6a4aa540e3a064b0243248cab43ac1, wave-02 d5c9b7aa9dd712d7e53fdf12f61b09c952a45435). No startup or character creation work.

## Actual CI evidence
| Run | SHA | Actual result |
| --- | --- | --- |
| [46786713422](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46786713422) | e76a442 | Completed success on exact Stage A base, job 143138453786 |
| [46788598740](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46788598740) | 652682e | Completed W07 baseline success, job 143144918408 |
| [46788670546](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46788670546) | 333952c | Completed W05 baseline success, job 143145166013 |
| [46788774959](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46788774959) | 608160e | Completed W03 baseline success, job 143145531004 |
| [46793070922](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793070922) | c311e77 | Completed success, merged baseline only |
| [46793381036](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793381036) | a17a4d9 | **Completed failure** of strict log audit, job [143161253129](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793381036/job/143161253129) |
| [46793596156](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46793596156) | 16fc91ef237466acb0ddd43411c60211dd8cbfcb | Queued at inspection, job 143161997723; not a pass |

Inspected original worker and Stage A completed logs. Worker baseline runs compiled scripts and ran previous tests only; not the dedicated Stage B suites. First combined registered execution: Godot 4.7 stable checksum OK, 56 scripts compiled zero failures; persistence, transactions, company, economy, Wave02 Stage B/C, housing, browser, max integer, Story runtime, VN, top-down, terminal, Wave01 seed/replay, full Wave02 30-step acceptance and restart/replay all zero failures. Stage A onboarding three phases, pixel 31/0, audio 0, opening service all 16 subsets and editorial graph PASS. New Route Zero suite 16 subsets/0 assertion failures but emitted 14 grab_focus errors (removed buttons not inside tree) and seven ObjectDB leaked instances. Shared harness correctly stopped, before office/intake/integrated phases and final production filename audit. Do not interpret zero assertions or baseline CI as full gate success.

## Integration corrections and architectural review
- Register dedicated Route Zero, office and intake phases in tests/run_headless.sh with fresh isolated XDG directories; shared engine import and strict error/exit/leak checks retained. Standalone scripts remain; corrected Route Zero leak regex and intake production filename check (employee_profile.json*).
- New public Exploration.attach_renderer(renderer: Control)->bool, nearby_target()->Dictionary (detached authoritative proximity result), set_exploration_input_enabled(enabled: bool) with held direction/repeat clearing and UI control enable state. W05/W07 use these instead of private _board, _active_targets, _touch_direction, _last_direction or board type search. Existing movement/collision algorithm unchanged. Opt-in reserve_gui_arrows allows arrows to navigate focused UI, WASD still moves; prior scenes default false. No physical input claims. Office and street local renderers remain passive, sharing authoritative grid/collision; authored scenery/props remain separately placed and manual visual alignment pending. Route input locked on non-exploration dialogue; office choices explicit, no forced transition.
- Route and intake resolve existing /root/GameState for script-preload compatibility. No second autoload or save schema. Stop scene-local audio before route/intake navigation, existing mixer exit cleanup still authoritative.
- First runtime execution exposed stale deferred focus callbacks on rapidly replaced dialogue controls. Corrected Route Zero and intake to defer a scene-owned serial-checked focus method that only targets current controls still in tree. Audio test pacing now allows mixer processing between cue changes and after disposal; verbose diagnostics retained. This is a candidate cleanup fix, NOT a verified resolution of the leaked-instance warning until strict rerun completes. No relaxation of log gate.
- Static editorial review: Route Zero reads original W05 JSON nodes with five player-facing stage paraphrases; office projection preserves authored inspectable/staff copy, adds provisional revisit variants; intake retains all 51 adapted non-branch nodes and 47 choice IDs, exact next/target/observation conditions, or.route handled by authoritative company check. Six copy adaptations (three training prompts, conditional offer terms, Ivo anomalous handling and Tamsin withdrawal guidance) are compatible with provisional narrative. No new Story rewards, forced offer, evidence or final mythology. Scene-local captions distinguish bank audio from authored visual staging. Manual review of visual/audio equivalents, pacing and scene text remains required.

## Acceptance matrix (current evidence, not assumed green)
| Requirement | Evidence / status |
| --- | --- |
| Original ancestry and combined implementation | PASS, 23 disjoint files |
| Existing Wave01/02 and Stage A tests | PASS on a17a4d9 completed run, including full Wave02 seed/restart and max balance; candidate rerun pending |
| Route movement/collision, original assets, bus modes, all 16 subsets, explicit acknowledgement, no cue-only evidence, contact/withdrawal, mute/reduced motion, failed checkpoint and partial failure | Dedicated Route Zero assertions PASS, 16 subsets/0 failures; **FAIL** strict focus and audio cleanup audit; corrections pending CI |
| Office five staff, six inspectables, reachability, preset, intake/orientation entry, deferred departure and completed revisit, no reward | Dedicated suite registered, not reached in failed run; not verified |
| Intake evidence gating, zero observations, three exercises, skip/retry/uncertainty/withdrawal, decline, one stipend, five introductions, recovery and restart | Dedicated suite registered, not reached; not verified |
| Actual Route Zero -> office -> intake -> boot, same GameState, scale restoration | Integrated fixture committed, not reached; not verified |
| Real partial defer failure, failed join/checkpoint rollback, independent-process persistence and one grant | Integrated fixture committed, not reached; not verified |
| No unexpected engine errors or ObjectDB leaks, production isolation | FAIL in initial dedicated run, final audit not reached; corrected rerun pending |

## Integrated acceptance fixture
tests/integration/wave03_stage_b_test.gd uses explicit --test-memory autoload protection and sets that same authoritative GameState to isolated user://wave03_stage_b_profile.json only after checking the test flag. Shared fresh XDG directory for seed/resume/check independent engine processes; separate directory for alternative phase. No navigation callbacks in integrated flow.
- Seed creates approved identity Opening alias/they/them/PLAYER-03 via service; real Route Zero scene, cardinal movement and wall, explicit timetable/reflection acknowledgement, ordinary/anomalous staging, mute/reduced motion and readable captions. Contact now transitions to actual office, all six inspectables and five staff via exploration targets, Anik's actual intake button enters scene. Actual saved details gate dialogue, optional three exercises with retry, decline then boot and explicit service resume. Failed join staging obstruction then retry; one 150 stipend/dorm. Five orientation voices; fail orientation staging, verify saved join, defer and return boot.
- Resume process reads employed incomplete orientation; resume via service, office -> intake, already employed skips offer, five introductions and recap, complete then boot.
- Check process reads complete, exact identity/observations, balance 150, no items or Story rules, one identity/route/intake/orientation/join event; completed retries and employee revisit unchanged snapshot/history/save bytes, no reopened offer.
- Alternative process actual failed early withdrawal and retry, no saved observations; resume and zero-observation encounter; real staging failure rollback, state_changed one-shot obstruction after committed route makes second defer fail; retry only defer then boot, resume office and zero-evidence private/skip-all intake, decline unpaid. Verify no duplicate checkpoint. Programmatic control signals/controller/handlers only, not OS input. No fabricated observation insertion in this scene acceptance. All phases authored but execution not yet qualified.

## Confirmed scene paths and conditional W04 handoff (not authorization)
- res://scenes/route_zero/route_zero.tscn
- res://scenes/office/starter_office.tscn
- res://scenes/onboarding/intake.tscn
- res://scenes/boot/boot.tscn

These files are present, imported and parsed on combined baseline. Real integrated transitions still require completed passing runtime execution. Once Stage B is approved, W04 owns startup and character creation only: add res://scenes/startup/startup.tscn as main scene and res://ui/character_creation/character_creation.tscn. Use Onboarding.new(GameState), get_status()/next_scene_path(); fresh identity saves via service then route; progressed legacy/deferred/complete/invalid goes boot without writing. Explicit legacy opt_in() if voluntary, resume() clears deferral then next_scene_path(), office handles intake/orientation. Completed employee can visit office without reopening offer; keep direct boot standard return for Stories/dorm/browser/opening. Check ResourceLoader.exists and Error; never duplicate stipend or state; preserve Wave02 acceptance, scale restoration and all existing routes. No mid-encounter save or real personal data. Stage C must test real startup, character creation, resume, legacy bypass, complete Wave02 flow, restart and exported resource inclusion separately.

## Remaining limitations
Corrected candidate CI queued, no completed strict Stage B gate and no successful full acceptance URL yet. Manual rendered visuals, physical keyboard/touch, accessibility presentation, audio listening/mixing, mobile safe areas/rotation, export and playtime unverified. Office idle frames, optional fallback scenery, static geometry, local mute/reduced motion, no persistent global settings; Stage A local save and Story technical debt remains. All lore provisional. No main merge, Stage C implementation or release authorization.

**FAIL — Stage C remains blocked pending completed green dedicated and integrated CI, including clean engine logs and production isolation.**
