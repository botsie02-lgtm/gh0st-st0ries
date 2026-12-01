class_name StoryDefinition
extends Resource
## Authored metadata shared by all playthroughs. Never store progress here.

@export var story_id: String = ""
@export var title: String = ""
@export var classification: String = "UNCLASSIFIED"
@export_enum("top_down", "visual_novel", "point_and_click", "terminal", "arcade") var gameplay_mode: String = "top_down"
@export var starting_scene: String = ""
@export_multiline var summary: String = ""
@export var risk_rating: String = "UNRATED"
@export var tags: Array[String] = []

# Optional authoring hints. Runtime objectives are keyed by ID, not array index.
@export var objective_ids: Array[String] = []
