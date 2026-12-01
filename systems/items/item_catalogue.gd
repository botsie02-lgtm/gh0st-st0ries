extends RefCounted
const Content = preload("res://content/items/prototype_catalogue.gd")

static func get_definition(item_id: String) -> Dictionary:
	for definition in Content.ITEMS:
		if definition.id == item_id:
			return definition.duplicate(true)
	return {}

## Explicit vendor required: ordinary listings never include hidden items.
static func list_definitions(vendor: String = "company") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition in Content.ITEMS:
		if definition.vendor == vendor:
			result.append(definition.duplicate(true))
	return result
