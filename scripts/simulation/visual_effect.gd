class_name VisualEffect
extends RefCounted
## Transient visual effect sprite animation & floating combat/gold text.

var effect_idx: int = 0
var x: float = 0.0
var y: float = 0.0
var step: int = 0
var max_steps: int = 1
var step_timer: float = 0.0
var step_duration: float = 1.0
var active: bool = true


func init_effect(p_idx: int, px: float, py: float, target_w: int = 0, target_h: int = 0) -> void:
	effect_idx = p_idx
	if p_idx < 0 or p_idx >= GameDB.effects.size():
		active = false
		return
	var ed: Dictionary = GameDB.effects[p_idx]
	var ew: int = int(ed.get("width", 48))
	var eh: int = int(ed.get("height", 48))
	x = px + float(target_w) * 0.5 - float(ew) * 0.5
	y = py + float(target_h) * 0.5 - float(eh) * 0.5
	max_steps = maxi(1, int(ed.get("steps", 1)))
	step_duration = maxf(0.5, float(ed.get("step_duration", 1.0)))
	step = 0
	step_timer = 0.0
	active = true


func tick() -> void:
	if not active:
		return
	step_timer += 1.0
	if step_timer >= step_duration:
		step_timer = 0.0
		step += 1
		if step >= max_steps:
			active = false
