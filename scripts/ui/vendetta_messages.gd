class_name VendettaMessages
extends RefCounted
## Faithful port of ClsJeuMessages.cls:
## Tracks player progression deltas (HP/Energy/Magic/Morale/Attack/Defense/Skills/Gold/Resources/
## Bestiary/Soldiers/Items/Emperor/Alive) and manages fading white messages & tips at (60, 30).

const MAX_MESSAGES: int = 12
const POS_X: float = 60.0
const POS_Y: float = 34.0
const LINE_H: float = 16.0

var messages: Array[Dictionary] = []  # { "text": String, "life": float, "max_life": float }

var _tracked_id: int = -1
var _alive: bool = true
var _gold: float = 0.0
var _soldiers: int = 0
var _lvl_hp: int = 0
var _lvl_en: int = 0
var _lvl_mg: int = 0
var _lvl_mo: int = 0
var _lvl_atk: int = 0
var _lvl_def: int = 0
var _resources: Array[float] = []
var _bestiary: Dictionary = {}
var _spec_skills: Array[int] = []
var _res_skills: Array[int] = []
var _srv_skills: Array[int] = []
var _obj_skills: Array[int] = []
var _item_counts: Dictionary = {}
var _fief_emperors: Dictionary = {}


func reset_tracking(sim: GameSimulation) -> void:
	_tracked_id = -1
	_fief_emperors.clear()
	if sim != null:
		for fi in range(sim.fiefs.size()):
			_fief_emperors[fi] = sim.fiefs[fi].emperor_id
		var p: VendettaCharacter = sim.get_player()
		if p != null:
			_snapshot_player(p)


func _snapshot_player(p: VendettaCharacter) -> void:
	_tracked_id = p.id
	_alive = p.alive
	_gold = p.gold + p.selected_gold
	_soldiers = p.soldiers_count
	_lvl_hp = p.lvl_hp
	_lvl_en = p.lvl_energy
	_lvl_mg = p.lvl_magic
	_lvl_mo = p.lvl_morale
	_lvl_atk = p.lvl_attack
	_lvl_def = p.lvl_defense
	_resources.clear()
	for v in p.resources:
		_resources.append(float(v))
	_bestiary = p.bestiary.duplicate()
	_spec_skills.clear()
	for v in p.special_skills: _spec_skills.append(int(v))
	_res_skills.clear()
	for v in p.resource_skills: _res_skills.append(int(v))
	_srv_skills.clear()
	for v in p.service_skills: _srv_skills.append(int(v))
	_obj_skills.clear()
	for v in p.object_skills: _obj_skills.append(int(v))
	_item_counts = _count_items(p)


func _count_items(p: VendettaCharacter) -> Dictionary:
	var counts: Dictionary = {}
	if p.selected_obj_idx >= 0:
		counts[p.selected_obj_idx] = 1
	for oi in p.equipped:
		if oi >= 0:
			counts[oi] = int(counts.get(oi, 0)) + 1
	for s in p.inventory:
		var oi: int = int(s["obj_idx"])
		if oi >= 0:
			counts[oi] = int(counts.get(oi, 0)) + int(s["count"])
	return counts


func add_message(txt: String, duration: float = 9.0) -> void:
	if txt.is_empty():
		return
	for raw_ln in txt.split("\n"):
		var ln: String = raw_ln.strip_edges(false, true)
		if ln.is_empty():
			continue
		messages.append({"text": ln, "life": duration, "max_life": duration})
		while messages.size() > MAX_MESSAGES:
			messages.pop_front()


func show_tip() -> void:
	if not bool(SaveManager.settings.get("show_tips", true)):
		return
	var tip: String = GameDB.get_random_tip()
	if not tip.is_empty():
		add_message("- " + tip, 14.0)


func clear() -> void:
	messages.clear()


func update(delta: float, sim: GameSimulation) -> void:
	for i in range(messages.size() - 1, -1, -1):
		messages[i]["life"] = float(messages[i]["life"]) - delta
		if float(messages[i]["life"]) <= 0.0:
			messages.remove_at(i)
	if sim == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	if _tracked_id != p.id:
		_snapshot_player(p)
		return

	var pref_msg: String = str(GameDB.messages_strings.get("prefixemessage", "-")) + " "
	var pref_xp: String = str(GameDB.messages_strings.get("prefixeexperience", "+")) + " "
	var gain_w: String = str(GameDB.messages_strings.get("messagegain", "Vous avez gagné"))
	var loss_w: String = str(GameDB.messages_strings.get("messageperte", "Vous avez perdu"))

	if p.alive != _alive:
		if p.alive:
			add_message(pref_msg + str(GameDB.messages_strings.get("messagevivant", "Vous êtes ressuscité.")))
		else:
			add_message(pref_msg + str(GameDB.messages_strings.get("messagemort", "Vous êtes mort.")))
		_alive = p.alive

	var cur_gold: float = p.gold + p.selected_gold
	var g_diff: int = int(floor(cur_gold - _gold))
	if g_diff >= 1:
		add_message(pref_msg + "%s %d %s" % [gain_w, g_diff, str(GameDB.messages_strings.get("messageargent", "pièces d'argent."))])
	elif g_diff <= -1:
		add_message(pref_msg + "%s %d %s" % [loss_w, -g_diff, str(GameDB.messages_strings.get("messageargent", "pièces d'argent."))])
	_gold = cur_gold

	if p.soldiers_count > _soldiers:
		var sd: int = p.soldiers_count - _soldiers
		add_message(pref_msg + "%s %d %s" % [gain_w, sd, str(GameDB.messages_strings.get("messagesoldat" if sd == 1 else "messagesoldats", "soldat."))])
	elif p.soldiers_count < _soldiers:
		var sd: int = _soldiers - p.soldiers_count
		add_message(pref_msg + "%s %d %s" % [loss_w, sd, str(GameDB.messages_strings.get("messagesoldat" if sd == 1 else "messagesoldats", "soldat."))])
	_soldiers = p.soldiers_count

	# Bestiary kills
	for rk in p.bestiary.keys():
		var old_k: int = int(_bestiary.get(rk, 0))
		var new_k: int = int(p.bestiary[rk])
		if new_k > old_k:
			var kd: int = new_k - old_k
			var ri: int = int(rk)
			var rname: String = GameDB.get_race_name(ri, false)
			add_message(pref_msg + "%s %d %s." % [str(GameDB.messages_strings.get("messagebestiaire", "Vous avez vaincu")), kd, rname.to_lower()])
	_bestiary = p.bestiary.duplicate()

	for ri in range(mini(p.resources.size(), _resources.size())):
		_resources[ri] = float(p.resources[ri])

	# Item deltas
	var new_items: Dictionary = _count_items(p)
	for oi_k in new_items.keys():
		var oi: int = int(oi_k)
		var d_it: int = int(new_items[oi_k]) - int(_item_counts.get(oi_k, 0))
		if d_it > 0 and oi >= 0 and oi < GameDB.objects.size():
			var iname: String = str(GameDB.objects[oi].get("name_plural" if d_it > 1 else "name", ""))
			add_message(pref_msg + "%s %d %s." % [gain_w, d_it, iname.to_lower()])
	for oi_k in _item_counts.keys():
		var oi: int = int(oi_k)
		var d_it: int = int(_item_counts[oi_k]) - int(new_items.get(oi_k, 0))
		if d_it > 0 and oi >= 0 and oi < GameDB.objects.size():
			var iname: String = str(GameDB.objects[oi].get("name_plural" if d_it > 1 else "name", ""))
			add_message(pref_msg + "%s %d %s." % [loss_w, d_it, iname.to_lower()])
	_item_counts = new_items

	# XP stat level-ups
	if p.lvl_hp > _lvl_hp:
		add_message(pref_xp + "%d %s" % [p.lvl_hp - _lvl_hp, str(GameDB.messages_strings.get("messagevie", "niveau supplémentaire en vie."))])
	_lvl_hp = p.lvl_hp
	if p.lvl_energy > _lvl_en:
		add_message(pref_xp + "%d %s" % [p.lvl_energy - _lvl_en, str(GameDB.messages_strings.get("messageenergie", "niveau supplémentaire en énergie."))])
	_lvl_en = p.lvl_energy
	if p.lvl_magic > _lvl_mg:
		add_message(pref_xp + "%d %s" % [p.lvl_magic - _lvl_mg, str(GameDB.messages_strings.get("messagemagie", "niveau supplémentaire en magie."))])
	_lvl_mg = p.lvl_magic
	if p.lvl_morale > _lvl_mo:
		add_message(pref_xp + "%d %s" % [p.lvl_morale - _lvl_mo, str(GameDB.messages_strings.get("messagemoral", "niveau supplémentaire en moral."))])
	_lvl_mo = p.lvl_morale
	if p.lvl_attack > _lvl_atk:
		add_message(pref_xp + "%d %s" % [p.lvl_attack - _lvl_atk, str(GameDB.messages_strings.get("messageattaque", "niveau supplémentaire en attaque."))])
	_lvl_atk = p.lvl_attack
	if p.lvl_defense > _lvl_def:
		add_message(pref_xp + "%d %s" % [p.lvl_defense - _lvl_def, str(GameDB.messages_strings.get("messagedefense", "niveau supplémentaire en défense."))])
	_lvl_def = p.lvl_defense

	# Skill level-ups
	var comp_word: String = str(GameDB.messages_strings.get("messagecompetence", "niveau à la compétence"))
	for i in range(mini(p.special_skills.size(), _spec_skills.size())):
		if int(p.special_skills[i]) > _spec_skills[i] and i < GameDB.special_skills.size():
			add_message(pref_xp + "%d %s %s." % [int(p.special_skills[i]) - _spec_skills[i], comp_word, GameDB.special_skills[i].to_lower()])
		_spec_skills[i] = int(p.special_skills[i])
	for i in range(mini(p.resource_skills.size(), _res_skills.size())):
		if int(p.resource_skills[i]) > _res_skills[i] and i < GameDB.resources.size():
			add_message(pref_xp + "%d %s %s." % [int(p.resource_skills[i]) - _res_skills[i], comp_word, str(GameDB.resources[i].get("skill_name", "")).to_lower()])
		_res_skills[i] = int(p.resource_skills[i])
	for i in range(mini(p.service_skills.size(), _srv_skills.size())):
		if int(p.service_skills[i]) > _srv_skills[i] and i + 1 < GameDB.services.size():
			add_message(pref_xp + "%d %s %s." % [int(p.service_skills[i]) - _srv_skills[i], comp_word, str(GameDB.services[i + 1].get("skill_name", "")).to_lower()])
		_srv_skills[i] = int(p.service_skills[i])
	for i in range(mini(p.object_skills.size(), _obj_skills.size())):
		if int(p.object_skills[i]) > _obj_skills[i] and i < GameDB.object_skills.size():
			add_message(pref_xp + "%d %s %s." % [int(p.object_skills[i]) - _obj_skills[i], comp_word, str(GameDB.object_skills[i].get("name", "")).to_lower()])
		_obj_skills[i] = int(p.object_skills[i])

	# Emperor announcements
	for fi in range(sim.fiefs.size()):
		var f: Fief = sim.fiefs[fi]
		var prev_emp: int = int(_fief_emperors.get(fi, -1))
		if f.emperor_id != prev_emp:
			if f.emperor_id >= 0 and f.emperor_id < sim.characters.size():
				var ec: VendettaCharacter = sim.characters[f.emperor_id]
				var age_d: Dictionary = GameDB.fief_ages[clampi(f.age, 0, GameDB.fief_ages.size() - 1)]
				var ttl: String = str(age_d["emperor_title_f"] if ec.female else age_d["emperor_title_m"])
				var v_str: String = str(GameDB.messages_strings.get("messageempereurviem" if not ec.female else "messageempereurvief", " est devenu "))
				add_message(pref_msg + "%s%s%s (%s)." % [ec.name, v_str, ttl, f.name])
			_fief_emperors[fi] = f.emperor_id


func draw(canvas: CanvasItem, font: Font) -> void:
	for i in range(messages.size()):
		var m: Dictionary = messages[i]
		var alpha: float = clampf(float(m["life"]) / 1.5, 0.0, 1.0)
		var pos := Vector2(POS_X, POS_Y + float(i) * LINE_H)
		canvas.draw_string(font, pos + Vector2(1.0, 1.0), str(m["text"]), HORIZONTAL_ALIGNMENT_LEFT, 900, 12, Color(0.0, 0.0, 0.0, alpha * 0.75))
		canvas.draw_string(font, pos, str(m["text"]), HORIZONTAL_ALIGNMENT_LEFT, 900, 12, Color(1.0, 1.0, 1.0, alpha))
