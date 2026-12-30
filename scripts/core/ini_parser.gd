class_name VendettaIni
extends RefCounted
## Parser for Vendetta's INI configuration files (handles ; and # comments,
## Key(idx)=Value indexed keys, quoted values, and case-insensitive lookup).

var sections_order: Array[String] = []
var _sections: Dictionary = {}  # lower_section -> { "name": original, "keys": { lower_key: value }, "indexed": { lower_base: { idx: value } } }


static func load_file(res_path: String) -> VendettaIni:
	var ini := VendettaIni.new()
	if not FileAccess.file_exists(res_path):
		push_warning("VendettaIni: missing file " + res_path)
		return ini
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		push_warning("VendettaIni: cannot open " + res_path)
		return ini
	ini.parse_text(f.get_as_text())
	ini._appliquer_options(res_path)
	return ini


const DOSSIER_DONNEES: String = "res://data/donnees/"
static var _sauvegardes: Node = null   # SaveManager


## Lays the options window values (SaveManager.options_ini) over the file,
## as VB rewrote the INI file itself
func _appliquer_options(res_path: String) -> void:
	if not res_path.begins_with(DOSSIER_DONNEES):
		return
	# a thread may not look for nodes (the worlds load in one): the main thread,
	# which reads the game data first, has found it
	if _sauvegardes == null and OS.get_thread_caller_id() == OS.get_main_thread_id():
		var arbre := Engine.get_main_loop() as SceneTree
		if arbre != null:
			_sauvegardes = arbre.root.get_node_or_null("SaveManager")
	if _sauvegardes == null:
		return
	var sm: Node = _sauvegardes
	var o: Dictionary = (sm.get("options_ini") as Dictionary).get(res_path.substr(DOSSIER_DONNEES.length()), {})
	for section in o.keys():
		for cle in o[section].keys():
			definir(section, cle, str(o[section][cle]))


## FicIni.Parametre(cle) = valeur for the loaded copy
func definir(section: String, key: String, value: String) -> void:
	var s_low: String = section.to_lower()
	if not _sections.has(s_low):
		sections_order.append(section)
		_sections[s_low] = {"name": section, "keys": {}, "indexed": {}, "entries": []}
	var sec: Dictionary = _sections[s_low]
	var k_low: String = key.to_lower()
	sec["keys"][k_low] = value
	for e in sec["entries"]:
		if e["key"] == k_low and int(e["idx"]) == -1:
			e["val"] = value
			return
	sec["entries"].append({"key": k_low, "idx": -1, "raw_key": key, "val": value})


func parse_text(text: String) -> void:
	var cur_sec_low: String = ""
	for raw_line in text.split("\n"):
		var line: String = raw_line.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with(";") or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			var sec_name: String = line.substr(1, line.length() - 2).strip_edges()
			cur_sec_low = sec_name.to_lower()
			if not _sections.has(cur_sec_low):
				sections_order.append(sec_name)
				_sections[cur_sec_low] = {
					"name": sec_name,
					"keys": {},
					"indexed": {},
					"entries": []
				}
			continue
		var eq_pos: int = line.find("=")
		if eq_pos < 0:
			continue
		var k_raw: String = line.substr(0, eq_pos).strip_edges()
		var v_raw: String = line.substr(eq_pos + 1).strip_edges()
		if v_raw.length() >= 2 and v_raw.begins_with("\"") and v_raw.ends_with("\""):
			v_raw = v_raw.substr(1, v_raw.length() - 2)
		if cur_sec_low.is_empty():
			cur_sec_low = "__root__"
			if not _sections.has(cur_sec_low):
				sections_order.append("__root__")
				_sections[cur_sec_low] = {"name": "__root__", "keys": {}, "indexed": {}, "entries": []}
		var sec: Dictionary = _sections[cur_sec_low]
		var keys: Dictionary = sec["keys"]
		var indexed: Dictionary = sec["indexed"]
		var entries: Array = sec["entries"]
		var p_open: int = k_raw.find("(")
		var p_close: int = k_raw.find(")")
		if p_open > 0 and p_close == k_raw.length() - 1:
			var base_k: String = k_raw.substr(0, p_open).strip_edges().to_lower()
			var idx_str: String = k_raw.substr(p_open + 1, p_close - p_open - 1).strip_edges()
			var idx_val: int = int(idx_str)
			if not indexed.has(base_k):
				indexed[base_k] = {}
			var map: Dictionary = indexed[base_k]
			# GetPrivateProfileString: the first of two equal keys wins
			if not map.has(idx_val):
				map[idx_val] = v_raw
				entries.append({"key": base_k, "idx": idx_val, "raw_key": k_raw, "val": v_raw})
		else:
			var k_low: String = k_raw.to_lower()
			# GetPrivateProfileString: the first of two equal keys wins. A section
			# commented out by its header alone (";[Service_4]" in Services.ini)
			# leaves its keys under the section above: VB never saw them, the
			# last-wins reading made the mercenary bounty x400 (Coefficient 120
			# for 0.3)
			if not keys.has(k_low):
				keys[k_low] = v_raw
				entries.append({"key": k_low, "idx": -1, "raw_key": k_raw, "val": v_raw})


func has_section(section: String) -> bool:
	return _sections.has(section.to_lower())


func get_str(section: String, key: String, default_val: String = "") -> String:
	var s_low: String = section.to_lower()
	if not _sections.has(s_low):
		return default_val
	var keys: Dictionary = _sections[s_low]["keys"]
	var k_low: String = key.to_lower()
	if keys.has(k_low):
		return str(keys[k_low])
	return default_val


func get_int(section: String, key: String, default_val: int = 0) -> int:
	var s: String = get_str(section, key, "")
	if s.is_empty():
		return default_val
	# VB: Integer/Long = Val(x) rounds half-to-even (CLng)
	return VB.clng(float(s))


func get_float(section: String, key: String, default_val: float = 0.0) -> float:
	var s: String = get_str(section, key, "")
	if s.is_empty():
		return default_val
	return float(s.replace(",", "."))


func get_bool(section: String, key: String, default_val: bool = false) -> bool:
	var s: String = get_str(section, key, "")
	if s.is_empty():
		return default_val
	# VB: Boolean = Val(x) is True for any nonzero value
	return float(s) != 0.0


func has_key(section: String, key: String) -> bool:
	var s_low: String = section.to_lower()
	if not _sections.has(s_low):
		return false
	return (_sections[s_low]["keys"] as Dictionary).has(key.to_lower())


func get_indexed_map(section: String, base_key: String) -> Dictionary:
	var s_low: String = section.to_lower()
	if not _sections.has(s_low):
		return {}
	var indexed: Dictionary = _sections[s_low]["indexed"]
	var b_low: String = base_key.to_lower()
	if indexed.has(b_low):
		return indexed[b_low]
	return {}


func get_entries(section: String) -> Array:
	var s_low: String = section.to_lower()
	if not _sections.has(s_low):
		return []
	return _sections[s_low]["entries"]
