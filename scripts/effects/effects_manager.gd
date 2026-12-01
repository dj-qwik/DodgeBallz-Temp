class_name EffectsManager
extends Node3D
## Cosmetic-only effects driven by match signals: ragdolls, detachable cartoon parts,
## blood/dust particles, floor splatter, catch bursts, slow motion and screen shake.
## Pools: 128 decals, 12 ragdoll/part bodies, 16 particle emitters (bible section 10).
## Ragdolls live on physics layer 2 and are never read by the simulation.

const MAX_DECALS := 128
const MAX_BODIES := 12
const MAX_EMITTERS := 16

var m: MatchController
var camera: MatchCamera
var violence_full := true
var slow_motion := true

var _decals: Array[MeshInstance3D] = []
var _decal_next := 0
var _bodies: Array[RigidBody3D] = []
var _emitters: Array[CPUParticles3D] = []
var _emitter_next := 0
var _blood_mat: StandardMaterial3D
var _decal_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _aim_marker: MeshInstance3D
var _slowmo_token := 0


func bind(p_match: MatchController, p_camera: MatchCamera) -> void:
	m = p_match
	camera = p_camera
	m.character_eliminated.connect(_on_eliminated)
	m.ball_caught.connect(_on_caught)
	m.ball_blocked.connect(_on_blocked)
	m.round_started.connect(func(_n): clear_carnage())
	m.ball_thrown.connect(_on_thrown)


func _ready() -> void:
	_rng.seed = 99
	_blood_mat = StandardMaterial3D.new()
	_blood_mat.albedo_color = Color(0.75, 0.02, 0.05)
	_blood_mat.roughness = 0.3
	_decal_mat = StandardMaterial3D.new()
	_decal_mat.albedo_color = Color(0.55, 0.0, 0.03, 0.9)
	_decal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_decal_mat.roughness = 0.2
	for i in MAX_EMITTERS:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.emitting = false
		p.amount = 48
		p.lifetime = 1.0
		p.explosiveness = 0.95
		p.spread = 55.0
		p.gravity = Vector3(0.0, -18.0, 0.0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 0.07
		p.mesh = bm
		p.local_coords = false
		add_child(p)
		_emitters.append(p)
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.55
	tor.outer_radius = 0.68
	tor.rings = 20
	_ring.mesh = tor
	_ring.scale = Vector3(1.0, 0.08, 1.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(1.0, 1.0, 0.3)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_aim_marker = MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = 0.25
	am.outer_radius = 0.32
	am.rings = 12
	_aim_marker.mesh = am
	_aim_marker.scale = Vector3(1.0, 0.1, 1.0)
	var amm := StandardMaterial3D.new()
	amm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amm.albedo_color = Color(1.0, 0.3, 0.2, 0.8)
	amm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amm.no_depth_test = true
	_aim_marker.material_override = amm
	_aim_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aim_marker)


func _process(_delta: float) -> void:
	if m == null:
		return
	var h := m.human_character
	# threat indicators and creature panic faces
	for c in m.characters:
		c.panic = false
		if not c.active:
			continue
		for b in m.balls:
			if b.state == Ball.State.LIVE and b.owner_team != c.team:
				var pr := ThreatPredictor.predict(b, c, 0.7)
				if pr.y < 0.5:
					c.panic = true
	if h != null and h.active:
		_ring.visible = true
		_ring.position = Vector3(h.position.x, 0.03, h.position.z)
		_ring_mat.albedo_color = Color(1.0, 0.15, 0.1) if h.panic else Color(1.0, 1.0, 0.3)
		var t := h.lock_target
		_aim_marker.visible = t != null and t.active
		if _aim_marker.visible:
			_aim_marker.position = Vector3(t.position.x, 0.05, t.position.z)
			var pulse := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012) if h.held_ball != null else 1.0
			_aim_marker.scale = Vector3(1.9 * pulse, 0.1, 1.9 * pulse)
	else:
		_ring.visible = false
		_aim_marker.visible = false


func _on_thrown(ch: DodgeballCharacter, b: Ball) -> void:
	if camera and b.tier >= 3:
		camera.add_trauma(0.08 * b.tier)


func _on_eliminated(ch: DodgeballCharacter, ball: Ball, tier: int, dir: Vector3, cause: StringName, from_pos: Vector3) -> void:
	if tier <= 0:
		return
	var power := float(tier)
	if cause == &"caught":
		power = 1.0
	_spawn_ragdoll(ch, from_pos, dir, power)
	var chest := from_pos + Vector3(0.0, ch.definition.height * 0.6, 0.0)
	_burst(chest, dir + Vector3.UP * 0.6, int(14 + power * 10), violence_full)
	if violence_full:
		for i in int(2 + power * 2):
			_decal(from_pos + dir * _rng.randf_range(0.3, 1.0 + power * 0.8) + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6)),
				_rng.randf_range(0.3, 0.6) + power * 0.12)
	if camera:
		camera.add_trauma(0.18 + 0.1 * power)
	if tier >= 4:
		_hit_stop(0.08)


func _on_caught(ch: DodgeballCharacter, _b: Ball, perfect: bool) -> void:
	_burst(ch.catch_center(), Vector3.UP, 18, false, Color(1.0, 1.0, 0.6))
	if camera:
		camera.add_trauma(0.12)
	if perfect and slow_motion:
		_slow_mo(0.3, 0.45)


func _on_blocked(ch: DodgeballCharacter, _b: Ball) -> void:
	_burst(ch.catch_center(), Vector3.UP, 10, false, Color(0.7, 0.9, 1.0))


func clear_carnage() -> void:
	for d in _decals:
		d.visible = false
	for b in _bodies:
		if is_instance_valid(b):
			b.queue_free()
	_bodies.clear()


func _spawn_ragdoll(ch: DodgeballCharacter, from_pos: Vector3, dir: Vector3, power: float) -> void:
	var def := ch.definition
	var body := RigidBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	body.mass = 3.0
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = def.hurt_radius
	cap.height = def.height
	shape.shape = cap
	body.add_child(shape)
	var vis := CharacterVisual.new()
	body.add_child(vis)
	vis.build(def, ch.team_color)
	vis.position = Vector3(0.0, -def.height * 0.5, 0.0)
	vis.set_knocked_out()
	add_child(body)
	body.global_position = from_pos + Vector3(0.0, def.height * 0.5 + 0.05, 0.0)
	body.rotation.y = ch.rotation.y
	var impulse := dir.normalized() * (4.0 + power * 3.2) + Vector3.UP * (2.5 + power * 1.6)
	body.linear_velocity = impulse
	body.angular_velocity = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (3.0 + power * 3.0)
	_track_body(body)
	if violence_full and power >= 4.0:
		vis.hide_part("nose")
		_spawn_part(body.global_position + Vector3.UP * def.height * 0.4, dir, def.nose_color, Vector3(0.24, 0.2, 0.32) * def.nose_scale.x)
		if power >= 5.0:
			vis.hide_part("arm_r")
			_spawn_part(body.global_position, dir.rotated(Vector3.UP, 0.8), def.body_color, Vector3(0.16, 0.6 * def.arm_scale, 0.16))
	var token := body.get_instance_id()
	get_tree().create_timer(5.0).timeout.connect(func():
		var o := instance_from_id(token)
		if o != null and is_instance_valid(o):
			(o as RigidBody3D).freeze = true)


func _spawn_part(pos: Vector3, dir: Vector3, color: Color, size: Vector3) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	body.mass = 0.3
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	mi.scale = size
	mi.material_override = CharacterVisual.flat_mat(color)
	body.add_child(mi)
	add_child(body)
	body.global_position = pos
	body.linear_velocity = dir.normalized() * _rng.randf_range(6.0, 10.0) + Vector3.UP * _rng.randf_range(5.0, 8.0)
	body.angular_velocity = Vector3(_rng.randf_range(-12, 12), _rng.randf_range(-12, 12), _rng.randf_range(-12, 12))
	_track_body(body)
	_burst(pos, Vector3.UP, 16, true)


func _track_body(body: RigidBody3D) -> void:
	_bodies.append(body)
	while _bodies.size() > MAX_BODIES:
		var old: RigidBody3D = _bodies.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func _burst(pos: Vector3, dir: Vector3, amount: int, blood: bool, tint: Color = Color.WHITE) -> void:
	var p := _emitters[_emitter_next]
	_emitter_next = (_emitter_next + 1) % MAX_EMITTERS
	p.global_position = pos
	p.direction = dir.normalized()
	p.amount = clampi(amount, 4, 64)
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 7.0
	if blood:
		(p.mesh as PrimitiveMesh).material = _blood_mat
		p.color = Color.WHITE
	else:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = tint
		(p.mesh as PrimitiveMesh).material = mat
	if not violence_full:
		var dust := StandardMaterial3D.new()
		dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dust.albedo_color = Color(1.0, 0.95, 0.5) if blood else tint
		(p.mesh as PrimitiveMesh).material = dust
	p.restart()
	p.emitting = true


func _decal(pos: Vector3, size: float) -> void:
	var d: MeshInstance3D
	if _decals.size() < MAX_DECALS:
		d = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		d.mesh = pm
		d.material_override = _decal_mat
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)
		_decals.append(d)
	else:
		d = _decals[_decal_next]
		_decal_next = (_decal_next + 1) % MAX_DECALS
	d.visible = true
	d.position = Vector3(pos.x, 0.02 + _rng.randf() * 0.004, pos.z)
	d.rotation.y = _rng.randf_range(0.0, TAU)
	d.scale = Vector3(size * _rng.randf_range(0.7, 1.4), 1.0, size)


func _slow_mo(scale: float, real_seconds: float) -> void:
	_slowmo_token += 1
	var token := _slowmo_token
	Engine.time_scale = scale
	get_tree().create_timer(real_seconds, true, false, true).timeout.connect(func():
		if token == _slowmo_token:
			Engine.time_scale = 1.0)


func _hit_stop(real_seconds: float) -> void:
	if Engine.time_scale < 1.0:
		return
	_slow_mo(0.05, real_seconds)
