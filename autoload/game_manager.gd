extends Node
## Roster data and the configuration for the next match.

const ROSTER := [&"nubbs", &"brick", &"skitz", &"squeeb", &"lunchbox", &"glitch"]

var definitions: Dictionary = {}
var player_team: Array = [&"nubbs", &"brick", &"skitz"]
var mode: StringName = &"quick" # quick | practice
var team_names := ["GYM RATS", "WEEKEND WARRIORS"]
var match_seed := 0


func _ready() -> void:
	for id in ROSTER:
		definitions[id] = load("res://data/characters/%s.tres" % id)


func get_def(id: StringName) -> CharacterDefinition:
	return definitions[id]


func build_teams() -> Array:
	var a: Array = []
	var b: Array = []
	for id in player_team:
		a.append(get_def(id))
	for id in ROSTER:
		if not player_team.has(id) and b.size() < 3:
			b.append(get_def(id))
	if mode == &"practice":
		a = [a[0]]
	return [a, b]


func rules_for_mode() -> MatchRules:
	var path := "res://data/match_rules/practice.tres" if mode == &"practice" else "res://data/match_rules/standard.tres"
	return (load(path) as MatchRules).duplicate()
