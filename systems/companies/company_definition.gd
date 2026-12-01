extends Resource
## Authored company data. Runtime callers receive copies, not this resource.

@export var company_id: String = ""
@export var display_name: String = ""
@export var provisional: bool = true
@export var recruitment_open: bool = false
@export var entry_rank: String = ""
@export var entry_clearance: int = 0
@export var starter_stipend: int = 0
@export var residence_entitlements: Array[String] = []
@export var privileges: Array[String] = []

func to_record() -> Dictionary:
	return {
		"company_id": company_id,
		"display_name": display_name,
		"provisional": provisional,
		"recruitment_open": recruitment_open,
		"entry_rank": entry_rank,
		"entry_clearance": entry_clearance,
		"starter_stipend": starter_stipend,
		"residence_entitlements": residence_entitlements.duplicate(),
		"privileges": privileges.duplicate()
	}
