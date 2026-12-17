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
	"day_night_enabled": false,
	"show_damage_numbers": true,
	"show_tips": true,
	"auto_restore_threshold": 0.5,
	"window_width": 1024,
	"window_height": 768,
	"fullscreen": false,
	"max_fps": 60,
	"vsync": true,
}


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
	var db: Node = get_node_or_null("/root/GameDB")
	if db != null and bool(db.get("is_loaded")):
		db.call("set_language", int(settings["language"]))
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


func save_character(char_data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(CHARS_DIR)
	var cname: String = _sanitize_filename(str(char_data.get("name", "Hero")))
	var path: String = CHARS_DIR + "/" + cname + ".json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(char_data, "\t"))
	return true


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
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["saved_at"]) > str(b["saved_at"])
	)
	return out


func save_world(save_name: String, world_dict: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(WORLDS_DIR)
	var safe: String = _sanitize_filename(save_name)
	world_dict["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var path: String = WORLDS_DIR + "/" + safe + ".json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(world_dict))
	return true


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


func delete_world(save_name: String) -> bool:
	var safe: String = _sanitize_filename(save_name)
	var path: String = WORLDS_DIR + "/" + safe + ".json"
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false
