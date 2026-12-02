extends RefCounted

static func rooms() -> Dictionary:
	return {"street": {
		"name": "Evening / bus shelter",
		"rows": ["####################", "#..................#", "#..................#", "#..................#", "#..................#", "#..................#", "####################", "####################", "####################", "####################"],
		"targets": [
			{"id":"shop", "cell":Vector2i(3,1), "label":"Takeaway shop"},
			{"id":"phone", "cell":Vector2i(5,4), "label":"Check phone", "solid":false},
			{"id":"timetable", "cell":Vector2i(9,2), "label":"Timetable"},
			{"id":"passenger", "cell":Vector2i(12,2), "label":"Passenger"},
			{"id":"wait", "cell":Vector2i(15,4), "label":"Wait for bus", "solid":false},
			{"id":"reflection", "cell":Vector2i(5,5), "label":"Compare reflection", "solid":false},
			{"id":"seat", "cell":Vector2i(9,5), "label":"Look through window", "solid":false},
			{"id":"ticket", "cell":Vector2i(12,5), "label":"Ticket tray", "solid":false},
			{"id":"approach", "cell":Vector2i(16,5), "label":"Approach door", "solid":false},
			{"id":"back", "cell":Vector2i(18,4), "label":"Step back", "solid":false},
			{"id":"leave", "cell":Vector2i(1,3), "label":"Leave for now", "solid":false}
		]
	}}

const ORDINARY := ["shop","phone","timetable","passenger","wait"]
const THRESHOLD := ["reflection","seat","ticket","approach","back"]
