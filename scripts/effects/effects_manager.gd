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
var _flash_rect: ColorRect
var _flash_tween: Tween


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
	var layer := CanvasLayer.new()
	layer.layer = 0 # above the 3D scene, below the HUD
	add_child(layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1, 1, 1, 0)
	layer.add_child(_flash_rect)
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


const POW_WORDS := [
	["BONK!", "BOP!", "THUD!"],
	["WHAM!", "THWACK!", "SMACK!"],
	["KA-BLAM!", "WALLOP!", "CRUNCH!"],
	["KA-BOOM!", "OBLITERATED!", "SPLATTERED!"],
	["DEVASTATED!", "ANNIHILATED!", "GOOD NIGHT!"],
]
const MAX_POWS := 6
const MAX_RINGS := 6

var _pows: Array[Label3D] = []
var _pow_next := 0
var _rings: Array[MeshInstance3D] = []
var _ring_next := 0


func _on_thrown(ch: DodgeballCharacter, b: Ball) -> void:
	_burst(ch.position + Vector3.UP * 0.1, -ch.facing + Vector3.UP * 0.3, 6 + b.tier * 3, false, Color(0.85, 0.75, 0.6))
	if camera == null:
		return
	if b.tier >= 3 or b.super_id != &"":
		camera.add_trauma(0.1 * b.tier)
		camera.punch(0.25 + 0.08 * b.tier, ch.facing)
	elif ch.is_human and b.tier >= 2:
		camera.punch(0.18, ch.facing)


func _on_eliminated(ch: DodgeballCharacter, ball: Ball, tier: int, dir: Vector3, cause: StringName, from_pos: Vector3) -> void:
	if tier <= 0:
		return
	var power := float(tier)
	if cause == &"caught":
		power = 1.0
	var chest := from_pos + Vector3(0.0, ch.definition.height * 0.6, 0.0)
	_spawn_ragdoll(ch, from_pos, dir, power)
	_burst(chest, dir + Vector3.UP * 0.6, int(16 + power * 12), violence_full)
	_burst(chest, Vector3.UP, 10 + int(power * 4), false, Color(1.0, 1.0, 0.85))
	_shockwave(chest, 2.4 + power * 0.8, Color(1.0, 0.95, 0.7))
	_shockwave(from_pos + Vector3.UP * 0.05, 1.6 + power * 0.6, Color(1.0, 0.6, 0.3))
	var ours := ch.team == 0
	_screen_flash(Color(1.0, 0.15, 0.1) if ours else Color(1.0, 1.0, 0.92), 0.28 + 0.1 * power)
	if cause == &"caught":
		_pow_text(chest, "OUT!", 1.0, Color(1.0, 0.9, 0.3))
	else:
		var words: Array = POW_WORDS[clampi(tier - 1, 0, 4)]
		_pow_text(chest, words[_rng.randi() % words.size()], 0.9 + power * 0.22, Color(1.0, 0.25 + 0.1 * (5 - power), 0.1))
	if violence_full:
		for i in int(3 + power * 2):
			_decal(from_pos + dir * _rng.randf_range(0.3, 1.2 + power * 0.9) + Vector3(_rng.randf_range(-0.7, 0.7), 0.0, _rng.randf_range(-0.7, 0.7)),
				_rng.randf_range(0.35, 0.65) + power * 0.14)
	if camera:
		camera.add_trauma(0.45 + 0.12 * power)
		camera.punch(0.55 + 0.1 * power, dir)
	# freeze-frame on every hit, longer for bigger ones, then a slow-mo tail on big hits
	_impact_time(power)


func _on_caught(ch: DodgeballCharacter, _b: Ball, perfect: bool) -> void:
	var at := ch.catch_center()
	_burst(at, Vector3.UP, 22, false, Color(1.0, 1.0, 0.6))
	_shockwave(at, 1.4 if perfect else 0.9, Color(0.5, 1.0, 0.6))
	_pow_text(at, "PERFECT!" if perfect else "SNAGGED!", 1.1 if perfect else 0.85, Color(0.4, 1.0, 0.5))
	if camera:
		camera.add_trauma(0.18)
		camera.punch(0.3 if perfect else 0.18)
	if perfect and slow_motion:
		_slow_mo(0.3, 0.45)
	else:
		_hit_stop(0.05)


func _on_blocked(ch: DodgeballCharacter, _b: Ball) -> void:
	var at := ch.catch_center()
	_burst(at, Vector3.UP, 14, false, Color(0.7, 0.9, 1.0))
	_shockwave(at, 0.9, Color(0.6, 0.85, 1.0))
	_pow_text(at, "DENIED!", 0.8, Color(0.6, 0.85, 1.0))
	if camera:
		camera.punch(0.2)
	_hit_stop(0.04)


## Comic-book impact word that pops, rises and fades.
func _pow_text(pos: Vector3, text: String, size: float, color: Color) -> void:
	var l: Label3D
	if _pows.size() < MAX_POWS:
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 96
		l.outline_size = 28
		l.outline_modulate = Color(0.05, 0.02, 0.02)
		l.pixel_size = 0.013
		add_child(l)
		_pows.append(l)
	else:
		l = _pows[_pow_next]
		_pow_next = (_pow_next + 1) % MAX_POWS
	l.text = text
	l.modulate = color
	l.position = pos + Vector3(0.0, 0.8, 0.0)
	l.rotation = Vector3(0.0, 0.0, _rng.randf_range(-0.25, 0.25))
	l.scale = Vector3.ONE * 0.2
	l.visible = true
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(l, "scale", Vector3.ONE * size * 1.25, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE * size, 0.08)
	tw.parallel().tween_property(l, "position", l.position + Vector3.UP * 0.9, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func(): l.visible = false)


## Expanding flat ring on the floor/air at an impact.
func _shockwave(pos: Vector3, size: float, color: Color) -> void:
	var r: MeshInstance3D
	if _rings.size() < MAX_RINGS:
		r = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.85
		t.outer_radius = 1.0
		t.rings = 24
		t.ring_segments = 4
		r.mesh = t
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r.material_override = mat
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		_rings.append(r)
	else:
		r = _rings[_ring_next]
		_ring_next = (_ring_next + 1) % MAX_RINGS
	var m3 := r.material_override as StandardMaterial3D
	m3.albedo_color = color
	r.position = pos
	r.visible = true
	r.scale = Vector3(0.15, 0.15, 0.15)
	r.rotation = Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.3, 0.3))
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(r, "scale", Vector3(size, size * 0.3, size), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(m3, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(func(): r.visible = false)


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
	vis.flash(Color.WHITE, 0.12)
	body.global_position = from_pos + Vector3(0.0, def.height * 0.5 + 0.05, 0.0)
	body.rotation.y = ch.rotation.y
	var impulse := dir.normalized() * (6.0 + power * 4.2) + Vector3.UP * (3.5 + power * 2.0)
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
	_time_sequence([[scale, real_seconds]])


## Runs [[time_scale, real_seconds], ...] in order, then returns to normal speed.
## A newer sequence cancels an older one.
func _time_sequence(steps: Array) -> void:
	_slowmo_token += 1
	var token := _slowmo_token
	for s in steps:
		if token != _slowmo_token:
			return
		Engine.time_scale = s[0]
		await get_tree().create_timer(s[1], true, false, true).timeout
	if token == _slowmo_token:
		Engine.time_scale = 1.0


func _hit_stop(real_seconds: float) -> void:
	if Engine.time_scale < 1.0:
		return
	_slow_mo(0.02, real_seconds)


## Freeze frame, then (for big hits) a short slow-motion tail.
func _impact_time(power: float) -> void:
	var steps: Array = [[0.02, 0.09 + 0.04 * power]]
	if power >= 3.0:
		steps.append([0.3, 0.12 + 0.05 * power])
	_time_sequence(steps)


## Full-screen color flash (presentation only).
func _screen_flash(color: Color, strength: float) -> void:
	if _flash_rect == null:
		return
	if camera != null:
		strength *= camera.shake_scale # "Screen shake" setting also turns off flashes
	_flash_rect.color = Color(color.r, color.g, color.b, clampf(strength, 0.0, 0.85))
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.set_ignore_time_scale(true)
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, 0.22 + strength * 0.2).set_ease(Tween.EASE_OUT)
