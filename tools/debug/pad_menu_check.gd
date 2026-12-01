extends SceneTree
## Simulates controller input on the main menu: D-pad down + A should press a focused button.
var frame := 0
var pressed_text := ""
func _initialize() -> void:
	change_scene_to_file("res://scenes/menus/main_menu.tscn")
func _process(_d: float) -> bool:
	frame += 1
	var vp := root.get_viewport()
	if frame == 5:
		root.get_viewport().gui_release_focus()
		_pad(JOY_BUTTON_DPAD_DOWN) # first press only grabs focus
	elif frame == 8:
		print("focus after first pad press: ", _name(vp.gui_get_focus_owner()))
		_pad(JOY_BUTTON_DPAD_DOWN)
	elif frame == 11:
		var f := vp.gui_get_focus_owner()
		print("focus after D-pad down: ", _name(f))
		if f is BaseButton:
			(f as BaseButton).pressed.connect(func(): pressed_text = _name(f))
		_pad(JOY_BUTTON_A)
	elif frame == 14:
		print("A pressed button: ", pressed_text if pressed_text != "" else "<none>")
		quit()
	return false
func _pad(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
func _name(n: Node) -> String:
	if n == null:
		return "<none>"
	return (n as Button).text.split("\n")[0] if n is Button else n.name
