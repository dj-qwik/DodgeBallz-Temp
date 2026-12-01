extends Node
## Persists user settings (atomic writes) and registers the default input map.
## Violence/effects settings change presentation only, never gameplay.

signal settings_changed

const VERSION := 1

var path := "user://settings.cfg"
var violence_full := true
var screen_shake := 1.0
var aim_assist := true
var rhythm_boost := false ## optional advanced mechanic, off by default
var rhythm_hold := false
var slow_motion := true
var difficulty := 1
var master_volume := 0.8


func _ready() -> void:
	InputSetup.register_defaults()
	load_settings()
	apply_audio()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	violence_full = bool(cfg.get_value("presentation", "violence_full", violence_full))
	screen_shake = float(cfg.get_value("presentation", "screen_shake", screen_shake))
	slow_motion = bool(cfg.get_value("presentation", "slow_motion", slow_motion))
	aim_assist = bool(cfg.get_value("gameplay", "aim_assist", aim_assist))
	rhythm_hold = bool(cfg.get_value("accessibility", "rhythm_hold", rhythm_hold))
	rhythm_boost = bool(cfg.get_value("gameplay", "rhythm_boost", rhythm_boost))
	difficulty = int(cfg.get_value("gameplay", "difficulty", difficulty))
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("presentation", "violence_full", violence_full)
	cfg.set_value("presentation", "screen_shake", screen_shake)
	cfg.set_value("presentation", "slow_motion", slow_motion)
	cfg.set_value("gameplay", "aim_assist", aim_assist)
	cfg.set_value("gameplay", "difficulty", difficulty)
	cfg.set_value("accessibility", "rhythm_hold", rhythm_hold)
	cfg.set_value("gameplay", "rhythm_boost", rhythm_boost)
	cfg.set_value("audio", "master_volume", master_volume)
	var tmp := path + ".tmp"
	if cfg.save(tmp) != OK:
		push_error("Settings: could not write %s" % tmp)
		return false
	var ok := DirAccess.rename_absolute(tmp, path) == OK
	apply_audio()
	settings_changed.emit()
	return ok


func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
