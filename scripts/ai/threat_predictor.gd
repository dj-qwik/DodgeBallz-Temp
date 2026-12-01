class_name ThreatPredictor
extends RefCounted
## Predicts how close a live ball will pass to a (stationary) character.
## Uses only information visible to a player: ball position and velocity.


## Returns Vector2(time_of_closest_approach, surface_distance). Negative distance = contact.
static func predict(ball: Ball, ch: DodgeballCharacter, horizon: float = 0.9) -> Vector2:
	var best_t := horizon
	var best_d := INF
	var bottom := ch.hurt_bottom()
	var top := ch.position + Vector3(0.0, ch.definition.height - ch.definition.hurt_radius, 0.0)
	var steps := 30
	for i in range(steps + 1):
		var t := horizon * float(i) / float(steps)
		var p := ball.position + ball.velocity * t + Vector3.DOWN * (0.5 * ball.gravity * t * t)
		var d := ThrowMath.dist_point_segment(p, bottom, top)
		if d < best_d:
			best_d = d
			best_t = t
	return Vector2(best_t, best_d - ch.definition.hurt_radius - ball.radius)
