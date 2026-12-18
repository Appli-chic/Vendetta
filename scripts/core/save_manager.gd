extends Node
## Handles persistent user settings, persistent player characters, and world save/load.

const SETTINGS_PATH: String = "user://settings.cfg"
const CHARS_DIR: String = "user://saves/chars"
const WORLDS_DIR: String = "user://saves/worlds"

var settings: Dictionary = {
	"language": 0,  # 0 = Français, 1 = English
	"music_enabled": true,
	"sfx_enabled": true,
	"music_volume_db": -6.0,
	"sfx_volume_db": -4.0,
	"default_speed": 10,
	"auto_restore_threshold": 0.5,
	"window_width": 1024,
	"window_height": 768,
	"fullscreen": false,
	"max_fps": 60,
	"vsync": true,
}


## Values written by the options window. VB stored them by rewriting its
## own INI files (FicIni.Parametre(...) = ...); here they are kept per data
## file ("Jeu.ini", "Francais/Messages.ini"...) and section, persisted in
## settings.cfg, and VendettaIni.load_file lays them over the shipped file.
var options_ini: Dictionary = {}   # fichier -> section -> cle -> String


func definir_option_ini(fichier: String, section: String, cle: String, valeur) -> void:
	if not options_ini.has(fichier):
		options_ini[fichier] = {}
	if not options_ini[fichier].has(section):
		options_ini[fichier][section] = {}
	options_ini[fichier][section][cle] = str(valeur)


## AffDegat.AfficherDegats for this session (-1: not changed, read the ini)
var afficher_degats_session: int = -1


func afficher_degats() -> bool:
	if afficher_degats_session >= 0:
		return afficher_degats_session == 1
	return lire_ini("Combat.ini").get_int("Degats", "AfficherDegats", 1) != 0


## After the options window: drop what was read from the data files
func recharger_options() -> void:
	GameSimulation._cfg_loaded = false
	InterfaceJoueur.touches.clear()
	var db: Node = get_node_or_null("/root/GameDB")
	if db != null and bool(db.get("is_loaded")):
		if int(db.get("lang_idx")) != int(settings["language"]):
			db.call("set_language", int(settings["language"]))
		else:
			db.call("_load_messages_and_ui")  # Messages.ini of the language


## A data INI as the game reads it (shipped file + options)
func lire_ini(fichier: String) -> VendettaIni:
	return VendettaIni.load_file("res://data/donnees/" + fichier)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(CHARS_DIR)
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			if cfg.has_section_key("vendetta", str(k)):
				settings[k] = cfg.get_value("vendetta", str(k), settings[k])
		options_ini.clear()
		if cfg.has_section("options_ini"):
			for k in cfg.get_section_keys("options_ini"):
				var parts: PackedStringArray = str(k).split("|")
				if parts.size() == 3:
					definir_option_ini(parts[0], parts[1], parts[2], cfg.get_value("options_ini", k, ""))
	var db: Node = get_node_or_null("/root/GameDB")
	if db != null and bool(db.get("is_loaded")):
		if int(db.get("lang_idx")) != int(settings["language"]):
			db.call("set_language", int(settings["language"]))
		else:
			db.call("_load_messages_and_ui")  # Messages.ini of the language
	VendettaAudio.apply_settings(
		bool(settings["music_enabled"]),
		bool(settings["sfx_enabled"]),
		float(settings["music_volume_db"]),
		float(settings["sfx_volume_db"])
	)
	call_deferred("apply_display_settings")


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("vendetta", str(k), settings[k])
	for fichier in options_ini.keys():
		for section in options_ini[fichier].keys():
			for cle in options_ini[fichier][section].keys():
				cfg.set_value("options_ini", "%s|%s|%s" % [fichier, section, cle], options_ini[fichier][section][cle])
	cfg.save(SETTINGS_PATH)
	VendettaAudio.apply_settings(
		bool(settings["music_enabled"]),
		bool(settings["sfx_enabled"]),
		float(settings["music_volume_db"]),
		float(settings["sfx_volume_db"])
	)
	apply_display_settings()


func apply_display_settings() -> void:
	Engine.max_fps = clampi(int(settings.get("max_fps", 60)), 0, 1000)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if bool(settings.get("vsync", true)) else DisplayServer.VSYNC_DISABLED
	)
	if Engine.is_embedded_in_editor():
		return
	var win: Window = get_window()
	if win == null:
		return
	if bool(settings.get("fullscreen", false)):
		if win.mode != Window.MODE_FULLSCREEN and win.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			win.mode = Window.MODE_FULLSCREEN
	else:
		if win.mode != Window.MODE_WINDOWED:
			win.mode = Window.MODE_WINDOWED
		var req_w: int = clampi(int(settings.get("window_width", 1024)), 640, 7680)
		var req_h: int = clampi(int(settings.get("window_height", 768)), 480, 4320)
		var target_sz := Vector2i(req_w, req_h)
		if win.size != target_sz:
			win.size = target_sz
			var scr: int = DisplayServer.window_get_current_screen()
			var usable: Rect2i = DisplayServer.screen_get_usable_rect(scr)
			if usable.size.x > 0 and usable.size.y > 0:
				var px: int = usable.position.x + maxi(0, (usable.size.x - req_w) / 2)
				var py: int = usable.position.y + maxi(0, (usable.size.y - req_h) / 2)
				win.position = Vector2i(px, py)


# ---------- Persistent Characters ----------
func list_characters() -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(CHARS_DIR)
	if da == null:
		return out
	da.list_dir_begin()
	var f: String = da.get_next()
	while not f.is_empty():
		if not da.current_is_dir() and f.ends_with(".json"):
			out.append(f.get_basename())
		f = da.get_next()
	da.list_dir_end()
	out.sort()
	return out


func _sanitize_filename(name_str: String) -> String:
	var invalid: Array[String] = ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]
	var res: String = name_str.strip_edges()
	for ch in invalid:
		res = res.replace(ch, "_")
	if res.is_empty():
		res = "Hero"
	return res


## Writes the given keys into the hero file and keeps the others, like the
## key-by-key INI writes of ModSavPerso (Equipe, Tresor<i>, [Interface]...).
func save_character(char_data: Dictionary, nom: String = "") -> bool:
	if nom == "":
		nom = str(char_data.get("name", ""))
	if nom == "":
		return false  # VB: If .Nom <> "" Then
	DirAccess.make_dir_recursive_absolute(CHARS_DIR)
	var cname: String = _sanitize_filename(nom)
	var path: String = CHARS_DIR + "/" + cname + ".json"
	var merged: Dictionary = load_character(nom)
	for k in char_data.keys():
		if char_data[k] is Dictionary and merged.get(k) is Dictionary:
			var sub: Dictionary = merged[k]
			for k2 in char_data[k].keys():
				sub[k2] = char_data[k][k2]
		else:
			merged[k] = char_data[k]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(merged, "\t"))
	return true


func has_character(nom: String) -> bool:
	return nom != "" and FileAccess.file_exists(CHARS_DIR + "/" + _sanitize_filename(nom) + ".json")


func load_character(cname: String) -> Dictionary:
	var safe: String = _sanitize_filename(cname)
	var path: String = CHARS_DIR + "/" + safe + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func delete_character(cname: String) -> bool:
	var safe: String = _sanitize_filename(cname)
	var path: String = CHARS_DIR + "/" + safe + ".json"
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false


# ---------- World Saves ----------
func list_world_saves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var da := DirAccess.open(WORLDS_DIR)
	if da == null:
		return out
	da.list_dir_begin()
	var f: String = da.get_next()
	while not f.is_empty():
		if not da.current_is_dir() and f.ends_with(".json"):
			var sname: String = f.get_basename()
			var data: Dictionary = load_world(sname)
			var meta: Dictionary = {
				"name": sname,
				"saved_at": str(data.get("saved_at", "")),
				"tick": int(data.get("tick_count", 0)),
				"player_name": str(data.get("player_name", "")),
				"map_size": "%dx%d" % [int(data.get("map_width", 0)), int(data.get("map_height", 0))],
			}
			out.append(meta)
		f = da.get_next()
	da.list_dir_end()
	# FileMonde lists the files by name
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["name"]).nocasecmp_to(str(b["name"])) < 0
	)
	return out


## Enregistrer_Sauvegarde_Monde: the world, its Capture_Texte description
## (.txt) and, with SavImageEnQuittant, its Capture_Ecran preview (.png)
func save_world(save_name: String, world_dict: Dictionary, texte: String = "", image: Image = null) -> bool:
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	var safe: String = _sanitize_filename(save_name)
	world_dict["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var path: String = WORLDS_DIR + "/" + safe + ".json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(world_dict))
	f.close()
	if texte != "":
		ecrire_texte_monde(save_name, texte)
	if image != null:
		image.save_png(WORLDS_DIR + "/" + safe + ".png")
	return true


## FileMonde_Click: the description (first line empty = no description)
func lire_texte_monde(save_name: String) -> String:
	var path: String = WORLDS_DIR + "/" + _sanitize_filename(save_name) + ".txt"
	if not FileAccess.file_exists(path):
		return ""
	var lignes: PackedStringArray = FileAccess.get_file_as_string(path).replace("\r\n", "\n").split("\n")
	if lignes.is_empty() or lignes[0] == "":
		return ""
	if lignes[lignes.size() - 1] == "":
		lignes.remove_at(lignes.size() - 1)
	return "\n".join(lignes)


## Monde_Changer_Commentaires (the .txt edited in place)
func ecrire_texte_monde(save_name: String, texte: String) -> void:
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	var f := FileAccess.open(WORLDS_DIR + "/" + _sanitize_filename(save_name) + ".txt", FileAccess.WRITE)
	if f != null:
		f.store_string(texte)


func chemin_apercu_monde(save_name: String) -> String:
	var path: String = WORLDS_DIR + "/" + _sanitize_filename(save_name) + ".png"
	return path if FileAccess.file_exists(path) else ""


## Monde_Changer_Nom: every file of the world is copied, then the old ones deleted
func renommer_monde(ancien: String, nouveau: String) -> void:
	if nouveau == "":
		return
	var a: String = WORLDS_DIR + "/" + _sanitize_filename(ancien)
	var n: String = WORLDS_DIR + "/" + _sanitize_filename(nouveau)
	for ext in [".json", ".txt", ".png"]:
		if FileAccess.file_exists(a + ext):
			DirAccess.copy_absolute(a + ext, n + ext)
	if a != n:
		delete_world(ancien)


func load_world(save_name: String) -> Dictionary:
	var safe: String = _sanitize_filename(save_name)
	var path: String = WORLDS_DIR + "/" + safe + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


## Monde_Supprimer
func delete_world(save_name: String) -> bool:
	var base: String = WORLDS_DIR + "/" + _sanitize_filename(save_name)
	var ok: bool = false
	for ext in [".json", ".txt", ".png"]:
		if FileAccess.file_exists(base + ext):
			ok = DirAccess.remove_absolute(base + ext) == OK or ok
	return ok
