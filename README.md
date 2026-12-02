# Gh0st St0ries

A persistent pixel-art supernatural career game where ordinary people who can perceive hidden Ghost Stories are recruited into a worldwide industry built around researching, surviving, containing, exploiting, destroying, and sometimes living alongside them.

> **Project status:** pre-production / Wave 03 Stage C implementation integrated. Worker 04 baseline headless CI passed; the continuous Wave 03 acceptance gate is NOT qualified. Manual/device/export QA and release approval remain outstanding.

## Wave 03 opening (engineering playtest only)

On `integration/wave-03`, the configured main scene routes fresh profiles to character creation, Route Zero, office, intake and voluntary employment/orientation, then the existing terminal. Deferred and progressed profiles route according to saved checkpoint. Use a disposable profile; see [Wave 03 final report](docs/WAVE_03_FINAL_REPORT.md) and [manual qualification](docs/WAVE_03_MANUAL_QUALIFICATION.md). The continuous acceptance candidate is under PR #23; this is not a release or exported build claim.

## Existing playable prototype (Wave 02)

On `integration/wave-02`, open the project in Godot 4.7.x and run the main scene. Use a disposable profile for testing. The employee terminal connects employment, personal inventory, housing, offline fictional websites and two existing Story formats through shared persistent state.

1. Start unemployed with zero game dollars. Open the public internet directory; staff purchases require employment.
2. Review and accept Local Contractor employment for trainee status, one-time $150 stipend and dorm entitlement.
3. Open the internet from the dashboard and buy the flashlight ($25) and Yesterday's Radio ($45).
4. Return to the terminal, open the dorm, select the owned radio, face an empty tile and place it. Approach and interact with it to hear the fictional forecast and address.
5. Use Assignments to deploy GS-TEST-001. Move with WASD/arrows or touch controls and interact with E/Enter/Space or Interact. Recover the brass key in Bay 03.
6. Deploy GS-TEST-002, investigate the line, choose the key-dependent cabinet route, file the report and return.
7. Revisit the address learned from the radio. Both Story evidence requirements must be met; purchase the Odd Coin ($20). Final balance is $60.
8. Verify Inventory, Archive, Personnel and dorm placement, close and relaunch. The same employee, item instances, discoveries, balance and placement persist.

All currency, companies, addresses and lore are fictional and provisional. No real internet navigation or payments. The visuals are intentionally primitive. See the [Testing Guide](docs/TESTING_GUIDE.md) and [Wave 02 final report](docs/WAVE_02_FINAL_REPORT.md). Headless acceptance is not physical-input, graphical, device or export certification.

## Engine

- Godot 4.7.x
- GDScript
- Pixel-first 2D presentation
- Mobile is a primary target, desktop is the easiest development target

## Architectural rules

- The **player account** and **employee character** will ultimately be separate concepts.
- Persistent state belongs to the world/employee layer, not individual Story scenes.
- Stories may use different gameplay grammars: top-down, visual novel, point-and-click, terminal, arcade, and future modules.
- Gameplay modules communicate through shared state and common Story actions rather than owning progression themselves.
- Definitions and instances are separate. An item type is not the same thing as a specific item with a history.
- Rare content should primarily be rare because it is difficult to discover or understand, not because of microscopic random drop rates.
- Failure should create history whenever possible rather than only deleting progress.

## Repository layout

- `core/` persistent game-wide state and routing
- `systems/` reusable world systems such as Stories, items, companies, discoveries, housing
- `gameplay/` swappable gameplay modules
- `scenes/` normal-world / shell scenes
- `docs/` design and technical decisions

## Placeholder warning

Names, lore text, companies, item descriptions, classifications, UI wording, and visual style in the prototype are **not automatically canon**. Prototype content exists to prove systems first.

## Near-term milestones

### 0.0.1 — Shared state loop
Employee terminal → top-down Story → item/rule discovery → terminal persistence.

### 0.0.2 — Second gameplay grammar
Add a visual-novel prototype using the same employee inventory, discoveries, history, and Story outcome system.

### 0.0.3 — Story data layer
Move prototype Story metadata and actions out of scene-specific scripts into reusable data-driven definitions.

### 0.0.4 — Starter life slice
Placeholder starter company, employee dorm, messages, first NPC coworker, one anomalous household object.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](docs/TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](docs/INTEGRATION_REPORT.md) for verification status.
