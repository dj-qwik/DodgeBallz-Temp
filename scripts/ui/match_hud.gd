class_name MatchHud
extends CanvasLayer
## Match HUD: timer, score, rosters, charge, rhythm, super meter, announcer subtitles,
## help overlay, pause menu and results screen. Reads match state; never writes it.

signal rematch_requested
signal menu_requested
signal settings_changed

const CONTROLS := """MOVE  WASD / left stick  (walk over a ball to grab it)
TARGET  point the mouse at an enemy / right stick
THROW  hold LMB / RT to charge, let go to throw
CATCH  RMB / LT just before the ball hits you
       (holding a ball? RMB blocks instead)
JUMP  Space / A        DODGE  Shift / B
BIG THROW: run, hold to charge, jump, let go at the top
SUPER: when the meter is full, your next full-charge throw
First balls: carry them behind your yellow line before throwing.
extras: Tab switch creature, Q pass, T taunt
F1 hide help   -   Esc pause"""

var m: MatchController
var announcer := Announcer.new()
var team_names := ["GYM RATS", "WEEKEND WARRIORS"]

var _timer_label: Label
var _round_label: Label
var _score_a: Label
var _score_b: Label
var _roster_a: VBoxContainer
var _roster_b: VBoxContainer
var _big: Label
var _big_timer := 0.0
var _sub: Label
var _sub_timer := 0.0
var _status: Label
var _status_timer := 0.0
var _pname: Label
var _meter: ProgressBar
var _charge: ProgressBar
var _rhythm: Array[ColorRect] = []
var _dodge_label: Label
var _help: PanelContainer
var _pause: PanelContainer
var _results: PanelContainer
var _results_body: VBoxContainer
var _player_panel: PanelContainer
var _last_countdown := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	announcer.load_lines("res://data/dialogue/announcer.json")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# top broadcast bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-430, 12)
	top.custom_minimum_size = Vector2(860, 0)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 18)
	root.add_child(top)
	_score_a = UIKit.label("", 30, UIKit.GOLD)
	_score_a.custom_minimum_size = Vector2(320, 0)
	_score_a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(150, 0)
	_timer_label = UIKit.label("0:00", 44)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_label = UIKit.label("ROUND 1", 18, Color(0.85, 0.85, 0.8), 6)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_timer_label)
	mid.add_child(_round_label)
	_score_b = UIKit.label("", 30, UIKit.PURPLE)
	_score_b.custom_minimum_size = Vector2(320, 0)
	top.add_child(_score_a)
	top.add_child(mid)
	top.add_child(_score_b)

	_roster_a = VBoxContainer.new()
	_roster_a.position = Vector2(24, 20)
	root.add_child(_roster_a)
	_roster_b = VBoxContainer.new()
	_roster_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_roster_b.position = Vector2(-270, 20)
	_roster_b.custom_minimum_size = Vector2(250, 0)
	root.add_child(_roster_b)

	_big = UIKit.label("", 110, Color(1.0, 0.85, 0.2), 16)
	_big.set_anchors_preset(Control.PRESET_CENTER)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.position = Vector2(-700, -230)
	_big.custom_minimum_size = Vector2(1400, 200)
	root.add_child(_big)

	_sub = UIKit.label("", 30, Color.WHITE, 8)
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.position = Vector2(-700, -200)
	_sub.custom_minimum_size = Vector2(1400, 40)
	root.add_child(_sub)

	_status = UIKit.label("", 34, Color(1.0, 0.4, 0.3), 10)
	_status.set_anchors_preset(Control.PRESET_CENTER)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.position = Vector2(-500, 60)
	_status.custom_minimum_size = Vector2(1000, 40)
	root.add_child(_status)

	# controlled-player panel
	_player_panel = UIKit.panel()
	_player_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_player_panel.position = Vector2(24, -190)
	root.add_child(_player_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	_player_panel.add_child(pv)
	_pname = UIKit.label("", 26, UIKit.GOLD, 6)
	pv.add_child(_pname)
	pv.add_child(UIKit.label("SUPER", 14, Color(0.9, 0.6, 1.0), 4))
	_meter = UIKit.bar(Color(0.85, 0.3, 1.0), 16)
	pv.add_child(_meter)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	var cl := UIKit.label("CHARGE", 14, Color(1.0, 0.7, 0.3), 4)
	crow.add_child(cl)
	for i in 3:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 16)
		pip.color = Color(0.25, 0.25, 0.25)
		crow.add_child(pip)
		_rhythm.append(pip)
	pv.add_child(crow)
	_charge = UIKit.bar(Color(1.0, 0.55, 0.1), 16)
	pv.add_child(_charge)
	_dodge_label = UIKit.label("", 16, Color(0.7, 0.9, 1.0), 4)
	pv.add_child(_dodge_label)

	# help overlay
	_help = UIKit.panel(Color(0.05, 0.05, 0.05, 0.82))
	_help.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_help.position = Vector2(-640, -330)
	var ht := UIKit.label(CONTROLS, 15, Color(0.92, 0.92, 0.88), 0)
	_help.add_child(ht)
	root.add_child(_help)

	_build_pause(root)
	_build_results(root)


func bind(p_match: MatchController) -> void:
	m = p_match
	m.round_started.connect(_on_round_started)
	m.round_ended.connect(_on_round_ended)
	m.match_ended.connect(_on_match_ended)
	m.character_eliminated.connect(_on_eliminated)
	m.character_revived.connect(_on_revived)
	m.ball_caught.connect(_on_caught)
	m.ball_blocked.connect(_on_blocked)
	m.near_miss.connect(_on_near_miss)
	m.super_used.connect(_on_super)
	m.ball_thrown.connect(_on_thrown)
	m.stall_warning.connect(_on_stall)
	m.notice.connect(_on_notice)
	m.meter_full.connect(_on_meter_full)
	m.sudden_death_started.connect(_on_sudden_death)
	m.tiebreak_started.connect(_on_tiebreak)


func _on_revived(_c: DodgeballCharacter) -> void:
	_say("revive")


func _on_blocked(_c: DodgeballCharacter, _b: Ball) -> void:
	_say("block")


func _on_near_miss(c: DodgeballCharacter, _b: Ball) -> void:
	if c.team == 0:
		_say("near_miss")


func _on_thrown(_c: DodgeballCharacter, b: Ball) -> void:
	if b.perfect_drive:
		_say("perfect_drive", true)
		_flash("PERFECT DRIVE!", 0.9, Color(1.0, 0.4, 0.1))


func _on_stall(c: DodgeballCharacter) -> void:
	if c.is_human:
		_set_status("THROW IT! 2 SECONDS!")
		_say("stall")


func _on_notice(c: DodgeballCharacter, text: String) -> void:
	if c != null and c.is_human:
		_set_status(text)


func _on_meter_full(c: DodgeballCharacter) -> void:
	if c.is_human:
		_set_status("SUPER READY - next full-charge throw!")


func _on_sudden_death() -> void:
	_flash("SUDDEN DEATH", 1.6, Color(1.0, 0.2, 0.2))
	_say("sudden_death", true)


func _on_tiebreak() -> void:
	_flash("1 v 1 TIEBREAK", 1.6, Color(1.0, 0.2, 0.2))
	_say("tiebreak", true)


func _process(delta: float) -> void:
	if m == null:
		return
	_big_timer -= delta
	_sub_timer -= delta
	_status_timer -= delta
	if _big_timer <= 0.0 and m.phase != MatchController.Phase.COUNTDOWN:
		_big.text = ""
	if _sub_timer <= 0.0:
		_sub.text = ""
	if _status_timer <= 0.0:
		_status.text = ""

	if m.phase == MatchController.Phase.COUNTDOWN:
		var n := ceili(m.rules.countdown_time - m.phase_time)
		if n != _last_countdown:
			_last_countdown = n
			_big.text = str(n)
			_big.label_settings.font_color = Color(1.0, 0.85, 0.2)
			AudioManager.play(&"beat", -4.0, 0.6)
	elif _last_countdown != -1:
		_last_countdown = -1
		_flash("RUSH!" if not m.practice else "PRACTICE!", 0.8, Color(1.0, 0.3, 0.1))

	var t := m.round_time
	if m.practice:
		_timer_label.text = "PRACTICE"
		_round_label.text = "Esc for menu"
	else:
		_timer_label.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
		var rl := "ROUND %d" % m.round_number
		if m.tiebreak:
			rl += "  - TIEBREAK"
		elif m.sudden_death:
			rl += "  - SUDDEN DEATH"
		_round_label.text = rl
	_score_a.text = "%s %s" % [team_names[0], _pips(m.round_wins[0])]
	_score_b.text = "%s %s" % [_pips(m.round_wins[1]), team_names[1]]
	_update_roster(_roster_a, 0)
	_update_roster(_roster_b, 1)

	var h := m.human_character
	_player_panel.visible = h != null and h.active
	if _player_panel.visible:
		_pname.text = "%s  -  %s" % [h.definition.display_name.to_upper(), h.definition.super_name]
		_meter.value = h.meter
		var ratio := 0.0
		if h.charging:
			ratio = clampf(h.charge_time / h.full_charge_time(), 0.0, 1.0)
		_charge.value = ratio
		_update_prompts(h)
		for k in 3:
			_rhythm[k].visible = m.rules.rhythm_enabled
			var col := Color(0.25, 0.25, 0.25)
			if h.charging:
				if h.rhythm_consumed[k]:
					col = Color(0.2, 1.0, 0.3) if k < h.rhythm_hits else Color(0.6, 0.15, 0.1)
				elif absf(h.charge_time - h.rhythm_beat_time(k)) < m.rules.rhythm_tolerance:
					col = Color(1.0, 1.0, 0.3)
				elif h.charge_time > h.rhythm_beat_time(k):
					col = Color(0.6, 0.15, 0.1)
			_rhythm[k].color = col
		var bits: Array[String] = []
		bits.append("DODGE READY" if h.dodge_cooldown <= 0.0 else "dodge %.1fs" % h.dodge_cooldown)
		if h.held_ball != null and h.held_ball.rush_restricted:
			bits.append("CARRY BACK!")
		elif h.held_ball != null:
			bits.append("ARMED  %.1fs" % h.hold_time)
		_dodge_label.text = "   ".join(bits)


## Coaching prompts: CATCH! when a ball is about to arrive, RELEASE! at the top of a jump.
func _update_prompts(h: DodgeballCharacter) -> void:
	if h.charging and not h.on_ground and h.charge_time >= h.full_charge_time() \
			and h.near_apex(m.rules.perfect_release_window * 0.5 + 0.05):
		_status.text = "RELEASE!"
		_status.label_settings.font_color = Color(1.0, 0.85, 0.2)
		_status_timer = 0.15
		return
	if h.held_ball != null or h.catch_timer > 0.0:
		return
	for b in m.balls:
		if b.state == Ball.State.LIVE and b.owner_team != h.team:
			var pr := ThreatPredictor.predict(b, h, 0.5)
			if pr.y < 0.3 and pr.x <= 0.4:
				_status.text = "CATCH!  (right-click)"
				_status.label_settings.font_color = Color(0.4, 1.0, 0.5)
				_status_timer = 0.15
				return


func _pips(n: int) -> String:
	var s := ""
	for i in m.rules.rounds_to_win:
		s += "●" if i < n else "○"
	return s


func _update_roster(box: VBoxContainer, team: int) -> void:
	var members: Array[DodgeballCharacter] = []
	for c in m.characters:
		if c.team == team:
			members.append(c)
	while box.get_child_count() < members.size():
		box.add_child(UIKit.label("", 20, Color.WHITE, 6))
	for i in members.size():
		var c := members[i]
		var l: Label = box.get_child(i)
		var mark := "▶ " if c.is_human else ""
		var meter := " ★" if c.meter >= 1.0 else ""
		l.text = "%s%s%s" % [mark, c.definition.display_name, meter] if c.active else "✖ %s (out)" % c.definition.display_name
		l.label_settings.font_color = (UIKit.GOLD if team == 0 else UIKit.PURPLE) if c.active else Color(0.5, 0.5, 0.5)
		if team == 1:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size = Vector2(250, 0)


func _flash(text: String, seconds: float, color: Color) -> void:
	_big.text = text
	_big.label_settings.font_color = color
	_big_timer = seconds


func _set_status(text: String) -> void:
	_status.text = text
	_status.label_settings.font_color = Color(1.0, 0.4, 0.3)
	_status_timer = 1.8


func _say(category: String, priority: bool = false) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var line := announcer.pick(category, now, priority)
	if line != "":
		_sub.text = "\"%s\"" % line
		_sub_timer = 3.0


func _on_round_started(n: int) -> void:
	_say("round_start", true)
	_round_label.text = "ROUND %d" % n


func _on_round_ended(w: int) -> void:
	if w == -1:
		_flash("DRAW - REPLAY", 2.5, Color.WHITE)
	else:
		_flash("ROUND TO\n%s" % team_names[w], 2.5, UIKit.GOLD if w == 0 else UIKit.PURPLE)
		_say("round_win" if w == 0 else "round_lose", true)


func _on_eliminated(_c: DodgeballCharacter, _b: Ball, tier: int, _d: Vector3, cause: StringName, _f: Vector3) -> void:
	if cause == &"caught" or tier <= 0:
		return
	_say("big_hit" if tier >= 3 else "hit")


func _on_caught(c: DodgeballCharacter, _b: Ball, perfect: bool) -> void:
	if perfect:
		_flash("PERFECT CATCH!", 0.9, Color(0.4, 1.0, 0.5))
		_say("perfect_catch", true)
	else:
		_say("caught_out")
	if c.is_human and not perfect:
		_set_status("CAUGHT IT!")


func _on_super(c: DodgeballCharacter, _sid: StringName) -> void:
	_flash(c.definition.super_name.to_upper() + "!", 1.1, Color(1.0, 0.3, 1.0))
	_say("super", true)


# --- pause -------------------------------------------------------------------------------

func toggle_help() -> void:
	_help.visible = not _help.visible


func toggle_pause() -> void:
	if _results.visible:
		return
	_pause.visible = not _pause.visible
	get_tree().paused = _pause.visible
	if _pause.visible:
		var first := SceneRouter.find_focus_target(_pause)
		if first != null:
			first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# controller B closes the pause menu (Esc is already the pause toggle)
	if _pause.visible and event is InputEventJoypadButton and event.is_action_pressed(&"ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()


func _build_pause(root: Control) -> void:
	_pause = UIKit.panel(Color(0.06, 0.05, 0.05, 0.95))
	_pause.set_anchors_preset(Control.PRESET_CENTER)
	_pause.position = Vector2(-220, -260)
	_pause.visible = false
	root.add_child(_pause)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	v.add_child(UIKit.label("PAUSED", 48, UIKit.ORANGE))
	var resume := UIKit.button("RESUME")
	resume.pressed.connect(toggle_pause)
	v.add_child(resume)
	var restart := UIKit.button("RESTART MATCH")
	restart.pressed.connect(func(): rematch_requested.emit())
	v.add_child(restart)
	var menu := UIKit.button("MAIN MENU")
	menu.pressed.connect(func(): menu_requested.emit())
	v.add_child(menu)
	v.add_child(_toggle("Full violence", SettingsManager.violence_full, func(on): SettingsManager.violence_full = on))
	v.add_child(_toggle("Screen shake & flashes", SettingsManager.screen_shake > 0.0, func(on): SettingsManager.screen_shake = 1.0 if on else 0.0))
	v.add_child(_toggle("Aim assist", SettingsManager.aim_assist, func(on): SettingsManager.aim_assist = on))
	v.add_child(_toggle("Slow-mo on perfect catch", SettingsManager.slow_motion, func(on): SettingsManager.slow_motion = on))
	v.add_child(_toggle("Rhythm boost (advanced, next match)", SettingsManager.rhythm_boost, func(on): SettingsManager.rhythm_boost = on))


func _toggle(text: String, value: bool, setter: Callable) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = text
	cb.button_pressed = value
	cb.add_theme_font_size_override("font_size", 20)
	cb.toggled.connect(func(on):
		setter.call(on)
		SettingsManager.save_settings()
		settings_changed.emit())
	return cb


# --- results --------------------------------------------------------------------------------

func _build_results(root: Control) -> void:
	_results = UIKit.panel(Color(0.06, 0.05, 0.05, 0.95))
	_results.set_anchors_preset(Control.PRESET_CENTER)
	_results.position = Vector2(-430, -300)
	_results.custom_minimum_size = Vector2(860, 0)
	_results.visible = false
	root.add_child(_results)
	_results_body = VBoxContainer.new()
	_results_body.add_theme_constant_override("separation", 10)
	_results.add_child(_results_body)


func _on_match_ended(w: int) -> void:
	for c in _results_body.get_children():
		c.queue_free()
	var title := "DRAW"
	var col := Color.WHITE
	if w >= 0:
		title = "%s WIN!" % team_names[w]
		col = UIKit.GOLD if w == 0 else UIKit.PURPLE
		_say("match_win" if w == 0 else "match_lose", true)
	_results_body.add_child(UIKit.label(title, 56, col, 12))
	_results_body.add_child(UIKit.label("Rounds %d - %d" % [m.round_wins[0], m.round_wins[1]], 26))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 28)
	for h in ["CREATURE", "THROWS", "HITS", "CATCHES", "OUTS", "P.DRIVES"]:
		grid.add_child(UIKit.label(h, 18, UIKit.ORANGE, 4))
	for c in m.characters:
		var tc := UIKit.GOLD if c.team == 0 else UIKit.PURPLE
		grid.add_child(UIKit.label(c.definition.display_name, 20, tc, 4))
		for k in ["throws", "hits", "catches", "outs", "perfect_drives"]:
			grid.add_child(UIKit.label(str(c.stats[k]), 20, Color.WHITE, 4))
	_results_body.add_child(grid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var again := UIKit.button("REMATCH")
	again.pressed.connect(func(): rematch_requested.emit())
	var menu := UIKit.button("MAIN MENU")
	menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(again)
	row.add_child(menu)
	_results_body.add_child(row)
	_results.visible = true
	again.grab_focus()
