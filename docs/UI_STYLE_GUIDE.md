# Employee terminal / UI style guide

**Status:** foundation prototype. All interface wording, case titles and notices are placeholders, not canonical lore or actual clearance policy.

## Identity

A dependable field-operations application, not a haunted menu. The terminal uses flat square panels, one-pixel borders, compact uppercase classification labels, and a restrained teal accent. Amber is reserved for warnings, unavailable actions and keyboard focus. The unsettling detail is bureaucratic correspondence, not constant glitches or horror ornamentation. The built-in Godot font stays readable at multiple resolutions; no external fonts or artwork are bundled.

| Token | Value | Use |
| --- | --- | --- |
| Background | #10151a | application canvas |
| Surface | #192128 | cards and header |
| Border | #35434b | panel boundaries |
| Ink | #e0e8e9 | primary text |
| Muted | #a4b3b9 | secondary text, classifications |
| Accent | #9ed0c5 | selection, available status |
| Warning | #e3bc82 | unavailable status, focus, errors |

Spacing: 12 logical pixels for page/card padding and standard gaps, 8 for navigation gaps, 4 inside field pairs. Type: 12 classification, 14 navigation/secondary, 16 body, 19 card title, 26 page title. Buttons have a minimum 52 logical pixel height; visible text conveys state independently of color.

## Layout and ownership

- Boot remains `res://scenes/boot/boot.tscn`; all gameplay return paths remain unchanged.
- `boot.gd` is a thin shell that hosts `ui/employee_terminal/employee_terminal.tscn`. It temporarily overrides root window scaling for responsive desktop and mobile terminal layouts and restores the previous values on exit. No project settings or gameplay scenes are edited.
- Terminal layouts use containers and wrapping labels, not absolute positions. Below 480 logical pixels navigation is two columns; from 480 to 779 it is three; from 780 it becomes a left rail. At 1000 logical pixels the dashboard profile and activity cards sit side by side. The main page scrolls vertically, including long inventories and records. The header and navigation remain visible. Desktop uses unscaled logical coordinates; native mobile uses a 360x640 portrait or 640x360 landscape expanding canvas. Native device scaling and safe areas require device testing.
- `terminal_style.gd` is the shared theme and control factory. Add panels using `card()`, text using `label()`, and working or explicitly disabled actions using `action()`. Do not create clickable-looking decorations.
- `employee_terminal.gd` holds presentation and routing, not persistent progression. Employee, item, rule and event data come from the existing GameState fields. Signals trigger coalesced refreshes of the active page; history count polling covers the foundation's silent record_event() appends. The active tab and scroll position are retained on refresh; named detail/deployment actions retain keyboard focus where possible. Items are inspected inline (no modal), indexed separately even when IDs repeat.

## Assignments and shared state

The top-down scene retains its path and GS-TEST-001 identity. The VN assignment checks ResourceLoader at runtime, does not preload an absent resource and is visibly disabled until `res://gameplay/visual_novel/vn_story.tscn` is installed. The VN worker owns the Story ID; the shell logs the scene path rather than inventing an ID. Deployment is recorded only after Godot accepts the scene transition. Ensure dynamically loaded Story scenes are included in any selective export preset.

Inventory displays item ID, name and metadata. Archive groups observations by Story ID, displays verification status, and projects Story-related events from history. Personnel shows the actual employee fields, funds and all recorded career events, newest first. Messages are static sample notices, explicitly labeled; there is no fake reply/send interaction.

## Verification

The UI smoke scene can be run on the foundation branch with:

    godot --headless --path . res://ui/employee_terminal/tests/terminal_smoke.tscn

It exercises navigation, the disabled VN fallback when absent, deployment, simulated completion through the existing test Story, return, inventory detail, archive and personnel history. Use an isolated test profile after disk persistence is merged; the test intentionally acquires prototype items.

Manual device/desktop checks (not automated):
- Launch at 1280x720, 800x600, 390x844, 360x640 and 320x568; resize while the terminal is open. Check wrapping, no horizontal clipping, vertical scrolling, visible focus and touch hit targets.
- On native Android/iOS, rotate and check touch sizing and safe areas; verify the Story scene receives its original scale on deployment and the terminal restores responsive sizing on return.
- Deploy GS-TEST-001, enter Bay 03, recover the key with E/Enter/Space or Interact, return, inspect the Brass Key, verify RULE-01 and career events.
- Merge the VN module separately; confirm the second action becomes enabled and return flow works. Do not use the terminal to define gameplay outcomes.
- Check long employee names, repeated items, long rule text, empty registries and additional history while a page is open.

No engine runtime or screenshots were available in the authoring environment; runtime verification remains required. The integrated top-down module supports keyboard and touch controls.

## Wave 01 integration update

The historical worker-specific instructions above describe their original branches. On `integration/wave-01`, both gameplay modules use StoryRunner for shared progression, GS-TEST-002 is installed with its canonical prototype ID, and tests use isolated state. Follow [TESTING_GUIDE.md](TESTING_GUIDE.md) for current commands and [INTEGRATION_REPORT.md](INTEGRATION_REPORT.md) for verification status.

## Wave 02 Stage D terminal

Employment is a seventh workspace, with service-authored offer terms and an explicit acceptance action. Dashboard provides quick links to assignments, dorm and public local internet; denied/uninstalled destinations show an explanation. Balance uses committed integer game dollars. Inventory retains all owned instances including placed furniture and uncatalogued Story rewards. Inspect by stable instance ID rather than list index. Portrait retains two/three-column navigation; short landscape and desktop use a vertically scrolling sidebar. See [EMPLOYEE_LIFE_TERMINAL.md](EMPLOYEE_LIFE_TERMINAL.md) for current verification commands and limitations.
