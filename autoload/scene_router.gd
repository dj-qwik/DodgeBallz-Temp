extends Node
## Central scene switching. Always resets pause and time scale.

const SCENES := {
	&"main_menu": "res://scenes/menus/main_menu.tscn",
	&"match": "res://scenes/gameplay/match.tscn",
}


func goto(id: StringName) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENES[id])
