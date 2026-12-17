class_name Decor
extends RefCounted
## Map decor props: Bridge (0), Flag (1), Fountain (2), Tombstone (3), Cross (4).

var decor_type: int = 0
var x: int = 0
var y: int = 0
var anim_frame: int = 0
var duration: int = -1  # -1 = permanent, >0 ticks down (tombstones)
var active: bool = true


func init_decor(p_type: int, px: int, py: int) -> void:
	decor_type = p_type
	x = px
	y = py
	anim_frame = 0
	if decor_type >= 0 and decor_type < GameDB.decors.size():
		duration = int(GameDB.decors[decor_type].get("duration", -1))
	else:
		duration = -1
	active = true


func tick_slow() -> void:
	if not active:
		return
	if decor_type >= 0 and decor_type < GameDB.decors.size():
		var n_frames: int = int(GameDB.decors[decor_type].get("anim_frames", 1))
		if n_frames > 1:
			anim_frame = (anim_frame + 1) % n_frames
	if duration > 0:
		duration -= 1
		if duration <= 0:
			active = false


func to_dict() -> Dictionary:
	return {"decor_type": decor_type, "x": x, "y": y, "duration": duration}


func from_dict(d: Dictionary) -> void:
	init_decor(int(d.get("decor_type", 0)), int(d.get("x", 0)), int(d.get("y", 0)))
	duration = int(d.get("duration", duration))
