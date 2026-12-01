class_name HumanInput
extends RefCounted
## Converts local device input into a CharacterCommand.
## Aiming is a soft lock-on: the enemy nearest the mouse cursor (or in the right-stick
## direction) becomes the target. Throws go at the target, so camera motion can't make
## aim jitter. Running is automatic; walking over a ball picks it up.

const SWITCH_MARGIN := 0.75 ## a new target must be this much closer (in screen px ratio) to steal the lock

var camera: Camera3D
var viewport: Viewport
var aim_assist := true
var target: DodgeballCharacter = null
var _aim := Vector3.ZERO


func get_command(ch: DodgeballCharacter, m: MatchController, _dt: float) -> CharacterCommand:
	var cmd := CharacterCommand.new()
	var fwd := ThrowMath.flat(-camera.global_basis.z).normalized()
	var right := ThrowMath.flat(camera.global_basis.x).normalized()
	var mv := Input.get_vector(&"move_left", &"move_right", &"move_down", &"move_up")
	var world := fwd * mv.y + right * mv.x
	cmd.move = Vector2(world.x, world.z)
	cmd.sprint = mv.length() > 0.5 # auto-run; partial stick tilt walks

	_update_target(ch, m, fwd, right)
	if aim_assist and target != null:
		cmd.target_id = target.char_id
		cmd.aim_point = target.chest()
	else:
		cmd.aim_point = _aim
	cmd.has_aim = true

	cmd.jump = Input.is_action_just_pressed(&"jump")
	cmd.dodge = Input.is_action_just_pressed(&"dodge")
	cmd.throw_held = Input.is_action_pressed(&"throw")
	cmd.catch_pressed = Input.is_action_just_pressed(&"catch")
	cmd.pickup = Input.is_action_just_pressed(&"pickup")
	cmd.pass_pressed = Input.is_action_just_pressed(&"pass")
	cmd.rhythm_pressed = Input.is_action_just_pressed(&"rhythm")
	cmd.rhythm_held = Input.is_action_pressed(&"rhythm")
	cmd.super_pressed = Input.is_action_just_pressed(&"super")
	cmd.switch_pressed = Input.is_action_just_pressed(&"switch")
	cmd.taunt = Input.is_action_just_pressed(&"taunt")
	return cmd


func _update_target(ch: DodgeballCharacter, m: MatchController, fwd: Vector3, right: Vector3) -> void:
	var enemies: Array[DodgeballCharacter] = []
	for e in m.characters:
		if e.active and e.team != ch.team:
			enemies.append(e)
	if target != null and not enemies.has(target):
		target = null
	# free-aim point (used when aim assist is off or nobody is left)
	var mouse := viewport.get_mouse_position()
	var o := camera.project_ray_origin(mouse)
	var d := camera.project_ray_normal(mouse)
	if d.y < -0.001:
		_aim = o + d * ((1.0 - o.y) / d.y)
	if enemies.is_empty():
		return

	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_down", &"aim_up")
	if stick.length() > 0.5:
		# controller: pick the enemy closest to the stick direction
		var dir := (fwd * stick.y + right * stick.x).normalized()
		var best: DodgeballCharacter = null
		var best_ang := INF
		for e in enemies:
			var ang := dir.angle_to(ThrowMath.flat(e.position - ch.position).normalized())
			if ang < best_ang:
				best_ang = ang
				best = e
		target = best
		return

	# mouse: enemy whose on-screen position is nearest the cursor, with hysteresis
	var best_e: DodgeballCharacter = null
	var best_px := INF
	var current_px := INF
	for e in enemies:
		if camera.is_position_behind(e.chest()):
			continue
		var px := camera.unproject_position(e.chest()).distance_to(mouse)
		if e == target:
			current_px = px
		if px < best_px:
			best_px = px
			best_e = e
	if target == null or best_px < current_px * SWITCH_MARGIN:
		target = best_e
