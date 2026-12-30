class_name ResourceNode
extends RefCounted
## Map harvestable resource deposit (ClsJeuRessources.cls).

var id: int = 0
var resource_type: int = 0  # index into GameDB.resources
var appearance: int = 0     # index into GameDB.terrain_resources / Ressources.png slice
var name: String = ""
var x: int = 0
var y: int = 0
var width: int = 32
var height: int = 32
var qty: float = 100.0
var max_qty: float = 100.0


func init_node(p_id: int, terrain_res_idx: int, px: int, py: int) -> void:
	id = p_id
	x = px
	y = py
	set_terrain_resource_type(terrain_res_idx)


func set_terrain_resource_type(terrain_res_idx: int) -> void:
	var n_tr: int = GameDB.terrain_resources.size()
	if n_tr <= 0:
		return
	var idx: int = clampi(terrain_res_idx, 0, n_tr - 1)
	appearance = idx
	var tr: Dictionary = GameDB.terrain_resources[idx]
	resource_type = int(tr.get("resource_type", 0))
	name = str(tr.get("name", ""))
	max_qty = float(tr.get("qty", 100.0))
	qty = max_qty


## Definir_Type_Aleatoire
func set_random_type() -> void:
	var n: int = mini(GameDB.terrain_resources.size(), Peche.BANC)   # the schools of fish are placed apart
	if n <= 0:
		return
	var idx: int = VB.clng(VB.rnd() * n)
	if idx >= n:
		idx = 0
	set_terrain_resource_type(idx)


func is_visible() -> bool:
	return qty > 0.0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"appearance": appearance,
		"x": x,
		"y": y,
		"qty": qty,
	}


func from_dict(d: Dictionary) -> void:
	init_node(int(d.get("id", 0)), int(d.get("appearance", 0)), int(d.get("x", 0)), int(d.get("y", 0)))
	qty = float(d.get("qty", max_qty))


# ================================================================= network
func etat_reseau() -> Array:
	return [id, appearance, x, y, qty]


## The keys of to_dict that changed since `etat`, which is brought up to date
func changements(etat: Array) -> Dictionary:
	var ch: Dictionary = {}
	if qty == etat[4] and x == etat[2] and y == etat[3] and appearance == etat[1] and id == etat[0]:
		return ch
	var d: Dictionary = to_dict()
	var i: int = 0
	for k in d:
		if d[k] != etat[i]:
			ch[k] = d[k]
			etat[i] = d[k]
		i += 1
	return ch


func appliquer_changements(ch: Dictionary, d: Dictionary) -> void:
	if ch.size() == 1 and ch.has("qty"):
		qty = float(ch["qty"])
	else:
		from_dict(d)
