class_name CharacterVisual
extends Node3D
## TEMPORARY ASSET: low-poly graybox creature assembled from primitives with flat colors.
## Replace with Blender GLB models per docs/ASSET_PIPELINE.md. Forward is -Z, feet at y = 0.

var def: CharacterDefinition
var parts: Dictionary = {}
var body_root: Node3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var head: Node3D
var pupils: Array[Node3D] = []
var jaw: MeshInstance3D
var _t := 0.0
var _leg_h := 0.4
var _nose_mat: StandardMaterial3D
var _knocked_out := false


static func flat_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	mi.material_override = flat_mat(color)
	parent.add_child(mi)
	return mi


func _sphere(r: float, seg: int = 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(3, seg / 2)
	return s


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 8
	c.rings = 1
	return c


func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func build(p_def: CharacterDefinition, team_color: Color) -> void:
	def = p_def
	var bs := def.body_scale
	_leg_h = 0.42 * def.leg_scale
	var body_h := 0.8 * bs.y
	var body_r := 0.34 * bs.x
	var dark := def.body_color.darkened(0.35)

	body_root = Node3D.new()
	add_child(body_root)

	# legs (pivot at hip) and big feet
	for s in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(s * 0.16 * bs.x, _leg_h, 0.0)
		body_root.add_child(pivot)
		_mesh(pivot, _capsule(0.085, _leg_h + 0.08), Vector3(0.0, -_leg_h * 0.5, 0.0), def.body_color)
		_mesh(pivot, BoxMesh.new(), Vector3(0.0, -_leg_h + 0.04, -0.08 * def.foot_scale), dark,
			Vector3(0.22, 0.09, 0.36) * def.foot_scale)
		if s < 0.0:
			leg_l = pivot
		else:
			leg_r = pivot

	# torso, belly, team shorts
	var torso_y := _leg_h + body_h * 0.5
	var torso := _mesh(body_root, _capsule(body_r, body_h + body_r), Vector3(0.0, torso_y, 0.0), def.body_color,
		Vector3(1.0, 1.0, bs.z / bs.x))
	parts["torso"] = torso
	_mesh(body_root, _sphere(body_r * 0.8), Vector3(0.0, torso_y - body_h * 0.08, -body_r * 0.42 * bs.z / bs.x),
		def.belly_color, Vector3(1.0, 1.25, 0.6))
	_mesh(body_root, _cyl(body_r * 1.06, 0.24), Vector3(0.0, _leg_h + 0.1, 0.0), team_color, Vector3(1.0, 1.0, bs.z / bs.x))

	if def.has_tail:
		var tail := _mesh(body_root, _capsule(0.06, 0.6), Vector3(0.0, _leg_h + 0.15, body_r * 1.1), def.body_color)
		tail.rotation.x = -1.1
		parts["tail"] = tail

	# head
	var hr := 0.27 * def.head_scale
	head = Node3D.new()
	head.position = Vector3(0.0, _leg_h + body_h + hr * 0.6, -0.05)
	body_root.add_child(head)
	_mesh(head, _sphere(hr), Vector3.ZERO, def.body_color)
	_mesh(head, _cyl(hr * 1.03, 0.08), Vector3(0.0, hr * 0.45, 0.0), team_color)

	for s in [-1.0, 1.0]:
		var eye := _mesh(head, _sphere(0.075 * def.eye_scale, 6), Vector3(s * 0.11 * def.head_scale, hr * 0.28, -hr * 0.82),
			Color(0.97, 0.97, 0.9))
		var pupil := Node3D.new()
		pupil.position = Vector3(0.0, 0.0, -0.055 * def.eye_scale)
		eye.add_child(pupil)
		_mesh(pupil, _sphere(0.036 * def.eye_scale, 6), Vector3.ZERO, Color(0.05, 0.05, 0.05))
		pupils.append(pupil)
		if def.ear_style == 1:
			_mesh(head, _sphere(hr * 0.45, 6), Vector3(s * hr * 0.85, hr * 0.75, 0.0), def.body_color.lightened(0.15),
				Vector3(1.0, 1.0, 0.35))
		elif def.ear_style == 2:
			var frill := _mesh(head, BoxMesh.new(), Vector3(s * hr * 0.95, hr * 0.1, 0.05), def.nose_color, Vector3(0.05, 0.3, 0.25))
			frill.rotation.z = s * 0.4

	var nose := _mesh(head, _sphere(0.12, 8), Vector3(0.0, -0.02, -hr - 0.06 * def.nose_scale.z), def.nose_color, def.nose_scale)
	_nose_mat = nose.material_override
	parts["nose"] = nose
	jaw = _mesh(head, BoxMesh.new(), Vector3(0.0, -hr * 0.62, -hr * 0.7), Color(0.2, 0.05, 0.05), Vector3(0.24, 0.05, 0.12))

	# arms (pivot at shoulder) with hands
	var arm_len := 0.55 * def.arm_scale
	var arm_r_size := 0.075 * sqrt(def.arm_scale)
	for s in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(s * (body_r + 0.06), _leg_h + body_h * 0.85, 0.0)
		body_root.add_child(pivot)
		_mesh(pivot, _capsule(arm_r_size, arm_len), Vector3(0.0, -arm_len * 0.5, 0.0), def.body_color)
		_mesh(pivot, _sphere(arm_r_size * 1.35, 6), Vector3(0.0, -arm_len, 0.0), def.belly_color)
		if s < 0.0:
			arm_l = pivot
			parts["arm_l"] = pivot
		else:
			arm_r = pivot
			parts["arm_r"] = pivot


func hide_part(part: String) -> void:
	if parts.has(part):
		(parts[part] as Node3D).visible = false


func set_knocked_out() -> void:
	_knocked_out = true
	for p in pupils:
		p.scale = Vector3(1.8, 0.3, 1.0)
	if jaw:
		jaw.scale = Vector3(0.24, 0.16, 0.12)
	if arm_l:
		arm_l.rotation = Vector3(0.0, 0.0, -1.3)
		arm_r.rotation = Vector3(0.0, 0.0, 1.3)
		leg_l.rotation.x = 0.5
		leg_r.rotation.x = -0.4


func animate(ch: DodgeballCharacter, delta: float) -> void:
	if body_root == null or _knocked_out:
		return
	_t += delta
	var flat_speed := Vector2(ch.velocity.x, ch.velocity.z).length()
	var swing := clampf(flat_speed / 6.0, 0.0, 1.0) * 0.9
	var cycle := _t * (6.0 + flat_speed * 1.5)
	var la := -sin(cycle) * swing * 0.8
	var ra := sin(cycle) * swing * 0.8
	var leg := sin(cycle) * swing

	body_root.position = Vector3(0.0, absf(sin(cycle)) * 0.05 * swing, 0.0)
	body_root.rotation = Vector3(-0.28 if ch.sprinting else -0.05 * swing, 0.0, 0.0)
	var target_scale := Vector3.ONE

	if not ch.active:
		# sitting on the bench, sulking
		leg_l.rotation.x = 1.4
		leg_r.rotation.x = 1.4
		body_root.position.y = -_leg_h * 0.8
		arm_l.rotation = Vector3(0.6, 0.0, 0.0)
		arm_r.rotation = Vector3(0.6, 0.0, 0.0)
		head.rotation.x = 0.35
		return
	head.rotation.x = 0.0

	if not ch.on_ground:
		leg = 0.0
		leg_l.rotation.x = 0.7
		leg_r.rotation.x = -0.3
	else:
		leg_l.rotation.x = leg
		leg_r.rotation.x = -leg

	if ch.held_ball != null:
		ra = 1.0
	if ch.charging:
		var c := clampf(ch.charge_time / ch.full_charge_time(), 0.0, 1.0)
		ra = lerpf(1.0, -2.7, c)
		la = 0.9 * c
		_nose_mat.albedo_color = def.nose_color.lerp(Color(1.0, 0.1, 0.1), c)
	else:
		_nose_mat.albedo_color = def.nose_color
	if ch.throw_anim > 0.0:
		ra = 1.9
		la = -0.6
	if ch.catch_anim > 0.0 or ch.block_timer > 0.0 or ch.catch_timer > 0.0:
		ra = 1.45
		la = 1.45
	if ch.stance_timer > 0.0:
		ra = 1.6 + sin(_t * 20.0) * 0.2
		la = 1.6 - sin(_t * 20.0) * 0.2
	arm_l.rotation = Vector3(la, 0.0, -0.18)
	arm_r.rotation = Vector3(ra, 0.0, 0.18)

	if ch.is_dodging():
		target_scale = Vector3(1.2, 0.55, 1.2)
		body_root.rotation.z = sin(_t * 30.0) * 0.4
	elif ch.taunt_timer > 0.0:
		body_root.rotation.y = (0.9 - ch.taunt_timer) * TAU * 1.2
		body_root.position.y += sin(ch.taunt_timer * PI / 0.9) * 0.4
	else:
		body_root.rotation.y = 0.0
		body_root.rotation.z = 0.0
	body_root.scale = body_root.scale.lerp(target_scale, 1.0 - exp(-18.0 * delta))

	# eyes: panic when something is about to hit them
	var eye_s := 1.6 if ch.panic else 1.0
	for p in pupils:
		p.scale = p.scale.lerp(Vector3.ONE * eye_s, 1.0 - exp(-20.0 * delta))
	jaw.scale = Vector3(0.24, 0.14 if ch.panic else 0.05, 0.12)

	# revive invulnerability flicker
	body_root.visible = ch.invuln_timer <= 0.0 or fmod(_t, 0.14) < 0.09


## Presentation: flash every part a solid color for a moment (impact frame).
func flash(color: Color, seconds: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(self, meshes)
	for mi in meshes:
		mi.material_overlay = mat
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func():
		for mi in meshes:
			if is_instance_valid(mi):
				mi.material_overlay = null)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_collect_meshes(c, out)


## Menu idle animation. excited = selected: hop and wave both arms.
func idle_pose(t: float, excited: bool) -> void:
	if body_root == null:
		return
	var sway := sin(t * 2.0)
	leg_l.rotation.x = 0.0
	leg_r.rotation.x = 0.0
	head.rotation.x = 0.0
	if excited:
		var wave := sin(t * 9.0) * 0.35
		arm_l.rotation = Vector3(0.0, 0.0, -2.5 - wave)
		arm_r.rotation = Vector3(0.0, 0.0, 2.5 - wave)
		body_root.position.y = absf(sin(t * 6.0)) * 0.14
		for p in pupils:
			p.scale = Vector3.ONE * 1.3
		jaw.scale = Vector3(0.24, 0.14, 0.12)
	else:
		arm_l.rotation = Vector3(0.15 * sway, 0.0, -0.2)
		arm_r.rotation = Vector3(-0.15 * sway, 0.0, 0.2)
		body_root.position.y = sin(t * 2.0) * 0.015
		for p in pupils:
			p.scale = Vector3.ONE
		jaw.scale = Vector3(0.24, 0.05, 0.12)
