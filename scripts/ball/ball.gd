class_name Ball
extends Node3D
## Ball state + visuals. Stepping (swept collision, contacts) is done by MatchController so
## that all balls resolve deterministically in one batch per tick.

enum State { NEUTRAL, LOOSE, HELD, PASSING, LIVE, DEAD }

const TIER_COLORS := [
	Color(0.85, 0.12, 0.1), Color(1.0, 1.0, 1.0), Color(1.0, 0.9, 0.3),
	Color(1.0, 0.55, 0.1), Color(1.0, 0.15, 0.15), Color(1.0, 0.2, 1.0),
]

var ball_id := 0
var state: State = State.NEUTRAL
var velocity := Vector3.ZERO
var base_radius := 0.2
var radius := 0.2
var gravity := 6.0
var holder: DodgeballCharacter = null
var thrower: DodgeballCharacter = null
var owner_team := -1
var pass_receiver: DodgeballCharacter = null
var rush_restricted := false
var is_temporary := false
var remove_me := false
var tier := 1
var super_id: StringName = &""
var perfect_drive := false
var throw_speed := 0.0
var live_time := 0.0
var idle_time := 0.0
var pickup_block: DodgeballCharacter = null ## creature that may not re-grab this ball yet
var pickup_block_time := 0.0
var curve_target := Vector3.ZERO
var curve_accel := 0.0
var pierce_left := 0
var requires_perfect_catch := false
var ignore: Array[DodgeballCharacter] = []
var near_missed: Array[DodgeballCharacter] = []

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _trail: CPUParticles3D
var _trail_mat: StandardMaterial3D
var _spin := 0.0
var _squash := 0.0
var _squash_normal := Vector3.UP
var _wobble_t := 0.0
var _yaw := 0.0

const STRETCH_START := 14.0 ## m/s where the ball starts to stretch
const STRETCH_FULL := 42.0 ## m/s at full stretch
const STRETCH_MAX := 1.6 ## extra length at full stretch (2.6x long)


func is_collectible() -> bool:
	return not is_temporary and (state == State.NEUTRAL or state == State.LOOSE or state == State.DEAD)


func is_dangerous() -> bool:
	return state == State.LIVE


func reset_neutral(pos: Vector3) -> void:
	state = State.NEUTRAL
	position = pos
	velocity = Vector3.ZERO
	holder = null
	thrower = null
	owner_team = -1
	pass_receiver = null
	radius = base_radius
	tier = 1
	super_id = &""
	curve_accel = 0.0
	pierce_left = 0
	idle_time = 0.0
	ignore.clear()
	near_missed.clear()


func launch(origin: Vector3, vel: Vector3, by: DodgeballCharacter, p_tier: int, p_gravity: float) -> void:
	state = State.LIVE
	position = origin
	velocity = vel
	thrower = by
	owner_team = by.team
	holder = null
	pass_receiver = null
	tier = p_tier
	gravity = p_gravity
	live_time = 0.0
	super_id = &""
	perfect_drive = false
	curve_accel = 0.0
	pierce_left = 0
	requires_perfect_catch = false
	radius = base_radius
	rush_restricted = false
	ignore.clear()
	near_missed.clear()


func make_dead(new_velocity: Vector3) -> void:
	state = State.DEAD
	velocity = new_velocity
	radius = base_radius
	curve_accel = 0.0
	if is_temporary:
		remove_me = true


# --- presentation -----------------------------------------------------------

func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_mesh.mesh = sphere
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = TIER_COLORS[0]
	_mat.roughness = 0.6
	_mesh.material_override = _mat
	add_child(_mesh)

	_trail = CPUParticles3D.new()
	_trail.amount = 24
	_trail.lifetime = 0.25
	_trail.local_coords = false
	_trail.emitting = false
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.0
	_trail.initial_velocity_max = 0.2
	_trail.scale_amount_min = 0.6
	_trail.scale_amount_max = 1.0
	var tm := SphereMesh.new()
	tm.radius = 0.14
	tm.height = 0.28
	tm.radial_segments = 6
	tm.rings = 3
	_trail_mat = StandardMaterial3D.new()
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.albedo_color = Color(1, 1, 1, 0.5)
	tm.material = _trail_mat
	_trail.mesh = tm
	add_child(_trail)


func _process(delta: float) -> void:
	if _mesh == null:
		return

	var live := state == State.LIVE
	_trail.emitting = live
	if live:
		var c: Color = TIER_COLORS[clampi(tier, 0, 5)]
		_trail_mat.albedo_color = Color(c.r, c.g, c.b, 0.45)
		_mat.emission_enabled = tier >= 3
		_mat.emission = c
		_mat.emission_energy_multiplier = 0.6 * tier
	else:
		_mat.emission_enabled = state == State.HELD and rush_restricted == false and holder != null and holder.meter >= 1.0
		_mat.emission = Color(1.0, 0.3, 1.0)
	_squash = maxf(0.0, _squash - delta * 6.0)
	var speed := velocity.length()
	if live and speed > STRETCH_START:
		# comic speed-stretch: an oval along the flight path, volume roughly preserved
		var k := clampf((speed - STRETCH_START) / (STRETCH_FULL - STRETCH_START), 0.0, 1.0)
		var length := 1.0 + k * STRETCH_MAX + sin(_wobble_t * 40.0) * 0.06 * k
		var width := 1.0 / sqrt(length)
		_wobble_t += delta
		var dir := velocity / speed
		var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		_mesh.basis = Basis.looking_at(dir, up) * Basis.from_scale(Vector3(width, width, length) * radius)
		return
	if _squash > 0.0:
		# pancake on impact, flattened against the surface it hit
		var s := _squash
		var n := _squash_normal
		var side := Vector3.RIGHT if absf(n.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var b := Basis.looking_at(n, side)
		_mesh.basis = b * Basis.from_scale(Vector3(1.0 + 0.5 * s, 1.0 + 0.5 * s, 1.0 - 0.55 * s) * radius)
		return
	# cheap roll so balls feel physical
	var v := Vector2(velocity.x, velocity.z)
	if v.length() > 0.1:
		_spin += v.length() * delta / maxf(radius, 0.05)
		_yaw = atan2(v.x, v.y)
	_mesh.basis = Basis.from_euler(Vector3(_spin, _yaw, 0.0)).scaled(Vector3.ONE * radius)


## Presentation only: squash the ball flat against a surface (normal points away from it).
func squash(normal: Vector3, amount: float = 1.0) -> void:
	_squash = clampf(amount, 0.0, 1.0)
	_squash_normal = normal.normalized() if normal.length() > 0.01 else Vector3.UP
