class_name MatchController
extends Node3D
## Authoritative match simulation: rules, phases, possession, swept ball collision and
## deterministic batched contact resolution. Emits signals for presentation only.
## Never reads devices or autoloads, so it runs headless in tests (and later on a server).

enum Phase { IDLE, COUNTDOWN, RUSH, ACTIVE, ROUND_END, RESULTS }

signal phase_changed(phase: int)
signal round_started(round_number: int)
signal round_ended(winner_team: int)
signal match_ended(winner_team: int)
signal character_eliminated(ch: DodgeballCharacter, ball: Ball, tier: int, impact_dir: Vector3, cause: StringName, from_pos: Vector3)
signal character_revived(ch: DodgeballCharacter)
signal ball_thrown(ch: DodgeballCharacter, ball: Ball)
signal ball_caught(ch: DodgeballCharacter, ball: Ball, perfect: bool)
signal ball_blocked(ch: DodgeballCharacter, ball: Ball)
signal near_miss(ch: DodgeballCharacter, ball: Ball)
signal super_used(ch: DodgeballCharacter, super_id: StringName)
signal meter_full(ch: DodgeballCharacter)
signal stall_warning(ch: DodgeballCharacter)
signal human_switched(ch: DodgeballCharacter)
signal notice(ch: DodgeballCharacter, text: String)
signal cue(kind: StringName, pos: Vector3, value: float, ch: DodgeballCharacter)
signal sudden_death_started
signal tiebreak_started

const DT := 1.0 / 60.0
const TEAM_COLORS := [Color(1.0, 0.78, 0.1), Color(0.62, 0.38, 1.0)]

var rules: MatchRules
var characters: Array[DodgeballCharacter] = []
var balls: Array[Ball] = []
var phase: Phase = Phase.IDLE
var phase_time := 0.0
var round_time := 0.0
var match_time := 0.0
var round_number := 0
var rounds_played := 0
var round_wins: Array[int] = [0, 0]
var winner := -2
var last_round_winner := -2
var human_controller: HumanInput = null
var human_character: DodgeballCharacter = null
var auto_step := true
var aim_assist := true
var rhythm_hold := false
var difficulty := 1
var practice := false
var sudden_death := false
var tiebreak := false
var tiebreak_time := 0.0
var claims: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _next_ball_id := 1
var _human_enabled := false


func setup(p_rules: MatchRules, team_a: Array, team_b: Array, p_difficulty: int, p_seed: int, with_human: bool) -> void:
	rules = p_rules
	difficulty = p_difficulty
	practice = rules.practice
	rng.seed = p_seed
	_human_enabled = with_human
	var id := 0
	for t in 2:
		var defs: Array = team_a if t == 0 else team_b
		for i in defs.size():
			var ch := DodgeballCharacter.new()
			ch.setup(defs[i], rules, t, i, id, TEAM_COLORS[t])
			var brain := AIBrain.new()
			brain.setup(p_seed * 977 + id * 31 + 7, difficulty, practice and t == 1)
			ch.ai_brain = brain
			add_child(ch)
			characters.append(ch)
			id += 1
	for i in rules.ball_count:
		_create_ball(false)


func start_match() -> void:
	round_wins = [0, 0]
	rounds_played = 0
	round_number = 0
	winner = -2
	match_time = 0.0
	for ch in characters:
		ch.meter = 0.0
		ch.reset_stats()
	_start_round()


func _physics_process(delta: float) -> void:
	if auto_step:
		step(delta)


# --- main step ----------------------------------------------------------------

func step(dt: float) -> void:
	if phase == Phase.IDLE or phase == Phase.RESULTS:
		return
	phase_time += dt
	match_time += dt
	if phase == Phase.COUNTDOWN and phase_time >= rules.countdown_time:
		_set_phase(Phase.ACTIVE if practice else Phase.RUSH)
		emit_cue(&"whistle", Vector3.ZERO, 1.0, null)
	var playing := phase == Phase.RUSH or phase == Phase.ACTIVE
	if playing:
		round_time += dt
	var want_switch := false
	for ch in characters:
		var cmd: CharacterCommand
		if ch.active and (playing or phase == Phase.COUNTDOWN):
			cmd = _command_for(ch, dt)
		else:
			cmd = CharacterCommand.new()
		ch.step(cmd, dt, self, not playing)
		if playing and cmd.switch_pressed and ch == human_character:
			want_switch = true
	if want_switch:
		switch_human()
	_update_possession(dt, playing)
	_step_balls(dt)
	if practice:
		_practice_upkeep(dt)
	elif playing:
		if phase == Phase.RUSH and (phase_time >= rules.rush_time or not _any_rush_restricted()):
			_set_phase(Phase.ACTIVE)
		_update_round_clock(dt)
		if phase == Phase.RUSH or phase == Phase.ACTIVE:
			_check_round_over()
	elif phase == Phase.ROUND_END and phase_time >= rules.round_end_time:
		_advance_after_round()


func _command_for(ch: DodgeballCharacter, dt: float) -> CharacterCommand:
	ch.rhythm_hold_mode = rhythm_hold and ch.is_human
	if ch.is_human and human_controller != null:
		return human_controller.get_command(ch, self, dt)
	return ch.ai_brain.get_command(ch, self, dt)


# --- rounds -----------------------------------------------------------------------

func _start_round() -> void:
	round_number += 1
	round_time = 0.0
	sudden_death = false
	tiebreak = false
	tiebreak_time = 0.0
	claims.clear()
	for b in balls.duplicate():
		if b.is_temporary or b.ball_id > rules.ball_count:
			_remove_ball(b)
	var n := balls.size()
	for i in n:
		var z := 0.0 if n == 1 else lerpf(-rules.court_half_width + 2.0, rules.court_half_width - 2.0, float(i) / float(n - 1))
		if practice:
			balls[i].reset_neutral(Vector3(-2.5 - i * 1.5, rules.ball_radius, z))
			balls[i].rush_restricted = false
		else:
			balls[i].reset_neutral(Vector3(0.0, rules.ball_radius, z))
			balls[i].rush_restricted = true
	for ch in characters:
		ch.reset_for_round(spawn_point(ch))
		ch.ai_brain.reset()
	if _human_enabled:
		var first := _first_active(0)
		if human_character == null or not human_character.active:
			if first != null:
				set_human(first)
		elif first != null:
			set_human(human_character)
	_set_phase(Phase.COUNTDOWN)
	round_started.emit(round_number)


func spawn_point(ch: DodgeballCharacter) -> Vector3:
	var zs := [0.0, -0.55, 0.55, -0.28, 0.28, 0.8]
	return Vector3(ch.side_sign() * rules.court_half_length * 0.67, 0.0, float(zs[ch.slot % zs.size()]) * rules.court_half_width)


func _update_round_clock(_dt: float) -> void:
	if not sudden_death and round_time >= rules.sudden_death_time:
		sudden_death = true
		for i in rules.sudden_death_extra_balls:
			var b := _create_ball(false)
			b.reset_neutral(Vector3(0.0, 3.0, (i - 0.5) * 3.0))
			b.state = Ball.State.DEAD
		sudden_death_started.emit()
	if sudden_death and not tiebreak and round_time >= rules.sudden_death_time + rules.overtime_limit:
		var alive := active_counts()
		if alive[0] != alive[1]:
			_end_round(0 if alive[0] > alive[1] else 1)
			return
		_start_tiebreak()
	if tiebreak:
		tiebreak_time += _dt
		if tiebreak_time >= rules.tiebreak_time_limit:
			_end_round(-1)


func _start_tiebreak() -> void:
	tiebreak = true
	tiebreak_time = 0.0
	for t in 2:
		var keep: DodgeballCharacter = null
		for c in characters:
			if c.team != t or not c.active:
				continue
			if keep == null or (c.is_human and not keep.is_human) or (c.meter > keep.meter and not keep.is_human):
				keep = c
		for c in characters:
			if c.team == t and c.active and c != keep:
				_bench(c, Vector3.ZERO, null, 0, &"benched")
	tiebreak_started.emit()


func active_counts() -> Array[int]:
	var alive: Array[int] = [0, 0]
	for c in characters:
		if c.active:
			alive[c.team] += 1
	return alive


func _check_round_over() -> void:
	var alive := active_counts()
	if alive[0] > 0 and alive[1] > 0:
		return
	var w := -1
	if alive[0] > 0:
		w = 0
	elif alive[1] > 0:
		w = 1
	_end_round(w)


func _end_round(w: int) -> void:
	last_round_winner = w
	if w >= 0:
		round_wins[w] += 1
	rounds_played += 1
	_set_phase(Phase.ROUND_END)
	emit_cue(&"buzzer", Vector3.ZERO, 1.0, null)
	round_ended.emit(w)


func _advance_after_round() -> void:
	var done := round_wins[0] >= rules.rounds_to_win or round_wins[1] >= rules.rounds_to_win
	if done or rounds_played >= rules.max_rounds:
		if round_wins[0] == round_wins[1]:
			winner = -1
		else:
			winner = 0 if round_wins[0] > round_wins[1] else 1
		_set_phase(Phase.RESULTS)
		match_ended.emit(winner)
	else:
		_start_round()


func _set_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0
	phase_changed.emit(p)


# --- human control ------------------------------------------------------------------

func set_human_controller(h: HumanInput) -> void:
	human_controller = h


func set_human(ch: DodgeballCharacter) -> void:
	if human_character != null and human_character != ch:
		human_character.is_human = false
		human_character.ai_brain.reset()
	human_character = ch
	if ch != null:
		ch.is_human = true
		ch.prev_throw_held = true # require a fresh press after switching
	human_switched.emit(ch)


## Switching hands the old character back to AI and preserves velocity, cooldowns,
## possession and meter (they live on the character, not the controller).
func switch_human() -> void:
	var mates: Array[DodgeballCharacter] = []
	for c in characters:
		if c.team == 0 and c.active:
			mates.append(c)
	if mates.is_empty():
		return
	var idx := mates.find(human_character)
	set_human(mates[(idx + 1) % mates.size()])


func _first_active(team: int) -> DodgeballCharacter:
	for c in characters:
		if c.team == team and c.active:
			return c
	return null


# --- movement constraints / queries ---------------------------------------------------

func side_sign(team: int) -> float:
	return -1.0 if team == 0 else 1.0


func clamp_to_court(ch: DodgeballCharacter) -> void:
	var r := ch.definition.hurt_radius
	var hl := rules.court_half_length - r
	var hw := rules.court_half_width - r
	if ch.team == 0:
		ch.position.x = clampf(ch.position.x, -hl, -r)
	else:
		ch.position.x = clampf(ch.position.x, r, hl)
	ch.position.z = clampf(ch.position.z, -hw, hw)


func release_claims(ch: DodgeballCharacter) -> void:
	for k in claims.keys():
		if claims[k] == ch:
			claims.erase(k)


func _any_rush_restricted() -> bool:
	for b in balls:
		if b.rush_restricted:
			return true
	return false


# --- possession -------------------------------------------------------------------------

func character_by_id(id: int) -> DodgeballCharacter:
	if id < 0 or id >= characters.size():
		return null
	return characters[id]


func try_pickup(ch: DodgeballCharacter, radius: float = -1.0) -> bool:
	var best: Ball = null
	var best_d := rules.pickup_radius if radius < 0.0 else radius
	var max_h := ch.definition.height + 0.4 if radius < 0.0 else 1.2
	for b in balls:
		if not b.is_collectible():
			continue
		if b.pickup_block == ch and b.pickup_block_time > 0.0:
			continue
		if b.position.y > ch.position.y + max_h:
			continue
		var d := ThrowMath.flat(b.position - ch.position).length()
		if d <= best_d:
			best = b
			best_d = d
	if best == null:
		return false
	_give_ball(ch, best)
	emit_cue(&"pickup", ch.position, 1.0, ch)
	return true


func _give_ball(ch: DodgeballCharacter, b: Ball) -> void:
	b.state = Ball.State.HELD
	b.holder = ch
	b.velocity = Vector3.ZERO
	b.owner_team = ch.team
	b.thrower = null
	b.pass_receiver = null
	b.radius = b.base_radius
	ch.held_ball = b
	ch.hold_time = 0.0
	ch.stall_warned = false
	ch.charging = false
	claims.erase(b.ball_id)


func drop_ball(ch: DodgeballCharacter) -> void:
	var b := ch.held_ball
	if b == null:
		return
	ch.held_ball = null
	ch.charging = false
	b.holder = null
	b.state = Ball.State.DEAD
	b.position = ch.position + ch.facing * 0.5 + Vector3(0.0, 0.6, 0.0)
	b.velocity = ch.facing * 1.5 + Vector3.UP * 1.5
	b.pickup_block = ch
	b.pickup_block_time = 2.0


func _update_possession(dt: float, playing: bool) -> void:
	for ch in characters:
		var b := ch.held_ball
		if b == null:
			continue
		if playing:
			ch.hold_time += dt
		if b.rush_restricted and absf(ch.position.x) >= rules.activation_line:
			b.rush_restricted = false
			notice.emit(ch, "ARMED!")
		if not practice and playing:
			if ch.hold_time >= rules.hold_warning and not ch.stall_warned:
				ch.stall_warned = true
				stall_warning.emit(ch)
			if ch.hold_time >= rules.hold_drop:
				drop_ball(ch)
				notice.emit(ch, "TOO SLOW! BALL DROPPED")
				continue
		b.position = ch.hand_position()


func notify_restricted(ch: DodgeballCharacter) -> void:
	notice.emit(ch, "CARRY IT BEHIND YOUR LINE!")


func add_meter(ch: DodgeballCharacter, amount: float) -> void:
	var was_full := ch.meter >= 1.0
	ch.meter = minf(1.0, ch.meter + amount)
	if ch.meter >= 1.0 and not was_full:
		meter_full.emit(ch)


# --- throwing -------------------------------------------------------------------------

func throw_ball(ch: DodgeballCharacter) -> void:
	var b := ch.held_ball
	if b == null:
		return
	var def := ch.definition
	var quick := ch.charge_time < rules.quick_tap_time
	var charge_ratio := 0.0 if quick else clampf(ch.charge_time / ch.full_charge_time(), 0.0, 1.0)
	if rules.auto_super and charge_ratio >= 0.999 and ch.meter >= 1.0 and def.super_id != &"return_to_sender":
		throw_super(ch)
		return
	var airborne := not ch.on_ground
	var running := ch.sprint_jump if airborne else ch.sprinting
	var momentum := (rules.running_bonus if running else 0.0) + (rules.jump_bonus if airborne else 0.0)
	var rhythm := rules.rhythm_bonus * float(ch.rhythm_hits) / 3.0
	var perfect_air := ch.near_apex(rules.perfect_release_window * 0.5)
	var drive := airborne and running and charge_ratio >= 0.999
	var perfect_drive := drive and perfect_air
	var speed := ThrowMath.throw_speed(rules, charge_ratio, momentum, rhythm, perfect_air, def.power_factor())
	if practice and ch.team == 1:
		speed = rules.practice_dummy_throw_speed # soft lobs for catch practice
		perfect_drive = false
		airborne = false
	var tier := 1
	if perfect_drive:
		tier = 4
	elif airborne and running:
		tier = 3
	elif charge_ratio >= 0.5:
		tier = 2
	var origin := ch.throw_origin()
	var target := resolve_aim_target(ch, speed)
	var vel := ThrowMath.launch_velocity(origin, target, speed, rules.live_gravity)
	vel = _apply_control_error(ch, vel)
	_release(ch, b, origin, vel, tier)
	b.perfect_drive = perfect_drive
	b.throw_speed = speed
	if perfect_drive:
		ch.stats["perfect_drives"] += 1
		add_meter(ch, rules.meter_perfect_drive)
	ball_thrown.emit(ch, b)


func _release(ch: DodgeballCharacter, b: Ball, origin: Vector3, vel: Vector3, tier: int) -> void:
	ch.held_ball = null
	ch.charging = false
	ch.charge_time = 0.0
	ch.hold_time = 0.0
	ch.throw_anim = 0.25
	ch.stats["throws"] += 1
	b.launch(origin, vel, ch, tier, rules.live_gravity)
	b.throw_speed = ThrowMath.flat(vel).length()


func _apply_control_error(ch: DodgeballCharacter, vel: Vector3) -> Vector3:
	var deg := float(10 - ch.definition.control) * rules.control_error_deg * rng.randf_range(-1.0, 1.0)
	if not ch.is_human:
		var ai_err: Array = [9.0, 5.5, 3.0]
		deg += float(ai_err[clampi(difficulty, 0, 2)]) * rng.randf_range(-1.0, 1.0)
	return vel.rotated(Vector3.UP, deg_to_rad(deg))


## Limited aim assist: cone, distance and modest velocity prediction. No tracking after release.
func resolve_aim_target(ch: DodgeballCharacter, speed: float) -> Vector3:
	var lock := ch.lock_target
	if lock != null and lock.active and lock.team != ch.team:
		var lt := ThrowMath.flat(lock.position - ch.position).length() / maxf(speed, 1.0)
		return lock.chest() + ThrowMath.flat(lock.velocity) * lt * rules.aim_assist_lead
	var aim := ch.aim_point
	if aim.y < 0.3:
		aim.y = 1.0
	if ch.is_human and not aim_assist:
		return aim
	var aim_dir := ThrowMath.flat(aim - ch.position)
	if aim_dir.length() < 0.01:
		aim_dir = ch.facing
	aim_dir = aim_dir.normalized()
	var best: DodgeballCharacter = null
	var best_angle := deg_to_rad(rules.aim_assist_cone_deg)
	var best_dist := 0.0
	for e in characters:
		if not e.active or e.team == ch.team:
			continue
		var to_e := ThrowMath.flat(e.position - ch.position)
		var dist := to_e.length()
		if dist > rules.aim_assist_range or dist < 0.01:
			continue
		var ang := aim_dir.angle_to(to_e / dist)
		if ang < best_angle:
			best_angle = ang
			best = e
			best_dist = dist
	if best == null:
		return aim
	var t := best_dist / maxf(speed, 1.0)
	return best.chest() + ThrowMath.flat(best.velocity) * t * rules.aim_assist_lead


func throw_super(ch: DodgeballCharacter) -> void:
	var b := ch.held_ball
	if b == null:
		return
	if practice and ch.team == 1:
		ch.meter = 0.0 # practice dummies never use supers
		throw_ball(ch)
		return
	var sid := ch.definition.super_id
	var origin := ch.throw_origin()
	var target := resolve_aim_target(ch, 35.0)
	match sid:
		&"nosebleed_express":
			_release(ch, b, origin, ThrowMath.launch_velocity(origin, target, rules.super_speed_cap, rules.live_gravity), 5)
		&"freight_train":
			_release(ch, b, origin, ThrowMath.launch_velocity(origin, target, 30.0, rules.live_gravity), 5)
			b.radius = rules.ball_radius * 2.4
			b.pierce_left = 2
			b.requires_perfect_catch = true
		&"skyball":
			var g := 22.0
			var dist := ThrowMath.flat(target - origin).length()
			_release(ch, b, origin, ThrowMath.timed_velocity(origin, target, clampf(dist / 11.0, 0.9, 1.6), g), 5)
			b.gravity = g
		&"clusterfuck":
			var v := ThrowMath.launch_velocity(origin, target, 30.0, rules.live_gravity)
			_release(ch, b, origin, v, 5)
			for ang in [-14.0, 14.0]:
				var extra := _create_ball(true)
				extra.launch(origin, v.rotated(Vector3.UP, deg_to_rad(ang)), ch, 5, rules.live_gravity)
				extra.super_id = sid
		&"wrong_turn":
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var v := ThrowMath.launch_velocity(origin, target, 28.0, rules.live_gravity)
			_release(ch, b, origin, v.rotated(Vector3.UP, deg_to_rad(42.0 * side)), 5)
			b.curve_target = target
			b.curve_accel = 60.0
		_:
			ch.meter = 0.0
			throw_ball(ch)
			return
	ch.meter = 0.0
	b.super_id = sid
	super_used.emit(ch, sid)
	ball_thrown.emit(ch, b)


func activate_stance(ch: DodgeballCharacter) -> void:
	if practice and ch.team == 1:
		return # practice dummies never use supers
	ch.meter = 0.0
	ch.stance_timer = 3.0
	super_used.emit(ch, ch.definition.super_id)


func _counter_throw(ch: DodgeballCharacter) -> void:
	var b := ch.held_ball
	if b == null:
		return
	var target: DodgeballCharacter = null
	for e in characters:
		if e.active and e.team != ch.team:
			if target == null or e.position.distance_to(ch.position) < target.position.distance_to(ch.position):
				target = e
	if target == null:
		return
	var origin := ch.throw_origin()
	_release(ch, b, origin, ThrowMath.launch_velocity(origin, target.chest(), 38.0, rules.live_gravity), 5)
	b.super_id = &"return_to_sender"
	ball_thrown.emit(ch, b)


func try_pass(ch: DodgeballCharacter) -> void:
	var best: DodgeballCharacter = null
	var best_score := INF
	for c in characters:
		if c == ch or not c.active or c.team != ch.team or c.held_ball != null:
			continue
		var to_c := ThrowMath.flat(c.position - ch.position)
		var aim_dir := ThrowMath.flat(ch.aim_point - ch.position)
		var score := to_c.length() * 0.2
		if aim_dir.length() > 0.1 and to_c.length() > 0.1:
			score += aim_dir.angle_to(to_c)
		if score < best_score:
			best_score = score
			best = c
	if best == null:
		notice.emit(ch, "NOBODY TO PASS TO")
		return
	var b := ch.held_ball
	var origin := ch.throw_origin()
	var target := best.chest() + ThrowMath.flat(best.velocity) * 0.3
	var t := clampf(origin.distance_to(target) / 14.0, 0.3, 0.8)
	ch.held_ball = null
	ch.charging = false
	ch.hold_time = 0.0
	ch.throw_anim = 0.2
	b.holder = null
	b.state = Ball.State.PASSING
	b.position = origin
	b.gravity = rules.loose_gravity
	b.velocity = ThrowMath.timed_velocity(origin, target, t, rules.loose_gravity)
	b.thrower = ch
	b.owner_team = ch.team
	b.pass_receiver = best
	b.live_time = 0.0
	emit_cue(&"pass", origin, 1.0, ch)


# --- ball simulation ------------------------------------------------------------------

func _create_ball(temp: bool) -> Ball:
	var b := Ball.new()
	b.ball_id = _next_ball_id
	_next_ball_id += 1
	b.base_radius = rules.ball_radius
	b.radius = rules.ball_radius
	b.is_temporary = temp
	b.name = "Ball%d" % b.ball_id
	add_child(b)
	balls.append(b)
	return b


func _remove_ball(b: Ball) -> void:
	balls.erase(b)
	if b.holder != null:
		b.holder.held_ball = null
	claims.erase(b.ball_id)
	if b.is_inside_tree():
		b.queue_free()
	else:
		b.free()


func _step_balls(dt: float) -> void:
	var events: Array = []
	for b in balls:
		match b.state:
			Ball.State.HELD, Ball.State.NEUTRAL:
				pass
			Ball.State.LIVE, Ball.State.PASSING:
				var e := _sweep_ball(b, dt)
				if not e.is_empty():
					events.append(e)
			_:
				_step_loose(b, dt)
		b.live_time += dt
		b.pickup_block_time = maxf(0.0, b.pickup_block_time - dt)
	_resolve_events(events)
	for b in balls.duplicate():
		if b.remove_me:
			_remove_ball(b)


func _sweep_ball(b: Ball, dt: float) -> Dictionary:
	b.velocity.y -= b.gravity * dt
	if b.curve_accel > 0.0:
		_apply_curve(b, dt)
	var p0 := b.position
	var p1 := p0 + b.velocity * dt
	var steps := maxi(1, ceili(p0.distance_to(p1) / (b.radius * 0.5)))
	for i in range(1, steps + 1):
		var p := p0.lerp(p1, float(i) / float(steps))
		var hit := _contact_at(b, p)
		if not hit.is_empty():
			b.position = p
			return hit
	b.position = p1
	if b.state == Ball.State.LIVE:
		_check_near_miss(b)
	return {}


## Visible, explicit curve rule: steer toward the fixed point chosen at release.
func _apply_curve(b: Ball, dt: float) -> void:
	var vflat := ThrowMath.flat(b.velocity)
	var speed := vflat.length()
	var to_t := ThrowMath.flat(b.curve_target - b.position)
	if to_t.length() < 1.0 or to_t.dot(vflat) <= 0.0:
		b.curve_accel = 0.0
		return
	var desired := to_t.normalized() * speed
	vflat += (desired - vflat).limit_length(b.curve_accel * dt)
	vflat = vflat.normalized() * speed
	b.velocity.x = vflat.x
	b.velocity.z = vflat.z


func _contact_at(b: Ball, p: Vector3) -> Dictionary:
	for c in characters:
		if not c.active or c.invuln_timer > 0.0 or b.ignore.has(c):
			continue
		if b.state == Ball.State.PASSING:
			if c.held_ball != null or c == b.thrower:
				continue
			var reach := p.distance_to(c.chest())
			if c.team == b.owner_team and reach <= rules.pass_receive_radius:
				return {"type": &"receive", "ball": b, "ch": c, "dir": b.velocity}
			if c.team != b.owner_team and reach <= rules.pass_receive_radius * 0.8:
				return {"type": &"intercept", "ball": b, "ch": c, "dir": b.velocity}
			continue
		if c.team == b.owner_team:
			if rules.friendly_fire and c != b.thrower and _touches_hurtbox(b, c, p):
				return {"type": &"hit", "ball": b, "ch": c, "dir": b.velocity}
			continue
		if c.stance_timer > 0.0 and c.held_ball == null and p.distance_to(c.chest()) <= c.hurt_radius() + b.radius + 0.7:
			return {"type": &"catch", "ball": b, "ch": c, "dir": b.velocity, "stance": true}
		var in_catch_zone := p.distance_to(c.catch_center()) <= b.radius + c.catch_radius() and _frontal(c, b)
		if in_catch_zone and c.can_catch():
			return {"type": &"catch", "ball": b, "ch": c, "dir": b.velocity}
		if in_catch_zone and c.can_block():
			return {"type": &"block", "ball": b, "ch": c, "dir": b.velocity}
		if _touches_hurtbox(b, c, p):
			return {"type": &"hit", "ball": b, "ch": c, "dir": b.velocity}
	if p.y - b.radius <= 0.0:
		return {"type": &"world", "ball": b, "normal": Vector3.UP, "dir": b.velocity}
	if absf(p.x) + b.radius >= rules.court_half_length:
		return {"type": &"world", "ball": b, "normal": Vector3(-signf(p.x), 0.0, 0.0), "dir": b.velocity}
	if absf(p.z) + b.radius >= rules.court_half_width:
		return {"type": &"world", "ball": b, "normal": Vector3(0.0, 0.0, -signf(p.z)), "dir": b.velocity}
	return {}


func _touches_hurtbox(b: Ball, c: DodgeballCharacter, p: Vector3) -> bool:
	return ThrowMath.dist_point_segment(p, c.hurt_bottom(), c.hurt_top()) <= b.radius + c.hurt_radius()


func _frontal(c: DodgeballCharacter, b: Ball) -> bool:
	var incoming := ThrowMath.flat(-b.velocity)
	if incoming.length() < 0.01:
		return true
	return c.facing.dot(incoming.normalized()) >= cos(deg_to_rad(rules.catch_half_angle_deg))


func _check_near_miss(b: Ball) -> void:
	for c in characters:
		if not c.active or c.team == b.owner_team or not c.is_dodging() or b.near_missed.has(c):
			continue
		var d := ThrowMath.dist_point_segment(b.position, c.hurt_bottom(), c.hurt_top())
		if d <= c.definition.hurt_radius + b.radius + rules.near_miss_margin:
			b.near_missed.append(c)
			add_meter(c, rules.meter_near_miss)
			near_miss.emit(c, b)


func _step_loose(b: Ball, dt: float) -> void:
	b.velocity.y -= rules.loose_gravity * dt
	b.position += b.velocity * dt
	var r := b.radius
	if b.position.y < r:
		b.position.y = r
		if b.velocity.y < -1.5:
			if b.velocity.y < -3.0:
				emit_cue(&"bounce", b.position, clampf(-b.velocity.y / 12.0, 0.1, 1.0), null)
			b.velocity.y = -b.velocity.y * rules.bounce
		else:
			b.velocity.y = 0.0
	if b.position.y <= r + 0.001:
		var f := Vector2(b.velocity.x, b.velocity.z).move_toward(Vector2.ZERO, rules.ground_friction * dt)
		b.velocity.x = f.x
		b.velocity.z = f.y
	var hl := rules.court_half_length - r
	var hw := rules.court_half_width - r
	if absf(b.position.x) > hl:
		b.position.x = signf(b.position.x) * hl
		b.velocity.x = -b.velocity.x * rules.bounce
	if absf(b.position.z) > hw:
		b.position.z = signf(b.position.z) * hw
		b.velocity.z = -b.velocity.z * rules.bounce
	if b.state == Ball.State.DEAD and b.position.y <= r + 0.001 and b.velocity.length() < rules.rest_speed:
		b.state = Ball.State.LOOSE
	if b.is_temporary:
		b.remove_me = true


## Resolves every contact from this tick in ball-id order, then applies eliminations
## together so simultaneous hits are deterministic (bible section 19).
func _resolve_events(events: Array) -> void:
	var to_eliminate: Array = []
	var caught_by: Dictionary = {}
	for e in events:
		var b: Ball = e["ball"]
		var kind: StringName = e["type"]
		var dir: Vector3 = e["dir"]
		match kind:
			&"world":
				var n: Vector3 = e["normal"]
				var v := b.velocity - 2.0 * b.velocity.dot(n) * n
				b.position += n * 0.02
				b.make_dead(v * rules.bounce)
				b.squash(n, clampf(dir.length() / 30.0, 0.3, 1.0))
				emit_cue(&"bounce", b.position, clampf(dir.length() / 30.0, 0.2, 1.0), null)
			&"hit":
				var c: DodgeballCharacter = e["ch"]
				_queue_hit(to_eliminate, b, c, dir)
			&"catch":
				var c: DodgeballCharacter = e["ch"]
				var stance := bool(e.get("stance", false))
				var perfect := stance or c.catch_elapsed <= c.perfect_catch_window()
				if caught_by.has(c) or c.held_ball != null or (b.requires_perfect_catch and not perfect):
					_queue_hit(to_eliminate, b, c, dir)
					continue
				caught_by[c] = true
				_resolve_catch(c, b, perfect, stance, to_eliminate)
			&"block":
				var c: DodgeballCharacter = e["ch"]
				c.block_timer = 0.0
				b.make_dead(-dir * 0.3 + Vector3.UP * 3.0)
				b.squash(-dir, 1.0)
				add_meter(c, rules.meter_block)
				ball_blocked.emit(c, b)
			&"receive":
				var c: DodgeballCharacter = e["ch"]
				_give_ball(c, b)
				emit_cue(&"pickup", c.position, 1.0, c)
			&"intercept":
				var c: DodgeballCharacter = e["ch"]
				_give_ball(c, b)
				add_meter(c, rules.meter_block)
				notice.emit(c, "INTERCEPTED!")
	for x in to_eliminate:
		var victim: DodgeballCharacter = x["ch"]
		if victim.active:
			_bench(victim, x["dir"], x["ball"], x["tier"], x["cause"])


func _queue_hit(list: Array, b: Ball, c: DodgeballCharacter, dir: Vector3) -> void:
	list.append({"ch": c, "ball": b, "tier": b.tier, "dir": dir, "cause": &"hit"})
	if b.thrower != null:
		b.thrower.stats["hits"] += 1
		add_meter(b.thrower, rules.meter_hit)
	if b.pierce_left > 0:
		b.pierce_left -= 1
		b.ignore.append(c)
		b.velocity *= 0.85
	else:
		var away := b.position - c.chest()
		away.y = maxf(away.y, 0.3)
		b.make_dead(away.normalized() * dir.length() * 0.22 + Vector3.UP * 2.5)
		b.squash(-dir, 1.0)


func _resolve_catch(c: DodgeballCharacter, b: Ball, perfect: bool, stance: bool, to_eliminate: Array) -> void:
	var thrower := b.thrower
	c.catch_timer = 0.0
	c.catch_anim = 0.35
	c.stats["catches"] += 1
	add_meter(c, rules.meter_perfect_catch if perfect else rules.meter_catch)
	if b.is_temporary:
		b.remove_me = true
		b.state = Ball.State.DEAD
	else:
		_give_ball(c, b)
		b.rush_restricted = false
	if thrower != null and thrower.active and thrower.team != c.team:
		to_eliminate.append({"ch": thrower, "ball": b, "tier": 1, "dir": thrower.position - c.position, "cause": &"caught"})
	_revive_one(c.team)
	ball_caught.emit(c, b, perfect)
	if stance:
		_counter_throw(c)


func _bench(ch: DodgeballCharacter, dir: Vector3, ball: Ball, tier: int, cause: StringName) -> void:
	var from_pos := ch.position
	ch.active = false
	ch.eliminated_at = match_time
	ch.stats["outs"] += 1
	if ch.held_ball != null:
		drop_ball(ch)
	ch.charging = false
	ch.catch_timer = 0.0
	ch.block_timer = 0.0
	ch.dodge_timer = 0.0
	ch.stance_timer = 0.0
	ch.velocity = Vector3.ZERO
	ch.on_ground = true
	ch.position = ch.bench_spot
	ch.facing = Vector3(0.0, 0.0, 1.0)
	ch.rotation.y = atan2(-ch.facing.x, -ch.facing.z)
	ch.bench_reveal_timer = 1.6 if tier > 0 else 0.0
	release_claims(ch)
	var impact := ThrowMath.flat(dir)
	if impact.length() < 0.01:
		impact = Vector3(-ch.side_sign(), 0.0, 0.0)
	character_eliminated.emit(ch, ball, tier, impact.normalized(), cause, from_pos)
	if ch == human_character:
		var next := _first_active(0)
		if next != null:
			set_human(next)


func _revive_one(team: int) -> void:
	if tiebreak:
		return
	var best: DodgeballCharacter = null
	for c in characters:
		if c.team == team and not c.active and (best == null or c.eliminated_at < best.eliminated_at):
			best = c
	if best != null:
		_revive(best)


func _revive(c: DodgeballCharacter) -> void:
	c.active = true
	c.position = Vector3(c.side_sign() * rules.court_half_length * 0.83, 0.0, (c.slot - 1) * rules.court_half_width * 0.45)
	c.velocity = Vector3.ZERO
	c.facing = Vector3(-c.side_sign(), 0.0, 0.0)
	c.invuln_timer = rules.revive_invuln
	c.bench_reveal_timer = 0.0
	c.ai_brain.reset()
	character_revived.emit(c)
	if _human_enabled and c.team == 0 and (human_character == null or not human_character.active):
		set_human(c)


func _practice_upkeep(dt: float) -> void:
	for c in characters:
		var wait := rules.practice_revive_time if c.team == 1 else 1.0
		if not c.active and match_time - c.eliminated_at >= wait:
			_revive(c)
	for b in balls:
		if b.state == Ball.State.LOOSE and b.position.x > 0.0:
			b.idle_time += dt
			if b.idle_time > 4.0:
				b.reset_neutral(Vector3(-rules.court_half_length * rng.randf_range(0.25, 0.75), rules.ball_radius, rules.court_half_width * rng.randf_range(-0.7, 0.7)))
		else:
			b.idle_time = 0.0


func emit_cue(kind: StringName, pos: Vector3, value: float, ch: DodgeballCharacter) -> void:
	cue.emit(kind, pos, value, ch)
