class_name CharacterCommand
extends RefCounted
## One simulation tick of intent. Human input, AI and (Phase 4) remote peers all produce
## this same structure; the simulation never reads devices directly.

var move := Vector2.ZERO ## world-space (x, z) direction, length <= 1
var aim_point := Vector3.ZERO
var has_aim := false
var target_id := -1 ## char_id of the locked-on enemy (-1 = free aim)
var sprint := false
var jump := false
var dodge := false
var throw_held := false
var catch_pressed := false
var pickup := false
var pass_pressed := false
var rhythm_pressed := false
var rhythm_held := false
var super_pressed := false
var switch_pressed := false
var taunt := false
