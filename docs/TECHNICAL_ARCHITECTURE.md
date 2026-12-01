# Technical Architecture — Foundation

## Objective

Build a reusable 2D world engine where multiple gameplay grammars can modify the same persistent employee, item, company, Story, residence, and world state.

The content pipeline must eventually allow new Stories to be authored mostly as data and scene content rather than bespoke application code.

## Current foundation

### `GameState` autoload

`core/game_state.gd` is the first persistent-state boundary. It currently tracks:

- employee record
- inventory
- discoveries
- career / world event history

Wave 01 adds versioned local JSON persistence; backend work remains deferred.

### Scene boundaries

Normal-world UI and gameplay scenes are separate scenes. They do not own persistent progression.

A gameplay scene may call shared state methods such as:

- `GameState.add_item(...)`
- `GameState.discover_rule(...)`
- `GameState.record_event(...)`

When the scene is unloaded, those changes remain in the autoload.

### Story definitions

`systems/story/story_definition.gd` establishes the distinction between a Story definition and Story runtime state.

A future Story definition describes stable authored content:

- Story ID
- title
- risk
- compatible gameplay mode
- starting scene
- tags / metadata

A future Story instance records what happened in a particular manifestation or playthrough.

## Critical long-term separations

### Account vs employee

The user account persists outside employee death or retirement.

Future model:

`Account -> Employee Character(s) -> Employment / Career State`

Permanent purchases and account settings belong to the account. Career history, injuries, licences, employer, personal inventory, and death status belong primarily to the employee.

### Definition vs instance

Examples:

- `ItemDefinition` = what a Dead Man's Key does
- `ItemInstance` = one specific key, its owner, provenance, damage, uses, and history
- `CompanyDefinition` = authored organisation rules / identity
- `CompanyInstance` = a specific persistent company and its changing state
- `StoryDefinition` = authored Story logic
- `StoryInstance` = one manifestation / run / regional occurrence

Do not collapse these concepts later merely for convenience.

## Gameplay modules

Planned module interface conceptually includes:

- Top Down
- Visual Novel
- Point and Click
- Terminal
- Arcade

Modules should own presentation and local interaction mechanics, not permanent progression rules.

Shared systems should eventually expose common actions such as:

- give / remove item
- set Story flag
- discover / revise rule
- modify relationship
- add injury / contamination
- record career event
- complete / fail objective
- change reputation
- request scene transition

## Data-driven Story direction

Milestone 0.0.1 is intentionally hard-coded to prove the scene/state loop.

The next architectural step is to represent authored logic as reusable actions and conditions, for example:

```text
Condition: employee has ITEM_X
Condition: Story flag DOOR_OPEN == false
Action: set Story flag DOOR_OPEN = true
Action: discover RULE_03
Action: give ITEM_Y
Action: record outcome ESCAPED
```

The runtime should execute these without every Story needing custom copies of inventory, rewards, discovery, or persistence code.

## Save / backend direction

Short term:

- local save file for iteration

Later persistent online world:

- server-authoritative economy and rare items
- server-authoritative trades and company resources
- server-authoritative irreversible / high-risk outcomes
- backend-generated hidden discovery eligibility where secrecy matters
- relational persistence (Postgres-class model remains a good fit)

The mobile client should never be the sole authority for valuable tradeable state.

## Pixel-art / rendering rules

- nearest-neighbour filtering by default
- normal world aims for a coherent base art language
- Ghost Stories may intentionally swap palettes, resolutions, framing, or gameplay grammar
- do not duplicate core gameplay code merely to create a new Story visual style

## Immediate next technical milestones

### 0.0.2
Create a visual-novel prototype that reads/writes the exact same `GameState`.

### 0.0.3
Introduce reusable Story actions, conditions, outcomes, and runtime Story state.

### 0.0.4
Add local save/load with explicit schema versioning.

### 0.0.5
Introduce the first proper definition/instance models for items and employees.

## Coding rule

Prefer reusable systems and composition over copying Story scripts. Fork content scenes/templates freely; do not fork the underlying inventory, movement, dialogue, Story-state, or persistence implementation for every case.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.
