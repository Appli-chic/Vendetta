class_name Fief
extends RefCounted
## Represents a faction/village/monster lair (ClsJeuFief.cls).

const HP_PER_GOLD: float = 0.2
const MARKET_TX_SPEED: float = 0.02 / 16.0

var id: int = 0
var name: String = "Fief"
var team_id: int = 1
var people_idx: int = 0

var age: int = 0  # 0-based (0 = Age de bois .. 4 = Ere impériale)
var changing_age: bool = false
var age_timer: float = 0.0
var age_timer_max: float = 0.0

var citizen_count: int = 0
var dead_count: int = 0
var emperor_id: int = -1

var gold: float = 0.0
var resources: PackedFloat64Array = PackedFloat64Array()
var market_building_ids: Array[int] = []


func init_fief(p_id: int, p_people_idx: int, p_team: int, p_name: String = "") -> void:
	id = p_id
	people_idx = p_people_idx
	team_id = p_team
	if p_name.is_empty() and people_idx >= 0 and people_idx < GameDB.peoples.size():
		name = str(GameDB.peoples[people_idx].get("name", "Fief %d" % (id + 1)))
	else:
		name = p_name if not p_name.is_empty() else ("Fief %d" % (id + 1))
	resources.resize(GameDB.resources.size())
	resources.fill(0.0)
	emperor_id = -1


func get_resource(res_idx: int) -> float:
	if res_idx < 0 or res_idx >= resources.size():
		return 0.0
	return resources[res_idx]


func set_resource(res_idx: int, val: float) -> void:
	if res_idx < 0 or res_idx >= resources.size():
		return
	resources[res_idx] = maxf(0.0, val)


func add_resource(res_idx: int, delta: float) -> void:
	set_resource(res_idx, get_resource(res_idx) + delta)


func start_age_upgrade(castle: VendettaBuilding, age_speed_coef: float) -> bool:
	if changing_age or age >= GameDB.num_official_ages - 1:
		return false
	var next_age: Dictionary = GameDB.fief_ages[age + 1]
	changing_age = true
	var hp_bonus: int = int(next_age.get("castle_hp_bonus", 500))
	castle.max_hp += hp_bonus
	castle.hp_regen_pool += float(hp_bonus) + 1.0
	age_timer_max = float(next_age.get("duration", 5000)) * age_speed_coef
	age_timer = age_timer_max
	return true


func tick_age_upgrade() -> bool:
	if not changing_age:
		return false
	age_timer -= 1.0
	if age_timer <= 0.0:
		changing_age = false
		age += 1
		return true
	return false


func tick_market_rebalance() -> void:
	if resources.is_empty() or citizen_count <= 0:
		return
	var min_idx: int = -1
	var max_idx: int = -1
	for i in range(resources.size()):
		var r_age: int = int(GameDB.resources[i].get("age", 0))
		if r_age <= age:
			if min_idx < 0 or int(resources[i]) < int(resources[min_idx]):
				min_idx = i
		if max_idx < 0 or int(resources[i]) > int(resources[max_idx]):
			max_idx = i
	if min_idx >= 0 and max_idx >= 0 and absf(resources[max_idx] - resources[min_idx]) > 1.0:
		var delta: float = MARKET_TX_SPEED * float(citizen_count)
		resources[min_idx] += delta
		resources[max_idx] = maxf(0.0, resources[max_idx] - delta)


func buy_resource(res_idx: int, qty: float, buyer: VendettaCharacter, use_market: bool = false, market_bldg: VendettaBuilding = null) -> float:
	if res_idx < 0 or res_idx >= resources.size() or qty <= 0.0:
		return 0.0
	var avail: float = floor(resources[res_idx])
	var actual_qty: float = minf(qty, avail)
	actual_qty = minf(actual_qty, buyer.max_resources() - buyer.get_resource(res_idx))
	if actual_qty <= 0.0:
		return 0.0
	var unit_sell: float = float(GameDB.resources[res_idx].get("sell_price", 1.0))
	var buy_mult: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
	var unit_price: float = buyer.bartered_price(unit_sell * buy_mult)
	if unit_price > 0.0:
		var max_afford: float = floor(buyer.gold / unit_price)
		actual_qty = minf(actual_qty, max_afford)
	if actual_qty <= 0.0:
		return 0.0
	var total_cost: float = actual_qty * unit_price
	buyer.gold -= total_cost
	if use_market and market_bldg != null:
		market_bldg.gold += total_cost
	else:
		gold += total_cost
	resources[res_idx] -= actual_qty
	buyer.add_resource(res_idx, actual_qty)
	buyer.gain_special_skill_xp(3, total_cost)
	return actual_qty


func sell_resource(res_idx: int, qty: float, seller: VendettaCharacter, use_market: bool = false, market_bldg: VendettaBuilding = null) -> float:
	if res_idx < 0 or res_idx >= resources.size() or qty <= 0.0:
		return 0.0
	var held: float = floor(seller.get_resource(res_idx))
	var actual_qty: float = minf(qty, held)
	if actual_qty <= 0.0:
		return 0.0
	var unit_sell: float = float(GameDB.resources[res_idx].get("sell_price", 1.0))
	var gain: float = seller.bartered_sell_price(unit_sell * actual_qty)
	seller.add_resource(res_idx, -actual_qty)
	seller.gold += gain
	resources[res_idx] += actual_qty
	if use_market and market_bldg != null:
		market_bldg.gold = maxf(0.0, market_bldg.gold - gain)
	seller.gain_special_skill_xp(3, gain)
	return gain


func restore_castle(gold_amount: float, donor: VendettaCharacter, castle: VendettaBuilding) -> float:
	var spend: float = minf(gold_amount, donor.gold)
	var needed_hp: float = float(castle.max_hp) - castle.hp - castle.hp_regen_pool
	if needed_hp <= 0.0 or spend <= 0.0:
		return 0.0
	spend = minf(spend, needed_hp / HP_PER_GOLD)
	donor.gold -= spend
	gold += spend
	castle.hp_regen_pool += spend * HP_PER_GOLD
	return spend


func to_dict() -> Dictionary:
	var res_arr: Array[float] = []
	for v in resources:
		res_arr.append(v)
	return {
		"id": id,
		"name": name,
		"team_id": team_id,
		"people_idx": people_idx,
		"age": age,
		"changing_age": changing_age,
		"age_timer": age_timer,
		"age_timer_max": age_timer_max,
		"emperor_id": emperor_id,
		"gold": gold,
		"resources": res_arr,
	}


func from_dict(d: Dictionary) -> void:
	init_fief(int(d.get("id", 0)), int(d.get("people_idx", 0)), int(d.get("team_id", 1)), str(d.get("name", "")))
	age = int(d.get("age", 0))
	changing_age = bool(d.get("changing_age", false))
	age_timer = float(d.get("age_timer", 0.0))
	age_timer_max = float(d.get("age_timer_max", 0.0))
	emperor_id = int(d.get("emperor_id", -1))
	gold = float(d.get("gold", 0.0))
	var res_arr: Array = d.get("resources", [])
	for i in range(mini(resources.size(), res_arr.size())):
		resources[i] = float(res_arr[i])
