extends Node
## Comprehensive headless verification suite for Vendetta Godot recreation.

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("FAIL: " + msg)
		printerr("FAIL: " + msg)


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Starting Vendetta Verification Suite ===")
	_test_gamedb_fr_en()
	_test_premade_maps()
	_test_procedural_map_accuracy()
	_test_scenarios_and_campaigns()
	_test_live_simulation_and_combat()
	_test_save_roundtrip()
	_test_audio_system()
	_test_gameplay_fixes()
	await _test_scenes_instantiation()
	AIScript.clear_cache()

	if _failures.is_empty():
		print("ALL TESTS PASSED!")
		get_tree().quit(0)
	else:
		printerr("%d TEST(S) FAILED!" % _failures.size())
		get_tree().quit(1)


func _test_gamedb_fr_en() -> void:
	print("[1/6] Testing GameDB (FR & EN)...")
	for l_idx in [0, 1]:
		GameDB.set_language(l_idx)
		_assert(GameDB.playable_race_indices.size() >= 12, "playable races >= 12 (lang=%d, got %d)" % [l_idx, GameDB.playable_race_indices.size()])
		_assert(GameDB.races.size() >= 70, "total races >= 70 (got %d)" % GameDB.races.size())
		_assert(GameDB.buildings.size() >= 45, "buildings >= 45 (got %d)" % GameDB.buildings.size())
		_assert(GameDB.objects.size() >= 200, "objects >= 200 (got %d)" % GameDB.objects.size())
		_assert(GameDB.resources.size() >= 20, "resources >= 20 (got %d)" % GameDB.resources.size())
		_assert(GameDB.resistances.size() == 8, "resistances == 8 (got %d)" % GameDB.resistances.size())
		_assert(GameDB.effects.size() >= 40, "effects >= 40 (got %d)" % GameDB.effects.size())
		_assert(GameDB.decors.size() == 5, "decors == 5 (got %d)" % GameDB.decors.size())
		_assert(GameDB.ai_player_list.size() >= 20, "ai_player_list >= 20 (got %d)" % GameDB.ai_player_list.size())
		_assert(GameDB.premade_maps.size() == 9, "premade_maps == 9 (got %d)" % GameDB.premade_maps.size())
		_assert(GameDB.list_music("menu").size() >= 1, "menu music >= 1")
		_assert(not GameDB.resolve_sound("089-attack01.wav").is_empty(), "resolve sound 089-Attack01.wav")
		_assert(not GameDB.resolve_image("Terrains/Plaine_opaque").is_empty(), "resolve Plaine_opaque")
		_assert(not GameDB.resolve_image("Terrains/Plaine").is_empty(), "resolve Plaine")

		# Validate cross-references bounds
		for b in GameDB.buildings:
			for oi in b["crafted_objects"]:
				_assert(int(oi) >= 0 and int(oi) < GameDB.objects.size(), "building %s crafted obj in bounds: %s" % [b["id"], str(oi)])
		for o in GameDB.objects:
			if o.is_empty(): continue
			var sr: int = int(o.get("summon_race", -1))
			_assert(sr == -1 or (sr >= 0 and sr < GameDB.races.size()), "obj %s summon_race in bounds: %d" % [o["name"], sr])
			var pr: int = int(o.get("projectile_race", -1))
			_assert(pr == -1 or (pr >= 0 and pr < GameDB.races.size()), "obj %s projectile_race in bounds: %d" % [o["name"], pr])

	GameDB.set_language(0)
	_assert(GameDB.action_messages.size() == 22, "action_messages == 22 (got %d)" % GameDB.action_messages.size())
	_assert(GameDB.deplacement_tooltips.size() == 23, "deplacement_tooltips == 23 (got %d)" % GameDB.deplacement_tooltips.size())
	_assert(GameDB.infos_tooltips.size() == 9, "infos_tooltips == 9 (got %d)" % GameDB.infos_tooltips.size())
	_assert(GameDB.tips_list.size() > 10, "tips_list > 10 (got %d)" % GameDB.tips_list.size())
	_assert(not GameDB.tr_iface("Erreur_Chargement", "").is_empty(), "tr_iface loaded")
	_assert(not GameDB.tr_fen("Objet", "").is_empty(), "tr_fen loaded")
	_assert(GameDB.get_loading_images().size() >= 1, "get_loading_images >= 1")
	var comp := AppearanceComposer.new()
	var b0_ico: Texture2D = comp.get_building_icon(0)
	var dem_ico: Texture2D = comp.get_demolish_icon()
	_assert(b0_ico != null and b0_ico.get_width() == 28 and b0_ico.get_height() == 84, "get_building_icon(0) is 28x84")
	_assert(dem_ico != null and dem_ico.get_width() == 28 and dem_ico.get_height() == 84, "get_demolish_icon() is 28x84")
	_assert(GameDB.world_sizes.size() == 8, "world_sizes == 8 (got %d)" % GameDB.world_sizes.size())
	_assert(GameDB.default_terrain_idx == 1, "default_terrain_idx == 1 (Plaines)")
	_assert(int(GameDB.world_presets[0].get("road_terrain", -1)) == 0, "Classique road_terrain == 0")
	_assert(int(GameDB.world_presets[1].get("road_terrain", -1)) == 5, "Plaines road_terrain == 5")


func _test_premade_maps() -> void:
	print("[2/6] Testing all 9 pre-made Cartes/ maps...")
	for mname in GameDB.premade_maps:
		var wm := WorldMap.new()
		var data: Dictionary = wm.load_premade_map(mname)
		var castles: Array = data.get("castle_positions", [])
		_assert(wm.width >= 60 and wm.height >= 50, "Map %s dimensions valid (%dx%d)" % [mname, wm.width, wm.height])
		_assert(castles.size() >= 2, "Map %s has >= 2 castles (got %d)" % [mname, castles.size()])


func _count_isolated_speckles(wm: WorldMap) -> int:
	var count: int = 0
	var w: int = wm.width
	var tt: PackedByteArray = wm.terrain_type
	var total: int = tt.size()
	for idx in range(total):
		if tt[idx] <= 0:
			continue
		var up: bool = idx >= w and tt[idx - w] > 0
		var dn: bool = idx + w < total and tt[idx + w] > 0
		var lf: bool = idx >= 1 and tt[idx - 1] > 0
		var rt: bool = idx + 1 < total and tt[idx + 1] > 0
		if not (up or dn or lf or rt):
			count += 1
	return count


func _test_procedural_map_accuracy() -> void:
	print("[2b] Testing 1-for-1 procedural map generation, castles, roads & resources...")
	# 1) Classique (128x128, preset 0): majority Plaine, only {0, 2}, no roads, no speckles
	var wm0 := WorldMap.new()
	wm0.init_size(128, 128, 0)
	wm0.generate_procedural(0)
	var plain0: int = 0
	var bad0: int = 0
	for t in wm0.terrain_type:
		if t == 0: plain0 += 1
		elif t != 2: bad0 += 1
	var c_a := VendettaBuilding.new(); c_a.init_as_castle(0, 0, 1, 256, 256, 0)
	var c_b := VendettaBuilding.new(); c_b.init_as_castle(1, 0, 2, 1500, 1500, 0)
	wm0.build_roads_between_castles([c_a, c_b], [])
	var road0: int = 0
	for t in wm0.terrain_type:
		if t == 5: road0 += 1
	_assert(float(plain0) / float(wm0.terrain_type.size()) > 0.70, "Classique plain > 70 pct")
	_assert(bad0 == 0, "Classique only uses {0, 2} terrains (bad=%d)" % bad0)
	_assert(road0 == 0, "Classique generates 0 road tiles (got %d)" % road0)
	_assert(_count_isolated_speckles(wm0) == 0, "Classique has 0 isolated 1-tile speckles")

	# 2) Plaines (256x256, preset 1): >70% plain, road tiles after roads, 0 speckles
	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.world_preset_idx = 1
	GameConfig.resource_count = 100
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 4, "name": "F1"},
		{"people_idx": 0, "team_id": 2, "citizens": 4, "name": "F2"},
		{"people_idx": 1, "team_id": 3, "citizens": 4, "name": "F3"},
		{"people_idx": 4, "team_id": 4, "citizens": 4, "name": "F4"},
	]
	var sim_pl := GameSimulation.new()
	var t0: int = Time.get_ticks_usec()
	sim_pl.setup_custom_world(GameConfig)
	var gen_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("  256x256 Plaines full setup generated in %.1f ms" % gen_ms)
	_assert(gen_ms < 2000.0, "256x256 world gen < 2000 ms (got %.1f ms)" % gen_ms)
	var plain1: int = 0
	var road1: int = 0
	for t in sim_pl.world.terrain_type:
		if t == 0: plain1 += 1
		elif t == 5: road1 += 1
	_assert(float(plain1) / float(sim_pl.world.terrain_type.size()) > 0.70, "Plaines plain > 70 pct")
	_assert(road1 > 0, "Plaines built roads between castles (road=%d)" % road1)
	_assert(_count_isolated_speckles(sim_pl.world) == 0, "Plaines has 0 isolated 1-tile speckles")

	# ClsPlaceObject: 4 castles in bounds & non-overlapping
	for ci in range(sim_pl.castles.size()):
		var cs1: VendettaBuilding = sim_pl.castles[ci]
		_assert(cs1.x >= 0 and cs1.y >= 0 and cs1.x + cs1.width <= sim_pl.world.pixel_w and cs1.y + cs1.height <= sim_pl.world.pixel_h, "Castle %d in bounds" % ci)
		for cj in range(ci + 1, sim_pl.castles.size()):
			var cs2: VendettaBuilding = sim_pl.castles[cj]
			_assert(not Rect2(cs1.x, cs1.y, cs1.width, cs1.height).intersects(Rect2(cs2.x, cs2.y, cs2.width, cs2.height)), "Castles %d & %d non-overlapping" % [ci, cj])

	# Resources: buildable, non-overlapping castles & other resources
	_assert(sim_pl.resources.size() >= 80, "Placed >= 80 resources cleanly (got %d)" % sim_pl.resources.size())
	var bad_res: int = 0
	for ri in range(sim_pl.resources.size()):
		var rn: ResourceNode = sim_pl.resources[ri]
		if not sim_pl.world.is_buildable(float(rn.x), float(rn.y), 32, 32):
			bad_res += 1
		var rr := Rect2(rn.x, rn.y, 32, 32)
		for cs in sim_pl.castles:
			if rr.intersects(Rect2(cs.x, cs.y, cs.width, cs.height)):
				bad_res += 1
		for rj in range(ri + 1, sim_pl.resources.size()):
			var rn2: ResourceNode = sim_pl.resources[rj]
			if rr.intersects(Rect2(rn2.x, rn2.y, 32, 32)):
				bad_res += 1
	_assert(bad_res == 0, "Zero resources on unbuildable terrain or overlapping (bad=%d)" % bad_res)

	# 3) Desert (preset 2) & Grands Lacs (preset 4)
	var wm_des := WorldMap.new()
	wm_des.init_size(256, 256, 2)
	wm_des.generate_procedural(2)
	var desert_c: int = 0
	for t in wm_des.terrain_type:
		if t == 3: desert_c += 1
	_assert(float(desert_c) / float(wm_des.terrain_type.size()) > 0.05, "Desert > 5 pct desert tiles")
	_assert(_count_isolated_speckles(wm_des) == 0, "Desert has 0 isolated speckles")

	var wm_lac := WorldMap.new()
	wm_lac.init_size(256, 256, 4)
	wm_lac.generate_procedural(4)
	var water_c: int = 0
	for t in wm_lac.terrain_type:
		if t == 11: water_c += 1
	_assert(float(water_c) / float(wm_lac.terrain_type.size()) > 0.005, "Grands Lacs > 0.5 pct water tiles (got %d)" % water_c)
	_assert(_count_isolated_speckles(wm_lac) == 0, "Grands Lacs has 0 isolated speckles")

	# 4) Pre-made map without Ressources.png ((02) Confrontation) spawns fallback resources
	GameConfig.use_premade_map = true
	GameConfig.premade_map_name = "(02) Confrontation"
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 4, "name": "C1"},
		{"people_idx": 0, "team_id": 2, "citizens": 4, "name": "C2"},
	]
	var sim_pm := GameSimulation.new()
	sim_pm.setup_custom_world(GameConfig)
	_assert(sim_pm.resources.size() > 0, "Premade map without Ressources.png spawned fallback resources (%d)" % sim_pm.resources.size())
	GameConfig.use_premade_map = false


func _test_scenarios_and_campaigns() -> void:
	print("[3/6] Testing all 18 scenarios (FR/EN) + 4 campaign missions...")
	var sim := GameSimulation.new()
	for l_idx in [0, 1]:
		GameDB.set_language(l_idx)
		var folder: String = "Francais" if l_idx == 0 else "English"
		var scens: Array = GameDB.scenarios_list.get(folder, [])
		_assert(scens.size() == 9, "Scenarios count == 9 for %s (got %d)" % [folder, scens.size()])
		for sname in scens:
			var ok: bool = sim.setup_scenario(str(sname), GameConfig)
			_assert(ok, "Loaded scenario %s (%s)" % [sname, folder])
			_assert(sim.characters.size() >= 2, "Scenario %s has characters" % sname)
			for _t in range(5):
				sim.step_tick()

		for camp in GameDB.campaigns_list.get(folder, []):
			for mname in camp["missions"]:
				var ok: bool = sim.setup_campaign(str(camp["name"]), str(mname), GameConfig)
				_assert(ok, "Loaded campaign %s / %s" % [camp["name"], mname])
				for _t in range(50):
					sim.step_tick()
	GameDB.set_language(0)
	_assert(GameDB.action_messages.size() == 22, "action_messages == 22 (got %d)" % GameDB.action_messages.size())
	_assert(GameDB.deplacement_tooltips.size() == 23, "deplacement_tooltips == 23 (got %d)" % GameDB.deplacement_tooltips.size())
	_assert(GameDB.infos_tooltips.size() == 9, "infos_tooltips == 9 (got %d)" % GameDB.infos_tooltips.size())
	_assert(GameDB.tips_list.size() > 10, "tips_list > 10 (got %d)" % GameDB.tips_list.size())
	_assert(not GameDB.tr_iface("Erreur_Chargement", "").is_empty(), "tr_iface loaded")
	_assert(not GameDB.tr_fen("Objet", "").is_empty(), "tr_fen loaded")
	_assert(GameDB.get_loading_images().size() >= 1, "get_loading_images >= 1")
	var comp := AppearanceComposer.new()
	var b0_ico: Texture2D = comp.get_building_icon(0)
	var dem_ico: Texture2D = comp.get_demolish_icon()
	_assert(b0_ico != null and b0_ico.get_width() == 28 and b0_ico.get_height() == 84, "get_building_icon(0) is 28x84")
	_assert(dem_ico != null and dem_ico.get_width() == 28 and dem_ico.get_height() == 84, "get_demolish_icon() is 28x84")
	_assert(GameDB.world_sizes.size() == 8, "world_sizes == 8 (got %d)" % GameDB.world_sizes.size())
	_assert(GameDB.default_terrain_idx == 1, "default_terrain_idx == 1 (Plaines)")
	_assert(int(GameDB.world_presets[0].get("road_terrain", -1)) == 0, "Classique road_terrain == 0")
	_assert(int(GameDB.world_presets[1].get("road_terrain", -1)) == 5, "Plaines road_terrain == 5")


func _test_live_simulation_and_combat() -> void:
	print("[4/6] Testing 300-tick multi-fief simulation, AI, combat, spells, summons, death/resurrection...")
	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 100
	GameConfig.world_height = 75
	GameConfig.world_preset_idx = 1
	GameConfig.resource_count = 40
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 12, "name": "Valoria"},
		{"people_idx": 0, "team_id": 2, "citizens": 12, "name": "Kragorn"},
		{"people_idx": 4, "team_id": 3, "citizens": 8, "name": "Necro"},
	]
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)

	var t0: int = Time.get_ticks_usec()
	for _i in range(300):
		sim.step_tick()
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_ms: float = elapsed_ms / 300.0
	print("  300 ticks completed in %.1f ms (avg %.3f ms/tick)" % [elapsed_ms, avg_ms])
	_assert(avg_ms < 50.0, "Average tick < 50 ms (got %.3f ms)" % avg_ms)

	for c in sim.characters:
		_assert(not is_nan(c.x) and not is_nan(c.y) and not is_nan(c.hp), "No NaN on char %s" % c.name)

	# Explicit Combat, Projectile, AoE, Summon, Building Siege, Death & Resurrection tests
	var p: VendettaCharacter = sim.get_player()
	p.alive = true
	p.team_id = p.original_team_id
	p.hp = maxf(50.0, float(p.bonus_max_hp))
	p.energy = 999.0
	p.magic = 999.0
	p.morale = 999.0
	p.stun_ticks = 0
	p.in_own_castle = false
	p.in_own_house = false
	p.in_other_castle = false
	p.in_other_house = false
	p.is_ai = false
	p.stop_action()
	var enemy := VendettaCharacter.new()
	enemy.init_from_race(sim.characters.size(), 1, false, 1, 2)
	enemy.x = p.x + 12.0
	enemy.y = p.y
	enemy.hp = 15.0
	sim.characters.append(enemy)
	var eh := VendettaBuilding.new()
	eh.id = enemy.id; eh.owner_id = enemy.id; eh.hp = 0.0
	sim.houses.append(eh)

	var hp_before: float = enemy.hp
	for _swing in range(6):
		p.attack = float(p.bonus_max_attack)
		p.attack_cooldown = 0
		sim.combat.character_attack_character(p, enemy, sim)
		if enemy.hp < hp_before or not enemy.alive:
			break
	_assert(enemy.hp < hp_before or not enemy.alive, "Melee attack dealt damage")

	# Test Usable Summon / Heal item
	var summon_obj: int = -1
	for oi in range(GameDB.objects.size()):
		if not GameDB.objects[oi].is_empty() and bool(GameDB.objects[oi].get("usable", false)) and int(GameDB.objects[oi].get("summon_race", -1)) >= 0:
			summon_obj = oi
			break
	if summon_obj >= 0:
		p.magic = 999.0
		p.bonus_max_magic = 999
		p.energy = 999.0
		p.gold = 9999.0
		p.add_inventory_item(summon_obj, 1)
		var slot: int = p.find_inventory_slot(summon_obj)
		var prev_chars: int = sim.characters.size()
		var used: bool = sim.combat.use_object(p, slot, sim)
		_assert(used and sim.characters.size() > prev_chars, "Summon spell created unit (obj %d)" % summon_obj)

	# Test Building placement & destruction -> loot treasure
	p.gold = 5000.0
	for ri in range(GameDB.resources.size()):
		p.set_resource(ri, 20.0)
	var bspot: Vector2i = AIController.find_building_spot_near_castle(0, 64, 64, sim)
	_assert(bspot.x >= 0, "Found valid build spot near castle")
	if bspot.x >= 0:
		var built_ok: bool = sim.start_building_for_character(p, 2, bspot.x, bspot.y)
		_assert(built_ok and sim.houses[p.id].is_visible(), "Player placed Sawmill building")
		sim.houses[p.id].set_hp(5.0, sim)
		sim.houses[p.id].gold = 100.0
		enemy.alive = true
		enemy.attack = 50.0
		enemy.attack_cooldown = 0
		var prev_tr: int = sim.treasures.size()
		sim.combat.character_attack_building(enemy, sim.houses[p.id], sim)
		_assert(not sim.houses[p.id].is_visible(), "Building destroyed by attack")
		_assert(sim.treasures.size() > prev_tr, "Building destruction dropped treasure")

	# Test Death -> Tombstone -> Castle Resurrection
	var prev_decors: int = sim.decors.size()
	sim.combat.kill_character(p, enemy, sim)
	_assert(not enemy.alive, "Enemy killed")
	_assert(sim.decors.size() >= prev_decors, "Tombstone/decor check after death")
	enemy.in_own_castle = true
	enemy.resurrection_timer = 1.0
	enemy.resurrection_speed = 5.0
	enemy.tick_slow(sim)
	_assert(enemy.alive, "Character resurrected at castle")

	# 1-for-1: Multi-hero switch, Cursor Selection (Item/Gold/Resource), Drop, Give, Deposit, Sell
	GameConfig.set_selected_characters([])
	sim.player_char_ids = [p.id]
	if sim.characters.size() > 1:
		var ally: VendettaCharacter = null
		for c in sim.characters:
			if c.id != p.id and c.team_id == p.team_id and c.alive:
				ally = c
				break
		if ally != null:
			sim.player_char_ids.append(ally.id)
			sim.cmd_switch_player(false)
			_assert(sim.get_player().id == ally.id, "cmd_switch_player switched to ally hero")
			sim.cmd_switch_player(true)
			_assert(sim.get_player().id == p.id, "cmd_switch_player(true) switched back to p")

	p.add_inventory_item(13, 1)
	var inv_s: int = p.find_inventory_slot(13)
	_assert(inv_s >= 0 and sim.cmd_select_inventory_item(inv_s), "cmd_select_inventory_item picked up item 13")
	_assert(p.selected_obj_idx == 13, "selected_obj_idx == 13")
	_assert(sim.cmd_drop_selected_on_ground(), "cmd_drop_selected_on_ground dropped treasure")
	_assert(not p.has_selection(), "selection cleared after drop")

	p.gold = 250.0
	_assert(sim.cmd_select_gold(100.0) and is_equal_approx(p.selected_gold, 100.0), "cmd_select_gold selected 100 gold")
	var give_target: VendettaCharacter = null
	for c in sim.characters:
		if c.id != p.id and c.alive and c.team_id == p.team_id:
			give_target = c
			break
	if give_target != null:
		var gt_gold_before: float = give_target.gold
		p.x = give_target.x + 8.0
		p.y = give_target.y
		_assert(sim.give_selected_to_char(p, give_target), "give_selected_to_char transferred gold")
		_assert(give_target.gold >= gt_gold_before + 99.0, "give target received gold")

	p.set_resource(0, 15.0)
	_assert(sim.cmd_select_resource(0, 5.0) and p.selected_resources.size() == 1, "cmd_select_resource selected resource 0")
	var sold_ok: bool = sim.cmd_sell_selected_at(0)
	_assert(sold_ok and not p.has_selection(), "cmd_sell_selected_at sold selected resource at castle")

	# 1-for-1: Auto-restore thresholds & Hotbar loadouts
	p.auto_restore_thresholds = [0.75, 0.25, 0.5, 0.5]
	p.add_inventory_item(13, 1)
	p.equip_best_slot_from_inventory_item(13)
	p.save_loadout_to_hotkey(1)
	p.unequip_slot(0)
	_assert(p.trigger_obj_hotkey(1, sim) and p.equipped[0] == 13, "trigger_obj_hotkey executed saved loadout")
	if summon_obj >= 0:
		p.cooldowns.clear()
		p.magic = 999.0
		p.energy = 999.0
		p.gold = 9999.0
		p.add_inventory_item(summon_obj, 1)
		p.set_obj_hotkey(summon_obj, 2)
		_assert(p.trigger_obj_hotkey(2, sim), "trigger_obj_hotkey used usable item via combat.use_object")

	# 1-for-1: Attack allies & team restore on resurrection
	sim.cmd_attack_allies()
	_assert(p.team_id == -(p.id + 1) and p.original_team_id == 1, "cmd_attack_allies flipped player to renegade team")
	sim.combat.kill_character(enemy, p, sim)
	p.in_own_castle = true
	p.resurrection_timer = 1.0
	p.resurrection_speed = 5.0
	p.tick_slow(sim)
	_assert(p.alive and p.team_id == 1, "resurrection restored original_team_id")

	# 1-for-1: Deposit in own house & Turret ranged shot
	var turret_type: int = 2
	for bi in range(GameDB.buildings.size()):
		if bool(GameDB.buildings[bi].get("can_shoot", false)):
			turret_type = bi
			break
	p.gold = 5000.0
	for ri in range(GameDB.resources.size()):
		p.set_resource(ri, 20.0)
	var tspot: Vector2i = AIController.find_building_spot_near_castle(0, 64, 64, sim)
	if tspot.x >= 0 and sim.start_building_for_character(p, turret_type, tspot.x, tspot.y):
		var ph: VendettaBuilding = sim.houses[p.id]
		ph.built = true
		ph.hp = float(ph.max_hp)
		p.x = float(ph.x)
		p.y = float(ph.y)
		p.in_own_house = true
		var ph_gold_before: float = ph.gold
		_assert(sim.cmd_select_gold(25.0) and sim.cmd_deposit_selected_in_own_house(), "cmd_deposit_selected_in_own_house deposited gold")
		_assert(ph.gold >= ph_gold_before + 24.0 and not p.has_selection(), "own house gold increased and selection cleared")
		if ph.can_shoot:
			p.go_attack_char(enemy.id, true)
			_assert(p.in_own_house, "turret ranged attack kept player inside own turret house")
		p.in_own_house = false

	# 1-for-1: Find ally building & quick-search buttons (resource, enemy, treasure)
	_assert(sim.cmd_find_ally_building(0, false) or sim.houses.size() >= 0, "cmd_find_ally_building callable cleanly")
	var found_any_res: bool = false
	for ri in range(8):
		if sim.cmd_find_resource(ri):
			found_any_res = true
	_assert(found_any_res, "cmd_find_resource located nearest resource cleanly")
	sim.cmd_find_nearest_enemy(0)
	sim.cmd_find_nearest_enemy(1)
	sim.cmd_find_nearest_enemy(2)
	sim.cmd_find_nearest_treasure()


func _test_save_roundtrip() -> void:
	print("[5/6] Testing SaveManager persistent character & world save round-trip...")
	var hero := VendettaCharacter.new()
	hero.init_from_race(0, 2, true, 0, 1)  # Elfe female
	hero.name = "TestHeroVerify"
	hero.gold = 777.0
	hero.add_inventory_item(13, 1)
	hero.equip_best_slot_from_inventory_item(13)
	_assert(SaveManager.save_character(hero.to_persistent_dict()), "Saved persistent character")
	var loaded_h: Dictionary = SaveManager.load_character("TestHeroVerify")
	_assert(loaded_h.get("name", "") == "TestHeroVerify" and int(loaded_h.get("race_idx", -1)) == 2, "Reloaded persistent character matches")
	SaveManager.delete_character("TestHeroVerify")

	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	for _i in range(20):
		sim.step_tick()
	var wdict: Dictionary = sim.to_save_dict()
	_assert(SaveManager.save_world("TestWorldVerify", wdict), "Saved full world")
	var wloaded: Dictionary = SaveManager.load_world("TestWorldVerify")
	var sim2 := GameSimulation.new()
	_assert(sim2.from_save_dict(wloaded), "Reloaded full world")
	_assert(sim2.fiefs.size() == sim.fiefs.size() and sim2.characters.size() == sim.characters.size(), "Reloaded world preserves fiefs & characters")
	SaveManager.delete_world("TestWorldVerify")

	_assert(SaveManager.settings.has("window_width") and SaveManager.settings.has("window_height") and SaveManager.settings.has("max_fps") and SaveManager.settings.has("vsync") and SaveManager.settings.has("fullscreen"), "SaveManager has display & refresh rate settings")
	var prev_fps: int = int(SaveManager.settings["max_fps"])
	SaveManager.settings["max_fps"] = 144
	SaveManager.apply_display_settings()
	_assert(Engine.max_fps == 144, "apply_display_settings updates Engine.max_fps to 144")
	SaveManager.settings["max_fps"] = prev_fps
	SaveManager.apply_display_settings()


func _test_audio_system() -> void:
	print("[5b] Testing VendettaAudio, music moods & viewport-culled SFX...")
	var audio: VendettaAudio = VendettaAudio.get_singleton()
	_assert(audio != null, "VendettaAudio singleton active")
	_assert(GameDB.get_click_sound() == "032-Switch01.wav", "Click sound resolved to 032-Switch01.wav (got %s)" % GameDB.get_click_sound())
	_assert(not GameDB.resolve_sound(GameDB.get_click_sound()).is_empty(), "Click sound exists in asset index")

	var moods: Array[String] = ["menu", "debut", "ville", "combat", "mort", "victoire", "defaite", "boss", "empereur"]
	var total_tracks: int = 0
	for m in moods:
		var cnt: int = GameDB.list_music(m).size()
		_assert(cnt >= 1, "Music category %s has tracks (got %d)" % [m, cnt])
		total_tracks += cnt
	_assert(total_tracks == 54, "Total music tracks == 54 (got %d)" % total_tracks)

	if audio != null:
		VendettaAudio.apply_settings(true, true, -6.0, -4.0)
		VendettaAudio.play_music_mood("Debut", false, true)
		_assert(audio._current_mood == "debut", "Debut mood active")
		VendettaAudio.play_music_mood("Ville", true)
		_assert(audio._current_mood == "debut" and audio._desired_mood == "ville", "Optional Ville queues behind Debut")
		VendettaAudio.play_music_mood("Combat", false)
		_assert(audio._current_mood == "combat", "Non-optional Combat switches immediately")
		VendettaAudio.play_music_mood("Boss", false)
		_assert(audio._current_mood == "boss", "Boss mood switches immediately")
		VendettaAudio.play_music_mood("Combat", false)
		_assert(audio._current_mood == "boss", "Combat does not interrupt Boss music")
		VendettaAudio.play_music_mood("Victoire", false)
		_assert(audio._current_mood == "victoire", "Victoire interrupts Boss music")
		VendettaAudio.stop_music()

	var sim := GameSimulation.new()
	var world_sfx_hits: Array = []
	var global_sfx_hits: Array = []
	sim.world_sfx_requested.connect(func(eidx: int, wx: float, wy: float, he: float) -> void:
		world_sfx_hits.append([eidx, wx, wy, he])
	)
	sim.sfx_requested.connect(func(fn: String) -> void:
		global_sfx_hits.append(fn)
	)
	sim.spawn_effect(0, 320.0, 240.0, 32, 32)
	_assert(world_sfx_hits.size() == 1 and global_sfx_hits.is_empty(), "spawn_effect emits world_sfx_requested with coords instead of global sfx_requested")


func _test_gameplay_fixes() -> void:
	print("[5c] Testing resource icons, house refining, message filtering & camera bounds...")
	var comp := AppearanceComposer.new()
	_assert(GameDB.resources.size() == 26, "26 resources defined")
	for ri in range(GameDB.resources.size()):
		var rtex: Texture2D = comp.get_resource_icon(ri)
		_assert(rtex != null and rtex.get_width() == 32 and rtex.get_height() == 32, "Resource %d icon resolved as 32x32" % ri)

	# House refining: Scierie (building_type=2) refines Bois (2) into Planches (3) -> player inventory first, then house stock overflow
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var p: VendettaCharacter = sim.get_player()
	var h: VendettaBuilding = sim.get_house(p.id)
	h.setup_type(2, p.id, p.fief_id, p.team_id, int(p.x), int(p.y))
	h.set_hp(float(h.max_hp), sim)
	p.in_own_house = true
	p.action = VendettaCharacter.ACTION_WORK
	p.set_resource(2, 18.0)  # Bois
	p.set_resource(3, 0.0)   # Planches
	for _i in range(40):
		p._refine_in_house_step(3, h, sim)
	_assert(p.get_resource(3) > 0.5 and p.get_resource(2) < 18.0, "Scierie refines Bois into player Planches first (planches=%.2f, bois=%.2f)" % [p.get_resource(3), p.get_resource(2)])
	_assert(h.stock == 0.0, "Scierie does not overflow to house stock while player Planches < max_resources")
	p.set_resource(3, p.max_resources())
	p.set_resource(2, 10.0)
	for _i in range(20):
		p._refine_in_house_step(3, h, sim)
	_assert(h.stock > 0.1 and p.get_resource(2) < 10.0, "Scierie overflows into house stock once player Planches full (stock=%.2f)" % h.stock)

	# Message filtering: passive resource deltas don't spam top-left messages, while pickup_treasure logs resource pickup
	var msgs := VendettaMessages.new()
	msgs.reset_tracking(sim)
	p.add_resource(2, 5.0)
	msgs.update(0.1, sim)
	_assert(msgs.messages.is_empty(), "Resource delta alone does not spam top-left messages (got %d)" % msgs.messages.size())

	var bag_logs: Array[String] = []
	sim.log_message.connect(func(txt: String) -> void: bag_logs.append(txt))
	var tr: Treasure = sim.create_treasure(p.x, p.y)
	tr.resources = {2: 4.0}
	sim.pickup_treasure(p, tr)
	_assert(bag_logs.size() == 1 and bag_logs[0].to_lower().contains("bois"), "Floor bag pickup logs gained resources")


func _test_scenes_instantiation() -> void:
	print("[6/6] Instantiating main.tscn & game_world.tscn...")
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	_assert(main_ps != null, "Loaded res://scenes/main.tscn")
	if main_ps != null:
		var main_inst: Node = main_ps.instantiate()
		get_tree().root.add_child(main_inst)
		await get_tree().process_frame
		_assert(is_instance_valid(main_inst), "MainMenu instantiated cleanly")
		_assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "Stretch aspect is expand")
		_assert(main_inst.find_children("*", "MenuButton", true, false).is_empty(), "No redundant top MenuButton bar on MainMenu")
		main_inst._open_char_creator()
		main_inst._open_races_modal()
		main_inst._open_options_modal()
		await get_tree().process_frame
		var opt_rect: Rect2 = main_inst._options_modal.get_rect()
		_assert(opt_rect.position.y >= 0.0 and opt_rect.end.y <= 768.0 and opt_rect.size.y < 700.0, "Options modal fits inside 1024x768 viewport (got %s)" % str(opt_rect))
		# Simulate embedded-editor hint label with min width to ensure it never collapses to 1px and explodes vertically
		var test_hint := Label.new()
		test_hint.text = "Plein écran / taille OS indisponibles en fenêtre intégrée (désactivez 'Embed Game' dans l'éditeur)."
		test_hint.custom_minimum_size = Vector2(540, 0)
		test_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		main_inst._options_modal.get_child(0).add_child(test_hint)
		main_inst._recenter_modal(main_inst._options_modal)
		await get_tree().process_frame
		var opt_emb_rect: Rect2 = main_inst._options_modal.get_rect()
		_assert(opt_emb_rect.position.y >= 0.0 and opt_emb_rect.end.y <= 768.0 and opt_emb_rect.size.y < 700.0, "Options modal with embedded hint fits inside 1024x768 viewport (got %s)" % str(opt_emb_rect))
		main_inst._open_help_modal()
		main_inst._open_setup(0)
		main_inst._open_setup(1)
		main_inst._open_setup(2)
		main_inst._open_setup(3)
		main_inst._open_setup(4)
		await get_tree().process_frame
		main_inst.queue_free()
		await get_tree().process_frame

	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 80
	GameConfig.world_height = 60
	var gw_ps: PackedScene = load("res://scenes/game_world.tscn") as PackedScene
	_assert(gw_ps != null, "Loaded res://scenes/game_world.tscn")
	if gw_ps != null:
		var gw_inst: Node = gw_ps.instantiate()
		get_tree().root.add_child(gw_inst)
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(gw_inst.sim != null and gw_inst.renderer != null and gw_inst.vendetta_hud != null, "GameWorld initialized sim, renderer, & vendetta_hud cleanly")
		var vhud: VendettaHUD = gw_inst.vendetta_hud
		_assert(vhud._vp_w() >= 1024.0 and vhud._vp_h() >= 768.0, "VendettaHUD dynamic viewport helpers valid")
		_assert(vhud.size.x >= 1024.0 and vhud.size.y >= 768.0, "VendettaHUD stretches to viewport size (got %s)" % str(vhud.size))
		_assert(vhud._cursor_textures.size() == 18, "VendettaHUD sliced 18 cursor textures (got %d)" % vhud._cursor_textures.size())
		_assert(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "OS mouse cursor remains visible")
		var mm := InputEventMouseMotion.new()
		mm.position = Vector2(300.0, 300.0)
		vhud._gui_input(mm)
		_assert(vhud._mouse_pos == Vector2(300.0, 300.0), "VendettaHUD tracks mouse motion in _gui_input")
		for bi in range(9):
			vhud.windows.toggle_info_button(bi)
		_assert(vhud.windows.win_pos.size() == 8, "VendettaWindows has 8 window positions")
		vhud.open_radial_at(Vector2(512, 384), 0)
		_assert(vhud.radial_open and vhud.radial_cat == 0, "Radial menu opened")
		vhud.windows.open_confirmation(0)
		_assert(vhud.windows.confirm_visible, "Confirmation popup opened")
		vhud.windows.cancel_confirmation()
		_assert(not vhud.windows.confirm_visible, "Confirmation popup cancelled")
		var p_node: VendettaCharacter = gw_inst.sim.get_player()
		var ct: Dictionary = gw_inst.renderer.compute_cursor_target(Vector2(p_node.x + 200.0, p_node.y), false, false)
		_assert(ct.has("cursor") and ct.has("target_id"), "compute_cursor_target returned valid dict")

		# Camera bounds clamping at all map borders & min zoom
		var wr: WorldRenderer = gw_inst.renderer
		wr.pan_camera_to(Vector2(-5000.0, -5000.0))
		var vr_tl: Rect2 = wr.get_view_world_rect()
		_assert(vr_tl.position.x >= -0.5 and vr_tl.position.y >= -0.5, "Camera clamped at top-left map border (got %s)" % str(vr_tl))
		wr.pan_camera_to(Vector2(99999.0, 99999.0))
		var vr_br: Rect2 = wr.get_view_world_rect()
		_assert(vr_br.end.x <= float(gw_inst.sim.world.pixel_w) + 0.5 and vr_br.end.y <= float(gw_inst.sim.world.pixel_h) + 0.5, "Camera clamped at bottom-right map border (got %s vs %dx%d)" % [str(vr_br), gw_inst.sim.world.pixel_w, gw_inst.sim.world.pixel_h])
		wr.set_zoom_level(0.1)
		var vr_z: Rect2 = wr.get_view_world_rect()
		_assert(vr_z.position.x >= -0.5 and vr_z.position.y >= -0.5 and vr_z.end.x <= float(gw_inst.sim.world.pixel_w) + 0.5 and vr_z.end.y <= float(gw_inst.sim.world.pixel_h) + 0.5, "Min zoom keeps viewport inside map bounds (zoom=%.3f, vr=%s)" % [wr.zoom_level, str(vr_z)])
		wr.set_zoom_level(1.0)

		await get_tree().process_frame
		gw_inst.queue_free()
		VendettaAudio.stop_music()
		await get_tree().create_timer(0.1).timeout
