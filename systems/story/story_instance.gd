class_name StoryInstance
extends RefCounted
## One playthrough; retain this object when switching gameplay scenes.

const Definition = preload("res://systems/story/story_definition.gd")

var definition: Definition
var story_id: String
var instance_id: String
var flags: Dictionary = {}
var objectives: Dictionary = {}
var choices: Array[String] = []
var outcome: String = ""
var completed: bool = false


func _init(authored_definition: Definition, run_id: String = "") -> void:
	definition = authored_definition
	instance_id = run_id
	if definition != null:
		story_id = definition.story_id
		for objective_id in definition.objective_ids:
			if not objective_id.strip_edges().is_empty():
				objectives[objective_id] = false


func is_objective_completed(objective_id: String) -> bool:
	return objectives.get(objective_id, false) == true
