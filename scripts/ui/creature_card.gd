class_name CreatureCard
extends Button
## Crew-picker card: a live 3D avatar of the creature (idles, cheers when picked),
## its name, six stat bars drawn as 10-segment meters, and its super.
## TEMPORARY styling; the avatar uses the graybox creature model.

const STATS := [
	["POW", "power", Color(1.0, 0.35, 0.2)],
	["SPD", "speed", Color(0.3, 0.85, 1.0)],
	["CAT", "catch_skill", Color(0.4, 1.0, 0.45)],
	["AGI", "agility", Color(1.0, 0.85, 0.2)],
	["CHG", "charge_skill", Color(1.0, 0.55, 0.1)],
	["CTL", "control", Color(0.8, 0.5, 1.0)],
]

var def: CharacterDefinition
var _pivot: Node3D
var _vis: CharacterVisual
var _t := 0.0
var _badge: Label


func setup(p_def: CharacterDefinition) -> void:
	def = p_def
	toggle_mode = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(232, 326)
	_t = randf() * 10.0
	_style()

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_top = 6
	box.offset_right = -8
	box.offset_bottom = -6
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var avatar := SubViewportContainer.new()
	avatar.stretch = true
	avatar.custom_minimum_size = Vector2(216, 162)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(avatar)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	avatar.add_child(vp)
	_build_stage(vp)

	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_row)
	var n := UIKit.label(def.display_name.to_upper(), 20, Color.WHITE, 6)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(n)
	_badge = UIKit.label("", 16, UIKit.INK, 0)
	_badge.label_settings.shadow_color = Color(0, 0, 0, 0)
	_badge.label_settings.font_size = 13
	name_row.add_child(_badge)

	for s in STATS:
		box.add_child(_stat_row(s[0], int(def.get(s[1])), s[2]))
	var sup := UIKit.label("★ " + def.super_name, 14, Color(1.0, 0.6, 1.0), 4)
	box.add_child(sup)
	for c in box.get_children():
		_ignore_mouse(c)


func _build_stage(vp: SubViewport) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.78, 0.72)
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 36.0
	vp.add_child(cam)
	cam.position = Vector3(0.0, 1.25, -3.7)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.95, 0.0), Vector3.UP)
	_pivot = Node3D.new()
	vp.add_child(_pivot)
	_vis = CharacterVisual.new()
	_pivot.add_child(_vis)
	_vis.build(def, UIKit.GOLD)
	# scale tall/wide creatures to fit the frame
	var fit := 1.6 / maxf(def.height, 1.3)
	_pivot.scale = Vector3.ONE * clampf(fit, 0.8, 1.1)


func _stat_row(label: String, value: int, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var l := UIKit.label(label, 11, Color(0.85, 0.85, 0.8), 0)
	l.custom_minimum_size = Vector2(34, 0)
	row.add_child(l)
	for i in 10:
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(16, 10)
		seg.color = color if i < value else Color(0.18, 0.16, 0.15)
		if i < value and i >= 8:
			seg.color = color.lightened(0.35) # top-tier segments glow
		row.add_child(seg)
	return row


func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_ignore_mouse(c)


func _style() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = def.body_color.darkened(0.7)
	sb.border_color = def.body_color.darkened(0.2)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = def.body_color.darkened(0.55)
	hover.border_color = def.body_color
	var on := sb.duplicate() as StyleBoxFlat
	on.bg_color = def.body_color.darkened(0.35)
	on.border_color = UIKit.GOLD
	on.set_border_width_all(5)
	var focus := on.duplicate() as StyleBoxFlat
	focus.draw_center = false
	focus.border_color = Color.WHITE
	focus.set_border_width_all(4)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", on)
	add_theme_stylebox_override("hover_pressed", on)
	add_theme_stylebox_override("focus", focus)


func set_slot(index: int) -> void:
	_badge.text = "" if index < 0 else (" CAPTAIN " if index == 0 else " PICK %d " % (index + 1))
	var bg := StyleBoxFlat.new()
	bg.bg_color = UIKit.GOLD
	bg.set_corner_radius_all(3)
	_badge.add_theme_stylebox_override("normal", bg)
	_badge.visible = index >= 0


func _process(delta: float) -> void:
	if _pivot == null:
		return
	_t += delta
	var picked := button_pressed
	# picked creatures face you and cheer; others slowly turn to show their silhouette
	var target_yaw := 0.0 if picked else sin(_t * 0.6) * 0.9
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, target_yaw, 1.0 - exp(-6.0 * delta))
	_vis.idle_pose(_t, picked)
	modulate = Color.WHITE if picked or is_hovered() or has_focus() else Color(0.78, 0.78, 0.78)
