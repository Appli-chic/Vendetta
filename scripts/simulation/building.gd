class_name VendettaBuilding
extends RefCounted
## Represents both player/NPC houses (ClsJeuBatiment.cls) and Fief Castles.

var id: int = 0
var is_castle: bool = false
var owner_id: int = -1
var fief_id: int = 0
var team_id: int = 1
var building_type: int = 0  # index into GameDB.buildings (or people_idx for castle)

var x: int = 0
var y: int = 0
var width: int = 64
var height: int = 64
var entry_x: int = 0
var entry_y: int = 0

var hp: float = 0.0
var max_hp: int = 500
var hp_regen_pool: float = 0.0
var built: bool = false
var under_construction: bool = false

var stock: float = 0.0
var max_stock: float = 0.0
var gold: float = 0.0

var crafted_object_stock: Array[int] = []  # parallel to GameDB.buildings[building_type]["crafted_objects"]
var craft_queue: Array[int] = []  # indices into crafted_objects (or obj_idx directly)
var house_inventory: Array[Dictionary] = []  # 32 slots { "obj_idx": int, "count": int }

var is_shop: bool = false
var is_factory: bool = false
var is_market: bool = false
var can_shoot: bool = false
var service_type: int = 0  # 0=none, 1=resurrection, 2=bounty

var anim_frame: int = 0


func _init() -> void:
	var n_inv: int = int(GameDB.persos_cfg.get("house_inv_slots", 32))
	house_inventory.resize(n_inv)
	for i in range(n_inv):
		house_inventory[i] = {"obj_idx": -1, "count": 0}


func is_visible() -> bool:
	return hp > 0.0


func effective_hp() -> float:
	return minf(float(max_hp), hp + hp_regen_pool)


func init_as_castle(p_fief_id: int, p_people_idx: int, p_team_id: int, px: int, py: int, start_age: int) -> void:
	id = p_fief_id
	is_castle = true
	owner_id = -1
	fief_id = p_fief_id
	team_id = p_team_id
	building_type = p_people_idx
	x = px
	y = py
	var ppl: Dictionary = GameDB.peoples[p_people_idx] if p_people_idx >= 0 and p_people_idx < GameDB.peoples.size() else {}
	width = int(ppl.get("castle_w", 128))
	height = int(ppl.get("castle_h", 128))
	entry_x = int(ppl.get("castle_entry_x", 0))
	entry_y = int(ppl.get("castle_entry_y", 0))
	max_hp = int(ppl.get("castle_max_hp", 2000))
	for a in range(1, start_age + 1):
		if a < GameDB.fief_ages.size():
			max_hp += int(GameDB.fief_ages[a].get("castle_hp_bonus", 0))
	hp = float(max_hp)
	hp_regen_pool = 0.0
	built = true
	under_construction = false


func setup_type(b_type: int, p_owner_id: int, p_fief_id: int, p_team_id: int, px: int, py: int) -> void:
	is_castle = false
	owner_id = p_owner_id
	fief_id = p_fief_id
	team_id = p_team_id
	building_type = b_type
	x = px
	y = py
	var bd: Dictionary = GameDB.buildings[b_type]
	width = int(bd.get("width", 64))
	height = int(bd.get("height", 64))
	entry_x = int(bd.get("entry_x", 0))
	entry_y = int(bd.get("entry_y", 0))
	max_hp = int(bd.get("max_hp", 500))
	hp = 1.0
	hp_regen_pool = 0.0
	built = false
	under_construction = true
	stock = 0.0
	max_stock = float(bd.get("max_stock", 0.0))
	is_shop = bool(bd.get("is_shop", false))
	is_factory = bool(bd.get("is_factory", false))
	is_market = bool(bd.get("is_market", false))
	can_shoot = bool(bd.get("can_shoot", false))
	service_type = int(bd.get("service", 0))
	craft_queue.clear()
	var co: Array = bd.get("crafted_objects", [])
	crafted_object_stock.resize(co.size())
	crafted_object_stock.fill(0)


func set_hp(val: float, sim = null) -> void:
	hp = val
	if hp >= float(max_hp):
		hp = float(max_hp)
		under_construction = false
		if not built:
			built = true
			if not is_castle and sim != null:
				if is_market:
					var fief: Fief = sim.fiefs[fief_id]
					if not fief.market_building_ids.has(id):
						fief.market_building_ids.append(id)
				var bd: Dictionary = GameDB.buildings[building_type]
				var gain_obj: int = int(bd.get("gain_object", -1))
				if gain_obj >= 0 and owner_id >= 0 and owner_id < sim.characters.size():
					sim.characters[owner_id].add_inventory_item(gain_obj, 1)
				if bool(bd.get("emperor_only", false)) or bool(bd.get("king", false)):
					pass
	elif hp <= 0.0:
		hp = 0.0
		under_construction = false
		hp_regen_pool = 0.0
		if built:
			built = false
			if not is_castle and sim != null:
				if is_market and fief_id >= 0 and fief_id < sim.fiefs.size():
					sim.fiefs[fief_id].market_building_ids.erase(id)
				var bd: Dictionary = GameDB.buildings[building_type]
				var lose_obj: int = int(bd.get("lose_object", -1))
				if lose_obj >= 0 and owner_id >= 0 and owner_id < sim.characters.size():
					sim.characters[owner_id].remove_all_of_item(lose_obj)
	else:
		if not built:
			under_construction = true


func tick_regen(sim = null) -> void:
	if hp > 0.0 and hp_regen_pool > 0.0 and hp < float(max_hp):
		var step: float = minf(hp_regen_pool, 0.25)
		hp_regen_pool -= step
		set_hp(hp + step, sim)


func get_visual_state() -> int:
	if is_castle:
		if building_type == 0 and fief_id >= 0:
			return 0  # Caller passes fief.age for Human castle
		return 0
	var bd: Dictionary = GameDB.buildings[building_type]
	var stages: int = int(bd.get("build_stages", 5))
	if built:
		if (is_shop or is_factory or (service_type > 0 and max_stock > 0.0)) and stock < 1.0:
			return maxi(0, stages - 1)
		return stages
	return clampi(int(hp / float(maxi(1, max_hp)) * float(stages)), 0, maxi(0, stages - 1))


func step_animation() -> void:
	if is_castle or not is_visible():
		return
	var bd: Dictionary = GameDB.buildings[building_type]
	var n_frames: int = int(bd.get("anim_frames", 1))
	if n_frames > 1:
		anim_frame = (anim_frame + 1) % n_frames


func entry_world_pos(char_w: int, char_h: int) -> Vector2:
	return Vector2(
		float(x) + float(width) * 0.5 - float(char_w) * 0.5 + float(entry_x),
		float(y) + float(height) * 0.5 - float(char_h) * 0.5 + float(entry_y)
	)


func buy_crafted_object(slot_in_shop: int, buyer: VendettaCharacter) -> bool:
	if not is_visible() or not built or slot_in_shop < 0 or slot_in_shop >= crafted_object_stock.size():
		return false
	if crafted_object_stock[slot_in_shop] <= 0:
		return false
	var co: Array = GameDB.buildings[building_type]["crafted_objects"]
	var obj_idx: int = int(co[slot_in_shop])
	var obj: Dictionary = GameDB.objects[obj_idx]
	var buy_mult: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
	var price: float = buyer.bartered_price(float(obj.get("sell_price", 10)) * buy_mult)
	if buyer.gold < price and buyer.id != owner_id:
		return false
	if not buyer.can_add_inventory_item(obj_idx):
		return false
	if buyer.id != owner_id:
		buyer.gold -= price
		gold += price
		buyer.gain_special_skill_xp(3, price)
	crafted_object_stock[slot_in_shop] -= 1
	stock = maxf(0.0, stock - 1.0)
	buyer.add_inventory_item(obj_idx, 1)
	return true


func add_house_inventory(obj_idx: int) -> bool:
	var max_stack: int = int(GameDB.objects[obj_idx].get("stackable", 0))
	if max_stack > 1:
		for s in house_inventory:
			if int(s["obj_idx"]) == obj_idx and int(s["count"]) < max_stack:
				s["count"] = int(s["count"]) + 1
				return true
	for s in house_inventory:
		if int(s["obj_idx"]) < 0:
			s["obj_idx"] = obj_idx
			s["count"] = 1
			return true
	return false


func remove_house_inventory(slot_idx: int, qty: int = 1) -> int:
	if slot_idx < 0 or slot_idx >= house_inventory.size():
		return -1
	var s: Dictionary = house_inventory[slot_idx]
	var obj_idx: int = int(s["obj_idx"])
	if obj_idx < 0:
		return -1
	s["count"] = int(s["count"]) - qty
	if int(s["count"]) <= 0:
		s["obj_idx"] = -1
		s["count"] = 0
	return obj_idx


func to_dict() -> Dictionary:
	return {
		"id": id,
		"is_castle": is_castle,
		"owner_id": owner_id,
		"fief_id": fief_id,
		"team_id": team_id,
		"building_type": building_type,
		"x": x,
		"y": y,
		"width": width,
		"height": height,
		"entry_x": entry_x,
		"entry_y": entry_y,
		"hp": hp,
		"max_hp": max_hp,
		"hp_regen_pool": hp_regen_pool,
		"built": built,
		"under_construction": under_construction,
		"stock": stock,
		"max_stock": max_stock,
		"gold": gold,
		"crafted_object_stock": crafted_object_stock.duplicate(),
		"craft_queue": craft_queue.duplicate(),
		"house_inventory": house_inventory.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	id = int(d.get("id", 0))
	is_castle = bool(d.get("is_castle", false))
	owner_id = int(d.get("owner_id", -1))
	fief_id = int(d.get("fief_id", 0))
	team_id = int(d.get("team_id", 1))
	building_type = int(d.get("building_type", 0))
	x = int(d.get("x", 0))
	y = int(d.get("y", 0))
	if is_castle:
		init_as_castle(fief_id, building_type, team_id, x, y, 0)
	else:
		setup_type(building_type, owner_id, fief_id, team_id, x, y)
	width = int(d.get("width", width))
	height = int(d.get("height", height))
	entry_x = int(d.get("entry_x", entry_x))
	entry_y = int(d.get("entry_y", entry_y))
	hp = float(d.get("hp", hp))
	max_hp = int(d.get("max_hp", max_hp))
	hp_regen_pool = float(d.get("hp_regen_pool", 0.0))
	built = bool(d.get("built", built))
	under_construction = bool(d.get("under_construction", false))
	stock = float(d.get("stock", 0.0))
	max_stock = float(d.get("max_stock", max_stock))
	gold = float(d.get("gold", 0.0))
	crafted_object_stock.clear()
	for v in d.get("crafted_object_stock", []):
		crafted_object_stock.append(int(v))
	craft_queue.clear()
	for v in d.get("craft_queue", []):
		craft_queue.append(int(v))
	var hi: Array = d.get("house_inventory", [])
	for i in range(mini(house_inventory.size(), hi.size())):
		if hi[i] is Dictionary:
			house_inventory[i] = {"obj_idx": int(hi[i].get("obj_idx", -1)), "count": int(hi[i].get("count", 0))}
