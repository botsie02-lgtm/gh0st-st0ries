# Gh0st St0ries

A persistent pixel-art supernatural career game where ordinary people who can perceive hidden Ghost Stories are recruited into a worldwide industry built around researching, surviving, containing, exploiting, destroying, and sometimes living alongside them.

> **Project status:** pre-production / foundation prototype.

## Current prototype goal

The first milestone proves one thing: different gameplay scenes can alter the same persistent employee/world state.

Current flow:

1. Boot into the employee terminal and open Assignments.
2. Deploy GS-TEST-001. Move with WASD/arrows or touch controls; interact with E/Enter/Space or Interact.
3. Enter Bay 03, recover the key and rule, and return.
4. Deploy GS-TEST-002 — The Unanswered Call. Investigate the line and use the recovered key.
5. File the report and return. Verify Inventory, Archive and Personnel, then restart and replay.

See [Testing Guide](docs/TESTING_GUIDE.md) and [Integration Report](docs/INTEGRATION_REPORT.md).

The visuals are intentionally primitive. We are validating architecture before art production.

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
