extends Node
## Central database loading all Vendetta INI definitions, localized strings,
## AI scripts, pre-made maps, scenarios, campaigns, and asset paths.

const DONNEES_DIR: String = "res://data/donnees/"
const ASSET_INDEX_PATH: String = "res://data/asset_index.json"

var is_loaded: bool = false
var lang_idx: int = 0  # 0 = Français, 1 = English
var lang_dir: String = "Francais/"
var lang_suffix: String = "FR"

var asset_index: Dictionary = {}
var _images_map: Dictionary = {}  # lower rel path (with/without ext) -> res:// path
var _sounds_map: Dictionary = {}  # lower filename -> res:// path
var _music_map: Dictionary = {}   # lower category -> Array[res://]
var _ias_map: Dictionary = {}     # lower rel path -> res:// path

# Core parameter arrays (0-based indices!)
var races: Array[Dictionary] = []
var playable_race_indices: Array[int] = []
var jouer_toutes_races: bool = false   # Parametres_Races.ini JouerToutesLesRaces
var common_treasures: Array[int] = []
var treasure_tiers: Array[Dictionary] = []  # Tresors.ini: { name, min_value }
var chance_random_race: float = 0.3

var peoples: Array[Dictionary] = []
var resources: Array[Dictionary] = []
var terrain_resources: Array[Dictionary] = []
var buildings: Array[Dictionary] = []
var building_id_map: Dictionary = {}  # id_str -> 0-based index
var buildings_sorted: Array[int] = []

var object_skills: Array[Dictionary] = []
var object_skill_id_map: Dictionary = {}
var objects: Array[Dictionary] = []
var nb_objets_base: int = 0        # those of the data files; the epic ones follow (see Epiques)

var resistances: Array[Dictionary] = []
var statuses: Array[Dictionary] = []
var res_default: float = 1.0
var res_min: float = 0.2
var res_max: float = 3.0

var effects: Array[Dictionary] = []
var global_effects: Dictionary = {}  # click, fire, building_destroy, castle_destroy, new_obj, etc.

var decors: Array[Dictionary] = []
var services: Array[Dictionary] = []
var special_skills: Array[String] = []

var terrains: Array[Dictionary] = []
var world_presets: Array[Dictionary] = []
var tile_w: int = 16
var tile_h: int = 16
var terrain_anim_steps: int = 3
var world_sizes: Array[Dictionary] = []
var resource_multipliers: Array[Dictionary] = []
var default_size_idx: int = 2
var default_terrain_idx: int = 1
var default_resource_mult_idx: int = 1

var fief_ages: Array[Dictionary] = []
var num_official_ages: int = 5
var starting_resources: Array[Dictionary] = []
var age_speeds: Array[Dictionary] = []
var default_age_speed_idx: int = 2

var persos_cfg: Dictionary = {}
var combat_cfg: Dictionary = {}
var time_cfg: Dictionary = {}
var cartes_cfg: Dictionary = {}
var names_m: Array[String] = []
var names_f: Array[String] = []
var comments: Dictionary = {}  # category_1based (0-based idx) -> Array[String]
var messages_cfg: Dictionary = {}
var ui_strings: Dictionary = {}  # lower_key -> String
var interface_strings: Dictionary = {}  # lower_key -> String
var fenetres_strings: Dictionary = {}  # lower_key -> String
var messages_strings: Dictionary = {}  # lower_key -> String
var action_messages: Array[String] = []  # 22 entries (MessageAction1..22)
var deplacement_tooltips: Array[String] = []  # 23 entries
var infos_tooltips: Array[String] = []  # 9 entries
var menu_tooltips: Array[String] = []  # 2 entries
var tips_list: Array[String] = []
var afficher_projectiles: bool = true  # Jeu.ini AfficherProjectiles (read at launch)  # Info_Conseils.txt tips

var ai_scripts: Dictionary = {}  # lower_rel_name -> AIScript (loaded on demand or dict)
var ai_player_list: Array[String] = []  # root IAs/*.ia
var premade_maps: Array[String] = []
var scenarios_list: Dictionary = {}
var campaigns_list: Dictionary = {}

var _appearance_dir_cache: Dictionary = {}  # lower dir -> Array[String] of filenames


func _ready() -> void:
	_load_asset_index()
	var initial_lang: int = 0
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		var st_v: Variant = sm.get("settings")
		if st_v is Dictionary:
			initial_lang = int((st_v as Dictionary).get("language", 0))
	load_all(initial_lang)


func _load_asset_index() -> void:
	if not FileAccess.file_exists(ASSET_INDEX_PATH):
		push_error("GameDB: missing " + ASSET_INDEX_PATH)
		return
	var f := FileAccess.open(ASSET_INDEX_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("GameDB: invalid asset_index.json")
		return
	asset_index = parsed
	_images_map.clear()
	var imgs: Dictionary = asset_index.get("images", {})
	for k in imgs.keys():
		var kl: String = str(k).to_lower()
		var val: String = str(imgs[k])
		_images_map[kl] = val
		_images_map[kl.get_basename()] = val
	_sounds_map = asset_index.get("sounds", {})
	_music_map = asset_index.get("music", {})
	_ias_map = asset_index.get("ias", {})
	premade_maps.clear()
	for m in asset_index.get("maps", []):
		premade_maps.append(str(m))
	scenarios_list = asset_index.get("scenarios", {})
	campaigns_list = asset_index.get("campaigns", {})
	_build_appearance_dir_cache()


func _build_appearance_dir_cache() -> void:
	_appearance_dir_cache.clear()
	var imgs: Dictionary = asset_index.get("images", {})
	for k in imgs.keys():
		var kl: String = str(k).to_lower()
		if kl.begins_with("apparences/") or kl.begins_with("persos/"):
			var parts: PackedStringArray = str(k).split("/")
			if parts.size() >= 2:
				var dir_part: String = "/".join(parts.slice(0, parts.size() - 1)).to_lower()
				if not _appearance_dir_cache.has(dir_part):
					_appearance_dir_cache[dir_part] = []
				var arr: Array = _appearance_dir_cache[dir_part]
				arr.append(parts[parts.size() - 1])
	for dk in _appearance_dir_cache.keys():
		var arr: Array = _appearance_dir_cache[dk]
		arr.sort()


func set_language(new_lang: int) -> void:
	var clamped: int = clampi(new_lang, 0, 1)
	if is_loaded and clamped == lang_idx:
		return
	load_all(clamped)


func load_all(p_lang_idx: int = 0) -> void:
	lang_idx = clampi(p_lang_idx, 0, 1)
	if lang_idx == 0:
		lang_dir = "Francais/"
		lang_suffix = "FR"
	else:
		lang_dir = "English/"
		lang_suffix = "EN"

	afficher_projectiles = VendettaIni.load_file(DONNEES_DIR + "Jeu.ini").get_bool("Jeu", "AfficherProjectiles", true)
	_load_persos_cfg()
	_load_combat_cfg()
	_load_time_cfg()
	_load_cartes_cfg()
	_load_resistances()
	_load_special_skills()
	_load_services()
	_load_resources()
	_load_object_skills()
	_load_peoples()
	_load_buildings()
	_load_objects()
	_load_races()
	_load_effects()
	_load_decors()
	_load_terrains()
	_load_partie_cfg()
	_load_fief_ages()
	_load_treasure_tiers()
	_load_names()
	_load_comments()
	_load_messages_and_ui()
	_apply_english_overlays()
	_postprocess_all()
	nb_objets_base = objects.size()
	Epiques.creer()
	Alliages.creer()
	_load_ai_list()
	is_loaded = true


# ---------- Asset Resolution ----------
func resolve_image(rel_path: String) -> String:
	if rel_path.is_empty():
		return ""
	var norm: String = rel_path.replace("\\", "/").strip_edges()
	while norm.begins_with("./") or norm.begins_with("/"):
		norm = norm.substr(1) if norm.begins_with("/") else norm.substr(2)
	if norm.to_lower().begins_with("images/"):
		norm = norm.substr(7)
	var low: String = norm.to_lower()
	if _images_map.has(low):
		return str(_images_map[low])
	var no_ext: String = low.get_basename()
	if _images_map.has(no_ext):
		return str(_images_map[no_ext])
	return ""


func resolve_sound(filename: String) -> String:
	var low: String = filename.get_file().to_lower()
	return str(_sounds_map.get(low, ""))


func get_click_sound() -> String:
	var idx: int = int(global_effects.get("click", 37))
	if idx >= 0 and idx < effects.size():
		var snd: String = str(effects[idx].get("sound", ""))
		if not snd.is_empty():
			return snd
	return "032-Switch01.wav"


func list_music(category: String) -> Array:
	return _music_map.get(category.to_lower(), [])


func resolve_ia(rel_path: String) -> String:
	var norm: String = rel_path.replace("\\", "/").strip_edges().to_lower()
	if _ias_map.has(norm):
		return str(_ias_map[norm])
	var fname: String = norm.get_file()
	for k in _ias_map.keys():
		if str(k).get_file() == fname:
			return str(_ias_map[k])
	return ""


func list_appearance_files(sub_dir: String) -> Array[String]:
	var norm: String = sub_dir.replace("\\", "/").strip_edges().to_lower()
	if not norm.begins_with("apparences/") and not norm.begins_with("persos/"):
		norm = "apparences/" + norm
	var out: Array[String] = []
	for item in _appearance_dir_cache.get(norm, []):
		out.append(str(item))
	return out


func get_scenario_path(scen_name: String) -> String:
	var folder: String = "Francais" if lang_idx == 0 else "English"
	return "res://data/sauvegardes/Scenarios/%s/%s.snr" % [folder, scen_name]


func get_campaign_mission_path(camp_name: String, mission_name: String) -> String:
	var folder: String = "Francais" if lang_idx == 0 else "English"
	return "res://data/sauvegardes/Campagnes/%s/%s/%s.snr" % [folder, camp_name, mission_name]


func get_map_dir(map_name: String) -> String:
	return "res://data/cartes/%s/" % map_name


# ---------- Localized text helper ----------
func tr_ui(key: String, fallback: String = "") -> String:
	var k: String = key.to_lower()
	if ui_strings.has(k):
		return str(ui_strings[k])
	return fallback if not fallback.is_empty() else key


func tr_iface(key: String, fallback: String = "") -> String:
	var k: String = key.to_lower()
	if interface_strings.has(k):
		return str(interface_strings[k])
	return tr_ui(key, fallback)


func tr_fen(key: String, fallback: String = "") -> String:
	var k: String = key.to_lower()
	if fenetres_strings.has(k):
		return str(fenetres_strings[k])
	return tr_ui(key, fallback)


func get_random_tip() -> String:
	if tips_list.is_empty():
		return ""
	return tips_list[randi() % tips_list.size()]


func get_loading_images() -> Array[String]:
	var out: Array[String] = []
	var imgs: Dictionary = asset_index.get("images", {})
	for k in imgs.keys():
		var ks: String = str(k)
		if ks.to_lower().begins_with("chargement/"):
			out.append(ks.get_basename())
	out.sort()
	return out


## Objet_NomEffet
func get_object_effect_name(obj_idx: int, female: bool) -> String:
	if obj_idx < 0 or obj_idx >= objects.size():
		return ""
	return str(objects[obj_idx].get("effect_name_f" if female else "effect_name_m", ""))


func get_comment(cat_idx: int) -> String:
	var arr: Array = comments.get(cat_idx, [])
	if arr.is_empty():
		return ""
	return str(arr[randi() % arr.size()])


# ---------- Helpers ----------
static func _parse_rel_idx(raw: String, total_count: int, cur_idx: int = 0) -> int:
	var s: String = raw.strip_edges()
	if s.is_empty():
		return -1
	if s == "+" or s == "-":
		return total_count - 1
	if s.begins_with("+"):
		return total_count - 1 + int(float(s.substr(1)))
	if s.begins_with("-"):
		return total_count - 1 - int(float(s.substr(1)))
	return int(float(s)) - 1


static func _parse_rel_obj_idx(raw: String, cur_idx: int) -> int:
	var s: String = raw.strip_edges()
	if s.is_empty():
		return -1
	if s.begins_with("+"):
		return cur_idx + int(float(s.substr(1)))
	if s.begins_with("-"):
		return cur_idx - int(float(s.substr(1)))
	return int(float(s)) - 1


# ---------- INI Loaders ----------
func _load_persos_cfg() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Persos.ini")
	persos_cfg = {
		"buy_multiplier": ini.get_float("Transactions", "CoefficientAchat", 2.0),
		"default_w": ini.get_int("Personnages", "PersosLargeurDefaut", 24),
		"default_h": ini.get_int("Personnages", "PersosHauteurDefaut", 32),
		"max_hp": ini.get_int("Personnages", "PersosMaxVie", 20),
		"max_energy": ini.get_int("Personnages", "PersosMaxEnergie", 20),
		"max_magic": ini.get_int("Personnages", "PersosMaxMagie", 20),
		"max_morale": ini.get_int("Personnages", "PersosMaxMoral", 20),
		"start_special_lvl": ini.get_int("Personnages", "PersosNiveauSpecialesDepart", 20),
		"max_resources": ini.get_int("Personnages", "PersosMaxRessources", 20),
		"start_service_lvl": ini.get_int("Personnages", "PersosNiveauServicesDepart", 20),
		"start_object_lvl": ini.get_int("Personnages", "PersosNiveauObjetsDepart", 20),
		"attack": ini.get_int("Personnages", "PersosAttaque", 20),
		"attack_range": ini.get_int("Personnages", "PersosPorteeAttaque", 0),
		"defense": ini.get_int("Personnages", "PersosDefense", 20),
		"speed": ini.get_int("Personnages", "PersosVitesse", 4),
		"acceleration": ini.get_int("Personnages", "PersosAcceleration", 1),
		"equip_slots": ini.get_int("Personnages", "PersosNombreObjetsEquipes", 11),
		"inv_slots": ini.get_int("Personnages", "PersosNombreObjetsInventaire", 32),
		"house_inv_slots": ini.get_int("Personnages", "PersosNombreObjetsInventaireMaison", 32),
	}


func _load_combat_cfg() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Combat.ini")
	combat_cfg = {
		"coef_dmg_char": ini.get_float("Combat", "CoefDegatPerso", 0.5),
		"coef_dmg_bldg": ini.get_float("Combat", "CoefDegatBatiment", 1.0),
		"stun_ticks": ini.get_int("Combat", "DureeImmobilisation", 0),
		"crit_chance": ini.get_float("Combat", "ChanceCoupCritique", 0.05),
		"crit_dmg_coef": ini.get_float("Combat", "CoefDegatCoupCritique", 1.0),
		"fumble_chance": ini.get_float("Combat", "ChanceEchecCritique", 0.05),
		"fumble_atk_loss": ini.get_float("Combat", "PerteEchecCritique", 20.0),
		"max_dmg_bldg": ini.get_float("Combat", "MaxDegatBatiment", 20.0),
		"loot_gold_char": ini.get_float("Combat", "CoefPillageArgentPersoMort", 0.25),
		"loot_res_char": ini.get_float("Combat", "CoefPillageRessourcesPersoMort", 0.25),
		"loot_obj_char": ini.get_float("Combat", "CoefPillageObjetsPersoMort", 0.25),
		"loot_obj_destroy": ini.get_float("Combat", "CoefDestructionObjets", 0.5),
		"loot_gold_house": ini.get_float("Combat", "CoefPillageArgentMaison", 0.5),
		"loot_res_house": ini.get_float("Combat", "CoefPillageRessourcesMaison", 0.5),
		"loot_obj_house": ini.get_float("Combat", "CoefPillageObjetsMaison", 0.5),
		"show_dmg": ini.get_bool("Degats", "AfficherDegats", true),
	}


func _load_time_cfg() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Temps.ini")
	var periods: Array[Dictionary] = []
	var n: int = ini.get_int("Temps", "NombreTemps", 0)
	for i in range(1, n + 1):
		var sec: String = "Temp_%d" % i
		periods.append({
			"start_hour": ini.get_int(sec, "Debut", 0),
			"visible": ini.get_bool(sec, "Afficher", false),
			"image": ini.get_str(sec, "Image", ""),
		})
	time_cfg = {
		"enabled_default": ini.get_bool("Temps", "Afficher", false),
		"start_hour": ini.get_float("Temps", "JourneeDebut", 9.0),
		"hour_speed": ini.get_float("Temps", "JourneeVitesse", 0.08),
		"periods": periods,
	}


func _load_cartes_cfg() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Cartes.ini")
	var t_colors: Array[Dictionary] = []
	var nt: int = ini.get_int("Cartes", "NombreTypesTerrains", 12)
	for i in range(1, nt + 1):
		var sec: String = "Terrain_%d" % i
		t_colors.append({
			"r": ini.get_int(sec, "R", 0),
			"g": ini.get_int(sec, "V", 0),
			"b": ini.get_int(sec, "B", 0),
			"terrain_idx": i - 1,
		})
	var r_colors: Array[Dictionary] = []
	var nr: int = ini.get_int("Cartes", "NombreTypesRessources", 8)
	for i in range(1, nr + 1):
		var sec: String = "Ressource_%d" % i
		r_colors.append({
			"r": ini.get_int(sec, "R", 0),
			"g": ini.get_int(sec, "V", 0),
			"b": ini.get_int(sec, "B", 0),
			"terrain_res_idx": i - 1,
		})
	cartes_cfg = {
		"terrain_colors": t_colors,
		"resource_colors": r_colors,
	}


func _load_resistances() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Resistances.ini")
	res_default = ini.get_float("Resistances", "Defaut", 1.0)
	res_min = ini.get_float("Resistances", "Minimum", 0.2)
	res_max = ini.get_float("Resistances", "Maximum", 3.0)
	resistances.clear()
	statuses.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Resistance_"):
			resistances.append({
				"name": ini.get_str(sec, "Nom", ""),
				"full_name": ini.get_str(sec, "NomComplet", ""),
				"attack_name": ini.get_str(sec, "Attaque", ""),
				"abbr": ini.get_str(sec, "Abreviation", ""),
			})
		elif sec.begins_with("Statut_"):
			var rmap: Dictionary = {}
			var idx_map: Dictionary = ini.get_indexed_map(sec, "Resistance")
			for k in idx_map.keys():
				rmap[int(k) - 1] = float(str(idx_map[k]).replace(",", "."))
			var idx_map2: Dictionary = ini.get_indexed_map(sec, "Resistances")
			for k in idx_map2.keys():
				rmap[int(k) - 1] = float(str(idx_map2[k]).replace(",", "."))
			statuses.append({"name": ini.get_str(sec, "Nom", ""), "resistances": rmap})


func _load_special_skills() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Competences_Speciales.ini")
	special_skills.clear()
	var n: int = ini.get_int("Competences_Speciales", "NombreCompetencesSpeciales", 4)
	for i in range(1, n + 1):
		special_skills.append(ini.get_str("Competences_Speciales", "CompetencesSpeciales%d" % i, "Skill %d" % i))


func _load_services() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Services.ini")
	services.clear()
	var n: int = ini.get_int("Services", "NombreServices", 0)
	for i in range(1, n + 1):
		var sec: String = "Service_%d" % i
		services.append({
			"name": ini.get_str(sec, "Nom", ""),
			"description": ini.get_str(sec, "Description", "").replace("#", "\n"),
			"craft_speed": ini.get_float(sec, "VitesseCreation", 0.0),
			"raw_material": ini.get_int(sec, "TypeMatierePremiere", 0) - 1,
			"raw_qty": ini.get_float(sec, "QuantiteMatierePremiere", 1.0),
			"price": ini.get_float(sec, "Prix", 0.0),
			"coefficient": ini.get_float(sec, "Coefficient", 0.0),
			"skill_name": ini.get_str(sec, "NomCompetence", ""),
			"effect": ini.get_int(sec, "Effet", 0) - 1,
			"xp_coef": ini.get_float(sec, "CoefExp", 0.0),
		})


func _load_resources() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Ressources.ini")
	resources.clear()
	terrain_resources.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Ressource_"):
			var idx: int = int(sec.substr(10)) - 1
			while resources.size() <= idx:
				resources.append({})
			resources[idx] = {
				"name": ini.get_str(sec, "Nom", ""),
				"skill_name": ini.get_str(sec, "NomCompetence", ""),
				"image": ini.get_str(sec, "Image", ""),
				"extract_speed": ini.get_float(sec, "VitesseExtraction", 1.0),
				"raw_material": ini.get_int(sec, "TypeMatierePremiere", 0) - 1,
				"raw_qty": ini.get_float(sec, "QuantiteMatierePremiere", 1.0),
				"sell_price": ini.get_float(sec, "PrixVente", 1.0),
				"needed_build": ini.get_bool(sec, "NecessairePourConstruire", false),
				"needed_attack": ini.get_bool(sec, "NecessairePourAttaquer", false),
				"harvestable": ini.get_bool(sec, "Recoltable", false),
				"terrain_res_type": ini.get_int(sec, "TypeTerrainRessource", 0),
				"edible": ini.get_bool(sec, "Mangeable", false),
				"gain_hp": ini.get_float(sec, "GainVie", 0.0),
				"gain_energy": ini.get_float(sec, "GainEnergie", 0.0),
				"gain_magic": ini.get_float(sec, "GainMagie", 0.0),
				"gain_morale": ini.get_float(sec, "GainMoral", 0.0),
				"well_fed": ini.get_float(sec, "BienNourri", 0.0),
				"raw_materials": [],
				"age": ini.get_int(sec, "Epoque", 1) - 1,
			}
			# several raw materials (not in VB); the first is also raw_material
			var mats: Dictionary = ini.get_indexed_map(sec, "MatieresPremieres")
			for k in mats:
				(resources[idx]["raw_materials"] as Array).append([int(k) - 1, float(str(mats[k]))])
			if not mats.is_empty():
				resources[idx]["raw_material"] = resources[idx]["raw_materials"][0][0]
				resources[idx]["raw_qty"] = resources[idx]["raw_materials"][0][1]
		elif sec.begins_with("TerrainRessource_"):
			var idx: int = int(sec.substr(17)) - 1
			while terrain_resources.size() <= idx:
				terrain_resources.append({})
			terrain_resources[idx] = {
				"name": ini.get_str(sec, "Nom", ""),
				"resource_type": ini.get_int(sec, "TypeRessource", 1) - 1,
				"qty": ini.get_float(sec, "Quantite", 100.0),
			}


func _load_object_skills() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_CompetencesObjets.ini")
	object_skills.clear()
	object_skill_id_map.clear()
	for sec in ini.sections_order:
		if sec.begins_with("CompetenceObjet_"):
			var key_id: String = sec.substr(16)
			var explicit_id: String = ini.get_str(sec, "ID", key_id)
			var idx: int = object_skills.size()
			object_skill_id_map[explicit_id] = idx
			object_skill_id_map[key_id] = idx
			var nm: String = ini.get_str(sec, "Nom" + lang_suffix, "")
			if nm.is_empty():
				nm = ini.get_str(sec, "Nom", "Skill %d" % (idx + 1))
			object_skills.append({
				"id": explicit_id,
				"sav_perso": ini.get_str(sec, "SAVPerso", ""),
				"list_order": ini.get_int(sec, "NoListe", idx + 1) - 1,
				"name": nm,
			})


func _load_peoples() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Peuples.ini")
	peoples.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Peuple_"):
			var idx: int = int(sec.substr(7)) - 1
			while peoples.size() <= idx:
				peoples.append({})
			var nm_m: int = ini.get_int(sec, "NombreMonstres", 0)
			var m_idx_map: Dictionary = ini.get_indexed_map(sec, "MonstreIndice")
			var m_ch_map: Dictionary = ini.get_indexed_map(sec, "MonstreChance")
			var m_ia_map: Dictionary = ini.get_indexed_map(sec, "MonstreFichierIA")
			var monsters: Array[Dictionary] = []
			for j in range(1, nm_m + 1):
				monsters.append({
					"race_idx": int(float(str(m_idx_map.get(j, "1")))) - 1,
					"chance": float(str(m_ch_map.get(j, "0.5")).replace(",", ".")),
					"ia_file": str(m_ia_map.get(j, "")),
				})
			peoples[idx] = {
				"name": ini.get_str(sec, "Nom", ""),
				"image": ini.get_str(sec, "Image", ""),
				"castle_name": ini.get_str(sec, "NomChateau", "Château"),
				"castle_max_hp": ini.get_int(sec, "ChateauMaxVie", 2000),
				"castle_w": ini.get_int(sec, "ChateauLargeur", 128),
				"castle_h": ini.get_int(sec, "ChateauHauteur", 128),
				"castle_entry_x": ini.get_int(sec, "ChateauEntreePositionX", 0),
				"castle_entry_y": ini.get_int(sec, "ChateauEntreePositionY", 0),
				"monsters": monsters,
			}


func _load_buildings() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Batiments.ini")
	buildings.clear()
	building_id_map.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Batiment_"):
			var key_id: String = sec.substr(9)
			var explicit_id: String = ini.get_str(sec, "ID", key_id)
			var idx: int = buildings.size()
			building_id_map[explicit_id] = idx
			building_id_map[key_id] = idx

			var nm: String = ini.get_str(sec, "Nom" + lang_suffix, "")
			if nm.is_empty():
				nm = ini.get_str(sec, "Nom", "")
			var desc: String = ini.get_str(sec, "Description" + lang_suffix, "")
			if desc.is_empty():
				desc = ini.get_str(sec, "Description", "")
			var jm: String = ini.get_str(sec, "MetierM" + lang_suffix, "")
			if jm.is_empty():
				jm = ini.get_str(sec, "MetierM", ini.get_str(sec, "Metier" + lang_suffix, ""))
			var jf: String = ini.get_str(sec, "MetierF" + lang_suffix, "")
			if jf.is_empty():
				jf = ini.get_str(sec, "MetierF", jm)

			var pr_res: Dictionary = {}
			var pr_map: Dictionary = ini.get_indexed_map(sec, "PrixRessources")
			for k in pr_map.keys():
				pr_res[int(k) - 1] = int(float(str(pr_map[k])))

			var crafted_objs: Array[int] = []
			var n_co: int = ini.get_int(sec, "NombreObjetsfabriques", 0)
			var co_map: Dictionary = ini.get_indexed_map(sec, "ObjetsFabriques")
			for j in range(1, n_co + 1):
				if co_map.has(j):
					crafted_objs.append(int(float(str(co_map[j]))) - 1)

			var img: String = ini.get_str(sec, "Image", nm)
			var img_btn: String = ini.get_str(sec, "ImageBouton", img)
			var c_owner_raw: String = ini.get_str(sec, "CreerProprietaire", "")

			buildings.append({
				"id": explicit_id,
				"name": nm,
				"female": ini.get_bool(sec, "Feminin" + lang_suffix, ini.get_bool(sec, "Feminin", false)),
				"image": img,
				"image_btn": img_btn,
				"job_m": jm,
				"job_f": jf,
				"description": desc,
				"emperor_only": ini.get_bool(sec, "Empereur", false),
				"limit": ini.get_int(sec, "Limite", 0),
				"create_owner_raw": c_owner_raw,
				"create_owner": -1,
				"gain_object": ini.get_int(sec, "GainObjet", 0) - 1,
				"lose_object": ini.get_int(sec, "PerteObjet", 0) - 1,
				"can_shoot": ini.get_bool(sec, "Tir", false),
				"is_market": ini.get_bool(sec, "Marche", false),
				"total_price": ini.get_int(sec, "Prix", 0),
				"price_gold": ini.get_int(sec, "PrixArgent", 0),
				"price_resources": pr_res,
				"max_hp": ini.get_int(sec, "MaxVie", 500),
				"build_speed_coef": ini.get_float(sec, "CoefVitesseConstruction", 1.0),
				"crafted_resource": ini.get_int(sec, "RessourceFabrique", 0) - 1,
				"crafted_objects": crafted_objs,
				"is_shop": ini.get_bool(sec, "Magasin", false),
				"is_factory": ini.get_bool(sec, "Fabrique", false),
				"service": ini.get_int(sec, "Service", 0),
				"max_stock": ini.get_float(sec, "MaxStock", 0.0),
				"level": ini.get_int(sec, "Niveau", 0),
				"age": ini.get_int(sec, "NoEpoque", 1),
				"width": ini.get_int(sec, "Largeur", 64),
				"height": ini.get_int(sec, "Hauteur", 64),
				"entry_x": ini.get_int(sec, "EntreePositionX", 0),
				"entry_y": ini.get_int(sec, "EntreePositionY", 0),
				"build_stages": ini.get_int(sec, "NombreEtapeFabrication", 5),
				"anim_frames": maxi(1, ini.get_int(sec, "NombreEtapeAnimation", 1)),
				"playable": true,
			})


func _load_objects() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Objets.ini")
	objects.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Objet_"):
			var key_part: String = sec.substr(6)
			var idx: int = objects.size() if key_part == "+" else (int(key_part) - 1)
			while objects.size() <= idx:
				objects.append({})

			var nm: String = ini.get_str(sec, "Nom" + lang_suffix, "")
			if nm.is_empty():
				nm = ini.get_str(sec, "Nom", "")
			var nm_pl: String = ini.get_str(sec, "NomPluriel" + lang_suffix, "")
			if nm_pl.is_empty():
				nm_pl = ini.get_str(sec, "NomPluriel", nm)
			var desc: String = ini.get_str(sec, "Description" + lang_suffix, "")
			if desc.is_empty():
				desc = ini.get_str(sec, "Description", "")

			var eff_m: String = ini.get_str(sec, "NomEffetM" + lang_suffix, "")
			if eff_m.is_empty():
				eff_m = ini.get_str(sec, "NomEffetM", ini.get_str(sec, "NomEffet" + lang_suffix, ini.get_str(sec, "NomEffet", nm)))
			var eff_f: String = ini.get_str(sec, "NomEffetF" + lang_suffix, "")
			if eff_f.is_empty():
				eff_f = ini.get_str(sec, "NomEffetF", eff_m)
			# VB Objets.NomEffetM stays "" when no NomEffet key names the effect
			var eff_raw: String = ""
			for cle_effet in ["NomEffet", "NomEffetM", "NomEffet" + lang_suffix, "NomEffetM" + lang_suffix]:
				if ini.has_key(sec, cle_effet):
					eff_raw = eff_m

			var pr_res: Dictionary = {}
			var pr_map: Dictionary = ini.get_indexed_map(sec, "PrixRessources")
			for k in pr_map.keys():
				pr_res[int(k) - 1] = int(float(str(pr_map[k])))

			var b_res: Dictionary = {}
			var br_map: Dictionary = ini.get_indexed_map(sec, "BonusResistance")
			for k in br_map.keys():
				b_res[int(k) - 1] = float(str(br_map[k]).replace(",", "."))

			var b_spec: Dictionary = {}
			var bs_map: Dictionary = ini.get_indexed_map(sec, "BonusCompetencesSpeciales")
			for k in bs_map.keys():
				b_spec[int(k) - 1] = int(float(str(bs_map[k])))

			var b_res_sk: Dictionary = {}
			var brs_map: Dictionary = ini.get_indexed_map(sec, "BonusCompetencesRessources")
			for k in brs_map.keys():
				b_res_sk[int(k) - 1] = int(float(str(brs_map[k])))

			var b_srv_sk: Dictionary = {}
			var bss_map: Dictionary = ini.get_indexed_map(sec, "BonusCompetencesServices")
			for k in bss_map.keys():
				# VB: BonusCompetencesServices(j - 2) (service 1 = "none" has no skill)
				b_srv_sk[int(k) - 2] = int(float(str(bss_map[k])))

			var b_obj_sk: Dictionary = {}
			var bos_map: Dictionary = ini.get_indexed_map(sec, "BonusCompetencesObjets")
			for k in bos_map.keys():
				b_obj_sk[int(k) - 1] = int(float(str(bos_map[k])))

			var gain_res: Dictionary = {}
			var gr_map: Dictionary = ini.get_indexed_map(sec, "GainRessource")
			for k in gr_map.keys():
				gain_res[int(k) - 1] = float(str(gr_map[k]).replace(",", "."))

			var comp_raw: String = ini.get_str(sec, "Competence", "1")
			var comp_idx: int = int(object_skill_id_map.get(comp_raw, maxi(0, int(float(comp_raw)) - 1)))

			var fab_bldg_raw: String = ini.get_str(sec, "FabricationBatiment", "")
			if not fab_bldg_raw.is_empty() and building_id_map.has(fab_bldg_raw):
				var b_idx: int = int(building_id_map[fab_bldg_raw])
				var arr: Array = buildings[b_idx]["crafted_objects"]
				if not arr.has(idx):
					arr.append(idx)

			var qty_val: float = ini.get_float(sec, "Quantite", 0.0)
			if qty_val == 0.0:
				qty_val = ini.get_float(sec, "quantite", 0.0)

			var dx: Array[int] = [
				0,
				ini.get_int(sec, "ApparenceDecalageXH", 0),
				ini.get_int(sec, "ApparenceDecalageXD", 0),
				ini.get_int(sec, "ApparenceDecalageXB", 0),
				ini.get_int(sec, "ApparenceDecalageXG", 0),
			]
			var dy: Array[int] = [
				0,
				ini.get_int(sec, "ApparenceDecalageYH", 0),
				ini.get_int(sec, "ApparenceDecalageYD", 0),
				ini.get_int(sec, "ApparenceDecalageYB", 0),
				ini.get_int(sec, "ApparenceDecalageYG", 0),
			]
			var fg: Array[bool] = [
				false,
				ini.get_bool(sec, "ApparenceAvantPlanH", false),
				ini.get_bool(sec, "ApparenceAvantPlanD", false),
				ini.get_bool(sec, "ApparenceAvantPlanB", false),
				ini.get_bool(sec, "ApparenceAvantPlanG", false),
			]

			objects[idx] = {
				"id": idx,
				"name": nm,
				"name_plural": nm_pl,
				"effect_name_m": eff_m,
				"effect_name_f": eff_f,
				"effect_name_raw": eff_raw,
				"image": ini.get_str(sec, "Image", nm),
				"description": desc,
				"secret": ini.get_bool(sec, "Secret", false),
				"unique": ini.get_bool(sec, "Unique", false),
				"indestructible": ini.get_bool(sec, "Indestructible", false),
				"inseparable": ini.get_bool(sec, "Inseparable", false),
				"stackable": ini.get_int(sec, "Superposable", 0),
				"emperor_only": ini.get_bool(sec, "Empereur", false),
				"category": ini.get_int(sec, "Categorie", 0),
				"skill_idx": comp_idx,
				"price_resources": pr_res,
				"age": ini.get_int(sec, "Epoque", 0),  # VB Objets.Epoque (raw, default 0)
				"craft_duration": ini.get_int(sec, "DureeFabrication", 100),
				"craft_xp_coef": ini.get_float(sec, "CoefXPFabrication", 1.0),
				"sell_price": ini.get_int(sec, "PrixVente", 10),
				"bonus_hp": ini.get_int(sec, "BonusVie", 0),
				"bonus_energy": ini.get_int(sec, "BonusEnergie", 0),
				"bonus_magic": ini.get_int(sec, "BonusMagie", 0),
				"bonus_morale": ini.get_int(sec, "BonusMoral", 0),
				"bonus_attack": ini.get_int(sec, "BonusAttaque", 0),
				"bonus_range": ini.get_int(sec, "BonusPorteeAttaque", 0),
				"projectile_raw": ini.get_str(sec, "LanceProjectile", ""),
				"projectile_race": -1,
				"extra_projectiles": ini.get_float(sec, "ProjectileSupplementaire", 0.0),
				"attack_effect": ini.get_int(sec, "EffetAttaque", 0) - 1,
				"attack_resistance": ini.get_int(sec, "AttaqueResistance", 0) - 1,
				"aoe_radius": ini.get_int(sec, "SurfaceAttaque", 0),
				"auto_attack": ini.get_bool(sec, "AttaqueAutomatique", false),
				"attack_cause_effect": ini.get_int(sec, "AttaqueCauseEffet", 0) - 1,
				"bonus_defense": ini.get_int(sec, "BonusDefense", 0),
				"bonus_move": ini.get_float(sec, "BonusDeplacement", 0.0),
				"bonus_speed": ini.get_float(sec, "BonusVitesse", 0.0),
				"bonus_vitality": ini.get_float(sec, "BonusVitalite", 0.0),
				"bonus_special_skills": b_spec,
				"bonus_resource_skills": b_res_sk,
				"bonus_service_skills": b_srv_sk,
				"bonus_object_skills": b_obj_sk,
				"bonus_resistances": b_res,
				"bonus_armor": ini.get_int(sec, "BonusArmure", 0),
				"bonus_max_resources": ini.get_int(sec, "BonusMaxRessources", 0),
				"bonus_regen_hp": ini.get_float(sec, "BonusVitesseRegenerationVie", 0.0),
				"bonus_regen_energy": ini.get_float(sec, "BonusVitesseRegenerationEnergie", 0.0),
				"bonus_regen_magic": ini.get_float(sec, "BonusVitesseRegenerationMagie", 0.0),
				"bonus_regen_morale": ini.get_float(sec, "BonusVitesseRegenerationMoral", 0.0),
				"cost_hp": ini.get_float(sec, "PerteVie", 0.0),
				"cost_energy": ini.get_float(sec, "PerteEnergie", 0.0),
				"cost_magic": ini.get_float(sec, "PerteMagie", 0.0),
				"cost_morale": ini.get_float(sec, "PerteMoral", 0.0),
				"cost_gold": ini.get_int(sec, "PerteArgent", 0),
				"cost_res_idx": (ini.get_int(sec, "PerteRessourceIndice", 0) - 1) if ini.has_key(sec, "PerteRessourceIndice") else 0,  # VB: missing key leaves 0
				"cost_res_qty": ini.get_float(sec, "PerteRessourceQuantite", 0.0),
				"poison": ini.get_float(sec, "Poison", 0.0),
				"appearance_path": ini.get_str(sec, "CheminApparence", ""),
				"appearance_file_m": ini.get_str(sec, "FichierApparenceM", ""),
				"appearance_file_f": ini.get_str(sec, "FichierApparenceF", ""),
				"appearance_w": ini.get_int(sec, "ApparenceLargeur", 24),
				"appearance_h": ini.get_int(sec, "ApparenceHauteur", 32),
				"appearance_dx": dx,
				"appearance_dy": dy,
				"appearance_fg": fg,
				"morph_appearance": ini.get_bool(sec, "ChangerApparencePerso", false),
				"usable": ini.get_bool(sec, "Utilisable", false),
				"single_use": ini.get_bool(sec, "UtilisationUnique", false),
				"usable_dead": ini.get_bool(sec, "UtilisationMort", false),
				"auto_use": ini.get_bool(sec, "UtilisationAutomatique", false),
				"use_range": ini.get_int(sec, "PorteeUtilisation", 0),
				"xp": ini.get_float(sec, "Experience", 0.0),
				"summon_raw": ini.get_str(sec, "Invocation", ""),
				"summon_race": -1,
				"summon_ia": ini.get_str(sec, "InvocationIA_Fichier", ""),
				"qty": qty_val,
				"qty_max": ini.get_float(sec, "QuantiteMax", 0.0),
				"gain_hp": ini.get_float(sec, "GainVie", 0.0),
				"gain_energy": ini.get_float(sec, "GainEnergie", 0.0),
				"gain_magic": ini.get_float(sec, "GainMagie", 0.0),
				"gain_morale": ini.get_float(sec, "GainMoral", 0.0),
				"gain_gold": ini.get_float(sec, "GainArgent", 0.0),
				"tax": ini.get_bool(sec, "Impot", false),
				"gain_resources": gain_res,
				"resurrect_count": ini.get_int(sec, "Resurrection", 0),
				"berserk": ini.get_int(sec, "Berserk", 0),
				"self_resurrect": ini.get_bool(sec, "SelfResurrection", false),
				"create_obj": _parse_rel_obj_idx(ini.get_str(sec, "CreerObjet", ""), idx),
				"create_obj_ally": _parse_rel_obj_idx(ini.get_str(sec, "CreerObjetAllie", ""), idx),
				"create_obj_enemy": _parse_rel_obj_idx(ini.get_str(sec, "CreerObjetEnnemi", ""), idx),
				"duration": ini.get_int(sec, "Duree", 0),
				"cooldown": ini.get_int(sec, "DureeRecharge", 0),
				"attack_cooldown": ini.get_int(sec, "DureeRechargeAttaque", 0),
				"multiple_cooldowns": ini.get_float(sec, "RechargesMultiples", 0.0),  # VB Single
				"unremovable_effect": ini.get_bool(sec, "EffetAnnulationImpossible", false),
				"remove_on_death": ini.get_bool(sec, "EffetAnnulationMort", false),
				"restore_on_expire": ini.get_bool(sec, "EffetAnnuleRestaureObjet", false),
				"mount": ini.get_bool(sec, "Monture", false),
				"flying": ini.get_bool(sec, "Volant", false),
				"treasure_points": ini.get_int(sec, "PrixTalents", 0),
				"equip_race_raw": ini.get_str(sec, "EquipementRace", ""),
				"treasure_race_raw": ini.get_str(sec, "TresorRace", ""),
			}


func _load_races() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Races.ini")
	chance_random_race = ini.get_float("Races", "ChancesRaceAleatoire", 0.3)
	jouer_toutes_races = ini.get_int("Races", "JouerToutesLesRaces", 0) != 0
	common_treasures.clear()
	var ct_map: Dictionary = ini.get_indexed_map("Races", "Objet")
	var n_ct: int = ini.get_int("Races", "NombreObjets", ct_map.size())
	for j in range(1, n_ct + 1):
		if ct_map.has(j):
			common_treasures.append(int(float(str(ct_map[j]))) - 1)

	races.clear()
	playable_race_indices.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Race_"):
			var key_part: String = sec.substr(5)
			var idx: int = races.size() if key_part == "+" else (int(key_part) - 1)
			while races.size() <= idx:
				races.append({})

			var nm_m: String = ini.get_str(sec, "NomM", ini.get_str(sec, "Nom" + lang_suffix, ini.get_str(sec, "Nom", "")))
			var nm_f: String = ini.get_str(sec, "NomF", nm_m)
			var nm_mpl: String = ini.get_str(sec, "NomMPluriel", ini.get_str(sec, "NomPluriel" + lang_suffix, ini.get_str(sec, "NomPluriel", nm_m)))
			var nm_fpl: String = ini.get_str(sec, "NomFPluriel", nm_mpl)
			var desc: String = ini.get_str(sec, "Description" + lang_suffix, ini.get_str(sec, "Description", ""))

			var n_app_cat: int = ini.get_int(sec, "NombreCategoriesApparences", 0)
			var dirs_f: Array[String] = []
			var dirs_m: Array[String] = []
			var df_map: Dictionary = ini.get_indexed_map(sec, "DossiersCategoriesF")
			var dm_map: Dictionary = ini.get_indexed_map(sec, "DossiersCategoriesM")
			for j in range(1, n_app_cat + 1):
				if str(df_map.get(j, "")) != "":   # women have no beard: one layer less
					dirs_f.append(str(df_map[j]))
				if str(dm_map.get(j, "")) != "":
					dirs_m.append(str(dm_map[j]))

			var res_arr: Array[float] = []
			for _r in range(maxi(8, resistances.size())):
				res_arr.append(res_default)
			# VB order: explicit Resistance(k) values are parsed first; then
			# Verification_Donnees overrides with every Statut whose value differs
			# from ResistanceDefaut (last status wins); then clamps to [min, max].
			for r_key in ["Resistance", "Resistances"]:
				var r_map: Dictionary = ini.get_indexed_map(sec, r_key)
				for rk in r_map.keys():
					var r_i: int = int(rk) - 1
					if r_i >= 0 and r_i < res_arr.size():
						res_arr[r_i] = float(str(r_map[rk]).replace(",", "."))
			var race_statuts: Array[int] = []
			for entry in ini.get_entries(sec):
				if str(entry["key"]) == "statut":
					var st_v: int = VB.clng(float(str(entry["val"])))
					if st_v == 0:
						race_statuts.clear()  # VB: Collection_Vider
					else:
						race_statuts.append(st_v - 1)
			for st_idx in race_statuts:
				if st_idx >= 0 and st_idx < statuses.size():
					var st_res: Dictionary = statuses[st_idx]["resistances"]
					for rk in st_res.keys():
						var r_i: int = int(rk)
						if r_i >= 0 and r_i < res_arr.size() and float(st_res[rk]) != res_default:
							res_arr[r_i] = float(st_res[rk])
			for r_i in range(res_arr.size()):
				res_arr[r_i] = clampf(res_arr[r_i], res_min, res_max)

			var c_spec: Dictionary = {}
			for k in ini.get_indexed_map(sec, "CoefCompSpeciale").keys():
				c_spec[int(k) - 1] = float(str(ini.get_indexed_map(sec, "CoefCompSpeciale")[k]).replace(",", "."))
			var c_res: Dictionary = {}
			for k in ini.get_indexed_map(sec, "CoefCompRessource").keys():
				c_res[int(k) - 1] = float(str(ini.get_indexed_map(sec, "CoefCompRessource")[k]).replace(",", "."))
			var c_srv: Dictionary = {}
			for k in ini.get_indexed_map(sec, "CoefCompService").keys():
				c_srv[int(k) - 1] = float(str(ini.get_indexed_map(sec, "CoefCompService")[k]).replace(",", "."))
			var c_obj: Dictionary = {}
			for k in ini.get_indexed_map(sec, "CoefCompObjet").keys():
				c_obj[int(k) - 1] = float(str(ini.get_indexed_map(sec, "CoefCompObjet")[k]).replace(",", "."))

			var start_res: Dictionary = {}
			for r_key in ["Ressource", "Ressources"]:
				var rm: Dictionary = ini.get_indexed_map(sec, r_key)
				for k in rm.keys():
					start_res[int(k) - 1] = float(str(rm[k]).replace(",", "."))

			var race_treasures: Array[int] = []
			var n_obj: int = ini.get_int(sec, "NombreObjets", 0)
			var o_map: Dictionary = ini.get_indexed_map(sec, "Objet")
			for j in range(1, n_obj + 1):
				if o_map.has(j):
					race_treasures.append(int(float(str(o_map[j]))) - 1)

			var start_eq: Array[int] = []
			var n_eq: int = ini.get_int(sec, "NombreEquipement", 0)
			var eq_map: Dictionary = ini.get_indexed_map(sec, "Equipement")
			for j in range(1, n_eq + 1):
				if eq_map.has(j):
					start_eq.append(int(float(str(eq_map[j]))) - 1)

			var rest_m: bool = ini.get_bool(sec, "RestrictionMasculin", ini.get_bool(sec, "RestrictionMaculin", ini.get_bool(sec, "RestrictionMasulin", false)))
			var rest_f: bool = ini.get_bool(sec, "RestrictionFeminin", false)

			var playable: bool = ini.get_bool(sec, "Jouable", false)
			if playable:
				playable_race_indices.append(idx)

			var bestiary_raw: String = ini.get_str(sec, "IndiceBestiaire", "")
			var bestiary_idx: int = idx
			if not bestiary_raw.is_empty():
				if bestiary_raw.begins_with("+"):
					bestiary_idx = idx + int(float(bestiary_raw.substr(1)))
				elif bestiary_raw.begins_with("-"):
					bestiary_idx = idx - int(float(bestiary_raw.substr(1)))
				else:
					bestiary_idx = int(float(bestiary_raw)) - 1

			races[idx] = {
				"id": idx,
				"name_m": nm_m,
				"name_f": nm_f,
				"name_m_plural": nm_mpl,
				"name_f_plural": nm_fpl,
				"random_name": ini.get_bool(sec, "NomAleatoire", false),
				"playable": playable,
				"description": desc,
				"restrict_male": rest_m,
				"restrict_female": rest_f,
				"width": ini.get_int(sec, "Largeur", int(persos_cfg.get("default_w", 24))),
				"height": ini.get_int(sec, "Hauteur", int(persos_cfg.get("default_h", 32))),
				"portrait": ini.get_str(sec, "Portrait", ""),
				"appearance_categories": n_app_cat,
				"appearance_dirs_f": dirs_f,
				"appearance_dirs_m": dirs_m,
				"gabarit": ini.get_str(sec, "Gabarit", ""),
				"define_appearance": ini.get_bool(sec, "DefinirApparence", false),
				"appearance_path_m": ini.get_str(sec, "CheminApparenceM", ini.get_str(sec, "CheminApparence", "")),
				"appearance_path_f": ini.get_str(sec, "CheminApparenceF", ini.get_str(sec, "CheminApparence", "")),
				"appearance_locked": ini.get_bool(sec, "ApparenceVerouillee", false),
				"hp": ini.get_int(sec, "Vie", int(persos_cfg.get("max_hp", 20))),
				"energy": ini.get_int(sec, "Energie", int(persos_cfg.get("max_energy", 20))),
				"magic": ini.get_int(sec, "Magie", int(persos_cfg.get("max_magic", 20))),
				"morale": ini.get_int(sec, "Moral", int(persos_cfg.get("max_morale", 20))),
				"attack": ini.get_int(sec, "Attaque", int(persos_cfg.get("attack", 20))),
				"defense": ini.get_int(sec, "Defense", int(persos_cfg.get("defense", 20))),
				"coef_hp": ini.get_float(sec, "CoefVie", 1.0),
				"coef_energy": ini.get_float(sec, "CoefEnergie", 1.0),
				"coef_magic": ini.get_float(sec, "CoefMagie", 1.0),
				"coef_morale": ini.get_float(sec, "CoefMoral", 1.0),
				"coef_attack": ini.get_float(sec, "CoefAttaque", 1.0),
				"coef_defense": ini.get_float(sec, "CoefDefense", 1.0),
				"regen_hp": ini.get_float(sec, "VitesseRegenerationVie", 0.0),
				"regen_energy": ini.get_float(sec, "VitesseRegenerationEnergie", 0.0),
				"regen_magic": ini.get_float(sec, "VitesseRegenerationMagie", 0.0),
				"regen_morale": ini.get_float(sec, "VitesseRegenerationMoral", 0.0),
				"speech": ini.get_bool(sec, "Parole", false),
				"experience": ini.get_bool(sec, "Experience", false),
				"equip_level": ini.get_int(sec, "Equiper", 0),
				"coef_comp_special": c_spec,
				"coef_comp_resource": c_res,
				"coef_comp_service": c_srv,
				"coef_comp_object": c_obj,
				"resistances": res_arr,
				"flying": ini.get_bool(sec, "Volant", false),
				"specific_comment": ini.get_int(sec, "CommentairesSpecifique", 0) - 1,
				"bonus_max_resources": ini.get_int(sec, "BonusMaxRessources", 0),
				"attack_range": ini.get_int(sec, "PorteeAttaque", 0),
				# Races(i).EffetAttaque / AttaqueResistance get no -1 default (Objets do):
				# a race without the key hits with effect 0 ("Coup simple") and resistance 0 ("Physique")
				"attack_effect": (ini.get_int(sec, "EffetAttaque", 0) - 1) if ini.has_key(sec, "EffetAttaque") else 0,
				"attack_cause_effect": ini.get_int(sec, "AttaqueCauseEffet", 0) - 1,
				"attack_resistance": (ini.get_int(sec, "AttaqueResistance", 0) - 1) if ini.has_key(sec, "AttaqueResistance") else 0,
				"armor": ini.get_int(sec, "Armure", 0),
				"speed": ini.get_int(sec, "Vitesse", -1),
				"acceleration": ini.get_int(sec, "Acceleration", -1),
				"trample": ini.get_int(sec, "Pietinement", 0),
				"unattackable": ini.get_bool(sec, "Inattaquable", false),
				"auto_resurrection": ini.get_bool(sec, "AutoResurrection", false),
				"ia_pacific": ini.get_bool(sec, "IA_Pacifique", false),
				"ia_eat": ini.get_bool(sec, "IA_Manger", false),
				"ia_reckless": ini.get_bool(sec, "IA_Temeraire", false),
				"ia_protector": ini.get_bool(sec, "IA_Protecteur", false),
				"ia_selfish": ini.get_bool(sec, "IA_Egoiste", false),
				"ia_incommandable": ini.get_bool(sec, "IA_Incommandable", false),
				"ia_select": ini.get_bool(sec, "IA_Selectionner", false),
				"ia_file": ini.get_str(sec, "IA_Fichier", ""),
				"ia_default": ini.get_str(sec, "IA_Defaut", ""),
				"ia_berserk": ini.get_int(sec, "IA_Berserk", 0),
				"untiring": ini.get_bool(sec, "Infatigable", false),
				"kamikaze": ini.get_bool(sec, "Kamikaze", false),
				"full_restore": ini.get_bool(sec, "RestaurationComplete", false),
				"start_gold": ini.get_float(sec, "Argent", 0.0),
				"start_resources": start_res,
				"start_no_resources": ini.get_bool(sec, "DepartSansRessources", false),
				"treasures": race_treasures,
				"equipment": start_eq,
				"use_mount": ini.get_bool(sec, "UtilisationMonture", false),
				"bestiary_index": bestiary_idx,
				"death_effect": ini.get_int(sec, "EffetMort", 0) - 1,
				"tomb_decor": ini.get_int(sec, "Tombe", 0) - 1,
			}


func _load_effects() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Effets.ini")
	global_effects = {
		"click": ini.get_int("Effets", "EffetClique", 38) - 1,
		"house_fire": ini.get_int("Effets", "EffetMaisonEnFeu", 4) - 1,
		"house_destroy": ini.get_int("Effets", "EffetMaisonDetruite", 24) - 1,
		"castle_destroy": ini.get_int("Effets", "EffetChateauDetruit", 24) - 1,
		"new_objective": ini.get_int("Effets", "EffetNouvelObjectif", 39) - 1,
		"duration_bar1": ini.get_int("Effets", "EffetDureeRestante", 44) - 1,
		"duration_bar2": ini.get_int("Effets", "EffetDureeRestante2", 47) - 1,
	}
	effects.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Effet_"):
			var key_part: String = sec.substr(6)
			var idx: int = effects.size() if key_part == "+" else (int(key_part) - 1)
			while effects.size() <= idx:
				effects.append({})
			effects[idx] = {
				"name": ini.get_str(sec, "Nom", ""),
				"file": ini.get_str(sec, "Fichier", ""),
				"width": ini.get_int(sec, "Largeur", 48),
				"height": ini.get_int(sec, "Hauteur", 48),
				"ground": ini.get_int(sec, "Pied", 0),   # not in VB: the row that stands on the ground, 0: none
				"steps": ini.get_int(sec, "NombreEtapes", 1),
				"step_duration": ini.get_float(sec, "DureeEtape", 1.0),
				"sound": ini.get_str(sec, "Son", ""),
			}


func _load_decors() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + "Parametres_Decors.ini")
	decors.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Decor_"):
			var idx: int = int(sec.substr(6)) - 1
			while decors.size() <= idx:
				decors.append({})
			decors[idx] = {
				"name": ini.get_str(sec, "Nom", ""),
				"image": ini.get_str(sec, "Image", ""),
				"width": ini.get_int(sec, "Largeur", 32),
				"height": ini.get_int(sec, "Hauteur", 32),
				"anim_frames": maxi(1, ini.get_int(sec, "NombreEtapeAnimation", 1)),
				"duration": ini.get_int(sec, "Duree", -1),
			}


func _load_terrains() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Terrain.ini")
	tile_w = ini.get_int("Terrains", "LargeurCase", 16)
	tile_h = ini.get_int("Terrains", "HauteurCase", 16)
	terrain_anim_steps = ini.get_int("Terrains", "NombreEtapesAnimation", 3)
	terrains.clear()
	var nt: int = ini.get_int("Terrains", "NombreTypesTerrains", 11)
	for i in range(0, nt + 1):
		var sec: String = "Terrain_%d" % i
		terrains.append({
			"name": ini.get_str(sec, "Nom", "Terrain %d" % i),
			"effect": ini.get_int(sec, "Effet", 0) - 1,
			"coef_speed": ini.get_float(sec, "CoefVitesse", 1.0),
			"animated": ini.get_bool(sec, "Animation", false),
			"unbuildable": ini.get_bool(sec, "Inconstructible", false),
			"offset_x": ini.get_int(sec, "ImgPersoDecalageX", 0),
			"offset_y": ini.get_int(sec, "ImgPersoDecalageY", 0),
		})
	world_presets.clear()
	var nw: int = ini.get_int("Mondes", "NombreTypesMondes", 5)
	for i in range(1, nw + 1):
		var sec: String = "Monde_%d" % i
		var surf: Array[int] = []
		var s_map: Dictionary = ini.get_indexed_map(sec, "SurfaceTerrain")
		for t_i in range(0, terrains.size()):
			surf.append(int(float(str(s_map.get(t_i, "0")))))
		world_presets.append({
			"name": ini.get_str(sec, "Nom", "Monde %d" % i),
			"relief": ini.get_float(sec, "Relief", 0.2),
			"surfaces": surf,
			"road_terrain": ini.get_int(sec, "Route", 0),
		})


func _load_partie_cfg() -> void:
	var base_ini := VendettaIni.load_file(DONNEES_DIR + "Partie.ini")
	var loc_ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Partie.ini")
	world_sizes.clear()
	var n_sizes: int = base_ini.get_int("Monde", "NombreTailles", 8)
	for i in range(1, n_sizes + 1):
		var dims_str: String = base_ini.get_str("Monde", "Taille%dDimensions" % i, "256*256")
		var parts: PackedStringArray = dims_str.split("*")
		var w: int = int(parts[0].strip_edges()) if parts.size() >= 1 else 256
		var h: int = int(parts[1].strip_edges()) if parts.size() >= 2 else w
		var res_cnt: int = base_ini.get_int("Monde", "Taille%dRessources" % i, 200)
		var fief_cnt: int = base_ini.get_int("Monde", "Taille%dFiefs" % i, 4)
		var sz_name: String = loc_ini.get_str("Monde", "Taille%dNom" % i, "%dx%d (%d)" % [w, h, fief_cnt])
		world_sizes.append({
			"name": sz_name,
			"width": w,
			"height": h,
			"resources": res_cnt,
			"fiefs": fief_cnt,
		})

	resource_multipliers.clear()
	var n_res: int = base_ini.get_int("Monde", "NombreRessources", 3)
	for i in range(1, n_res + 1):
		var mult: float = base_ini.get_float("Monde", "Ressources%dMultiplicateur" % i, 1.0)
		var r_name: String = loc_ini.get_str("Monde", "Ressources%dNom" % i, "x%.1f" % mult)
		resource_multipliers.append({
			"name": r_name,
			"mult": mult,
		})

	default_size_idx = clampi(base_ini.get_int("Monde", "TailleChoisie", 3) - 1, 0, maxi(0, world_sizes.size() - 1))
	default_terrain_idx = clampi(base_ini.get_int("Monde", "TerrainChoisi", 2) - 1, 0, maxi(0, world_presets.size() - 1))
	default_resource_mult_idx = clampi(base_ini.get_int("Monde", "RessourceChoisie", 2) - 1, 0, maxi(0, resource_multipliers.size() - 1))


func _load_fief_ages() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Parametres_Fiefs.ini")
	num_official_ages = ini.get_int("Epoques", "NombreEpoques", 5)
	fief_ages.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Epoque_"):
			var idx: int = int(sec.substr(7)) - 1
			while fief_ages.size() <= idx:
				fief_ages.append({})
			fief_ages[idx] = {
				"name": ini.get_str(sec, "Nom", "Age %d" % (idx + 1)),
				"castle_hp_bonus": ini.get_int(sec, "BonusVieChateau", 0),
				"duration": ini.get_int(sec, "Duree", 0),
				"castle_res_start": ini.get_float(sec, "ChateauxRessourcesDepart", 0.0),
				"char_res_start": ini.get_float(sec, "PersosRessourcesDepart", 0.0),
				"char_gold_start": ini.get_float(sec, "PersosArgentDepart", 100.0),
				"emperor_title_m": ini.get_str(sec, "EmpereurNomM", "Chef"),
				"emperor_title_f": ini.get_str(sec, "EmpereurNomF", "Chef"),
				"emperor_price": ini.get_int(sec, "EmpereurPrix", 1000),
			}
	starting_resources.clear()
	var n_sr: int = ini.get_int("RessourcesDeparts", "NombreRessourcesDeparts", 5)
	for i in range(1, n_sr + 1):
		var sec: String = "RessourcesDepart_%d" % i
		starting_resources.append({
			"name": ini.get_str(sec, "Nom", "Tier %d" % i),
			"castle_res": ini.get_float(sec, "ChateauxRessourcesDepart", 0.0),
			"char_res": ini.get_float(sec, "PersosRessourcesDepart", 0.0),
			"char_gold": ini.get_float(sec, "PersosArgentDepart", 0.0),
		})
	age_speeds.clear()
	default_age_speed_idx = maxi(0, ini.get_int("VitesseEpoques", "VitesseEpoqueDefaut", 3) - 1)
	var n_as: int = ini.get_int("VitesseEpoques", "NombreVitesseEpoques", 5)
	for i in range(1, n_as + 1):
		var sec: String = "VitesseEpoque_%d" % i
		age_speeds.append({
			"name": ini.get_str(sec, "Nom", "Normal"),
			"coef": ini.get_float(sec, "Coef", 1.0),
		})


func _load_treasure_tiers() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Tresors.ini")
	treasure_tiers.clear()
	var n: int = ini.get_int("Tresors", "NombreTresors", 0)
	for i in range(1, n + 1):
		var sec: String = "Tresor_%d" % i
		treasure_tiers.append({
			"name": ini.get_str(sec, "Nom", ""),
			"min_value": ini.get_int(sec, "ValeurMin", 0),
		})


func _load_names() -> void:
	names_m = _lire_noms("NomsM.ini")
	names_f = _lire_noms("NomsF.ini")


## One name per line, without sections (an INI reader finds nothing in them)
func _lire_noms(fichier: String) -> Array[String]:
	var l: Array[String] = []
	for ligne in FileAccess.get_file_as_string(DONNEES_DIR + fichier).split("\n"):
		var n: String = ligne.strip_edges()
		if not n.is_empty() and not n.begins_with("[") and not n.begins_with(";"):
			l.append(n)
	return l


func _load_comments() -> void:
	var ini := VendettaIni.load_file(DONNEES_DIR + lang_dir + "Commentaires.ini")
	comments.clear()
	for sec in ini.sections_order:
		if sec.begins_with("Commentaires_"):
			var cat: int = int(sec.substr(13)) - 1
			var arr: Array[String] = []
			var msg_map: Dictionary = ini.get_indexed_map(sec, "Message")
			var keys: Array = msg_map.keys()
			keys.sort()
			for k in keys:
				arr.append(str(msg_map[k]).replace("#", "\n"))
			comments[cat] = arr


func _load_messages_and_ui() -> void:
	ui_strings.clear()
	interface_strings.clear()
	fenetres_strings.clear()
	messages_strings.clear()
	action_messages.clear()
	deplacement_tooltips.clear()
	infos_tooltips.clear()
	menu_tooltips.clear()
	tips_list.clear()

	var files: Array[String] = [
		"Parametres_Globales.ini",
		"Interface.ini",
		"Messages.ini",
		"Fenetres.ini",
		"Fenetre_Menu.ini",
		"Fenetre_Partie.ini",
		"Fenetre_Options.ini",
		"Fenetre_Apparence.ini",
		"Fenetre_InfoRaces.ini",
		"Fenetre_APropos.ini",
		"Fenetre_MDIFrmMain.ini",
	]
	for fname in files:
		var fpath: String = DONNEES_DIR + lang_dir + fname
		if not FileAccess.file_exists(fpath):
			fpath = DONNEES_DIR + "Francais/" + fname
		var ini := VendettaIni.load_file(fpath)
		for sec in ini.sections_order:
			for e in ini.get_entries(sec):
				var k: String = str(e["raw_key"]).to_lower()
				var v: String = str(e["val"]).replace("#", "\n")
				ui_strings[k] = v
				if fname == "Interface.ini":
					interface_strings[k] = v
				elif fname == "Fenetres.ini":
					fenetres_strings[k] = v
				elif fname == "Messages.ini":
					messages_strings[k] = v

	var n_actions: int = int(interface_strings.get("nombremessagesactions", "22"))
	for i in range(1, n_actions + 1):
		action_messages.append(str(interface_strings.get("messageaction%d" % i, "Action %d" % i)))
	for i in range(1, 24):
		deplacement_tooltips.append(str(interface_strings.get("boutondeplacementinfobulle%d" % i, "")))
	for i in range(1, 10):
		infos_tooltips.append(str(interface_strings.get("boutoninfosinfobulle%d" % i, "")))
	for i in range(1, 3):
		menu_tooltips.append(str(interface_strings.get("boutonmenuinfobulle%d" % i, "")))

	var tips_fname: String = str(messages_strings.get("fichierconseil", "Info_Conseils.txt"))
	var tips_path: String = DONNEES_DIR + lang_dir + tips_fname
	if not FileAccess.file_exists(tips_path):
		tips_path = DONNEES_DIR + "Francais/Info_Conseils.txt"
	if FileAccess.file_exists(tips_path):
		var tf := FileAccess.open(tips_path, FileAccess.READ)
		if tf != null:
			var cur_tip: String = ""
			for raw in tf.get_as_text().split("\n"):
				var ln: String = raw.strip_edges()
				if ln.begins_with("###"):
					if not cur_tip.is_empty():
						tips_list.append(cur_tip.strip_edges())
						cur_tip = ""
					continue
				if ln.begins_with("- "):
					if not cur_tip.is_empty():
						tips_list.append(cur_tip.strip_edges())
					cur_tip = ln.substr(2)
				elif not cur_tip.is_empty():
					if ln.is_empty():
						tips_list.append(cur_tip.strip_edges())
						cur_tip = ""
					else:
						cur_tip += " " + ln
			if not cur_tip.is_empty():
				tips_list.append(cur_tip.strip_edges())


func _apply_english_overlays() -> void:
	if lang_idx != 1:
		return
	var mod_dir: String = DONNEES_DIR + "ModsOfficiels/English/"
	# Buildings overlay
	var b_ini := VendettaIni.load_file(mod_dir + "Parametres_Batiments.ini")
	for sec in b_ini.sections_order:
		if sec.begins_with("Batiment_"):
			var bid: String = sec.substr(9)
			if building_id_map.has(bid):
				var idx: int = int(building_id_map[bid])
				var b: Dictionary = buildings[idx]
				if not b_ini.get_str(sec, "Nom", "").is_empty():
					b["name"] = b_ini.get_str(sec, "Nom")
				if not b_ini.get_str(sec, "Description", "").is_empty():
					b["description"] = b_ini.get_str(sec, "Description")
				if not b_ini.get_str(sec, "MetierM", "").is_empty():
					b["job_m"] = b_ini.get_str(sec, "MetierM")
				if not b_ini.get_str(sec, "MetierF", "").is_empty():
					b["job_f"] = b_ini.get_str(sec, "MetierF")

	# Objects overlay
	var o_ini := VendettaIni.load_file(mod_dir + "Parametres_Objets.ini")
	for sec in o_ini.sections_order:
		if sec.begins_with("Objet_"):
			var idx: int = int(sec.substr(6)) - 1
			if idx >= 0 and idx < objects.size() and not objects[idx].is_empty():
				var o: Dictionary = objects[idx]
				if not o_ini.get_str(sec, "Nom", "").is_empty():
					o["name"] = o_ini.get_str(sec, "Nom")
				if not o_ini.get_str(sec, "NomPluriel", "").is_empty():
					o["name_plural"] = o_ini.get_str(sec, "NomPluriel")
				if not o_ini.get_str(sec, "Description", "").is_empty():
					o["description"] = o_ini.get_str(sec, "Description")
				if not o_ini.get_str(sec, "NomEffet", "").is_empty():
					o["effect_name_m"] = o_ini.get_str(sec, "NomEffet")
					o["effect_name_f"] = o_ini.get_str(sec, "NomEffet")
					o["effect_name_raw"] = o["effect_name_m"]
				if not o_ini.get_str(sec, "NomEffetM", "").is_empty():
					o["effect_name_m"] = o_ini.get_str(sec, "NomEffetM")
					o["effect_name_raw"] = o["effect_name_m"]
				if not o_ini.get_str(sec, "NomEffetF", "").is_empty():
					o["effect_name_f"] = o_ini.get_str(sec, "NomEffetF")

	# Races overlay
	var r_ini := VendettaIni.load_file(mod_dir + "Parametres_Races.ini")
	for sec in r_ini.sections_order:
		if sec.begins_with("Race_"):
			var idx: int = int(sec.substr(5)) - 1
			if idx >= 0 and idx < races.size() and not races[idx].is_empty():
				var r: Dictionary = races[idx]
				if not r_ini.get_str(sec, "NomM", "").is_empty():
					r["name_m"] = r_ini.get_str(sec, "NomM")
				if not r_ini.get_str(sec, "NomF", "").is_empty():
					r["name_f"] = r_ini.get_str(sec, "NomF")
				if not r_ini.get_str(sec, "NomMPluriel", "").is_empty():
					r["name_m_plural"] = r_ini.get_str(sec, "NomMPluriel")
				if not r_ini.get_str(sec, "NomFPluriel", "").is_empty():
					r["name_f_plural"] = r_ini.get_str(sec, "NomFPluriel")
				if not r_ini.get_str(sec, "Description", "").is_empty():
					r["description"] = r_ini.get_str(sec, "Description")

	# Peoples overlay
	var p_ini := VendettaIni.load_file(mod_dir + "Parametres_Peuples.ini")
	for sec in p_ini.sections_order:
		if sec.begins_with("Peuple_"):
			var idx: int = int(sec.substr(7)) - 1
			if idx >= 0 and idx < peoples.size() and not peoples[idx].is_empty():
				if not p_ini.get_str(sec, "Nom", "").is_empty():
					peoples[idx]["name"] = p_ini.get_str(sec, "Nom")
				if not p_ini.get_str(sec, "NomChateau", "").is_empty():
					peoples[idx]["castle_name"] = p_ini.get_str(sec, "NomChateau")

	# Resources overlay
	var res_ini := VendettaIni.load_file(mod_dir + "Parametres_Ressources.ini")
	for sec in res_ini.sections_order:
		if sec.begins_with("Ressource_"):
			var idx: int = int(sec.substr(10)) - 1
			if idx >= 0 and idx < resources.size() and not resources[idx].is_empty():
				if not res_ini.get_str(sec, "Nom", "").is_empty():
					resources[idx]["name"] = res_ini.get_str(sec, "Nom")
				if not res_ini.get_str(sec, "NomCompetence", "").is_empty():
					resources[idx]["skill_name"] = res_ini.get_str(sec, "NomCompetence")
		elif sec.begins_with("TerrainRessource_"):
			var idx: int = int(sec.substr(17)) - 1
			if idx >= 0 and idx < terrain_resources.size() and not terrain_resources[idx].is_empty():
				if not res_ini.get_str(sec, "Nom", "").is_empty():
					terrain_resources[idx]["name"] = res_ini.get_str(sec, "Nom")

	# Resistances overlay
	var rst_ini := VendettaIni.load_file(mod_dir + "Parametres_Resistances.ini")
	for sec in rst_ini.sections_order:
		if sec.begins_with("Resistance_"):
			var idx: int = int(sec.substr(11)) - 1
			if idx >= 0 and idx < resistances.size():
				if not rst_ini.get_str(sec, "Nom", "").is_empty():
					resistances[idx]["name"] = rst_ini.get_str(sec, "Nom")
				if not rst_ini.get_str(sec, "NomComplet", "").is_empty():
					resistances[idx]["full_name"] = rst_ini.get_str(sec, "NomComplet")
				if not rst_ini.get_str(sec, "Attaque", "").is_empty():
					resistances[idx]["attack_name"] = rst_ini.get_str(sec, "Attaque")
				if not rst_ini.get_str(sec, "Abreviation", "").is_empty():
					resistances[idx]["abbr"] = rst_ini.get_str(sec, "Abreviation")


func _postprocess_all() -> void:
	var n_races: int = races.size()
	# Resolve relative building owner race indices & building price/sort
	for i in range(buildings.size()):
		var b: Dictionary = buildings[i]
		var co_raw: String = str(b.get("create_owner_raw", ""))
		if not co_raw.is_empty():
			b["create_owner"] = _parse_rel_idx(co_raw, n_races)
		var price: int = int(b["total_price"])
		if price == 0:
			var pr: Dictionary = b["price_resources"]
			for rk in pr.keys():
				var r_idx: int = int(rk)
				if r_idx >= 0 and r_idx < resources.size():
					price += int(pr[rk]) * int(resources[r_idx].get("sell_price", 0))
			if bool(b["emperor_only"]):
				price += 100000
		price += int(b["price_gold"])
		b["total_price"] = price
		b["playable"] = int(b["age"]) <= num_official_ages

	# (building order, crafted-object order and the remaining VB data checks
	# are done in _vb_verification_donnees, called at the end)

	# Resolve relative race indices on objects (summon_race, projectile_race, equip_race, treasure_race)
	for i in range(objects.size()):
		var o: Dictionary = objects[i]
		if o.is_empty():
			continue
		var s_raw: String = str(o.get("summon_raw", ""))
		if not s_raw.is_empty():
			o["summon_race"] = _parse_rel_idx(s_raw, n_races)
		var p_raw: String = str(o.get("projectile_raw", ""))
		if not p_raw.is_empty() and afficher_projectiles:  # Jeu.Definir_AfficherProjectiles
			o["projectile_race"] = _parse_rel_idx(p_raw, n_races)
		var eq_raw: String = str(o.get("equip_race_raw", ""))
		if not eq_raw.is_empty():
			var r_idx: int = _parse_rel_idx(eq_raw, n_races)
			if r_idx >= 0 and r_idx < races.size() and not races[r_idx].is_empty():
				var eq_arr: Array = races[r_idx]["equipment"]
				if not eq_arr.has(i):
					eq_arr.append(i)
		var tr_raw: String = str(o.get("treasure_race_raw", ""))
		if not tr_raw.is_empty():
			if tr_raw == "0":
				if not common_treasures.has(i):
					common_treasures.append(i)
			else:
				var r_idx: int = _parse_rel_idx(tr_raw, n_races)
				if r_idx >= 0 and r_idx < races.size() and not races[r_idx].is_empty():
					var t_arr: Array = races[r_idx]["treasures"]
					if not t_arr.has(i):
						t_arr.append(i)


	_vb_verification_donnees()


## Port of ClsJeuParam.Verification_Donnees (the parts that change data).
func _vb_verification_donnees() -> void:
	var n_ep: int = num_official_ages
	# --- Buildings: construction speed default and VB sort (BatimentsTri) ---
	for b in buildings:
		if b.is_empty():
			continue
		if float(b.get("build_speed_coef", 1.0)) == 0.0:
			b["build_speed_coef"] = 1.0
	var temp: Array[int] = []
	for i in range(buildings.size()):
		temp.append(i)
	buildings_sorted.clear()
	for _i in range(buildings.size()):
		var k: int = 0
		for j in range(temp.size()):
			var bj: Dictionary = buildings[temp[j]]
			var bk: Dictionary = buildings[temp[k]]
			var cond: bool = (j == 0 \
				or (int(bj.get("total_price", 0)) < int(bk.get("total_price", 0)) and int(bj.get("age", 0)) <= int(bk.get("age", 0))) \
				or int(bj.get("age", 0)) < int(bk.get("age", 0))) \
				and (not bool(bj.get("emperor_only", false)) or int(bk.get("age", 0)) == n_ep + 1)
			if cond:
				k = j
		buildings_sorted.append(temp[k])
		temp.remove_at(k)
		if temp.is_empty():
			break
	# --- Resources: harvestable / terrain type / needed to attack ---
	for i in range(terrain_resources.size()):
		var rt: int = int(terrain_resources[i].get("resource_type", -1))
		if rt >= 0 and rt < resources.size():
			resources[rt]["harvestable"] = true
			resources[rt]["terrain_res_type"] = i
	for i in range(objects.size()):
		var o: Dictionary = objects[i]
		if o.is_empty():
			continue
		if float(o.get("cost_res_qty", 0.0)) > 0.0:
			var ri: int = int(o.get("cost_res_idx", 0))
			if ri >= 0 and ri < resources.size():
				resources[ri]["needed_attack"] = true
		# Object era (Epoque): secret -> -1, else raised to its factory era and
		# to (resource era + 1) for every resource in its price.
		if bool(o.get("secret", false)):
			o["age"] = -1
		else:
			var found: bool = false
			for j in range(buildings.size()):
				var bj: Dictionary = buildings[j]
				if bool(bj.get("is_factory", false)):
					for co in bj.get("crafted_objects", []):
						if int(co) == i:
							if int(o["age"]) < int(bj.get("age", 0)):
								o["age"] = int(bj.get("age", 0))
							found = true
							break
				if found:
					break
			var pr: Dictionary = o.get("price_resources", {})
			for j in range(resources.size()):
				if int(o["age"]) >= 0 and int(pr.get(j, 0)) > 0 and int(resources[j].get("age", 0)) > int(o["age"]) - 1:
					o["age"] = int(resources[j].get("age", 0)) + 1
	# Crafted objects sorted by era (VB bubble sort: stable)
	for b in buildings:
		if b.is_empty():
			continue
		var co: Array = b.get("crafted_objects", [])
		var ok: bool = false
		while not ok:
			ok = true
			for j in range(1, co.size()):
				var kk: int = int(co[j - 1])
				var ll: int = int(co[j])
				if int(objects[ll].get("age", 0)) < int(objects[kk].get("age", 0)):
					co[j - 1] = ll
					co[j] = kk
					ok = false
	# --- Races: defaults ---
	for i in range(races.size()):
		var r: Dictionary = races[i]
		if r.is_empty():
			continue
		if int(r.get("width", 0)) == 0: r["width"] = int(persos_cfg.get("default_w", 24))
		if int(r.get("height", 0)) == 0: r["height"] = int(persos_cfg.get("default_h", 32))
		if int(r.get("hp", 0)) == 0: r["hp"] = int(persos_cfg.get("max_hp", 20))
		if int(r.get("energy", 0)) == 0: r["energy"] = int(persos_cfg.get("max_energy", 20))
		if int(r.get("magic", 0)) == 0: r["magic"] = int(persos_cfg.get("max_magic", 20))
		if int(r.get("morale", 0)) == 0: r["morale"] = int(persos_cfg.get("max_morale", 20))
		if int(r.get("attack", 0)) == 0: r["attack"] = int(persos_cfg.get("attack", 20))
		if int(r.get("defense", 0)) == 0: r["defense"] = int(persos_cfg.get("defense", 20))
		for ck in ["coef_hp", "coef_energy", "coef_magic", "coef_morale", "coef_attack", "coef_defense"]:
			if float(r.get(ck, 0.0)) == 0.0:
				r[ck] = 1.0
		# Skill coefficients: dense arrays, 0 -> 1
		var specs: Array[float] = []
		for j in range(special_skills.size()):
			var v: float = float(VB.dget(r.get("coef_comp_special", {}), j, 0.0))
			specs.append(1.0 if v == 0.0 else v)
		r["coef_comp_special_arr"] = specs
		var rs: Array[float] = []
		for j in range(resources.size()):
			var v: float = float(VB.dget(r.get("coef_comp_resource", {}), j, 0.0))
			rs.append(1.0 if v == 0.0 else v)
		r["coef_comp_resource_arr"] = rs
		var sv: Array[float] = []
		for j in range(services.size()):
			var v: float = float(VB.dget(r.get("coef_comp_service", {}), j, 0.0))
			# VB only defaults indices 0..NombreServices-2 to 1
			sv.append(1.0 if (v == 0.0 and j <= services.size() - 2) else v)
		r["coef_comp_service_arr"] = sv
		var os: Array[float] = []
		for j in range(object_skills.size()):
			var v: float = float(VB.dget(r.get("coef_comp_object", {}), j, 0.0))
			os.append(1.0 if v == 0.0 else v)
		r["coef_comp_object_arr"] = os
		if bool(r.get("untiring", false)):
			r["regen_energy"] = 0.01
			r["regen_morale"] = 0.01
		if int(r.get("speed", -1)) < 0:
			r["speed"] = int(persos_cfg.get("speed", 4))
		if int(r.get("acceleration", 0)) <= 0:
			r["acceleration"] = int(persos_cfg.get("acceleration", 1))
		# Races(i).Objet() = own objects then the common ones (VB order)
		var own: Array = r.get("treasures", [])
		var all_objs: Array[int] = []
		for t in own:
			all_objs.append(int(t))
		for t in common_treasures:
			all_objs.append(int(t))
		r["objects_race"] = own.duplicate()
		r["objects"] = all_objs
		var sres: Array[float] = []
		for j in range(resources.size()):
			sres.append(float(VB.dget(r.get("start_resources", {}), j, 0.0)))
		r["start_resources_arr"] = sres

func _load_ai_list() -> void:
	ai_player_list.clear()
	for k in _ias_map.keys():
		var rel: String = str(k)
		if "/" not in rel:
			ai_player_list.append(str(_ias_map[k]).get_file())
	ai_player_list.sort()


func get_random_name(female: bool) -> String:
	var pool: Array[String] = names_f if female else names_m
	if pool.is_empty():
		return "Aventurier"
	return pool[randi() % pool.size()]


func get_race_name(race_idx: int, female: bool = false) -> String:
	if race_idx < 0 or race_idx >= races.size() or races[race_idx].is_empty():
		return "Unknown"
	return str(races[race_idx]["name_f"] if female else races[race_idx]["name_m"])


## Race_Objet list (race objects first, then the common ones), as in VB:
## the index in this list is the "Tresor<i>" flag of the hero file.
func get_available_treasures(race_idx: int) -> Array[int]:
	var out: Array[int] = []
	if race_idx >= 0 and race_idx < races.size() and not races[race_idx].is_empty():
		for t in races[race_idx].get("objects", []):
			out.append(int(t))
	return out
