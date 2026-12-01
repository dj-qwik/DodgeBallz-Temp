class_name CharacterDefinition
extends Resource
## Data-driven creature definition. Add characters by adding .tres files in data/characters,
## not by changing core code. Stats are 1-10 per the build bible.

@export var character_id: StringName
@export var display_name: String
@export_multiline var personality: String
@export_range(1, 10) var power: int = 5
@export_range(1, 10) var speed: int = 5
@export_range(1, 10) var catch_skill: int = 5
@export_range(1, 10) var agility: int = 5
@export_range(1, 10) var charge_skill: int = 5
@export_range(1, 10) var control: int = 5
@export var special_id: StringName
@export var special_name: String
@export var super_id: StringName
@export var super_name: String
@export var recruitment_stage: int = 0

@export_group("Body")
@export var hurt_radius: float = 0.38
@export var height: float = 1.6

@export_group("Look (TEMPORARY procedural graybox)")
@export var body_color: Color = Color(0.9, 0.5, 0.2)
@export var belly_color: Color = Color(1.0, 0.8, 0.6)
@export var nose_color: Color = Color(0.85, 0.35, 0.3)
@export var body_scale: Vector3 = Vector3.ONE
@export var head_scale: float = 1.0
@export var nose_scale: Vector3 = Vector3.ONE
@export var arm_scale: float = 1.0
@export var leg_scale: float = 1.0
@export var eye_scale: float = 1.0
@export var foot_scale: float = 1.0
@export var ear_style: int = 0 ## 0 none, 1 round, 2 frills
@export var has_tail: bool = false


func speed_factor() -> float:
	return 0.82 + 0.035 * speed


func power_factor() -> float:
	return 0.85 + 0.03 * power


## Bounded catch timing tolerance multiplier (catch 5 -> 1.0).
func catch_factor() -> float:
	return 0.8 + 0.04 * catch_skill


func charge_time_factor() -> float:
	return 1.15 - 0.03 * charge_skill


func agility_factor() -> float:
	return 1.15 - 0.03 * agility
