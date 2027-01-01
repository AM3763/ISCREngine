extends Node

var confirmed_adult: bool = false
var player: CharacterData = CharacterData.create_default()
var npc_settings: Dictionary = {
	"count": 8,
	"sex_mode": "mixed",
	"height_min": 155.0,
	"height_max": 190.0,
	"build_min": 0.25,
	"build_max": 0.8,
	"breast_min": 0.25,
	"breast_max": 0.85
}
var current_world: Dictionary = {}
var last_world_path: String = "user://last_world.iscworld.json"


func reset_run() -> void:
	player = CharacterData.create_default()
	current_world = {}
