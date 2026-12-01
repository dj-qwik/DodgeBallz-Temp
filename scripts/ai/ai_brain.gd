class_name AIBrain
extends RefCounted
## Utility-style AI that emits the same CharacterCommand a human would.
## Difficulty changes reaction delay and judgment, never hidden information or input access.

enum Goal { IDLE, SEEK_BALL, CARRY_BACK, ATTACK, POSITION }

const REACTION := [0.42, 0.26, 0.16]
const THINK := [0.6, 0.36, 0.22]
const CATCH_BASE := [0.08, 0.2, 0.32]
const DODGE_BASE := [0.35, 0.6, 0.85]
const DRIVE_CHANCE := [0.02, 0.1, 0.2]
const CATCH_LATEST := [0.32, 0.24, 0.2]
const RELEASE_ERR := [0.16, 0.11, 0.07]
const RHYTHM_SKILL := [0.0, 0.35, 0.7]

var difficulty := 1
var dummy := false
var rng := RandomNumberGenerator.new()
var goal: Goal = Goal.IDLE
var think_timer := 0.0
var target_ball: Ball = null
var target_enemy: DodgeballCharacter = null
var move_spot := Vector3.ZERO
var charge_goal := 0.3
var use_drive := false
var drive_jumped := false
var throw_holding := false
var hold_patience := 1.0
var super_tried := false
var plans: Dictionary = {}
var stuck_timer := 0.0
var stuck_anchor := Vector3.ZERO
var strafe := 1.0
var strafe_timer := 0.0


func setup(seed_value: int, p_difficulty: int, p_dummy: bool) -> void:
	rng.seed = seed_value
	difficulty = clampi(p_difficulty, 0, 2)
	dummy = p_dummy


func reset() -> void:
	goal = Goal.IDLE
	think_timer = 0.0
	target_ball = null
	target_enemy = null
	throw_holding = false
	use_drive = false
	drive_jumped = false
	plans.clear()
	stuck_timer = 0.0


func get_command(ch: DodgeballCharacter, m: MatchController, dt: float) -> CharacterCommand:
	var cmd := CharacterCommand.new()
	if ch.held_ball == null:
		throw_holding = false
		drive_jumped = false
	think_timer -= dt
	strafe_timer -= dt
	if strafe_timer <= 0.0:
		if rng.randf() < 0.5:
			strafe = -strafe
		strafe_timer = rng.randf_range(0.6, 1.6)
	if think_timer <= 0.0 or _goal_invalid(ch, m):
		_think(ch, m)
		think_timer = float(THINK[difficulty]) * rng.randf_range(0.75, 1.25)
	if m.phase == MatchController.Phase.COUNTDOWN:
		cmd.has_aim = true
		cmd.aim_point = Vector3(0.0, 1.0, ch.position.z)
		return cmd
	_execute(ch, m, cmd, dt)
	_react_to_threats(ch, m, cmd)
	_update_stuck(ch, dt)
	return cmd


func _goal_invalid(ch: DodgeballCharacter, m: MatchController) -> bool:
	match goal:
		Goal.SEEK_BALL:
			return ch.held_ball != null or target_ball == null or not target_ball.is_collectible() \
				or not _reachable(ch, m, target_ball)
		Goal.ATTACK:
			return ch.held_ball == null
		Goal.CARRY_BACK:
			return ch.held_ball == null or not ch.held_ball.rush_restricted
		Goal.POSITION:
			return ch.held_ball != null
	return true


func _think(ch: DodgeballCharacter, m: MatchController) -> void:
	var side := m.side_sign(ch.team)
	if ch.held_ball != null:
		if ch.held_ball.rush_restricted:
			goal = Goal.CARRY_BACK
			move_spot = Vector3(side * (m.rules.activation_line + 1.2), 0.0, ch.position.z)
		elif goal != Goal.ATTACK:
			_plan_attack(ch, m)
		elif target_enemy == null or not target_enemy.active:
			target_enemy = _pick_target(ch, m)
		return
	m.release_claims(ch)
	target_ball = _find_ball(ch, m)
	if target_ball != null:
		goal = Goal.SEEK_BALL
		m.claims[target_ball.ball_id] = ch
		return
	if dummy:
		goal = Goal.POSITION
		var hl := m.rules.court_half_length
		var hw := m.rules.court_half_width
		move_spot = Vector3(side * hl * rng.randf_range(0.33, 0.83), 0.0, hw * rng.randf_range(-0.75, 0.75))
		return
	goal = Goal.POSITION
	var hl := m.rules.court_half_length
	var depth := hl * (0.72 if _enemy_with_ball(ch, m) != null else 0.5)
	var lanes := [0.0, -0.6 * m.rules.court_half_width, 0.6 * m.rules.court_half_width]
	move_spot = Vector3(side * (depth + rng.randf_range(-1.0, 1.5)), 0.0,
		float(lanes[ch.slot % 3]) + rng.randf_range(-1.0, 1.0))


func _plan_attack(ch: DodgeballCharacter, m: MatchController) -> void:
	goal = Goal.ATTACK
	target_enemy = _pick_target(ch, m)
	throw_holding = false
	drive_jumped = false
	super_tried = false
	use_drive = rng.randf() < float(DRIVE_CHANCE[difficulty])
	if use_drive:
		charge_goal = 99.0
	elif rng.randf() < 0.45:
		charge_goal = rng.randf_range(0.03, 0.1)
	else:
		charge_goal = rng.randf_range(0.45, 1.05) * ch.full_charge_time()
	hold_patience = rng.randf_range(1.5, 3.8)
	if dummy:
		use_drive = false
		charge_goal = 0.05
		hold_patience = rng.randf_range(1.5, 3.0)
	var side := m.side_sign(ch.team)
	var tz := target_enemy.position.z if target_enemy != null else 0.0
	var lim := m.rules.court_half_width - 1.0
	move_spot = Vector3(side * m.rules.court_half_length * rng.randf_range(0.42, 0.72), 0.0, clampf(tz + rng.randf_range(-2.5, 2.5), -lim, lim))


func _pick_target(ch: DodgeballCharacter, m: MatchController) -> DodgeballCharacter:
	var best: DodgeballCharacter = null
	var best_score := INF
	for e in m.characters:
		if not e.active or e.team == ch.team:
			continue
		var score := e.position.distance_to(ch.position) + rng.randf_range(0.0, 4.0)
		if e.is_dodging():
			score += 6.0
		if e.invuln_timer > 0.0:
			score += 8.0
		if score < best_score:
			best_score = score
			best = e
	return best


func _reachable(ch: DodgeballCharacter, m: MatchController, b: Ball) -> bool:
	return m.side_sign(ch.team) * b.position.x >= -0.6


func _find_ball(ch: DodgeballCharacter, m: MatchController) -> Ball:
	var best: Ball = null
	var best_d := INF
	for b in m.balls:
		if not b.is_collectible() or not _reachable(ch, m, b):
			continue
		var d := ThrowMath.flat(b.position - ch.position).length()
		if m.claims.has(b.ball_id):
			var other: DodgeballCharacter = m.claims[b.ball_id]
			if other != ch and other.active and other.held_ball == null:
				if d > ThrowMath.flat(b.position - other.position).length() - 2.0:
					continue
		if d < best_d:
			best_d = d
			best = b
	return best


func _enemy_with_ball(ch: DodgeballCharacter, m: MatchController) -> DodgeballCharacter:
	for e in m.characters:
		if e.active and e.team != ch.team and e.held_ball != null:
			return e
	return null


func _execute(ch: DodgeballCharacter, m: MatchController, cmd: CharacterCommand, dt: float) -> void:
	match goal:
		Goal.SEEK_BALL:
			if target_ball == null:
				return
			var d := ThrowMath.flat(target_ball.position - ch.position).length()
			_move_toward(cmd, ch, target_ball.position, d > 2.5)
			if d <= m.rules.pickup_radius * 0.85:
				cmd.pickup = true
		Goal.CARRY_BACK:
			_move_toward(cmd, ch, move_spot, true)
		Goal.ATTACK:
			_execute_attack(ch, m, cmd, dt)
		Goal.POSITION:
			if ThrowMath.flat(move_spot - ch.position).length() > 0.6:
				_move_toward(cmd, ch, move_spot, false)
				cmd.move *= 0.75
			else:
				cmd.move = Vector2(0.0, strafe * 0.35)
			var e := _enemy_with_ball(ch, m)
			if e != null:
				cmd.has_aim = true
				cmd.aim_point = e.position + Vector3.UP


func _execute_attack(ch: DodgeballCharacter, m: MatchController, cmd: CharacterCommand, dt: float) -> void:
	if target_enemy == null or not target_enemy.active:
		target_enemy = _pick_target(ch, m)
		if target_enemy == null:
			return
	var dist := ThrowMath.flat(target_enemy.position - ch.position).length()
	cmd.has_aim = true
	cmd.aim_point = target_enemy.chest() + ThrowMath.flat(target_enemy.velocity) * (dist / 22.0) * 0.6
	if ch.meter >= 1.0 and not super_tried and ch.definition.super_id != &"return_to_sender":
		super_tried = true
		cmd.super_pressed = true
		return
	if not throw_holding:
		var d := ThrowMath.flat(move_spot - ch.position).length()
		if not use_drive and ch.hold_time < hold_patience:
			# wait for an opening: walk to the throwing spot, then shuffle side to side
			if d > 0.7:
				_move_toward(cmd, ch, move_spot, d > 2.5)
			else:
				cmd.move = Vector2(0.0, strafe * 0.5)
			return
		cmd.throw_held = true
		throw_holding = true
		return
	cmd.throw_held = true
	if use_drive:
		_move_toward(cmd, ch, Vector3(0.0, 0.0, ch.position.z), true)
		if not drive_jumped and ch.on_ground and absf(ch.position.x) < 3.4 \
				and ch.charge_time >= ch.full_charge_time() * 0.9:
			cmd.jump = true
			drive_jumped = true
		elif drive_jumped:
			var err := float(RELEASE_ERR[difficulty]) * m.rules.char_gravity
			if ch.on_ground or ch.velocity.y <= rng.randf_range(-err, err):
				cmd.throw_held = false
		if ch.charge_time > 2.6:
			cmd.throw_held = false
	else:
		cmd.move = Vector2(0.0, strafe * 0.4)
		if ch.charge_time >= charge_goal:
			cmd.throw_held = false
	for k in 3:
		if absf(ch.charge_time - ch.rhythm_beat_time(k)) < dt * 0.6 and rng.randf() < float(RHYTHM_SKILL[difficulty]):
			cmd.rhythm_pressed = true
	if not cmd.throw_held:
		throw_holding = false


func _react_to_threats(ch: DodgeballCharacter, m: MatchController, cmd: CharacterCommand) -> void:
	var worst_ball: Ball = null
	var worst := Vector2(INF, INF)
	for b in m.balls:
		if b.state != Ball.State.LIVE or b.owner_team == ch.team:
			continue
		if b.live_time < float(REACTION[difficulty]):
			continue
		var pr := ThreatPredictor.predict(b, ch, 0.9)
		if pr.y > 0.35 or pr.x > 0.8:
			continue
		if pr.x < worst.x:
			worst = pr
			worst_ball = b
	for k in plans.keys():
		var alive := false
		for b in m.balls:
			if b.ball_id == k and b.state == Ball.State.LIVE:
				alive = true
		if not alive:
			plans.erase(k)
	if worst_ball == null:
		return
	if not plans.has(worst_ball.ball_id):
		plans[worst_ball.ball_id] = _make_plan(ch, worst_ball)
	var plan: Dictionary = plans[worst_ball.ball_id]
	var act: StringName = plan["action"]
	var t := worst.x
	var away := ThrowMath.flat(worst_ball.velocity).normalized()
	var perp := Vector3(-away.z, 0.0, away.x)
	if perp.dot(ThrowMath.flat(ch.position - worst_ball.position)) < 0.0:
		perp = -perp
	match act:
		&"catch", &"block":
			cmd.has_aim = true
			cmd.aim_point = worst_ball.position
			cmd.move = Vector2.ZERO
			cmd.sprint = false
			if not plan["pressed"] and t <= float(plan["at"]):
				cmd.catch_pressed = true
				plan["pressed"] = true
		&"dodge":
			if not plan["pressed"] and t <= float(plan["at"]):
				cmd.move = Vector2(perp.x, perp.z)
				cmd.dodge = true
				plan["pressed"] = true
		&"flee":
			cmd.move = Vector2(perp.x, perp.z)
			cmd.sprint = true


func _make_plan(ch: DodgeballCharacter, b: Ball) -> Dictionary:
	var speed := b.velocity.length()
	var catch_p := float(CATCH_BASE[difficulty]) + (ch.definition.catch_skill - 5) * 0.04 \
		- clampf((speed - 24.0) / 40.0, 0.0, 0.3)
	if b.super_id != &"":
		catch_p -= 0.1
	var dodge_p := float(DODGE_BASE[difficulty]) + (ch.definition.agility - 5) * 0.03
	if rng.randf() < catch_p:
		var at := rng.randf_range(0.03, float(CATCH_LATEST[difficulty]))
		return {"action": &"block" if ch.held_ball != null else &"catch", "at": at, "pressed": false}
	if ch.dodge_cooldown <= 0.0 and ch.on_ground and rng.randf() < dodge_p:
		return {"action": &"dodge", "at": rng.randf_range(0.1, 0.28), "pressed": false}
	return {"action": &"flee" if rng.randf() < 0.5 else &"none", "at": 0.0, "pressed": false}


func _move_toward(cmd: CharacterCommand, ch: DodgeballCharacter, target: Vector3, sprint: bool) -> void:
	var to := ThrowMath.flat(target - ch.position)
	if to.length() < 0.25:
		return
	to = to.normalized()
	cmd.move = Vector2(to.x, to.z)
	cmd.sprint = sprint


func _update_stuck(ch: DodgeballCharacter, dt: float) -> void:
	if goal == Goal.POSITION or goal == Goal.IDLE:
		stuck_timer = 0.0
		return
	if ch.position.distance_to(stuck_anchor) > 0.5:
		stuck_anchor = ch.position
		stuck_timer = 0.0
		return
	stuck_timer += dt
	if stuck_timer > 1.8 and ch.held_ball == null:
		stuck_timer = 0.0
		think_timer = 0.0
		strafe = -strafe
