# Intake and orientation — W03 Stage B

Entry: res://scenes/onboarding/intake.tscn. Office opens it only after the saved route_zero checkpoint; explicit resume must clear deferred before entry. Scene reads authoritative onboarding phase on entry. Intake starts in.start, orientation starts at or.offer if unemployed or or.welcome if employed; deferred/complete/invalid entries expose a read-only terminal exit. Boot remains res://scenes/boot/boot.tscn. No office, terminal, existing VN Story, shared services or project changes.

## Runtime and authored data

intake.flow.gd is a RefCounted presentation adapter for the real Onboarding and Company services. intake.gd renders scrollable speaker-labelled dialogue, explicit continue and choice buttons, keyboard focus and touch controls, visible exit, mute and captions. No timed decisions. The data under content/onboarding is a normalized GDScript constant (not a direct execution of the editorial JSON); all 51 non-branch W03 nodes and 47 choice IDs retained. or.route is an authoritative branch in the flow. Data validates node/choice structure, allowed observation IDs and targets. No editorial exit is a scene path.

Adaptations: clear training-only descriptions repeat on choice screens; original simple clock diagram accompanies its text equivalent. Expanded offer specifies provisional Local Contractor, TRAINEE, clearance 1, conditional one-time 150 allowance, dorm, risks and voluntary withdrawal. Ivo explicitly introduces anomalous objects; Tamsin explicitly explains withdrawal. Other authored lines and routing retained. Worker 12 portraits and office desk, form and mug are used at nearest filtering, with no asset modifications. Worker 13 scene-local cue player supplies office_ambience and ui_confirm only on successful service operations. Captions are always visible, even muted. No score, hidden eligibility checks, simulated evidence or extra item grants.

## State boundaries

Only actual saved observations from get_status() gate the four specific choices, including when selecting; absent/false is unobserved. Account can be uncertain, private, continued or deferred; exercises are optional, can retry or skip, and only provide authored feedback. No writes occur during dialogue or practice. Intake completion is a separate transaction before an offer. Accept calls Company.join_company() only if not already employed, then confirms employment. Decline/later defers orientation and returns without join. Orientation checkpoint invokes Onboarding.complete_step("orientation") only. No direct state patch/currency/entitlement or Story reward.

On intake failure stay at as.done; on join failure or.join_error -> status check -> offer if still unemployed, otherwise orientation; on orientation failure or.save_error -> retry checkpoint or defer. Failed defer stays; successful defer retains phase and returns boot. A successful join survives later checkpoint or defer failure. Re-entry reads employment and never presents another offer for existing starter employment. On successful orientation or defer, request boot transition; failed scene load retains committed state and displays retry. Repeated report actions cannot create duplicate stipend. No mid-dialogue save; replay introductions is read-only. Direct invalid phase entry cannot advance or defer unrelated phases.

## Verification and handoff

From repo root, use Godot 4.7.x and disposable XDG directories:

    bash tests/intake/run_intake_tests.sh

The suite uses all 16 observation subsets, actual detached services, optional exercise paths including nonpreferred answers, decline, join, all five introductions, recap, completed re-entry, disk staging faults for intake/join/orientation/defer, restart and orientation retry, invalid entry and actual scene smoke with test-memory autoload. Worker 06 should register the test phase in shared harness at Stage B. Existing shared CI compiles scene/test scripts but does not execute this new suite until registered. Local engine execution is not available to W03; check PR CI and run the dedicated suite before acceptance. Manual desktop/mobile layout, audio listening, office handoff and full startup/restart acceptance remain integration gates. The scene uses text for procedure/withdrawal tabletop props, not a simulated field interaction or new artwork requirement.
