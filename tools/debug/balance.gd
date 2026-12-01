extends SceneTree
## Average round length / outcome stats: godot --headless --path . -s res://tools/debug/balance.gd -- <matches>
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 8
	var ids := ["nubbs", "brick", "skitz", "squeeb", "lunchbox", "glitch"]
	var defs: Array = []
	for id in ids:
		defs.append(load("res://data/characters/%s.tres" % id))
	for diff in 3:
		var lengths: Array = []
		var wins := [0, 0, 0]
		var st := {"c": 0, "h": 0, "t": 0}
		var tier_counts := [0, 0, 0, 0, 0, 0]
		for s in count:
			var m := MatchController.new()
			m.setup((load("res://data/match_rules/standard.tres") as MatchRules).duplicate(), defs.slice(0, 3), defs.slice(3, 6), diff, 100 + s, false)
			m.round_ended.connect(func(_w): lengths.append(m.round_time))
			m.ball_caught.connect(func(_c, _b, _p): st["c"] += 1)
			m.ball_thrown.connect(func(_c, b): st["t"] += 1; tier_counts[b.tier] += 1)
			m.character_eliminated.connect(func(_c, _b, _t, _d, cause, _f): if cause == &"hit": st["h"] += 1)
			m.start_match()
			var n := 0
			while m.phase != MatchController.Phase.RESULTS and n < 60 * 60 * 30:
				m.step(MatchController.DT)
				n += 1
			wins[m.winner + 1] += 1
			m.free()
		var total := 0.0
		for l in lengths:
			total += l
		lengths.sort()
		print("diff %d: rounds=%d avg=%.1fs median=%.1fs min=%.1f max=%.1f | throws=%d hits=%d catches=%d (hit%%=%.0f) tiers=%s | wins draw/A/B=%s" % [
			diff, lengths.size(), total / lengths.size(), lengths[lengths.size() / 2], lengths[0], lengths[-1],
			st["t"], st["h"], st["c"], 100.0 * st["h"] / maxi(st["t"], 1), str(tier_counts), str(wins)])
	quit()
