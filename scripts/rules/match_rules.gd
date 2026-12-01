class_name MatchRules
extends Resource
## Every gameplay tuning value lives here (build bible sections 02, 04, 05, 09).
## Initial values are from the bible and are subject to playtesting.

@export_group("Match")
@export var ball_count: int = 3
@export var rounds_to_win: int = 2
@export var max_rounds: int = 7
@export var countdown_time: float = 3.0
@export var rush_time: float = 8.0
@export var round_end_time: float = 3.0
@export var sudden_death_time: float = 90.0
@export var overtime_limit: float = 30.0
@export var tiebreak_time_limit: float = 45.0
@export var sudden_death_extra_balls: int = 2
@export var practice: bool = false
@export var friendly_fire: bool = false

@export_group("Court")
@export var court_half_length: float = 11.0
@export var court_half_width: float = 6.0
@export var activation_line: float = 3.5

@export_group("Movement")
@export var walk_speed: float = 5.5
@export var sprint_speed: float = 8.5
@export var ground_accel: float = 55.0
@export var air_accel: float = 18.0
@export var charge_move_mult: float = 0.85
@export var jump_height: float = 1.3
@export var char_gravity: float = 24.0
@export var dodge_duration: float = 0.35
@export var dodge_cooldown: float = 1.1
@export var dodge_speed: float = 11.0
@export var dodge_radius_scale: float = 0.55
@export var dodge_height_scale: float = 0.55
@export var turn_speed: float = 14.0 ## rad/s; smooth facing so aim never snaps
@export var auto_pickup: bool = true ## walk over a loose ball to grab it
@export var auto_pickup_radius: float = 0.75

@export_group("Catching")
@export var catch_window: float = 0.25
@export var perfect_catch_window: float = 0.09
@export var catch_lockout: float = 0.35
@export var catch_half_angle_deg: float = 75.0
@export var catch_reach: float = 0.55
@export var catch_radius: float = 0.55
@export var block_window: float = 0.3
@export var pickup_radius: float = 1.1
@export var pass_receive_radius: float = 0.9

@export_group("Throwing (Ballistic Drive)")
@export var normal_throw_speed: float = 16.0
@export var charged_throw_speed: float = 24.0
@export var running_bonus: float = 0.25
@export var jump_bonus: float = 0.15
@export var rhythm_bonus: float = 0.20
@export var throw_speed_cap: float = 42.0
@export var super_speed_cap: float = 55.0
@export var full_charge_time: float = 0.85
@export var max_hold_charge: float = 0.0 ## 0 = no forced release (playtest D-016)
@export var quick_tap_time: float = 0.12
@export var perfect_release_window: float = 0.22
@export var rhythm_enabled: bool = false ## optional advanced mechanic (settings)
@export var auto_super: bool = true ## full meter + full-charge throw fires the super
@export var practice_dummy_throw_speed: float = 12.0
@export var perfect_release_mult: float = 1.15
@export var rhythm_beat_interval: float = 0.26
@export var rhythm_tolerance: float = 0.07
@export var live_gravity: float = 6.0
@export var control_error_deg: float = 0.35
@export var aim_assist_cone_deg: float = 15.0
@export var aim_assist_range: float = 20.0
@export var aim_assist_lead: float = 0.5

@export_group("Ball")
@export var ball_radius: float = 0.2
@export var loose_gravity: float = 20.0
@export var bounce: float = 0.55
@export var ground_friction: float = 4.0
@export var rest_speed: float = 1.2

@export_group("Anti-stall")
@export var hold_warning: float = 6.0
@export var hold_drop: float = 8.0

@export_group("Super meter")
@export var meter_hit: float = 0.25
@export var meter_catch: float = 0.20
@export var meter_perfect_catch: float = 0.30
@export var meter_perfect_drive: float = 0.10
@export var meter_near_miss: float = 0.08
@export var meter_block: float = 0.05
@export var near_miss_margin: float = 0.6

@export_group("Revival")
@export var revive_invuln: float = 1.0
@export var practice_revive_time: float = 2.0
