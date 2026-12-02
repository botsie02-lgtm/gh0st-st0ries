# Wave 03 pixel art foundation — Worker 12

Original pixel-aligned SVG textures, created for Gh0st St0ries. No third-party sprites, logos, fonts or source imagery; repository terms govern use. SVG chosen because binary upload batch exceeded connector limit. All paths consist of integer pixel runs, no strokes, gradients, filters or external references; Godot imports them at their declared dimensions. No canonical employer branding fixed. Coworkers remain provisional.

## Visual language
Muted blue-grey rain, wet pavement, warm buff/amber interiors, faded teal. Use the 36 opaque colours in the manifest. Ink is dark charcoal rather than pure black. Wear and clutter suggest ordinary daily use. Anomalies change familiar details, not constant darkness or gore. Presets differ in hair, complexion, outerwear and accessories; no pronoun or gender requirement.

## Integration
- Authoritative manifest: `res://assets/pixel/manifest.json`. Stable IDs, resource paths, dimensions and region rectangles [x,y,width,height] in pixels. Import SVGs as Texture2D at scale 1.0. Set CanvasItem.texture_filter to TEXTURE_FILTER_NEAREST on parent; integer scaling, no mipmaps for native pixel art. No project settings changes.
- Character sheets 48×96, hframes=3, vframes=4. 16×24 cells; rows down/left/right/up; columns step A, idle, step B. Right mirrors left. Walk sequence 0,1,2,1 at 7 fps; idle 1. Foot anchor (8,23) frame-local. Collisions and z-order belong to scene workers. All eight provide four facings and three distinct cells per facing.
- Portraits 96×96 transparent, neutral expression, 3x pixel clusters. Keep dialogue separate and readable.
- Street atlas 96×32 (6×2); office atlas 64×32 (4×2). TileSetAtlasSource texture_region_size=Vector2i(16,16); atlas coordinate=region origin/16. No collisions or scene geometry imposed.
- Shelter, timetable and close-up clues independent. Normal and anomalous bus share 128×48 dimensions. Ordinary doors closed, anomaly open with folded shopping bag visible. Independent 128×16 reflection overlay may lag at previous intersection and catch up after departure. Destination pixels decorative; display exact route words HOME VIA REQUEST / OUT OF SERVICE with scene text. No required timed input.
- Accessible observations: “A line appears behind the timetable paper”; “The vehicle and its reflection are in different places”; “A dry folded shopping bag is on the seat”; “The ticket is blank with a wet edge.” Captions and choices belong to scene workers. No item, reward, persistence or rule grants.
- Office door 16×32, desk 32×32; props use bottom anchors in manifest. Herb tin, forms, printer and mug help create a modest workplace. No dorm assets (optional scope).

## Validation
Run `bash tests/assets/run_pixel_tests.sh` from root (GODOT_BIN override). Isolated profile directories, imports textures then checks IDs, resource loading, dimensions, visible pixels, alpha, frame uniqueness and atlas bounds. Worker 06 should register in shared Stage A harness; existing harness untouched. Generation validated integer bounds, alpha/nonempty assets and per-facing frame uniqueness before upload. Godot unavailable locally; engine suite not executed by Worker 12. Manual rendered appearance, scene animation, device/export review outstanding.
