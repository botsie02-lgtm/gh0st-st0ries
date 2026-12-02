# Opening narrative implementation contract — Wave 03
**Worker 11 / working prototype, not final canon.** Base 71caf17aff0430395ed9e773fd49171d5df9e9c1. Read [Wave 03 plan](../WAVE_03_PLAN.md) and [script](../../content/narrative_drafts/opening/OPENING_SCRIPT.json). The plan and Worker 01's eventual approved service take precedence over editorial instructions. Stage A reconciled with docs/ONBOARDING_STATE.md; the service owns checkpoint state and all errors. The JSON is editorial, not executable.

## State boundaries
Plan phases: identity -> route_zero -> intake -> orientation -> complete; deferred boolean orthogonal. W04 owns identity: fictional alias 1–40 trimmed chars, optional approved pronouns, PLAYER-01/02/03; no legal identity, no assumed gender/name/backstory. Use existing service get_status(), save_identity(name, pronoun_id, appearance_id), complete_step(step, observations={}), defer(), resume(), next_scene_path() or documented equivalent. No state mutation from editorial content. Legacy progressed profiles go straight to terminal, opt-in only if supported. Boot always stays normal return.

| Exit | Checkpoint behavior |
|---|---|
| Early leave during street or before Route Zero completion | defer route_zero; boot only after success. Uncommitted observations are not saved; restart encounter on resume. |
| Contact now | complete_step(route_zero, observed map), then office at intake phase. |
| Contact later / decline | complete same route checkpoint then defer intake. No compulsory future contact. Resume via explicit terminal action. If second transaction fails, saved phase is intake; offer retry defer or continue office, never rerun route completion. |
| Office leave / intake quit | defer intake (or orientation if already advanced), resume at office. No mid-interview flags; repeat interview on intake resume. |
| Intake finish / skip | complete_step(intake), no additional observation map, then offer at orientation phase. Do not require a score, contact consent flag or observation. |
| Decline offer | defer orientation, boot. Resume at office then offer. No money or entitlement. |
| Accept | existing company service only. Query authoritative employment first. Success -> all five introductions; failure -> error and retry. No second stipend if employment already saved. |
| Orientation finish | complete_step(orientation), requires existing employment; boot. Save failure -> retry or defer with employment intact. |
| Complete / post-visit | ordinary terminal, no automatic restart; no automatic join or replay reward. |

On any failure, display truthful copy "That step could not be saved. Your last saved checkpoint is unchanged. Retry or stay here." For two-step operations say which step succeeded, e.g. "Your encounter is saved. Returning to the terminal could not be saved. Retry or continue to the office." If defer itself fails, stay in current scene (no false promise of resume). Phase routing only after successful authoritative result; defer retry uses current persisted phase. User-facing navigation exit IDs in JSON are editorial, not function names. Global leave control before route checkpoint: defer, after route checkpoint use current saved phase; orientation interrupted after join resumes at or.welcome, not another offer. W03 intake scene entry must re-read phase/employment. Complete state must not open an onboarding offer from office. Explicit resume should clear deferred via service before routing. Save/retry UI labels are stable editorial ids error.save, error.retry, error.stay; route partial error route.defer.error, route.defer.retry, route.defer.continue. No separate history events for individual lines.

## Observation contract (W01/W05/W03)
Exactly four lowercase boolean keys; record true only after the player deliberately inspects and acknowledges matching text/accessible equivalent, not on node enter before display. Local map initially empty. Absent or false is unobserved; prefer sparse true entries in the complete_step payload unless W01 requires explicit false. Repeated inspection remains true. No new persistent IDs, no observations from ambient cues or Nessa's statements. On failed checkpoint keep pending local map for retry. On actual defer before checkpoint discard it. Once route checkpoint succeeds use persisted values from get_status() for later conditional choices, never recompute based on inventory or assumptions. If a player sees only the generic bus departure, do not grant reflection.
| ID | Earned at | Intake node |
|---|---|---|
| reflection | rz.reflection | in.reflection |
| ticket | rz.ticket | in.ticket |
| seat | rz.seat | in.seat |
| timetable | rz.timetable | in.timetable |

Show detail choices only when corresponding key true. Always offer uncertainty, privacy, continue or withdrawal; zero observations valid. Intake dialogue may repeat but must never unlock a new observation. Practice drawings/box/log are not observations, discoveries, rule IDs or actual field evidence. No ITEM-TEST-KEY, ITEM-TEST-CALL-REGISTER, RULE-01, RULE-02, any case reward, money or new item before join. Existing GS-TEST-001 and GS-TEST-002 untouched. On join alone, existing company service awards one-time 150 game dollars and RES-STARTER-DORM to eligible new employee. Legacy balance and prior state remain untouched by onboarding.

## Accessibility and staging
No timed choices, flicker, jump-scare peak, camera-dependent evidence or audio-only information. Inspection target focus labels and text in manifest are equally available with keyboard/touch, reduced motion, muted audio and without portraits. Use static side-by-side bus and reflection positions with written comparison when reduced motion is active; the inspection itself still must be chosen. On inspection acknowledgement set same observation regardless of mode. Subtitle driver and all coworkers; stage captions include non-speech sounds, label speaker and never rely on colour. Do not force the player to read a tiny texture. Text advance is user controlled; no auto-dismiss essential copy. All choices have readable focus order, visible back/exit, no need to enter the bus. Scene asset placement must preserve ordinary pavement/exit. Missing audio may be silent and captions remain available. Optional motif must not signal a required clue. Keep normal interface stable. No real location, real-world navigation or personal data.

## Stage A resource reconciliation (Worker 06)
Use ASSET_CUE_MANIFEST.json art[].asset_ids to look up actual asset entries in res://assets/pixel/manifest.json. Optional missing art has explicit fallback text; no asset is implied by the request name. The audio bank is res://assets/audio/cue_bank.gd; cue metadata captions describe generated sound, while script captions describe depicted scene actions. Use explicit stop/transition cuts (no fade API), and keep visual/text equivalents even if audio is muted or missing. ui_confirm is requested only after a confirmed transaction. The generic exit actions are editorial instructions, not scene paths; errors remain at the saved phase. or.join_error and or.save_error are explicit failure entries. Route defer partial failure uses the handoff's retry/continue controls rather than replaying the completed route.

## W06 narrative acceptance checklist (specified, not executed)
1. Fresh alias -> route; no observations before inspection; zero-observation contact path leads to intake with no four detail options. All alternatives still allow offer.
2. Inspect only reflection and timetable (including static accessible equivalent); acknowledge each twice; checkpoint saves exactly those true. Restart; intake offers only those two. Repeat for ticket-only and seat-only; all four path valid.
3. Early leave before route completion -> boot then explicit resume route; unsaved evidence not silently awarded. Later/decline contact -> saved intake deferred, explicit resume office; no item contact card or stalking.
4. Walk office, read all six objects, speak all five coworkers, leave and revisit. No money/inventory/Story rule changes.
5. Interview privacy/uncertainty; skip all, individual skip, retry, alternative answer; no fail gate. Defer during exercise resumes intake. 
6. Decline employment -> boot unemployed with no grant; resume office/offer, accept once -> trainee, 150 on fresh zero profile, dorm access. Simulate failure on join and on later orientation checkpoint; check retry and restart preserve exactly one grant.
7. All five orientation voices appear; recap repeats without effects; pause after join then resume orientation without offer. Completion -> boot; direct boot/Story return remains terminal. Post-onboarding office visit has normal copy, no offer. 
8. Legacy progressed profile bypasses opening and retains prior state. Existing tests and Wave 02 flows unchanged.
9. Muted, reduced motion and missing optional audio: inspect each clue with equivalent readable text. No forced board, timer, punishment or hidden test. Manual reading-time target 10–15 min normal path, excluding optional repeat. Measure in scene; not yet playtested.

## Creative decisions
Keep original shopping-bag duplicate, blank ticket, delayed reflection and strange timetable; don't permit irreversible boarding, even if player approaches. Replace draft lighting exercise with a plainly labelled training box so no existing Story rule is leaked or conferred. Keep Nessa supportive but not omniscient, staff pragmatic, no definitive term for perception. No hidden future solutions. Future case pitches and social anomaly remain separate. Actual asset production, runtime wiring, CI and manual playtest are other workers' gates.
