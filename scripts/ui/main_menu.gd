extends Control
## Main menu: team pick (3 of 6 Gym Rats), difficulty, quick 3v3 match, practice, settings.
## TEMPORARY styling; final menus are Phase 3+.

var _team_buttons: Dictionary = {}
var _info: Label
var _team_label: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.07, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var stripe := ColorRect.new()
	stripe.color = Color(0.9, 0.35, 0.05, 0.18)
	stripe.position = Vector2(-200, 120)
	stripe.size = Vector2(3000, 160)
	stripe.rotation = -0.12
	add_child(stripe)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	add_child(margin)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 60)
	margin.add_child(cols)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	cols.add_child(left)
	left.add_child(UIKit.label("DODGE BALLZ", 104, UIKit.ORANGE, 18))
	left.add_child(UIKit.label("Dodge. Duck. Destroy.", 30, Color(0.95, 0.9, 0.8), 6))
	left.add_child(UIKit.label("Phase 2 graybox build - temporary art and sound", 16, Color(0.6, 0.6, 0.55), 0))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	left.add_child(spacer)

	var quick := UIKit.button("QUICK MATCH  3v3", 32)
	quick.pressed.connect(_start.bind(&"quick"))
	left.add_child(quick)
	var practice := UIKit.button("PRACTICE  vs DUMMIES", 32)
	practice.pressed.connect(_start.bind(&"practice"))
	left.add_child(practice)

	var diff := OptionButton.new()
	for d in ["Difficulty: Easy", "Difficulty: Normal", "Difficulty: Hard"]:
		diff.add_item(d)
	diff.select(clampi(SettingsManager.difficulty, 0, 2))
	diff.add_theme_font_size_override("font_size", 22)
	diff.item_selected.connect(func(i):
		SettingsManager.difficulty = i
		SettingsManager.save_settings())
	left.add_child(diff)
	left.add_child(_check("Full violence (blood, flying parts)", SettingsManager.violence_full, func(on): SettingsManager.violence_full = on))
	left.add_child(_check("Aim assist", SettingsManager.aim_assist, func(on): SettingsManager.aim_assist = on))
	left.add_child(_check("Rhythm boost (advanced: tap F on the beats)", SettingsManager.rhythm_boost, func(on): SettingsManager.rhythm_boost = on))
	left.add_child(_check("Screen shake", SettingsManager.screen_shake > 0.0, func(on): SettingsManager.screen_shake = 1.0 if on else 0.0))
	var quit := UIKit.button("QUIT", 24)
	quit.pressed.connect(func(): get_tree().quit())
	left.add_child(quit)
	var p := SaveManager.profile
	left.add_child(UIKit.label("Record: %d wins / %d matches   Hits %d   Catches %d" % [
		int(p["matches_won"]), int(p["matches_played"]), int(p["total_hits"]), int(p["total_catches"])], 16, Color(0.7, 0.7, 0.65), 0))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	_team_label = UIKit.label("", 30, UIKit.GOLD, 8)
	right.add_child(_team_label)
	right.add_child(UIKit.label("Pick 3 Gym Rats. The rest play for the Weekend Warriors. (Practice uses your first pick.)", 16, Color(0.75, 0.75, 0.7), 0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	right.add_child(grid)
	for id in GameManager.ROSTER:
		var def := GameManager.get_def(id)
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(330, 92)
		b.text = "%s\nPOW %d SPD %d CAT %d AGI %d CHG %d CTL %d\nSuper: %s" % [def.display_name.to_upper(),
			def.power, def.speed, def.catch_skill, def.agility, def.charge_skill, def.control, def.super_name]
		b.add_theme_font_size_override("font_size", 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sb := StyleBoxFlat.new()
		sb.bg_color = def.body_color.darkened(0.55)
		sb.border_color = def.body_color
		sb.set_border_width_all(2)
		sb.content_margin_left = 12
		var on := sb.duplicate() as StyleBoxFlat
		on.bg_color = def.body_color.darkened(0.15)
		on.border_color = UIKit.GOLD
		on.set_border_width_all(5)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		var focus := on.duplicate() as StyleBoxFlat
		focus.border_color = Color.WHITE
		focus.set_border_width_all(4)
		b.add_theme_stylebox_override("focus", focus)
		b.button_pressed = GameManager.player_team.has(id)
		b.toggled.connect(_on_toggle.bind(id))
		b.mouse_entered.connect(func(): _info.text = "%s - %s\nSpecial: %s (Phase 3)   Super: %s" % [def.display_name, def.personality, def.special_name, def.super_name])
		grid.add_child(b)
		_team_buttons[id] = b
	_info = UIKit.label("", 18, Color(0.9, 0.88, 0.8), 0)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info.custom_minimum_size = Vector2(660, 80)
	right.add_child(_info)
	_refresh()
	quick.grab_focus()


func _check(text: String, value: bool, setter: Callable) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = text
	cb.button_pressed = value
	cb.add_theme_font_size_override("font_size", 20)
	cb.toggled.connect(func(on):
		setter.call(on)
		SettingsManager.save_settings())
	return cb


func _on_toggle(on: bool, id: StringName) -> void:
	var team: Array = GameManager.player_team
	if on and not team.has(id):
		team.append(id)
		if team.size() > 3:
			var dropped: StringName = team.pop_front()
			(_team_buttons[dropped] as Button).set_pressed_no_signal(false)
	elif not on and team.has(id):
		if team.size() <= 1:
			(_team_buttons[id] as Button).set_pressed_no_signal(true)
		else:
			team.erase(id)
	_refresh()


func _refresh() -> void:
	var names: Array[String] = []
	for id in GameManager.player_team:
		names.append(GameManager.get_def(id).display_name)
	_team_label.text = "YOUR GYM RATS: " + ", ".join(names)


func _start(mode: StringName) -> void:
	if mode == &"quick" and GameManager.player_team.size() < 3:
		_info.text = "Pick three Gym Rats for a 3v3 match."
		return
	AudioManager.play(&"whistle", -4.0)
	GameManager.mode = mode
	SceneRouter.goto(&"match")


func _process(_delta: float) -> void:
	# --autoshot=<seconds>: capture the menu for automated visual checks, then quit
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autoshot=") and Engine.get_process_frames() == 90:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://menu_shot.png")
			get_tree().quit()
