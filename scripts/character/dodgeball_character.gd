class_name DodgeballCharacter
extends Node3D
## Gameplay character. The simulation is deterministic and is driven by MatchController.step();
## visuals read this state but never feed back into it.

var definition: CharacterDefinition
var rules: MatchRules
var team := 0
var slot := 0
var char_id := 0
var team_color := Color.WHITE
var ai_brain: AIBrain = null
var is_human := false

# lifecycle
var active := true
var eliminated_at := -1.0
var bench_spot := Vector3.ZERO
var bench_reveal_timer := 0.0
var invuln_timer := 0.0

# locomotion
var velocity := Vector3.ZERO
var facing := Vector3.RIGHT
var aim_point := Vector3.ZERO
var lock_target: DodgeballCharacter = null
var on_ground := true
var sprinting := false
var sprint_jump := false
var time_since_apex := -1.0
var dodge_timer := 0.0
var dodge_cooldown := 0.0
var dodge_dir := Vector3.ZERO

# combat
var held_ball: Ball = null
var charging := false
var charge_time := 0.0
var hold_time := 0.0
var stall_warned := false
var rhythm_hits := 0
var rhythm_consumed: Array[bool] = [false, false, false]
var rhythm_hold_mode := false
var catch_timer := 0.0
var catch_elapsed := 0.0
var catch_lockout := 0.0
var block_timer := 0.0
var meter := 0.0
var stance_timer := 0.0
var prev_throw_held := false

# presentation-only timers
var throw_anim := 0.0
var catch_anim := 0.0
var taunt_timer := 0.0
var panic := false

var stats: Dictionary = {}

var visual: CharacterVisual
var name_label: Label3D


func setup(def: CharacterDefinition, p_rules: MatchRules, p_team: int, p_slot: int, p_id: int, p_color: Color) -> void:
	definition = def
	rules = p_rules
	team = p_team
	slot = p_slot
	char_id = p_id
	team_color = p_color
	name = "%s_T%d" % [def.display_name, p_team]
	facing = Vector3(-side_sign(), 0.0, 0.0)
	bench_spot = Vector3(side_sign() * (2.2 + slot * 1.7), 0.0, -(rules.court_half_width + 1.3))
	reset_stats()


func reset_stats() -> void:
	stats = {"throws": 0, "hits": 0, "catches": 0, "outs": 0, "perfect_drives": 0}


func reset_for_round(spawn: Vector3) -> void:
	active = true
	eliminated_at = -1.0
	bench_reveal_timer = 0.0
	invuln_timer = 0.0
	position = spawn
	velocity = Vector3.ZERO
	facing = Vector3(-side_sign(), 0.0, 0.0)
	aim_point = position + facing * 5.0
	on_ground = true
	sprinting = false
	sprint_jump = false
	dodge_timer = 0.0
	dodge_cooldown = 0.0
	held_ball = null
	charging = false
	charge_time = 0.0
	hold_time = 0.0
	stall_warned = false
	catch_timer = 0.0
	catch_lockout = 0.0
	block_timer = 0.0
	stance_timer = 0.0
	prev_throw_held = false


# --- derived values -----------------------------------------------------------

## -1 for team 0 (plays on x < 0), +1 for team 1.
func side_sign() -> float:
	return -1.0 if team == 0 else 1.0


func right_dir() -> Vector3:
	return Vector3(-facing.z, 0.0, facing.x)


func jump_velocity() -> float:
	var h := rules.jump_height * (0.9 + 0.02 * definition.agility)
	return sqrt(2.0 * rules.char_gravity * h)


func full_charge_time() -> float:
	return rules.full_charge_time * definition.charge_time_factor()


func catch_window() -> float:
	return rules.catch_window * definition.catch_factor()


func perfect_catch_window() -> float:
	return rules.perfect_catch_window * definition.catch_factor()


func catch_radius() -> float:
	return rules.catch_radius * (0.85 + 0.03 * definition.catch_skill)


func is_dodging() -> bool:
	return dodge_timer > 0.0


func hurt_radius() -> float:
	return definition.hurt_radius * (rules.dodge_radius_scale if is_dodging() else 1.0)


func hurt_bottom() -> Vector3:
	return position + Vector3(0.0, 0.1, 0.0)


func hurt_top() -> Vector3:
	var h := definition.height * (rules.dodge_height_scale if is_dodging() else 1.0)
	return position + Vector3(0.0, maxf(h - hurt_radius(), 0.2), 0.0)


func chest() -> Vector3:
	return position + Vector3(0.0, definition.height * 0.6, 0.0)


func catch_center() -> Vector3:
	return position + facing * rules.catch_reach + Vector3(0.0, definition.height * 0.6, 0.0)


func throw_origin() -> Vector3:
	return position + facing * 0.45 + Vector3(0.0, definition.height * 0.8, 0.0)


func hand_position() -> Vector3:
	if charging:
		return position - facing * 0.3 + right_dir() * 0.35 + Vector3(0.0, definition.height * 0.95, 0.0)
	return position + facing * 0.4 + right_dir() * 0.28 + Vector3(0.0, definition.height * 0.62, 0.0)


func can_catch() -> bool:
	return catch_timer > 0.0 and held_ball == null and not is_dodging()


func can_block() -> bool:
	return block_timer > 0.0 and held_ball != null


func near_apex(half_window: float) -> bool:
	if on_ground:
		return false
	if velocity.y > 0.0:
		return velocity.y / rules.char_gravity <= half_window
	return time_since_apex >= 0.0 and time_since_apex <= half_window


func rhythm_beat_time(k: int) -> float:
	return rules.rhythm_beat_interval * float(k + 1)


# --- simulation ---------------------------------------------------------------

func step(cmd: CharacterCommand, dt: float, m: MatchController, frozen: bool) -> void:
	invuln_timer = maxf(0.0, invuln_timer - dt)
	dodge_cooldown = maxf(0.0, dodge_cooldown - dt)
	dodge_timer = maxf(0.0, dodge_timer - dt)
	catch_lockout = maxf(0.0, catch_lockout - dt)
	stance_timer = maxf(0.0, stance_timer - dt)
	if not active:
		return
	_step_movement(cmd, dt, m, frozen)
	if frozen:
		prev_throw_held = cmd.throw_held
		catch_timer = 0.0
		block_timer = 0.0
		return
	_step_actions(cmd, dt, m)


func _step_movement(cmd: CharacterCommand, dt: float, m: MatchController, frozen: bool) -> void:
	var move := Vector3(cmd.move.x, 0.0, cmd.move.y)
	if move.length() > 1.0:
		move = move.normalized()
	if frozen:
		move = Vector3.ZERO
	if dodge_timer > 0.0:
		velocity.x = dodge_dir.x * rules.dodge_speed
		velocity.z = dodge_dir.z * rules.dodge_speed
	else:
		sprinting = cmd.sprint and move.length() > 0.3 and not frozen
		var top := (rules.sprint_speed if sprinting else rules.walk_speed) * definition.speed_factor()
		if charging:
			top *= rules.charge_move_mult
		if stance_timer > 0.0:
			top *= 0.6
		var target := move * top
		var accel := rules.ground_accel if on_ground else rules.air_accel
		velocity.x = move_toward(velocity.x, target.x, accel * dt)
		velocity.z = move_toward(velocity.z, target.z, accel * dt)

	if not frozen and cmd.jump and on_ground and dodge_timer <= 0.0:
		velocity.y = jump_velocity()
		on_ground = false
		sprint_jump = sprinting
		time_since_apex = -1.0
		m.emit_cue(&"jump", position, 1.0, self)

	if not on_ground:
		var prev_vy := velocity.y
		velocity.y -= rules.char_gravity * dt
		if prev_vy > 0.0 and velocity.y <= 0.0:
			time_since_apex = 0.0
		elif time_since_apex >= 0.0:
			time_since_apex += dt

	position += velocity * dt
	if position.y <= 0.0:
		position.y = 0.0
		velocity.y = 0.0
		if not on_ground:
			on_ground = true
			sprint_jump = false
	m.clamp_to_court(self)

	lock_target = m.character_by_id(cmd.target_id)
	if lock_target != null and (not lock_target.active or lock_target.team == team):
		lock_target = null
	var want := facing
	if lock_target != null:
		aim_point = lock_target.chest()
		want = ThrowMath.flat(aim_point - position)
	elif cmd.has_aim:
		aim_point = cmd.aim_point
		want = ThrowMath.flat(aim_point - position)
	else:
		if move.length() > 0.1:
			want = move
		aim_point = position + facing * 6.0 + Vector3.UP
	if want.length() > 0.15:
		facing = _turn_toward(facing, want.normalized(), rules.turn_speed * dt)

	if not frozen and cmd.dodge and dodge_cooldown <= 0.0 and dodge_timer <= 0.0 and on_ground:
		dodge_dir = move.normalized() if move.length() > 0.2 else right_dir()
		dodge_timer = rules.dodge_duration
		dodge_cooldown = rules.dodge_cooldown * definition.agility_factor()
		m.emit_cue(&"dodge", position, 1.0, self)

	rotation.y = atan2(-facing.x, -facing.z)


## Rotates a flat unit vector toward another by at most max_angle radians.
static func _turn_toward(from: Vector3, to: Vector3, max_angle: float) -> Vector3:
	var a := atan2(from.x, from.z)
	var b := atan2(to.x, to.z)
	var diff := wrapf(b - a, -PI, PI)
	var na := a + clampf(diff, -max_angle, max_angle)
	return Vector3(sin(na), 0.0, cos(na))


func _step_actions(cmd: CharacterCommand, dt: float, m: MatchController) -> void:
	if cmd.taunt and on_ground and taunt_timer <= 0.0:
		taunt_timer = 0.9
		m.emit_cue(&"taunt", position, 1.0, self)

	# Lunchbox's Return to Sender: catch button with a full meter starts the stance
	if cmd.catch_pressed and rules.auto_super and meter >= 1.0 and held_ball == null \
			and definition.super_id == &"return_to_sender":
		m.activate_stance(self)
	# catch (empty hands) or block (holding a ball)
	if cmd.catch_pressed and not is_dodging() and catch_lockout <= 0.0:
		if held_ball != null:
			if block_timer <= 0.0:
				block_timer = rules.block_window
				catch_anim = 0.3
		elif catch_timer <= 0.0:
			catch_timer = catch_window()
			catch_elapsed = 0.0
			catch_anim = 0.3
	if catch_timer > 0.0:
		catch_elapsed += dt
		catch_timer -= dt
		if catch_timer <= 0.0:
			catch_timer = 0.0
			catch_lockout = rules.catch_lockout
	if block_timer > 0.0:
		block_timer -= dt
		if block_timer <= 0.0:
			block_timer = 0.0
			catch_lockout = rules.catch_lockout

	# Return to Sender is a stance and does not need a ball
	if cmd.super_pressed and meter >= 1.0 and definition.super_id == &"return_to_sender":
		m.activate_stance(self)

	var throw_pressed := cmd.throw_held and not prev_throw_held
	prev_throw_held = cmd.throw_held
	if held_ball == null:
		charging = false
		if cmd.pickup or throw_pressed:
			m.try_pickup(self)
		elif rules.auto_pickup and not is_dodging():
			m.try_pickup(self, rules.auto_pickup_radius)
		return

	if cmd.super_pressed and meter >= 1.0 and definition.super_id != &"return_to_sender":
		m.throw_super(self)
		return
	if cmd.pass_pressed and not charging:
		m.try_pass(self)
		return
	if throw_pressed and not charging:
		if held_ball.rush_restricted:
			m.notify_restricted(self)
		else:
			charging = true
			charge_time = 0.0
			rhythm_hits = 0
			rhythm_consumed = [false, false, false]
	if charging:
		var prev := charge_time
		charge_time += dt
		_step_rhythm(cmd, prev, m)
		var forced := rules.max_hold_charge > 0.0 and charge_time >= rules.max_hold_charge
		if not cmd.throw_held or forced:
			m.throw_ball(self)


func _step_rhythm(cmd: CharacterCommand, prev: float, m: MatchController) -> void:
	if not rules.rhythm_enabled:
		return
	for k in 3:
		var beat := rhythm_beat_time(k)
		if prev < beat and charge_time >= beat:
			m.emit_cue(&"beat", position, float(k), self)
			if rhythm_hold_mode and not rhythm_consumed[k]:
				rhythm_consumed[k] = true
				if cmd.rhythm_held:
					rhythm_hits += 1
					m.emit_cue(&"beat_hit", position, float(k), self)
	if rhythm_hold_mode or not cmd.rhythm_pressed:
		return
	for k in 3:
		if rhythm_consumed[k]:
			continue
		var beat := rhythm_beat_time(k)
		if charge_time > beat + rules.rhythm_tolerance:
			continue # this beat already passed: missed, no penalty
		if absf(charge_time - beat) <= rules.rhythm_tolerance:
			rhythm_consumed[k] = true
			rhythm_hits += 1
			m.emit_cue(&"beat_hit", position, float(k), self)
		break


# --- presentation ---------------------------------------------------------------

func _ready() -> void:
	visual = CharacterVisual.new()
	add_child(visual)
	visual.build(definition, team_color)
	name_label = Label3D.new()
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.font_size = 40
	name_label.outline_size = 12
	name_label.pixel_size = 0.004
	name_label.position = Vector3(0.0, definition.height + 0.5, 0.0)
	add_child(name_label)


func _process(delta: float) -> void:
	if visual == null:
		return
	throw_anim = maxf(0.0, throw_anim - delta)
	catch_anim = maxf(0.0, catch_anim - delta)
	taunt_timer = maxf(0.0, taunt_timer - delta)
	bench_reveal_timer = maxf(0.0, bench_reveal_timer - delta)
	visible = active or bench_reveal_timer <= 0.0
	visual.animate(self, delta)
	if is_human and active:
		name_label.text = "▼ %s" % definition.display_name.to_upper()
		name_label.modulate = Color(1.0, 1.0, 0.4)
	else:
		name_label.text = definition.display_name
		name_label.modulate = team_color if active else Color(0.6, 0.6, 0.6)
