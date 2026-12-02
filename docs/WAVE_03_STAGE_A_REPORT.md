# Wave 03 Stage A — Integration, Build & QA gate (Worker 06)

**PASS — Stage B engineering readiness approved.** Actual completed shared CI is green with all mandatory foundation suites and all Wave 01/02 regressions, including the full 30-step employee-life acceptance seed/restart/replay. This is not opening scene, artistic, physical-input, export or production release approval. All story and visual branding remain provisional. Date 2026-12-02.

## Branch and attribution
Repository botsie02-lgtm/gh0st-st0ries, integration/wave-03. Exact approved base 71caf17aff0430395ed9e773fd49171d5df9e9c1.
| Worker | Submission | Original commit |
| --- | --- | --- |
| W01 onboarding state | [PR #15](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/15) | e9ac932f9882ef4961b97f8d24b4d820ce4f4278 |
| W13 audio foundation | [PR #16](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/16) | e8cf874923bb95ad012e87ddf394c81b8faaff1c |
| W11 opening narrative | [PR #17](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/17) | 8efd694670be9f6b5b75044af00775ace55e297e |
| W12 pixel-art foundation | [PR #18](https://github.com/botsie02-lgtm/gh0st-st0ries/pull/18) | c5ad811d569e645a02c03c1910b80c40522e9378 |

All four heads were direct children of the approved base, PR base and branch heads matched. Verified complete Git trees; 49 disjoint additions, no overlapping paths/deletions. Five-parent integration commit 950c20d268661bc2b8fecb6f307f9d4b34e709da retains original ancestry and attribution. W06 registration/reconciliation commit 6b1071f39d9c1bfb7878df8a995dbfbb996dd0cf, final qualified implementation [4d692b8b69920cb2f64d2f534d9fcfe6d78d3b1a](https://github.com/botsie02-lgtm/gh0st-st0ries/commit/4d692b8b69920cb2f64d2f534d9fcfe6d78d3b1a). This report is a documentation-only descendant; use current approved integration/wave-03 head after report commit.
No opening scenes implemented; no changes to main, integration/wave-01 or integration/wave-02, no worker branch rewrites. Previous integration branches at a80055d33c6a4aa540e3a064b0243248cab43ac1 (Wave 01), d5c9b7aa9dd712d7e53fdf12f61b09c952a45435 (Wave 02); main 6f5c94ca4277f7fa4514e2b262652a14983d4f3b.

## Actual execution evidence
| Run | SHA | Result |
| --- | --- | --- |
| [46786219086](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46786219086) | 6b1071f | CI success, all assertions pass, but audio shutdown emitted two ObjectDB leaked-instance warnings; not accepted as final gate |
| [46786417237](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46786417237) | 4d692b8b69920cb2f64d2f534d9fcfe6d78d3b1a | **Completed success, full strict regression and Stage A gate** |

[Job 143137426141](https://github.com/botsie02-lgtm/gh0st-st0ries/actions/runs/46786417237/job/143137426141) logs inspected: Ubuntu 24.04, Godot 4.7 stable, godot.zip checksum OK; 46 scripts compiled, zero failures. Persistence 3, transactions 3, company 3, economy 3, Wave 02 Stage B 3, housing 3, browser 3, Stage C 3, balance limit 2 phases zero failures. Story runtime PASS, VN/top-down zero failures, terminal smoke, Wave 01 integration seed/check, full Wave 02 acceptance seed and restart/replay each zero failures. Onboarding memory/seed/check 0 failures, pixel assets 31/0 failures, audio technical checks 0 failures, opening service contract all 16 observation subsets 0 failures, opening graph 98 nodes/87 unique choices/8 reachable exits, 31 mapped textures/6 cues PASS. All headless checks completed, production profile filename audit passed. Deliberate staging-failure and invalid/unsupported-save/backup recovery warnings expected; no ObjectDB leak warning or unexpected engine errors on strict rerun. Checkout action deprecation warning is infrastructure maintenance, not gameplay failure.

## Integration changes
- Added integration/wave-03 to existing push and pull_request triggers, retaining pinned engine/version checksum, isolated XDG profiles, all prior phases and log/exit/timeout checks.
- Consolidated every new dedicated runner phase into tests/run_headless.sh: onboarding memory, disk seed and separate process check; imported pixel asset validation; native audio suite. Original standalone runners retained; shared import avoids redundant engine imports. New opening-contract Godot runtime and Python editorial graph checks. Production filename audit covers all phases.
- First completed audio test had shutdown leak warning despite passing assertions. Added explicit post-reentry stop/clear assertion and short mixer-release processing intervals before free/quit in audio_test.gd, verbose audio logging and ObjectDB-leak failure detection in shared and audio standalone harness. Strict rerun verified no leak warning. This establishes the observed cleanup under headless test conditions, not audio driver or device lifetime certification. No production audio or onboarding service code changed.
- ASSET_CUE_MANIFEST.json was a request list without delivered resource keys. Added art[].asset_ids mapping to actual pixel manifest plus explicit optional fallback descriptions. Added cues[].audio_caption from bank metadata, distinct from authored scene staging captions, and corrected fade instructions to actual explicit stop/hard cuts. Updated OPENING_HANDOFF.md to match actual service semantics and resource mapping; no story rewrite or final mythology decisions.

## Acceptance matrix
| Requirement | Evidence | Result |
| --- | --- | --- |
| Valid/invalid identities, optional pronouns, appearance IDs | W01 memory validation; runtime opening fixture exercises all three presets and four pronoun values | PASS |
| Checkpoints, defer/resume, observed-only evidence | W01 memory and disk seed/check, all 16 observation subsets via actual service and narrative conditions | PASS |
| Legacy bypass and explicit voluntary opt-in | W01 progressed profile variants, disk legacy load/no write, opt-in retains ID/money/company/inventory/discoveries/history | PASS |
| Save rollback, employment/orientation retries | Disk staging fault after successful join, unchanged snapshot/history/signal/bytes, reload and checkpoint retry, no second stipend | PASS |
| Narrative IDs/targets/reachability | Python graph validation, 98 nodes/87 choices, 8 exits reachable including explicit error-entry roots | PASS |
| Withdrawal, decline, re-entry, zero/all observations | Acknowledgement-state traversal yields all 16 subsets at contact now/later; intake filters exact saved evidence; employed orientation skips offer; all five coworker orientation lines | PASS |
| Accessible equivalents and no unauthorized rewards | Authored inspection copy, captions and alternatives reviewed; no unapproved observation/action/reward identifiers; runtime contract verifies no money, inventory or rules before voluntary join | PASS |
| Art import/load, sizes, transparency, frames and atlas | Godot imported 31 actual SVG textures; native image pixel/alpha/dimensions, frame regions and per-facing uniqueness, portrait dimensions, atlas bounds and all expected IDs | PASS |
| Resource path/cue manifest compatibility | All 31 delivered asset paths and six bank cue IDs covered by resolved request mappings; explicit optional fallbacks | PASS |
| Native audio creation, determinism, PCM and loop metadata | Six native AudioStreamWAV resources, 22050 Hz mono signed 16-bit, repeat bytes, peak <=0.32 full scale bound, duration/loop bounds and seam checks, anomaly literal silent tail | PASS |
| Gain/mute, transitions, missing cues, captions, cleanup | Actual component playback requests and live gains, independent groups, mute/caption independence, unknown/missing resource, wrong channel, stop/exit/re-entry, strict leak detection | PASS |
| Previous regression and production isolation | Completed full shared harness including real Wave 02 Story acquisition and disk replay | PASS |

## Final onboarding API / routing (W01 contract)
Preload res://systems/onboarding/onboarding_service.gd, instantiate with existing GameState. Synchronous main-thread service; no scene loading or company mutation. get_status() returns detached ok/error/revision/phase/deferred/legacy/identity/observations. Mutations return {ok,error,revision}; only navigate on ok. Read projections and identical retries do not write or append events.
- save_identity(name, pronoun_id="unspecified", appearance_id="PLAYER-01"): trim fictional alias, 1–40 code points, reject control chars; approved pronouns she/her, he/him, they/them, unspecified (empty maps unspecified). Stable IDs PLAYER-01, PLAYER-02, PLAYER-03. Atomically writes employee.name and onboarding identity; other state retained.
- complete_step("route_zero", observations={}) stores only true acknowledged reflection/ticket/seat/timetable; false/omitted unobserved, other keys/types rejected. Completed step replay must match canonical observation map. complete_step("intake") with empty map, then voluntary company join, complete_step("orientation") with empty map and authoritative employment. Onboarding never awards items, rules or stipend.
- defer()/resume() persist deferred flag, retain phase. opt_in() explicit voluntary legacy start only; progressed legacy profiles route straight to terminal without writes. Malformed/mismatched namespace fails closed. No post-creation identity edit or mid-encounter save.
- next_scene_path() pure projection, does not load or check scene. identity -> res://ui/character_creation/character_creation.tscn; route_zero -> res://scenes/route_zero/route_zero.tscn; intake/orientation -> res://scenes/office/starter_office.tscn; deferred/legacy/complete/invalid -> res://scenes/boot/boot.tscn. Office dispatches to res://scenes/onboarding/intake.tscn. Boot remains direct return, no startup redirect yet.
- Use Services.create(GameState).company or existing CompanyService for join_company(), inspect is_employed_by(); join may succeed before orientation save failure. Retry checkpoint, do not pay again. Read persisted phase/employment on entry. Core save_failed/stale_revision and domain errors propagate, display retryable copy and keep committed phase. See ONBOARDING_STATE.md.

## Approved art paths and conventions
Authoritative res://assets/pixel/manifest.json, all source paths under res://assets/pixel/. SVG fallback approved; no PNG conversion required. Texture2D at scale 1.0, nearest-neighbor, no mipmaps, integer scaling.
- characters/player-01.svg, player-02.svg, player-03.svg -> PLAYER-01/02/03. characters/{nessa,ivo,tamsin,anik,leda}.svg -> NESSA/IVO/TAMSIN/ANIK/LEDA. All sheets 48x96, 3 columns x 4 rows, frame 16x24, down/left/right/up, step A/idle/step B, walk 0,1,2,1 at 7 fps; foot anchor (8,23). Per-facing frame uniqueness tested, not all mirrored directions globally unique.
- portraits/{nessa,ivo,tamsin,anik,leda}.svg -> PORTRAIT-*; 96x96.
- environment/street_tiles.svg (STREET-TILES, 96x32), office_tiles.svg (OFFICE-TILES, 64x32); tile region 16x16, atlas coordinates region origin/16. Other assets: BUS-SHELTER (bus_shelter.svg 64x48), BUS-TIMETABLE / BUS-TIMETABLE-ANOMALY (timetable.svg / timetable_anomaly.svg 32x32), BUS-ORDINARY / BUS-ANOMALOUS (bus_ordinary.svg / bus_anomalous.svg 128x48), BUS-REFLECTION (bus_reflection.svg 128x16), TICKET-TRAY / SEAT-BAG (ticket_tray.svg / seat_bag.svg 32x32), OFFICE-DOOR (office_door.svg 16x32), OFFICE-DESK (office_desk.svg 32x32), OFFICE-CHAIR (office_chair.svg 16x24), OFFICE-CABINET (office_cabinet.svg 16x32), OFFICE-PRINTER/HERBS/MUG/FORM (office_printer.svg / office_herbs.svg / office_mug.svg / office_form.svg 16x16). Use manifest rect and anchor metadata.
- Optional separate passenger sprite, driver close-up, training cards, standalone shopping bag and several detailed office objects not supplied; approved equivalents and fallback directions in narrative asset manifest. No fabricated resource paths. Scene geometry, movement, collisions and scene display remain W05/W07 work. No final branding selection.

## Audio component usage
Instantiate res://systems/audio/cue_player.tscn as a child of each owning scene, call after ready; no autoload/global bus edits. Source bank res://assets/audio/cue_bank.gd, Bank.build(id) returns native AudioStreamWAV, Bank.metadata(id) returns caption/group/loop/duration.
| Cue | Group | Length |
| --- | --- | --- |
| street_ambience | ambient | 8s loop |
| bus_arrival | sfx | 4s |
| bus_anomaly | sfx | 3s |
| office_ambience | ambient | 6s loop |
| ui_confirm | sfx | 0.18s |
| opening_theme | music | 12s optional one-shot |

play_cue(id)->bool, transition_to(ambient_id="", music_id="")->bool stops previous channels; stop_group(group), stop_all(), get_stream(id), active_cue(group), set_master_volume(linear), set_group_volume(group, linear), set_muted(bool), effective_volume(group). Listen to cue_requested(id, caption) for nonempty captions even muted/missing; cue_unavailable(id) and false never block progression. Keep authored visual captions distinct; no audio-only evidence. Stop ordinary bed/music at threshold, request anomaly; restore street bed on withdrawal, office bed on entry. Explicit cuts, not fades. Optional music off by default unless requested. ui_confirm only after committed success; show visible status. Default gains provisional, local not persisted; scene exit clears streams and cache. Headless request/PCM tests are not audible listening, mixing or calibrated safety certification.

## Stage B handoff
- W05 Route Zero: res://scenes/route_zero/route_zero.tscn, compose existing exploration controller, use mapped street/bus/prop textures and actual cue IDs. Follow rz.* script; inspect and acknowledge only selected evidence, sparse true map, no items/rules/money. Early leave defers route, contact now completes route; later/decline completes route then defers intake. If second save fails, retry defer from intake or continue office, not route reset.
- W07 Office: res://scenes/office/starter_office.tscn, warm office atlas/props and five coworker sheets/portraits. Six labelled inspectables, text fallback for unavailable optional art, ordinary exit. Intake action opens res://scenes/onboarding/intake.tscn; defer incomplete phase, completed post-visit returns boot without onboarding offer. No duplicate company or inventory services.
- W03 Intake: use saved observations only for in.account conditional choices; permit zero evidence, uncertainty, privacy, skipping and retrying all exercises. Complete intake before offer, decline defers orientation, accept only via company service. If already employed on orientation entry go to or.welcome, not another offer. Five coworker introductions, complete orientation checkpoint then return boot; handle join/checkpoint failure separately.
- W04 startup and character creation are Stage C, not Stage B. Preserve boot as terminal return and existing Wave 02 tests. All scene teams read ONBOARDING_STATE.md, PIXEL_ART_GUIDE.md, AUDIO_GUIDE.md, OPENING_HANDOFF.md and opening JSONs. Editorial IDs are not a runtime schema or executable actions. No final lore decision or new Story rewards.

## Limitations and decision
No actual opening scene execution, physical input, rendered asset/animation review, audible listening/mixing, device/safe-area/rotation/export certification or 10–15 minute playtime measurement. Accessibility equivalents are authored and contract-checked, not yet rendered or tested with users. Generated PCM repeatable in tested engine, cross-platform bit identity not guaranteed. Optional art uses explicit fallback; no final brand. Existing local single-process backup/transaction and Story limitations remain, no new save schema or mid-scene resume. All lore provisional, neutral Local Contractor remains runtime identity.

**PASS — W05/W07/W03 may begin parallel Stage B opening scene engineering from the final approved integration/wave-03 report head. Stage C startup/terminal and production release remain gated.**
