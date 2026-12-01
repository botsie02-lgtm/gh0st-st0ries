extends RefCounted
## Authored placeholder content for GS-TEST-001. IDs are local to this Story.

static func rooms() -> Dictionary:
	return {
		"receiving": {
			"name": "Receiving / staff desk",
			"rows": [
				"################",
				"#..............#",
				"#..CC..........#",
				"#..CC....CC....#",
				"#........CC....#",
				"#..............#",
				"#.CCCC.........#",
				"#..............#",
				"#..............#",
				"################"
			],
			"targets": [
				{"id": "clerk", "kind": "npc", "cell": Vector2i(5, 2), "label": "Speak to the night clerk"},
				{"id": "memo", "kind": "document", "cell": Vector2i(12, 2), "label": "Read the lighting memo"},
				{"id": "to_storage", "kind": "door", "cell": Vector2i(14, 5), "label": "Enter storage", "destination": "storage", "spawn": Vector2i(2, 5)},
				{"id": "exit", "kind": "exit", "cell": Vector2i(1, 8), "label": "Return to the employee terminal"}
			]
		},
		"storage": {
			"name": "Storage / bay 03",
			"rows": [
				"################",
				"#..............#",
				"#..CCC...CCC...#",
				"#..CCC.........#",
				"#..............#",
				"#......CC......#",
				"#......CC......#",
				"#..CCC.........#",
				"#..............#",
				"################"
			],
			"targets": [
				{"id": "to_receiving", "kind": "door", "cell": Vector2i(1, 5), "label": "Return to receiving", "destination": "receiving", "spawn": Vector2i(13, 5)},
				{"id": "key", "kind": "item", "cell": Vector2i(12, 3), "label": "Recover the unregistered brass key"}
			]
		}
	}
