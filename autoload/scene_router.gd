extends Node
## Central scene switching. Always resets pause and time scale.
## Also keeps controller menu navigation working: when a controller button or stick is used
## and no control has focus, the first visible focusable button gets focus.

const SCENES := {
	&"main_menu": "res://scenes/menus/main_menu.tscn",
	&"match": "res://scenes/gameplay/match.tscn",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func goto(id: StringName) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENES[id])


func _input(event: InputEvent) -> void:
	var is_pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	if not is_pad or (event is InputEventJoypadButton and not event.is_pressed()):
		return
	var vp := get_viewport()
	if vp.gui_get_focus_owner() != null:
		return
	var first := find_focus_target(get_tree().root)
	if first != null:
		first.grab_focus()
		vp.set_input_as_handled() # the first press only highlights, so nothing fires by surprise


## First visible, enabled button in tree order (skips hidden menus).
static func find_focus_target(node: Node) -> Control:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return null
	if node is BaseButton and (node as BaseButton).focus_mode != Control.FOCUS_NONE and not (node as BaseButton).disabled:
		return node
	for child in node.get_children():
		var found := find_focus_target(child)
		if found != null:
			return found
	return null
