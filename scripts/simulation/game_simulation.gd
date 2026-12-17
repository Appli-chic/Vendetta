class_name GameSimulation
extends RefCounted
## Master headless-safe Vendetta simulation engine.

signal log_message(text: String)
signal sfx_requested(filename: String)
signal world_sfx_requested(effect_idx: int, world_x: float, world_y: float, half_extent: float)
signal music_mood_changed(mood: String, optional: bool)
signal game_ended(is_victory: bool)
signal objectives_updated(objectives: Array[String])

var world: WorldMap = WorldMap.new()
var fiefs: Array[Fief] = []
var castles: Array[VendettaBuilding] = []
var houses: Array[VendettaBuilding] = []
var characters: Array[VendettaCharacter] = []
var projectiles: Array[VendettaCharacter] = []
var resources: Array[ResourceNode] = []
var treasures: Array[Treasure] = []
var decors: Array[Decor] = []
var effects: Array[VisualEffect] = []
var floating_texts: Array[Dictionary] = []  # { x, y, text, color_type, critical, life }

var combat: CombatSystem = CombatSystem.new()
var ai: AIController = AIController.new()
var campaign: CampaignScripts = CampaignScripts.new()

var tick_count: int = 0
var _slow_accum: int = 0
var elapsed_seconds: float = 0.0
var paused: bool = false
var speed_hz: int = 10
var age_speed_coef: float = 1.0
var difficulty: int = 1

var day_night_enabled: bool = false
var day_hour: float = 9.0

var victory_standard: bool = true
var defeat_standard: bool = true
var victory: bool = false
var defeat: bool = false
var objectives: Array[String] = []
var chrono_ticks: int = -1
var chrono_label: String = ""

var event_log: Array[String] = []
var stats: Dictionary = {"buildings_destroyed": 0}
var player_char_ids: Array[int] = [0]
var active_player_idx: int = 0
var _next_temp_id: int = 100000
var _next_treasure_id: int = 1
var _last_music_mood: String = ""
var _last_music_optional: bool = false


func reset_empty() -> void:
	fiefs.clear()
	castles.clear()
	houses.clear()
	characters.clear()
	projectiles.clear()
	resources.clear()
	treasures.clear()
	decors.clear()
	effects.clear()
	floating_texts.clear()
	event_log.clear()
	objectives.clear()
	tick_count = 0
	_slow_accum = 0
	elapsed_seconds = 0.0
	paused = false
	victory = false
	defeat = false
	victory_standard = true
	defeat_standard = true
	chrono_ticks = -1
	chrono_label = ""
	stats = {"buildings_destroyed": 0}
	_next_temp_id = 100000
	_next_treasure_id = 1
	player_char_ids = [0]
	active_player_idx = 0
	campaign.mission_id = ""
	day_hour = float(GameDB.time_cfg.get("start_hour", 9.0))


func next_temp_entity_id() -> int:
	_next_temp_id += 1
	return _next_temp_id


func get_player() -> VendettaCharacter:
	if characters.is_empty():
		return null
	if active_player_idx >= 0 and active_player_idx < player_char_ids.size():
		var pid: int = player_char_ids[active_player_idx]
		if pid >= 0 and pid < characters.size():
			return characters[pid]
	return characters[0]


func cmd_switch_player(prev: bool = false) -> VendettaCharacter:
	if player_char_ids.size() <= 1:
		return get_player()
	var old_p: VendettaCharacter = get_player()
	if old_p != null:
		old_p.is_player = false
	if prev:
		active_player_idx = (active_player_idx - 1 + player_char_ids.size()) % player_char_ids.size()
	else:
		active_player_idx = (active_player_idx + 1) % player_char_ids.size()
	var new_p: VendettaCharacter = get_player()
	if new_p != null:
		new_p.is_player = true
		new_p.is_ai = false
	return new_p


func get_character(cid: int) -> VendettaCharacter:
	if cid >= 0 and cid < characters.size():
		return characters[cid]
	for p in projectiles:
		if p.id == cid:
			return p
	return null


func get_house(hid: int) -> VendettaBuilding:
	if hid >= 0 and hid < houses.size():
		return houses[hid]
	return null


func get_castle(fid: int) -> VendettaBuilding:
	if fid >= 0 and fid < castles.size():
		return castles[fid]
	return null


func get_resource_node(rid: int) -> ResourceNode:
	if rid >= 0 and rid < resources.size():
		return resources[rid]
	return null


func get_treasure(tid: int) -> Treasure:
	for tr in treasures:
		if tr.id == tid and tr.active:
			return tr
	return null


func emit_log(msg: String) -> void:
	if msg.is_empty():
		return
	event_log.append(msg)
	if event_log.size() > 80:
		event_log.pop_front()
	log_message.emit(msg)


func set_objectives(objs: Array) -> void:
	var typed_objs: Array[String] = []
	for o in objs:
		typed_objs.append(str(o))
	if typed_objs != objectives:
		objectives = typed_objs
		objectives_updated.emit(objectives)


func spawn_effect(effect_idx: int, px: float, py: float, tw: int = 0, th: int = 0) -> void:
	if effect_idx < 0 or effect_idx >= GameDB.effects.size():
		return
	var ve := VisualEffect.new()
	ve.init_effect(effect_idx, px, py, tw, th)
	if ve.active:
		effects.append(ve)
		var ed: Dictionary = GameDB.effects[effect_idx]
		var snd: String = str(ed.get("sound", ""))
		if not snd.is_empty():
			var ew: int = int(ed.get("width", 48))
			var eh: int = int(ed.get("height", 48))
			var cx: float = ve.x + float(ew) * 0.5
			var cy: float = ve.y + float(eh) * 0.5
			var half_ext: float = float(eh) * 0.5
			world_sfx_requested.emit(effect_idx, cx, cy, half_ext)


func spawn_floating_text(px: float, py: float, txt: String, critical: bool = false, color_type: int = 0) -> void:
	floating_texts.append({
		"x": px,
		"y": py - 6.0,
		"text": txt,
		"critical": critical,
		"color_type": color_type,  # 0=dmg(red), 1=heal(blue/green), 2=gold(yellow), 3=status(white)
		"life": 15,
	})


func create_treasure(px: float, py: float) -> Treasure:
	var tr := Treasure.new()
	tr.id = _next_treasure_id
	_next_treasure_id += 1
	tr.x = clampf(px, 0.0, float(maxi(0, world.pixel_w - 26)))
	tr.y = clampf(py, 0.0, float(maxi(0, world.pixel_h - 26)))
	treasures.append(tr)
	return tr


func pickup_treasure(c: VendettaCharacter, tr: Treasure) -> void:
	if not tr.active:
		return
	if tr.gold > 0.0:
		c.gold += tr.gold
		spawn_floating_text(c.x + 12.0, c.y, "+%d$" % int(round(tr.gold)), false, 2)
		tr.gold = 0.0
	var gained_res: Array[String] = []
	for rk in tr.resources.keys().duplicate():
		var ri: int = int(rk)
		var avail: float = float(tr.resources[rk])
		var cap: float = c.max_resources() - c.get_resource(ri)
		var take: float = minf(avail, cap)
		if take > 0.0:
			c.add_resource(ri, take)
			tr.resources[rk] = avail - take
			var taken_i: int = int(floor(take + 0.0001))
			if taken_i >= 1 and ri >= 0 and ri < GameDB.resources.size():
				gained_res.append("%d %s" % [taken_i, str(GameDB.resources[ri].get("name", "")).to_lower()])
		if float(tr.resources[rk]) < 0.5:
			tr.resources.erase(rk)
	if c == get_player() and not gained_res.is_empty():
		var pref_msg: String = str(GameDB.messages_strings.get("prefixemessage", "-"))
		var gain_w: String = str(GameDB.messages_strings.get("messagegain", "Vous avez gagné"))
		emit_log("%s %s %s." % [pref_msg, gain_w, ", ".join(gained_res)])
	for i in range(tr.items.size() - 1, -1, -1):
		var it: Dictionary = tr.items[i]
		var oi: int = int(it["obj_idx"])
		if c.can_add_inventory_item(oi):
			c.add_inventory_item(oi, 1)
			it["count"] = int(it["count"]) - 1
			if int(it["count"]) <= 0:
				tr.items.remove_at(i)
	if tr.is_empty():
		tr.active = false


func spawn_summons(master: VendettaCharacter, race_idx: int, qty: int, qty_max: int, ia_file: String, eff_idx: int) -> void:
	var existing: int = 0
	for c in characters:
		if c.is_summon and c.master_id == master.id and c.race_idx == race_idx and c.alive:
			existing += 1
	var to_spawn: int = qty
	if qty_max > 0:
		to_spawn = mini(qty, maxi(0, qty_max - existing))
	if to_spawn <= 0:
		return

	for i in range(to_spawn):
		var cid: int = characters.size()
		var s := VendettaCharacter.new()
		s.init_from_race(cid, race_idx, false, master.fief_id, master.team_id)
		s.is_summon = true
		s.is_player = false
		s.is_ai = true
		s.master_id = master.id
		if not ia_file.is_empty():
			s.ai_script_name = ia_file
			s.use_ai_script = true
		else:
			s.use_ai_script = false
		var ang: float = float(i) * (TAU / float(maxi(1, to_spawn)))
		s.master_offset_x = cos(ang) * 44.0
		s.master_offset_y = sin(ang) * 44.0
		s.x = clampf(master.x + s.master_offset_x, 0.0, float(world.pixel_w - s.width))
		s.y = clampf(master.y + s.master_offset_y, 0.0, float(world.pixel_h - s.height))
		s.dir_x = s.x
		s.dir_y = s.y
		s.give_race_starting_equipment(true)
		characters.append(s)

		var h := VendettaBuilding.new()
		h.id = cid
		h.owner_id = cid
		h.hp = 0.0
		houses.append(h)
		master.soldiers_count += 1
		if eff_idx >= 0:
			spawn_effect(eff_idx, s.x, s.y, s.width, s.height)


func on_character_resurrected(c: VendettaCharacter) -> void:
	if c.team_id != c.original_team_id:
		c.team_id = c.original_team_id
		for s in characters:
			if s.is_summon and s.master_id == c.id:
				s.team_id = c.original_team_id
	if c.fief_id >= 0 and c.fief_id < fiefs.size() and not c.is_summon and not c.is_projectile:
		fiefs[c.fief_id].dead_count = maxi(0, fiefs[c.fief_id].dead_count - 1)
	if c.is_player:
		emit_log(GameDB.tr_ui("MessageVivant", "Vous êtes ressuscité."))


func respawn_or_remove_resource(rn: ResourceNode) -> void:
	var pos: Vector2i = find_free_resource_spot()
	if pos.x >= 0:
		rn.x = pos.x
		rn.y = pos.y
		rn.qty = rn.max_qty
	else:
		rn.qty = 0.0


# ---------- Setup Modes ----------
func setup_custom_world(cfg: Node) -> void:
	reset_empty()
	difficulty = int(cfg.difficulty)
	day_night_enabled = bool(cfg.day_night_enabled)
	var spd_idx: int = clampi(int(cfg.age_speed_idx), 0, maxi(0, GameDB.age_speeds.size() - 1))
	age_speed_coef = float(GameDB.age_speeds[spd_idx].get("coef", 1.0)) if spd_idx < GameDB.age_speeds.size() else 1.0

	var map_res_spawns: Array = []
	var map_castle_pts: Array = []
	var has_map_res_img: bool = false
	if bool(cfg.use_premade_map):
		var map_data: Dictionary = world.load_premade_map(str(cfg.premade_map_name))
		map_castle_pts = map_data.get("castle_positions", []).duplicate()
		map_castle_pts.shuffle()
		map_res_spawns = map_data.get("resource_spawns", [])
		has_map_res_img = bool(map_data.get("has_resources_image", false))
	else:
		world.init_size(int(cfg.world_width), int(cfg.world_height), int(cfg.world_preset_idx))
		world.generate_procedural(int(cfg.world_preset_idx))

	var f_cfgs: Array = cfg.fief_configs
	if f_cfgs.is_empty():
		f_cfgs = [{"people_idx": 0, "team_id": 1, "citizens": 10, "name": "Valoria"}, {"people_idx": 0, "team_id": 2, "citizens": 10, "name": "Kragorn"}]

	var start_age: int = clampi(int(cfg.starting_age), 0, GameDB.num_official_ages - 1)
	var sr_tier: Dictionary = GameDB.starting_resources[clampi(int(cfg.starting_resources_tier), 0, GameDB.starting_resources.size() - 1)]

	# Fiefs & Castles
	for fi in range(f_cfgs.size()):
		var fc: Dictionary = f_cfgs[fi]
		var ppl_i: int = clampi(int(fc.get("people_idx", 0)), 0, GameDB.peoples.size() - 1)
		var team_i: int = int(fc.get("team_id", fi + 1))
		var fief := Fief.new()
		fief.init_fief(fi, ppl_i, team_i, str(fc.get("name", "")))
		fief.age = start_age
		var c_res: float = float(sr_tier.get("castle_res", 0.0))
		for ri in range(GameDB.resources.size()):
			if int(GameDB.resources[ri].get("age", 0)) <= start_age:
				fief.set_resource(ri, c_res)
		fiefs.append(fief)

		var cs := VendettaBuilding.new()
		var cx: int = 0
		var cy: int = 0
		if fi < map_castle_pts.size():
			var pt: Vector2i = map_castle_pts[fi]
			cx = pt.x
			cy = pt.y
		cs.init_as_castle(fi, ppl_i, team_i, cx, cy, start_age)
		castles.append(cs)

	if map_castle_pts.size() < fiefs.size():
		place_castles_procedurally(map_castle_pts.size())

	if not bool(cfg.use_premade_map):
		world.build_roads_between_castles(castles, decors)

	# Resources
	if bool(cfg.use_premade_map) and has_map_res_img:
		for ri in range(map_res_spawns.size()):
			var sp: Dictionary = map_res_spawns[ri]
			var rn := ResourceNode.new()
			rn.init_node(ri, int(sp["terrain_res_idx"]), int(sp["x"]), int(sp["y"]))
			resources.append(rn)
	else:
		var count_res: int = 0
		if bool(cfg.use_premade_map):
			count_res = maxi(1, world.count_buildable_tiles() / 300)
		else:
			var cfg_rc: int = int(cfg.get("resource_count")) if cfg.get("resource_count") != null else 0
			count_res = (cfg_rc + 1) if cfg_rc > 0 else maxi(16, int(float(world.width * world.height) * float(cfg.resource_density)))
		var n_tr: int = maxi(1, GameDB.terrain_resources.size())
		for _ri in range(count_res):
			var pos: Vector2i = find_free_resource_spot()
			if pos.x >= 0:
				var rn := ResourceNode.new()
				rn.init_node(resources.size(), randi() % n_tr, pos.x, pos.y)
				resources.append(rn)

	# Characters & houses
	var hero_data: Dictionary = _resolve_hero_data(cfg)
	var extra_heroes: Array[Dictionary] = _resolve_extra_heroes(cfg)
	player_char_ids.clear()
	active_player_idx = 0
	var cid: int = 0
	for fi in range(f_cfgs.size()):
		var fc: Dictionary = f_cfgs[fi]
		var cit_count: int = maxi(1, int(fc.get("citizens", 8)))
		if fi == 0 and extra_heroes.size() + 1 > cit_count:
			cit_count = extra_heroes.size() + 1
		var fief: Fief = fiefs[fi]
		var cs: VendettaBuilding = castles[fi]
		for j in range(cit_count):
			var ch := VendettaCharacter.new()
			var is_p: bool = (fi == 0 and j == 0)
			var is_extra_hero: bool = (fi == 0 and j > 0 and j - 1 < extra_heroes.size())
			if is_p:
				ch.init_from_race(cid, int(hero_data.get("race_idx", 0)), bool(hero_data.get("female", false)), fi, fief.team_id)
				apply_hero_override(ch, hero_data)
				ch.is_player = true
				ch.is_ai = false
				player_char_ids.append(cid)
			elif is_extra_hero:
				var eh: Dictionary = extra_heroes[j - 1]
				ch.init_from_race(cid, int(eh.get("race_idx", 0)), bool(eh.get("female", false)), fi, fief.team_id)
				apply_hero_override(ch, eh)
				ch.is_player = false
				ch.is_ai = true
				player_char_ids.append(cid)
			else:
				ch.init_from_race(cid, 0, randf() > 0.5, fi, fief.team_id)
				ch.is_player = false
				ch.is_ai = true
				if fief.people_idx == 0:
					if randf() < GameDB.chance_random_race and not GameDB.playable_race_indices.is_empty():
						var r_i: int = GameDB.playable_race_indices[randi() % GameDB.playable_race_indices.size()]
						ch.init_from_race(cid, r_i, randf() > 0.5, fi, fief.team_id)
					if not GameDB.ai_player_list.is_empty():
						ch.ai_script_name = GameDB.ai_player_list[randi() % GameDB.ai_player_list.size()]
						ch.use_ai_script = true
				else:
					apply_people_monster(ch, fief.people_idx, -1)
				ch.give_race_starting_equipment(true)

			ch.resurrection_lives = int(cfg.resurrection_lives)
			ch.resurrection_speed = 2.5 * float(cfg.resurrection_speed)
			if not is_p or hero_data.get("persistent_loaded", false) == false:
				ch.gold = maxf(ch.gold, float(sr_tier.get("char_gold", 100.0)))
				var c_res_amt: float = float(sr_tier.get("char_res", 0.0))
				if c_res_amt > 0.0 and not bool(GameDB.races[ch.race_idx].get("start_no_resources", false)):
					for ri in range(GameDB.resources.size()):
						if bool(GameDB.resources[ri].get("edible", false)) or bool(GameDB.resources[ri].get("needed_build", false)):
							ch.set_resource(ri, c_res_amt)

			var ep: Vector2 = cs.entry_world_pos(ch.width, ch.height)
			ch.x = ep.x + randf_range(-24.0, 24.0)
			ch.y = ep.y + randf_range(16.0, 48.0)
			ch.dir_x = ch.x
			ch.dir_y = ch.y
			characters.append(ch)

			var h := VendettaBuilding.new()
			h.id = cid
			h.owner_id = cid
			h.hp = 0.0
			houses.append(h)
			cid += 1

	recount_fief_citizens()
	_last_music_mood = ""
	_emit_music_mood("Debut", false)


func setup_battlefield(cfg: Node) -> void:
	reset_empty()
	var map_res_spawns: Array = []
	var has_map_res_img: bool = false
	if bool(cfg.use_premade_map):
		var map_data: Dictionary = world.load_premade_map(str(cfg.premade_map_name))
		map_res_spawns = map_data.get("resource_spawns", [])
		has_map_res_img = bool(map_data.get("has_resources_image", false))
	else:
		world.init_size(int(cfg.world_width), int(cfg.world_height), int(cfg.world_preset_idx))
		world.generate_procedural(int(cfg.world_preset_idx))
	var f_cfgs: Array = cfg.fief_configs
	if f_cfgs.size() < 2:
		f_cfgs = [{"people_idx": 0, "team_id": 1, "citizens": 12, "name": "Armée Alliée"}, {"people_idx": 0, "team_id": 2, "citizens": 12, "name": "Armée Adverse"}]

	var hero_data: Dictionary = _resolve_hero_data(cfg)
	var cid: int = 0
	for fi in range(mini(2, f_cfgs.size())):
		var fc: Dictionary = f_cfgs[fi]
		var ppl_i: int = clampi(int(fc.get("people_idx", 0)), 0, GameDB.peoples.size() - 1)
		var team_i: int = int(fc.get("team_id", fi + 1))
		var fief := Fief.new()
		fief.init_fief(fi, ppl_i, team_i, str(fc.get("name", "Armée %d" % (fi + 1))))
		fiefs.append(fief)
		var cs := VendettaBuilding.new()
		cs.init_as_castle(fi, ppl_i, team_i, 120 if fi == 0 else world.pixel_w - 250, world.pixel_h / 2 - 64, 2)
		cs.hp = 0.0
		cs.built = false
		castles.append(cs)

		var base_x: float = clampf(float(world.pixel_w) * 0.3, 128.0, maxf(128.0, float(world.pixel_w) - 400.0)) if fi == 0 else clampf(float(world.pixel_w) * 0.7, 300.0, maxf(300.0, float(world.pixel_w) - 160.0))
		var base_y: float = float(world.pixel_h) * 0.5 - 120.0
		var cnt: int = maxi(1, int(fc.get("citizens", 12)))
		for j in range(cnt):
			var ch := VendettaCharacter.new()
			var is_p: bool = (fi == 0 and j == 0)
			if is_p:
				ch.init_from_race(cid, int(hero_data.get("race_idx", 0)), bool(hero_data.get("female", false)), fi, team_i)
				apply_hero_override(ch, hero_data)
				ch.is_player = true
				ch.is_ai = false
			else:
				ch.init_from_race(cid, 0, false, fi, team_i)
				if ppl_i > 0:
					apply_people_monster(ch, ppl_i, -1)
				ch.is_player = false
				ch.is_ai = true
				ch.use_ai_script = false
				ch.is_summon = (fi == 0)
				ch.master_id = 0 if fi == 0 else -1
				ch.attitude = 2
			# Battlefield combat gear
			var tier_items: Array = [13, 19, 37] if int(cfg.battlefield_equip_tier) >= 2 else [12, 18]
			for oi in tier_items:
				if oi < GameDB.objects.size():
					ch.add_inventory_item(oi, 1)
					ch.equip_best_slot_from_inventory_item(oi)
			ch.x = base_x + float(j / 6) * 32.0
			ch.y = base_y + float(j % 6) * 36.0
			ch.dir_x = ch.x
			ch.dir_y = ch.y
			characters.append(ch)
			var h := VendettaBuilding.new()
			h.id = cid
			h.owner_id = cid
			houses.append(h)
			cid += 1

	# Resources on battlefield (matches ModMain.bas:1138 Placer_Ressources)
	if bool(cfg.use_premade_map) and has_map_res_img:
		for ri in range(map_res_spawns.size()):
			var sp: Dictionary = map_res_spawns[ri]
			var rn := ResourceNode.new()
			rn.init_node(ri, int(sp["terrain_res_idx"]), int(sp["x"]), int(sp["y"]))
			resources.append(rn)
	else:
		var count_res: int = maxi(1, world.count_buildable_tiles() / 300) if bool(cfg.use_premade_map) else maxi(16, int(cfg.get("resource_count")) if cfg.get("resource_count") != null else 100)
		var n_tr: int = maxi(1, GameDB.terrain_resources.size())
		for _ri in range(count_res):
			var pos: Vector2i = find_free_resource_spot()
			if pos.x >= 0:
				var rn := ResourceNode.new()
				rn.init_node(resources.size(), randi() % n_tr, pos.x, pos.y)
				resources.append(rn)

	recount_fief_citizens()
	_last_music_mood = ""
	_emit_music_mood("Debut", false)


func setup_scenario(scen_name: String, cfg: Node) -> bool:
	var path: String = GameDB.get_scenario_path(scen_name)
	var hero_data: Dictionary = _resolve_hero_data(cfg)
	var ok: bool = ScenarioLoader.load_snr(path, self, hero_data)
	if ok:
		_last_music_mood = ""
		_emit_music_mood("Debut", false)
	return ok


func setup_campaign(camp_name: String, mission_name: String, cfg: Node) -> bool:
	var path: String = GameDB.get_campaign_mission_path(camp_name, mission_name)
	var hero_data: Dictionary = _resolve_hero_data(cfg)
	var ok: bool = ScenarioLoader.load_snr(path, self, hero_data)
	if ok:
		campaign.setup_mission(mission_name, self)
		_last_music_mood = ""
		_emit_music_mood("Debut", false)
	return ok


func _resolve_hero_data(cfg: Node) -> Dictionary:
	if not str(cfg.selected_character_name).is_empty():
		var loaded: Dictionary = SaveManager.load_character(str(cfg.selected_character_name))
		if not loaded.is_empty():
			loaded["persistent_loaded"] = true
			return loaded
	return cfg.quick_hero.duplicate(true)


func _resolve_extra_heroes(cfg: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var names: Array = cfg.get("selected_character_names") if cfg.get("selected_character_names") != null else []
	for i in range(1, names.size()):
		var loaded: Dictionary = SaveManager.load_character(str(names[i]))
		if not loaded.is_empty():
			loaded["persistent_loaded"] = true
			out.append(loaded)
	return out


func apply_hero_override(ch: VendettaCharacter, hd: Dictionary) -> void:
	if bool(hd.get("persistent_loaded", false)):
		ch.apply_persistent_dict(hd)
		return
	var r_idx: int = clampi(int(hd.get("race_idx", 0)), 0, GameDB.races.size() - 1)
	ch.init_from_race(ch.id, r_idx, bool(hd.get("female", false)), ch.fief_id, ch.team_id)
	if not str(hd.get("name", "")).is_empty():
		ch.name = str(hd["name"])
	var af: Array = hd.get("appearance_files", [])
	if not af.is_empty():
		ch.appearance_files.clear()
		for item in af:
			ch.appearance_files.append(str(item))
	if not str(hd.get("race_sprite_file", "")).is_empty():
		ch.race_sprite_file = str(hd["race_sprite_file"])
	for ti in hd.get("treasures", []):
		var oi: int = int(ti)
		if oi >= 0 and oi < GameDB.objects.size():
			ch.add_inventory_item(oi, 1)


func apply_people_monster(ch: VendettaCharacter, people_idx: int, grade: int = -1) -> void:
	if people_idx <= 0 or people_idx >= GameDB.peoples.size():
		return
	var ppl: Dictionary = GameDB.peoples[people_idx]
	var monsters: Array = ppl.get("monsters", [])
	if monsters.is_empty():
		return
	var chosen: Dictionary = monsters[monsters.size() - 1]
	if grade >= 0 and grade < monsters.size():
		chosen = monsters[grade]
	else:
		for m in monsters:
			if randf() < float(m["chance"]):
				chosen = m
				break
	var r_idx: int = clampi(int(chosen["race_idx"]), 0, GameDB.races.size() - 1)
	ch.init_from_race(ch.id, r_idx, false, ch.fief_id, ch.team_id)
	var ia_f: String = str(chosen.get("ia_file", ""))
	if not ia_f.is_empty():
		ch.ai_script_name = ia_f
		ch.use_ai_script = true


func place_castles_procedurally(start_idx: int = 0) -> void:
	# Exact port of ClsPlaceObject.cls + ModGenererMonde.bas Placer_Chateaux()
	if start_idx == 0 and castles.size() > 0:
		var n: int = castles.size()
		var nb_line: int = maxi(8, world.height - 9)
		var nb_col: int = maxi(8, world.width - 9)
		var min_space: int = 4
		if n > 2:
			min_space = maxi(4, int(float(nb_line + nb_col) / (sqrt(maxf(1.0, float(n - 2))) + 1.0)) - (int(float(n) / sqrt(float(n))) + 2))
		var box_l: int = nb_line
		var box_c: int = nb_col
		var prob: int = n
		while prob > 1:
			prob = int(float(prob) / 2.0 + 0.5)
			if box_l > box_c:
				box_l = maxi(1, box_l / 2)
			else:
				box_c = maxi(1, box_c / 2)

		var pts: Array[Vector2i] = []
		var cur_line: int = 1
		var cur_col: int = 1
		var rem: int = n
		var guard: int = 0
		while rem > 0 and guard < 2000:
			guard += 1
			var occ: bool = false
			for p in pts:
				if p.y >= cur_line and p.y <= cur_line + box_l and p.x >= cur_col and p.x <= cur_col + box_c:
					occ = true
					break
			if not occ:
				rem -= 1
				var lx: int = clampi(int(randf() * float(box_c)) + cur_col, 1, nb_col)
				var ly: int = clampi(int(randf() * float(box_l)) + cur_line, 1, nb_line)
				pts.append(Vector2i(lx, ly))
			if not (cur_col + (2 * box_c - 1) > nb_col):
				cur_col += box_c
			else:
				cur_col = 1
				cur_line += box_l
				if cur_line > nb_line:
					cur_line = 1

		while pts.size() < n:
			pts.append(Vector2i(randi_range(1, nb_col), randi_range(1, nb_line)))

		# MoveObjects repulsive relaxation until Manhattan distance >= min_space
		var max_dist_cap: int = nb_col * nb_line
		var iter: int = 0
		var moved: bool = true
		while iter < 600 and moved:
			moved = false
			for j in range(pts.size()):
				var pj: Vector2i = pts[j]
				var pos_vals: Array[int] = [max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap, max_dist_cap]
				for dl in [-1, 0, 1]:
					for dc in [-1, 0, 1]:
						var cell_i: int = (dl + 1) * 3 + (dc + 1)
						for m in range(pts.size()):
							if m == j:
								continue
							var pm: Vector2i = pts[m]
							var dist: int = absi(pj.y + dl - pm.y) + absi(pj.x + dc - pm.x)
							if dist < min_space and dist < pos_vals[cell_i]:
								pos_vals[cell_i] = dist
				if pos_vals[4] < min_space:
					moved = true
					var best_val: int = pos_vals[4]
					var best_pt: Vector2i = pj
					for dl in [-1, 0, 1]:
						for dc in [-1, 0, 1]:
							var nl: int = pj.y + dl
							var nc: int = pj.x + dc
							if nl > 0 and nl <= nb_line and nc > 0 and nc <= nb_col:
								var v: int = pos_vals[(dl + 1) * 3 + (dc + 1)]
								if v > 0 and v >= best_val:
									if v > best_val or randf() < 0.5:
										best_val = v
										best_pt = Vector2i(nc, nl)
					pts[j] = best_pt
			iter += 1

		for k in range(n):
			var cs: VendettaBuilding = castles[k]
			var px: int = int(float(world.tile_w) * 0.5 - randf() * float(world.tile_w)) + pts[k].x * world.tile_w
			var py: int = int(float(world.tile_h) * 0.5 - randf() * float(world.tile_h)) + pts[k].y * world.tile_h
			cs.x = clampi(px, 0, maxi(0, world.pixel_w - cs.width))
			cs.y = clampi(py, 0, maxi(0, world.pixel_h - cs.height))
		return

	var margin: int = 160
	for i in range(start_idx, castles.size()):
		var cs: VendettaBuilding = castles[i]
		var best_x: int = clampi(world.pixel_w / 2, margin, maxi(margin, world.pixel_w - cs.width - margin))
		var best_y: int = clampi(world.pixel_h / 2, margin, maxi(margin, world.pixel_h - cs.height - margin))
		var best_score: float = -1.0
		for _t in range(40):
			var tx: int = randi_range(margin, maxi(margin, world.pixel_w - cs.width - margin))
			var ty: int = randi_range(margin, maxi(margin, world.pixel_h - cs.height - margin))
			if not world.is_buildable(float(tx), float(ty), cs.width, cs.height):
				continue
			var min_d: float = 1e9
			for j in range(i):
				var o: VendettaBuilding = castles[j]
				var d: float = Vector2(float(tx - o.x), float(ty - o.y)).length()
				if d < min_d:
					min_d = d
			if min_d > best_score:
				best_score = min_d
				best_x = tx
				best_y = ty
		cs.x = best_x
		cs.y = best_y


func find_free_resource_spot() -> Vector2i:
	var max_x: int = maxi(0, world.pixel_w - 32)
	var max_y: int = maxi(0, world.pixel_h - 32)
	for _t in range(200):
		var px: int = randi_range(0, max_x)
		var py: int = randi_range(0, max_y)
		if not world.is_buildable(float(px), float(py), 32, 32):
			continue
		var r1 := Rect2(float(px), float(py), 32.0, 32.0)
		var blocked: bool = false
		for cs in castles:
			if cs.is_visible() and r1.intersects(Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height))):
				blocked = true
				break
		if blocked:
			continue
		for h in houses:
			if h.is_visible() and r1.intersects(Rect2(float(h.x), float(h.y), float(h.width), float(h.height))):
				blocked = true
				break
		if blocked:
			continue
		for rn in resources:
			if rn.qty > 0.0 and r1.intersects(Rect2(float(rn.x), float(rn.y), 32.0, 32.0)):
				blocked = true
				break
		if blocked:
			continue
		for dc in decors:
			if r1.intersects(Rect2(float(dc.x), float(dc.y), float(dc.width), float(dc.height))):
				blocked = true
				break
		if not blocked:
			return Vector2i(px, py)
	return Vector2i(-1, -1)


func can_place_building(px: int, py: int, bw: int, bh: int) -> bool:
	if not world.is_buildable(float(px), float(py), bw, bh):
		return false
	var r1 := Rect2(float(px), float(py), float(bw), float(bh))
	for cs in castles:
		if cs.is_visible() and r1.intersects(Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height))):
			return false
	for h in houses:
		if h.is_visible() and r1.intersects(Rect2(float(h.x), float(h.y), float(h.width), float(h.height))):
			return false
	return true


func start_building_for_character(c: VendettaCharacter, b_type: int, px: int, py: int) -> bool:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return false
	var bd: Dictionary = GameDB.buildings[b_type]
	var pr: Dictionary = bd.get("price_resources", {})
	for rk in pr.keys():
		if c.get_resource(int(rk)) < float(pr[rk]):
			return false
	var pg: float = float(bd.get("price_gold", 0))
	if c.gold < pg:
		return false
	var bw: int = int(bd.get("width", 64))
	var bh: int = int(bd.get("height", 64))
	if not can_place_building(px, py, bw, bh):
		return false

	for rk in pr.keys():
		c.add_resource(int(rk), -float(pr[rk]))
	c.gold -= pg

	while houses.size() <= c.id:
		var nh := VendettaBuilding.new()
		nh.id = houses.size()
		nh.owner_id = nh.id
		houses.append(nh)
	var h: VendettaBuilding = houses[c.id]
	h.setup_type(b_type, c.id, c.fief_id, c.team_id, px, py)
	c.go_build_or_repair_house(h, false)
	return true


func recount_fief_citizens() -> void:
	for f in fiefs:
		f.citizen_count = 0
		f.dead_count = 0
	for c in characters:
		if c.fief_id >= 0 and c.fief_id < fiefs.size() and not c.is_summon and not c.is_projectile:
			fiefs[c.fief_id].citizen_count += 1
			if not c.alive:
				fiefs[c.fief_id].dead_count += 1


# ---------- Main Simulation Tick ----------
func step_tick() -> void:
	if paused:
		return
	tick_count += 1
	elapsed_seconds = float(tick_count) / 10.0

	if day_night_enabled:
		var h_spd: float = float(GameDB.time_cfg.get("hour_speed", 0.08))
		day_hour = fmod(day_hour + h_spd * 0.1, 24.0)

	if chrono_ticks > 0 and campaign.mission_id.is_empty():
		chrono_ticks -= 1

	ai.tick_ai(self)
	for c in characters:
		c.tick_fast(self)

	for i in range(projectiles.size() - 1, -1, -1):
		var p: VendettaCharacter = projectiles[i]
		p.tick_fast(self)
		if not p.alive:
			projectiles.remove_at(i)

	for h in houses:
		h.tick_regen(self)
	for cs in castles:
		cs.tick_regen(self)

	for i in range(effects.size() - 1, -1, -1):
		effects[i].tick()
		if not effects[i].active:
			effects.remove_at(i)

	for i in range(floating_texts.size() - 1, -1, -1):
		var ft: Dictionary = floating_texts[i]
		ft["y"] = float(ft["y"]) - 1.0
		ft["life"] = int(ft["life"]) - 1
		if int(ft["life"]) <= 0:
			floating_texts.remove_at(i)

	_slow_accum += 1
	if _slow_accum >= 10:
		_slow_accum = 0
		for c in characters:
			c.tick_slow(self)
		for h in houses:
			h.step_animation()
		for i in range(decors.size() - 1, -1, -1):
			decors[i].tick_slow()
			if not decors[i].active:
				decors.remove_at(i)
		for i in range(treasures.size() - 1, -1, -1):
			if not treasures[i].active or treasures[i].is_empty():
				treasures.remove_at(i)
		_update_music_mood()

	if not campaign.mission_id.is_empty():
		campaign.tick(self)

	_check_victory_defeat()


func _check_victory_defeat() -> void:
	if victory or defeat:
		return
	var p: VendettaCharacter = get_player()
	if p == null:
		return

	if victory_standard and fiefs.size() > 1:
		var all_enemies_down: bool = true
		for fi in range(fiefs.size()):
			var f: Fief = fiefs[fi]
			if f.team_id != p.team_id:
				var cs: VendettaBuilding = get_castle(fi)
				if (cs != null and cs.is_visible()) or f.dead_count < f.citizen_count:
					all_enemies_down = false
					break
		if all_enemies_down:
			trigger_victory()
			return

	if defeat_standard:
		if not p.alive:
			var cs: VendettaBuilding = get_castle(p.fief_id)
			var can_res: bool = (cs != null and cs.is_visible()) and (p.resurrection_lives == -1 or p.resurrection_lives > 0)
			if not can_res:
				trigger_defeat("")


func trigger_victory() -> void:
	if victory:
		return
	victory = true
	_emit_music_mood("Victoire", false)
	game_ended.emit(true)


func trigger_defeat(_reason: String) -> void:
	if defeat:
		return
	defeat = true
	_emit_music_mood("Defaite", false)
	game_ended.emit(false)


func _update_music_mood() -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	var end_over: bool = victory or defeat
	if p.is_in_combat():
		if p.action == VendettaCharacter.ACTION_ATTACK_CASTLE:
			_emit_music_mood("Boss", end_over)
		else:
			_emit_music_mood("Combat", end_over)
	elif not p.alive:
		_emit_music_mood("Mort", end_over)
	elif p.emperor:
		_emit_music_mood("Empereur", true)
	else:
		_emit_music_mood("Ville", true)


func _emit_music_mood(mood: String, optional: bool = false) -> void:
	if mood != _last_music_mood or optional != _last_music_optional:
		_last_music_mood = mood
		_last_music_optional = optional
		music_mood_changed.emit(mood, optional)


# ---------- Player Commands ----------
func cmd_move_player(wx: float, wy: float) -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	p.is_ai = false
	p.go_to(clampf(wx - float(p.width) * 0.5, 0.0, float(world.pixel_w - p.width)), clampf(wy - float(p.height) * 0.5, 0.0, float(world.pixel_h - p.height)))
	spawn_effect(int(GameDB.global_effects.get("click", 37)), wx - 24.0, wy - 24.0, 48, 48)


func cmd_interact_at(wx: float, wy: float, ctrl_held: bool = false) -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	p.is_ai = false
	var keep_turret: bool = p._is_in_turret(self) and p.projectile_race >= 0

	# If dead (ghost), can only enter own castle, temples, or walk
	if not p.alive:
		for cs in castles:
			if cs.is_visible() and cs.fief_id == p.fief_id and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(Vector2(wx, wy)):
				p.go_enter_castle(cs, false)
				return
		for h in houses:
			if h.is_visible() and h.built and h.team_id == p.team_id and h.service_type == 1 and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(Vector2(wx, wy)):
				p.go_enter_house(h, false)
				return
		cmd_move_player(wx, wy)
		return

	# Carrying cursor selection (ObjetSelectionne / Gold / Resources)
	if p.has_selection():
		# Give to ally character?
		for c in characters:
			if c.id != p.id and c.is_attackable() and c.team_id == p.team_id:
				if Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(Vector2(wx, wy)):
					cmd_go_give_selected(c.id)
					return
		# Sell at castle?
		for cs in castles:
			if cs.is_visible() and cs.team_id == p.team_id and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(Vector2(wx, wy)):
				cmd_go_sell_selected(cs.fief_id, false)
				return
		# Sell at market or give to ally owner in house?
		for h in houses:
			if h.is_visible() and h.team_id == p.team_id and h.owner_id != p.id and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(Vector2(wx, wy)):
				if h.is_market and h.built:
					cmd_go_sell_selected(h.id, true)
					return
				elif h.owner_id >= 0 and h.owner_id < characters.size():
					cmd_go_give_selected(h.owner_id)
					return
		# Otherwise drop/sell/deposit at current location
		if p.in_own_castle or p.in_other_castle:
			cmd_sell_selected_at(p.fief_id if p.in_own_castle else p.target_castle_id)
		elif p.in_other_house and p.target_house_id >= 0:
			var mk: VendettaBuilding = get_house(p.target_house_id)
			if mk != null and mk.is_market and mk.built:
				sell_selected_for_char(p, mk.fief_id, true, mk)
			else:
				cmd_drop_selected_on_ground()
		elif p.in_own_house:
			cmd_deposit_selected_in_own_house()
		else:
			cmd_drop_selected_on_ground()
		return

	# 1. Enemy character?
	for c in characters:
		if c.id != p.id and c.is_attackable() and c.team_id != p.team_id:
			if Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(Vector2(wx, wy)):
				p.go_attack_char(c.id, keep_turret)
				return

	# 2. Treasure?
	if not keep_turret:
		for tr in treasures:
			if tr.active and Rect2(tr.x - 4, tr.y - 4, float(tr.width + 8), float(tr.height + 8)).has_point(Vector2(wx, wy)):
				p.go_pickup_treasure(tr)
				return

	# 3. Resource node?
	if not keep_turret:
		for rn in resources:
			if rn.qty > 0.0 and Rect2(float(rn.x), float(rn.y), float(rn.width), float(rn.height)).has_point(Vector2(wx, wy)):
				p.go_gather_resource(rn)
				return

	# 4. Castle?
	for cs in castles:
		if cs.is_visible() and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(Vector2(wx, wy)):
			if cs.team_id == p.team_id:
				if not keep_turret:
					p.go_enter_castle(cs, false)
			else:
				p.go_attack_castle(cs.fief_id, keep_turret)
			return

	# 5. House?
	for h in houses:
		if h.is_visible() and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(Vector2(wx, wy)):
			if h.team_id == p.team_id:
				if keep_turret:
					return
				if h.owner_id == p.id:
					cmd_enter_own_house(ctrl_held)
				else:
					cmd_enter_ally_house(h.id, ctrl_held)
			else:
				p.go_attack_house(h.id, keep_turret)
			return

	# 6. Ground move
	cmd_move_player(wx, wy)


func cmd_army_order(selected_ids: Array[int], order_type: int, target_id: int, wx: float, wy: float, limit: int = 0) -> void:
	## order_type: 0=move, 1=attack char, 2=attack house, 3=attack castle, 4=guard char, 5=stop, 6=recall
	var p: VendettaCharacter = get_player()
	var count: int = 0
	for cid in selected_ids:
		if limit > 0 and count >= limit:
			break
		var s: VendettaCharacter = get_character(cid)
		if s == null or not s.alive or s.master_id != 0:
			continue
		count += 1
		s.is_ai = true
		match order_type:
			0:
				s.ai_order = 0
				s.go_to(wx + randf_range(-20.0, 20.0), wy + randf_range(-20.0, 20.0))
			1:
				s.ai_order = 1
				s.ai_target_id = target_id
				s.go_attack_char(target_id)
			2:
				s.ai_order = 2
				s.ai_target_id = target_id
				s.go_attack_house(target_id)
			3:
				s.ai_order = 3
				s.ai_target_id = target_id
				s.go_attack_castle(target_id)
			4:
				s.ai_order = 4
				s.ai_target_id = target_id
			5:
				s.ai_order = 0
				s.stop_action()
			6:
				s.ai_order = 0
				if p != null:
					s.go_to(p.x + s.master_offset_x, p.y + s.master_offset_y)


func cmd_claim_emperor() -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_own_castle or p.emperor:
		return false
	var fief: Fief = fiefs[p.fief_id]
	var age_d: Dictionary = GameDB.fief_ages[clampi(fief.age, 0, GameDB.fief_ages.size() - 1)]
	var cost: float = float(age_d.get("emperor_price", 1000))
	if p.gold < cost:
		return false
	p.gold -= cost
	if fief.emperor_id >= 0 and fief.emperor_id < characters.size():
		characters[fief.emperor_id].emperor = false
	fief.emperor_id = p.id
	p.emperor = true
	var title: String = str(age_d["emperor_title_f"] if p.female else age_d["emperor_title_m"])
	p.title_str = title
	emit_log("%s -> %s !" % [p.name, title])
	return true


func cmd_use_service(bldg: VendettaBuilding) -> bool:
	var p: VendettaCharacter = get_player()
	return cmd_use_service_for(p, bldg)


func cmd_use_service_for(p: VendettaCharacter, bldg: VendettaBuilding) -> bool:
	if p == null or bldg == null or not bldg.built or bldg.service_type <= 0:
		return false
	var srv_idx: int = bldg.service_type
	if srv_idx >= GameDB.services.size():
		return false
	var sd: Dictionary = GameDB.services[srv_idx]
	var price: float = 0.0 if bldg.owner_id == p.id else p.bartered_price(float(sd.get("price", 0.0)))
	if p.gold < price:
		return false
	if srv_idx == 1:  # Temple Resurrection
		if bldg.stock < 1.0:
			return false
		bldg.stock -= 1.0
		p.alive = true
		p.hp = float(p.bonus_max_hp) * float(sd.get("coefficient", 1.0))
		on_character_resurrected(p)
	if price > 0.0:
		p.gold -= price
		bldg.gold += price
		p.gain_special_skill_xp(3, price)
	var eff: int = int(sd.get("effect", -1))
	if eff >= 0:
		spawn_effect(eff, float(bldg.x), float(bldg.y), bldg.width, bldg.height)
	return true


# ---------- Additional 1-for-1 Player & UI Commands ----------
func cmd_enter_own_house(enter_without_repair: bool = false) -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	var h: VendettaBuilding = get_house(p.id)
	if h == null or not h.is_visible():
		return
	if not p.alive:
		if h.built and h.service_type == 1:
			p.go_enter_house(h, false)
		return
	if not h.built or (h.hp < float(h.max_hp) and not enter_without_repair):
		p.go_build_or_repair_house(h, false)
	else:
		var should_work: bool = (not enter_without_repair) and (h.is_shop or h.is_factory or h.service_type > 0)
		p.go_enter_house(h, should_work)


func cmd_enter_ally_house(house_id: int, repair: bool = false) -> void:
	var p: VendettaCharacter = get_player()
	var h: VendettaBuilding = get_house(house_id)
	if p == null or h == null or not h.is_visible():
		return
	if repair and h.hp < float(h.max_hp):
		p.go_build_or_repair_house(h, true)
	elif h.built:
		p.go_enter_house(h, false)


func cmd_demolish_house() -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	var target_hid: int = -1
	if p.in_other_house and p.target_house_id >= 0:
		var th: VendettaBuilding = get_house(p.target_house_id)
		if th != null and th.is_visible() and th.owner_id >= 0 and th.owner_id < characters.size():
			if characters[th.owner_id].master_id == p.id:
				target_hid = th.id
	if target_hid < 0:
		var own_h: VendettaBuilding = get_house(p.id)
		if own_h != null and own_h.is_visible():
			target_hid = own_h.id
	if target_hid < 0:
		return false
	var h: VendettaBuilding = get_house(target_hid)
	h.set_hp(0.0, self)
	if p.id == target_hid and p.in_own_house:
		p.in_own_house = false
	elif p.target_house_id == target_hid and p.in_other_house:
		p.in_other_house = false
	p.stop_action()
	spawn_effect(int(GameDB.global_effects.get("house_destroy", 23)), float(h.x), float(h.y), h.width, h.height)
	return true


func cmd_attack_allies() -> void:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return
	p.team_id = -(p.id + 1)
	p.stop_action()
	for s in characters:
		if s.is_summon and s.master_id == p.id:
			s.team_id = p.team_id
			s.stop_action()


func cmd_find_ally_building(b_type: int, repair: bool = false) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive or houses.is_empty():
		return false
	var start: int = (maxi(-1, p.target_house_id) + 1) % houses.size()
	for step in range(houses.size()):
		var idx: int = (start + step) % houses.size()
		var h: VendettaBuilding = houses[idx]
		if h.is_visible() and h.team_id == p.team_id and h.building_type == b_type:
			if h.owner_id == p.id:
				cmd_enter_own_house(false)
			else:
				cmd_enter_ally_house(h.id, repair)
			return true
	return false


func cmd_find_resource(terrain_res_idx: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	var target_r_type: int = terrain_res_idx
	if terrain_res_idx >= 0 and terrain_res_idx < GameDB.terrain_resources.size():
		target_r_type = int(GameDB.terrain_resources[terrain_res_idx].get("resource_type", terrain_res_idx))
	var best: ResourceNode = null
	var best_d: float = 1e12
	for rn in resources:
		if rn.qty > 0.0 and (rn.appearance == terrain_res_idx or rn.resource_type == target_r_type):
			var d: float = Vector2(float(rn.x) - p.x, float(rn.y) - p.y).length_squared()
			if d < best_d:
				best_d = d
				best = rn
	if best == null:
		return false
	p.is_ai = false
	p.go_gather_resource(best)
	return true


func cmd_find_nearest_enemy(kind: int, selected_soldiers: Array[int] = []) -> bool:
	## kind: 0=enemy char, 1=enemy house, 2=enemy castle
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	p.is_ai = false
	if kind == 0:
		var best_c: VendettaCharacter = null
		var best_d: float = 1e12
		for c in characters:
			if c.id != p.id and c.is_attackable() and c.team_id != p.team_id:
				var d: float = Vector2(c.x - p.x, c.y - p.y).length_squared()
				if d < best_d:
					best_d = d
					best_c = c
		if best_c == null:
			return false
		if not selected_soldiers.is_empty():
			cmd_army_order(selected_soldiers, 1, best_c.id, best_c.x, best_c.y)
		else:
			p.go_attack_char(best_c.id, p._is_in_turret(self))
		return true
	elif kind == 1:
		var best_h: VendettaBuilding = null
		var best_d: float = 1e12
		for h in houses:
			if h.is_visible() and h.team_id != p.team_id:
				var d: float = Vector2(float(h.x) - p.x, float(h.y) - p.y).length_squared()
				if d < best_d:
					best_d = d
					best_h = h
		if best_h == null:
			return false
		if not selected_soldiers.is_empty():
			cmd_army_order(selected_soldiers, 2, best_h.id, float(best_h.x), float(best_h.y))
		else:
			p.go_attack_house(best_h.id, p._is_in_turret(self))
		return true
	else:
		var best_cs: VendettaBuilding = null
		var best_d: float = 1e12
		for cs in castles:
			if cs.is_visible() and cs.team_id != p.team_id:
				var d: float = Vector2(float(cs.x) - p.x, float(cs.y) - p.y).length_squared()
				if d < best_d:
					best_d = d
					best_cs = cs
		if best_cs == null:
			return false
		if not selected_soldiers.is_empty():
			cmd_army_order(selected_soldiers, 3, best_cs.fief_id, float(best_cs.x), float(best_cs.y))
		else:
			p.go_attack_castle(best_cs.fief_id, p._is_in_turret(self))
		return true


func cmd_find_nearest_treasure() -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	var best: Treasure = null
	var best_d: float = 1e12
	for tr in treasures:
		if tr.active and not tr.is_empty():
			var d: float = Vector2(tr.x - p.x, tr.y - p.y).length_squared()
			if d < best_d:
				best_d = d
				best = tr
	if best == null:
		return false
	p.is_ai = false
	p.go_pickup_treasure(best)
	return true


func cmd_toggle_formation() -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	p.formation = (p.formation + 1) % 3
	var soldiers: Array[VendettaCharacter] = []
	for s in characters:
		if s.is_summon and s.master_id == p.id and s.alive:
			soldiers.append(s)
	var n: int = soldiers.size()
	for idx in range(n):
		var s: VendettaCharacter = soldiers[idx]
		match p.formation:
			0:  # Circle
				var ang: float = float(idx) * (TAU / float(maxi(1, n)))
				s.master_offset_x = cos(ang) * 44.0
				s.master_offset_y = sin(ang) * 44.0
			1:  # Line
				s.master_offset_x = (float(idx) - float(n - 1) * 0.5) * 28.0
				s.master_offset_y = -40.0
			2:  # Wedge / Grid
				s.master_offset_x = (float(idx % 5) - 2.0) * 28.0
				s.master_offset_y = float(idx / 5 + 1) * 30.0
		if s.is_idle():
			s.go_to(clampf(p.x + s.master_offset_x, 0.0, float(world.pixel_w - s.width)), clampf(p.y + s.master_offset_y, 0.0, float(world.pixel_h - s.height)))


func cmd_army_charge(target_kind: int, target_id: int) -> int:
	## Right-clicking an enemy orders idle soldiers to charge!
	var p: VendettaCharacter = get_player()
	if p == null:
		return 0
	var count: int = 0
	for s in characters:
		if s.is_summon and s.master_id == p.id and s.alive and s.is_idle() and not s.ai_incommandable:
			s.is_ai = true
			if target_kind == 0:
				s.ai_order = 1; s.ai_target_id = target_id; s.go_attack_char(target_id)
			elif target_kind == 1:
				s.ai_order = 2; s.ai_target_id = target_id; s.go_attack_house(target_id)
			elif target_kind == 2:
				s.ai_order = 3; s.ai_target_id = target_id; s.go_attack_castle(target_id)
			count += 1
	return count


func cmd_select_soldiers_filtered(filter_kind: String, current_sel: Array[int], view_rect: Rect2 = Rect2()) -> Array[int]:
	var p: VendettaCharacter = get_player()
	if p == null:
		return []
	var out: Array[int] = []
	var owns: Callable = func(c: VendettaCharacter) -> bool:
		return c.is_summon and c.master_id == p.id and c.alive and not c.ai_incommandable
	match filter_kind:
		"all":
			for c in characters:
				if owns.call(c): out.append(c.id)
		"same_type":
			var ref_races: Array[int] = []
			for cid in current_sel:
				var ref: VendettaCharacter = get_character(cid)
				if ref != null and not ref_races.has(ref.race_idx):
					ref_races.append(ref.race_idx)
			for c in characters:
				if owns.call(c) and (ref_races.has(c.race_idx) or current_sel.has(c.id)):
					out.append(c.id)
		"armed":
			for c in characters:
				if owns.call(c) and (c.equipped[0] >= 0 or c.equipped[1] >= 0): out.append(c.id)
		"screen":
			for c in characters:
				if owns.call(c) and view_rect.has_point(Vector2(c.x, c.y)): out.append(c.id)
		"rested":
			for c in characters:
				if owns.call(c) and c.hp >= float(c.bonus_max_hp) - 0.5: out.append(c.id)
		"idle":
			for c in characters:
				if owns.call(c) and c.is_idle(): out.append(c.id)
		"fast":
			for c in characters:
				if owns.call(c) and c.max_step_len + c.bonus_speed >= p.max_step_len + p.bonus_speed: out.append(c.id)
		"unassigned":
			for c in characters:
				if owns.call(c) and c.attitude == 0 and c.ai_order != 4: out.append(c.id)
		"ground":
			for c in characters:
				if owns.call(c) and not c.effective_flying(): out.append(c.id)
		"flying":
			for c in characters:
				if owns.call(c) and c.effective_flying(): out.append(c.id)
		"defensive":
			for c in characters:
				if owns.call(c) and c.bonus_max_attack < c.bonus_max_defense: out.append(c.id)
		"offensive":
			for c in characters:
				if owns.call(c) and c.bonus_max_attack >= c.bonus_max_defense: out.append(c.id)
		"invert":
			for c in characters:
				if owns.call(c) and not current_sel.has(c.id): out.append(c.id)
		"dismiss":
			for cid in current_sel:
				var sc: VendettaCharacter = get_character(cid)
				if sc != null and owns.call(sc):
					combat.kill_character(p, sc, self)
	return out


func cmd_queue_craft(recipe_idx: int, delta: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_own_house:
		return false
	var h: VendettaBuilding = get_house(p.id)
	if h == null or not h.built or not h.is_factory:
		return false
	if delta > 0:
		var ok: bool = false
		for _i in range(delta):
			if p.start_craft_object(recipe_idx, h):
				ok = true
			else:
				break
		return ok
	else:
		# RMB removes queued item or cancels active craft
		for i in range(h.craft_queue.size() - 1, -1, -1):
			if int(h.craft_queue[i]) == recipe_idx:
				if i == 0:
					p.craft_progress = 0.0
					if h.craft_queue.size() == 1:
						p.stop_action()
				h.craft_queue.remove_at(i)
				# Refund resources
				var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
				if recipe_idx >= 0 and recipe_idx < co.size():
					var pr: Dictionary = GameDB.objects[int(co[recipe_idx])].get("price_resources", {})
					for rk in pr.keys():
						p.add_resource(int(rk), float(pr[rk]))
				return true
		if p.action == VendettaCharacter.ACTION_CRAFT:
			p.stop_action()
			p.craft_progress = 0.0
		return true


# ---------- Cursor Selection (ObjetSelectionne) & Transfers ----------
func cmd_deselect_cursor_items() -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	p.deselect_all(get_house(p.id))
	if p.action == VendettaCharacter.ACTION_SELL_CASTLE or p.action == VendettaCharacter.ACTION_SELL_MARKET:
		p.stop_action()


func cmd_drop_selected_on_ground() -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.has_selection():
		return false
	var tr: Treasure = create_treasure(p.x, p.y + float(p.height) * 0.5)
	if p.selected_obj_idx >= 0:
		tr.add_item(p.selected_obj_idx, 1)
		p.selected_obj_idx = -1
		p.selected_from_house = false
	if p.selected_gold > 0.0:
		tr.gold += p.selected_gold
		p.selected_gold = 0.0
	for rk in p.selected_resources.keys():
		tr.add_resource(int(rk), float(p.selected_resources[rk]))
	p.selected_resources.clear()
	if tr.is_empty():
		tr.active = false
	return true


func cmd_deposit_selected_in_own_house() -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_own_house or not p.has_selection():
		return false
	var h: VendettaBuilding = get_house(p.id)
	if h == null or not h.is_visible():
		return false
	if p.selected_obj_idx >= 0:
		if h.add_house_inventory(p.selected_obj_idx):
			p.selected_obj_idx = -1
			p.selected_from_house = false
	if p.selected_gold > 0.0:
		h.gold += p.selected_gold
		p.selected_gold = 0.0
	var r_fab: int = int(GameDB.buildings[h.building_type].get("crafted_resource", -1)) if h.building_type >= 0 and h.building_type < GameDB.buildings.size() else -1
	if r_fab >= 0 and h.is_shop and p.selected_resources.has(r_fab):
		var take: float = minf(float(p.selected_resources[r_fab]), h.max_stock - h.stock)
		if take > 0.0:
			h.stock += take
			var rem: float = float(p.selected_resources[r_fab]) - take
			if rem < 0.5:
				p.selected_resources.erase(r_fab)
			else:
				p.selected_resources[r_fab] = rem
	# Return any un-deposited items
	p.deselect_all(h)
	return true


func cmd_sell_selected_at(fief_idx: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.has_selection():
		return false
	return sell_selected_for_char(p, fief_idx, false, null)


func sell_selected_for_char(p: VendettaCharacter, fief_idx: int, is_market: bool, market_bldg: VendettaBuilding) -> bool:
	if fief_idx < 0 or fief_idx >= fiefs.size():
		return false
	var f: Fief = fiefs[fief_idx]
	var earned: float = 0.0
	if p.selected_obj_idx >= 0 and p.selected_obj_idx < GameDB.objects.size():
		var price: float = float(GameDB.objects[p.selected_obj_idx].get("sell_price", 10))
		p.gold += price
		earned += price
		p.selected_obj_idx = -1
		p.selected_from_house = false
	for rk in p.selected_resources.keys().duplicate():
		var ri: int = int(rk)
		var qty: float = float(p.selected_resources[rk])
		if qty > 0.0:
			var unit_sell: float = float(GameDB.resources[ri].get("sell_price", 1.0))
			var gain: float = p.bartered_sell_price(unit_sell * qty)
			p.gold += gain
			earned += gain
			f.add_resource(ri, qty)
			if is_market and market_bldg != null:
				market_bldg.gold = maxf(0.0, market_bldg.gold - gain)
			p.gain_special_skill_xp(3, gain)
	p.selected_resources.clear()
	if p.selected_gold > 0.0:
		p.gold += p.selected_gold
		p.selected_gold = 0.0
	return earned > 0.0


func cmd_go_sell_selected(target_id: int, is_market: bool) -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	p.is_ai = false
	if is_market:
		var h: VendettaBuilding = get_house(target_id)
		if h == null or not h.is_visible():
			return
		p.target_house_id = target_id
		var entry: Vector2 = h.entry_world_pos(p.width, p.height)
		p.dir_x = entry.x
		p.dir_y = entry.y
		p.action = VendettaCharacter.ACTION_SELL_MARKET
		p.in_own_house = false; p.in_other_house = false; p.in_own_castle = false; p.in_other_castle = false
	else:
		var cs: VendettaBuilding = get_castle(target_id)
		if cs == null or not cs.is_visible():
			return
		p.go_enter_castle(cs, true)


func give_selected_to_char(giver: VendettaCharacter, receiver: VendettaCharacter) -> bool:
	if giver == null or receiver == null or not receiver.alive:
		return false
	if giver.selected_obj_idx >= 0:
		if receiver.can_add_inventory_item(giver.selected_obj_idx):
			receiver.add_inventory_item(giver.selected_obj_idx, 1)
			giver.selected_obj_idx = -1
			giver.selected_from_house = false
	if giver.selected_gold > 0.0:
		receiver.gold += giver.selected_gold
		giver.selected_gold = 0.0
	for rk in giver.selected_resources.keys().duplicate():
		var ri: int = int(rk)
		var take: float = minf(float(giver.selected_resources[rk]), receiver.max_resources() - receiver.get_resource(ri))
		if take > 0.0:
			receiver.add_resource(ri, take)
			var rem: float = float(giver.selected_resources[rk]) - take
			if rem < 0.5:
				giver.selected_resources.erase(rk)
			else:
				giver.selected_resources[rk] = rem
	giver.deselect_all(get_house(giver.id))
	return true


func cmd_go_give_selected(target_char_id: int) -> void:
	var p: VendettaCharacter = get_player()
	var tc: VendettaCharacter = get_character(target_char_id)
	if p == null or tc == null:
		return
	p.is_ai = false
	p.go_give_to_char(target_char_id)


func cmd_transfer_house_gold(delta: float) -> void:
	## Positive = withdraw house -> player; Negative = deposit player -> house
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_own_house:
		return
	var h: VendettaBuilding = get_house(p.id)
	if h == null or not h.is_visible():
		return
	if delta > 0.0:
		var take: float = minf(delta, h.gold)
		if take > 0.0:
			h.gold -= take
			p.gold += take
	elif delta < 0.0:
		var give: float = minf(-delta, p.gold)
		if give > 0.0:
			p.gold -= give
			h.gold += give


func cmd_transfer_house_stock(delta: float) -> void:
	## Positive = withdraw shop stock -> player; Negative = deposit player -> shop stock
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_own_house:
		return
	var h: VendettaBuilding = get_house(p.id)
	if h == null or not h.is_shop or h.building_type < 0:
		return
	var r_idx: int = int(GameDB.buildings[h.building_type].get("crafted_resource", -1))
	if r_idx < 0:
		return
	if delta > 0.0:
		var take: float = minf(minf(delta, floor(h.stock)), p.max_resources() - p.get_resource(r_idx))
		if take > 0.0:
			h.stock -= take
			p.add_resource(r_idx, take)
	elif delta < 0.0:
		var give: float = minf(minf(-delta, floor(p.get_resource(r_idx))), h.max_stock - h.stock)
		if give > 0.0:
			p.add_resource(r_idx, -give)
			h.stock += give


func cmd_buy_house_stock(qty: float) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.in_other_house:
		return false
	var h: VendettaBuilding = get_house(p.target_house_id)
	if h == null or not h.built or not h.is_shop or h.building_type < 0:
		return false
	var r_idx: int = int(GameDB.buildings[h.building_type].get("crafted_resource", -1))
	if r_idx < 0 or r_idx >= GameDB.resources.size():
		return false
	var avail: float = floor(h.stock)
	var take: float = minf(minf(qty, avail), p.max_resources() - p.get_resource(r_idx))
	if take <= 0.0:
		return false
	var unit_sell: float = float(GameDB.resources[r_idx].get("sell_price", 1.0))
	var buy_mult: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
	var unit_price: float = p.bartered_price(unit_sell * buy_mult)
	if unit_price > 0.0:
		take = minf(take, floor(p.gold / unit_price))
	if take <= 0.0:
		return false
	var cost: float = take * unit_price
	p.gold -= cost
	h.gold += cost
	h.stock -= take
	p.add_resource(r_idx, take)
	p.gain_special_skill_xp(3, cost)
	return true


func cmd_select_inventory_item(inv_slot: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	return p.pick_up_inventory_item(inv_slot) >= 0


func cmd_select_equipped_item(eq_slot: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return false
	return p.pick_up_equipped_item(eq_slot) >= 0


func cmd_select_house_item(h_slot: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive or not p.in_own_house:
		return false
	return p.pick_up_house_item(get_house(p.id), h_slot) >= 0


func cmd_select_gold(amount: float) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive or amount <= 0.0:
		return false
	var take: float = minf(amount, floor(p.gold))
	if take <= 0.0:
		return false
	p.gold -= take
	p.selected_gold += take
	return true


func cmd_select_resource(res_idx: int, amount: float) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive or res_idx < 0 or res_idx >= GameDB.resources.size():
		return false
	if amount > 0.0:
		var take: float = minf(amount, floor(p.get_resource(res_idx)))
		if take <= 0.0:
			return false
		p.add_resource(res_idx, -take)
		p.selected_resources[res_idx] = float(p.selected_resources.get(res_idx, 0.0)) + take
		return true
	elif amount < 0.0:
		var cur_sel: float = float(p.selected_resources.get(res_idx, 0.0))
		var ret: float = minf(-amount, cur_sel)
		if ret <= 0.0:
			return false
		p.add_resource(res_idx, ret)
		var rem: float = cur_sel - ret
		if rem < 0.5:
			p.selected_resources.erase(res_idx)
		else:
			p.selected_resources[res_idx] = rem
		return true
	return false


func cmd_buy_house_object(recipe_idx: int) -> bool:
	var p: VendettaCharacter = get_player()
	if p == null:
		return false
	var h: VendettaBuilding = get_house(p.id if p.in_own_house else p.target_house_id)
	if h == null or not h.built or not h.is_factory:
		return false
	return h.buy_crafted_object(recipe_idx, p)


func cmd_buy_or_sell_fief_resource(res_idx: int, qty: float, is_buy: bool) -> float:
	var p: VendettaCharacter = get_player()
	if p == null or not p.alive:
		return 0.0
	var fid: int = p.fief_id if p.in_own_castle else p.target_castle_id
	var use_mk: bool = false
	var mk_b: VendettaBuilding = null
	if p.in_other_house or p.in_own_house:
		mk_b = get_house(p.id if p.in_own_house else p.target_house_id)
		if mk_b != null and mk_b.is_market and mk_b.built:
			fid = mk_b.fief_id
			use_mk = true
	if fid < 0 or fid >= fiefs.size():
		return 0.0
	if is_buy:
		return fiefs[fid].buy_resource(res_idx, qty, p, use_mk, mk_b)
	else:
		return fiefs[fid].sell_resource(res_idx, qty, p, use_mk, mk_b)


# ---------- Save / Load Full World ----------
func to_save_dict() -> Dictionary:
	var p: VendettaCharacter = get_player()
	var f_arr: Array[Dictionary] = []
	for f in fiefs: f_arr.append(f.to_dict())
	var cs_arr: Array[Dictionary] = []
	for cs in castles: cs_arr.append(cs.to_dict())
	var h_arr: Array[Dictionary] = []
	for h in houses: h_arr.append(h.to_dict())
	var ch_arr: Array[Dictionary] = []
	for ch in characters: ch_arr.append(ch.to_dict())
	var rn_arr: Array[Dictionary] = []
	for rn in resources: rn_arr.append(rn.to_dict())
	var tr_arr: Array[Dictionary] = []
	for tr in treasures:
		if tr.active and not tr.is_empty(): tr_arr.append(tr.to_dict())
	var dec_arr: Array[Dictionary] = []
	for dec in decors:
		if dec.active: dec_arr.append(dec.to_dict())
	return {
		"version": 1,
		"tick_count": tick_count,
		"elapsed_seconds": elapsed_seconds,
		"age_speed_coef": age_speed_coef,
		"difficulty": difficulty,
		"day_night_enabled": day_night_enabled,
		"day_hour": day_hour,
		"victory_standard": victory_standard,
		"defeat_standard": defeat_standard,
		"player_name": p.name if p != null else "Hero",
		"map_width": world.width,
		"map_height": world.height,
		"world": world.to_dict(),
		"fiefs": f_arr,
		"castles": cs_arr,
		"houses": h_arr,
		"characters": ch_arr,
		"resources": rn_arr,
		"treasures": tr_arr,
		"decors": dec_arr,
	}


func from_save_dict(d: Dictionary) -> bool:
	if d.is_empty() or not d.has("world"):
		return false
	reset_empty()
	world.from_dict(d["world"])
	tick_count = int(d.get("tick_count", 0))
	elapsed_seconds = float(d.get("elapsed_seconds", 0.0))
	age_speed_coef = float(d.get("age_speed_coef", 1.0))
	difficulty = int(d.get("difficulty", 1))
	day_night_enabled = bool(d.get("day_night_enabled", false))
	day_hour = float(d.get("day_hour", 9.0))
	victory_standard = bool(d.get("victory_standard", true))
	defeat_standard = bool(d.get("defeat_standard", true))

	for fd in d.get("fiefs", []):
		var f := Fief.new(); f.from_dict(fd); fiefs.append(f)
	for csd in d.get("castles", []):
		var cs := VendettaBuilding.new(); cs.from_dict(csd); castles.append(cs)
	for hd in d.get("houses", []):
		var h := VendettaBuilding.new(); h.from_dict(hd); houses.append(h)
	for chd in d.get("characters", []):
		var ch := VendettaCharacter.new(); ch.from_dict(chd); characters.append(ch)
	for rnd in d.get("resources", []):
		var rn := ResourceNode.new(); rn.from_dict(rnd); resources.append(rn)
	for trd in d.get("treasures", []):
		var tr := Treasure.new(); tr.from_dict(trd); treasures.append(tr)
	for dcd in d.get("decors", []):
		var dec := Decor.new(); dec.from_dict(dcd); decors.append(dec)

	recount_fief_citizens()
	_last_music_mood = ""
	_emit_music_mood("Debut", false)
	return true
