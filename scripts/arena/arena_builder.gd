class_name ArenaBuilder
extends RefCounted
## TEMPORARY ASSET: graybox "dilapidated neighborhood gym" assembled from primitives.
## Court is 22 x 12 m (bible prototype was 18 x 10; see D-017). Ball walls in the sim are the court boundary,
## shown as padded boards topped with scratched plexiglass.


static func build(parent: Node3D, rules: MatchRules) -> void:
	var hl := rules.court_half_length
	var hw := rules.court_half_width

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.08, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.72, 0.62)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.18, 0.14)
	e.fog_density = 0.008
	env.environment = e
	parent.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62.0, -30.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.78)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	parent.add_child(sun)
	for x in [-6.0, 0.0, 6.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 7.0, 0.0)
		lamp.omni_range = 14.0
		lamp.light_color = Color(1.0, 0.95, 0.7)
		lamp.light_energy = 0.7
		parent.add_child(lamp)
		_box(parent, Vector3(1.6, 0.12, 0.5), Vector3(x, 7.5, 0.0), Color(0.9, 0.9, 0.75), false, true)

	# floor (collides with cosmetic ragdolls)
	_box(parent, Vector3(44.0, 1.0, 34.0), Vector3(0.0, -0.5, 0.0), Color(0.42, 0.29, 0.17), true)
	_box(parent, Vector3(hl * 2.0, 0.02, hw * 2.0), Vector3(0.0, 0.005, 0.0), Color(0.6, 0.42, 0.24))
	# court lines
	var white := Color(0.95, 0.95, 0.9)
	_box(parent, Vector3(hl * 2.0, 0.02, 0.08), Vector3(0.0, 0.02, -hw), white)
	_box(parent, Vector3(hl * 2.0, 0.02, 0.08), Vector3(0.0, 0.02, hw), white)
	_box(parent, Vector3(0.08, 0.02, hw * 2.0), Vector3(-hl, 0.02, 0.0), white)
	_box(parent, Vector3(0.08, 0.02, hw * 2.0), Vector3(hl, 0.02, 0.0), white)
	_box(parent, Vector3(0.16, 0.025, hw * 2.0), Vector3(0.0, 0.02, 0.0), Color(0.9, 0.12, 0.1))
	for s in [-1.0, 1.0]:
		for i in 10:
			var z := -hw + 0.5 + i * hw * 0.2
			_box(parent, Vector3(0.07, 0.022, 0.5), Vector3(s * rules.activation_line, 0.02, z), Color(1.0, 0.8, 0.1))
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.4
	tor.outer_radius = 1.5
	tor.rings = 24
	ring.mesh = tor
	ring.scale = Vector3(1.0, 0.05, 1.0)
	ring.position = Vector3(0.0, 0.02, 0.0)
	ring.material_override = CharacterVisual.flat_mat(white)
	parent.add_child(ring)

	# padded boards + plexiglass (match the sim's ball walls)
	var pad := Color(0.12, 0.3, 0.2)
	var glass := Color(0.75, 0.85, 0.9, 0.12)
	for s in [-1.0, 1.0]:
		_box(parent, Vector3(hl * 2.0 + 0.5, 1.0, 0.25), Vector3(0.0, 0.5, s * (hw + 0.125)), pad, true)
		_box(parent, Vector3(0.25, 1.0, hw * 2.0), Vector3(s * (hl + 0.125), 0.5, 0.0), pad, true)
		_box(parent, Vector3(hl * 2.0 + 0.5, 0.06, 0.3), Vector3(0.0, 1.02, s * (hw + 0.125)), white)
		_box(parent, Vector3(0.3, 0.06, hw * 2.0), Vector3(s * (hl + 0.125), 1.02, 0.0), white)
		_glass(parent, Vector3(hl * 2.0, 2.2, 0.05), Vector3(0.0, 2.15, s * (hw + 0.125)), glass)
		_glass(parent, Vector3(0.05, 2.2, hw * 2.0), Vector3(s * (hl + 0.125), 2.15, 0.0), glass)

	# benches for eliminated players (near sideline, z < 0)
	for s in [-1.0, 1.0]:
		_box(parent, Vector3(6.5, 0.45, 0.5), Vector3(s * 4.6, 0.225, -(hw + 1.3)), Color(0.5, 0.35, 0.2), true)

	# gym walls, bleachers, props
	var wall := Color(0.38, 0.42, 0.36)
	_box(parent, Vector3(0.5, 9.0, 34.0), Vector3(-17.0, 4.5, 0.0), wall)
	_box(parent, Vector3(0.5, 9.0, 34.0), Vector3(17.0, 4.5, 0.0), wall)
	_box(parent, Vector3(34.0, 9.0, 0.5), Vector3(0.0, 4.5, -13.0), wall)
	_box(parent, Vector3(34.0, 9.0, 0.5), Vector3(0.0, 4.5, 13.0), wall)
	_box(parent, Vector3(34.0, 1.2, 0.52), Vector3(0.0, 0.6, 12.74), Color(0.55, 0.2, 0.15))
	for i in 4:
		_box(parent, Vector3(22.0, 0.45, 0.9), Vector3(0.0, 0.25 + i * 0.5, 8.4 + i * 0.9), Color(0.55, 0.45, 0.3), true)
	var banner_colors := [Color(0.9, 0.75, 0.1), Color(0.6, 0.35, 0.9), Color(0.85, 0.2, 0.15), Color(0.2, 0.6, 0.8)]
	for i in 4:
		_box(parent, Vector3(2.4, 1.4, 0.05), Vector3(-9.0 + i * 6.0, 6.0, 12.7), banner_colors[i])
	# scoreboard
	_box(parent, Vector3(5.0, 1.8, 0.6), Vector3(0.0, 6.6, 12.5), Color(0.08, 0.08, 0.08))
	var title := Label3D.new()
	title.text = "DODGE BALLZ"
	title.font_size = 140
	title.pixel_size = 0.006
	title.modulate = Color(1.0, 0.45, 0.1)
	title.outline_size = 0
	title.position = Vector3(0.0, 6.7, 12.18)
	title.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	parent.add_child(title)
	# junk: cones, vending machine, mop bucket, folding chairs
	for p in [Vector3(-11.0, 0, -7.0), Vector3(-10.5, 0, -7.6), Vector3(11.5, 0, 6.5)]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.2
		cm.height = 0.5
		cm.radial_segments = 6
		cone.mesh = cm
		cone.position = p + Vector3(0, 0.25, 0)
		cone.material_override = CharacterVisual.flat_mat(Color(1.0, 0.45, 0.05))
		parent.add_child(cone)
	_box(parent, Vector3(1.1, 2.0, 0.8), Vector3(14.5, 1.0, -11.5), Color(0.75, 0.1, 0.1), true)
	_box(parent, Vector3(0.8, 0.6, 0.05), Vector3(14.5, 1.4, -11.08), Color(0.9, 0.9, 0.7))
	_box(parent, Vector3(0.6, 0.5, 0.6), Vector3(-13.5, 0.25, 9.5), Color(0.85, 0.75, 0.1), true)
	for i in 3:
		var chair := _box(parent, Vector3(0.5, 0.06, 0.5), Vector3(10.0 + i * 0.8, 0.5, -8.0), Color(0.3, 0.3, 0.33), true)
		chair.rotation.y = i * 0.3


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, collide: bool = false, unshaded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := CharacterVisual.flat_mat(color)
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.add_child(mi)
		parent.add_child(body)
	else:
		mi.position = pos
		parent.add_child(mi)
	return mi


static func _glass(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
