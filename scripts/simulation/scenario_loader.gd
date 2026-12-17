class_name ScenarioLoader
extends RefCounted
## Parses and applies Vendetta .snr scenario files (faithful port of ModScenario.bas).


static func load_snr(res_path: String, sim, hero_override: Dictionary = {}) -> bool:
	if not FileAccess.file_exists(res_path):
		push_error("ScenarioLoader: missing file " + res_path)
		return false
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return false

	var lines: PackedStringArray = f.get_as_text().split("\n")
	var num_fiefs: int = 2
	var num_resources: int = 20
	var num_persos: int = 10
	var map_w: int = 100
	var map_h: int = 75
	var terrain_preset: int = 0
	var start_age: int = 0

	# Pass 1: header before DEBUT
	for raw in lines:
		var line: String = raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var low: String = line.to_lower()
		if low == "debut":
			break
		var eq: int = low.find("=")
		if eq < 0:
			continue
		var k: String = low.substr(0, eq).strip_edges()
		var v: String = line.substr(eq + 1).strip_edges()
		match k:
			"nombre_fiefs": num_fiefs = maxi(1, int(float(v)))
			"nombre_ressources": num_resources = maxi(0, int(float(v)))
			"nombre_persos": num_persos = maxi(1, int(float(v)))
			"monde_largeur": map_w = maxi(32, int(float(v)))
			"monde_hauteur": map_h = maxi(32, int(float(v)))
			"choix_terrain": terrain_preset = maxi(0, int(float(v)))
			"epoque": start_age = maxi(0, int(float(v)) - 1)

	sim.reset_empty()
	sim.world.init_size(map_w, map_h, terrain_preset)
	sim.world.generate_procedural(terrain_preset)

	# Initialize fiefs & castles
	for fi in range(num_fiefs):
		var fief := Fief.new()
		fief.init_fief(fi, 0, fi + 1)
		fief.age = start_age
		sim.fiefs.append(fief)
		var castle := VendettaBuilding.new()
		castle.init_as_castle(fi, 0, fi + 1, 0, 0, start_age)
		sim.castles.append(castle)
	sim.place_castles_procedurally()

	# Initialize resources
	for ri in range(num_resources):
		var rn := ResourceNode.new()
		var pos: Vector2i = sim.find_free_resource_spot()
		rn.init_node(ri, randi() % maxi(1, GameDB.terrain_resources.size()), pos.x, pos.y)
		sim.resources.append(rn)

	# Initialize characters & empty houses
	for ci in range(num_persos):
		var ch := VendettaCharacter.new()
		ch.init_from_race(ci, 0, false, 0, 1)
		ch.x = float(randi_range(32, maxi(64, sim.world.pixel_w - 64)))
		ch.y = float(randi_range(32, maxi(64, sim.world.pixel_h - 64)))
		ch.dir_x = ch.x
		ch.dir_y = ch.y
		ch.is_player = (ci == 0)
		ch.is_ai = (ci != 0)
		sim.characters.append(ch)
		var h := VendettaBuilding.new()
		h.id = ci
		h.owner_id = ci
		h.hp = 0.0
		sim.houses.append(h)

	# Apply player hero customization on char 0 if provided
	if not hero_override.is_empty() and not sim.characters.is_empty():
		sim.apply_hero_override(sim.characters[0], hero_override)

	# Pass 2: parse directives between DEBUT and FIN
	var in_body: bool = false
	var row_cols: int = 1
	var col_idx: int = 0
	for raw in lines:
		var line: String = raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var low: String = line.to_lower()
		if low == "debut":
			in_body = true
			continue
		if low == "fin":
			break
		if not in_body:
			continue

		var eq: int = low.find("=")
		if eq < 0:
			continue
		var lhs_low: String = low.substr(0, eq).strip_edges()
		var rhs: String = line.substr(eq + 1).strip_edges()
		var val_x: String = rhs
		var val_y: String = "0"
		var comma: int = rhs.find(",")
		if comma >= 0:
			val_x = rhs.substr(0, comma).strip_edges()
			val_y = rhs.substr(comma + 1).strip_edges()

		# Global settings inside DEBUT
		if lhs_low == "rangees":
			row_cols = maxi(1, int(float(val_x)))
			continue
		elif lhs_low == "vitesseepoque":
			var spd_i: int = clampi(int(float(val_x)) - 1, 0, maxi(0, GameDB.age_speeds.size() - 1))
			if spd_i < GameDB.age_speeds.size():
				sim.age_speed_coef = float(GameDB.age_speeds[spd_i].get("coef", 1.0))
			continue

		# Parse range Target(min-max)_prop
		var p_open: int = lhs_low.find("(")
		var p_close: int = lhs_low.find(")")
		var under: int = lhs_low.find("_", p_close if p_close >= 0 else 0)
		var prop: String = lhs_low.substr(under + 1) if under >= 0 else ""

		var r_min: int = 0
		var r_max: int = 0
		if p_open >= 0 and p_close > p_open:
			var rng_str: String = lhs_low.substr(p_open + 1, p_close - p_open - 1).strip_edges()
			if rng_str == "tous":
				r_min = 0
				if lhs_low.begins_with("fief"):
					r_max = sim.fiefs.size() - 1
				elif lhs_low.begins_with("maison"):
					r_max = sim.houses.size() - 1
				elif lhs_low.begins_with("ressource"):
					r_max = sim.resources.size() - 1
				else:
					r_max = sim.characters.size() - 1
			elif "-" in rng_str:
				var parts: PackedStringArray = rng_str.split("-")
				r_min = maxi(0, int(float(parts[0])) - 1)
				r_max = maxi(r_min, int(float(parts[1])) - 1)
			else:
				r_min = maxi(0, int(float(rng_str)) - 1)
				r_max = r_min

		if lhs_low.begins_with("terrain"):
			var t_val: int = clampi(int(float(val_x)) - 1, 0, GameDB.terrains.size() - 1)
			var tx0: int = clampi(r_min, 0, sim.world.width - 1)
			var ty0: int = clampi(int(float(val_y)), 0, sim.world.height - 1)
			for tx in range(tx0, mini(sim.world.width, r_max + 1)):
				for ty in range(ty0, mini(sim.world.height, int(float(val_y)) + 1)):
					sim.world.set_tile(tx, ty, t_val)
		elif lhs_low.begins_with("decor"):
			var dec := Decor.new()
			dec.init_decor(maxi(0, r_min), int(float(val_x)), int(float(val_y)))
			sim.decors.append(dec)
		elif lhs_low.begins_with("fief"):
			for fi in range(r_min, mini(r_max + 1, sim.fiefs.size())):
				_apply_fief_prop(fi, prop, val_x, val_y, sim)
		elif lhs_low.begins_with("perso"):
			var px_cur: float = float(val_x)
			var py_cur: float = float(val_y)
			col_idx = 0
			for ci in range(r_min, mini(r_max + 1, sim.characters.size())):
				if prop == "position":
					_apply_perso_prop(ci, prop, str(px_cur), str(py_cur), sim)
					col_idx += 1
					py_cur += 32.0
					if col_idx % row_cols == 0:
						py_cur -= 32.0 * float(row_cols)
						px_cur += 28.0
				elif prop == "attaquerpersos":
					_apply_perso_prop(ci, "attaquerperso", str(int(float(val_x)) + (ci - r_min)), val_y, sim)
				else:
					_apply_perso_prop(ci, prop, val_x, val_y, sim)
		elif lhs_low.begins_with("maison"):
			for hi in range(r_min, mini(r_max + 1, sim.houses.size())):
				_apply_maison_prop(hi, prop, val_x, val_y, sim)
		elif lhs_low.begins_with("ressource"):
			for ri in range(r_min, mini(r_max + 1, sim.resources.size())):
				_apply_ressource_prop(ri, prop, val_x, val_y, sim)

	sim.world.recompute_autotiles()
	sim.recount_fief_citizens()
	return true


static func _apply_fief_prop(fi: int, prop: String, val_x: String, val_y: String, sim) -> void:
	var fief: Fief = sim.fiefs[fi]
	var cs: VendettaBuilding = sim.castles[fi]
	match prop:
		"nom":
			fief.name = val_x
		"peuple":
			var p_idx: int = clampi(int(float(val_x)) - 1, 0, GameDB.peoples.size() - 1)
			fief.people_idx = p_idx
			cs.init_as_castle(fi, p_idx, fief.team_id, cs.x, cs.y, fief.age)
		"equipe":
			var t_id: int = int(float(val_x))
			fief.team_id = t_id
			cs.team_id = t_id
			for c in sim.characters:
				if c.fief_id == fi:
					c.team_id = t_id
		"epoque":
			fief.age = clampi(int(float(val_x)) - 1, 0, GameDB.num_official_ages - 1)
		"maxvie":
			cs.max_hp = int(float(val_x))
			cs.hp = float(cs.max_hp)
		"vie":
			cs.hp = float(val_x)
			if cs.hp <= 0.0:
				cs.built = false
		"ressources":
			var amt: float = float(val_x)
			for ri in range(GameDB.resources.size()):
				if int(GameDB.resources[ri].get("age", 0)) <= fief.age:
					fief.set_resource(ri, amt)
		"position":
			cs.x = int(float(val_x))
			cs.y = int(float(val_y))


static func _apply_perso_prop(ci: int, prop: String, val_x: String, val_y: String, sim) -> void:
	var c: VendettaCharacter = sim.characters[ci]
	match prop:
		"ia":
			c.is_ai = int(float(val_x)) != 0
		"ia_equiper":
			if not c.is_player: c.equip_level = int(float(val_x))
		"ia_manger":
			if not c.is_player: c.ai_eat = int(float(val_x)) != 0
		"ia_pacifique":
			if not c.is_player: c.ai_pacific = int(float(val_x)) != 0
		"ia_temeraire":
			if not c.is_player: c.ai_reckless = int(float(val_x)) != 0
		"fichier_ia":
			if not c.is_player:
				c.ai_script_name = val_x
				c.use_ai_script = true
		"position":
			c.x = float(val_x)
			c.y = float(val_y)
			c.dir_x = c.x
			c.dir_y = c.y
		"direction":
			c.go_to(c.x + float(val_x), c.y + float(val_y))
		"allerchateau":
			var cs_i: int = clampi(int(float(val_x)) - 1, 0, sim.castles.size() - 1)
			c.go_enter_castle(sim.castles[cs_i], false)
		"allermaison":
			var h_i: int = clampi(int(float(val_x)) - 1, 0, sim.houses.size() - 1)
			c.go_enter_house(sim.houses[h_i], false)
		"attaquerperso":
			c.go_attack_char(int(float(val_x)) - 1)
		"attaquermaison":
			c.go_attack_house(int(float(val_x)) - 1)
		"attaquerchateau":
			c.go_attack_castle(int(float(val_x)) - 1)
		"nom":
			if not c.is_player and not val_x.is_empty():
				c.name = val_x.substr(0, 1).to_upper() + val_x.substr(1)
		"chef":
			c.master_id = int(float(val_x)) - 1
			c.is_summon = true
			if c.master_id >= 0 and c.master_id < sim.characters.size():
				var m: VendettaCharacter = sim.characters[c.master_id]
				c.master_offset_x = c.x - m.x
				c.master_offset_y = c.y - m.y
				m.soldiers_count += 1
				c.use_ai_script = false
		"maxvie": c.max_hp = int(float(val_x)); c.recalculate_bonuses(); c.hp = float(val_x)
		"vie": c.hp = float(val_x); c.alive = c.hp > 0.0
		"maxenergie": c.max_energy = int(float(val_x)); c.recalculate_bonuses(); c.energy = float(val_x)
		"energie": c.energy = float(val_x)
		"maxmagie": c.max_magic = int(float(val_x)); c.recalculate_bonuses(); c.magic = float(val_x)
		"magie": c.magic = float(val_x)
		"maxmoral": c.max_morale = int(float(val_x)); c.recalculate_bonuses(); c.morale = float(val_x)
		"moral": c.morale = float(val_x)
		"maxattaque": c.max_attack = int(float(val_x)); c.recalculate_bonuses(); c.attack = float(val_x)
		"attaque": c.attack = float(val_x)
		"maxdefense": c.max_defense = int(float(val_x)); c.recalculate_bonuses(); c.defense = float(val_x)
		"defense": c.defense = float(val_x)
		"vitesse": c.max_step_len = float(val_x); c.recalculate_bonuses()
		"effetattaque": c.attack_effect = int(float(val_x)) - 1; c.recalculate_bonuses()
		"parole": c.speech_enabled = int(float(val_x)) != 0
		"grade":
			var grade: int = int(float(val_x)) - 1
			var ppl_idx: int = sim.fiefs[c.fief_id].people_idx if c.fief_id < sim.fiefs.size() else 0
			sim.apply_people_monster(c, ppl_idx, grade)
		"race":
			var r_idx: int = clampi(int(float(val_x)) - 1, 0, GameDB.races.size() - 1)
			c.init_from_race(c.id, r_idx, c.female, c.fief_id, c.team_id)
			c.give_race_starting_equipment(true)
		"sexe":
			if not c.is_player:
				c.female = int(float(val_x)) != 0
		"fief":
			var fi: int = clampi(int(float(val_x)) - 1, 0, sim.fiefs.size() - 1)
			c.fief_id = fi
			c.team_id = sim.fiefs[fi].team_id
			if not c.is_player:
				sim.apply_people_monster(c, sim.fiefs[fi].people_idx, -1)
		"dansunchateau":
			var cs_i: int = clampi(int(float(val_x)) - 1, 0, sim.castles.size() - 1)
			var cs: VendettaBuilding = sim.castles[cs_i]
			var ep: Vector2 = cs.entry_world_pos(c.width, c.height)
			c.x = ep.x
			c.y = ep.y
			c.dir_x = ep.x
			c.dir_y = ep.y
			c.stop_action()
			if cs_i == c.fief_id:
				c.in_own_castle = true
			else:
				c.in_other_castle = true
		"argent":
			var base_g: float = float(val_x)
			var var_p: float = float(val_y)
			c.gold = base_g if var_p == 0.0 else (base_g * (1.0 - var_p / 100.0) + randf() * (base_g * var_p / 100.0))
		"ressource":
			var r_i: int = int(float(val_x))
			var qty: float = float(val_y)
			if r_i == 0:
				for j in range(GameDB.resources.size()):
					if bool(GameDB.resources[j].get("edible", false)) or bool(GameDB.resources[j].get("needed_build", false)):
						c.set_resource(j, qty)
			else:
				c.set_resource(r_i - 1, qty)
		"objet":
			var oi: int = int(float(val_x)) - 1
			if oi >= 0 and oi < GameDB.objects.size():
				c.add_inventory_item(oi, 1)
				c.equip_best_slot_from_inventory_item(oi)
		"equipe":
			c.team_id = int(float(val_x))


static func _apply_maison_prop(hi: int, prop: String, val_x: String, val_y: String, sim) -> void:
	var h: VendettaBuilding = sim.houses[hi]
	var owner: VendettaCharacter = sim.characters[hi]
	match prop:
		"type":
			var b_type: int = -1
			if val_x == "0":
				var candidates: Array[int] = []
				var f_age: int = sim.fiefs[owner.fief_id].age if owner.fief_id < sim.fiefs.size() else 0
				for bi in range(GameDB.buildings.size()):
					var bd: Dictionary = GameDB.buildings[bi]
					if int(bd.get("age", 1)) - 1 <= f_age and not bool(bd.get("emperor_only", false)) and int(bd.get("create_owner", -1)) < 0:
						candidates.append(bi)
				if not candidates.is_empty():
					b_type = candidates[randi() % candidates.size()]
			else:
				b_type = int(GameDB.building_id_map.get(val_x.strip_edges(), -1))
				if b_type < 0:
					b_type = clampi(int(float(val_x)) - 1, 0, GameDB.buildings.size() - 1)
			if b_type >= 0:
				var bd: Dictionary = GameDB.buildings[b_type]
				var pos: Vector2i = AIController.find_building_spot_near_castle(owner.fief_id, int(bd.get("width", 64)), int(bd.get("height", 64)), sim)
				if pos.x < 0:
					pos = Vector2i(200 + (hi % 10) * 80, 200 + (hi / 10) * 80)
				h.setup_type(b_type, hi, owner.fief_id, owner.team_id, pos.x, pos.y)
				h.set_hp(float(h.max_hp), sim)
		"position":
			h.x = int(float(val_x))
			h.y = int(float(val_y))
		"enfeu":
			h.set_hp(maxf(1.0, randf() * float(h.max_hp) * 0.45), sim)
		"stock":
			var pct: float = float(val_x) / 100.0
			if h.max_stock > 0.0:
				h.stock = floor(randf() * h.max_stock * pct)
				if h.is_factory and not h.crafted_object_stock.is_empty():
					var cnt: int = int(h.stock)
					h.stock = 0.0
					for _k in range(cnt):
						var s_i: int = randi() % h.crafted_object_stock.size()
						h.crafted_object_stock[s_i] += 1
						h.stock += 1.0


static func _apply_ressource_prop(ri: int, prop: String, val_x: String, val_y: String, sim) -> void:
	var rn: ResourceNode = sim.resources[ri]
	match prop:
		"type":
			rn.set_terrain_resource_type(maxi(0, int(float(val_x)) - 1))
		"position":
			rn.x = int(float(val_x))
			rn.y = int(float(val_y))
		"quantite":
			rn.qty = float(val_x)
