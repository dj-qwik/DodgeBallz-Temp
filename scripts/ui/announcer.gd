class_name Announcer
extends RefCounted
## Picks announcer lines from data/dialogue/announcer.json with a global cooldown and
## repetition prevention. Subtitles only for now (voice is Phase 3).

const COOLDOWN := 2.4

var lines: Dictionary = {}
var _recent: Array[String] = []
var _cooldown_until := 0.0
var _rng := RandomNumberGenerator.new()


func load_lines(path: String) -> void:
	_rng.randomize()
	if not FileAccess.file_exists(path):
		push_warning("Announcer: missing %s" % path)
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		lines = data


func pick(category: String, now: float, priority: bool = false) -> String:
	if not priority and now < _cooldown_until:
		return ""
	var options: Array = lines.get(category, [])
	if options.is_empty():
		return ""
	var pool := options.filter(func(l): return not _recent.has(l))
	if pool.is_empty():
		pool = options
	var line: String = pool[_rng.randi() % pool.size()]
	_recent.append(line)
	if _recent.size() > 8:
		_recent.pop_front()
	_cooldown_until = now + COOLDOWN
	return line
