class_name ThrowMath
extends RefCounted
## Pure, unit-tested throw and geometry math.


## Ballistic Drive speed formula (build bible section 02).
static func throw_speed(rules: MatchRules, charge_ratio: float, momentum_bonus: float,
		rhythm_bonus: float, perfect_air_release: bool, power_factor: float = 1.0) -> float:
	var speed := lerpf(rules.normal_throw_speed, rules.charged_throw_speed, clampf(charge_ratio, 0.0, 1.0))
	speed *= 1.0 + momentum_bonus
	speed *= 1.0 + rhythm_bonus
	if perfect_air_release:
		speed *= rules.perfect_release_mult
	speed *= power_factor
	return minf(speed, rules.throw_speed_cap)


## Initial velocity with horizontal speed `speed` that reaches `target` under `gravity`.
static func launch_velocity(origin: Vector3, target: Vector3, speed: float, gravity: float) -> Vector3:
	var flat := Vector3(target.x - origin.x, 0.0, target.z - origin.z)
	var dist := flat.length()
	if dist < 0.05:
		return Vector3(0.0, -speed, 0.0)
	var dir := flat / dist
	var t := dist / speed
	var vy := (target.y - origin.y) / t + 0.5 * gravity * t
	vy = clampf(vy, -speed * 0.8, speed * 0.6)
	return dir * speed + Vector3.UP * vy


## Velocity that lands on `target` after exactly `time` seconds.
static func timed_velocity(origin: Vector3, target: Vector3, time: float, gravity: float) -> Vector3:
	var v := (target - origin) / time
	v.y = (target.y - origin.y) / time + 0.5 * gravity * time
	return v


static func dist_point_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.000001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
