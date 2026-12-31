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
	"window_width": 0,       # windowed size; 0 = maximized on the current screen
	"window_height": 0,
	"fullscreen": true,      # borderless at the screen's native resolution
	"max_fps": 0,            # 0 = unlimited
	"vsync": false,
	"ui_scale": 0,           # 0 = auto (DisplaySettings.auto_scale), else 1..8
	"zoom_camera": 1.0,      # mouse-wheel zoom, times the resolution's default
	"smooth_motion": true,   # draw characters between simulation ticks
	"enhanced_fx": true,     # ground shadows, effect glow, hit flashes
	"settings_version": SETTINGS_VERSION,
}

## 2: native resolution / unlimited FPS defaults replace the 1024x768, 60 FPS,
## VSync ones saved by earlier builds
## 3: complex pathfinding and the end-of-game statistics become the defaults
## (the options window saved every value, so the old defaults are stored)
## 4: do not open Doc_Stastistiques.html in the browser on exit by default
const SETTINGS_VERSION: int = 4

## Options the window no longer shows: always the data files' value, whatever
## an earlier build saved (section|key, in any data file)
const OPTIONS_FIXES: Array[String] = ["Terrains|TerrainOptimise", "Terrains|TerrainAnime", "Temps|Afficher"]

signal ui_scale_changed(scale: float)
var _ui_scale: float = 1.0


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
	if DisplayServer.get_name() != "headless":
		get_window().size_changed.connect(_update_ui_scale)
	load_settings()


## Alt+Enter anywhere: full screen <-> window
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.alt_pressed and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER):
			settings["fullscreen"] = not bool(settings.get("fullscreen", true))
			save_settings()
			get_viewport().set_input_as_handled()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			if cfg.has_section_key("vendetta", str(k)):
				settings[k] = cfg.get_value("vendetta", str(k), settings[k])
		var version: int = int(settings["settings_version"]) if cfg.has_section_key("vendetta", "settings_version") else 0
		if version < 2:
			settings["window_width"] = 0
			settings["window_height"] = 0
			settings["fullscreen"] = true
			settings["max_fps"] = 0
			settings["vsync"] = false
		options_ini.clear()
		if cfg.has_section("options_ini"):
			for k in cfg.get_section_keys("options_ini"):
				var parts: PackedStringArray = str(k).split("|")
				if parts.size() == 3 and not OPTIONS_FIXES.has(parts[1] + "|" + parts[2]):
					definir_option_ini(parts[0], parts[1], parts[2], cfg.get_value("options_ini", k, ""))
		if version < 3:
			definir_option_ini("Jeu.ini", "Jeu", "Regle3", "2")
			definir_option_ini("Documents.ini", "Documents", "EnregistrerStastistiques", "1")
		if version < 4:
			definir_option_ini("Documents.ini", "Documents", "AfficherStastistiquesEnQuittant", "0")
		# no longer options: always on
		settings["smooth_motion"] = true
		settings["enhanced_fx"] = true
		if version < SETTINGS_VERSION:
			settings["settings_version"] = SETTINGS_VERSION
			save_settings()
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


## Behind another window, the system may hand out one image a second to a game
## that waits for the screen (V-Sync on X11), and the world moves with the
## images: it seemed paused. In the background nothing waits for the screen,
## and the images are counted instead.
const FPS_EN_FOND: int = 60
var en_fond: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		en_fond = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		_appliquer_cadence()


func _appliquer_cadence() -> void:
	var fps: int = maxi(0, int(settings.get("max_fps", 0)))
	if en_fond:
		fps = FPS_EN_FOND if fps == 0 else mini(fps, FPS_EN_FOND)
	Engine.max_fps = fps
	if DisplayServer.get_name() == "headless":
		return
	var attendre: bool = bool(settings.get("vsync", false)) and not en_fond
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if attendre else DisplayServer.VSYNC_DISABLED)


func apply_display_settings() -> void:
	_appliquer_cadence()
	if DisplayServer.get_name() == "headless":
		return
	var win: Window = get_window()
	if win == null:
		return
	if not Engine.is_embedded_in_editor():
		_apply_window_mode(win)
	_update_ui_scale()


## "Résolution" chosen in the options; ZERO = Automatique
## ZERO: the screen's own size (also a saved size equal to it, or one too big
## for this screen)
func resolution() -> Vector2i:
	var r := Vector2i(int(settings.get("window_width", 0)), int(settings.get("window_height", 0)))
	var ecran: Vector2i = DisplaySettings.screen_size()
	if r == ecran or r.x > ecran.x or r.y > ecran.y:
		return Vector2i.ZERO
	return r


## Full screen always covers the whole screen (Linux cannot switch the
## monitor's video mode): a chosen resolution is then rendered and stretched
## to it by _update_ui_scale. In a window, the window takes that size.
func _apply_window_mode(win: Window) -> void:
	if bool(settings.get("fullscreen", true)):
		if win.mode != Window.MODE_FULLSCREEN and win.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			win.mode = Window.MODE_FULLSCREEN
		return
	var res: Vector2i = resolution()
	if res.x <= 0 or res.y <= 0:
		if win.mode != Window.MODE_MAXIMIZED:
			win.mode = Window.MODE_MAXIMIZED
		return
	var etait_fenetre: bool = win.mode == Window.MODE_WINDOWED
	if not etait_fenetre:
		win.mode = Window.MODE_WINDOWED
	_redimensionner(win, res)
	if not etait_fenetre:
		# Leaving full screen / maximized, the window manager restores the old
		# size a moment later: size it again once that is done
		await get_tree().create_timer(0.2).timeout
		if is_instance_valid(win) and win.mode == Window.MODE_WINDOWED and resolution() == res:
			_redimensionner(win, res)


func _redimensionner(win: Window, res: Vector2i) -> void:
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var taille: Vector2i = DisplaySettings.taille_fenetre(res, usable.size)
	if win.size != taille:
		win.size = taille
	if usable.size.x > 0 and usable.size.y > 0:
		win.position = usable.position + ((usable.size - taille) / 2).max(Vector2i.ZERO)


## How the game is scaled in the window (DisplaySettings.mode_affichage);
## runs again on every resize
func _update_ui_scale() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var win: Window = get_window()
	if win == null:
		return
	# project.godot keeps canvas_items / expand (1024 x 768) for headless runs
	# and the first frame; a real window is set up here
	var m: Dictionary = DisplaySettings.mode_affichage(win.size, resolution(), int(settings.get("ui_scale", 0)))
	if m["mode"] == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		if win.content_scale_size != m["taille"]:
			win.content_scale_size = m["taille"]
	if win.content_scale_mode != m["mode"]:
		win.content_scale_mode = m["mode"]
	if not is_equal_approx(win.content_scale_factor, float(m["facteur"])):
		win.content_scale_factor = float(m["facteur"])
	var s: float = float(m["echelle"])
	if not is_equal_approx(s, _ui_scale):
		_ui_scale = s
		ui_scale_changed.emit(s)


## The game runs inside the editor's Game tab: Godot then ignores full screen
## and window size requests (the editor owns that window)
static func fenetre_integree() -> bool:
	return Engine.is_embedded_in_editor()


## Screen pixels per interface pixel (1 in headless runs)
func ui_scale() -> float:
	return _ui_scale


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


## What a game writes in a hero's file: their progress. Their look is only chosen
## in the menu: in a game they may be a wolf for a while
func save_character_progress(char_data: Dictionary) -> bool:
	var fiche: Dictionary = load_character(str(char_data.get("name", "")))
	var d: Dictionary = char_data.duplicate()
	for k: String in ["choose_appearance", "race_sprite_file", "appearance_files"]:
		if fiche.has(k):
			d.erase(k)
	return save_character(d)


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


func world_exists(save_name: String) -> bool:
	var safe: String = _sanitize_filename(save_name)
	return FileAccess.file_exists(WORLDS_DIR + "/" + safe + ".json")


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
