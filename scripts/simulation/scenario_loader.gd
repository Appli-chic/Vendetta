class_name ScenarioLoader
extends RefCounted
## Faithful port of ModScenario.Charger_Scenario (Vendetta III).
## Every line is lower-cased before parsing (so "Fief(i)_Nom" never matches the
## VB "Nom" case), X / Y keep their string nature (Y = "0" without a comma) and
## each "terrain_carre*" / "decor*" line re-runs Placer_Ressources, as in VB.

const INTERVAL_SOLDATS_X: int = 24
const INTERVAL_SOLDATS_Y: int = 24
const MAX_ESSAIS: int = 100000  # safety guard for Do/Loop Until searches


## VB implicit String -> Double conversion (lenient: leading number, else 0)
static func _num(s) -> float:
	var t: String = str(s).strip_edges()
	if t.is_valid_float():
		return float(t)
	var out: String = ""
	for ch in t:
		if ch in "0123456789.-+":
			out += ch
		else:
			break
	return float(out) if out.is_valid_float() else 0.0


static func _lng(s) -> int:
	return VB.clng(_num(s))


static func _bool(s) -> bool:
	var t: String = str(s).strip_edges().to_lower()
	if t == "true" or t == "vrai":
		return true
	return _num(t) != 0.0


## VB Val(): leading numeric part only
static func _val(s: String) -> float:
	return _num(s)


static func load_snr(res_path: String, sim, _hero_override: Dictionary = {}) -> bool:
	if not FileAccess.file_exists(res_path):
		push_error("ScenarioLoader: missing file " + res_path)
		return false
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return false
	var texte: String = f.get_as_text()
	f.close()
	var lignes: PackedStringArray = texte.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	if lignes.size() > 0 and lignes[lignes.size() - 1] == "":
		lignes.remove_at(lignes.size() - 1)

	var no_perso: int = int(sim.no_perso)
	var rangees: int = 1
	var choix_terrain: int = 0
	var mini_: int = 0
	var maxi_: int = 0
	var prop: String = ""
	var ai: AIController = sim.ai
	sim.age_speed_coef = float(VB.dget(GameDB.age_speeds, GameDB.default_age_speed_idx, {}).get("coef", 1.0))

	# VB places every resource again after each terrain or decor line; only the
	# last placement stays, so it is done once, before the next other line
	var ressources_a_placer: bool = false
	for brut in lignes:
		var temp: String = brut.to_lower()
		if ressources_a_placer and temp != "" and not temp.begins_with("#") and not temp.begins_with("terrain_") \
				and not temp.begins_with("choix_terrain") and not temp.begins_with("decor"):
			ressources_a_placer = false
			sim.placer_ressources()
		var p_eq: int = temp.find("=")
		if p_eq >= 0 and not temp.begins_with("#"):
			var x: String
			var y: String
			var p_virg: int = temp.find(",")
			if p_virg >= 0:
				x = temp.substr(p_eq + 1, p_virg - p_eq - 1)
				y = temp.substr(p_virg + 1)
			else:
				x = temp.substr(p_eq + 1)
				y = "0"
			var p_par: int = temp.find("(")
			if p_par >= 0:
				var p_fer: int = temp.find(")")
				var p_tiret: int = temp.find("-")
				if p_tiret >= 0 and p_tiret < p_fer:
					mini_ = int(_val(temp.substr(p_par + 1, p_tiret - p_par - 1))) - 1
					maxi_ = int(_val(temp.substr(p_tiret + 1, p_fer - p_tiret - 1))) - 1
				else:
					var contenu: String = temp.substr(p_par + 1, p_fer - p_par - 1)
					if contenu == "tous":
						mini_ = 0
						if temp.begins_with("fief"):
							maxi_ = sim.fiefs.size() - 1
						else:
							maxi_ = sim.characters.size() - 1
					else:
						mini_ = int(_val(contenu)) - 1
						maxi_ = mini_
			var p_us: int = temp.find("_")
			if p_us >= 0:
				prop = temp.substr(p_us + 1, p_eq - p_us - 1)
			var cle: String = temp.substr(0, p_eq)
			match cle:
				"nombre_fiefs":
					var n: int = _lng(x)
					sim.fiefs.clear()
					sim.castles.clear()
					for i in range(n):
						var fi := Fief.new()
						fi.init(i)
						sim.fiefs.append(fi)
						sim.castles.append(VendettaBuilding.new())
				"nombre_ressources":
					sim.resources.clear()
					for _i in range(_lng(x)):
						sim.resources.append(ResourceNode.new())
				"nombre_persos":
					var n: int = _lng(x)
					sim.characters.clear()
					sim.houses.clear()
					sim.effets_persos.clear()
					sim.effets_maisons.clear()
					for i in range(n):
						var p := VendettaCharacter.new()
						sim.characters.append(p)
						sim.effets_persos.append(VisualEffect.new())
					for i in range(n):
						sim.characters[i].init(i)
					for i in range(n):
						var h := VendettaBuilding.new()
						h.id = i
						h.numero = i
						sim.houses.append(h)
						sim.effets_maisons.append(VisualEffect.new())
				"monde_largeur":
					sim.world.width = _lng(x)
					sim.world.pixel_w = sim.world.width * sim.world.tile_w
				"monde_hauteur":
					sim.world.height = _lng(x)
					sim.world.pixel_h = sim.world.height * sim.world.tile_h
				"type_terrain":
					sim.world.world_preset_idx = _lng(x)
				"epoque":
					for fi in sim.fiefs:
						fi.age = _lng(x) - 1
				"rangees":
					rangees = _lng(x)
				"choix_terrain":
					choix_terrain = _lng(x)

			if temp.begins_with("terrain_carrevide"):
				var w: int = sim.world.width
				for i in range(mini_ + 1, _lng(x) + 1):
					_set_cat(sim, i + w * (maxi_ + 1), choix_terrain)
					_set_cat(sim, i + w * _lng(y), choix_terrain)
				for i in range(maxi_ + 1, _lng(y) + 1):
					_set_cat(sim, mini_ + 1 + w * i, choix_terrain)
					_set_cat(sim, _lng(x) + w * i, choix_terrain)
				ressources_a_placer = true
			if temp.begins_with("terrain_carreplein"):
				var w2: int = sim.world.width
				for i in range(mini_ + 1, _lng(x) + 1):
					for j in range(maxi_ + 1, _lng(y) + 1):
						_set_cat(sim, i + w2 * j, choix_terrain)
				ressources_a_placer = true
			if temp.begins_with("decor"):
				sim.decor_creer(mini_, _lng(x), _lng(y))
				ressources_a_placer = true
			if temp.begins_with("fief"):
				for i in range(mini_, maxi_ + 1):
					_prop_fief(sim, i, prop, x, y)
			if temp.begins_with("perso"):
				var xs: String = x
				var ys: String = y
				for i in range(mini_, maxi_ + 1):
					var r: Array = _prop_perso(sim, ai, i, mini_, prop, xs, ys, rangees, no_perso)
					xs = r[0]
					ys = r[1]
			if temp.begins_with("maison"):
				for i in range(mini_, maxi_ + 1):
					_prop_maison(sim, ai, i, prop, x)
			if temp.begins_with("ressource"):
				for i in range(mini_, maxi_ + 1):
					var rn: ResourceNode = sim.resources[i]
					match prop:
						"type":
							var tr: Dictionary = VB.dget(GameDB.terrain_resources, _lng(x) - 1, {})
							rn.resource_type = int(tr.get("resource_type", 0))
							rn.name = str(tr.get("name", ""))
							rn.appearance = _lng(x) - 1
						"position":
							rn.x = _lng(x)
							rn.y = _lng(y)
		else:
			match temp:
				"debut":
					sim.world.generate_procedural(choix_terrain)
					sim.placer_chateaux()
					sim.world.degager_chateaux(sim.castles)
					sim.placer_ressources()
					sim.ai.ia_init()
					var c0: VendettaBuilding = sim.castles[0]
					for p in sim.characters:
						p.x = VB.clng(VB.rnd() * (sim.world.width * sim.world.tile_w - c0.width))
						p.y = VB.clng(VB.rnd() * (sim.world.height * sim.world.tile_h - c0.height))
						p.arreter()
				"fin":
					sim.world.reformer_terrain()
	if ressources_a_placer:
		sim.placer_ressources()

	actualiser_infos_fiefs(sim)
	for p in sim.characters:
		if p.is_summon:
			var chef: VendettaCharacter = sim.characters[p.master_id]
			chef.soldiers_count += 1
			p.choose_ai = false
		if p.hp > p.get_max_vie():
			p.hp = p.get_max_vie()
		if p.energy > p.get_max_energie():
			p.energy = p.get_max_energie()
		if p.magic > p.get_max_magie():
			p.magic = p.get_max_magie()
		if p.morale > p.get_max_moral():
			p.morale = p.get_max_moral()
		if p.attack > p.get_max_attaque():
			p.attack = p.get_max_attaque()
		if p.defense > p.get_max_defense():
			p.defense = p.get_max_defense()
	return true


## ClsJeuMonde.Param_TerrainCategorie (Let) grows the array when needed
static func _set_cat(sim, i: int, v: int) -> void:
	if i < 0:
		return
	var w: WorldMap = sim.world
	if i > w.terrain_type.size() - 1:
		w.terrain_type.resize(i + 1)
		w.terrain_appearance.resize(i + 1)
	w.terrain_type[i] = v


static func _prop_fief(sim, i: int, prop: String, x: String, y: String) -> void:
	var fi: Fief = sim.fiefs[i]
	var c: VendettaBuilding = sim.castles[i]
	match prop:
		"peuple": fi.set_type_peuple(_lng(x) - 1)
		"equipe": fi.team_id = _lng(x)
		"epoque": fi.age = _lng(x) - 1
		"maxvie":
			c.max_hp = _lng(x)
			c.hp = _num(x)
		"vie": c.hp = _num(x)
		"ressources":
			for j in range(GameDB.resources.size()):
				if int(VB.res(j).get("age", 0)) <= fi.age:
					fi.set_ressource(j, _num(x))
		"position":
			c.x = _lng(x)
			c.y = _lng(y)


## Returns the (possibly modified) X / Y strings: "position" and "attaquerpersos"
## update them from one character to the next, as the VB loop does.
static func _prop_perso(sim, ai: AIController, i: int, mini_: int, prop: String, x: String, y: String, rangees: int, no_perso: int) -> Array:
	var p: VendettaCharacter = sim.characters[i]
	match prop:
		"ia": p.is_ai = _bool(x)
		"ia_equiper":
			if i != no_perso: p.equip_level = _lng(x)
		"ia_manger":
			if i != no_perso: p.ai_eat = _bool(x)
		"ia_pacifique":
			if i != no_perso: p.ai_pacific = _bool(x)
		"ia_temeraire":
			if i != no_perso: p.ai_reckless = _bool(x)
		"fichier_ia":
			if i != no_perso:
				p.ai_file = x
				p.choose_ai = true
		"fichier_iascript":
			if i != no_perso:
				p.ai_script_file = x
				p.choose_ai_script = true
		"position":
			p.x = _lng(x)
			p.y = _lng(y)
			p.dir_x = _lng(x)
			p.dir_y = _lng(y)
			y = str(_num(y) + INTERVAL_SOLDATS_Y)
			if rangees != 0 and (i - mini_ + 1) % rangees == 0:
				y = str(_num(y) - INTERVAL_SOLDATS_Y * rangees)
				x = str(_num(x) + INTERVAL_SOLDATS_X)
		"direction": p.aller_a(VB.clng(p.x + _num(x)), VB.clng(p.y + _num(y)))
		"allerchateau": p.aller_chateau(sim.castles[_lng(x) - 1], _lng(x) - 1)
		"allermaison": p.aller_maison(sim.houses[_lng(x) - 1])
		"attaquerperso": p.attaquer_perso(_lng(x) - 1)
		"attaquerpersos":
			p.attaquer_perso(_lng(x) - 1)
			x = str(_num(x) + 1)
		"attaquermaison": p.attaquer_maison(_lng(x) - 1)
		"attaquerchateau": p.attaquer_chateau(_lng(x) - 1)
		"nom":
			if i != no_perso and x.length() > 0:
				p.name = x.substr(0, 1).to_upper() + x.substr(1)
		"chef":
			p.master_id = _lng(x) - 1
			var chef: VendettaCharacter = sim.characters[p.master_id]
			p.master_offset_x = VB.clng(p.x - chef.x)
			p.master_offset_y = VB.clng(p.y - chef.y)
		"maxvie":
			p.max_hp = _lng(x)
			p.ajuster_bonus()
			p.hp = _num(x)
		"vie": p.hp = _num(x)
		"maxenergie":
			p.max_energy = _lng(x)
			p.ajuster_bonus()
			p.energy = _num(x)
		"energie": p.energy = _num(x)
		"maxmagie":
			p.max_magic = _lng(x)
			p.ajuster_bonus()
			p.magic = _num(x)
		"magie": p.magic = _num(x)
		"maxmoral":
			p.max_morale = _lng(x)
			p.ajuster_bonus()
			p.morale = _num(x)
		"moral": p.morale = _num(x)
		"maxattaque":
			p.max_attack = _lng(x)
			p.ajuster_bonus()
			p.attack = _num(x)
		"attaque": p.attack = _num(x)
		"maxdefense":
			p.max_defense = _lng(x)
			p.ajuster_bonus()
			p.defense = _num(x)
		"defense": p.defense = _num(x)
		"vitesse":
			p.base_step = _lng(x)
			p.ajuster_bonus()
		"effetattaque": p.attack_effect = _lng(x) - 1
		"parole": p.speech_enabled = _bool(x)
		"grade":
			sim.tirer_monstre_aleatoire(i, sim.fiefs[p.fief_id].people_idx, _lng(x) - 1)
			p.actualiser_bonus()
		"race":
			p.changer_race_personnage(_lng(x) - 1)
			p.actualiser_bonus()
		"sexe":
			if i != no_perso: p.female = _bool(x)
		"fief":
			p.fief_id = _lng(x) - 1
			p.team_id = sim.fiefs[p.fief_id].team_id
			if i != no_perso:
				sim.tirer_monstre_aleatoire(i, sim.fiefs[p.fief_id].people_idx)
			p.actualiser_bonus()
			p.set_attaque(p.get_max_attaque())
			p.set_defense(p.get_max_defense())
		"dansunchateau":
			var c: VendettaBuilding = sim.castles[_lng(x) - 1]
			p.x = VB.clng(c.x + c.width / 2.0 - p.width / 2.0 + c.entry_x)
			p.y = VB.clng(c.y + c.height / 2.0 - p.height / 2.0 + c.entry_y)
			if _lng(x) - 1 == p.fief_id:
				p.in_own_castle = true
			else:
				p.in_other_castle = true
			p.arreter()
		"argent":
			var xv: float = _num(x)
			var yv: float = _num(y)
			if yv == 0.0:
				p.set_argent(xv)
			else:
				var a: float = xv - xv * yv / 100.0
				p.set_argent(a + VB.rnd() * (xv * yv / 100.0))
		"ressource":
			if _num(x) == 0.0:
				var ep: int = sim.fiefs[p.fief_id].age
				var bt: int = sim.houses[i].building_type
				for j in range(GameDB.resources.size()):
					if Alliages.est_materiau(j) or (Peche.est_poisson(j) and not Peche.il_y_en_a(sim)):
						continue
					var mp: int = ai._bat_mp(bt)
					var rj: Dictionary = VB.res(j)
					if (bool(rj.get("edible", false)) or bool(rj.get("needed_build", false)) or mp == j) \
							and int(rj.get("age", 0)) <= ep:
						p.set_ressource(j, p.get_ressource(j) + VB.rnd() * _num(y))
			else:
				p.set_ressource(_lng(x) - 1, _num(y))
		"objet":
			var n: int = 1 if _num(y) == 0.0 else _lng(y)
			for _j in range(n):
				p.objet_ajouter_inventaire(_lng(x) - 1, true)
		"equipement":
			for _j in range(_lng(x) + 1):
				_perso_tirer_equipement_hasard(p, _num(y))
	return [x, y]


static func _prop_maison(sim, ai: AIController, i: int, prop: String, x: String) -> void:
	var h: VendettaBuilding = sim.houses[i]
	match prop:
		"type":
			var yb: int = 0
			if _num(x) == 0.0:
				var nb: int = int(GameDB.building_id_map[Peche.PECHERIE])   # the VB ones: they come before the fishing hut
				var ep: int = sim.fiefs[sim.characters[i].fief_id].age
				for _e in range(MAX_ESSAIS):
					yb = VB.vint(VB.rnd() * (nb - 1)) + 1
					var bd: Dictionary = VB.bat(yb - 1)
					if int(bd.get("age", 0)) - 1 <= ep and not bool(bd.get("emperor_only", false)) \
							and not (int(bd.get("create_owner", -1)) > 0):
						break
				yb -= 1
			else:
				yb = int(GameDB.building_id_map.get(x.strip_edges(), -1))
			if yb < 0:
				return  # VB: Batiment_Numero = -1 makes Creer fail
			var res: Array = [false, 0, 0]
			for _e in range(MAX_ESSAIS):
				res = ai.trouver_emplacement_maison(i, yb)
				if bool(res[0]):
					break
			h.creer(int(res[1]), int(res[2]), yb, i)
			sim.characters[i].arreter()
			h.set_vie(float(h.max_hp))
		"position":
			pass  # handled below with Y
		"enfeu":
			h.set_vie(float(VB.clng(VB.rnd() * h.max_hp * 0.45)))
		"stock":
			if h.max_stock > 0:
				h.set_stock(float(VB.vint(VB.rnd() * h.max_stock * _num(x) / 100.0)))
				if h.is_factory:
					var borne: int = VB.clng(h.get_stock())
					for _j in range(borne):
						var k: int = VB.vint(VB.rnd() * (h.nombre_stock_objet() + 1))
						h.set_stock(h.get_stock() - 1.0)
						h.set_stock_objets(k, h.get_stock_objets(k) + 1.0)


## Perso_Tirer_Equipement_Hasard
static func _perso_tirer_equipement_hasard(p: VendettaCharacter, chance: float) -> void:
	if VB.rnd() < chance / 100.0:
		var xo: int = 0
		for _e in range(MAX_ESSAIS):
			xo = VB.vint(VB.rnd() * (GameDB.nb_objets_base - 1))
			if not bool(VB.of(xo, "secret", false)):
				break
		p.objet_ajouter_inventaire(xo, true)


## Actualiser_Infos_Fiefs
static func actualiser_infos_fiefs(sim) -> void:
	for i in range(sim.fiefs.size()):
		var fi: Fief = sim.fiefs[i]
		fi.citizen_count = 0
		fi.dead_count = 0
		for p in sim.characters:
			if p.fief_id == i and not p.is_summon:
				fi.citizen_count += 1
				if not p.alive:
					fi.dead_count += 1
