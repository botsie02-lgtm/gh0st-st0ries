class_name StoryDefinition
extends Resource

@export var story_id: String = ""
@export var title: String = ""
@export_enum("top_down", "visual_novel", "point_and_click", "terminal", "arcade") var gameplay_mode: String = "top_down"
@export var starting_scene: String = ""
@export_multiline var summary: String = ""
@export var risk_rating: String = "UNRATED"
@export var tags: Array[String] = []

# Story-specific runtime state must live outside this resource.
# This resource describes what a Story is; GameState / future StoryInstance data
# describes what happened to a particular employee inside it.
