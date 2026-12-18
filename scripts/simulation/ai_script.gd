class_name AIScript
extends RefCounted
## Faithful port of ClsJeuIA2.cls (.ia behaviour files) plus the IA2s registry
## of ModIA2.bas (Charger_Dossiers_IAs / Charger_IA).

enum StepType {
	RESOURCE = 0,
	BUILDING = 1,
	OBJECT = 2,
	WORK = 3,
	PATROL = 4,
	ATTACK_ENEMY = 5,
	ATTACK_CASTLE = 6,
	CHANGE_MODE = 7,
	EARN_GOLD_BUILDING = 8,
	EARN_GOLD_RESOURCE = 9,
}

var script_name: String = ""   # Nom (file name only)
var is_player: bool = false    # Joueur (root folder)
var comment: String = ""       # Commentaire
var equip_mode: int = 0        # Equiper
var ages: Array[Array] = []    # Epoques(i).Etapes: Array of {type, value, qty}
var age_comments: Array[String] = []
var building_defined: Array[bool] = []  # Epoques(i).BatimentDefini

static var _registry: Array[AIScript] = []  # IA2s()
static var _loaded: bool = false


static func clear_cache() -> void:
	_registry.clear()
	_loaded = false


## Charger_Dossiers_IAs: index 0..n over root then sub-folders.
static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_registry.clear()
	var root_files: Array[String] = []
	var sub_files: Array[String] = []
	for k in GameDB._ias_map.keys():
		var rel: String = str(k)
		if rel.contains("/"):
			sub_files.append(rel)
		else:
			root_files.append(rel)
	root_files.sort()
	sub_files.sort()
	for rel in root_files:
		_registry.append(_load_file(str(GameDB._ias_map[rel]), true))
	for rel in sub_files:
		_registry.append(_load_file(str(GameDB._ias_map[rel]), false))


static func _load_file(path: String, player: bool) -> AIScript:
	var scr := AIScript.new()
	scr.script_name = path.get_file()
	scr.is_player = player
	var f := FileAccess.open(path, FileAccess.READ)
	if f != null:
		scr._parse(f.get_as_text())
	return scr


## Charger_IA: case-insensitive match on the file name; -1 if not found.
static func charger_ia(fichier: String) -> int:
	_ensure_loaded()
	if fichier == "":
		return -1
	var low: String = fichier.replace("\\", "/").get_file().to_lower()
	for i in range(_registry.size()):
		if _registry[i].script_name.to_lower() == low:
			return i
	return -1


static func get_ia(idx: int) -> AIScript:
	_ensure_loaded()
	if idx < 0 or idx >= _registry.size():
		return null
	return _registry[idx]


static func load_script(ia_name: String) -> AIScript:
	return get_ia(charger_ia(ia_name))


func nombre_etapes(epoque: int) -> int:
	if epoque < 0 or epoque >= ages.size():
		return 0
	return ages[epoque].size()


func etape(epoque: int, j: int) -> Dictionary:
	return ages[epoque][j]


func batiment_defini(epoque: int) -> bool:
	return epoque >= 0 and epoque < building_defined.size() and building_defined[epoque]


func _parse(text: String) -> void:
	var n_ages: int = maxi(1, GameDB.num_official_ages)
	ages.clear()
	age_comments.clear()
	building_defined.clear()
	for _a in range(n_ages):
		ages.append([])
		age_comments.append("")
		building_defined.append(false)
	var lines: PackedStringArray = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	if text.ends_with("\n") or text.ends_with("\r"):
		lines.resize(lines.size() - 1)
	if lines.is_empty():
		return
	var pos: int = 0
	var temp: String = lines[pos]
	if temp.begins_with("#"):
		comment = temp.substr(1)
		pos += 1
		temp = lines[pos] if pos < lines.size() else ""
	if temp.begins_with("Equiper_"):
		equip_mode = int(temp.substr(8))
		pos += 1
		temp = lines[pos] if pos < lines.size() else ""
	var i: int = 0
	# VB: "While Not EOF" processes a line only when another one follows it.
	while pos < lines.size() - 1:
		if temp.begins_with("Age_"):
			i = int(temp.substr(4)) - 1
		elif temp.begins_with("#"):
			if i >= 0 and i < n_ages:
				age_comments[i] = temp.substr(1)
		elif i >= 0 and i < n_ages:
			_parse_step(temp, i)
		pos += 1
		temp = lines[pos]


func _parse_step(temp: String, i: int) -> void:
	var eq: int = temp.find("=")
	if temp.begins_with("Ressource_"):
		if eq > 0:
			ages[i].append({"type": StepType.RESOURCE, "value": int(temp.substr(10, eq - 10)) - 1, "qty": VB.clng(float(temp.substr(eq + 1)))})
	elif temp.begins_with("Batiment_"):
		var b_idx: int = int(GameDB.building_id_map.get(temp.substr(9), -1))
		if b_idx >= 0:
			ages[i].append({"type": StepType.BUILDING, "value": b_idx, "qty": 0})
			building_defined[i] = true
	elif temp.begins_with("Objet_"):
		if eq > 0:
			ages[i].append({"type": StepType.OBJECT, "value": int(temp.substr(6, eq - 6)) - 1, "qty": VB.clng(float(temp.substr(eq + 1)))})
	elif temp.begins_with("ChangerMode_"):
		ages[i].append({"type": StepType.CHANGE_MODE, "value": int(temp.substr(12)) - 1, "qty": 0})
	elif temp.begins_with("GagnerArgent_"):
		if eq > 0:
			var b2: int = int(GameDB.building_id_map.get(temp.substr(13, eq - 13), -1))
			if b2 >= 0:
				ages[i].append({"type": StepType.EARN_GOLD_BUILDING, "value": b2, "qty": VB.clng(float(temp.substr(eq + 1)))})
	elif temp.begins_with("GagnerArgentRessource_"):
		if eq > 0:
			ages[i].append({"type": StepType.EARN_GOLD_RESOURCE, "value": int(temp.substr(22, eq - 22)) - 1, "qty": VB.clng(float(temp.substr(eq + 1)))})
	else:
		match temp:
			"Travailler": ages[i].append({"type": StepType.WORK, "value": 0, "qty": 0})
			"Patrouiller": ages[i].append({"type": StepType.PATROL, "value": 0, "qty": 0})
			"Attaquer Ennemi": ages[i].append({"type": StepType.ATTACK_ENEMY, "value": 0, "qty": 0})
			"Attaquer Donjon": ages[i].append({"type": StepType.ATTACK_CASTLE, "value": 0, "qty": 0})
