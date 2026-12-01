extends SceneTree
## Prints match events for one seed: godot --headless --path . -s res://tools/debug/trace_round.gd -- <seed> <difficulty>
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_v := int(args[0]) if args.size() > 0 else 5
	var diff := int(args[1]) if args.size() > 1 else 1
	var ids := ["nubbs", "brick", "skitz", "squeeb", "lunchbox", "glitch"]
	var defs: Array = []
	for id in ids:
		defs.append(load("res://data/characters/%s.tres" % id))
	var m := MatchController.new()
	m.setup((load("res://data/match_rules/standard.tres") as MatchRules).duplicate(), defs.slice(0, 3), defs.slice(3, 6), diff, seed_v, false)
	m.ball_thrown.connect(func(c, b): print("%6.2f THROW %s tier %d speed %.1f" % [m.round_time, c.definition.display_name, b.tier, b.throw_speed]))
	m.ball_caught.connect(func(c, _b, p): print("%6.2f CATCH %s perfect=%s" % [m.round_time, c.definition.display_name, p]))
	m.character_eliminated.connect(func(c, _b, _t, _d, cause, _f): print("%6.2f OUT %s (%s)" % [m.round_time, c.definition.display_name, cause]))
	m.ball_blocked.connect(func(c, _b): print("%6.2f BLOCK %s" % [m.round_time, c.definition.display_name]))
	m.round_ended.connect(func(w): print("%6.2f ROUND END winner %d" % [m.round_time, w]))
	m.start_match()
	var n := 0
	while m.phase != MatchController.Phase.RESULTS and n < 60 * 60 * 20:
		m.step(MatchController.DT)
		n += 1
	m.free()
	quit()
