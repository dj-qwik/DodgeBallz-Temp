extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exits with code 1 if any test fails.

const ROSTER := ["nubbs", "brick", "skitz", "squeeb", "lunchbox", "glitch"]

var _passed := 0
var _failed := 0
var _current := ""


func _initialize() -> void:
	print("== Dodge Ballz test suite ==")
	_run("throw speed formula", _t_throw_speed)
	_run("launch velocity reaches target", _t_launch_velocity)
	_run("42 m/s ball cannot tunnel", _t_no_tunnel)
	_run("80 m/s ball cannot tunnel", _t_no_tunnel_extreme)
	_run("frontal catch eliminates thrower and revives teammate", _t_catch_revive)
	_run("catch from behind fails (hit)", _t_catch_from_behind)
	_run("perfect catch window", _t_perfect_catch)
	_run("timed block deflects without elimination", _t_block)
	_run("dead ball cannot eliminate", _t_dead_ball)
	_run("dodge shrinks the hurtbox", _t_dodge_hurtbox)
	_run("center line cannot be crossed (including jumps)", _t_center_line)
	_run("rush ball must be carried behind activation line", _t_rush_restriction)
	_run("anti-stall forced drop at 8s", _t_anti_stall)
	_run("simultaneous hits resolve together", _t_simultaneous)
	_run("pass transfers possession without offensive activation", _t_pass)
	_run("drive + perfect release tiers", _t_perfect_drive)
	_run("rhythm taps add bonus", _t_rhythm)
	_run("switching preserves state", _t_switch)
	_run("save profile atomic write + backup", _t_save)
	_run("lock-on target steers throws", _t_lock_on)
	_run("walking over a ball picks it up", _t_auto_pickup)
	_run("full meter + full charge fires the super", _t_auto_super)
	_run("charge can be held (no forced release)", _t_hold_charge)
	_run("facing turns smoothly", _t_turn_rate)
	_run("practice: dummies revive, balls return, no round end", _t_practice)
	_run("AI vs AI best-of-three matches complete (x4)", _t_full_matches)
	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _run(name: String, f: Callable) -> void:
	_current = name
	var ok: bool = f.call()
	if ok:
		_passed += 1
		print("  PASS  ", name)
	else:
		_failed += 1
		print("  FAIL  ", name)


func _check(cond: bool, msg: String) -> bool:
	if not cond:
		print("        -> ", msg)
	return cond


# --- fixtures ---------------------------------------------------------------------

func _rules() -> MatchRules:
	return (load("res://data/match_rules/standard.tres") as MatchRules).duplicate()


func _defs(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(load("res://data/characters/%s.tres" % id))
	return out


## Match with team sizes, started and fast-forwarded into ACTIVE play with AI disabled.
func _sandbox(a: int = 1, b: int = 1) -> MatchController:
	var m := MatchController.new()
	m.setup(_rules(), _defs(ROSTER.slice(0, a)), _defs(ROSTER.slice(3, 3 + b)), 1, 42, false)
	m.start_match()
	m.phase = MatchController.Phase.ACTIVE
	for bl in m.balls:
		bl.rush_restricted = false
	return m


## Steps with every character idle (no AI).
func _idle_steps(m: MatchController, n: int, cmds: Dictionary = {}) -> void:
	for i in n:
		for ch in m.characters:
			var cmd: CharacterCommand = cmds.get(ch, CharacterCommand.new())
			ch.step(cmd, MatchController.DT, m, false)
		m._update_possession(MatchController.DT, true)
		m._step_balls(MatchController.DT)


func _throw_at(m: MatchController, thrower: DodgeballCharacter, target: Vector3, speed: float) -> Ball:
	var b := m.balls[0]
	m._give_ball(thrower, b)
	var origin := thrower.throw_origin()
	m._release(thrower, b, origin, ThrowMath.launch_velocity(origin, target, speed, m.rules.live_gravity), 2)
	return b


# --- tests ---------------------------------------------------------------------------

func _t_throw_speed() -> bool:
	var r := _rules()
	var ok := true
	ok = _check(is_equal_approx(ThrowMath.throw_speed(r, 0.0, 0.0, 0.0, false), 16.0), "quick != 16") and ok
	ok = _check(is_equal_approx(ThrowMath.throw_speed(r, 1.0, 0.0, 0.0, false), 24.0), "charged != 24") and ok
	var drive := ThrowMath.throw_speed(r, 1.0, 0.4, 0.2, true)
	ok = _check(is_equal_approx(drive, minf(24.0 * 1.4 * 1.2 * 1.15, 42.0)), "drive mismatch %f" % drive) and ok
	ok = _check(ThrowMath.throw_speed(r, 1.0, 0.4, 0.2, true, 1.15) <= 42.0, "cap exceeded") and ok
	return ok


func _t_launch_velocity() -> bool:
	var origin := Vector3(-5, 1.3, 0)
	var target := Vector3(5, 1.0, 2)
	var v := ThrowMath.launch_velocity(origin, target, 20.0, 6.0)
	var t := ThrowMath.flat(target - origin).length() / 20.0
	var p := origin + v * t + Vector3.DOWN * 0.5 * 6.0 * t * t
	return _check(p.distance_to(target) < 0.05, "missed by %f" % p.distance_to(target))


func _t_no_tunnel() -> bool:
	return _tunnel(42.0)


func _t_no_tunnel_extreme() -> bool:
	return _tunnel(80.0)


func _tunnel(speed: float) -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	var e := m.characters[1]
	a.position = Vector3(-8, 0, 0)
	e.position = Vector3(8, 0, 0)
	m.rules.throw_speed_cap = 200.0
	_throw_at(m, a, e.chest(), speed)
	_idle_steps(m, 60)
	var ok := _check(not e.active, "target not eliminated at %f m/s" % speed)
	m.free()
	return ok


func _t_catch_revive() -> bool:
	var m := _sandbox(2, 1)
	var thrower := m.characters[2]
	var catcher := m.characters[0]
	var benched := m.characters[1]
	m._bench(benched, Vector3.ZERO, null, 1, &"hit")
	thrower.position = Vector3(6, 0, 0)
	thrower.facing = Vector3(-1, 0, 0)
	catcher.position = Vector3(-4, 0, 0)
	catcher.facing = Vector3(1, 0, 0)
	_throw_at(m, thrower, catcher.chest(), 20.0)
	var press := CharacterCommand.new()
	press.catch_pressed = true
	press.has_aim = true
	press.aim_point = thrower.position
	var steps := 0
	while thrower.active and steps < 60:
		var cmds := {}
		# press catch ~0.15s before arrival
		var t_arrive := ThrowMath.flat(catcher.position - m.balls[0].position).length() / 20.0
		if t_arrive < 0.15 and catcher.catch_timer <= 0.0 and catcher.held_ball == null:
			cmds[catcher] = press
		_idle_steps(m, 1, cmds)
		steps += 1
	var ok := _check(not thrower.active, "thrower still active")
	ok = _check(catcher.held_ball == m.balls[0], "catcher does not hold ball") and ok
	ok = _check(benched.active, "teammate not revived") and ok
	ok = _check(catcher.active, "catcher eliminated") and ok
	m.free()
	return ok


func _t_catch_from_behind() -> bool:
	var m := _sandbox(1, 1)
	var catcher := m.characters[0]
	var thrower := m.characters[1]
	catcher.position = Vector3(-4, 0, 0)
	catcher.facing = Vector3(-1, 0, 0) # facing away
	thrower.position = Vector3(5, 0, 0)
	_throw_at(m, thrower, catcher.chest(), 20.0)
	catcher.catch_timer = 10.0 # window wide open
	catcher.catch_elapsed = 0.0
	for i in 60:
		for ch in m.characters:
			ch.facing = Vector3(-1, 0, 0) if ch == catcher else ch.facing
		m._step_balls(MatchController.DT)
	var ok := _check(not catcher.active, "catch from behind should not succeed")
	ok = _check(thrower.active, "thrower should survive") and ok
	m.free()
	return ok


func _t_perfect_catch() -> bool:
	var results: Array = []
	for lateness in [0.05, 0.2]:
		var m := _sandbox(1, 1)
		var catcher := m.characters[0]
		var thrower := m.characters[1]
		catcher.position = Vector3(-4, 0, 0)
		catcher.facing = Vector3(1, 0, 0)
		thrower.position = Vector3(5, 0, 0)
		var perfect_flag := [false]
		m.ball_caught.connect(func(_c, _b, p): perfect_flag[0] = p)
		var b := _throw_at(m, thrower, catcher.chest(), 20.0)
		for i in 90:
			var dist := catcher.catch_center().distance_to(b.position) - b.radius - catcher.catch_radius()
			if b.state == Ball.State.LIVE and catcher.catch_timer <= 0.0 and dist / 20.0 <= lateness and catcher.catch_lockout <= 0.0:
				catcher.catch_timer = catcher.catch_window()
				catcher.catch_elapsed = 0.0
			if catcher.catch_timer > 0.0:
				catcher.catch_elapsed += MatchController.DT
				catcher.catch_timer -= MatchController.DT
			m._step_balls(MatchController.DT)
		results.append([catcher.held_ball != null, perfect_flag[0]])
		m.free()
	var ok := _check(results[0][0] and results[0][1], "late press should be a perfect catch: %s" % str(results[0]))
	ok = _check(results[1][0] and not results[1][1], "early press should be a normal catch: %s" % str(results[1])) and ok
	return ok


func _t_block() -> bool:
	var m := _sandbox(1, 1)
	var blocker := m.characters[0]
	var thrower := m.characters[1]
	blocker.position = Vector3(-4, 0, 0)
	blocker.facing = Vector3(1, 0, 0)
	thrower.position = Vector3(5, 0, 0)
	var b := _throw_at(m, thrower, blocker.chest(), 20.0)
	var extra := m._create_ball(false)
	m._give_ball(blocker, extra)
	blocker.block_timer = 10.0
	for i in 60:
		m._step_balls(MatchController.DT)
	var ok := _check(blocker.active, "blocker eliminated")
	ok = _check(thrower.active, "block should not eliminate thrower") and ok
	ok = _check(b.state == Ball.State.DEAD or b.state == Ball.State.LOOSE, "ball not dead after block") and ok
	m.free()
	return ok


func _t_dead_ball() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	var e := m.characters[1]
	e.position = Vector3(5, 0, 0)
	var b := m.balls[0]
	b.position = Vector3(2, 1.0, 0)
	b.velocity = Vector3(20, 0, 0)
	b.state = Ball.State.DEAD
	b.owner_team = a.team
	_idle_steps(m, 30)
	var ok := _check(e.active, "dead ball eliminated a player")
	m.free()
	return ok


func _t_dodge_hurtbox() -> bool:
	var m := _sandbox(1, 1)
	var e := m.characters[1]
	var normal := e.hurt_radius()
	var top := e.hurt_top().y
	e.dodge_timer = 0.3
	var ok := _check(e.hurt_radius() < normal and e.hurt_top().y < top, "dodge did not shrink hurtbox")
	m.free()
	return ok


func _t_center_line() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	a.position = Vector3(-1, 0, 0)
	var cmd := CharacterCommand.new()
	cmd.move = Vector2(1, 0)
	cmd.sprint = true
	var jump := CharacterCommand.new()
	jump.move = Vector2(1, 0)
	jump.sprint = true
	jump.jump = true
	var max_x := -100.0
	for i in 120:
		_idle_steps(m, 1, {a: jump if i == 10 else cmd})
		max_x = maxf(max_x, a.position.x)
	var ok := _check(max_x < 0.0, "crossed center line: x=%f" % max_x)
	m.free()
	return ok


func _t_rush_restriction() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	var b := m.balls[0]
	b.rush_restricted = true
	a.position = Vector3(-1, 0, 0)
	m._give_ball(a, b)
	var press := CharacterCommand.new()
	press.throw_held = true
	_idle_steps(m, 1, {a: press})
	var ok := _check(not a.charging, "charging allowed while rush restricted")
	a.prev_throw_held = false
	a.position = Vector3(-4, 0, 0)
	_idle_steps(m, 1)
	ok = _check(not b.rush_restricted, "ball not armed behind activation line") and ok
	_idle_steps(m, 1, {a: press})
	ok = _check(a.charging, "cannot charge after arming") and ok
	m.free()
	return ok


func _t_anti_stall() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	m._give_ball(a, m.balls[0])
	var warned := [false]
	m.stall_warning.connect(func(_c): warned[0] = true)
	_idle_steps(m, int(6.5 * 60))
	var ok := _check(warned[0] and a.held_ball != null, "no warning at 6s")
	_idle_steps(m, int(2.0 * 60))
	ok = _check(a.held_ball == null, "ball not dropped at 8s") and ok
	m.free()
	return ok


func _t_simultaneous() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	var e := m.characters[1]
	a.position = Vector3(-5, 0, 0)
	e.position = Vector3(5, 0, 0)
	var b1 := m.balls[0]
	var b2 := m.balls[1]
	for pair in [[b1, a, e], [b2, e, a]]:
		var ball: Ball = pair[0]
		var from: DodgeballCharacter = pair[1]
		var to: DodgeballCharacter = pair[2]
		ball.launch(to.chest() - Vector3(from.side_sign() * -1.0, 0, 0) * -0.0 + (from.position - to.position).normalized() * 1.0, Vector3.ZERO, from, 1, 0.0)
		ball.velocity = (to.chest() - ball.position).normalized() * 30.0
		ball.gravity = 0.0
	m._step_balls(MatchController.DT)
	var ok := _check(not a.active and not e.active, "both should be eliminated in same tick: a=%s e=%s" % [a.active, e.active])
	m.free()
	return ok


func _t_pass() -> bool:
	var m := _sandbox(2, 1)
	var a := m.characters[0]
	var mate := m.characters[1]
	a.position = Vector3(-6, 0, -2)
	mate.position = Vector3(-6, 0, 2)
	a.aim_point = mate.position
	m._give_ball(a, m.balls[0])
	m.try_pass(a)
	var b := m.balls[0]
	var ok := _check(b.state == Ball.State.PASSING and not b.is_dangerous(), "pass is offensive")
	_idle_steps(m, 60)
	ok = _check(mate.held_ball == b, "teammate did not receive pass") and ok
	m.free()
	return ok


func _t_perfect_drive() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	a.position = Vector3(-6, 0, 0)
	m._give_ball(a, m.balls[0])
	var tiers: Array = []
	m.ball_thrown.connect(func(_c, b): tiers.append(b.tier))
	var cmd := CharacterCommand.new()
	cmd.move = Vector2(1, 0)
	cmd.sprint = true
	cmd.throw_held = true
	cmd.has_aim = true
	cmd.aim_point = Vector3(6, 1, 0)
	_idle_steps(m, 1, {a: cmd}) # start charge
	var t := 0
	while a.charge_time < a.full_charge_time() + 0.02:
		_idle_steps(m, 1, {a: cmd})
		t += 1
	var j := CharacterCommand.new()
	j.move = cmd.move
	j.sprint = true
	j.throw_held = true
	j.jump = true
	j.has_aim = true
	j.aim_point = cmd.aim_point
	_idle_steps(m, 1, {a: j})
	# hold until apex then release
	while a.velocity.y > 0.0:
		_idle_steps(m, 1, {a: cmd})
	var rel := CharacterCommand.new()
	rel.move = cmd.move
	rel.sprint = true
	rel.has_aim = true
	rel.aim_point = cmd.aim_point
	_idle_steps(m, 1, {a: rel})
	var ok := _check(tiers.size() == 1 and tiers[0] == 4, "expected perfect drive tier 4, got %s" % str(tiers))
	ok = _check(a.stats["perfect_drives"] == 1, "perfect drive not recorded") and ok
	m.free()
	return ok


func _t_rhythm() -> bool:
	var m := _sandbox(1, 1)
	m.rules.rhythm_enabled = true
	var a := m.characters[0]
	m._give_ball(a, m.balls[0])
	var hold := CharacterCommand.new()
	hold.throw_held = true
	_idle_steps(m, 1, {a: hold})
	var hits_at := [a.rhythm_beat_time(0), a.rhythm_beat_time(1), a.rhythm_beat_time(2)]
	for i in 60:
		var c := CharacterCommand.new()
		c.throw_held = true
		for bt in hits_at:
			if absf(a.charge_time + MatchController.DT - bt) < MatchController.DT * 0.5:
				c.rhythm_pressed = true
		_idle_steps(m, 1, {a: c})
		if a.charge_time > 0.85:
			break
	var ok := _check(a.rhythm_hits == 3, "expected 3 rhythm hits, got %d" % a.rhythm_hits)
	m.free()
	return ok


func _t_switch() -> bool:
	var m := _sandbox(2, 1)
	var a := m.characters[0]
	var b := m.characters[1]
	m._human_enabled = true
	m.set_human(a)
	a.meter = 0.6
	a.velocity = Vector3(3, 0, 0)
	a.dodge_cooldown = 0.5
	m._give_ball(a, m.balls[0])
	m.switch_human()
	var ok := _check(m.human_character == b and not a.is_human, "did not switch")
	ok = _check(a.meter == 0.6 and a.held_ball != null and a.dodge_cooldown == 0.5 and a.velocity.x == 3.0, "state not preserved") and ok
	m.free()
	return ok


func _t_save() -> bool:
	var sm: Node = load("res://autoload/save_manager.gd").new()
	sm.path = "user://test_profile.json"
	for p in [sm.path, sm.path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	sm.load_profile()
	sm.record_match(true, 3, 2, 1)
	sm.record_match(false, 1, 0, 0)
	var sm2: Node = load("res://autoload/save_manager.gd").new()
	sm2.path = sm.path
	sm2.load_profile()
	var ok := _check(int(sm2.profile["matches_played"]) == 2 and int(sm2.profile["matches_won"]) == 1, "profile not persisted: %s" % str(sm2.profile))
	ok = _check(FileAccess.file_exists(sm.path + ".bak"), "no backup written") and ok
	sm.free()
	sm2.free()
	return ok


func _t_practice() -> bool:
	var m := MatchController.new()
	var r := (load("res://data/match_rules/practice.tres") as MatchRules).duplicate()
	m.setup(r, _defs(["nubbs"]), _defs(ROSTER.slice(3, 6)), 1, 9, false)
	var outs := [0]
	var revives := [0]
	m.character_eliminated.connect(func(c, _b, _t, _d, _cause, _f): if c.team == 1: outs[0] += 1)
	m.character_revived.connect(func(_c): revives[0] += 1)
	m.start_match()
	var dummy_speeds: Array = []
	m.ball_thrown.connect(func(c, b): if c.team == 1: dummy_speeds.append(b.throw_speed))
	for i in 60 * 90:
		m.step(MatchController.DT)
	var ok := _check(m.phase == MatchController.Phase.ACTIVE, "practice left ACTIVE phase: %d" % m.phase)
	ok = _check(outs[0] > 0 and revives[0] > 0, "no dummy outs/revives (outs=%d revives=%d)" % [outs[0], revives[0]]) and ok
	ok = _check(dummy_speeds.size() > 0, "dummies never lobbed a ball for catch practice") and ok
	ok = _check(dummy_speeds.all(func(s): return s <= r.practice_dummy_throw_speed + 0.5), "dummy throws too fast: %s" % str(dummy_speeds)) and ok
	ok = _check(m.characters[0].active or m.match_time - m.characters[0].eliminated_at < 1.1, "practicing creature not revived") and ok
	m.free()
	return ok


func _t_full_matches() -> bool:
	var ok := true
	var configs := [[0, 1], [1, 2], [2, 3], [1, 4]]
	for cfg in configs:
		var m := MatchController.new()
		var diff: int = cfg[0]
		m.setup(_rules(), _defs(ROSTER.slice(0, 3)), _defs(ROSTER.slice(3, 6)), diff, cfg[1], false)
		m.start_match()
		var ticks := 0
		var limit := 60 * 60 * 25
		var throws := 0
		var catches := [0]
		var hits := [0]
		var round_lengths: Array = []
		m.ball_thrown.connect(func(_c, _b): throws += 1)
		m.ball_caught.connect(func(_c, _b, _p): catches[0] += 1)
		m.character_eliminated.connect(func(_c, _b, _t, _d, cause, _f): if cause == &"hit": hits[0] += 1)
		m.round_ended.connect(func(_w): round_lengths.append(snappedf(m.round_time, 0.1)))
		while m.phase != MatchController.Phase.RESULTS and ticks < limit:
			m.step(MatchController.DT)
			ticks += 1
		var done := m.phase == MatchController.Phase.RESULTS
		print("        difficulty %d seed %d: %s winner=%d score=%s rounds=%s time=%.0fs hits=%d catches=%d" % [
			diff, cfg[1], "done" if done else "TIMEOUT", m.winner, str(m.round_wins), str(round_lengths),
			ticks / 60.0, hits[0], catches[0]])
		ok = _check(done, "match did not finish (difficulty %d)" % diff) and ok
		m.free()
	return ok


func _t_lock_on() -> bool:
	var m := _sandbox(1, 2)
	var a := m.characters[0]
	var near := m.characters[1]
	var far := m.characters[2]
	a.position = Vector3(-5, 0, 0)
	near.position = Vector3(5, 0, -3)
	far.position = Vector3(5, 0, 3)
	m._give_ball(a, m.balls[0])
	var cmd := CharacterCommand.new()
	cmd.target_id = far.char_id
	cmd.has_aim = true
	cmd.aim_point = near.position # free aim says "near", lock says "far"
	for i in 30:
		_idle_steps(m, 1, {a: cmd})
	var target := m.resolve_aim_target(a, 20.0)
	var ok := _check(a.lock_target == far, "lock target not stored")
	ok = _check(target.distance_to(far.chest()) < 0.5, "throw not aimed at locked target") and ok
	m.free()
	return ok


func _t_auto_pickup() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	a.position = Vector3(-5, 0, 0)
	var b := m.balls[0]
	b.reset_neutral(Vector3(-3, m.rules.ball_radius, 0))
	var cmd := CharacterCommand.new()
	cmd.move = Vector2(1, 0)
	for i in 30:
		_idle_steps(m, 1, {a: cmd})
	var ok := _check(a.held_ball == b, "did not auto-pick up the ball")
	m.free()
	return ok


func _t_auto_super() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	a.position = Vector3(-5, 0, 0)
	a.meter = 1.0
	var used: Array = []
	m.super_used.connect(func(_c, sid): used.append(sid))
	m._give_ball(a, m.balls[0])
	var hold := CharacterCommand.new()
	hold.throw_held = true
	_idle_steps(m, 1, {a: hold})
	while a.charge_time < a.full_charge_time() + 0.05:
		_idle_steps(m, 1, {a: hold})
	_idle_steps(m, 1)
	var ok := _check(used.size() == 1 and used[0] == a.definition.super_id, "super not fired: %s" % str(used))
	ok = _check(a.meter == 0.0, "meter not spent") and ok
	m.free()
	return ok


func _t_hold_charge() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	m._give_ball(a, m.balls[0])
	var hold := CharacterCommand.new()
	hold.throw_held = true
	_idle_steps(m, int(4.0 * 60), {a: hold})
	var ok := _check(a.held_ball != null and a.charging, "ball was force-released while charging")
	m.free()
	return ok


func _t_turn_rate() -> bool:
	var m := _sandbox(1, 1)
	var a := m.characters[0]
	a.facing = Vector3(1, 0, 0)
	var cmd := CharacterCommand.new()
	cmd.has_aim = true
	cmd.aim_point = a.position + Vector3(-5, 1, 0) # directly behind
	_idle_steps(m, 1, {a: cmd})
	var turned := rad_to_deg(Vector3(1, 0, 0).angle_to(a.facing))
	var ok := _check(turned > 5.0 and turned < 30.0, "first-tick turn should be gradual, got %.1f deg" % turned)
	_idle_steps(m, 30, {a: cmd})
	ok = _check(a.facing.x < -0.99, "never finished turning") and ok
	m.free()
	return ok
