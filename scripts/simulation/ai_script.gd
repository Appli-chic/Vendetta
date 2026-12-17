class_name AIScript
extends RefCounted
## Parses and caches Vendetta .ia behavior scripts (ClsJeuIA2.cls).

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

var script_name: String = ""
var comment: String = ""
var equip_mode: int = 0
var ages: Array[Array] = []  # Array[age_idx] of Array[Dictionary {type, value, qty}]

static var _cache: Dictionary = {}  # lower name -> AIScript


static func clear_cache() -> void:
	_cache.clear()


static func load_script(ia_name: String) -> AIScript:
	var low: String = ia_name.replace("\\", "/").strip_edges().to_lower()
	if _cache.has(low):
		return _cache[low]
	var res_path: String = GameDB.resolve_ia(ia_name)
	if res_path.is_empty() or not FileAccess.file_exists(res_path):
		return null
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return null
	var scr := AIScript.new()
	scr.script_name = ia_name
	scr._parse(f.get_as_text())
	_cache[low] = scr
	return scr


func _parse(text: String) -> void:
	ages.clear()
	for _a in range(maxi(5, GameDB.num_official_ages)):
		ages.append([])
	var cur_age: int = 0
	for raw in text.split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("#"):
			if comment.is_empty() and not line.begins_with("#Fin"):
				comment = line.substr(1).strip_edges()
			continue
		if line.begins_with("Equiper_"):
			equip_mode = int(line.substr(8))
			continue
		if line.begins_with("Age_"):
			cur_age = clampi(int(line.substr(4)) - 1, 0, ages.size() - 1)
			continue
		if line.begins_with("Ressource_"):
			var body: String = line.substr(10)
			var eq: int = body.find("=")
			if eq > 0:
				ages[cur_age].append({
					"type": StepType.RESOURCE,
					"value": int(body.substr(0, eq)) - 1,
					"qty": int(body.substr(eq + 1)),
				})
		elif line.begins_with("Batiment_"):
			var bid: String = line.substr(9).strip_edges()
			var b_idx: int = int(GameDB.building_id_map.get(bid, -1))
			if b_idx >= 0:
				ages[cur_age].append({"type": StepType.BUILDING, "value": b_idx, "qty": 1})
		elif line.begins_with("Objet_"):
			var body: String = line.substr(6)
			var eq: int = body.find("=")
			if eq > 0:
				ages[cur_age].append({
					"type": StepType.OBJECT,
					"value": int(body.substr(0, eq)) - 1,
					"qty": int(body.substr(eq + 1)),
				})
		elif line.begins_with("ChangerMode_"):
			ages[cur_age].append({
				"type": StepType.CHANGE_MODE,
				"value": int(line.substr(12)) - 1,
				"qty": 0,
			})
		elif line.begins_with("GagnerArgent_"):
			var body: String = line.substr(13)
			var eq: int = body.find("=")
			if eq > 0:
				var bid: String = body.substr(0, eq).strip_edges()
				var b_idx: int = int(GameDB.building_id_map.get(bid, -1))
				if b_idx >= 0:
					ages[cur_age].append({
						"type": StepType.EARN_GOLD_BUILDING,
						"value": b_idx,
						"qty": int(body.substr(eq + 1)),
					})
		elif line.begins_with("GagnerArgentRessource_"):
			var body: String = line.substr(22)
			var eq: int = body.find("=")
			if eq > 0:
				ages[cur_age].append({
					"type": StepType.EARN_GOLD_RESOURCE,
					"value": int(body.substr(0, eq)) - 1,
					"qty": int(body.substr(eq + 1)),
				})
		elif line == "Travailler":
			ages[cur_age].append({"type": StepType.WORK, "value": 0, "qty": 0})
		elif line == "Patrouiller":
			ages[cur_age].append({"type": StepType.PATROL, "value": 0, "qty": 0})
		elif line == "Attaquer Ennemi":
			ages[cur_age].append({"type": StepType.ATTACK_ENEMY, "value": 0, "qty": 0})
		elif line == "Attaquer Donjon":
			ages[cur_age].append({"type": StepType.ATTACK_CASTLE, "value": 0, "qty": 0})
