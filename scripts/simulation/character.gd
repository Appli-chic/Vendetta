class_name VendettaCharacter
extends RefCounted
## Complete character state, stats, inventory/equipment, XP/skills, movement,
## and action state machine (faithful port of ClsJeuPerso.cls).

const ACTION_IDLE: int = 0
const ACTION_MOVE: int = 1
const ACTION_GATHER: int = 2
const ACTION_BUILD: int = 6
const ACTION_REST: int = 100
const ACTION_WORK_INIT: int = 101
const ACTION_WORK: int = 102
const ACTION_ENTER_SHOP: int = 201
const ACTION_ENTER_OWN_CASTLE: int = 202
const ACTION_ENTER_ALLY_CASTLE: int = 203
const ACTION_PICKUP_TREASURE: int = 204
const ACTION_GIVE: int = 205
const ACTION_SELL_CASTLE: int = 206
const ACTION_SELL_MARKET: int = 207
const ACTION_ATTACK_CHAR: int = 300
const ACTION_ATTACK_HOUSE: int = 301
const ACTION_ATTACK_CASTLE: int = 302
const ACTION_ATTACK_GROUND: int = 303
const ACTION_RESURRECT: int = 400
const ACTION_CRAFT: int = 500
const ACTION_PREPARE_SERVICE: int = 600

const COEF_EXP_HP: float = 20.0
const COEF_EXP_ENERGY: float = 20.0
const COEF_EXP_MAGIC: float = 20.0
const COEF_EXP_MORALE: float = 20.0
const COEF_EXP_ATTACK: float = 400.0
const COEF_EXP_DEFENSE: float = 250.0
const COEF_EXP_SPEC: float = 20.0
const COEF_EXP_RES: float = 15.0
const COEF_EXP_OBJ: float = 20.0
const COEF_EXP_SRV: float = 20.0

# Identity & Affiliation
var id: int = 0
var name: String = "Hero"
var race_idx: int = 0
var female: bool = false
var fief_id: int = 0
var team_id: int = 1
var original_team_id: int = 1
var is_player: bool = false
var is_ai: bool = true
var is_summon: bool = false
var is_projectile: bool = false
var master_id: int = -1
var soldiers_count: int = 0
var emperor: bool = false
var title_str: String = ""

# Position & Movement
var x: float = 0.0
var y: float = 0.0
var width: int = 24
var height: int = 32
var dir_x: float = 0.0
var dir_y: float = 0.0
var target_ground_x: float = 0.0
var target_ground_y: float = 0.0
var step_len: float = 0.0
var max_step_len: float = 4.0
var acceleration: float = 1.0
var bonus_move: float = 0.0
var bonus_speed: float = 0.0
var walk_step: int = 1
var facing: int = 3  # 1=Up, 2=Right, 3=Down, 4=Left
var moving: bool = false

# Location Flags
var alive: bool = true
var in_own_house: bool = false
var in_other_house: bool = false
var in_own_castle: bool = false
var in_other_castle: bool = false

# Action & Targets
var action: int = ACTION_IDLE
var target_char_id: int = -1
var target_house_id: int = -1
var target_castle_id: int = -1
var target_resource_id: int = -1
var target_treasure_id: int = -1
var repair_target_house: bool = false
var craft_progress: float = 0.0
var current_resource_gathering: int = -1

# AI / Army State
var use_ai_script: bool = false
var ai_script_name: String = ""
var ai_order: int = 0  # 0=none, 1=atk char, 2=atk house, 3=atk castle, 4=guard char
var ai_target_id: int = -1
var attitude: int = 0  # 0=cover, 1=defensive, 2=aggressive, 3=hold, 4=patrol
var formation: int = 0
var master_offset_x: float = 0.0
var master_offset_y: float = 0.0
var ai_pacific: bool = false
var ai_eat: bool = true
var ai_reckless: bool = false
var ai_protector: bool = false
var ai_egoist: bool = false
var ai_incommandable: bool = false
var ai_equip_mode: int = 0  # 0=auto, 1=work, 2=combat
var ai_berserk: int = 0
var bonus_berserk: int = 0

# Base Stats & Gauges
var hp: float = 20.0
var max_hp: int = 20
var bonus_max_hp: int = 20
var hp_regen_pool: float = 0.0

var energy: float = 20.0
var max_energy: int = 20
var bonus_max_energy: int = 20
var energy_regen_pool: float = 0.0

var magic: float = 20.0
var max_magic: int = 20
var bonus_max_magic: int = 20
var magic_regen_pool: float = 0.0

var morale: float = 20.0
var max_morale: int = 20
var bonus_max_morale: int = 20
var morale_regen_pool: float = 0.0

var attack: float = 20.0
var max_attack: int = 20
var bonus_max_attack: int = 20

var defense: float = 20.0
var max_defense: int = 20
var bonus_max_defense: int = 20

var vitality: float = 1.0
var bonus_vitality: float = 1.0
var armor: int = 0
var bonus_armor: int = 0
var attack_range: int = 0
var bonus_attack_range: int = 0
var aoe_radius: int = 0
var attack_effect: int = -1
var bonus_attack_effect: int = -1
var attack_resistance: int = 0
var bonus_attack_resistance: int = 0
var attack_cause_effects: Array[int] = []
var projectile_race: int = -1
var projectile_count: int = 1
var auto_attack: bool = false
var attack_cooldown_max: int = 0
var attack_cooldown: int = 0
var stun_ticks: int = 0

var flying: bool = false
var bonus_flying: bool = false
var trample: int = 0
var unattackable: bool = false
var untiring: bool = false
var kamikaze: bool = false
var full_restore: bool = false
var speech_enabled: bool = true
var gain_experience: bool = true
var equip_level: int = 1
var auto_resurrection: bool = false
var resurrection_lives: int = -1
var resurrection_timer: float = 0.0
var resurrection_speed: float = 2.5

var regen_hp: float = 0.0
var regen_energy: float = 0.0
var regen_magic: float = 0.0025
var regen_morale: float = 0.0
var bonus_regen_hp: float = 0.0
var bonus_regen_energy: float = 0.0
var bonus_regen_magic: float = 0.0
var bonus_regen_morale: float = 0.0

var poison_dps: float = 0.0
var poison_attacker_id: int = -1
var cost_hp: float = 0.0
var cost_energy: float = 0.0
var cost_magic: float = 0.0
var cost_morale: float = 0.0
var cost_gold: int = 0
var cost_res_idx: int = -1
var cost_res_qty: float = 0.0
var gen_gold: float = 0.0
var gen_resources: PackedFloat32Array = PackedFloat32Array()

var base_resistances: PackedFloat32Array = PackedFloat32Array()
var bonus_resistances: PackedFloat32Array = PackedFloat32Array()

# XP & Skill Arrays
var xp_hp: float = 0.0
var lvl_hp: int = 0
var xp_next_hp: float = 20.0
var xp_energy: float = 0.0
var lvl_energy: int = 0
var xp_next_energy: float = 20.0
var xp_magic: float = 0.0
var lvl_magic: int = 0
var xp_next_magic: float = 20.0
var xp_morale: float = 0.0
var lvl_morale: int = 0
var xp_next_morale: float = 20.0
var xp_attack: float = 0.0
var lvl_attack: int = 0
var xp_next_attack: float = 400.0
var xp_defense: float = 0.0
var lvl_defense: int = 0
var xp_next_defense: float = 250.0

var special_skills: PackedInt32Array = PackedInt32Array()
var bonus_special_skills: PackedInt32Array = PackedInt32Array()
var xp_special_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_special_skills: PackedFloat64Array = PackedFloat64Array()

var resource_skills: PackedInt32Array = PackedInt32Array()
var bonus_resource_skills: PackedInt32Array = PackedInt32Array()
var xp_resource_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_resource_skills: PackedFloat64Array = PackedFloat64Array()

var service_skills: PackedInt32Array = PackedInt32Array()
var bonus_service_skills: PackedInt32Array = PackedInt32Array()
var xp_service_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_service_skills: PackedFloat64Array = PackedFloat64Array()

var object_skills: PackedInt32Array = PackedInt32Array()
var bonus_object_skills: PackedInt32Array = PackedInt32Array()
var xp_object_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_object_skills: PackedFloat64Array = PackedFloat64Array()

# Economy & Gear
var gold: float = 0.0
var resources: PackedFloat64Array = PackedFloat64Array()
var bonus_max_resources_race: int = 0
var bonus_max_resources_obj: int = 0
var equipped: Array[int] = []  # 11 slots: obj_idx or -1
var inventory: Array[Dictionary] = []  # 32 slots: { "obj_idx": int, "count": int, "hotkey": int }
var auto_restore: Array[bool] = [false, false, false, false]
var auto_restore_threshold: float = 0.5
var auto_restore_thresholds: Array[float] = [0.5, 0.5, 0.5, 0.5]
var auto_service: bool = false
var obj_hotkeys: Dictionary = {}  # int(obj_idx) -> int(1..27)

# Cursor-attached selection (ObjetSelectionne / RessourcesSelectionnees / ArgentSelectionne)
var selected_obj_idx: int = -1
var selected_from_house: bool = false
var selected_gold: float = 0.0
var selected_resources: Dictionary = {}  # int(res_idx) -> float(qty)

# Effects & Cooldowns
var temp_effects: Array[Dictionary] = []  # { "obj_idx": int, "duration": int, "max_duration": int, "owner_id": int }
var cooldowns: Array[Dictionary] = []     # { "obj_idx": int, "remaining": int }

# Appearance Metadata
var appearance_files: Array[String] = []  # layered files for customizable races (Body, Hair, Clothes)
var race_sprite_file: String = ""         # specific sprite file for sprite-based races
var appearance_locked: bool = false
var appearance_overlays: Array[Dictionary] = []  # { "file": String, "is_mount": bool, "obj_idx": int }
var mount_obj_idx: int = -1

# Stats & Speech
var bestiary: Dictionary = {}  # race_idx -> int kills
var kills_chars: int = 0
var kills_buildings: int = 0
var speech_text: String = ""
var speech_timer: int = 0

# Projectile-specific fields
var projectile_target_type: int = 0  # 0=char, 1=house, 2=castle, 3=ground
var projectile_life: int = 120


func init_from_race(p_id: int, p_race_idx: int, p_female: bool = false, p_fief_id: int = 0, p_team_id: int = 1) -> void:
	id = p_id
	race_idx = clampi(p_race_idx, 0, maxi(0, GameDB.races.size() - 1))
	female = p_female
	fief_id = p_fief_id
	team_id = p_team_id
	original_team_id = p_team_id

	var n_res: int = GameDB.resources.size()
	var n_spec: int = maxi(4, GameDB.special_skills.size())
	var n_srv: int = maxi(2, GameDB.services.size() - 1)
	var n_obj_sk: int = maxi(1, GameDB.object_skills.size())
	var n_rst: int = maxi(8, GameDB.resistances.size())

	resources.resize(n_res)
	resources.fill(0.0)
	gen_resources.resize(n_res)
	gen_resources.fill(0.0)

	base_resistances.resize(n_rst)
	bonus_resistances.resize(n_rst)
	base_resistances.fill(GameDB.res_default)
	bonus_resistances.fill(GameDB.res_default)

	var spec_start: int = int(GameDB.persos_cfg.get("start_special_lvl", 20))
	var res_start: int = int(GameDB.persos_cfg.get("max_resources", 20))
	var srv_start: int = int(GameDB.persos_cfg.get("start_service_lvl", 20))
	var obj_start: int = int(GameDB.persos_cfg.get("start_object_lvl", 20))

	special_skills.resize(n_spec); special_skills.fill(spec_start)
	bonus_special_skills.resize(n_spec); bonus_special_skills.fill(spec_start)
	xp_special_skills.resize(n_spec); xp_special_skills.fill(0.0)
	xp_next_special_skills.resize(n_spec); xp_next_special_skills.fill(COEF_EXP_SPEC)

	resource_skills.resize(n_res); resource_skills.fill(res_start)
	bonus_resource_skills.resize(n_res); bonus_resource_skills.fill(res_start)
	xp_resource_skills.resize(n_res); xp_resource_skills.fill(0.0)
	xp_next_resource_skills.resize(n_res); xp_next_resource_skills.fill(COEF_EXP_RES)

	service_skills.resize(n_srv); service_skills.fill(srv_start)
	bonus_service_skills.resize(n_srv); bonus_service_skills.fill(srv_start)
	xp_service_skills.resize(n_srv); xp_service_skills.fill(0.0)
	xp_next_service_skills.resize(n_srv); xp_next_service_skills.fill(COEF_EXP_SRV)

	object_skills.resize(n_obj_sk); object_skills.fill(obj_start)
	bonus_object_skills.resize(n_obj_sk); bonus_object_skills.fill(obj_start)
	xp_object_skills.resize(n_obj_sk); xp_object_skills.fill(0.0)
	xp_next_object_skills.resize(n_obj_sk); xp_next_object_skills.fill(COEF_EXP_OBJ)

	var eq_slots: int = int(GameDB.persos_cfg.get("equip_slots", 11))
	equipped.resize(eq_slots)
	equipped.fill(-1)

	var inv_slots: int = int(GameDB.persos_cfg.get("inv_slots", 32))
	inventory.resize(inv_slots)
	for i in range(inv_slots):
		inventory[i] = {"obj_idx": -1, "count": 0, "hotkey": 0}

	_apply_race_params()
	recalculate_bonuses()
	hp = float(bonus_max_hp)
	energy = float(bonus_max_energy)
	magic = float(bonus_max_magic)
	morale = float(bonus_max_morale)
	attack = float(bonus_max_attack)
	defense = float(bonus_max_defense)


func _apply_race_params() -> void:
	if race_idx < 0 or race_idx >= GameDB.races.size() or GameDB.races[race_idx].is_empty():
		return
	var r: Dictionary = GameDB.races[race_idx]
	if bool(r.get("restrict_male", false)):
		female = true
	elif bool(r.get("restrict_female", false)):
		female = false

	name = GameDB.get_random_name(female) if bool(r.get("random_name", false)) else GameDB.get_race_name(race_idx, female)
	width = int(r.get("width", 24))
	height = int(r.get("height", 32))
	max_hp = int(r.get("hp", 20))
	max_energy = int(r.get("energy", 20))
	max_magic = int(r.get("magic", 20))
	max_morale = int(r.get("morale", 20))
	max_attack = int(r.get("attack", 20))
	max_defense = int(r.get("defense", 20))

	regen_hp = float(r.get("regen_hp", 0.0))
	regen_energy = float(r.get("regen_energy", 0.0))
	regen_magic = float(r.get("regen_magic", 0.0025))
	regen_morale = float(r.get("regen_morale", 0.0))

	speech_enabled = bool(r.get("speech", false))
	gain_experience = bool(r.get("experience", false))
	equip_level = int(r.get("equip_level", 0))
	flying = bool(r.get("flying", false))
	bonus_max_resources_race = int(r.get("bonus_max_resources", 0))
	attack_range = int(r.get("attack_range", 0))
	attack_effect = int(r.get("attack_effect", -1))
	attack_resistance = maxi(0, int(r.get("attack_resistance", 0)))
	armor = int(r.get("armor", 0))
	var spd: int = int(r.get("speed", -1))
	max_step_len = float(spd) if spd >= 0 else float(GameDB.persos_cfg.get("speed", 4))
	var acc: int = int(r.get("acceleration", -1))
	acceleration = float(acc) if acc >= 0 else float(GameDB.persos_cfg.get("acceleration", 1))
	trample = int(r.get("trample", 0))
	unattackable = bool(r.get("unattackable", false))
	auto_resurrection = bool(r.get("auto_resurrection", false))
	ai_pacific = bool(r.get("ia_pacific", false))
	ai_eat = bool(r.get("ia_eat", false))
	ai_reckless = bool(r.get("ia_reckless", false))
	ai_incommandable = bool(r.get("ia_incommandable", false))
	ai_berserk = int(r.get("ia_berserk", 0))
	untiring = bool(r.get("untiring", false))
	kamikaze = bool(r.get("kamikaze", false))
	full_restore = bool(r.get("full_restore", false))
	appearance_locked = bool(r.get("appearance_locked", false))
	var ia_f: String = str(r.get("ia_file", ""))
	if not ia_f.is_empty():
		ai_script_name = ia_f
		use_ai_script = true

	var r_res: Array = r.get("resistances", [])
	for i in range(mini(base_resistances.size(), r_res.size())):
		base_resistances[i] = float(r_res[i])

	gold = float(r.get("start_gold", 0.0))
	var s_res: Dictionary = r.get("start_resources", {})
	for k in s_res.keys():
		add_resource(int(k), float(s_res[k]))

	# Default appearance selection
	randomize_appearance()


func randomize_appearance() -> void:
	appearance_files.clear()
	race_sprite_file = ""
	if race_idx < 0 or race_idx >= GameDB.races.size() or GameDB.races[race_idx].is_empty():
		return
	var r: Dictionary = GameDB.races[race_idx]
	var n_cat: int = int(r.get("appearance_categories", 0))
	if n_cat > 0:
		var dirs: Array = r["appearance_dirs_f"] if female else r["appearance_dirs_m"]
		for d in dirs:
			var files: Array[String] = GameDB.list_appearance_files(str(d))
			if not files.is_empty():
				appearance_files.append(files[randi() % files.size()])
			else:
				appearance_files.append("")
	else:
		var pdir: String = str(r["appearance_path_f"] if female else r["appearance_path_m"])
		if not pdir.is_empty():
			var norm_dir: String = pdir.replace("\\", "/")
			if not norm_dir.to_lower().begins_with("persos/") and not norm_dir.to_lower().begins_with("apparences/"):
				norm_dir = "persos/" + norm_dir
			var files: Array[String] = GameDB.list_appearance_files(norm_dir)
			if not files.is_empty():
				race_sprite_file = files[randi() % files.size()]


func give_race_starting_equipment(equip_on: bool = true) -> void:
	if race_idx < 0 or race_idx >= GameDB.races.size() or GameDB.races[race_idx].is_empty():
		return
	var r: Dictionary = GameDB.races[race_idx]
	for o_idx in r.get("equipment", []):
		var oi: int = int(o_idx)
		if oi >= 0 and oi < GameDB.objects.size():
			add_inventory_item(oi, 1)
			if equip_on:
				equip_best_slot_from_inventory_item(oi)


# ---------- Status & Bonus Recalculation ----------
func is_visible() -> bool:
	return alive and not in_own_house and not in_other_house and not in_own_castle and not in_other_castle


func is_attackable() -> bool:
	return is_visible() and not unattackable and not is_projectile


func is_idle() -> bool:
	return action == ACTION_IDLE


func is_in_combat() -> bool:
	return action == ACTION_ATTACK_CHAR or action == ACTION_ATTACK_HOUSE or action == ACTION_ATTACK_CASTLE or action == ACTION_ATTACK_GROUND


func effective_flying() -> bool:
	return flying or bonus_flying


func max_resources() -> float:
	var base: float = float(GameDB.persos_cfg.get("max_resources", 20))
	return maxf(1.0, base + float(bonus_max_resources_race) + float(bonus_max_resources_obj))


func get_resource(res_idx: int) -> float:
	if res_idx < 0 or res_idx >= resources.size():
		return 0.0
	return resources[res_idx]


func set_resource(res_idx: int, val: float) -> void:
	if res_idx < 0 or res_idx >= resources.size():
		return
	resources[res_idx] = clampf(val, 0.0, max_resources())


func add_resource(res_idx: int, delta: float) -> void:
	set_resource(res_idx, get_resource(res_idx) + delta)


func total_resources_held() -> float:
	var s: float = 0.0
	for v in resources:
		s += v
	return s


func recalculate_bonuses() -> void:
	var r: Dictionary = GameDB.races[race_idx] if race_idx >= 0 and race_idx < GameDB.races.size() else {}
	bonus_vitality = 1.0
	bonus_berserk = ai_berserk
	bonus_flying = false
	gen_gold = 0.0
	gen_resources.fill(0.0)
	cost_hp = 0.0
	cost_energy = 0.0
	cost_magic = 0.0
	cost_morale = 0.0
	cost_gold = 0
	cost_res_idx = -1
	cost_res_qty = 0.0
	poison_dps = 0.0
	poison_attacker_id = -1
	auto_attack = false
	attack_cooldown_max = 0
	projectile_race = -1
	projectile_count = 1
	bonus_move = 0.0
	bonus_speed = 0.0
	bonus_armor = armor
	bonus_max_resources_obj = 0
	bonus_attack_range = attack_range
	bonus_attack_effect = attack_effect
	bonus_attack_resistance = attack_resistance
	attack_cause_effects.clear()
	var race_ace: int = int(r.get("attack_cause_effect", -1))
	if race_ace >= 0:
		attack_cause_effects.append(race_ace)

	bonus_regen_hp = regen_hp
	bonus_regen_energy = regen_energy
	bonus_regen_magic = regen_magic
	bonus_regen_morale = regen_morale

	bonus_max_hp = max_hp
	bonus_max_energy = max_energy
	bonus_max_magic = max_magic
	bonus_max_morale = max_morale
	bonus_max_attack = max_attack
	bonus_max_defense = max_defense

	for i in range(special_skills.size()):
		bonus_special_skills[i] = special_skills[i]
	for i in range(resource_skills.size()):
		bonus_resource_skills[i] = resource_skills[i]
	for i in range(service_skills.size()):
		bonus_service_skills[i] = service_skills[i]
	for i in range(object_skills.size()):
		bonus_object_skills[i] = object_skills[i]
	for i in range(base_resistances.size()):
		bonus_resistances[i] = base_resistances[i]

	appearance_overlays.clear()
	mount_obj_idx = -1

	# Pass 1: object skill bonuses from equipped items & temp effects
	for obj_idx in equipped:
		if obj_idx >= 0 and obj_idx < GameDB.objects.size():
			var o: Dictionary = GameDB.objects[obj_idx]
			var sk_lvl: int = object_skills[clampi(int(o["skill_idx"]), 0, object_skills.size() - 1)]
			var b_os: Dictionary = o.get("bonus_object_skills", {})
			for k in b_os.keys():
				var ki: int = int(k)
				if ki >= 0 and ki < bonus_object_skills.size():
					bonus_object_skills[ki] += int(_scale_bonus(sk_lvl, float(b_os[k])))
	for te in temp_effects:
		var obj_idx: int = int(te["obj_idx"])
		if obj_idx >= 0 and obj_idx < GameDB.objects.size():
			var o: Dictionary = GameDB.objects[obj_idx]
			var sk_lvl: int = object_skills[clampi(int(o["skill_idx"]), 0, object_skills.size() - 1)]
			var b_os: Dictionary = o.get("bonus_object_skills", {})
			for k in b_os.keys():
				var ki: int = int(k)
				if ki >= 0 and ki < bonus_object_skills.size():
					bonus_object_skills[ki] += int(_scale_bonus(sk_lvl, float(b_os[k])))

	var c_obj_map: Dictionary = r.get("coef_comp_object", {})
	for i in range(bonus_object_skills.size()):
		if c_obj_map.has(i):
			bonus_object_skills[i] = int(round(float(bonus_object_skills[i]) * float(c_obj_map[i])))

	# Pass 2: armor/jewelry/mount first (slots 2..10), then hands (0..1), then temp effects
	for slot in range(2, equipped.size()):
		var obj_idx: int = equipped[slot]
		if obj_idx >= 0:
			_apply_object_bonuses(obj_idx, false, -1)
	for slot in [0, 1]:
		if slot < equipped.size():
			var obj_idx: int = equipped[slot]
			if obj_idx >= 0:
				_apply_object_bonuses(obj_idx, false, -1)
	for te in temp_effects:
		_apply_object_bonuses(int(te["obj_idx"]), true, int(te.get("owner_id", -1)))

	# Race multipliers
	bonus_max_hp = maxi(1, int(round(float(bonus_max_hp) * float(r.get("coef_hp", 1.0)))))
	bonus_max_energy = maxi(1, int(round(float(bonus_max_energy) * float(r.get("coef_energy", 1.0)))))
	bonus_max_magic = maxi(1, int(round(float(bonus_max_magic) * float(r.get("coef_magic", 1.0)))))
	bonus_max_morale = maxi(1, int(round(float(bonus_max_morale) * float(r.get("coef_morale", 1.0)))))
	bonus_max_attack = maxi(1, int(round(float(bonus_max_attack) * float(r.get("coef_attack", 1.0)))))
	bonus_max_defense = maxi(1, int(round(float(bonus_max_defense) * float(r.get("coef_defense", 1.0)))))

	var c_spec: Dictionary = r.get("coef_comp_special", {})
	for i in range(bonus_special_skills.size()):
		if c_spec.has(i):
			bonus_special_skills[i] = maxi(1, int(round(float(bonus_special_skills[i]) * float(c_spec[i]))))
	var c_res: Dictionary = r.get("coef_comp_resource", {})
	var base_res_lvl: float = float(GameDB.persos_cfg.get("max_resources", 20))
	for i in range(bonus_resource_skills.size()):
		if c_res.has(i):
			bonus_resource_skills[i] = maxi(1, int(round(float(bonus_resource_skills[i]) + base_res_lvl * float(c_res[i]) - base_res_lvl)))
	var c_srv: Dictionary = r.get("coef_comp_service", {})
	for i in range(bonus_service_skills.size()):
		if c_srv.has(i):
			bonus_service_skills[i] = maxi(1, int(round(float(bonus_service_skills[i]) * float(c_srv[i]))))

	hp = minf(hp, float(bonus_max_hp))
	energy = minf(energy, float(bonus_max_energy))
	magic = minf(magic, float(bonus_max_magic))
	morale = minf(morale, float(bonus_max_morale))
	attack = minf(attack, float(bonus_max_attack))
	defense = minf(defense, float(bonus_max_defense))


func _scale_bonus(skill_lvl: int, base_val: float) -> float:
	var start_lvl: float = float(GameDB.persos_cfg.get("start_object_lvl", 20))
	if start_lvl <= 0.0:
		return base_val
	return base_val * (float(skill_lvl) / start_lvl)


func _scale_range(skill_lvl: int, base_val: float) -> float:
	var start_lvl: float = float(GameDB.persos_cfg.get("start_object_lvl", 20))
	if start_lvl <= 0.0:
		return base_val
	return ((base_val * float(skill_lvl) / start_lvl) - base_val) * 0.25 + base_val


func _apply_object_bonuses(obj_idx: int, is_temp_effect: bool, effect_owner_id: int) -> void:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size() or GameDB.objects[obj_idx].is_empty():
		return
	var o: Dictionary = GameDB.objects[obj_idx]
	var sk_idx: int = clampi(int(o.get("skill_idx", 0)), 0, bonus_object_skills.size() - 1)
	var sk_lvl: int = bonus_object_skills[sk_idx]

	bonus_max_hp += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_hp", 0)))))
	bonus_max_energy += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_energy", 0)))))
	bonus_max_magic += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_magic", 0)))))
	bonus_max_morale += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_morale", 0)))))
	bonus_max_attack += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_attack", 0)))))
	bonus_max_defense += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_defense", 0)))))

	var b_rng: int = int(o.get("bonus_range", 0))
	if b_rng > 0:
		bonus_attack_range += int(round(_scale_range(sk_lvl, float(b_rng))))
	var s_att: int = int(o.get("aoe_radius", 0))
	if s_att > 0:
		aoe_radius += int(round(_scale_range(sk_lvl, float(s_att))))

	var proj_r: int = int(o.get("projectile_race", -1))
	if proj_r >= 0:
		projectile_race = proj_r
	var extra_p: float = float(o.get("extra_projectiles", 0.0))
	if extra_p > 0.0:
		projectile_count += int(round(_scale_bonus(sk_lvl, extra_p)))

	var eff_a: int = int(o.get("attack_effect", -1))
	if eff_a >= 0:
		bonus_attack_effect = eff_a
	var att_r: int = int(o.get("attack_resistance", -1))
	if att_r >= 0:
		bonus_attack_resistance = att_r
	var ace: int = int(o.get("attack_cause_effect", -1))
	if ace >= 0 and not attack_cause_effects.has(ace):
		attack_cause_effects.append(ace)
	if bool(o.get("auto_attack", false)):
		auto_attack = true
	var acd: int = int(o.get("attack_cooldown", 0))
	if acd > 0:
		attack_cooldown_max = maxi(attack_cooldown_max, acd)

	bonus_move += float(o.get("bonus_move", 0.0))
	bonus_speed += float(o.get("bonus_speed", 0.0))
	bonus_vitality += float(o.get("bonus_vitality", 0.0))
	bonus_armor += int(o.get("bonus_armor", 0))
	bonus_max_resources_obj += int(round(_scale_bonus(sk_lvl, float(o.get("bonus_max_resources", 0)))))

	bonus_regen_hp += float(o.get("bonus_regen_hp", 0.0))
	bonus_regen_energy += float(o.get("bonus_regen_energy", 0.0))
	bonus_regen_magic += float(o.get("bonus_regen_magic", 0.0))
	bonus_regen_morale += float(o.get("bonus_regen_morale", 0.0))

	cost_hp += float(o.get("cost_hp", 0.0))
	cost_energy += float(o.get("cost_energy", 0.0))
	cost_magic += float(o.get("cost_magic", 0.0))
	cost_morale += float(o.get("cost_morale", 0.0))
	cost_gold += int(o.get("cost_gold", 0))
	if int(o.get("cost_res_idx", -1)) >= 0:
		cost_res_idx = int(o["cost_res_idx"])
		cost_res_qty += float(o.get("cost_res_qty", 0.0))

	var pois: float = float(o.get("poison", 0.0))
	if pois > 0.0:
		poison_dps += pois
		if effect_owner_id >= 0:
			poison_attacker_id = effect_owner_id

	var bsk: int = int(o.get("berserk", 0))
	if bsk > 0:
		bonus_berserk += bsk

	if float(o.get("gain_gold", 0.0)) > 0.0 and not bool(o.get("usable", false)):
		gen_gold += _scale_bonus(sk_lvl, float(o["gain_gold"]))
	var gr: Dictionary = o.get("gain_resources", {})
	if not bool(o.get("usable", false)):
		for rk in gr.keys():
			var ri: int = int(rk)
			if ri >= 0 and ri < gen_resources.size():
				gen_resources[ri] += _scale_bonus(sk_lvl, float(gr[rk]))

	var b_spec: Dictionary = o.get("bonus_special_skills", {})
	for k in b_spec.keys():
		var ki: int = int(k)
		if ki >= 0 and ki < bonus_special_skills.size():
			bonus_special_skills[ki] += int(_scale_bonus(sk_lvl, float(b_spec[k])))

	var b_rsk: Dictionary = o.get("bonus_resource_skills", {})
	for k in b_rsk.keys():
		var ki: int = int(k)
		if ki >= 0 and ki < bonus_resource_skills.size():
			bonus_resource_skills[ki] += int(_scale_bonus(sk_lvl, float(b_rsk[k])))

	var b_srv: Dictionary = o.get("bonus_service_skills", {})
	for k in b_srv.keys():
		var ki: int = int(k)
		if ki >= 0 and ki < bonus_service_skills.size():
			bonus_service_skills[ki] += int(_scale_bonus(sk_lvl, float(b_srv[k])))

	var b_rst: Dictionary = o.get("bonus_resistances", {})
	for k in b_rst.keys():
		var ri: int = int(k)
		if ri >= 0 and ri < bonus_resistances.size():
			bonus_resistances[ri] = clampf(bonus_resistances[ri] - float(b_rst[k]), GameDB.res_min, GameDB.res_max)

	if bool(o.get("flying", false)):
		bonus_flying = true

	if bool(o.get("morph_appearance", false)) and (not appearance_locked or bool(o.get("mount", false))):
		var app_file: String = str(o["appearance_file_f"] if female else o["appearance_file_m"])
		if app_file.is_empty():
			app_file = str(o.get("appearance_file_m", ""))
		if not app_file.is_empty():
			var app_sub: String = str(o.get("appearance_path", ""))
			var is_mnt: bool = bool(o.get("mount", false))
			if is_mnt:
				mount_obj_idx = obj_idx
			appearance_overlays.append({
				"file": app_file,
				"sub_dir": app_sub,
				"is_mount": is_mnt,
				"obj_idx": obj_idx,
				"is_temp": is_temp_effect,
			})


func compute_vitality() -> void:
	var v: float = bonus_vitality
	var e_ratio: float = energy / float(maxi(1, bonus_max_energy))
	var m_ratio: float = morale / float(maxi(1, bonus_max_morale))
	if e_ratio < 0.25:
		v *= 0.65
	elif e_ratio < 0.5:
		v *= 0.85
	if m_ratio < 0.25:
		v *= 0.75
	elif m_ratio < 0.5:
		v *= 0.9
	vitality = maxf(0.25, v)


# ---------- Pricing & Bartering ----------
func bartered_price(base_price: float) -> float:
	var start_lvl: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	var bart_lvl: float = float(maxi(1, bonus_special_skills[3])) if bonus_special_skills.size() > 3 else start_lvl
	return maxf(1.0, floor(base_price * 0.5 * (1.0 + start_lvl / bart_lvl)))


func bartered_sell_price(base_price: float) -> float:
	var start_lvl: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	var bart_lvl: float = float(maxi(1, bonus_special_skills[3])) if bonus_special_skills.size() > 3 else start_lvl
	var mult: float = 1.0 + maxf(0.0, (bart_lvl - start_lvl) / (start_lvl * 2.0))
	return maxf(1.0, floor(base_price * minf(1.8, mult)))


# ---------- XP & Leveling ----------
func gain_stat_xp(stat_kind: String, gain: float) -> bool:
	if not gain_experience or gain <= 0.0:
		return false
	var leveled: bool = false
	match stat_kind:
		"hp":
			xp_hp += gain
			while xp_hp >= xp_next_hp:
				max_hp += 1; lvl_hp += 1; xp_next_hp += float(lvl_hp + 1) * COEF_EXP_HP; leveled = true
		"energy":
			xp_energy += gain
			while xp_energy >= xp_next_energy:
				max_energy += 1; lvl_energy += 1; xp_next_energy += float(lvl_energy + 1) * COEF_EXP_ENERGY; leveled = true
		"magic":
			xp_magic += gain
			while xp_magic >= xp_next_magic:
				max_magic += 1; lvl_magic += 1; xp_next_magic += float(lvl_magic + 1) * COEF_EXP_MAGIC; leveled = true
		"morale":
			xp_morale += gain
			while xp_morale >= xp_next_morale:
				max_morale += 1; lvl_morale += 1; xp_next_morale += float(lvl_morale + 1) * COEF_EXP_MORALE; leveled = true
		"attack":
			xp_attack += gain
			while xp_attack >= xp_next_attack:
				max_attack += 1; lvl_attack += 1; xp_next_attack += float(lvl_attack + 1) * COEF_EXP_ATTACK; leveled = true
		"defense":
			xp_defense += gain
			while xp_defense >= xp_next_defense:
				max_defense += 1; lvl_defense += 1; xp_next_defense += float(lvl_defense + 1) * COEF_EXP_DEFENSE; leveled = true
	if leveled:
		recalculate_bonuses()
	return leveled


func gain_special_skill_xp(sk_idx: int, score: float) -> void:
	if not gain_experience or score <= 0.0 or sk_idx < 0 or sk_idx >= special_skills.size():
		return
	var coefs: Array[float] = [0.00075, 0.0025, 0.02, 0.001]
	var obj_coefs: Array[float] = [0.05, 1.0, 1.0, 1.0]
	var s_val: float = minf(score, float(max_attack)) if sk_idx == 2 else score
	var gain: float = s_val * coefs[sk_idx] * COEF_EXP_SPEC
	xp_special_skills[sk_idx] += gain
	var lvl_up: bool = false
	while xp_special_skills[sk_idx] >= xp_next_special_skills[sk_idx]:
		special_skills[sk_idx] += 1
		xp_next_special_skills[sk_idx] += float(special_skills[sk_idx] - 19) * COEF_EXP_SPEC
		lvl_up = true
	for eq_obj in equipped:
		if eq_obj >= 0 and eq_obj < GameDB.objects.size():
			var b_sp: Dictionary = GameDB.objects[eq_obj].get("bonus_special_skills", {})
			if int(b_sp.get(sk_idx, 0)) > 0:
				gain_object_skill_xp(int(GameDB.objects[eq_obj]["skill_idx"]), gain * obj_coefs[sk_idx])
	if lvl_up:
		recalculate_bonuses()


func gain_resource_skill_xp(res_idx: int, score: float) -> void:
	if not gain_experience or score <= 0.0 or res_idx < 0 or res_idx >= resource_skills.size():
		return
	xp_resource_skills[res_idx] += score
	var lvl_up: bool = false
	while xp_resource_skills[res_idx] >= xp_next_resource_skills[res_idx]:
		resource_skills[res_idx] += 1
		xp_next_resource_skills[res_idx] += float(resource_skills[res_idx] - 19) * COEF_EXP_RES
		lvl_up = true
	for eq_obj in equipped:
		if eq_obj >= 0 and eq_obj < GameDB.objects.size():
			var b_rs: Dictionary = GameDB.objects[eq_obj].get("bonus_resource_skills", {})
			if int(b_rs.get(res_idx, 0)) > 0:
				gain_object_skill_xp(int(GameDB.objects[eq_obj]["skill_idx"]), score * 0.5)
	if lvl_up:
		recalculate_bonuses()


func gain_service_skill_xp(srv_idx: int, score: float) -> void:
	if not gain_experience or score <= 0.0 or srv_idx < 0 or srv_idx >= service_skills.size():
		return
	xp_service_skills[srv_idx] += score
	var lvl_up: bool = false
	while xp_service_skills[srv_idx] >= xp_next_service_skills[srv_idx]:
		service_skills[srv_idx] += 1
		xp_next_service_skills[srv_idx] += float(service_skills[srv_idx] - 19) * COEF_EXP_SRV
		lvl_up = true
	if lvl_up:
		recalculate_bonuses()


func gain_object_skill_xp(obj_sk_idx: int, score: float) -> void:
	if not gain_experience or score <= 0.0 or obj_sk_idx < 0 or obj_sk_idx >= object_skills.size():
		return
	xp_object_skills[obj_sk_idx] += score
	var lvl_up: bool = false
	while xp_object_skills[obj_sk_idx] >= xp_next_object_skills[obj_sk_idx]:
		object_skills[obj_sk_idx] += 1
		xp_next_object_skills[obj_sk_idx] += float(object_skills[obj_sk_idx] - 19) * COEF_EXP_OBJ
		lvl_up = true
	if lvl_up:
		recalculate_bonuses()


func grant_combat_xp(atk_spent: float, def_spent: float, weapon_used: bool) -> void:
	if not gain_experience:
		return
	if atk_spent > 0.0:
		gain_stat_xp("attack", atk_spent)
	if def_spent > 0.0:
		gain_stat_xp("defense", def_spent)
	for eq_obj in equipped:
		if eq_obj >= 0 and eq_obj < GameDB.objects.size():
			var o: Dictionary = GameDB.objects[eq_obj]
			var sk_i: int = int(o.get("skill_idx", 0))
			if weapon_used and int(o.get("bonus_attack", 0)) > 0:
				gain_object_skill_xp(sk_i, atk_spent * 0.1)
			if def_spent > 0.0 and int(o.get("bonus_defense", 0)) > 0:
				gain_object_skill_xp(sk_i, def_spent * 0.16)
			if int(o.get("bonus_hp", 0)) > 0 and (atk_spent > 0.0 or def_spent > 0.0):
				gain_object_skill_xp(sk_i, (atk_spent + def_spent) * 0.05)


# ---------- Inventory & Equipment ----------
func can_add_inventory_item(obj_idx: int) -> bool:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return false
	var max_st: int = int(GameDB.objects[obj_idx].get("stackable", 0))
	if max_st > 1:
		for s in inventory:
			if int(s["obj_idx"]) == obj_idx and int(s["count"]) < max_st:
				return true
	for s in inventory:
		if int(s["obj_idx"]) < 0:
			return true
	return false


func add_inventory_item(obj_idx: int, qty: int = 1) -> bool:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size() or qty <= 0:
		return false
	var max_st: int = int(GameDB.objects[obj_idx].get("stackable", 0))
	var rem: int = qty
	if max_st > 1:
		for s in inventory:
			if int(s["obj_idx"]) == obj_idx and int(s["count"]) < max_st:
				var take: int = mini(rem, max_st - int(s["count"]))
				s["count"] = int(s["count"]) + take
				rem -= take
				if rem <= 0:
					return true
	for s in inventory:
		if int(s["obj_idx"]) < 0:
			var take: int = mini(rem, maxi(1, max_st))
			s["obj_idx"] = obj_idx
			s["count"] = take
			rem -= take
			if rem <= 0:
				return true
	return rem < qty


func remove_inventory_slot(slot_idx: int, qty: int = 1) -> int:
	if slot_idx < 0 or slot_idx >= inventory.size():
		return -1
	var s: Dictionary = inventory[slot_idx]
	var oi: int = int(s["obj_idx"])
	if oi < 0:
		return -1
	s["count"] = int(s["count"]) - qty
	if int(s["count"]) <= 0:
		s["obj_idx"] = -1
		s["count"] = 0
		s["hotkey"] = 0
	return oi


func remove_all_of_item(obj_idx: int) -> void:
	for s in inventory:
		if int(s["obj_idx"]) == obj_idx:
			s["obj_idx"] = -1
			s["count"] = 0
			s["hotkey"] = 0
	var changed: bool = false
	for i in range(equipped.size()):
		if equipped[i] == obj_idx:
			equipped[i] = -1
			changed = true
	if changed:
		recalculate_bonuses()


func count_item_owned(obj_idx: int) -> int:
	var c: int = 0
	for eq in equipped:
		if eq == obj_idx:
			c += 1
	for s in inventory:
		if int(s["obj_idx"]) == obj_idx:
			c += int(s["count"])
	return c


func find_inventory_slot(obj_idx: int) -> int:
	for i in range(inventory.size()):
		if int(inventory[i]["obj_idx"]) == obj_idx:
			return i
	return -1


func equip_from_inventory(inv_slot: int, right_hand: bool = false) -> bool:
	if inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var obj_idx: int = int(inventory[inv_slot]["obj_idx"])
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return false
	var o: Dictionary = GameDB.objects[obj_idx]
	if bool(o.get("usable", false)):
		return false
	if bool(o.get("emperor_only", false)) and not emperor:
		return false
	var cat: int = int(o.get("category", 0))
	if cat == 10:  # Mount
		var r: Dictionary = GameDB.races[race_idx] if race_idx >= 0 and race_idx < GameDB.races.size() else {}
		if not bool(r.get("use_mount", false)):
			return false

	var target_slot: int = -1
	match cat:
		0: target_slot = 1 if (right_hand or (equipped[0] >= 0 and equipped[1] < 0 and GameDB.objects[equipped[0]].get("category", 0) != 1)) else 0
		1: target_slot = 0  # 2-hand weapon
		2: target_slot = 2
		3: target_slot = 3
		4: target_slot = 4
		5: target_slot = 5
		6: target_slot = 7 if (right_hand or (equipped[6] >= 0 and equipped[7] < 0 and GameDB.objects[equipped[6]].get("category", 0) != 7)) else 6
		7: target_slot = 6  # 2-hand rings
		8: target_slot = 8
		9: target_slot = 9
		10: target_slot = 10
		_: target_slot = 0

	if target_slot < 0 or target_slot >= equipped.size():
		return false

	# Remove 1 from inventory first
	remove_inventory_slot(inv_slot, 1)

	# Unequip previous item(s)
	if cat == 1:
		for hs in [0, 1]:
			if equipped[hs] >= 0:
				add_inventory_item(equipped[hs], 1)
				equipped[hs] = -1
	elif cat == 7:
		for rs in [6, 7]:
			if equipped[rs] >= 0:
				add_inventory_item(equipped[rs], 1)
				equipped[rs] = -1
	else:
		if target_slot == 1 and equipped[0] >= 0 and int(GameDB.objects[equipped[0]].get("category", 0)) == 1:
			add_inventory_item(equipped[0], 1)
			equipped[0] = -1
		if target_slot == 7 and equipped[6] >= 0 and int(GameDB.objects[equipped[6]].get("category", 0)) == 7:
			add_inventory_item(equipped[6], 1)
			equipped[6] = -1
		if equipped[target_slot] >= 0:
			add_inventory_item(equipped[target_slot], 1)
			equipped[target_slot] = -1

	equipped[target_slot] = obj_idx
	recalculate_bonuses()
	return true


func unequip_slot(eq_slot: int) -> bool:
	if eq_slot < 0 or eq_slot >= equipped.size() or equipped[eq_slot] < 0:
		return false
	var obj_idx: int = equipped[eq_slot]
	if not can_add_inventory_item(obj_idx):
		return false
	equipped[eq_slot] = -1
	add_inventory_item(obj_idx, 1)
	recalculate_bonuses()
	return true


func equip_best_slot_from_inventory_item(obj_idx: int) -> bool:
	var slot: int = find_inventory_slot(obj_idx)
	if slot >= 0:
		return equip_from_inventory(slot, false)
	return false


func get_total_level() -> float:
	var base_sum: float = float(max_hp + max_energy + max_magic + max_morale + max_attack + max_defense)
	var lvl_sum: float = float(lvl_hp + lvl_energy + lvl_magic + lvl_morale + lvl_attack + lvl_defense)
	var sk_pts: float = 0.0
	for s in special_skills:
		sk_pts += maxf(0.0, float(s - 20))
	for s in resource_skills:
		sk_pts += maxf(0.0, float(s - 20))
	for s in service_skills:
		sk_pts += maxf(0.0, float(s - 20))
	for s in object_skills:
		sk_pts += maxf(0.0, float(s - 20))
	var raw_lvl: float = 1.0 + (lvl_sum + sk_pts + base_sum * 0.01 - 1.2) * 0.25
	return maxf(1.0, raw_lvl)


func get_stat_progress(stat_kind: String) -> float:
	var cur: float = 0.0
	var nxt: float = 20.0
	match stat_kind:
		"hp": cur = xp_hp; nxt = xp_next_hp
		"energy": cur = xp_energy; nxt = xp_next_energy
		"magic": cur = xp_magic; nxt = xp_next_magic
		"morale": cur = xp_morale; nxt = xp_next_morale
		"attack": cur = xp_attack; nxt = xp_next_attack
		"defense": cur = xp_defense; nxt = xp_next_defense
		_:
			var tl: float = get_total_level()
			return clampf(tl - floor(tl), 0.0, 1.0)
	var prev_thresh: float = 0.0
	if stat_kind in ["hp", "energy", "magic", "morale"]:
		var lv: int = lvl_hp if stat_kind == "hp" else (lvl_energy if stat_kind == "energy" else (lvl_magic if stat_kind == "magic" else lvl_morale))
		prev_thresh = nxt - float(lv + 1) * COEF_EXP_HP
	elif stat_kind == "attack":
		prev_thresh = nxt - float(lvl_attack + 1) * COEF_EXP_ATTACK
	elif stat_kind == "defense":
		prev_thresh = nxt - float(lvl_defense + 1) * COEF_EXP_DEFENSE
	return clampf((cur - prev_thresh) / maxf(1.0, nxt - prev_thresh), 0.0, 1.0)


func has_selection() -> bool:
	return selected_obj_idx >= 0 or selected_gold > 0.0 or not selected_resources.is_empty()


func deselect_all(own_house: VendettaBuilding = null) -> void:
	if selected_obj_idx >= 0:
		if selected_from_house and in_own_house and own_house != null and own_house.add_house_inventory(selected_obj_idx):
			pass
		elif not add_inventory_item(selected_obj_idx, 1):
			if own_house != null and in_own_house:
				own_house.add_house_inventory(selected_obj_idx)
		selected_obj_idx = -1
		selected_from_house = false
	if selected_gold > 0.0:
		gold += selected_gold
		selected_gold = 0.0
	for rk in selected_resources.keys():
		add_resource(int(rk), float(selected_resources[rk]))
	selected_resources.clear()


func pick_up_inventory_item(inv_slot: int) -> int:
	if inv_slot < 0 or inv_slot >= inventory.size():
		return -1
	var prev: int = selected_obj_idx
	var picked: int = remove_inventory_slot(inv_slot, 1)
	if picked < 0:
		return -1
	if prev >= 0:
		if not add_inventory_item(prev, 1):
			add_inventory_item(picked, 1)
			selected_obj_idx = prev
			return -1
	selected_obj_idx = picked
	selected_from_house = false
	return picked


func pick_up_equipped_item(eq_slot: int) -> int:
	if eq_slot < 0 or eq_slot >= equipped.size() or equipped[eq_slot] < 0:
		return -1
	var prev: int = selected_obj_idx
	var picked: int = equipped[eq_slot]
	equipped[eq_slot] = -1
	recalculate_bonuses()
	if prev >= 0:
		add_inventory_item(prev, 1)
	selected_obj_idx = picked
	selected_from_house = false
	return picked


func pick_up_house_item(h: VendettaBuilding, h_slot: int) -> int:
	if h == null or h_slot < 0 or h_slot >= h.house_inventory.size():
		return -1
	var prev: int = selected_obj_idx
	var picked: int = h.remove_house_inventory(h_slot, 1)
	if picked < 0:
		return -1
	if prev >= 0:
		if not h.add_house_inventory(prev):
			add_inventory_item(prev, 1)
	selected_obj_idx = picked
	selected_from_house = true
	return picked


func place_selected_into_inventory_or_swap(inv_slot: int) -> bool:
	if selected_obj_idx < 0 or inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var s: Dictionary = inventory[inv_slot]
	var cur_oi: int = int(s["obj_idx"])
	var oi: int = selected_obj_idx
	if cur_oi < 0:
		s["obj_idx"] = oi
		s["count"] = 1
		s["hotkey"] = int(obj_hotkeys.get(oi, 0))
		selected_obj_idx = -1
		selected_from_house = false
		return true
	elif cur_oi == oi:
		var max_st: int = int(GameDB.objects[oi].get("stackable", 0))
		if max_st > 1 and int(s["count"]) < max_st:
			s["count"] = int(s["count"]) + 1
			selected_obj_idx = -1
			selected_from_house = false
			return true
	# Swap if single item
	if int(s["count"]) == 1:
		s["obj_idx"] = oi
		s["count"] = 1
		selected_obj_idx = cur_oi
		selected_from_house = false
		return true
	elif add_inventory_item(oi, 1):
		selected_obj_idx = -1
		selected_from_house = false
		return true
	return false


func equip_selected_object(target_slot: int = -1) -> bool:
	if selected_obj_idx < 0 or selected_obj_idx >= GameDB.objects.size():
		return false
	var oi: int = selected_obj_idx
	var o: Dictionary = GameDB.objects[oi]
	if bool(o.get("usable", false)):
		return false
	var cat: int = int(o.get("category", 0))
	if cat == 10:
		var r: Dictionary = GameDB.races[race_idx] if race_idx >= 0 and race_idx < GameDB.races.size() else {}
		if not bool(r.get("use_mount", false)):
			return false
	var resolved_slot: int = target_slot
	if resolved_slot < 0:
		match cat:
			0: resolved_slot = 1 if (equipped[0] >= 0 and equipped[1] < 0 and int(GameDB.objects[equipped[0]].get("category", 0)) != 1) else 0
			1: resolved_slot = 0
			2: resolved_slot = 2
			3: resolved_slot = 3
			4: resolved_slot = 4
			5: resolved_slot = 5
			6: resolved_slot = 7 if (equipped[6] >= 0 and equipped[7] < 0 and int(GameDB.objects[equipped[6]].get("category", 0)) != 7) else 6
			7: resolved_slot = 6
			8: resolved_slot = 8
			9: resolved_slot = 9
			10: resolved_slot = 10
			_: resolved_slot = 0
	if not is_valid_slot_for_object(oi, resolved_slot):
		return false
	if cat == 1:
		for hs in [0, 1]:
			if equipped[hs] >= 0:
				add_inventory_item(equipped[hs], 1)
				equipped[hs] = -1
	elif cat == 7:
		for rs in [6, 7]:
			if equipped[rs] >= 0:
				add_inventory_item(equipped[rs], 1)
				equipped[rs] = -1
	else:
		if resolved_slot == 1 and equipped[0] >= 0 and int(GameDB.objects[equipped[0]].get("category", 0)) == 1:
			add_inventory_item(equipped[0], 1)
			equipped[0] = -1
		if resolved_slot == 7 and equipped[6] >= 0 and int(GameDB.objects[equipped[6]].get("category", 0)) == 7:
			add_inventory_item(equipped[6], 1)
			equipped[6] = -1
	var displaced: int = equipped[resolved_slot]
	equipped[resolved_slot] = oi
	selected_obj_idx = displaced
	selected_from_house = false
	recalculate_bonuses()
	return true


func is_valid_slot_for_object(obj_idx: int, slot: int) -> bool:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size() or slot < 0 or slot >= equipped.size():
		return false
	var o: Dictionary = GameDB.objects[obj_idx]
	if bool(o.get("usable", false)):
		return false
	if bool(o.get("emperor_only", false)) and not emperor:
		return false
	var cat: int = int(o.get("category", 0))
	match cat:
		0: return slot == 0 or slot == 1
		1: return slot == 0 or slot == 1
		2: return slot == 2
		3: return slot == 3
		4: return slot == 4
		5: return slot == 5
		6: return slot == 6 or slot == 7
		7: return slot == 6 or slot == 7
		8: return slot == 8
		9: return slot == 9
		10:
			var r: Dictionary = GameDB.races[race_idx] if race_idx >= 0 and race_idx < GameDB.races.size() else {}
			return slot == 10 and bool(r.get("use_mount", false))
	return false


func set_obj_hotkey(obj_idx: int, slot_1_to_27: int) -> void:
	if obj_idx < 0:
		return
	if slot_1_to_27 <= 0:
		obj_hotkeys.erase(obj_idx)
	else:
		obj_hotkeys[obj_idx] = slot_1_to_27
	for s in inventory:
		if int(s["obj_idx"]) == obj_idx:
			s["hotkey"] = maxi(0, slot_1_to_27)


func save_loadout_to_hotkey(slot_1_to_27: int) -> void:
	for oi in equipped:
		if oi >= 0:
			set_obj_hotkey(oi, slot_1_to_27)


func clear_all_hotkeys() -> void:
	obj_hotkeys.clear()
	for s in inventory:
		s["hotkey"] = 0


func trigger_obj_hotkey(slot_1_to_27: int, sim) -> bool:
	var acted: bool = false
	var hand_assigned: bool = false
	var ring_assigned: bool = false
	# Collect matching inventory indices first since equipping modifies inventory
	var matching_items: Array[int] = []
	for i in range(inventory.size()):
		var oi: int = int(inventory[i]["obj_idx"])
		if oi >= 0 and (int(obj_hotkeys.get(oi, 0)) == slot_1_to_27 or int(inventory[i]["hotkey"]) == slot_1_to_27):
			if not matching_items.has(oi):
				matching_items.append(oi)
	for oi in matching_items:
		var slot: int = find_inventory_slot(oi)
		if slot < 0:
			continue
		var o: Dictionary = GameDB.objects[oi]
		if bool(o.get("usable", false)):
			if sim != null and sim.combat.use_object(self, slot, sim):
				acted = true
		else:
			var cat: int = int(o.get("category", 0))
			if cat == 0:
				if hand_assigned:
					if equip_from_inventory(slot, true):
						acted = true
				else:
					hand_assigned = true
					if equip_from_inventory(slot, false):
						acted = true
			elif cat == 6:
				if ring_assigned:
					if equip_from_inventory(slot, true):
						acted = true
				else:
					ring_assigned = true
					if equip_from_inventory(slot, false):
						acted = true
			else:
				if equip_from_inventory(slot, false):
					acted = true
	return acted


# ---------- Temp Effects & Cooldowns ----------
func add_temp_effect(obj_idx: int, duration_ticks: int, owner_id: int = -1) -> void:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return
	for te in temp_effects:
		if int(te["obj_idx"]) == obj_idx:
			te["duration"] = duration_ticks
			te["max_duration"] = duration_ticks
			te["owner_id"] = owner_id
			recalculate_bonuses()
			return
	temp_effects.append({
		"obj_idx": obj_idx,
		"duration": duration_ticks,
		"max_duration": duration_ticks,
		"owner_id": owner_id,
	})
	recalculate_bonuses()


func add_cooldown(obj_idx: int, ticks: int) -> void:
	if ticks <= 0:
		return
	for cd in cooldowns:
		if int(cd["obj_idx"]) == obj_idx:
			cd["remaining"] = ticks
			return
	cooldowns.append({"obj_idx": obj_idx, "remaining": ticks})


func is_cooldown_ready(obj_idx: int) -> bool:
	for cd in cooldowns:
		if int(cd["obj_idx"]) == obj_idx and int(cd["remaining"]) > 0:
			return false
	return true


func cooldown_remaining(obj_idx: int) -> int:
	for cd in cooldowns:
		if int(cd["obj_idx"]) == obj_idx:
			return int(cd["remaining"])
	return 0


# ---------- Eating & Auto-Restore ----------
func eat_for_stat(stat_idx: int) -> bool:
	## stat_idx: 0=HP, 1=Energy, 2=Magic, 3=Morale. Returns true if ate something.
	var best_res: int = -1
	var best_gain: float = 0.0
	var keys: Array[String] = ["gain_hp", "gain_energy", "gain_magic", "gain_morale"]
	var k: String = keys[clampi(stat_idx, 0, 3)]
	for i in range(GameDB.resources.size()):
		if get_resource(i) >= 1.0 and bool(GameDB.resources[i].get("edible", false)):
			var g: float = float(GameDB.resources[i].get(k, 0.0))
			if g > best_gain:
				best_gain = g
				best_res = i
	if best_res < 0:
		return false
	add_resource(best_res, -1.0)
	var rd: Dictionary = GameDB.resources[best_res]
	hp_regen_pool += float(rd.get("gain_hp", 0.0))
	energy_regen_pool += float(rd.get("gain_energy", 0.0))
	magic_regen_pool += float(rd.get("gain_magic", 0.0))
	morale_regen_pool += float(rd.get("gain_morale", 0.0))
	return true


# ---------- Commands ----------
func stop_action() -> void:
	action = ACTION_IDLE
	dir_x = x
	dir_y = y
	moving = false
	step_len = 0.0
	walk_step = 1
	current_resource_gathering = -1


func go_to(px: float, py: float) -> void:
	dir_x = px
	dir_y = py
	action = ACTION_MOVE
	in_own_house = false
	in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_gather_resource(res_node: ResourceNode) -> void:
	target_resource_id = res_node.id
	dir_x = float(res_node.x) + float(res_node.width) * 0.5 - float(width) * 0.5
	dir_y = float(res_node.y) + float(res_node.height) * 0.5 - float(height) * 0.5
	action = ACTION_GATHER
	in_own_house = false
	in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_build_or_repair_house(bldg: VendettaBuilding, repair_only: bool = false) -> void:
	target_house_id = bldg.id
	repair_target_house = repair_only
	var entry: Vector2 = bldg.entry_world_pos(width, height)
	dir_x = entry.x
	dir_y = entry.y
	action = ACTION_BUILD
	in_own_house = false
	in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_enter_house(bldg: VendettaBuilding, work_mode: bool = false) -> void:
	target_house_id = bldg.id
	var entry: Vector2 = bldg.entry_world_pos(width, height)
	dir_x = entry.x
	dir_y = entry.y
	if bldg.owner_id == id:
		action = ACTION_WORK_INIT if work_mode else ACTION_REST
	else:
		action = ACTION_ENTER_SHOP
	in_own_castle = false
	in_other_castle = false


func go_enter_castle(castle: VendettaBuilding, sell_mode: bool = false) -> void:
	target_castle_id = castle.fief_id
	var entry: Vector2 = castle.entry_world_pos(width, height)
	dir_x = entry.x
	dir_y = entry.y
	if sell_mode:
		action = ACTION_SELL_CASTLE
	elif castle.fief_id == fief_id:
		action = ACTION_ENTER_OWN_CASTLE
	else:
		action = ACTION_ENTER_ALLY_CASTLE
	in_own_house = false
	in_other_house = false


func go_pickup_treasure(tr: Treasure) -> void:
	target_treasure_id = tr.id
	dir_x = tr.x + float(tr.width) * 0.5 - float(width) * 0.5
	dir_y = tr.y + float(tr.height) * 0.5 - float(height) * 0.5
	action = ACTION_PICKUP_TREASURE
	in_own_house = false
	in_other_house = false
	in_own_castle = false
	in_other_castle = false


func _is_in_turret(sim) -> bool:
	if not (in_own_house or in_other_house) or sim == null:
		return false
	var hid: int = id if in_own_house else target_house_id
	var h: VendettaBuilding = sim.get_house(hid)
	return h != null and h.is_visible() and h.built and h.can_shoot


func go_attack_char(other_id: int, keep_turret: bool = false) -> void:
	target_char_id = other_id
	action = ACTION_ATTACK_CHAR
	if not keep_turret:
		in_own_house = false
		in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_attack_house(house_id: int, keep_turret: bool = false) -> void:
	target_house_id = house_id
	action = ACTION_ATTACK_HOUSE
	if not keep_turret:
		in_own_house = false
		in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_attack_castle(castle_fief_id: int, keep_turret: bool = false) -> void:
	target_castle_id = castle_fief_id
	action = ACTION_ATTACK_CASTLE
	if not keep_turret:
		in_own_house = false
		in_other_house = false
	in_own_castle = false
	in_other_castle = false


func go_give_to_char(other_id: int) -> void:
	target_char_id = other_id
	action = ACTION_GIVE
	in_own_house = false
	in_other_house = false
	in_own_castle = false
	in_other_castle = false


func orient_toward(tx: float, ty: float) -> void:
	var dx: float = tx - x
	var dy: float = ty - y
	if absf(dx) < 1.0 and absf(dy) < 1.0:
		return
	if absf(dx) >= absf(dy):
		facing = 2 if dx > 0.0 else 4
	else:
		facing = 3 if dy > 0.0 else 1


# ---------- Simulation Ticks ----------
func tick_fast(sim) -> void:
	# 1. Rapid stat recovery (attack/defense gauges + cooldowns)
	if alive:
		if stun_ticks > 0:
			stun_ticks -= 1
		if attack_cooldown > 0:
			attack_cooldown -= 1
		if attack < float(bonus_max_attack):
			attack = minf(float(bonus_max_attack), attack + 1.25 * vitality * float(bonus_max_attack) / float(maxi(1, max_attack)))
		if defense < float(bonus_max_defense):
			defense = minf(float(bonus_max_defense), defense + 0.75 * vitality * float(bonus_max_defense) / float(maxi(1, max_defense)))

	if speech_timer > 0:
		speech_timer -= 1
		if speech_timer <= 0:
			speech_text = ""

	# 2. Movement & Target tracking
	compute_vitality()
	_update_combat_targets(sim)
	_step_movement(sim)
	if is_projectile and alive:
		projectile_life -= 1
		if projectile_life <= 0:
			alive = false
			return
		sim.combat.check_projectile_collision(self, sim)
		return

	# 3. Perform stationary action when arrived
	if alive and not moving:
		_perform_action(sim)


func tick_slow(sim) -> void:
	# Called every 10 fast ticks (1 Hz)
	for i in range(temp_effects.size() - 1, -1, -1):
		var te: Dictionary = temp_effects[i]
		var dur: int = int(te["duration"])
		if dur != -1:
			dur -= 1
			te["duration"] = dur
			if dur <= 0:
				temp_effects.remove_at(i)
				recalculate_bonuses()

	for i in range(cooldowns.size() - 1, -1, -1):
		var cd: Dictionary = cooldowns[i]
		cd["remaining"] = int(cd["remaining"]) - 1
		if int(cd["remaining"]) <= 0:
			cooldowns.remove_at(i)

	if not alive:
		_tick_dead_resurrection(sim)
		return

	# Poison & periodic costs
	if poison_dps > 0.0:
		hp -= poison_dps
		if hp <= 0.0:
			var att: VendettaCharacter = sim.get_character(poison_attacker_id)
			sim.combat.kill_character(att, self, sim)
			return

	# Passive resource / gold generation
	if gen_gold > 0.0:
		gold += gen_gold
	for r_i in range(gen_resources.size()):
		if gen_resources[r_i] > 0.0:
			add_resource(r_i, gen_resources[r_i])

	# Passive & Pool Regeneration
	var idle_regen_hp: float = 0.002 if in_own_house else 0.001
	var idle_regen_en: float = 0.002 if in_own_house else 0.001
	var idle_regen_mo: float = 0.0005 if in_own_house else 0.0

	hp = minf(float(bonus_max_hp), hp + float(bonus_max_hp) * (bonus_regen_hp + idle_regen_hp))
	energy = minf(float(bonus_max_energy), energy + float(bonus_max_energy) * (bonus_regen_energy + idle_regen_en))
	magic = minf(float(bonus_max_magic), magic + float(bonus_max_magic) * bonus_regen_magic)
	morale = minf(float(bonus_max_morale), morale + float(bonus_max_morale) * (bonus_regen_morale + idle_regen_mo))

	# Drain regen pools (eating food/potions)
	if hp_regen_pool > 0.0 and hp < float(bonus_max_hp):
		var d: float = minf(hp_regen_pool, 0.75)
		hp_regen_pool -= d
		hp = minf(float(bonus_max_hp), hp + d)
	if energy_regen_pool > 0.0 and energy < float(bonus_max_energy):
		var d: float = minf(energy_regen_pool, 1.0)
		energy_regen_pool -= d
		energy = minf(float(bonus_max_energy), energy + d)
	if magic_regen_pool > 0.0 and magic < float(bonus_max_magic):
		var d: float = minf(magic_regen_pool, 1.0)
		magic_regen_pool -= d
		magic = minf(float(bonus_max_magic), magic + d)
	if morale_regen_pool > 0.0 and morale < float(bonus_max_morale):
		var d: float = minf(morale_regen_pool, 0.5)
		morale_regen_pool -= d
		morale = minf(float(bonus_max_morale), morale + d)

	# Auto-restore thresholds (per-stat threshold matching ClsInterface.cls)
	if auto_restore[0] and hp < float(bonus_max_hp) * auto_restore_thresholds[0]:
		eat_for_stat(0)
	if auto_restore[1] and energy < float(bonus_max_energy) * auto_restore_thresholds[1]:
		eat_for_stat(1)
	if auto_restore[2] and magic < float(bonus_max_magic) * auto_restore_thresholds[2]:
		eat_for_stat(2)
	if auto_restore[3] and morale < float(bonus_max_morale) * auto_restore_thresholds[3]:
		eat_for_stat(3)

	# Auto-service when inside a service building
	if auto_service and (in_own_house or in_other_house):
		var sh: VendettaBuilding = sim.get_house(id if in_own_house else target_house_id)
		if sh != null and sh.built and sh.service_type > 0:
			sim.cmd_use_service_for(self, sh)

	# Craft queue auto-advance when idle inside own factory
	if in_own_house and action == ACTION_IDLE:
		var ch_h: VendettaBuilding = sim.get_house(id)
		if ch_h != null and ch_h.built and ch_h.is_factory and not ch_h.craft_queue.is_empty():
			craft_progress = 0.0
			action = ACTION_CRAFT

	# Castle full restore if race has full_restore
	if in_own_castle and full_restore:
		hp = float(bonus_max_hp)
		energy = float(bonus_max_energy)
		magic = float(bonus_max_magic)
		morale = float(bonus_max_morale)


func _tick_dead_resurrection(sim) -> void:
	if is_projectile:
		return
	if auto_resurrection:
		alive = true
		hp = float(bonus_max_hp)
		return
	if fief_id < 0 or fief_id >= sim.castles.size():
		return
	var castle: VendettaBuilding = sim.castles[fief_id]
	var fief: Fief = sim.fiefs[fief_id]
	if in_own_castle and castle.is_visible() and (resurrection_lives == -1 or resurrection_lives > 0):
		var ratio: float = 1.0
		if fief.citizen_count > fief.dead_count and fief.citizen_count > 0:
			ratio = float(fief.citizen_count) / float(maxi(1, fief.citizen_count - fief.dead_count))
		resurrection_timer -= resurrection_speed / maxf(1.0, ratio)
		if resurrection_timer <= 0.0:
			alive = true
			hp = float(bonus_max_hp)
			energy = float(bonus_max_energy)
			magic = float(bonus_max_magic)
			morale = float(bonus_max_morale)
			attack = float(bonus_max_attack)
			defense = float(bonus_max_defense)
			if resurrection_lives > 0:
				resurrection_lives -= 1
			action = ACTION_IDLE
			sim.on_character_resurrected(self)
		else:
			action = ACTION_RESURRECT
	elif is_summon and in_own_house and id < sim.houses.size() and sim.houses[id].is_visible():
		resurrection_timer -= resurrection_speed
		if resurrection_timer <= 0.0:
			alive = true
			hp = float(bonus_max_hp)
			action = ACTION_IDLE


func _update_combat_targets(sim) -> void:
	if action == ACTION_GIVE:
		var c_t: VendettaCharacter = sim.get_character(target_char_id)
		if c_t != null and c_t.alive and (c_t.is_visible() or c_t.in_own_house):
			dir_x = c_t.x + float(c_t.width) * 0.5 - float(width) * 0.5
			dir_y = c_t.y + float(c_t.height) * 0.5 - float(height) * 0.5
			orient_toward(dir_x, dir_y)
		else:
			stop_action()
	elif action == ACTION_ATTACK_CHAR:
		var c_t: VendettaCharacter = sim.get_character(target_char_id)
		if c_t != null and c_t.is_visible():
			dir_x = c_t.x + float(c_t.width) * 0.5 - float(width) * 0.5
			dir_y = c_t.y + float(c_t.height) * 0.5 - float(height) * 0.5
			orient_toward(dir_x, dir_y)
		elif c_t != null and c_t.alive and is_ai:
			if c_t.in_own_house:
				go_attack_house(c_t.id)
			elif c_t.in_other_house and c_t.target_house_id >= 0:
				go_attack_house(c_t.target_house_id)
			elif c_t.in_own_castle:
				go_attack_castle(c_t.fief_id)
			elif c_t.in_other_castle and c_t.target_castle_id >= 0:
				go_attack_castle(c_t.target_castle_id)
			else:
				stop_action()
		else:
			stop_action()
			if is_projectile:
				alive = false
	elif action == ACTION_ATTACK_HOUSE:
		var h: VendettaBuilding = sim.get_house(target_house_id)
		if h != null and h.is_visible():
			dir_x = float(h.x) + float(h.width) * 0.5 - float(width) * 0.5
			dir_y = float(h.y) + float(h.height) * 0.5 - float(height) * 0.5
			orient_toward(dir_x, dir_y)
		else:
			stop_action()
			if is_projectile:
				alive = false
	elif action == ACTION_ATTACK_CASTLE:
		var cstl: VendettaBuilding = sim.get_castle(target_castle_id)
		if cstl != null and cstl.is_visible():
			dir_x = float(cstl.x) + float(cstl.width) * 0.5 - float(width) * 0.5
			dir_y = float(cstl.y) + float(cstl.height) * 0.5 - float(height) * 0.5
			orient_toward(dir_x, dir_y)
		else:
			stop_action()
			if is_projectile:
				alive = false


func _in_range_of_rect(rx: float, ry: float, rw: float, rh: float, rng: float) -> bool:
	return rx + rw >= x - rng and ry + rh >= y - rng and rx <= x + float(width) + rng and ry <= y + float(height) + rng


func _step_movement(sim) -> void:
	if stun_ticks > 0:
		moving = false
		return

	# Check arrival for ranged / interaction actions
	var rng: float = float(bonus_attack_range)
	var in_turret: bool = _is_in_turret(sim)
	if action == ACTION_ATTACK_CHAR:
		var tc: VendettaCharacter = sim.get_character(target_char_id)
		if tc != null and tc.is_visible() and _in_range_of_rect(tc.x, tc.y, float(tc.width), float(tc.height), rng):
			moving = false
			step_len = 0.0
			return
		elif in_turret:
			moving = false
			step_len = 0.0
			stop_action()
			return
	elif action == ACTION_ATTACK_HOUSE:
		var th: VendettaBuilding = sim.get_house(target_house_id)
		if th != null and th.is_visible() and _in_range_of_rect(float(th.x), float(th.y), float(th.width), float(th.height), rng):
			moving = false
			step_len = 0.0
			return
		elif in_turret:
			moving = false
			step_len = 0.0
			stop_action()
			return
	elif action == ACTION_ATTACK_CASTLE:
		var tcs: VendettaBuilding = sim.get_castle(target_castle_id)
		if tcs != null and tcs.is_visible() and _in_range_of_rect(float(tcs.x), float(tcs.y), float(tcs.width), float(tcs.height), rng):
			moving = false
			step_len = 0.0
			return
		elif in_turret:
			moving = false
			step_len = 0.0
			stop_action()
			return
	elif action == ACTION_GIVE:
		var tc: VendettaCharacter = sim.get_character(target_char_id)
		if tc != null and _in_range_of_rect(tc.x, tc.y, float(tc.width), float(tc.height), 8.0):
			moving = false
			return

	var dx: float = dir_x - x
	var dy: float = dir_y - y
	var dist: float = sqrt(dx * dx + dy * dy)
	if dist <= 2.0:
		if dist > 0.0:
			x = dir_x
			y = dir_y
		moving = false
		step_len = 0.0
		walk_step = 1
		return

	moving = true
	orient_toward(dir_x, dir_y)
	var eff_max: float = max_step_len + bonus_speed
	if not effective_flying():
		eff_max += bonus_move
	if not alive:
		eff_max = 6.0  # Ghost speed
	var spd_coef: float = 1.0 if effective_flying() or not alive else sim.world.speed_coef_at(x + float(width) * 0.5, y + float(height) - 8.0)
	var target_spd: float = maxf(0.8, eff_max * vitality * spd_coef)
	if is_projectile:
		target_spd = max_step_len

	step_len = minf(target_spd, step_len + maxf(0.5, acceleration))
	var move_d: float = minf(dist, step_len)
	var nx: float = x + (dx / dist) * move_d
	var ny: float = y + (dy / dist) * move_d

	# Simple world clamp
	nx = clampf(nx, 0.0, float(maxi(0, sim.world.pixel_w - width)))
	ny = clampf(ny, 0.0, float(maxi(0, sim.world.pixel_h - height)))

	# If not flying & alive, avoid walking into solid building unless entering/attacking it
	x = nx
	y = ny
	walk_step = (walk_step + 1) % 4

	if not untiring and alive and not is_projectile:
		energy = maxf(0.0, energy - 0.0025)
		if energy < float(bonus_max_energy) * 0.25:
			hp = maxf(1.0, hp - 0.002)

	# Trample check
	if trample > 0 and alive and not is_projectile:
		sim.combat.check_trample(self, sim)


func _perform_action(sim) -> void:
	match action:
		ACTION_MOVE:
			action = ACTION_IDLE
		ACTION_GATHER:
			var rn: ResourceNode = sim.get_resource_node(target_resource_id)
			if rn == null or rn.qty <= 0.0:
				stop_action()
				return
			current_resource_gathering = rn.resource_type
			_gather_resource_step(rn, sim)
		ACTION_BUILD:
			var h: VendettaBuilding = sim.get_house(target_house_id)
			if h == null or not h.is_visible() or (h.built and h.hp >= float(h.max_hp)):
				stop_action()
				return
			_build_or_repair_step(h, sim)
		ACTION_REST:
			var h: VendettaBuilding = sim.get_house(id)
			if h != null and h.is_visible() and h.built:
				in_own_house = true
			else:
				in_own_house = false
				stop_action()
		ACTION_WORK_INIT, ACTION_WORK:
			var h: VendettaBuilding = sim.get_house(id)
			if h != null and h.is_visible() and h.built:
				in_own_house = true
				var bd: Dictionary = GameDB.buildings[h.building_type]
				var r_fab: int = int(bd.get("crafted_resource", -1))
				if r_fab >= 0:
					action = ACTION_WORK
					current_resource_gathering = r_fab
					_refine_in_house_step(r_fab, h, sim)
				elif h.service_type > 0:
					action = ACTION_PREPARE_SERVICE
					_prepare_service_step(h, sim)
				else:
					stop_action()
			else:
				in_own_house = false
				stop_action()
		ACTION_PREPARE_SERVICE:
			var h: VendettaBuilding = sim.get_house(id)
			if h != null and h.is_visible() and h.built and h.service_type > 0:
				in_own_house = true
				_prepare_service_step(h, sim)
			else:
				in_own_house = false
				stop_action()
		ACTION_CRAFT:
			var h: VendettaBuilding = sim.get_house(id)
			if h != null and h.is_visible() and h.built and h.is_factory:
				in_own_house = true
				_craft_object_step(h, sim)
			else:
				in_own_house = false
				stop_action()
		ACTION_ENTER_SHOP:
			var h: VendettaBuilding = sim.get_house(target_house_id)
			if h != null and h.is_visible() and h.built:
				in_other_house = true
			action = ACTION_IDLE
		ACTION_ENTER_OWN_CASTLE:
			var cstl: VendettaBuilding = sim.get_castle(fief_id)
			if cstl != null and cstl.is_visible():
				in_own_castle = true
			action = ACTION_IDLE
		ACTION_ENTER_ALLY_CASTLE:
			var cstl: VendettaBuilding = sim.get_castle(target_castle_id)
			if cstl != null and cstl.is_visible():
				in_other_castle = true
			action = ACTION_IDLE
		ACTION_SELL_CASTLE:
			var cstl: VendettaBuilding = sim.get_castle(target_castle_id)
			if cstl != null and cstl.is_visible():
				if target_castle_id == fief_id:
					in_own_castle = true
				else:
					in_other_castle = true
				if has_selection():
					sim.sell_selected_for_char(self, target_castle_id, false, null)
			action = ACTION_IDLE
		ACTION_SELL_MARKET:
			var mk: VendettaBuilding = sim.get_house(target_house_id)
			if mk != null and mk.is_visible() and mk.built:
				if mk.owner_id == id:
					in_own_house = true
				else:
					in_other_house = true
				if has_selection():
					sim.sell_selected_for_char(self, mk.fief_id, true, mk)
			action = ACTION_IDLE
		ACTION_GIVE:
			var tc: VendettaCharacter = sim.get_character(target_char_id)
			if tc != null and tc.alive and has_selection():
				sim.give_selected_to_char(self, tc)
			stop_action()
		ACTION_PICKUP_TREASURE:
			var tr: Treasure = sim.get_treasure(target_treasure_id)
			if tr != null and tr.active:
				sim.pickup_treasure(self, tr)
			stop_action()
		ACTION_ATTACK_CHAR:
			var tc: VendettaCharacter = sim.get_character(target_char_id)
			if tc != null and tc.is_attackable():
				sim.combat.character_attack_character(self, tc, sim)
			else:
				stop_action()
		ACTION_ATTACK_HOUSE:
			var th: VendettaBuilding = sim.get_house(target_house_id)
			if th != null and th.is_visible():
				sim.combat.character_attack_building(self, th, sim)
			else:
				stop_action()
		ACTION_ATTACK_CASTLE:
			var tcs: VendettaBuilding = sim.get_castle(target_castle_id)
			if tcs != null and tcs.is_visible():
				sim.combat.character_attack_building(self, tcs, sim)
			else:
				stop_action()
		ACTION_ATTACK_GROUND:
			if projectile_race >= 0 and attack_cooldown <= 0:
				sim.combat.launch_projectile_to_point(self, target_ground_x, target_ground_y, sim)
				attack_cooldown = maxi(1, attack_cooldown_max)
			action = ACTION_IDLE


func _gather_resource_step(rn: ResourceNode, sim) -> void:
	var r_idx: int = rn.resource_type
	if r_idx < 0 or r_idx >= GameDB.resources.size():
		stop_action()
		return
	if get_resource(r_idx) >= max_resources():
		if is_player:
			speech_text = GameDB.get_comment(2)
			speech_timer = 30
		stop_action()
		return
	var rd: Dictionary = GameDB.resources[r_idx]
	var sk_lvl: float = float(bonus_resource_skills[r_idx]) if r_idx < bonus_resource_skills.size() else 20.0
	var base_lvl: float = float(GameDB.persos_cfg.get("max_resources", 20))
	var rate: float = float(rd.get("extract_speed", 1.0)) * (sk_lvl / base_lvl) * vitality * 0.05
	var taken: float = minf(rate, rn.qty)
	taken = minf(taken, max_resources() - get_resource(r_idx))
	rn.qty -= taken
	add_resource(r_idx, taken)
	gain_resource_skill_xp(r_idx, taken * 2.0)
	if not untiring:
		energy = maxf(0.0, energy - 0.008)
		morale = maxf(0.0, morale - 0.002)
	if rn.qty <= 0.0:
		sim.respawn_or_remove_resource(rn)
		stop_action()


func _refine_in_house_step(r_idx: int, h: VendettaBuilding, _sim) -> void:
	if r_idx < 0 or r_idx >= GameDB.resources.size():
		stop_action()
		return
	var rd: Dictionary = GameDB.resources[r_idx]
	var raw_idx: int = int(rd.get("raw_material", -1))
	var raw_qty: float = maxf(0.01, float(rd.get("raw_qty", 1.0)))
	var sk_lvl: float = float(bonus_resource_skills[r_idx]) if r_idx < bonus_resource_skills.size() else 20.0
	var base_lvl: float = float(GameDB.persos_cfg.get("max_resources", 20))
	var rate: float = float(rd.get("extract_speed", 1.0)) * (sk_lvl / base_lvl) * vitality * 0.05

	var produced: float = 0.0
	if get_resource(r_idx) < max_resources():
		var space_p: float = max_resources() - get_resource(r_idx)
		var amt: float = minf(rate, space_p)
		if raw_idx >= 0:
			var avail_raw: float = get_resource(raw_idx)
			if avail_raw < 0.001:
				action = ACTION_REST
				if is_player:
					speech_text = GameDB.get_comment(1)
					speech_timer = 30
				return
			amt = minf(amt, avail_raw / raw_qty)
			add_resource(raw_idx, -amt * raw_qty)
		add_resource(r_idx, amt)
		produced = amt
		if is_ai and get_resource(r_idx) >= max_resources():
			stop_action()
	elif in_own_house and h.max_stock > 0.0 and h.stock < h.max_stock:
		var space_h: float = h.max_stock - h.stock
		var amt: float = minf(rate, space_h)
		if raw_idx >= 0:
			var avail_raw: float = get_resource(raw_idx)
			if avail_raw < 0.001:
				action = ACTION_REST
				if is_player:
					speech_text = GameDB.get_comment(1)
					speech_timer = 30
				return
			amt = minf(amt, avail_raw / raw_qty)
			add_resource(raw_idx, -amt * raw_qty)
		h.stock = minf(h.max_stock, h.stock + amt)
		produced = amt
	else:
		if is_player:
			speech_text = GameDB.get_comment(0)
			speech_timer = 30
		stop_action()
		return

	if produced > 0.0:
		gain_resource_skill_xp(r_idx, produced * 2.5)
		if not untiring:
			energy = maxf(0.0, energy - 0.008)
			morale = maxf(0.0, morale - 0.002)


func _prepare_service_step(h: VendettaBuilding, _sim) -> void:
	var srv_idx: int = h.service_type
	if srv_idx <= 0 or srv_idx >= GameDB.services.size():
		stop_action()
		return
	if h.max_stock > 0.0 and h.stock >= h.max_stock:
		stop_action()
		return
	var sd: Dictionary = GameDB.services[srv_idx]
	var sk_lvl: float = float(service_skills[clampi(srv_idx - 1, 0, service_skills.size() - 1)])
	var rate: float = float(sd.get("craft_speed", 0.2)) * (sk_lvl / 20.0) * vitality * 0.05
	h.stock = minf(h.max_stock, h.stock + rate)
	gain_service_skill_xp(srv_idx - 1, rate * float(sd.get("xp_coef", 1.0)))


func _build_or_repair_step(h: VendettaBuilding, sim) -> void:
	var bd: Dictionary = GameDB.buildings[h.building_type]
	var build_lvl: float = float(bonus_special_skills[0]) if bonus_special_skills.size() > 0 else 20.0
	var rate: float = 3.0 * (build_lvl / 20.0) * float(bd.get("build_speed_coef", 1.0)) * vitality
	if not h.built:
		h.set_hp(h.hp + rate, sim)
		gain_special_skill_xp(0, rate)
	elif h.hp < float(h.max_hp):
		h.set_hp(h.hp + rate, sim)
		gain_special_skill_xp(0, rate * 0.5)
	else:
		stop_action()
	if not untiring:
		energy = maxf(0.0, energy - 0.008)
		morale = maxf(0.0, morale - 0.002)


func start_craft_object(slot_in_factory: int, h: VendettaBuilding) -> bool:
	if h == null or not h.is_visible() or not h.built or not h.is_factory:
		return false
	var co: Array = GameDB.buildings[h.building_type]["crafted_objects"]
	if slot_in_factory < 0 or slot_in_factory >= co.size():
		return false
	var obj_idx: int = int(co[slot_in_factory])
	var o: Dictionary = GameDB.objects[obj_idx]
	var pr: Dictionary = o.get("price_resources", {})
	for rk in pr.keys():
		if get_resource(int(rk)) < float(pr[rk]):
			return false
	for rk in pr.keys():
		add_resource(int(rk), -float(pr[rk]))
	h.craft_queue.append(slot_in_factory)
	if action != ACTION_CRAFT:
		craft_progress = 0.0
		action = ACTION_CRAFT
		in_own_house = true
	return true


func _craft_object_step(h: VendettaBuilding, sim) -> void:
	if h.craft_queue.is_empty():
		stop_action()
		return
	var slot_in_factory: int = int(h.craft_queue[0])
	var co: Array = GameDB.buildings[h.building_type]["crafted_objects"]
	if slot_in_factory < 0 or slot_in_factory >= co.size():
		h.craft_queue.pop_front()
		return
	var obj_idx: int = int(co[slot_in_factory])
	var o: Dictionary = GameDB.objects[obj_idx]
	var sk_idx: int = clampi(int(o.get("skill_idx", 0)), 0, bonus_object_skills.size() - 1)
	var sk_lvl: float = float(bonus_object_skills[sk_idx])
	var craft_speed: float = 1.0 * (sk_lvl / 20.0) * vitality
	craft_progress += craft_speed
	gain_object_skill_xp(sk_idx, craft_speed * 0.05 * float(o.get("craft_xp_coef", 1.0)))
	if not untiring:
		energy = maxf(0.0, energy - 0.008)
		morale = maxf(0.0, morale - 0.002)
	var dur: float = maxf(10.0, float(o.get("craft_duration", 100)))
	if craft_progress >= dur:
		craft_progress = 0.0
		h.craft_queue.pop_front()
		if slot_in_factory < h.crafted_object_stock.size():
			h.crafted_object_stock[slot_in_factory] += 1
			h.stock += 1.0
		if is_player:
			sim.emit_log(name + ": " + str(o.get("name", "Objet")) + " ✓")
		if h.craft_queue.is_empty():
			stop_action()


func get_action_status_text(sim) -> String:
	var msgs: Array[String] = GameDB.action_messages
	var msg_at: Callable = func(idx: int, fb: String) -> String:
		return msgs[idx] if idx >= 0 and idx < msgs.size() and not msgs[idx].is_empty() else fb

	var msg: String = msg_at.call(21, "Au travail")
	match action:
		ACTION_IDLE: msg = msg_at.call(0, "En attente")
		ACTION_MOVE: msg = msg_at.call(1, "Se déplacer")
		ACTION_GATHER: msg = msg_at.call(2, "Récolter ressources")
		ACTION_BUILD:
			var h: VendettaBuilding = sim.get_house(target_house_id) if sim != null else null
			if moving or (h != null and h.owner_id != id and false):
				msg = msg_at.call(5, "Aller construire")
			else:
				msg = msg_at.call(4, "Construire")
			if h != null and h.hp < float(h.max_hp):
				msg += " : %d%%" % int(h.hp / maxf(1.0, float(h.max_hp)) * 100.0)
			return msg
		ACTION_REST: msg = msg_at.call(6, "En repos") if not moving else msg_at.call(7, "Rentrer à la maison")
		ACTION_WORK_INIT: msg = msg_at.call(7, "Rentrer à la maison") if moving else msg_at.call(8, "Au travail")
		ACTION_WORK: msg = msg_at.call(8, "Au travail")
		ACTION_ENTER_SHOP: msg = msg_at.call(9, "Entrer dans")
		ACTION_ENTER_OWN_CASTLE: msg = msg_at.call(10, "Retourner château")
		ACTION_ENTER_ALLY_CASTLE: msg = msg_at.call(11, "Aller château")
		ACTION_PICKUP_TREASURE: msg = msg_at.call(12, "Aller trésor")
		ACTION_GIVE: msg = msg_at.call(13, "Donner")
		ACTION_SELL_CASTLE, ACTION_SELL_MARKET: msg = msg_at.call(14, "Aller vendre")
		ACTION_ATTACK_CHAR: msg = msg_at.call(15, "Attaquer")
		ACTION_ATTACK_HOUSE: msg = msg_at.call(16, "Détruire maison")
		ACTION_ATTACK_CASTLE: msg = msg_at.call(17, "Détruire château")
		ACTION_RESURRECT: msg = msg_at.call(18, "Ressusciter")
		ACTION_CRAFT: msg = msg_at.call(19, "Fabriquer")
		ACTION_PREPARE_SERVICE: msg = msg_at.call(20, "Préparer Service")

	if (action == ACTION_GATHER or action == ACTION_WORK) and current_resource_gathering >= 0 and current_resource_gathering < GameDB.resources.size():
		return "%s : %d / %d" % [
			str(GameDB.resources[current_resource_gathering].get("skill_name", "Ressource")),
			int(get_resource(current_resource_gathering)),
			int(max_resources()),
		]
	if action == ACTION_ATTACK_CHAR and sim != null:
		var tc: VendettaCharacter = sim.get_character(target_char_id)
		if tc != null:
			var hp_pct: int = int(tc.hp / maxf(1.0, float(tc.bonus_max_hp)) * 100.0)
			return "%s : %s (%s:%d%%)" % [msg, tc.name, GameDB.tr_ui("EtiquetteVie", "Vie"), hp_pct]
	elif action == ACTION_ENTER_SHOP and sim != null:
		var th: VendettaBuilding = sim.get_house(target_house_id)
		if th != null and th.building_type >= 0 and th.building_type < GameDB.buildings.size():
			return "%s : %s" % [msg, str(GameDB.buildings[th.building_type].get("name", ""))]
	elif action == ACTION_RESURRECT:
		return "%s : %d%%" % [msg, clampi(int(100.0 - resurrection_timer), 0, 100)]
	elif action == ACTION_CRAFT and sim != null:
		var mh: VendettaBuilding = sim.get_house(id)
		if mh != null and not mh.craft_queue.is_empty():
			var r_slot: int = int(mh.craft_queue[0])
			var co: Array = GameDB.buildings[mh.building_type].get("crafted_objects", [])
			if r_slot >= 0 and r_slot < co.size():
				var oi: int = int(co[r_slot])
				var dur: float = maxf(1.0, float(GameDB.objects[oi].get("craft_duration", 100)))
				return "%s %s : %d%%" % [msg, str(GameDB.objects[oi].get("name", "")).to_lower(), clampi(int(craft_progress / dur * 100.0), 0, 100)]
	elif action == ACTION_PREPARE_SERVICE and sim != null:
		var mh: VendettaBuilding = sim.get_house(id)
		if mh != null and mh.service_type > 0 and mh.service_type < GameDB.services.size():
			return "%s : %d / %d" % [str(GameDB.services[mh.service_type].get("skill_name", msg)), int(mh.stock), int(mh.max_stock)]
	return msg


# ---------- Serialization ----------
func to_persistent_dict() -> Dictionary:
	return {
		"name": name,
		"race_idx": race_idx,
		"female": female,
		"appearance_files": appearance_files.duplicate(),
		"race_sprite_file": race_sprite_file,
		"max_hp": max_hp, "max_energy": max_energy, "max_magic": max_magic, "max_morale": max_morale,
		"max_attack": max_attack, "max_defense": max_defense,
		"xp_hp": xp_hp, "lvl_hp": lvl_hp, "xp_next_hp": xp_next_hp,
		"xp_energy": xp_energy, "lvl_energy": lvl_energy, "xp_next_energy": xp_next_energy,
		"xp_magic": xp_magic, "lvl_magic": lvl_magic, "xp_next_magic": xp_next_magic,
		"xp_morale": xp_morale, "lvl_morale": lvl_morale, "xp_next_morale": xp_next_morale,
		"xp_attack": xp_attack, "lvl_attack": lvl_attack, "xp_next_attack": xp_next_attack,
		"xp_defense": xp_defense, "lvl_defense": lvl_defense, "xp_next_defense": xp_next_defense,
		"special_skills": Array(special_skills),
		"xp_special_skills": Array(xp_special_skills),
		"xp_next_special_skills": Array(xp_next_special_skills),
		"resource_skills": Array(resource_skills),
		"xp_resource_skills": Array(xp_resource_skills),
		"xp_next_resource_skills": Array(xp_next_resource_skills),
		"service_skills": Array(service_skills),
		"xp_service_skills": Array(xp_service_skills),
		"xp_next_service_skills": Array(xp_next_service_skills),
		"object_skills": Array(object_skills),
		"xp_object_skills": Array(xp_object_skills),
		"xp_next_object_skills": Array(xp_next_object_skills),
		"equipped": equipped.duplicate(),
		"inventory": inventory.duplicate(true),
		"obj_hotkeys": obj_hotkeys.duplicate(),
		"gold": gold,
		"resources": Array(resources),
		"bestiary": bestiary.duplicate(),
		"kills_chars": kills_chars,
		"kills_buildings": kills_buildings,
		"auto_restore": auto_restore.duplicate(),
		"auto_restore_thresholds": auto_restore_thresholds.duplicate(),
	}


func apply_persistent_dict(d: Dictionary) -> void:
	name = str(d.get("name", name))
	female = bool(d.get("female", female))
	var af: Array = d.get("appearance_files", [])
	if not af.is_empty():
		appearance_files.clear()
		for item in af:
			appearance_files.append(str(item))
	race_sprite_file = str(d.get("race_sprite_file", race_sprite_file))
	max_hp = int(d.get("max_hp", max_hp)); max_energy = int(d.get("max_energy", max_energy))
	max_magic = int(d.get("max_magic", max_magic)); max_morale = int(d.get("max_morale", max_morale))
	max_attack = int(d.get("max_attack", max_attack)); max_defense = int(d.get("max_defense", max_defense))
	xp_hp = float(d.get("xp_hp", 0.0)); lvl_hp = int(d.get("lvl_hp", 0)); xp_next_hp = float(d.get("xp_next_hp", 20.0))
	xp_energy = float(d.get("xp_energy", 0.0)); lvl_energy = int(d.get("lvl_energy", 0)); xp_next_energy = float(d.get("xp_next_energy", 20.0))
	xp_magic = float(d.get("xp_magic", 0.0)); lvl_magic = int(d.get("lvl_magic", 0)); xp_next_magic = float(d.get("xp_next_magic", 20.0))
	xp_morale = float(d.get("xp_morale", 0.0)); lvl_morale = int(d.get("lvl_morale", 0)); xp_next_morale = float(d.get("xp_next_morale", 20.0))
	xp_attack = float(d.get("xp_attack", 0.0)); lvl_attack = int(d.get("lvl_attack", 0)); xp_next_attack = float(d.get("xp_next_attack", 400.0))
	xp_defense = float(d.get("xp_defense", 0.0)); lvl_defense = int(d.get("lvl_defense", 0)); xp_next_defense = float(d.get("xp_next_defense", 250.0))

	_copy_int_array(d.get("special_skills", []), special_skills)
	_copy_float64_array(d.get("xp_special_skills", []), xp_special_skills)
	_copy_float64_array(d.get("xp_next_special_skills", []), xp_next_special_skills)
	_copy_int_array(d.get("resource_skills", []), resource_skills)
	_copy_float64_array(d.get("xp_resource_skills", []), xp_resource_skills)
	_copy_float64_array(d.get("xp_next_resource_skills", []), xp_next_resource_skills)
	_copy_int_array(d.get("service_skills", []), service_skills)
	_copy_float64_array(d.get("xp_service_skills", []), xp_service_skills)
	_copy_float64_array(d.get("xp_next_service_skills", []), xp_next_service_skills)
	_copy_int_array(d.get("object_skills", []), object_skills)
	_copy_float64_array(d.get("xp_object_skills", []), xp_object_skills)
	_copy_float64_array(d.get("xp_next_object_skills", []), xp_next_object_skills)

	var eq: Array = d.get("equipped", [])
	for i in range(mini(equipped.size(), eq.size())):
		equipped[i] = int(eq[i])
	var inv: Array = d.get("inventory", [])
	for i in range(mini(inventory.size(), inv.size())):
		if inv[i] is Dictionary:
			inventory[i] = {
				"obj_idx": int(inv[i].get("obj_idx", -1)),
				"count": int(inv[i].get("count", 0)),
				"hotkey": int(inv[i].get("hotkey", 0)),
			}
	gold = float(d.get("gold", gold))
	_copy_float64_array(d.get("resources", []), resources)
	var bdict: Dictionary = d.get("bestiary", {})
	bestiary.clear()
	for k in bdict.keys():
		bestiary[int(k)] = int(bdict[k])
	kills_chars = int(d.get("kills_chars", 0))
	kills_buildings = int(d.get("kills_buildings", 0))
	var ar: Array = d.get("auto_restore", [])
	for i in range(mini(4, ar.size())):
		auto_restore[i] = bool(ar[i])
	var art: Array = d.get("auto_restore_thresholds", [])
	for i in range(mini(4, art.size())):
		auto_restore_thresholds[i] = clampf(float(art[i]), 0.0, 1.0)
	var ohk: Dictionary = d.get("obj_hotkeys", {})
	obj_hotkeys.clear()
	for k in ohk.keys():
		obj_hotkeys[int(k)] = int(ohk[k])
	for s in inventory:
		var oi: int = int(s["obj_idx"])
		if oi >= 0 and obj_hotkeys.has(oi):
			s["hotkey"] = int(obj_hotkeys[oi])
		elif int(s["hotkey"]) > 0 and oi >= 0:
			obj_hotkeys[oi] = int(s["hotkey"])

	recalculate_bonuses()
	hp = float(bonus_max_hp)
	energy = float(bonus_max_energy)
	magic = float(bonus_max_magic)
	morale = float(bonus_max_morale)
	attack = float(bonus_max_attack)
	defense = float(bonus_max_defense)


func to_dict() -> Dictionary:
	var d: Dictionary = to_persistent_dict()
	d["id"] = id
	d["fief_id"] = fief_id
	d["team_id"] = team_id
	d["original_team_id"] = original_team_id
	d["auto_service"] = auto_service
	d["is_player"] = is_player
	d["is_ai"] = is_ai
	d["is_summon"] = is_summon
	d["master_id"] = master_id
	d["emperor"] = emperor
	d["x"] = x
	d["y"] = y
	d["dir_x"] = dir_x
	d["dir_y"] = dir_y
	d["alive"] = alive
	d["in_own_house"] = in_own_house
	d["in_other_house"] = in_other_house
	d["in_own_castle"] = in_own_castle
	d["in_other_castle"] = in_other_castle
	d["hp"] = hp
	d["energy"] = energy
	d["magic"] = magic
	d["morale"] = morale
	d["attack"] = attack
	d["defense"] = defense
	d["use_ai_script"] = use_ai_script
	d["ai_script_name"] = ai_script_name
	d["attitude"] = attitude
	d["formation"] = formation
	d["resurrection_lives"] = resurrection_lives
	d["resurrection_speed"] = resurrection_speed
	d["temp_effects"] = temp_effects.duplicate(true)
	return d


func from_dict(d: Dictionary) -> void:
	init_from_race(int(d.get("id", 0)), int(d.get("race_idx", 0)), bool(d.get("female", false)), int(d.get("fief_id", 0)), int(d.get("team_id", 1)))
	apply_persistent_dict(d)
	is_player = bool(d.get("is_player", false))
	original_team_id = int(d.get("original_team_id", team_id))
	auto_service = bool(d.get("auto_service", false))
	is_ai = bool(d.get("is_ai", true))
	is_summon = bool(d.get("is_summon", false))
	master_id = int(d.get("master_id", -1))
	emperor = bool(d.get("emperor", false))
	x = float(d.get("x", 0.0))
	y = float(d.get("y", 0.0))
	dir_x = float(d.get("dir_x", x))
	dir_y = float(d.get("dir_y", y))
	alive = bool(d.get("alive", true))
	in_own_house = bool(d.get("in_own_house", false))
	in_other_house = bool(d.get("in_other_house", false))
	in_own_castle = bool(d.get("in_own_castle", false))
	in_other_castle = bool(d.get("in_other_castle", false))
	hp = float(d.get("hp", bonus_max_hp))
	energy = float(d.get("energy", bonus_max_energy))
	magic = float(d.get("magic", bonus_max_magic))
	morale = float(d.get("morale", bonus_max_morale))
	attack = float(d.get("attack", bonus_max_attack))
	defense = float(d.get("defense", bonus_max_defense))
	use_ai_script = bool(d.get("use_ai_script", false))
	ai_script_name = str(d.get("ai_script_name", ""))
	attitude = int(d.get("attitude", 0))
	formation = int(d.get("formation", 0))
	resurrection_lives = int(d.get("resurrection_lives", -1))
	resurrection_speed = float(d.get("resurrection_speed", 2.5))
	temp_effects.clear()
	for te in d.get("temp_effects", []):
		if te is Dictionary:
			temp_effects.append(te.duplicate())
	recalculate_bonuses()


static func _copy_int_array(src: Array, dst: PackedInt32Array) -> void:
	for i in range(mini(dst.size(), src.size())):
		dst[i] = int(src[i])


static func _copy_float64_array(src: Array, dst: PackedFloat64Array) -> void:
	for i in range(mini(dst.size(), src.size())):
		dst[i] = float(src[i])
