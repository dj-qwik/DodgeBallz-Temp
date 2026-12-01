extends Node3D
## Match scene composition: arena, simulation, camera, local input, effects, HUD, audio.
## Optional user args (after `--`): --autoplay (AI drives the human slot),
## --autoshot=<seconds> (save user://autoshot.png then quit), --seed=<n>.

var match_ctrl: MatchController
var camera: MatchCamera
var hud: MatchHud
var effects: EffectsManager
var human := HumanInput.new()
var _autoplay := false
var _autoshot := -1.0
var _shot_taken := false
var _shot_on_throw := false
var _shot_on_hit := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg == "--autoplay":
			_autoplay = true
		elif arg.begins_with("--autoshot="):
			_autoshot = float(arg.get_slice("=", 1))
		elif arg.begins_with("--seed="):
			GameManager.match_seed = int(arg.get_slice("=", 1))
		elif arg == "--shot-on-throw":
			_shot_on_throw = true
		elif arg == "--shot-on-hit":
			_shot_on_hit = true
	var rules := GameManager.rules_for_mode()
	rules.rhythm_enabled = SettingsManager.rhythm_boost
	ArenaBuilder.build(self, rules)

	var teams := GameManager.build_teams()
	match_ctrl = MatchController.new()
	match_ctrl.name = "Match"
	add_child(match_ctrl)
	match_ctrl.process_mode = Node.PROCESS_MODE_PAUSABLE
	var seed_value := GameManager.match_seed if GameManager.match_seed != 0 else randi()
	match_ctrl.setup(rules, teams[0], teams[1], SettingsManager.difficulty, seed_value, true)

	camera = MatchCamera.new()
	camera.match_ctrl = match_ctrl
	add_child(camera)
	camera.process_mode = Node.PROCESS_MODE_PAUSABLE

	effects = EffectsManager.new()
	add_child(effects)
	effects.process_mode = Node.PROCESS_MODE_PAUSABLE
	effects.bind(match_ctrl, camera)

	hud = MatchHud.new()
	hud.team_names = GameManager.team_names
	add_child(hud)
	hud.bind(match_ctrl)
	hud.rematch_requested.connect(func(): SceneRouter.goto(&"match"))
	hud.menu_requested.connect(func(): SceneRouter.goto(&"main_menu"))
	hud.settings_changed.connect(_apply_settings)

	human.camera = camera
	human.viewport = get_viewport()
	if _autoplay:
		hud.toggle_help()
	else:
		match_ctrl.set_human_controller(human)
	_apply_settings()
	_connect_audio()
	match_ctrl.match_ended.connect(_on_match_ended)
	if _shot_on_hit:
		match_ctrl.character_eliminated.connect(func(_c, _b, tier, _d, cause, _f):
			if tier >= 2 and cause == &"hit" and not _shot_taken:
				_shot_taken = true
				await get_tree().create_timer(0.06, true, false, true).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://autoshot.png")
				print("AUTOSHOT saved on hit tier ", tier)
				get_tree().quit())
	if _shot_on_throw:
		match_ctrl.ball_thrown.connect(func(_c, b):
			if _autoshot < 0.0 and b.throw_speed > 22.0:
				_autoshot = match_ctrl.match_time + 0.1)
	match_ctrl.start_match()


func _apply_settings() -> void:
	match_ctrl.aim_assist = SettingsManager.aim_assist
	human.aim_assist = SettingsManager.aim_assist
	match_ctrl.rhythm_hold = SettingsManager.rhythm_hold
	effects.violence_full = SettingsManager.violence_full
	effects.slow_motion = SettingsManager.slow_motion
	camera.shake_scale = SettingsManager.screen_shake


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		hud.toggle_pause()
	elif event.is_action_pressed(&"toggle_help"):
		hud.toggle_help()


func _process(_delta: float) -> void:
	if _autoshot > 0.0 and not _shot_taken and match_ctrl.match_time >= _autoshot:
		_shot_taken = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://autoshot.png")
		print("AUTOSHOT saved: ", ProjectSettings.globalize_path("user://autoshot.png"))
		get_tree().quit()


func _connect_audio() -> void:
	match_ctrl.ball_thrown.connect(func(_c, b):
		AudioManager.play(&"super" if b.super_id != &"" else &"throw", 0.0, 0.7 + b.throw_speed / 45.0))
	match_ctrl.character_eliminated.connect(func(_c, _b, tier, _d, cause, _f):
		if tier <= 0:
			return
		AudioManager.play(&"thump", 1.0 + tier, randf_range(1.05, 1.2) - tier * 0.08)
		if tier >= 3:
			AudioManager.play(&"block", 0.0, 0.6)
		if cause == &"hit" and SettingsManager.violence_full:
			AudioManager.play(&"splat", -2.0 + tier, randf_range(0.8, 1.2)))
	match_ctrl.ball_caught.connect(func(_c, _b, perfect):
		AudioManager.play(&"catch", 2.0)
		if perfect:
			AudioManager.play(&"perfect", -2.0))
	match_ctrl.ball_blocked.connect(func(_c, _b): AudioManager.play(&"block", 0.0))
	match_ctrl.stall_warning.connect(func(c):
		if c.is_human:
			AudioManager.play(&"warn", -2.0))
	match_ctrl.meter_full.connect(func(c):
		if c.team == 0:
			AudioManager.play(&"meter", -4.0))
	match_ctrl.cue.connect(_on_cue)


func _on_cue(kind: StringName, _pos: Vector3, value: float, ch: DodgeballCharacter) -> void:
	match kind:
		&"bounce":
			AudioManager.play(&"bounce", linear_to_db(value) - 4.0, randf_range(0.9, 1.1))
		&"jump", &"dodge", &"pickup":
			if ch != null and ch.is_human:
				AudioManager.play(kind, -6.0)
		&"beat":
			if ch != null and ch.is_human:
				AudioManager.play(&"beat", -6.0)
		&"beat_hit":
			if ch != null and ch.is_human:
				AudioManager.play(&"beat_hit", -2.0, 1.0 + value * 0.25)
		&"whistle", &"buzzer":
			AudioManager.play(kind, -2.0)


func _on_match_ended(w: int) -> void:
	if match_ctrl.practice or _autoplay:
		return
	var hits := 0
	var catches := 0
	var drives := 0
	for c in match_ctrl.characters:
		if c.team == 0:
			hits += int(c.stats["hits"])
			catches += int(c.stats["catches"])
			drives += int(c.stats["perfect_drives"])
	SaveManager.record_match(w == 0, hits, catches, drives)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
