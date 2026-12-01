extends SceneTree
func _initialize() -> void:
	for a in [&"ui_accept", &"ui_cancel", &"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next"]:
		var evs: Array = []
		for e in InputMap.action_get_events(a):
			evs.append(e.as_text())
		print(a, ": ", ", ".join(evs))
	quit()
