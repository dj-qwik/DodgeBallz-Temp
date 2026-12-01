extends Node
## Versioned player profile with atomic writes, an automatic backup and migration.
## Phase 5 will extend this with recruits, gear and campaign progress.

const VERSION := 1

var path := "user://profile.json"
var profile: Dictionary = {}


func _ready() -> void:
	load_profile()


func default_profile() -> Dictionary:
	return {
		"version": VERSION,
		"matches_played": 0,
		"matches_won": 0,
		"total_hits": 0,
		"total_catches": 0,
		"perfect_drives": 0,
	}


func load_profile() -> void:
	profile = default_profile()
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if data is Dictionary:
				profile = _migrate(data)
				return


func _migrate(data: Dictionary) -> Dictionary:
	var out := default_profile()
	for k in data:
		out[k] = data[k]
	out["version"] = VERSION
	return out


func save_profile() -> bool:
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Save: cannot open %s" % tmp)
		return false
	f.store_string(JSON.stringify(profile, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK


func record_match(won: bool, hits: int, catches: int, perfect_drives: int) -> void:
	profile["matches_played"] = int(profile["matches_played"]) + 1
	if won:
		profile["matches_won"] = int(profile["matches_won"]) + 1
	profile["total_hits"] = int(profile["total_hits"]) + hits
	profile["total_catches"] = int(profile["total_catches"]) + catches
	profile["perfect_drives"] = int(profile["perfect_drives"]) + perfect_drives
	save_profile()
