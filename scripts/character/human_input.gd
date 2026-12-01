class_name HumanInput
extends RefCounted
## Converts local device input into a CharacterCommand (camera-relative movement,
## mouse or right-stick aim). The simulation only ever sees the command.

var camera: Camera3D
var viewport: Viewport
var _aim := Vector3.ZERO
var _stick_offset := Vector3.ZERO
var _use_stick := false
var _last_mouse := Vector2.ZERO


func get_command(ch: DodgeballCharacter, _m: MatchController, _dt: float) -> CharacterCommand:
	var cmd := CharacterCommand.new()
	var fwd := ThrowMath.flat(-camera.global_basis.z).normalized()
	var right := ThrowMath.flat(camera.global_basis.x).normalized()
	var mv := Input.get_vector(&"move_left", &"move_right", &"move_down", &"move_up")
	var world := fwd * mv.y + right * mv.x
	cmd.move = Vector2(world.x, world.z)

	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_down", &"aim_up")
	var mouse := viewport.get_mouse_position()
	if stick.length() > 0.3:
		_use_stick = true
		_stick_offset = (fwd * stick.y + right * stick.x).normalized() * 8.0
	elif mouse.distance_to(_last_mouse) > 2.0:
		_use_stick = false
	_last_mouse = mouse
	if _use_stick:
		_aim = ch.position + _stick_offset + Vector3.UP
	else:
		var origin := camera.project_ray_origin(mouse)
		var dir := camera.project_ray_normal(mouse)
		if dir.y < -0.001:
			_aim = origin + dir * ((1.0 - origin.y) / dir.y)
	cmd.aim_point = _aim
	cmd.has_aim = true

	cmd.sprint = Input.is_action_pressed(&"sprint")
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
