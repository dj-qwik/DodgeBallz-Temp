class_name MatchCamera
extends Camera3D
## Elevated third-person match camera: 65 deg FOV, ~40 deg elevation, 8-11 m distance,
## smooth tracking of the controlled creature, trauma-based screen shake.

var match_ctrl: MatchController
var distance := 10.5
var elevation_deg := 40.0
var shake_scale := 1.0
var trauma := 0.0
var _focus := Vector3.ZERO
var _noise_t := 0.0


func _ready() -> void:
	fov = 65.0
	near = 0.1
	far = 150.0
	current = true
	_focus = _desired_focus()
	_apply(Vector3.ZERO)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount * shake_scale, 0.0, 1.0)


func _desired_focus() -> Vector3:
	var p := Vector3(-5.0, 0.0, 0.0)
	if match_ctrl != null and match_ctrl.human_character != null and match_ctrl.human_character.active:
		p = match_ctrl.human_character.position
	return Vector3(lerpf(p.x, 1.5, 0.55), 0.8, p.z * 0.5)


func _process(delta: float) -> void:
	_focus = _focus.lerp(_desired_focus(), 1.0 - exp(-4.0 * delta))
	var shake := Vector3.ZERO
	if trauma > 0.0:
		_noise_t += delta
		var s := trauma * trauma * 0.45
		shake = Vector3(sin(_noise_t * 47.0), sin(_noise_t * 39.0 + 1.3), sin(_noise_t * 53.0 + 2.1)) * s
		trauma = maxf(0.0, trauma - delta * 1.8)
	_apply(shake)


func _apply(shake: Vector3) -> void:
	var el := deg_to_rad(elevation_deg)
	global_position = _focus + Vector3(-cos(el) * distance, sin(el) * distance, 0.0) + shake
	look_at(_focus + shake * 0.4, Vector3.UP)
