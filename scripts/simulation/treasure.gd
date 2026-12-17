class_name Treasure
extends RefCounted
## Lootable treasure chest / bag dropped on ground (ClsJeuTresors.cls).

var id: int = 0
var x: float = 0.0
var y: float = 0.0
var width: int = 26
var height: int = 26
var gold: float = 0.0
var resources: Dictionary = {}  # res_idx -> float qty
var items: Array[Dictionary] = []  # { "obj_idx": int, "count": int }
var active: bool = true


func is_empty() -> bool:
	if gold >= 1.0:
		return false
	for k in resources.keys():
		if float(resources[k]) >= 1.0:
			return false
	return items.is_empty()


func add_resource(res_idx: int, qty: float) -> void:
	if qty <= 0.0:
		return
	resources[res_idx] = float(resources.get(res_idx, 0.0)) + qty


func add_item(obj_idx: int, count: int = 1) -> void:
	if obj_idx < 0 or count <= 0:
		return
	for it in items:
		if int(it["obj_idx"]) == obj_idx:
			it["count"] = int(it["count"]) + count
			return
	items.append({"obj_idx": obj_idx, "count": count})


func get_visual_tier() -> int:
	var val: float = gold
	for k in resources.keys():
		var r_idx: int = int(k)
		if r_idx >= 0 and r_idx < GameDB.resources.size():
			val += float(resources[k]) * float(GameDB.resources[r_idx].get("sell_price", 1.0))
	for it in items:
		var o_idx: int = int(it["obj_idx"])
		if o_idx >= 0 and o_idx < GameDB.objects.size():
			val += float(GameDB.objects[o_idx].get("sell_price", 10)) * float(it["count"])
	if val >= 2000.0:
		return 6
	if val >= 1000.0:
		return 5
	if val >= 500.0:
		return 4
	if val >= 200.0:
		return 3
	if val >= 80.0:
		return 2
	if val >= 20.0:
		return 1
	return 0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"x": x,
		"y": y,
		"gold": gold,
		"resources": resources.duplicate(),
		"items": items.duplicate(true),
		"active": active,
	}


func from_dict(d: Dictionary) -> void:
	id = int(d.get("id", 0))
	x = float(d.get("x", 0.0))
	y = float(d.get("y", 0.0))
	gold = float(d.get("gold", 0.0))
	resources.clear()
	var rd: Dictionary = d.get("resources", {})
	for k in rd.keys():
		resources[int(k)] = float(rd[k])
	items.clear()
	for it in d.get("items", []):
		items.append({"obj_idx": int(it["obj_idx"]), "count": int(it["count"])})
	active = bool(d.get("active", true))
