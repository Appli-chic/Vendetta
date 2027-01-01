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
	_test_reseau()
	await _test_session_reseau()
	_test_repaires()
	_test_raids()
	_test_evenements_monde()
	_test_mer()
	_test_faune()
	_test_brouillard()
	_test_chasse()
	_test_auberge()
	_test_caravanes()
	_test_tactique()
	_test_strategie()
	_test_eclaireurs()
	_test_nuit()
	_test_lumieres()
	_test_forets()
	_test_massifs()
	_test_lieux()
	_test_saisons()
	_test_mode_auto()
	_test_peche()
	_test_alliages()
	_test_souffles()
	_test_panoplies()
	_test_croissants()
	_test_textes_flottants()
	_test_sorts()
	_test_grimoire()
	_test_techniques()
	_test_epiques()
	_test_interface_joueur()
	_test_messages_et_scripts()
	_test_options_et_stastistiques()
	await _test_affichage()
	_test_param_partie()
	_test_audio_system()
	_test_gameplay_fixes()
	await _test_scenes_instantiation()
	await _test_menu_principal()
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
	_assert(b0_ico != null and b0_ico.get_width() == 84 and b0_ico.get_height() == 252, "get_building_icon(0) is 84x252")
	_assert(dem_ico != null and dem_ico.get_width() == 84 and dem_ico.get_height() == 252, "get_demolish_icon() is 84x252")
	# Every sheet holds 3 steps by 4 directions, FINESSE pixels for one of the drawing
	var pas_f: int = 3 * AppearanceComposer.FINESSE
	var rang_f: int = 4 * AppearanceComposer.FINESSE
	var mauvaises: Array[String] = []
	for r in GameDB.races:
		if r.is_empty() or Grimoire.races.values().has(r.get("id", -1)):   # the called spirits draw themselves
			continue
		var dossiers: Array = [r.get("appearance_path_m", ""), r.get("appearance_path_f", "")] if int(r.get("appearance_categories", 0)) <= 0 else (r["appearance_dirs_m"] as Array) + (r["appearance_dirs_f"] as Array)
		for d in dossiers:
			var dossier: String = str(d).replace("\\", "/")
			if dossier == "" or dossier.ends_with("Orbes de givre"):   # the orb's other sizes draw themselves
				continue
			if int(r.get("appearance_categories", 0)) <= 0:
				dossier = "Persos/" + dossier.trim_prefix("Persos/")
			else:
				dossier = "Apparences/" + dossier.trim_prefix("Apparences/")
			for f in GameDB.list_appearance_files(dossier):
				var t: Texture2D = comp.get_tex(dossier + "/" + f)
				if t == null or t.get_width() % pas_f != 0 or t.get_height() % rang_f != 0:
					mauvaises.append(dossier + "/" + f)
	_assert(mauvaises.is_empty(), "Character sheets hold whole frames (%s)" % str(mauvaises.slice(0, 5)))
	# A cut is a man's or a woman's, never both, whatever its colour
	var coupes: Dictionary = {}
	var doublons: Array = []
	for g in ["M", "F", "Fees"]:
		for f in GameDB.list_appearance_files("Apparences/Cheveux/" + g):
			var im: Image = comp.get_tex("Apparences/Cheveux/%s/%s" % [g, f]).get_image()
			if im.is_compressed():
				im.decompress()
			var contour := PackedByteArray()
			for y in range(1, im.get_height(), 3):
				for x in range(1, im.get_width(), 3):
					contour.append(1 if im.get_pixel(x, y).a > 0.5 else 0)
			if not coupes.has(contour):
				coupes[contour] = {}
			else:
				doublons.append([f, coupes[contour]])
			coupes[contour][g] = f
	# every colour for every cut; what is not hair keeps its own
	for chemin in ["Cheveux/M/court.png", "Cheveux/F/longs.png", "Cheveux/Fees/longue.png", "Barbes/Nains/forgeron.png"]:
		var brute: Texture2D = comp.get_tex("Apparences/" + chemin)
		var rousse: Texture2D = Coiffures.teindre(brute, "roux")
		var a_: Image = Epiques.image_nette(brute, 3)
		var b_: Image = Epiques.image_nette(rousse, 3)
		var tons_r: Array = Coiffures.TEINTES["roux"].map(func(h: String) -> Color: return Color(h))
		var justes: bool = Coiffures._lire(brute)[1].size() == 3 and a_.get_size() == b_.get_size()
		for y in range(a_.get_height()):
			for x in range(a_.get_width()):
				var ca: Color = a_.get_pixel(x, y)
				var cb: Color = b_.get_pixel(x, y)
				justes = justes and (cb in tons_r if ca.a8 == 255 and ca != Coiffures.CONTOUR else ca == cb)
		_assert(justes, "%s can be red" % chemin)
	_assert(coupes.size() > 40 and doublons.is_empty(), "No haircut comes twice, for men, women or fairies (%d cuts, %s)" % [coupes.size(), str(doublons)])
	# a hero made when each came in several colours keeps theirs, in the colour chosen
	var perdues: Array = Coiffures.ANCIENNES.values().filter(func(v: String) -> bool:
		return not Coiffures.TEINTES.has(Coiffures.teinte(v)) or not ["M", "F", "Fees"].any(func(g: String) -> bool: return Coiffures.coupe(v) in GameDB.list_appearance_files("Apparences/Cheveux/" + g)))
	_assert(perdues.is_empty(), "Every old cut has a new one (%s)" % str(perdues))
	_assert(Coiffures.moderne("mann-ff6-sabin02.png|roux") == "court.png|roux" and Coiffures.moderne("mann31.png") == "court.png|rouge" and Coiffures.moderne("court.png|bleu") == "court.png|bleu", "An old hero's hair is found again")
	for arme in ["Epee", "Arc long", "Bouclier", "Hallebarde d orichalque"]:
		var no_arme: int = GameDB.objects.find_custom(func(o: Dictionary) -> bool: return str(o.get("image", "")) == arme)
		var en_main: Texture2D = comp.feuille_arme(no_arme)
		_assert(en_main != null and AppearanceComposer.cadre(en_main) == AppearanceComposer.CADRE, "%s is shown in the hand" % arme)
	# who stands faces us, who walks looks where they go
	var debout := VendettaCharacter.new()
	debout.hp = 10.0
	_assert(comp.regard(debout) == AppearanceComposer.FACE, "Standing: seen from the front")
	debout.facing = 4
	debout.moving = true
	_assert(comp.regard(debout) == 4, "Walking left: seen from the left")
	# a dagger in each hand, both count; a shield is not a blade
	var no_objet := func(image: String) -> int: return GameDB.objects.find_custom(func(o: Dictionary) -> bool: return str(o.get("image", "")) == image)
	var dague: int = no_objet.call("Dague")
	_assert(AppearanceComposer.est_lame(dague) and not AppearanceComposer.est_lame(no_objet.call("Bouclier")) and not AppearanceComposer.est_lame(no_objet.call("Hache")), "One-handed blades are told from shields and two-handed weapons")
	var assassin := VendettaCharacter.new()
	assassin.init(0)
	assassin.objet_ajouter_inventaire(dague)
	assassin.objet_ajouter_inventaire(dague)
	for i in range(assassin.inventory.size()):
		if assassin._inv_actif(i):
			assassin.objet_equiper(i)
	if assassin._inv_actif(0):   # two of them on one place
		assassin.objet_equiper(0)
	_assert(assassin.equipped[0] == dague and assassin.equipped[1] == dague, "A dagger in each hand (%s)" % str(assassin.equipped.slice(0, 2)))
	_assert(comp.feuille_arme(GameDB.objects.find_custom(func(o: Dictionary) -> bool: return str(o.get("image", "")) == "Casque")) == null, "A helmet is not held")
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
	var tt = wm.terrain_type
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
		elif t != 2 and t != 11 and t != 3: bad0 += 1  # dirt, plus its few lakes and their beaches
	var c_a := VendettaBuilding.new(); c_a.init_as_castle(0, 0, 1, 256, 256, 0)
	var c_b := VendettaBuilding.new(); c_b.init_as_castle(1, 0, 2, 1500, 1500, 0)
	wm0.build_roads_between_castles([c_a, c_b], [])
	var road0: int = 0
	for t in wm0.terrain_type:
		if t == 5: road0 += 1
	_assert(float(plain0) / float(wm0.terrain_type.size()) > 0.70, "Classique plain > 70 pct")
	_assert(bad0 == 0, "Classique only uses plain, dirt, lakes and beaches (bad=%d)" % bad0)
	_assert(road0 == 0, "Classique generates 0 road tiles (got %d)" % road0)
	_assert(_count_isolated_speckles(wm0) == 0, "Classique has 0 isolated 1-tile speckles")

	# 2) Plaines (256x256, preset 1): mostly plain (>50%: the coherent biomes give
	#    each preset its full share of herbs, dirt, water...), roads, 0 speckles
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
	_assert(float(plain1) / float(sim_pl.world.terrain_type.size()) > 0.50, "Plaines plain > 50 pct")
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
		if rn.appearance == Peche.BANC:
			continue   # in the water, see _test_peche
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
	var attendu: int = VB.clng(sim_pm.world.nombre_cases_constructibles() / 300.0) + 1
	var a_terre: int = sim_pm.resources.filter(func(r: ResourceNode) -> bool: return r.appearance != Peche.BANC).size()
	_assert(a_terre == attendu, "Map without Ressources.png: CLng(constructible/300)+1 resources (got %d, want %d)" % [a_terre, attendu])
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
				_assert(sim.evenements != null and sim.evenements.parse_error == "", "Mission script %s parsed (%s)" % [mname, sim.evenements.parse_error if sim.evenements != null else "no .scr"])
				for _t in range(200):
					sim.step_tick()
				_assert(sim._derniere_erreur_script == "", "Mission script %s runs without error (%s)" % [mname, sim._derniere_erreur_script])
				var parole: String = sim.characters[0].speech_text + sim.characters[1].speech_text
				_assert(parole != "" or not sim.objectives.is_empty(), "Mission %s: the script talks or sets objectives" % mname)
				print("    %s: objectives=%s speech=%s" % [mname, str(sim.objectives), parole.left(70)])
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
	_assert(b0_ico != null and b0_ico.get_width() == 84 and b0_ico.get_height() == 252, "get_building_icon(0) is 84x252")
	_assert(dem_ico != null and dem_ico.get_width() == 84 and dem_ico.get_height() == 252, "get_demolish_icon() is 84x252")
	_assert(GameDB.world_sizes.size() == 8, "world_sizes == 8 (got %d)" % GameDB.world_sizes.size())
	_assert(GameDB.default_terrain_idx == 1, "default_terrain_idx == 1 (Plaines)")
	_assert(int(GameDB.world_presets[0].get("road_terrain", -1)) == 0, "Classique road_terrain == 0")
	_assert(int(GameDB.world_presets[1].get("road_terrain", -1)) == 5, "Plaines road_terrain == 5")


func _test_live_simulation_and_combat() -> void:
	print("[4/6] 300-tick world simulation, ModCommandes semantics, combat, victory, treasures, battle layout...")
	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 100
	GameConfig.world_height = 75
	GameConfig.world_preset_idx = 1
	GameConfig.resource_count = 40
	GameConfig.set_selected_characters([])
	GameConfig.selected_character_name = ""
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 12, "name": "Valoria"},
		{"people_idx": 0, "team_id": 2, "citizens": 12, "name": "Kragorn"},
		{"people_idx": 4, "team_id": 3, "citizens": 8, "name": "Necro"},
	]
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	_assert(sim.characters.size() == 32 and sim.houses.size() == 32, "One house slot per character (Maisons index-aligned)")
	_assert(sim.castles.size() == 3 and sim.fiefs.size() == 3, "One castle per fief")

	var t0: int = Time.get_ticks_usec()
	for _i in range(300):
		sim.step_tick()
	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_ms: float = elapsed_ms / 300.0
	print("  300 ticks completed in %.1f ms (avg %.3f ms/tick)" % [elapsed_ms, avg_ms])
	_assert(avg_ms < 50.0, "Average tick < 50 ms (got %.3f ms)" % avg_ms)
	_assert(sim.duree_partie == 300, "DureePartie counts game ticks (got %d)" % sim.duree_partie)
	for c in sim.characters:
		_assert(not is_nan(c.x) and not is_nan(c.y) and not is_nan(c.hp), "No NaN on char %s" % c.name)

	# ---- ModCommandes.Lire_Commandes
	var p: VendettaCharacter = sim.get_player()
	sim._commandes.clear()
	sim.ajouter_commande(GameSimulation.C_DEFINIR_IA_ORDRE, p.id, 7)
	sim.lire_commandes()
	_assert(p.ai_order == 7, "Queued command executed by Lire_Commandes")
	sim.ajouter_commande(GameSimulation.C_ALLER_MAISON, p.id, 99999, false)
	sim.ajouter_commande(GameSimulation.C_DEFINIR_IA_ORDRE, p.id, 3)
	sim.lire_commandes()
	_assert(p.ai_order == 7 and sim._commandes.is_empty(), "A failing command drops the rest of the queue")
	sim.cmd_perso_objet_maison_acheter(p.id, 0, 5, 3)
	_assert(sim._commandes.size() == 3, "ObjetMaisonAcheter queues one command per unit (got %d)" % sim._commandes.size())
	sim._commandes.clear()
	p.choose_ai = false
	var joueur: int = p.joueur
	p.joueur = 0
	sim.cmd_perso_definir_ia(p.id, true)
	_assert(sim._commandes.is_empty(), "Cmd_Perso_Definir_IA ignored when ChoisirIA is off (but for a hero, see _test_mode_auto)")
	p.joueur = joueur
	sim.cmd_perso_trouver_perso_ennemi(p.id, false, true, false, false)
	_assert(sim._commandes.size() == 2 and int(sim._commandes[1]["c"]) == GameSimulation.C_TROUVER_PERSO_ENNEMI2, "Two-part command queued as two entries")
	sim._commandes.clear()

	# ---- combat through the command queue
	var enemy: VendettaCharacter = null
	for c in sim.characters:
		if c.team_id != p.team_id and c.alive and not c.is_projectile:
			enemy = c
			break
	_assert(enemy != null, "An enemy exists")
	if enemy != null and p.alive:
		p.in_own_castle = false
		p.in_own_house = false
		p.in_other_castle = false
		p.in_other_house = false
		enemy.in_own_castle = false
		enemy.in_own_house = false
		enemy.in_other_castle = false
		enemy.in_other_house = false
		enemy.x = p.x + p.width
		enemy.y = p.y
		enemy.arreter()
		enemy.is_ai = false
		var hp_avant: float = enemy.hp
		sim.cmd_perso_attaquer_perso(p.id, enemy.id)
		var touche: bool = false
		for _t in range(300):
			sim.step_tick()
			if enemy.hp < hp_avant or not enemy.alive:
				touche = true
				break
		_assert(touche, "Attaquer_Perso through the queue damages the target")

	# ---- Actions_Automatiques: auto recovery queues Recuperer_Carac
	if p.alive:
		p.auto_restore[0] = true
		p.auto_restore_thresholds[0] = 1.0
		p.hp = p.get_max_vie() * 0.5
		sim._commandes.clear()
		sim.actions_automatiques(0)
		var trouve: bool = false
		for cmd in sim._commandes:
			if int(cmd["c"]) == GameSimulation.C_RECUPERER_CARAC and int(cmd["i"]) == p.id:
				trouve = true
		_assert(trouve, "Auto recovery queues RecupererCarac below the threshold")
		p.auto_restore[0] = false
		sim._commandes.clear()

	# ---- Tresor_Generer only in confrontation
	sim.treasures.clear()
	sim.confrontation = false
	for _t in range(20):
		sim.actions_tresors()
	_assert(sim.treasures.is_empty(), "No random treasures outside confrontation")
	sim.confrontation = true
	sim.actions_tresors()
	_assert(sim.treasures.size() == 1, "Tresor_Generer always creates one when the map has none")
	sim.confrontation = false

	# ---- VictoireStandard
	var fins: Array = []
	sim.game_ended.connect(func(v: bool) -> void: fins.append(v))
	for j in range(sim.fiefs.size()):
		if sim.fiefs[j].team_id != p.team_id:
			sim.castles[j].set_vie(0.0)
			sim.fiefs[j].dead_count = sim.fiefs[j].citizen_count
	sim.step_tick()
	_assert(sim.victory, "Victory when every other-team fief has no castle and all citizens dead")
	_assert(fins.size() == 1 and fins[0] == true, "game_ended(true) emitted once")
	sim.step_tick()
	_assert(fins.size() == 1, "game_ended not re-emitted on the next tick")

	# ---- NouvelleBataille layout (rows of 20 starting at 640/1640)
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 30},
		{"people_idx": 0, "team_id": 2, "citizens": 25},
	]
	var sb := GameSimulation.new()
	sb.setup_battlefield(GameConfig)
	_assert(sb.characters.size() == 55, "Battle creates both armies (got %d)" % sb.characters.size())
	var c1: VendettaCharacter = sb.characters[1]
	_assert(int(c1.x) == 640 and int(c1.y) == 640 + c1.height, "Soldier 2 of army 1 in column 0 row 1 (%d,%d)" % [int(c1.x), int(c1.y)])
	var c30: VendettaCharacter = sb.characters[30]
	_assert(int(c30.x) == c30.width + 1640 and int(c30.y) == 640 + 10 * c30.height, "Army 2 continues the row/column counters (%d,%d)" % [int(c30.x), int(c30.y)])
	_assert(sb.characters[15].x == 640.0 and sb.characters[15].y == 640.0, "Hero swapped with the middle soldier")
	for _t in range(30):
		sb.step_tick()


func _test_save_roundtrip() -> void:
	print("[5/6] Testing hero files (ModSavPerso) & world save round-trip...")
	SaveManager.delete_character("TestHeroVerify")
	var hero := VendettaCharacter.new()
	hero.init(0)
	hero.changer_race_personnage(2)
	hero.name = "TestHeroVerify"
	hero.female = true
	hero.xp_hp = 123.0
	hero.gold = 777.0
	_assert(SaveManager.save_character(hero.to_persistent_dict()), "Saved hero file")
	var objs_r: Array = GameDB.races[2].get("objects", [])
	var k_tr: int = 0
	for k in range(objs_r.size()):
		if not bool(GameDB.objects[int(objs_r[k])].get("auto_use", false)):
			k_tr = k
			break
	var flags: Array = []
	for k in range(k_tr + 1):
		flags.append(1 if k == k_tr else 0)
	_assert(SaveManager.save_character({"equipe": 1, "tresors": flags}, "TestHeroVerify"), "Saved Equipe + Tresor flags")
	_assert(SaveManager.save_character(hero.to_persistent_dict()), "Re-saved hero file")
	var d: Dictionary = SaveManager.load_character("TestHeroVerify")
	_assert(int(d.get("race_idx", -1)) == 2 and is_equal_approx(float(d.get("xp_hp", 0.0)), 123.0), "Hero file keeps race and experience")
	_assert(int(d.get("equipe", -1)) == 1 and (d.get("tresors", []) as Array).size() == k_tr + 1, "Key writes keep Equipe and Tresor flags")
	_assert(not d.has("gold") and not d.has("inventory"), "Hero file stores neither gold nor inventory")

	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 80
	GameConfig.world_height = 60
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 4},
		{"people_idx": 0, "team_id": 2, "citizens": 4},
	]
	GameConfig.set_selected_characters(["TestHeroVerify"])
	GameConfig.selected_character_name = "TestHeroVerify"
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var h: VendettaCharacter = sim.get_player()
	_assert(h.name == "TestHeroVerify", "Hero became NoPerso")
	_assert(h.team_id == 2 and h.joueur == GameSimulation.PLAYER_ID, "Hero took the first slot of team Equipe+1")
	_assert(h.fief_id == 1, "NumeroFief = Val(Equipe)")
	_assert(is_equal_approx(h.xp_hp, 123.0), "Hero experience loaded")
	if not objs_r.is_empty():
		_assert(h.objet_nombre_type(int(objs_r[k_tr])) >= 1, "Tresor<i> flag gives the matching race object")
	GameConfig.set_selected_characters([])
	GameConfig.selected_character_name = ""
	SaveManager.delete_character("TestHeroVerify")

	for _i in range(20):
		sim.step_tick()
	var wdict: Dictionary = sim.to_save_dict()
	_assert(SaveManager.save_world("TestWorldVerify", wdict), "Saved full world")
	var wloaded: Dictionary = SaveManager.load_world("TestWorldVerify")
	var sim2 := GameSimulation.new()
	_assert(sim2.from_save_dict(wloaded), "Reloaded full world")
	_assert(sim2.fiefs.size() == sim.fiefs.size() and sim2.characters.size() == sim.characters.size(), "Reloaded world preserves fiefs & characters")
	for _i in range(5):
		sim2.step_tick()
	SaveManager.delete_world("TestWorldVerify")

	# Appearance: a world keeps the hero's Fixée choice; once loaded, the look
	# chosen in the menu since (the hero's file) wins
	var pa: VendettaCharacter = sim.characters[sim.no_perso]
	var sauve_app: Array = [pa.name, pa.choose_appearance, pa.race_sprite_file, pa.appearance_files.duplicate()]
	pa.name = "TestApparenceVerify"
	pa.choose_appearance = true
	pa.race_sprite_file = "ancien.png"
	var sim3 := GameSimulation.new()
	sim3.from_save_dict(sim.to_save_dict())
	var pa3: VendettaCharacter = sim3.characters[sim3.no_perso]
	_assert(pa3.choose_appearance and pa3.race_sprite_file == "ancien.png", "A world save keeps the hero's Fixée choice")
	var heros_app: Dictionary = pa.to_persistent_dict()
	heros_app["choose_appearance"] = false
	heros_app["race_sprite_file"] = "nouveau.png"
	heros_app["appearance_files"] = ["nouveau-corps.png"]
	SaveManager.save_character(heros_app, "TestApparenceVerify")
	var sim4 := GameSimulation.new()
	sim4.from_save_dict(sim.to_save_dict())
	var pa4: VendettaCharacter = sim4.characters[sim4.no_perso]
	_assert(not pa4.choose_appearance and pa4.race_sprite_file == "nouveau.png" and Array(pa4.appearance_files) == ["nouveau-corps.png"], "A loaded world shows the look chosen in the menu since")
	# a game never writes the look: there a werewolf is a wolf for a while
	var loup: Dictionary = heros_app.duplicate(true)
	loup.merge({"choose_appearance": true, "race_sprite_file": "loup.png", "appearance_files": ["x.png"], "xp_hp": 4321.0}, true)
	SaveManager.save_character_progress(loup)
	var fiche_l: Dictionary = SaveManager.load_character("TestApparenceVerify")
	_assert(not bool(fiche_l["choose_appearance"]) and str(fiche_l["race_sprite_file"]) == "nouveau.png" and Array(fiche_l["appearance_files"]) == ["nouveau-corps.png"] and float(fiche_l["xp_hp"]) == 4321.0, "A game saves the progress of a hero, not a look")
	var lyc: int = range(GameDB.objects.size()).filter(func(o: int) -> bool: return bool(VB.of(o, "morph_appearance", false)))[0]
	var porte_l: int = pa4.equipped[0]
	pa4.equipped[0] = lyc
	pa4.choose_appearance = true
	pa4.appliquer_apparence_sauvegarde(fiche_l)
	_assert(pa4.choose_appearance, "A wolf is still a wolf once the world is loaded")
	pa4.equipped[0] = porte_l
	SaveManager.delete_character("TestApparenceVerify")
	pa.name = sauve_app[0]
	pa.choose_appearance = sauve_app[1]
	pa.race_sprite_file = sauve_app[2]
	pa.appearance_files.assign(sauve_app[3])

	_assert(SaveManager.settings.has("window_width") and SaveManager.settings.has("window_height") and SaveManager.settings.has("max_fps") and SaveManager.settings.has("vsync") and SaveManager.settings.has("fullscreen"), "SaveManager has display & refresh rate settings")
	var prev_fps: int = int(SaveManager.settings["max_fps"])
	SaveManager.settings["max_fps"] = 144
	SaveManager.apply_display_settings()
	_assert(Engine.max_fps == 144, "apply_display_settings updates Engine.max_fps to 144")
	SaveManager.settings["max_fps"] = prev_fps
	SaveManager.apply_display_settings()


func _cmds(sim: GameSimulation, c: int) -> int:
	var n: int = 0
	for e in sim._commandes:
		if int(e["c"]) == c:
			n += 1
	return n


## Network play (scripts/net/replication.gd): a host simulation and a client
## replica in one process (VB.sim is set for each side, as each computer has
## only one simulation)
func _test_reseau() -> void:
	print("[5a] Network replication: host deltas, client replica, orders, events...")
	var vb_avant = VB.sim
	var hs := GameSimulation.new()
	hs.setup_custom_world(GameConfig)
	var hote := Replication.Hote.new(hs)
	var complet: Dictionary = bytes_to_var(var_to_bytes(hote.complet()))
	var cs := GameSimulation.new()
	var cl := Replication.Client.new(cs)
	var heros_client: int = 1 if hs.characters.size() > 1 else 0
	_assert(cl.initialiser(complet, heros_client), "A client builds its replica from the host's world")
	_assert(cs.mode_reseau == GameSimulation.RESEAU_CLIENT and cs.get_player().id == heros_client and cs.get_player().is_player, "The client plays its own hero in the host's world")
	# the client's orders go to the host
	var envoyes: Array = []
	cs.commande_reseau.connect(func(cmd: Dictionary) -> void: envoyes.append(cmd))
	var hc: VendettaCharacter = cs.get_player()
	cs.cmd_perso_deplacer(heros_client, hc.x + 120, hc.y)
	_assert(envoyes.size() == 1 and cs._commandes.is_empty(), "A client's order is sent, not queued locally")
	VB.sim = hs
	hs.ajouter_commandes_reseau(bytes_to_var(var_to_bytes(envoyes)))
	var depart_x: float = hs.characters[heros_client].x
	var ecarts: Array[String] = []
	for t in range(80):
		VB.sim = hs
		if t == 5:
			# events the client replays (effect, floating text)
			hs.ajouter_degat(100.0, 100.0, 42)
			hs.activer_effet(int(GameDB.global_effects.get("click", 0)), 50.0, 50.0, 24, 32)
		hs.step_tick()
		var d: Dictionary = bytes_to_var(var_to_bytes(hote.delta()))
		var effets_avant: int = cs.effects.size()
		cl.appliquer(d)
		if t == 5:
			# checked before the client's own step: a short effect can end in it
			_assert(cs.floating_texts.any(func(x: Dictionary) -> bool: return str(x["text"]) == "42"), "A floating damage number reaches the client")
			_assert(cs.effects.size() > effets_avant, "An effect started on the host plays on the client")
		cs.step_visuel()
	_assert(absf(hs.characters[heros_client].x - depart_x) > 1.0, "The host runs the client's order (the hero moved)")
	for nom in Replication.LISTES:
		var a: Array = hs.get(nom)
		var b: Array = cs.get(nom)
		if a.size() != b.size():
			ecarts.append("%s: %d / %d" % [nom, a.size(), b.size()])
			continue
		for i in range(a.size()):
			var da: Dictionary = a[i].to_dict()
			var db: Dictionary = b[i].to_dict()
			for k in da:
				if k != "is_player" and str(da[k]) != str(db.get(k)):
					ecarts.append("%s[%d].%s" % [nom, i, k])
	_assert(ecarts.is_empty(), "After 80 ticks the replica matches the host (%s)" % ", ".join(ecarts.slice(0, 8)))
	_assert(cs.characters[heros_client].x == hs.characters[heros_client].x, "The client sees its hero where the host has it")
	# what the interface of a client may not write by itself
	var echange := func() -> void:
		VB.sim = hs
		hs.ajouter_commandes_reseau(bytes_to_var(var_to_bytes(envoyes)))
		envoyes.clear()
		hs.step_tick()
		cl.appliquer(bytes_to_var(var_to_bytes(hote.delta())))
	envoyes.clear()
	var ij := InterfaceJoueur.new()
	ij.sim = cs
	ij.actionner_boutons_infos(InterfaceJoueur.BOUTON_INFO_PAUSE)
	_assert(not cs.paused and envoyes.is_empty(), "The pause belongs to the host")
	var or_avant: float = cs.get_player().gold
	var heure_avant: int = cs.heures
	for triche in ["_test", "_heure=3"]:
		ij.dialogue_texte1 = triche
		ij.dialogue_texte2 = ""
		ij.dialogue_valider()
	_assert(cs.get_player().gold == or_avant and cs.heures == heure_avant, "A client writes nothing into the world by itself")
	cs.cmd_perso_service_auto(heros_client, true)
	echange.call()
	_assert(hs.characters[heros_client].auto_service and cs.get_player().auto_service, "The automatic service is an order")
	# the settings of a friend's hero, what they hold and what they say
	var h_ami: VendettaCharacter = hs.characters[heros_client]
	ij._raccourci(cs.get_player(), 4, 7)
	ij.bouton_barre_statut(1, false, true)
	ij.molette_barre_statut(2, -4)
	h_ami.selected_gold = 3.0
	h_ami.selected_resources = {1: 2.0}
	h_ami.speech_text = "Bonjour"
	h_ami.speech_time = Time.get_ticks_msec() / 1000.0
	var auto1: bool = not h_ami.auto_restore[1]
	echange.call()
	h_ami.base_step += 1   # one of the keys which rebuild the whole character
	echange.call()
	h_ami.base_step -= 1
	echange.call()
	_assert(int(h_ami.obj_hotkeys.get(4, 0)) == 7 and int(cs.get_player().obj_hotkeys.get(4, 0)) == 7, "A friend's hotkeys last")
	_assert(h_ami.auto_restore[1] == auto1 and cs.get_player().auto_restore[1] == auto1 and h_ami.auto_restore[2]
		and is_equal_approx(h_ami.auto_restore_thresholds[2], cs.get_player().auto_restore_thresholds[2]), "...and their automatic recovery")
	_assert(cs.get_player().selected_gold == 3.0 and cs.get_player().selected_resources == {1: 2.0}, "A friend sees what their cursor holds")
	_assert(cs.get_player().speech_text == "Bonjour", "...and reads what is said")
	h_ami.selected_gold = 0.0
	h_ami.selected_resources.clear()
	h_ami.speech_text = ""
	# the chat: written by a friend, read by all in the console and over their head
	var lus_hote: Array[String] = []
	var lus_ami: Array[String] = []
	hs.log_message.connect(func(t: String) -> void: lus_hote.append(t))
	cs.log_message.connect(func(t: String) -> void: lus_ami.append(t))
	if not hs.heros_distants.has(h_ami.name):
		hs.heros_distants.append(h_ami.name)   # as SessionReseau does
	ij.dialogue_texte1 = " Salut #1 !\n"
	ij.dialogue_valider()
	echange.call()
	var attendu: String = BullesParole.CHAT + h_ami.name + BullesParole.CHAT + "Salut #1 !"
	_assert(lus_hote.has(attendu) and lus_ami.has(attendu), "A friend's words reach every console (%s / %s)" % [str(lus_hote), str(lus_ami)])
	_assert(h_ami.speech_text == BullesParole.CHAT + "Salut #1 !" and cs.get_player().speech_text == h_ami.speech_text, "...and show over their character")
	h_ami.set_commentaires("")
	h_ami.set_commentaires("Fini !")
	_assert(h_ami.speech_text == BullesParole.CHAT + "Salut #1 !", "A remark does not cover them")
	hs.paused = true
	hs.get_player().alive = false
	hs.cmd_perso_envoyer_commentaire(hs.no_perso, "mort et en pause")
	_assert(hs.lire_paroles() and not hs.lire_paroles() and lus_hote.back().ends_with("mort et en pause"), "One can talk while dead, and during the pause")
	hs.get_player().alive = true
	hs.paused = false
	var pnj: Array = hs.characters.filter(func(c: VendettaCharacter) -> bool: return c.joueur == 0 and c.id != hs.no_perso and c.id != heros_client and c.name != h_ami.name)
	var nb_lus: int = lus_hote.size()
	hs.parler(pnj[0], "faux")
	_assert(lus_hote.size() == nb_lus, "Only players write in it")
	h_ami.speech_text = ""
	# the fast comparison knows every key of a save, with its value
	for paire in [[hs.characters[0], [["_CLES_VIVES", "_valeurs_vives"], ["_CLES_STABLES", "_valeurs_stables"], ["_CLES_LISTES", "_valeurs_listes"]]],
			[hs.houses[0], [["_CLES_RESEAU", "_valeurs_reseau"]]]]:
		var vus: Dictionary = {}
		for groupe in paire[1]:
			var cles: Array = paire[0].get_script().get_script_constant_map()[groupe[0]]
			var valeurs: Array = paire[0].call(groupe[1])
			_assert(cles.size() == valeurs.size(), "%s: a value for each key" % groupe[0])
			for i in range(mini(cles.size(), valeurs.size())):
				vus[cles[i]] = true
				_assert(str(valeurs[i]) == str(paire[0].get(cles[i])), "%s is read at its place" % cles[i])
		for cle in paire[0].to_dict():
			_assert(vus.has(cle), "The network looks at %s" % cle)
	hs.temp_en_cours = 3
	echange.call()
	_assert(cs.temp_en_cours == 3, "The client has the host's part of the day")
	# a purchase is heard by who makes it
	var entendus: Array = []
	cs.sfx_requested.connect(func(_f: String) -> void: entendus.append("client"))
	hs.sfx_requested.connect(func(_f: String) -> void: entendus.append("host"))
	hs.son_pour(hs.characters[heros_client], "055-Right01.wav")
	echange.call()
	_assert(entendus == ["client"], "The friend alone hears their purchase (%s)" % str(entendus))
	hs.son_pour(hs.characters[hs.no_perso], "055-Right01.wav")
	echange.call()
	_assert(entendus == ["client", "host"], "...the host alone theirs (%s)" % str(entendus))
	# a friend who comes back: their hero is played, not in "mode auto"
	hs.heros_distants.append(hs.characters[heros_client].name)
	hs.characters[heros_client].is_ai = false
	VB.sim = hs
	var retour := Replication.Client.new(GameSimulation.new())
	retour.initialiser(bytes_to_var(var_to_bytes(hote.complet())), heros_client)
	_assert(not retour.sim.get_player().is_ai, "A friend joining plays their hero at once")
	VB.sim = vb_avant


## Monster lairs (not in VB): placement, victory, guards, growth, fall, saves, network
## Kingdoms (allies and enemies alike) send expeditions against the lairs
func _test_raids() -> void:
	print("[5a3] Raids on the lairs...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.resource_count = 40
	GameConfig.repaires = 2
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 20, "name": "A"},
		{"people_idx": 0, "team_id": 1, "citizens": 20, "name": "Ally"},
		{"people_idx": 0, "team_id": 2, "citizens": 20, "name": "Enemy"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	# no deposit, no fish in the guards' sight
	var exposees: Callable = func() -> int: return sim.resources.filter(func(r: ResourceNode) -> bool: return Repaires.distance_repaire(sim, r.x, r.y) < Repaires.DISTANCE_RESSOURCES).size()
	_assert(exposees.call() == 0, "Deposits keep away from the lairs (%d too close)" % exposees.call())
	for k in [1, 2]:
		var f: Fief = sim.fiefs[k]
		_assert(not Raids.envisager(sim, f, 0.001), "%s stays home when it feels too weak" % f.name)
		_assert(Raids.envisager(sim, f, 1000.0), "%s raids a lair when it feels strong" % f.name)
		_assert(f.raid_membres.size() == Raids.MEMBRES_MIN, "Overconfident, %s sends very few people (%d)" % [f.name, f.raid_membres.size()])
		_assert(f.raid_membres.all(func(i: int) -> bool: return sim.characters[i].joueur == 0 and sim.characters[i].fief_id == f.id), "Only its own AI people go")
	_assert(sim.fiefs[1].raid_cible != sim.fiefs[2].raid_cible, "Two kingdoms do not raid the same lair")
	var f1: Fief = sim.fiefs[1]
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false), "A world with a raid loads")
	_assert(copie.fiefs[1].raid_cible == f1.raid_cible and copie.fiefs[1].raid_membres == f1.raid_membres and copie.fiefs[1].raid_fin == f1.raid_fin, "A save keeps the raid")
	VB.sim = sim
	# they walk to the meeting point, then attack
	var p: VendettaCharacter = sim.characters[f1.raid_membres[0]]
	Raids.ia_membre(sim, p)
	_assert(p.action == 1 and Vector2(p.dir_x, p.dir_y).distance_to(Vector2(f1.raid_x, f1.raid_y)) < 100.0, "A member walks to the meeting point")
	f1.raid_fin = 0
	Raids._suivre(sim, f1)
	_assert(f1.raid_phase == Raids.ASSAUT, "After the wait, the assault")
	p.arreter()
	Raids.ia_membre(sim, p)
	_assert(p.action == 300 and sim.characters[p.target_char_id].fief_id == f1.raid_cible, "A member attacks the people of the lair")
	# most of them die: the others give up
	for i in f1.raid_membres.slice(1):
		sim.characters[i].set_vivant(false)
	Raids._suivre(sim, f1)
	_assert(f1.raid_cible < 0 and f1.raid_membres.is_empty(), "A raid with too many dead is given up")
	# a won raid takes the epic object
	var f2: Fief = sim.fiefs[2]
	var cible: Fief = sim.fiefs[f2.raid_cible]
	sim.characters[cible.repaire_chef].set_vivant(false)
	Repaires.actualiser(sim)
	Raids._suivre(sim, f2)
	_assert(f2.raid_phase == Raids.BUTIN, "The lair fallen, they go for the hoard")
	var b: int = Raids._butin(sim, cible)
	_assert(b >= 0, "There is a hoard to take")
	while b >= 0:
		sim.tresor_ramasser(b, sim.characters[f2.raid_membres[0]])
		b = Raids._butin(sim, cible)
	var porteur: VendettaCharacter = sim.characters[f2.raid_membres[0]]
	_assert(porteur.equipped.any(Epiques.est) or porteur.inventory.any(func(s: Dictionary) -> bool: return Epiques.est(int(s["obj_idx"]))), "The raider carries the epic object")
	# a lair that comes back drives the deposits away
	var lieu: VendettaBuilding = sim.castles[f1.id + 2]
	_assert(sim.fiefs[f1.id + 2].repaire, "The fief after the kingdoms is a lair")
	for q in range(3):
		sim.resources[q].x = int(Repaires._centre(lieu).x) + 100 + 60 * q
		sim.resources[q].y = int(Repaires._centre(lieu).y) + 100
	lieu.set_vie(float(lieu.max_hp))
	var nombre: int = sim.resources.size()
	var avant_deplacement: int = exposees.call()
	porteur.target_resource_id = 0
	porteur.action = VendettaCharacter.ACTION_GO_GATHER
	sim.ecarter_ressources()
	_assert(avant_deplacement >= 3 and exposees.call() == 0 and sim.resources.size() == nombre, "Deposits near a new lair go elsewhere (%d, then %d)" % [avant_deplacement, exposees.call()])
	_assert(porteur.action != VendettaCharacter.ACTION_GO_GATHER, "Who was going there stops")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## World events (not in VB): rare, one at a time, announced, over in the end
## Islands, the kraken
func _test_mer() -> void:
	print("[5a6] On the water...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "world_preset_idx"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.resource_count = 40
	GameConfig.repaires = 2
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim: GameSimulation = null
	var avec_tresor: Array = []
	var avec_repaire: Array = []
	for graine in range(12):   # a world with both kinds of islands
		seed(graine)
		GameConfig.world_preset_idx = 1 + graine % 4
		sim = GameSimulation.new()
		sim.setup_custom_world(GameConfig)
		avec_tresor = sim.world.iles.filter(func(i: Dictionary) -> bool: return Lieux.est_ile(i) and not i["repaire"])
		avec_repaire = sim.world.iles.filter(func(i: Dictionary) -> bool: return i["repaire"])
		if not avec_tresor.is_empty() and not avec_repaire.is_empty() and sim.fiefs.any(func(f: Fief) -> bool: return f.repaire and Iles.sur(sim.world, Repaires._centre(sim.castles[f.id]))):
			break
	VB.sim = sim
	var W: WorldMap = sim.world
	var B: Barques = W.barques()
	_assert(not avec_tresor.is_empty() and not avec_repaire.is_empty(), "Islands of both kinds")
	for ile: Dictionary in W.iles.filter(Lieux.est_ile):
		var c: Vector2 = Iles.centre(W, ile)
		var seche: bool = B.lac_en(c) == 0
		for k in range(32):
			seche = seche and B.lac_en(c + Vector2.from_angle(TAU * k / 32.0) * (ile["r"] + 2) * W.tile_w) > 0
		_assert(seche, "Water all around the island")
		if not ile["repaire"]:
			_assert(Iles._tresor(sim, c), "A treasure on the island")
	_assert(not sim.resources.any(func(r: ResourceNode) -> bool: return Iles.sur(W, Vector2(r.x + 16, r.y + 16))), "No deposits on the islands")
	var insulaire: Fief = null
	for f in sim.fiefs:
		if f.repaire and Iles.sur(W, Repaires._centre(sim.castles[f.id])):
			insulaire = f
	_assert(insulaire != null, "A lair on its island")
	if insulaire != null:
		_assert(Raids._repaire_proche(sim, sim.fiefs[0]) != insulaire, "The kingdoms do not raid it")
		var noyes: int = Repaires._membres(sim, insulaire).filter(func(p: VendettaCharacter) -> bool: return B.lac_en(Vector2(p.x + p.width * 0.5, p.y + p.height - 3.0)) > 0).size()
		_assert(noyes <= 1, "Its guards stand on the land (%d in the water)" % noyes)

	# the network and the saves
	var hote := Replication.Hote.new(sim)
	var client := Replication.Client.new(GameSimulation.new())
	client.initialiser(bytes_to_var(var_to_bytes(hote.complet())), 0)
	VB.sim = sim
	_assert(client.sim.world.iles == W.iles and client.sim.treasures[0].ile, "The clients have the islands")
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false) and copie.world.iles == W.iles and copie.evenement == sim.evenement, "So have the saves")
	VB.sim = sim

	# the guards of the treasures
	Iles.actualiser(sim)
	var postes: Array = sim.fiefs.filter(func(f: Fief) -> bool: return f.ile >= 0)
	_assert(postes.size() == W.iles.filter(func(i: Dictionary) -> bool: return not i["repaire"]).size() and postes.all(func(f: Fief) -> bool: return Repaires._membres(sim, f).size() >= 2), "Every treasure is guarded")
	Iles.actualiser(sim)
	_assert(sim.fiefs.filter(func(f: Fief) -> bool: return f.ile >= 0).size() == postes.size() and sim.castles.size() == sim.fiefs.size() and sim.houses.size() == sim.characters.size(), "Once, and the lists stay aligned")
	var poste: Fief = postes.filter(func(f: Fief) -> bool: return Lieux.est_ile(W.iles[f.ile]))[0]
	var gardes: Array = Repaires._membres(sim, poste)
	_assert(gardes.all(func(p: VendettaCharacter) -> bool: return p.alive and p.is_visible() and Iles.debarque(sim, poste, p)), "They stand on their island")
	_assert(Repaires.ignore(sim, sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p.is_ai)[0], poste.id), "The villagers do not go for them")
	var copie_g := GameSimulation.new()
	_assert(copie_g.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false) and copie_g.fiefs[poste.id].ile == poste.ile, "A save keeps them")
	VB.sim = sim
	var curieux: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var milieu: Vector2 = Iles.centre(W, W.iles[poste.ile])
	curieux.set_visible(true)
	curieux.in_own_castle = false
	curieux.x = milieu.x + (int(W.iles[poste.ile]["r"]) + 3) * W.tile_w
	curieux.y = milieu.y - curieux.height
	gardes[0].arreter()
	Repaires.ia_garde(sim, gardes[0])
	_assert(gardes[0].action != 300, "Who swims past is left alone")
	var passant: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p.is_ai and p.choose_ai and p.joueur == 0)[0]
	var chez_lui := Vector2(passant.x, passant.y)
	passant.x = milieu.x
	passant.y = milieu.y - passant.height
	Repaires.ia_garde(sim, gardes[0])
	_assert(gardes[0].action != 300, "So is a villager on their way to work")
	passant.x = chez_lui.x
	passant.y = chez_lui.y
	curieux.x = milieu.x
	curieux.y = milieu.y - curieux.height
	Repaires.ia_garde(sim, gardes[0])
	_assert(gardes[0].action == 300 and gardes[0].target_char_id == curieux.id, "Who lands is attacked")
	for f: Fief in postes:
		gardes = Repaires._membres(sim, f)
		for p in gardes:
			p.is_ai = false   # stopping would ask its AI what to do next
			p.arreter()
			p.set_vie(0.0)
	_assert(not Iles.gardee(sim, milieu), "They can be killed")
	Repaires.actualiser(sim)
	_assert(sim.fiefs[poste.id].repaire_vaincu and not sim.castles[poste.id].is_visible(), "No lair appears in their place")

	# a treasure taken comes back much later
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var c0: Vector2 = Iles.centre(W, avec_tresor[0])
	var numero: int = 0
	for i in range(sim.treasures.size()):
		if c0.distance_to(Vector2(sim.treasures[i].x, sim.treasures[i].y)) < 60.0:
			numero = i
	var or_avant: float = heros.get_argent()
	sim.tresor_ramasser(numero, heros)
	_assert(heros.get_argent() > or_avant and not Iles._tresor(sim, c0), "The hero takes it")
	Iles.actualiser(sim)
	var retour: int = int(sim.evenement["iles"])
	_assert(retour >= sim.duree_partie + 15 * 60 * sim.speed_hz, "Not back before long")
	sim.duree_partie = retour
	heros.x = c0.x
	heros.y = c0.y
	Iles.actualiser(sim)
	_assert(not Iles._tresor(sim, c0), "Not before the eyes of a player")
	heros.x = c0.x + (-900.0 if c0.x > 2000.0 else 900.0)
	Iles.actualiser(sim)
	_assert(Iles._tresor(sim, c0) and Iles.gardee(sim, c0), "Then it is back, and its guards")

	# the kraken
	_assert(EvenementsMonde.poids("kraken", false, 5.0) == 0.0, "No kraken at the start of a game")
	var debut_k: int = sim.duree_partie
	sim.evenement["prochain"] = 0
	sim.duree_partie = EvenementsMonde._ticks(sim, 5.0)
	_assert(not EvenementsMonde._kraken_attendu(sim), "...nor due")
	sim.duree_partie = maxi(debut_k, EvenementsMonde._ticks(sim, EvenementsMonde.KRAKEN_DEBUT))
	EvenementsMonde.actualiser(sim)
	_assert(EvenementsMonde.en_cours(sim) == "kraken" and int(sim.evenement["kraken"]) == sim.duree_partie, "Never seen yet: the next event is the kraken")
	_assert(not EvenementsMonde._kraken_attendu(sim), "Then it is not due again before long")
	var kraken: VendettaCharacter = sim.characters[EvenementsMonde._horde(sim).repaire_chef]
	var lac: int = B.lac_en(Mer._pied(kraken))
	_assert(Mer.est_kraken(sim, kraken) and lac > 0 and not kraken.get_volant() and kraken.bonus_move > 0, "It is in its lake")
	_assert(not range(B.au_large.size()).any(func(i: int) -> bool: return B.au_large[i] >= Mer.LARGE_KRAKEN and B.tailles[B.lacs[i]] > B.tailles[lac]), "The largest water with room for it (%d cells)" % B.tailles[lac])
	_assert(not EvenementsMonde.declencher(sim, "kraken") and sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.alive and Mer.est_kraken(sim, p)).size() == 1, "Never two at a time")
	var dehors: int = 0
	var de := Vector2(kraken.x, kraken.y)
	var chemin: float = 0.0
	for _i in range(1500):
		sim.duree_partie = int(sim.evenement["debut"]) + 1
		if _i % 10 == 0:
			EvenementsMonde.actualiser(sim)
		sim.deplacer_persos()
		chemin += de.distance_to(Vector2(kraken.x, kraken.y))
		de = Vector2(kraken.x, kraken.y)
		if B.lac_en(Mer._pied(kraken)) != lac:
			dehors += 1
	_assert(dehors == 0 and chemin > 300.0, "It swims about and never leaves the water (%d, %d px)" % [dehors, int(chemin)])
	# whoever swims near it is attacked
	var ou: Vector2 = Mer._pied(kraken)
	for k in range(64):
		var v: Vector2 = ou + Vector2.from_angle(TAU * k / 64.0) * 90.0
		var large := range(1, 10).all(func(e: int) -> bool: return B.large_en(ou.lerp(v, e / 9.0)) >= Mer.LARGE_ARRET)   # nearer the bank one is safe
		if large and B.lac_en(v) == lac and Mer._voie_libre(B, ou, v, lac):
			heros.set_visible(true)
			heros.x = v.x - heros.width * 0.5
			heros.y = v.y - heros.height + 3.0
			break
	heros.set_vie(heros.get_max_vie())
	heros.arreter()
	heros.bonus_flying = false   # what the treasure held may give wings
	Mer.suivre_kraken(sim, kraken)
	_assert(kraken.action == 300 and kraken.target_char_id == heros.id, "It attacks a swimmer")
	var vie: float = heros.hp + heros.defense
	for _i in range(200):
		sim.deplacer_persos()
	_assert(heros.hp + heros.defense < vie, "And hurts them")
	_assert(Repaires.ignore(sim, sim.characters[1], kraken.fief_id), "No villager swims to it")
	client.appliquer(bytes_to_var(var_to_bytes(hote.delta())))
	_assert(Mer.est_kraken(client.sim, client.sim.characters[kraken.id]), "The clients see it")
	VB.sim = sim
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false), "A world with a kraken loads")
	Mer.suivre_kraken(copie, copie.characters[kraken.id])
	_assert(copie.characters[kraken.id].get_portee_attaque() == Mer.PORTEE and copie.characters[kraken.id].get_max_vie() == kraken.get_max_vie(), "As strong as before")
	VB.sim = sim
	var n: int = sim.treasures.size()
	kraken.set_vivant(false)
	EvenementsMonde.actualiser(sim)
	_assert(EvenementsMonde.en_cours(sim) == "" and sim.treasures.size() == n + 1 and Epiques.dans(sim.treasures[n]) and W.constructible(sim.treasures[n].x, sim.treasures[n].y, 26, 26), "Dead, its hoard lies on the shore, with an epic object")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


func _test_evenements_monde() -> void:
	print("[5a5] World events...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var annonces: Array[String] = []
	sim.evenement_annonce.connect(func(a: Dictionary) -> void:
		annonces.append(str(a["cle"]))
		var t: Array[String] = EvenementsMonde.textes(a)
		_assert(t[0] != "" and t[1] != "" and not t[1].contains("%"), "The announcement %s has its words" % a["cle"]))
	var minute: int = 60 * sim.speed_hz
	# rare: a long time before the first one, and between two of them
	_assert(int(sim.evenement["prochain"]) >= 10 * minute, "Nothing in the first 10 minutes")
	EvenementsMonde.actualiser(sim)
	_assert(EvenementsMonde.en_cours(sim) == "" and annonces.is_empty(), "Quiet at the start")
	_assert(EvenementsMonde.poids("morts_vivants", false, 60.0) == 0.0 and EvenementsMonde.poids("morts_vivants", true, 60.0) > 0.0, "The undead come at night only")
	# the network replica follows everything below
	var hote := Replication.Hote.new(sim)
	var client := Replication.Client.new(GameSimulation.new())
	client.initialiser(bytes_to_var(var_to_bytes(hote.complet())), 0)
	VB.sim = sim

	# the undead, at night
	sim.heures = 22
	_assert(EvenementsMonde.declencher(sim, "morts_vivants"), "The undead attack")
	_assert(not EvenementsMonde.declencher(sim, "recolte"), "One event at a time")
	var horde: Fief = EvenementsMonde._horde(sim)
	var vivants: Array = EvenementsMonde._membres(sim, horde).filter(func(p: VendettaCharacter) -> bool: return p.alive)
	_assert(vivants.size() >= 3 and horde.people_idx == 3, "A band of undead (%d)" % vivants.size())
	_assert(not sim.castles[horde.id].is_visible() and sim.houses.size() == sim.characters.size() and sim.castles.size() == sim.fiefs.size(), "They have no castle, the lists stay aligned")
	var chef: VendettaCharacter = sim.characters[horde.repaire_chef]
	EvenementsMonde.ia(sim, chef)
	_assert(chef.action in [1, 300, 301], "They march on the village, or on who comes near (action %d)" % chef.action)
	var victime: VendettaCharacter = sim.characters[1]
	victime.set_visible(true)
	victime.x = chef.x + 30
	victime.y = chef.y
	EvenementsMonde.ia(sim, chef)
	_assert(chef.action == 300, "They attack who is near")
	_assert(not Repaires.ignore(sim, victime, horde.id), "The villagers defend themselves")
	client.appliquer(bytes_to_var(var_to_bytes(hote.delta())))
	_assert(EvenementsMonde.en_cours(client.sim) == "morts_vivants" and client.sim.characters.size() == sim.characters.size() and client.sim.fiefs[horde.id].horde, "The clients see the attack")
	VB.sim = sim
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false), "A world with an event loads")
	_assert(copie.evenement == sim.evenement and copie.fiefs[horde.id].horde, "A save keeps the event")
	VB.sim = sim
	var n_tresors: int = sim.treasures.size()
	for p in vivants:
		p.set_vivant(false)
	EvenementsMonde.actualiser(sim)
	_assert(annonces == ["morts_vivants", "morts_vivants_vaincu"] and sim.treasures.size() == n_tresors + 1, "Once defeated they leave some loot")
	_assert(int(sim.evenement["prochain"]) >= sim.duree_partie + 10 * minute, "Then at least 10 quiet minutes")

	# the dragon, for the richest
	sim.fiefs[1].gold = 1000000.0
	var n_persos: int = sim.characters.size()
	_assert(EvenementsMonde.declencher(sim, "dragon") and int(sim.evenement["fief"]) == 1, "The dragon attacks the richest village")
	_assert(sim.characters.size() == n_persos and chef.alive and horde.dead_count == 0 and EvenementsMonde._membres(sim, horde).filter(func(p: VendettaCharacter) -> bool: return p.alive).size() == 1, "It is alone, and uses the same characters again")
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false) and copie.characters[chef.id].get_max_vie() == chef.get_max_vie(), "A loaded dragon keeps its strength (%d)" % chef.get_max_vie())
	VB.sim = sim
	sim.duree_partie = int(sim.evenement["fin"])
	EvenementsMonde.actualiser(sim)
	_assert(EvenementsMonde.en_cours(sim) == "" and not chef.alive and annonces[-1] == "dragon_fin", "It flies away in the end")

	sim.evenement["precedent"] = ""
	_assert(EvenementsMonde.declencher(sim, "dragon"), "The dragon again")
	for p in sim.characters.filter(func(q: VendettaCharacter) -> bool: return q.fief_id == 1).slice(0, 4):
		p.set_vivant(false)
	EvenementsMonde.actualiser(sim)
	_assert(annonces[-1] == "dragon_pille", "The attackers leave once half the village has fallen")

	# the merchant
	_assert(EvenementsMonde.declencher(sim, "marchand"), "A merchant comes")
	var ici: int = int(sim.evenement["fief"])
	_assert(sim.characters[sim.nopersos[0]].fief_id == ici and chef.alive and not chef.is_attackable(), "He comes to the player's castle, nobody can hurt him")
	_assert(sim.world.constructible(int(chef.x), int(chef.y), 8, 8), "He stands on dry ground")
	var p1: VendettaCharacter = sim.characters[sim.nopersos[0]]
	p1.set_ressource(2, 10.0)
	var or_avant: float = p1.get_argent()
	sim.fiefs[ici].vendre(2, 10.0, p1)
	_assert(is_equal_approx(p1.get_argent() - or_avant, 10.0 * float(VB.res(2)["sell_price"]) * EvenementsMonde.MARCHAND_VENTE), "The castle pays more")
	p1.set_argent(1000.0)
	sim.fiefs[ici].acheter(2, 10.0, p1)
	var paye: float = 1000.0 - p1.get_argent()
	_assert(paye > 0.0 and paye < 10.0 * float(VB.res(2)["sell_price"]) * 2.0, "The castle asks less")
	_assert(paye > 10.0 * float(VB.res(2)["sell_price"]) * EvenementsMonde.MARCHAND_VENTE, "Buying to sell again makes no money")
	sim.duree_partie = int(sim.evenement["fin"])
	EvenementsMonde.actualiser(sim)
	_assert(EvenementsMonde.coef_vente(sim, ici) == 1.0 and not chef.alive, "He leaves, the prices too")

	# a world saved during a gold rush (an event removed since) loses its deposits
	var n_res: int = sim.resources.size()
	var ancien: Dictionary = JSON.parse_string(JSON.stringify(sim.to_save_dict()))
	for k in range(5):
		ancien["resources"].append(ancien["resources"][0].duplicate(true))
	ancien["evenement"].merge({"type": "or", "noeuds": 5, "x": 100, "y": 100}, true)
	ancien["characters"][victime.id]["target_resource_id"] = n_res + 1
	ancien["characters"][victime.id]["action"] = VendettaCharacter.ACTION_GATHER
	_assert(copie.from_save_dict(ancien, false), "A world saved during a gold rush loads")
	var mineur: VendettaCharacter = copie.characters[victime.id]
	_assert(copie.resources.size() == n_res and EvenementsMonde.en_cours(copie) == "" and int(copie.evenement["prochain"]) > copie.duree_partie, "Its deposits and its event are gone")
	_assert(mineur.target_resource_id < n_res and mineur.action != VendettaCharacter.ACTION_GATHER, "Its miners stop")
	VB.sim = sim

	# the harvest
	_assert(EvenementsMonde.declencher(sim, "recolte"), "A good harvest")
	_assert(EvenementsMonde.coef_recolte(sim, 1) == 2.0 and EvenementsMonde.coef_recolte(sim, 2) == 1.0, "Crops yield more, wood does not")
	sim.duree_partie = int(sim.evenement["fin"])
	EvenementsMonde.actualiser(sim)
	for _i in range(200):
		_assert(EvenementsMonde._tirer(sim) != "recolte", "Never the same event twice in a row")

	# the hidden fief is no kingdom
	sim.victoire = [false]
	for p in sim.characters:
		if p.fief_id == 1 and p.alive:
			p.set_vivant(false)
	sim.castles[1].set_vie(0.0)
	sim._victoire_defaite(0)
	_assert(sim.victoire[0], "The events do not prevent the victory")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## The night: stronger undead, shorter sight, villagers at home or in the tavern
## A custom world of two villages, as in _test_faune. Returns [sim, what to restore]
func _monde_essai() -> Array:
	var avant: Dictionary = {"_sim": VB.sim}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "world_preset_idx"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 192
	GameConfig.world_height = 192
	GameConfig.resource_count = 40
	GameConfig.repaires = 1
	GameConfig.world_preset_idx = 1
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 14, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 6, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	Faune.actualiser(sim)
	Caravanes.preparer(sim)
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	heros.is_ai = false
	heros.set_visible(true)
	return [sim, avant]


func _fin_monde_essai(avant: Dictionary) -> void:
	VB.sim = avant["_sim"]
	avant.erase("_sim")
	for k in avant:
		GameConfig.set(k, avant[k])


func _batir(sim: GameSimulation, p: VendettaCharacter, cle: String) -> VendettaBuilding:
	var h: VendettaBuilding = sim.houses[p.id]
	h.creer(300, 300, int(GameDB.building_id_map[cle]), p.id)
	h.built = true
	h.hp = h.max_hp
	return h


func _test_chasse() -> void:
	print("[5a13] Hunter's cabin and tame wolf...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var harde := func(espece: int) -> Array:
		return Repaires._membres(sim, sim.fiefs.filter(func(f: Fief) -> bool: return f.animaux == espece)[0])
	var type_cabane: int = int(GameDB.building_id_map[Chasse.CABANE])
	_assert(Chasse.est_cabane(type_cabane) and Chasse.possible(sim) and not Chasse.est_cabane(-1), "The cabin exists where animals live")
	_assert(sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == Chasse.IA_CHASSEUR and p.fief_id == 0).size() >= 1, "The big village has a hunter")
	_assert(sim.ai._bat_mp(type_cabane, heros.id) == -1, "It needs no cattle")
	var chasseurs := func(f: int) -> int:
		return sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == Chasse.IA_CHASSEUR and p.fief_id == f).size()
	_assert(chasseurs.call(1) >= 1, "The small village too")
	for p in sim.characters:   # a save from before the hunters
		if p.ai_file == Chasse.IA_CHASSEUR:
			p.ai_file = "Pecheur.ia" if p.id == sim.characters.size() - 1 else "Mineur.ia"
	var duree: int = sim.duree_partie
	sim.duree_partie = EvenementsMonde._ticks(sim, 1.0) + 10
	Chasse.actualiser(sim)
	_assert(chasseurs.call(0) == 0, "Not looked at on every tick")
	sim.duree_partie = EvenementsMonde._ticks(sim, 1.0)
	Chasse.actualiser(sim)
	Chasse.actualiser(sim)
	_assert(chasseurs.call(0) == 1 and chasseurs.call(1) == 1, "An older save gets one hunter per village, once")
	sim.duree_partie = duree

	# the villager
	var chasseur: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == Chasse.IA_CHASSEUR and p.fief_id == 0)[0]
	var cabane: VendettaBuilding = _batir(sim, chasseur, Chasse.CABANE)
	var cerfs: Array = harde.call(Faune.CERF)
	cabane.x = int(cerfs[0].x)
	cabane.y = int(cerfs[0].y)
	chasseur.set_visible(true)
	chasseur.arreter()
	_assert(Chasse.ia(sim, chasseur) and chasseur.action == 300 and Chasse.gibier(sim, sim.characters[chasseur.target_char_id]), "The hunter goes after an animal that flees")
	chasseur.x = cerfs[0].x + 100
	chasseur.y = cerfs[0].y
	chasseur.target_char_id = cerfs[0].id
	_assert(Faune._menace(sim, cerfs[0], Faune._pied(cerfs[0])) == null, "It does not hear them come")
	sim.combat.perso_tuer_perso(chasseur, cerfs[0])
	_assert(chasseur.get_ressource(Faune.VIANDE) == 5.0 and chasseur.get_ressource(Faune.CUIR) == 2.0, "A hunter gets more out of a deer (%s, %s)" % [chasseur.get_ressource(Faune.VIANDE), chasseur.get_ressource(Faune.CUIR)])
	for f in sim.fiefs:
		if f.animaux == Faune.CERF or f.animaux == Faune.LAPIN:
			f.dead_count = f.citizen_count - 1
	chasseur.arreter()
	_assert(Chasse._proie(sim, chasseur, cabane) == -1, "The last of a herd are spared")
	Chasse.deposer(chasseur, cabane)
	_assert(cabane.stock == 5.0 and cabane.stock_cuir == 2.0 and chasseur.get_ressource(Faune.CUIR) == 0.0, "Meat and leather in the shop")

	# the shop
	heros.gold = 1000.0
	heros.target_house_id = chasseur.id
	Chasse.prendre_cuir(sim, heros, cabane, 5.0)
	_assert(cabane.stock_cuir == 2.0, "Nothing is bought from outside")
	heros.in_other_house = true
	Chasse.prendre_cuir(sim, heros, cabane, 5.0)
	_assert(cabane.stock_cuir == 0.0 and heros.get_ressource(Faune.CUIR) == 2.0 and heros.gold < 1000.0 and is_equal_approx(cabane.gold, 1000.0 - heros.gold), "The hero buys the leather left")
	cabane.stock_cuir = 3.0
	var relu := VendettaBuilding.new()
	relu.from_dict(cabane.to_dict())
	_assert(relu.stock_cuir == 3.0, "The leather is saved")
	chasseur.set_ressource(Faune.VIANDE, 0.0)
	chasseur.in_own_house = true
	chasseur.action = 102
	chasseur.recolter_ressources(Faune.VIANDE, cabane)
	_assert(chasseur.get_ressource(Faune.VIANDE) > 0.0 and cabane.stock_cuir > 3.0, "The snares catch a little, without cattle")

	# the wolf
	var loups: Array = harde.call(Faune.LOUP)
	var loup: VendettaCharacter = loups[0]
	heros.set_visible(true)
	heros.set_ressource(Faune.VIANDE, 10.0)
	heros.x = loup.x
	heros.y = loup.y
	_assert(sim.type_curseur(int(loup.x + loup.width / 2.0), int(loup.y + loup.height / 2.0), true)[0] == 14 and sim.type_curseur(int(loup.x + loup.width / 2.0), int(loup.y + loup.height / 2.0), false)[0] == 9, "Ctrl+click holds out meat, a click attacks")
	Faune.apprivoiser(sim, heros, loup)
	_assert(loup.alive and heros.get_ressource(Faune.VIANDE) == 10.0, "A healthy wolf refuses, the meat is kept")
	loup.hp = loup.get_max_vie() * 0.4
	heros.aller_donner(loup.id)
	heros.deplacement2(loup, sim.houses[heros.id], sim.castles[0])
	var amis: Array = sim.characters.filter(func(q: VendettaCharacter) -> bool: return q.compagnon == Auberge.LOUP and q.alive)
	_assert(amis.size() == 1 and not loup.alive and heros.get_ressource(Faune.VIANDE) == 5.0 and heros.action == 0, "A wounded one follows, for 5 pieces of meat")
	if amis.size() == 1:
		var ami: VendettaCharacter = amis[0]
		_assert(ami.master_id == heros.id and ami.team_id == heros.team_id and ami.is_summon and not Faune.est(sim, ami) and heros.soldiers_count == 1, "It is a soldier of the hero")
		var autre: VendettaCharacter = loups[1]
		autre.hp = 1.0
		Faune.apprivoiser(sim, heros, autre)
		_assert(autre.alive, "Only one wolf")
		var copie := VendettaCharacter.new()
		copie.from_dict(ami.to_dict())
		_assert(copie.compagnon == Auberge.LOUP and copie.max_attack == ami.max_attack, "The wolf is saved")
		ami.set_vivant(false)
		_assert(Auberge.compagnons(sim, heros, Auberge.LOUP) == 0 and heros.soldiers_count == 0, "Dead, another can be tamed")
	_fin_monde_essai(essai[1])


func _test_auberge() -> void:
	print("[5a14] Inn and bounty board...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var type_auberge: int = int(GameDB.building_id_map[Auberge.AUBERGE])
	_assert(str(GameDB.resources[Auberge.REPAS]["name"]) != "" and int(GameDB.buildings[type_auberge]["crafted_resource"]) == Auberge.REPAS and Alliages.matieres(Auberge.REPAS).size() == 3, "The inn cooks meals out of three goods")
	_assert(sim.characters.any(func(p: VendettaCharacter) -> bool: return p.ai_file == Auberge.IA_AUBERGISTE and p.fief_id == 0), "The big village has an innkeeper")
	_assert(sim.fiefs.all(func(f: Fief) -> bool: return f.get_ressource(Auberge.REPAS) == 0.0), "No castle starts with meals")
	var hote: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == Auberge.IA_AUBERGISTE and p.fief_id == 0)[0]
	var auberge: VendettaBuilding = _batir(sim, hote, Auberge.AUBERGE)
	hote.in_own_house = true
	hote.action = 102
	for r in [Faune.VIANDE, 8, 10]:
		hote.set_ressource(r, 10.0)
	hote.recolter_ressources(Auberge.REPAS, auberge)
	_assert(auberge.stock > 0.0 and hote.get_ressource(Auberge.REPAS) == 0.0 and hote.get_ressource(8) < 10.0, "What the innkeeper cooks goes to the table")

	# meals
	auberge.stock = 2.0
	heros.gold = 5000.0
	heros.target_house_id = hote.id
	Auberge.manger(sim, heros, auberge)
	_assert(auberge.stock == 2.0, "Nobody eats from outside")
	heros.in_other_house = true
	Auberge.manger(sim, heros, auberge)
	_assert(auberge.stock == 1.0 and heros.gold < 5000.0 and heros.get_ressource(Auberge.REPAS) == 0.0 and Auberge.repas(sim, heros) > 200.0 and Peche.bien_nourri(sim, heros) > 200.0, "A meal: paid, eaten, and its bonus")
	_assert(Auberge.coef(sim, heros) == Auberge.FORCE_REPAS and Auberge.coef(sim, hote) == 1.0, "Stronger, the others are not")
	sim.duree_partie += int(Auberge.DUREE_REPAS * sim.speed_hz) + 1
	_assert(Auberge.coef(sim, heros) == 1.0, "...for a while")

	# mercenaries
	var or_avant: float = heros.gold
	Auberge.engager(sim, heros, auberge)
	var troupe: Array = sim.characters.filter(func(q: VendettaCharacter) -> bool: return q.compagnon == Auberge.MERCENAIRE and q.alive)
	_assert(troupe.size() == 1 and heros.gold < or_avant and heros.soldiers_count == 1, "A mercenary for gold")
	if troupe.size() == 1:
		var m: VendettaCharacter = troupe[0]
		_assert(m.master_id == heros.id and m.equipped.has(13) and m.is_visible() and m.get_max_attaque() > m.max_attack, "Armed, and follows the hero")
	Auberge.engager(sim, heros, auberge)
	Auberge.engager(sim, heros, auberge)
	_assert(Auberge.compagnons(sim, heros, Auberge.MERCENAIRE) == Auberge.MERCENAIRES_MAX, "Two at most")

	# bounties
	Primes.actualiser(sim)
	var f: Fief = sim.fiefs[heros.fief_id]
	_assert(f.primes.size() == 3 and f.primes.all(func(b: Dictionary) -> bool: return b["g"] != "" and int(b["or"]) > 0 and Primes.texte(b) != ""), "Three bounties on the board")
	_assert(f.primes[2]["g"] == Primes.LIVRER and sim.fiefs.filter(func(x: Fief) -> bool: return not x.primes.is_empty()).size() == 1, "One delivery, and only for the kingdoms of players")
	for l: Array in Primes.LIVRAISONS:
		_assert(Primes.COEF_LIVRAISON < float(GameDB.persos_cfg.get("buy_multiplier", 2.0)), "Buying at the castle to deliver there loses gold")
		break
	f.primes[1] = {"g": Primes.OURS, "c": Faune.OURS, "n": 1, "f": 0, "or": 260, "t": 0}
	var annonces: Array = []
	var ecoute := func(a: Dictionary) -> void: annonces.append(a)
	sim.evenement_annonce.connect(ecoute)
	var ours: Array = sim.fiefs.filter(func(x: Fief) -> bool: return x.animaux == Faune.OURS)
	_assert(not ours.is_empty(), "A bear somewhere")
	heros.in_other_house = false
	if not ours.is_empty():
		var b: VendettaCharacter = Repaires._membres(sim, ours[0])[0]
		Primes.tuer(sim, hote, b)
		_assert(f.primes[1]["f"] == 0, "A villager's hunt does not count")
		sim.combat.perso_tuer_perso(heros, b)
		_assert(f.primes[1]["f"] == 1 and annonces.size() == 1 and EvenementsMonde.textes(annonces[0])[1].contains(Primes.texte(f.primes[1])), "The bear is dead: announced")
	or_avant = heros.gold
	heros.in_own_castle = false
	Primes.encaisser(sim, heros, 1)
	_assert(heros.gold == or_avant, "Paid at the castle only")
	heros.in_own_castle = true
	Primes.encaisser(sim, heros, 1)
	_assert(heros.gold == or_avant + 260 and f.primes[1]["g"] == "", "The bounty is paid, once")
	var liv: Dictionary = f.primes[2]
	heros.set_ressource(liv["c"], 0.0)
	Primes.encaisser(sim, heros, 2)
	_assert(f.primes[2]["g"] == Primes.LIVRER, "Nothing to deliver, nothing paid")
	heros.set_ressource(liv["c"], liv["n"] + 1)
	Primes.encaisser(sim, heros, 2)
	_assert(heros.get_ressource(liv["c"]) == 1.0 and f.primes[2]["g"] == "", "The goods are handed over")
	sim.duree_partie += EvenementsMonde._ticks(sim, Primes.PAUSE) + 1
	Primes.actualiser(sim)
	_assert(f.primes.all(func(b: Dictionary) -> bool: return b["g"] != ""), "New ones after a pause")
	f.primes[1] = {"g": Primes.REPAIRE, "c": -1, "n": 1, "f": 0, "or": 500, "t": 0}
	Primes.repaire_tombe(sim, Vector2(heros.x + 5000.0, heros.y))
	_assert(f.primes[1]["f"] == 0, "A lair fallen far away does not count")
	Primes.repaire_tombe(sim, Vector2(heros.x + 100.0, heros.y))
	_assert(f.primes[1]["f"] == 1, "A lair the hero was at does")
	var relu := Fief.new()
	relu.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	_assert(relu.primes == f.primes, "The board is saved")

	# the windows' orders
	heros.in_own_castle = false
	heros.in_other_house = true
	auberge.stock = 3.0
	sim.cmd_perso_manger_auberge(heros.id, hote.id)
	sim.lire_commandes()
	_assert(auberge.stock == 2.0, "Order: eat")
	sim.evenement_annonce.disconnect(ecoute)
	_fin_monde_essai(essai[1])


func _test_caravanes() -> void:
	print("[5a15] Caravans...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var de: Fief = sim.fiefs[0]
	var vers: Fief = sim.fiefs[1]
	for f: Fief in [de, vers]:
		for r in range(GameDB.resources.size()):
			f.set_ressource(r, 0.0)
	var marches: Array[Fief] = Caravanes.marches(sim)
	_assert(marches.size() == 1 and marches[0].repaire and marches[0].name != "", "A neutral market between two kingdoms")
	if marches.is_empty():
		_fin_monde_essai(essai[1])
		return
	var marche: Vector2 = Caravanes.lieu(sim, marches[0])
	var d_a: float = marche.distance_to(Repaires._centre(sim.castles[0]))
	var d_b: float = marche.distance_to(Repaires._centre(sim.castles[1]))
	_assert(minf(d_a, d_b) > 400.0 and maxf(d_a, d_b) < minf(d_a, d_b) * 4.0, "...in none of them (%d and %d px)" % [d_a, d_b])
	var traders: Array = Repaires._membres(sim, marches[0]).filter(func(p: VendettaCharacter) -> bool: return p.alive)
	_assert(traders.size() == 2 and traders.all(func(p: VendettaCharacter) -> bool: return not p.is_attackable()), "Its traders are left alone")
	var tick_avant: int = sim.duree_partie
	var convoi_avant: int = int(sim.evenement["convoi"])
	sim.evenement["convoi"] = 0   # a save from the time when they left earlier
	sim.duree_partie = EvenementsMonde._ticks(sim, Caravanes.DEBUT) - 11
	Caravanes.actualiser(sim)
	_assert(int(sim.evenement["convoi"]) == 0, "No other caravan in the first %d minutes" % int(Caravanes.DEBUT))
	sim.duree_partie = tick_avant
	sim.evenement["convoi"] = convoi_avant
	_assert(Caravanes.cargaison(de).is_empty() and not Caravanes.partir(sim, de), "Nothing to sell: no caravan")
	de.set_ressource(Auberge.REPAS, 500.0)
	_assert(Caravanes.cargaison(de).is_empty(), "The meals of the inn do not travel")
	de.set_ressource(Faune.VIANDE, 60.0)
	de.gold = 0.0
	var route: Array[int] = Caravanes.chemin(sim.world, Repaires._centre(sim.castles[0]), marche)
	var au_sec: bool = route.size() >= 4 and route.size() % 2 == 0
	for k in range(0, route.size(), 2):
		au_sec = au_sec and sim.world.terrain_type[floori(float(route[k + 1]) / sim.world.tile_h) * sim.world.width + floori(float(route[k]) / sim.world.tile_w)] != WorldMap.T_EAU
	_assert(au_sec, "A way by land to the market")
	# A market at the castle's door is passed over for one that is a journey
	_assert(minf(d_a, d_b) >= Caravanes._loin(sim.world), "The market is a journey away from every castle")
	Caravanes._installer(sim, Repaires._centre(sim.castles[0]) + Vector2(300, 0))
	_assert(Caravanes.marches(sim).size() == 2 and Caravanes.destinations(sim, de)[0] == marches[0], "A caravan does not go to the market next door")
	for m in Caravanes.marches(sim):
		if m != marches[0]:
			Caravanes._dissoudre(sim, m)
	_assert(Caravanes.partir(sim, de), "A caravan leaves")
	var c: Fief = Caravanes.en_route(sim)[0]
	_assert(int(c.convoi["emb"]) == -1 and int(c.convoi["pf"]) == -1, "Nobody attacks in the first minutes")
	_assert(c.convoi["esc"].size() >= mini(2, Caravanes.ESCORTEURS_MIN) and c.convoi["esc"].all(func(i: int) -> bool: return sim.characters[i].fief_id == 0 and i != heros.id), "Villagers walk with it")
	var n: int = c.convoi["n"]
	_assert(n > 0 and de.get_ressource(Faune.VIANDE) == 60.0 - n and c.convoi["r"] == Faune.VIANDE, "Its goods come out of the castle")
	var chef: VendettaCharacter = Caravanes.membre(sim, c, Caravanes.MARCHAND)
	var mule: VendettaCharacter = Caravanes.membre(sim, c, Caravanes.MULE)
	_assert(chef.alive and chef.team_id == heros.team_id and Caravanes.est(sim, chef) and mule.race_idx == int(Faune.races["mule"]), "A merchant of the kingdom and a mule")
	_assert(Caravanes.membre(sim, c, 2).equipped.has(13) and not Caravanes.membre(sim, c, 4).alive, "Two armed guards")
	_assert(not Faune.est(sim, mule) and RepairesMZ.fief_de(sim, chef) == null, "Neither animals nor monsters")
	_assert(Caravanes.description(sim, chef).contains(str(n)), "The tooltip tells the goods")
	_assert(c.repaire and c.repaire_vaincu, "No kingdom of its own")
	var copie := Fief.new()
	copie.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_assert(copie.convoi == c.convoi and copie.convoi_route == c.convoi_route, "A caravan on the way is saved")

	# escorted to the other castle
	var annonces: Array = []
	var ecoute := func(a: Dictionary) -> void: annonces.append(a)
	sim.evenement_annonce.connect(ecoute)
	sim.evenement["convoi"] = 1 << 30
	sim.evenement["prochain"] = 1 << 30
	heros.unattackable = true
	var or_avant: float = heros.gold
	var prime: int = Caravanes.prime(sim, c)
	var recompense: int = Caravanes.recompense(sim, c)
	var bourses: Dictionary = {}
	for p in sim.characters:
		bourses[p.id] = p.gold
	var ecarts: Array[float] = []   # of the villagers, from the mule, on the way
	var debut: Vector2 = Caravanes._pied(chef)
	var t: int = 0
	while c.convoi["g"] == Caravanes.MARCHANDS and t < 9 * 60 * sim.speed_hz:
		heros.set_visible(true)
		heros.x = chef.x
		heros.y = chef.y
		sim.duree_partie += 10
		t += 10
		for p in sim.characters:
			bourses[p.id] = p.gold   # they spend it on the way
		sim.ai.comportement_ia()
		for _k in range(10):
			sim.deplacer_persos()
		Caravanes.actualiser(sim)
		if int(c.convoi["i"]) > 3 and c.convoi["g"] == Caravanes.MARCHANDS:
			for i: int in c.convoi["esc"]:
				ecarts.append(Caravanes._pied(sim.characters[i]).distance_to(Caravanes._pied(mule)))
	ecarts.sort()
	_assert(debut.distance_to(marche) > 400.0 and not ecarts.is_empty() and ecarts[int(ecarts.size() * 0.6)] < 160.0, "The villagers walk around the caravan (%d px)" % (ecarts[int(ecarts.size() * 0.6)] if not ecarts.is_empty() else -1))
	_assert(de.gold > 0.0 and chef.x > 0.0 and Vector2(chef.x, chef.y).distance_to(marche) < 200.0, "It arrives at the market: gold for the castle (%d s)" % (t / sim.speed_hz))
	_assert(heros.gold == or_avant + prime + recompense and annonces.size() == 1 and annonces[0]["cle"] == "escorte" and annonces[0]["perso"] == heros.id, "The escort is paid")
	_assert(Caravanes.en_route(sim).is_empty() and not chef.is_visible() and not mule.is_visible(), "Then nobody is left on the road")
	_assert(sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p != heros and p.gold < bourses[p.id] + recompense * 0.5).size() <= 1 \
		and int(marches[0].convoi["fav"]) == 0, "Everybody in the village is rewarded, and the market favours them")
	Caravanes.actualiser(sim)
	_assert(Caravanes._engages.is_empty(), "The villagers go back to their trade")

	# plundered: enemy caravan
	var fiefs: int = sim.fiefs.size()
	vers.set_ressource(Faune.VIANDE, 60.0)
	var or_vers: float = vers.gold
	_assert(Caravanes.partir(sim, vers), "One of the other kingdom")
	_assert(sim.fiefs.size() == fiefs, "...with the same hidden fief")
	c = Caravanes.en_route(sim)[0]
	_assert(c.team_id == vers.team_id and chef.alive, "Now of the other kingdom")
	heros.unattackable = false
	n = c.convoi["n"]
	var tresors: int = sim.treasures.size()
	_assert(not chef.is_attackable() and mule.is_attackable() and mule.get_max_vie() >= Caravanes.VIE and Caravanes.vie(sim, c) == 1.0, "The caravan has a life of its own")
	heros.attaquer_perso(mule.id)
	heros.x = chef.x
	heros.y = chef.y
	var contre: Array[VendettaCharacter] = Caravanes._ennemis(sim, c, Caravanes._pied(chef))
	_assert(contre.size() == 1 and contre[0] == heros, "Its attacker is an enemy")
	Caravanes._mener(sim, c)
	_assert(Caravanes.membre(sim, c, 2).action == 300 and Caravanes.membre(sim, c, 2).target_char_id == heros.id and chef.action == 0, "The guards strike back, the merchant stops")
	mule.hp = mule.get_max_vie() * 0.5
	_assert(is_equal_approx(Caravanes.vie(sim, c), 0.5), "Half destroyed")
	var bourse: float = heros.gold
	var voisin: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p != heros and not p.is_summon)[0]
	var bourse_v: float = voisin.gold
	Caravanes.tuer(sim, heros, chef)
	Caravanes.tuer(sim, heros, mule)
	Caravanes.tuer(sim, heros, mule)
	_assert(heros.gold == bourse + recompense and voisin.gold == bourse_v + recompense, "Everybody in the nation which destroys it is rewarded, once")
	_assert(sim.treasures.size() == tresors + 1 and sim.treasures[-1].get_ressource(Faune.VIANDE) == float(n) and sim.treasures[-1].get_argent() > 0.0 and c.convoi["n"] == 0, "The goods and the purse lie there, once")
	heros.arreter()
	heros.set_visible(false)
	c.convoi["b"] = -1
	Caravanes._mener(sim, c)
	_assert(Caravanes.en_route(sim).is_empty() and vers.gold == or_vers, "The caravan is over, unpaid")

	# bandits
	de.set_ressource(Faune.VIANDE, 60.0)
	_assert(Caravanes.partir(sim, de), "A third one")
	c = Caravanes.en_route(sim)[0]

	# the nation next to the road
	var chateau := Vector2i(sim.castles[1].x, sim.castles[1].y)
	sim.castles[1].x = c.convoi_route[c.convoi_route.size() / 4 * 2] - 40   # beside the road
	sim.castles[1].y = c.convoi_route[c.convoi_route.size() / 4 * 2 + 1] - 200
	annonces.clear()
	for p in sim.characters:
		if p.fief_id == 1:
			p.max_attack = 0
			p.actualiser_bonus()
	Caravanes._poster_pillards(sim, c)
	_assert(int(c.convoi["pf"]) == -1 and annonces.is_empty(), "A village too weak for its guards stays at home")
	for p in sim.characters:
		if p.fief_id == 1:
			p.max_attack = 400
			p.max_hp = 600
			p.actualiser_bonus()
			p.hp = p.get_max_vie()
	Caravanes._poster_pillards(sim, c)
	sim.castles[1].x = chateau.x
	sim.castles[1].y = chateau.y
	var pillards: Array = c.convoi["pil"].map(func(i: int) -> VendettaCharacter: return sim.characters[i])
	_assert(int(c.convoi["pf"]) == 1 and pillards.size() >= Caravanes.PILLARDS_MIN and pillards.all(func(p: VendettaCharacter) -> bool: return p.fief_id == 1), "The other village sends people to the road")
	_assert(annonces.size() == 1 and annonces[0]["fief"] == 1, "...and tells its own players only")
	Caravanes.actualiser(sim)
	# (a hunter ends the animal it was after first)
	_assert(pillards.all(func(p: VendettaCharacter) -> bool: return Caravanes.ia_membre(sim, p) and p.action in [1, 300]), "They walk there, away from their trade")
	copie.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_assert(copie.convoi == c.convoi, "All of it is saved")
	for p: VendettaCharacter in pillards:
		p.x = chef.x + 60.0
		p.y = chef.y
	Caravanes._mener(sim, c)
	_assert(int(c.convoi["vu"]) == 1 and pillards.all(func(p: VendettaCharacter) -> bool: return p.action == 300) and annonces[-1]["cle"] == "embuscade", "They attack who comes")
	_assert(sim.characters[c.convoi["esc"][0]].action == 300 and Caravanes.prime(sim, c) > prime, "The villagers defend it")
	for p: VendettaCharacter in pillards:
		p.set_vivant(false)
	Caravanes._mener(sim, c)
	_assert(c.convoi["pil"].is_empty() and c.convoi["g"] == Caravanes.MARCHANDS, "Beaten, the caravan goes on")
	# what a plunderer carries goes to the castle
	var voleur: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 1 and p.alive and p.is_ai)[0]
	voleur.set_ressource(Faune.VIANDE, 12.0)
	var stock: float = vers.get_ressource(Faune.VIANDE)
	Caravanes._renvoyer_chez_eux(sim, {"pil": [voleur.id], "n": 0, "r": Faune.VIANDE}, "pil")
	_assert(sim.evenement["butins"].size() == 1, "A plunderer carries the goods home")
	voleur.x = sim.castles[1].x
	voleur.y = sim.castles[1].y
	EvenementsMonde.charger(sim, JSON.parse_string(JSON.stringify(sim.evenement)))   # as after a save
	Caravanes._rapporter(sim)
	_assert(vers.get_ressource(Faune.VIANDE) == stock + 12.0 and voleur.get_ressource(Faune.VIANDE) == 0.0 and sim.evenement["butins"].is_empty(), "...into the castle's stock")
	Caravanes._tendre_embuscade(sim, c, Caravanes._pied(chef))
	_assert(int(c.convoi["b"]) >= 0, "An ambush")
	if int(c.convoi["b"]) >= 0:
		var b: Fief = sim.fiefs[c.convoi["b"]]
		var bandits: Array = Repaires._membres(sim, b).filter(func(p: VendettaCharacter) -> bool: return p.alive)
		_assert(bandits.size() >= Caravanes.BRIGANDS_MIN and bandits.all(func(p: VendettaCharacter) -> bool: return p.team_id == b.team_id and p.get_argent() > 0.0 and RepairesMZ.fief_de(sim, p) == b), "Bandits with some gold")
		Caravanes._mener_brigands(sim, b)
		# (or on a villager who stands closer)
		_assert(bandits.all(func(p: VendettaCharacter) -> bool: return p.action == 300 and sim.characters[p.target_char_id].team_id != b.team_id) \
			and bandits.any(func(p: VendettaCharacter) -> bool: return sim.characters[p.target_char_id].fief_id in [c.id, 0, 1]), "They fall on the caravan")
		Repaires.actualiser(sim)
		_assert(b.repaire_vaincu and Caravanes.prime(sim, c) > prime, "No lair; the escort is worth more")
		for p: VendettaCharacter in bandits:
			p.set_vivant(false)
		Caravanes._mener_brigands(sim, b)
		_assert(b.convoi["g"] == "", "Beaten off")
	for a in ["embuscade", "escorte", "caravane_perdue", "pillage", "caravane_arrivee", "caravane_prise", "caravane_depart"]:
		_assert(EvenementsMonde.textes({"cle": a, "nom": "X"})[1].contains("X"), "Words: " + a)
	sim.evenement_annonce.disconnect(ecoute)

	# ---- what a market is for
	var m: Fief = marches[0]
	MarcheNeutre._renouveler(sim, m)
	_assert(m.convoi["dem"].size() == 3 and m.convoi["off"].size() == 3 and not m.convoi["dem"].any(func(r: int) -> bool: return m.convoi["off"].has(r)) \
		and m.convoi["obj"].size() == 2 and m.convoi["obj"].all(func(o: int) -> bool: return Epiques.est(o)), "Goods wanted, goods on sale, two epic objects")
	m.convoi["fav"] = -1
	heros.set_vivant(true)
	heros.set_visible(true)
	heros.in_own_castle = false
	heros.in_own_house = false
	heros.arreter()
	heros.x = sim.castles[0].x
	heros.y = sim.castles[0].y
	_assert(MarcheNeutre.ici(sim, heros) == null, "Nobody trades from afar")
	heros.x = int(marche.x)
	heros.y = int(marche.y)
	_assert(MarcheNeutre.ici(sim, heros) == m, "At the market")
	var voulu: int = m.convoi["dem"][0]
	var pu: float = float(VB.res(voulu)["sell_price"])
	heros.set_ressource(voulu, 5.0)
	heros.gold = 0.0
	MarcheNeutre.vendre(sim, heros, voulu)
	_assert(heros.gold == VB.clng(5.0 * pu * 2.0) and heros.get_ressource(voulu) == 0.0, "What it wants is paid double")
	var solde: int = m.convoi["off"][0]
	heros.set_ressource(solde, 0.0)
	heros.gold = 10000.0
	MarcheNeutre.vendre(sim, heros, solde)
	MarcheNeutre.acheter(sim, heros, voulu, 5.0)
	_assert(heros.gold == 10000.0 and heros.get_ressource(voulu) == 0.0, "Nothing else is bought or sold")
	MarcheNeutre.acheter(sim, heros, solde, 5.0)
	_assert(heros.get_ressource(solde) == 5.0 and heros.gold == 10000 - VB.clng(5.0 * MarcheNeutre.prix_achat(m, solde, heros)), "The others are cheap")
	_assert(MarcheNeutre.OFFRE * (1.0 - MarcheNeutre.FAVEUR) > 1.0, "...but never below what a castle pays")
	var epique: int = m.convoi["obj"][0]
	heros.gold = 0.0
	MarcheNeutre.acheter_objet(sim, heros, 0)
	_assert(m.convoi["obj"][0] == epique, "No gold, no object")
	var cher: int = MarcheNeutre.prix_objet(m, epique, heros)
	m.convoi["fav"] = heros.fief_id
	_assert(MarcheNeutre.prix_objet(m, epique, heros) < cher and MarcheNeutre.prix_vente(m, voulu, heros) > pu * 2.0, "Better prices for the nation in favour")
	heros.gold = 1000000.0
	heros.objet_inventaire_vider_tout()
	MarcheNeutre.acheter_objet(sim, heros, 0)
	_assert(int(m.convoi["obj"][0]) == -1 and heros.inventory.any(func(x: Dictionary) -> bool: return int(x["obj_idx"]) == epique), "An epic object is bought")
	var reste: float = heros.gold
	MarcheNeutre.acheter_objet(sim, heros, 0)
	_assert(heros.gold == reste, "...once")
	copie.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	_assert(copie.convoi == m.convoi, "The market is saved")
	heros.hp = 1.0
	MarcheNeutre.actualiser(sim)
	_assert(heros.hp > 1.0, "One gets better there")
	_fin_monde_essai(essai[1])


func _test_brouillard() -> void:
	print("[5a20] Fog of war, torch tower, arcane beacon...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "world_preset_idx", "brouillard"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.resource_count = 40
	GameConfig.repaires = 1
	GameConfig.world_preset_idx = 1
	GameConfig.brouillard = true
	var royaumes: Array[Dictionary] = []
	for i in range(3):
		royaumes.append({"people_idx": 0, "team_id": [1, 2, 1][i], "citizens": 5, "name": "ABC"[i]})
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var p: VendettaCharacter = sim.get_player()
	var b: Brouillard = Brouillard.du_joueur(sim)
	var lui: VendettaBuilding = sim.castles[1]
	var allie: VendettaBuilding = sim.castles[2]
	_assert(b != null and b.voit(p.x, p.y) and b.voit(allie.x + 64, allie.y + 64), "One sees around oneself and one's allies")
	_assert(not b.connait(lui.x + 64, lui.y + 64) and not b.montre_batiment(sim, lui), "The enemy's castle is in the dark at first")
	var ennemi: VendettaCharacter = sim.characters.filter(func(q: VendettaCharacter) -> bool: return q.fief_id == 1)[0]
	_assert(not b.voit_perso(sim, ennemi), "So are its people")
	# going there, then away: known, no longer seen
	var chez_moi := Vector2(p.x, p.y)
	p.in_own_castle = false
	p.set_visible(true)
	p.x = lui.x + 64
	p.y = lui.y + 160
	b.regarder(sim)
	_assert(b.voit(lui.x + 64, lui.y + 64) and b.montre_batiment(sim, lui), "The hero there sees it")
	p.x = chez_moi.x
	p.y = chez_moi.y
	b.regarder(sim)
	_assert(not b.voit(lui.x + 64, lui.y + 64) and b.connait(lui.x + 64, lui.y + 64) and b.montre_batiment(sim, lui) and not b.voit_perso(sim, ennemi),
		"Once left, the place stays known, not its people")
	_assert(sim.type_curseur(lui.x + 64, lui.y + 64)[0] != 0, "The cursor finds the castle one remembers")
	# the save keeps what was discovered
	var texte: String = JSON.stringify(sim.to_save_dict())
	var relu := GameSimulation.new()
	relu.from_save_dict(JSON.parse_string(texte))
	var br: Brouillard = Brouillard.du_joueur(relu)
	_assert(br != null and br._connu == b._connu and br.montre_batiment(relu, relu.castles[1]), "The save keeps what was seen")
	var vieux: Dictionary = JSON.parse_string(texte)
	vieux.erase("brouillards")
	vieux["evenement"].erase("brouillard")
	relu.from_save_dict(vieux)
	br = Brouillard.du_joueur(relu)
	_assert(br != null and br.connait(5, 5) and br._connu.count(0) == 0 and br._vu.count(0) > 0, "In a world begun before the fog, everything is known")
	VB.sim = sim
	# the towers
	var torche: int = Phares.type_de(Phares.TORCHE)
	var phare: int = Phares.type_de(Phares.PHARE)
	_assert(torche >= 0 and phare > torche and int(VB.bat(torche)["age"]) == 1 and int(VB.bat(phare)["age"]) == 4, "The torch tower comes first, the beacon later")
	sim.houses[p.id].creer(int(p.x) + 100, int(p.y), 0, p.id)
	var portees: Array[float] = []
	for cle: String in [Phares.DEFENSE, Phares.TORCHE, Phares.PHARE]:
		var avant_t: int = sim.characters.size()
		var x_t: int = int(p.x) + 200 + portees.size() * 80
		sim.houses[p.id].creer(x_t, int(p.y), Phares.type_de(cle), p.id)
		var h: VendettaBuilding = null
		for m in sim.houses:
			if m.x == x_t and m.building_type == Phares.type_de(cle):
				h = m
		_assert(h != null and h.id != p.id and sim.houses[p.id].is_visible() and sim.characters.size() >= avant_t, cle + ": built besides one's house")
		_assert(h.can_shoot == (cle != Phares.TORCHE), cle + ": only the torch tower does not shoot")
		_assert(sim.characters[h.id].race_idx == {Phares.DEFENSE: Phares.MODELE, Phares.TORCHE: Phares.race_veilleur, Phares.PHARE: Phares.race_mage}[cle], cle + ": its keeper")
		h.hp = h.max_hp
		h.built = true
		portees.append(Brouillard.portee_batiment(sim, h))
	_assert(portees[0] < portees[1] and portees[1] < portees[2] and portees[1] > Brouillard.VUE_CHATEAU and portees[1] > Brouillard.VUE_BATIMENT,
		"The torch shows farther than any other building, the beacon farther still (%s)" % str(portees))
	# an enemy at the foot of the beacon: its mage strikes
	var du_phare: VendettaBuilding = sim.houses.filter(func(m: VendettaBuilding) -> bool: return m.building_type == phare)[0]
	var garde: VendettaCharacter = sim.characters[du_phare.id]
	var tirs: int = 0
	var vol: Array[Vector2] = []   # the first flight, tick by tick
	for _i in range(300):
		ennemi.arreter()
		ennemi.set_visible(true)
		ennemi.set_vie(ennemi.get_max_vie())
		ennemi.x = du_phare.x + 130
		ennemi.y = du_phare.y + 60
		sim.step_tick()
		if sim.characters.any(func(q: VendettaCharacter) -> bool: return q.is_projectile and q.alive and q.race_idx == Phares.race_sphere):
			tirs += 1
			if vol.size() == tirs - 1:
				for q: VendettaCharacter in sim.characters:
					if q.is_projectile and q.alive and q.race_idx == Phares.race_sphere and vol.size() < tirs and tirs <= 5:
						vol.append(Vector2(q.x, q.y))
	_assert(tirs > 0 and garde.in_own_house, "The mage of the beacon throws lightning from inside (%d)" % tirs)
	_assert(vol.size() >= 4 and vol[2].distance_to(vol[1]) > 8.0 and vol[3].distance_to(vol[2]) > 8.0, "... at full speed from the start (%s)" % str(vol))
	# the sphere bursts: those beside the target are hurt, not one farther off nor a friend
	var foule: Array = sim.characters.filter(func(q: VendettaCharacter) -> bool: return q != ennemi and q.alive and q.team_id == ennemi.team_id and q.joueur == 0 and not q.is_projectile and not q.is_summon).slice(0, 3)
	var ami: VendettaCharacter = sim.characters.filter(func(q: VendettaCharacter) -> bool: return q != garde and q.alive and q.team_id == garde.team_id and not q.is_projectile and q.is_attackable())[0]
	var places: Array = [[ennemi, Vector2(130, 60)], [foule[0], Vector2(150, 70)], [foule[1], Vector2(130, 82)], [foule[2], Vector2(260, 60)], [ami, Vector2(118, 50)]]
	var pertes: Array = [0.0, 0.0, 0.0, INF, INF]   # the least of all the bursts for who must be spared: something else may strike them once
	for q: VendettaCharacter in sim.characters:
		if q.is_projectile and q.alive:
			q.set_vivant(false)
	var en_vol: bool = false
	var eclats: Array[int] = [0, 0]   # ticks when both neighbours are hit, spheres thrown
	for q: VendettaCharacter in sim.characters:
		q.souffle_pret = 1 << 30   # only the spheres: a guard who whirls hits both neighbours too
	for _i in range(200):
		for v: Array in places:
			var q: VendettaCharacter = v[0]
			q.stun_ticks = 5.0   # they stand there and do not fight
			q.attack = 0.0
			q.force_attack = false
			q.set_visible(true)
			q.set_vie(q.get_max_vie())
			q.x = du_phare.x + v[1].x
			q.y = du_phare.y + v[1].y
		var vies: Array = places.map(func(v: Array) -> float: return v[0].hp)
		sim.step_tick()
		var eclate: bool = vies[1] > places[1][0].hp and vies[2] > places[2][0].hp   # others may strike too
		for k in range(places.size()):
			if eclate:
				pertes[k] = maxf(pertes[k], vies[k] - places[k][0].hp) if k < 3 else minf(pertes[k], maxf(0.0, vies[k] - places[k][0].hp))
		var vole: bool = sim.characters.any(func(q: VendettaCharacter) -> bool: return q.is_projectile and q.alive and q.race_idx == Phares.race_sphere)
		eclats[0] += int(eclate)
		eclats[1] += int(vole and not en_vol)
		en_vol = vole
	_assert(pertes[0] > 0.0 and pertes[1] > 0.0 and pertes[2] > 0.0 and pertes[3] == 0.0 and pertes[4] == 0.0, "The sphere hurts all those around its target, not the friends (%s)" % str(pertes))
	_assert(eclats[0] > 0 and eclats[0] <= eclats[1], "... and bursts only once (hits, spheres: %s)" % str(eclats))
	_assert(VB.race(garde.race_idx).get("equipment", [1]).is_empty() and garde.cost_res_qty == 0.0, "... and never runs out of it")
	sim.heures = 0
	_assert(Nuit.active(sim) and Brouillard.portee_batiment(sim, sim.castles[0]) < Brouillard.VUE_CHATEAU, "The night shortens the sight")
	for i in range(60):
		sim.step_tick()
	_assert(b.version > 10 and b.voit(p.x, p.y), "The fog follows the game")
	# without the option, everything shows
	GameConfig.brouillard = false
	var clair := GameSimulation.new()
	clair.setup_custom_world(GameConfig)
	_assert(Brouillard.du_joueur(clair) == null and not Phares.possible(clair, torche) and Phares.possible(clair, phare), "Without the option: no fog, no torch tower")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


func _test_faune() -> void:
	# the square around a castle is paved in full, wherever the castle stands
	for decalage in [0, 7, GameDB.tile_h / 2, GameDB.tile_h + GameDB.tile_h / 2, 25]:
		var pave := WorldMap.new()
		pave.init_size(40, 40, 0)
		while pave.road_terrain() <= 0 and pave.world_preset_idx < GameDB.world_presets.size() - 1:
			pave.world_preset_idx += 1
		var chateau_p := VendettaBuilding.new()
		chateau_p.width = 128
		chateau_p.height = 128
		chateau_p.x = 10 * pave.tile_w + decalage
		chateau_p.y = 10 * pave.tile_h + decalage
		pave.build_roads_between_castles([chateau_p])
		var pleines: Dictionary = {}
		for y_p in range(40):
			var n_p: int = 0
			for x_p in range(40):
				n_p += 1 if pave.terrain_type[y_p * 40 + x_p] == pave.road_terrain() else 0
			if n_p > 0:
				pleines[y_p] = n_p
		var rangs: Array = pleines.keys()
		_assert(rangs.size() == 128 / pave.tile_h + 1 and rangs[-1] - rangs[0] == rangs.size() - 1 and pleines.values().min() == 128 / pave.tile_w + 3,
			"The square around a castle has no gap (offset %d: %s)" % [decalage, str(pleines)])
	print("[5a12] Wild animals...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "world_preset_idx"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 192
	GameConfig.world_height = 192
	GameConfig.resource_count = 40
	GameConfig.repaires = 1
	GameConfig.world_preset_idx = 1
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 6, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 6, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	var W: WorldMap = sim.world
	Faune.actualiser(sim)
	var hardes: Array = sim.fiefs.filter(func(f: Fief) -> bool: return f.animaux >= 0)
	_assert(hardes.size() >= 5 and hardes.size() <= Faune.nombre(W), "Herds on the plains (%d)" % hardes.size())
	Faune.actualiser(sim)
	_assert(sim.fiefs.filter(func(f: Fief) -> bool: return f.animaux >= 0).size() == hardes.size() and sim.castles.size() == sim.fiefs.size() and sim.houses.size() == sim.characters.size(), "Once, and the lists stay aligned")
	for f: Fief in hardes:
		var l: Array = Repaires._membres(sim, f)
		_assert(l.size() == int(Faune.ESPECES[f.animaux]["nombre"]) and l.all(func(p: VendettaCharacter) -> bool: return p.alive and p.is_visible() and W.barques().lac_en(Faune._pied(p)) == 0), "%s: alive, on dry land" % f.name)
	var harde := func(espece: int) -> Array:
		for f: Fief in hardes:
			if f.animaux == espece:
				return Repaires._membres(sim, f)
		return []
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	heros.set_visible(true)
	heros.in_own_castle = false
	heros.is_ai = false
	var pres := func(p: VendettaCharacter, q: VendettaCharacter, d: float) -> void:
		p.x = q.x + d
		p.y = q.y
		p.dir_x = p.x
		p.dir_y = p.y
	var villageois: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p.is_ai and p.choose_ai and p.joueur == 0)[0]
	var chez_lui := Vector2(villageois.x, villageois.y)

	# those who flee
	var cerf: VendettaCharacter = harde.call(Faune.CERF)[0]
	cerf.action = 0
	pres.call(villageois, cerf, 30.0)
	_assert(Faune._menace(sim, cerf, Faune._pied(cerf)) == null, "A villager passing by frightens nobody")
	villageois.x = chez_lui.x
	villageois.y = chez_lui.y
	pres.call(heros, cerf, 40.0)
	Faune.ia(sim, cerf)
	_assert(cerf.action == 1 and Vector2(cerf.dir_x, cerf.dir_y).distance_to(Vector2(heros.x, heros.y)) > 60.0, "A deer runs away from the hero")
	cerf.attaquer_perso(heros.id)
	Faune.ia(sim, cerf)
	_assert(cerf.action == 1, "...even wounded")

	# those who attack
	var loups: Array = harde.call(Faune.LOUP)
	var loup: VendettaCharacter = loups[0]
	loup.action = 0
	pres.call(villageois, loup, 60.0)
	pres.call(heros, loup, 400.0)
	Faune.ia(sim, loup)
	_assert(loup.action != 300 and Repaires.ignore(sim, villageois, loup.fief_id), "Wolves and villagers leave each other alone")
	villageois.x = chez_lui.x
	villageois.y = chez_lui.y
	pres.call(heros, loup, 70.0)
	Faune.ia(sim, loup)
	_assert(loup.action == 300 and loup.target_char_id == heros.id, "A wolf attacks the hero")
	loup.x += Faune.POURSUITE * 2.0 if loup.x < 1500 else -Faune.POURSUITE * 2.0
	Faune.ia(sim, loup)
	_assert(loup.action == 1, "...and gives up far from its den")

	# the hunt
	heros.resources[Faune.VIANDE] = 0.0
	heros.resources[Faune.CUIR] = 0.0
	pres.call(heros, cerf, 10.0)
	var n: int = sim.treasures.size()
	cerf.set_vie(0.0)
	sim.combat.perso_tuer_perso(heros, cerf)
	_assert(heros.get_ressource(Faune.VIANDE) == 3.0 and heros.get_ressource(Faune.CUIR) == 1.0 and sim.treasures.size() == n and not cerf.is_visible(), "A deer gives meat and leather")
	var autre: VendettaCharacter = harde.call(Faune.CERF)[1]
	pres.call(heros, autre, 300.0)
	autre.set_vie(0.0)
	sim.combat.perso_tuer_perso(heros, autre)
	_assert(sim.treasures.size() == n + 1 and sim.treasures[n].get_ressource(Faune.VIANDE) == 3.0, "Killed from afar, it lies on the ground")

	# saves, and the herd comes back
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false) and copie.fiefs[cerf.fief_id].animaux == Faune.CERF, "A save keeps them")
	VB.sim = sim
	Faune.actualiser(sim)
	_assert(not cerf.alive and sim.fiefs[cerf.fief_id].repaire_retour > sim.duree_partie, "Not back before long")
	heros.x = sim.castles[0].x
	heros.y = sim.castles[0].y
	sim.duree_partie = sim.fiefs[cerf.fief_id].repaire_retour
	for _i in range(200):
		if not cerf.alive:
			sim.duree_partie = sim.fiefs[cerf.fief_id].repaire_retour
			Faune.actualiser(sim)
	_assert(cerf.alive and autre.alive and cerf.is_visible() and cerf.name == sim.fiefs[cerf.fief_id].name, "Then another herd comes")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## What gives light at night (LumieresRendu): on every building, castle and lair
## The guarded treasures of the dry land: every biome has its own
func _test_lieux() -> void:
	print("[lieux] Guarded places in every biome...")
	var vus: Dictionary = {}
	for graine in range(10):
		seed(graine)
		GameConfig.use_premade_map = false
		GameConfig.world_width = 300
		GameConfig.world_height = 300
		GameConfig.world_preset_idx = graine % 5
		GameConfig.resource_count = 150
		GameConfig.repaires = 2
		GameConfig.fief_configs = []
		for i in range(2):
			GameConfig.fief_configs.append({"people_idx": 0, "team_id": i + 1, "citizens": 5, "name": "L%d" % i})
		var S := GameSimulation.new()
		S.setup_custom_world(GameConfig)
		VB.sim = S
		var W: WorldMap = S.world
		var genres: Array = W.iles.filter(func(l: Dictionary) -> bool: return not l["repaire"]).map(Lieux.genre)
		_assert(genres.size() >= 2 and genres.count(Lieux.ILE) <= 2, "World %d: several places, few islands (%s)" % [graine, str(genres)])
		Iles.actualiser(S)
		for k in range(W.iles.size()):
			var l: Dictionary = W.iles[k]
			vus[Lieux.genre(l)] = int(vus.get(Lieux.genre(l), 0)) + 1
			if l["repaire"] or Lieux.est_ile(l):
				continue
			var c: Vector2 = Iles.centre(W, l)
			_assert(W.constructible(int(c.x) - 16, int(c.y) - 16, 32, 32) and Iles._tresor(S, c), "%s: a treasure on dry land" % l["genre"])
			_assert(W.passages() == null or W.passages().pays_de(c) == W.passages().pays_de(Repaires._centre(S.castles[0])), "%s: reached on foot" % l["genre"])
			_assert(S.treasures.any(func(t: Treasure) -> bool: return t.ile and t.nom() in Lieux.GENRES[l["genre"]]["nom"]), "%s: its treasure has its name" % l["genre"])
			var gardes: Array = S.fiefs.filter(func(f: Fief) -> bool: return f.ile == k)
			_assert(gardes.size() == 1 and gardes[0].people_idx in Lieux.GENRES[l["genre"]]["peuples"], "%s: its own guards" % l["genre"])
			_assert(not LieuxRendu._composer(W, l).is_empty(), "%s: something stands there" % l["genre"])
			for b in S.castles:
				_assert(not b.is_visible() or Lieux.autour(W, Repaires._centre(b)) != l, "%s: nobody lives there" % l["genre"])
			if l["genre"] == Lieux.CLAIRIERE:
				var arbres: int = 0
				for a in range(32):
					arbres += 1 if Foret.en(W, c + Vector2.from_angle(TAU * a / 32.0) * 8.0 * W.tile_w) else 0
				_assert(arbres >= 14 and arbres < 32 and not Foret.en(W, c), "A clearing: trees round it, and a way in (%d)" % arbres)
		var W2 := WorldMap.new()
		W2.from_dict(JSON.parse_string(JSON.stringify(W.to_dict())))
		_assert(W2.iles == W.iles, "They are saved")
	print("   ", vus)
	_assert(vus.size() == Lieux.GENRES.size() + 1, "Every kind is met (%s)" % str(vus))


## The ranges between the kingdoms: closed but by the valleys, walked round
func _test_massifs() -> void:
	print("[massifs] Ranges, valleys and falls...")
	for preset in [1, 3, 4]:
		GameConfig.use_premade_map = false
		GameConfig.world_width = 300
		GameConfig.world_height = 300
		GameConfig.world_preset_idx = preset
		GameConfig.resource_count = 150
		GameConfig.repaires = 2
		GameConfig.fief_configs = []
		for i in range(3):
			GameConfig.fief_configs.append({"people_idx": 0, "team_id": i + 1, "citizens": 6, "name": "M%d" % i})
		var S := GameSimulation.new()
		S.setup_custom_world(GameConfig)
		VB.sim = S
		var W: WorldMap = S.world
		var P: Passages = W.passages()
		var part: float = float(W.terrain_type.count(WorldMap.T_MONTAGNE)) / W.terrain_type.size()
		_assert(W.massifs and part > 0.03 and part < 0.25, "Preset %d has its ranges (%.1f pct)" % [preset, part * 100.0])
		var a: Vector2 = Repaires._centre(S.castles[0])
		for i in range(3):
			_assert(P.pays_de(Repaires._centre(S.castles[i])) == P.pays_de(a) and P.pays_de(a) > 0, "The castles can all be reached on foot")
		var hors: int = 0
		for r in S.resources:
			hors += 1 if P.pays_de(Vector2(r.x + 16, r.y + 16)) != P.pays_de(a) else 0
		_assert(hors == 0, "So can the deposits (%d cannot)" % hors)
		_assert(not P.lieux.is_empty(), "Water runs by the cliffs")
		# from a castle to the others, on foot: never in the mountain, and there in the end
		for i in range(1, 3):
			var p: VendettaCharacter = S.characters[S.fiefs[0].citizen_count - 1]
			p.changer_race_personnage(0)
			p.set_visible(true)
			p.is_ai = false
			p.x = int(a.x)
			p.y = S.castles[0].y + S.castles[0].height + 4
			p.path_dir_x = -1
			var but := Vector2i(S.castles[i].x, S.castles[i].y + S.castles[i].height + 4)
			p.aller_a(but.x, but.y)
			var dedans: int = 0
			p.calculer_chemin()
			p.path_dir_x = p.dir_x
			p.path_dir_y = p.dir_y
			var ici_p: Vector2 = Passages.pied(p.x, p.y, p.height)
			for k in range(p.path_x.size()):
				var la_p: Vector2 = Passages.pied(p.path_x[k], p.path_y[k], p.height)
				_assert(P.libre(ici_p, la_p), "Step %d of the way %s -> %s keeps off the ranges" % [k, str(ici_p), str(la_p)])
				ici_p = la_p
			for _k in range(9000):
				if not p.moving:
					break
				p.calculer_longueur_pas()
				p.marcher3()
				dedans += 1 if W.terrain_at_px(p.x, p.y + p.height - W.tile_h) == WorldMap.T_MONTAGNE else 0
			_assert(dedans == 0 and absi(int(p.x) - but.x) < 40 and absi(int(p.y) - but.y) < 40, "On foot to castle %d, round the ranges (%d steps inside, at %d,%d for %s)" % [i, dedans, int(p.x), int(p.y), str(but)])
		# nobody stays on a range, nor is sent there
		var roche := Vector2(-1, -1)
		for k in range(P.fermes.size()):
			if P.fermes[k] == 1:
				roche = P.milieu(Vector2i(k % P.w, k / P.w))
				if k > P.fermes.size() / 2:
					break
		var q: VendettaCharacter = S.characters[1]
		q.changer_race_personnage(0)
		q.set_visible(true)
		q.aller_a(int(roche.x) - 8, int(roche.y) - q.height + 8)
		q.calculer_chemin()
		_assert(not P.ferme(Passages.pied(q.dir_x, q.dir_y, q.height)), "Sent on a range: as near as one can stand")
		q.x = roche.x - 8
		q.y = roche.y - q.height + 8
		q.moving = false
		P.deloger(q)
		_assert(not P.ferme(Passages.pied(q.x, q.y, q.height)), "Fallen on a range: out of it")
		q.x = roche.x - 8
		q.y = roche.y - q.height + 8
		q.bonus_flying = true
		q.dir_x = int(q.x) + 64
		q.dir_y = int(q.y)
		_assert(q._contourner(P).is_empty() or q.get_volant(), "Who flies goes over")
		P.deloger(q)
		_assert(q.x == roche.x - 8, "and may stay there")
		# saved, and drawn
		var W2 := WorldMap.new()
		W2.from_dict(JSON.parse_string(JSON.stringify(W.to_dict())))
		_assert(W2.massifs and W2.passages().fermes == P.fermes, "The ranges are saved")
		var vieux: Dictionary = W.to_dict()
		vieux.erase("massifs")
		W2.from_dict(vieux)
		_assert(not W2.massifs and W2.passages() == null, "An older world keeps its mountains, slow but open")
		var m: MassifsRendu = MassifsRendu.creer(W)
		var faux: int = 0
		for k in range(W.width * W.height):
			faux += 1 if (m.niveau[k] > 0) != (W.terrain_type[k] == WorldMap.T_MONTAGNE) else 0
		_assert(faux == 0, "The cliffs stand exactly on what cannot be crossed")
		for r in m.bassins:
			_assert(W.terrain_type[r.end.y * W.width + r.position.x] == WorldMap.T_EAU, "A fall ends in the water")
		_assert(m.lacs.size() == m.bassins.size(), "A lake for each fall")
		for k in range(m.lacs.size()):   # up the water, from the foot to the lake
			var vus: Dictionary = {}
			var file: Array[int] = [(m.bassins[k].end.y - 1) * W.width + m.bassins[k].position.x]
			while not file.is_empty():
				var c: int = file.pop_back()
				if vus.has(c) or not (m.ruisseau.has(c) or m._en_chute(c)):
					continue
				vus[c] = true
				file.append_array([c - 1, c + 1, c - W.width, c + W.width])
			var milieu: Vector2i = m.lacs[k].get_center()
			_assert(vus.has(milieu.y * W.width + milieu.x) and m.lacs[k].size.x >= 5, "The fall comes from its lake")


func _test_forets() -> void:
	seed(11)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 200
	GameConfig.world_height = 200
	GameConfig.world_preset_idx = 1
	GameConfig.repaires = 2
	GameConfig.resource_count = 150
	var l: Array[Dictionary] = []
	for i in range(3):
		l.append({"people_idx": i, "team_id": i + 1, "citizens": 12, "name": "V%d" % i})
	GameConfig.fief_configs = l
	var S := GameSimulation.new()
	S.setup_custom_world(GameConfig)
	VB.sim = S
	var W: WorldMap = S.world
	var m: PackedByteArray = W.forets()
	_assert(Foret.existent(W) and m.size() - m.count(0) < W.width * W.height / 3, "There are woods, and room between them")
	var mal: int = 0
	for i in range(m.size()):
		if m[i] > 0 and not Foret.SEUILS.has(W.terrain_type[i]):
			mal += 1
	_assert(mal == 0, "No tree in the water, on a road or a mountain")
	var copie := WorldMap.new()
	copie.from_dict(W.to_dict())
	_assert(copie.forets() == m, "The same woods for the other players and after a save")
	var bois: int = 0
	var au_bois: int = 0
	var pommes: int = 0
	for r in S.resources:
		var pres: bool = Foret.pres(W, Vector2(r.x + 16.0, r.y + 16.0))
		if r.appearance == 2:
			bois += 1
			au_bois += int(pres)
		elif r.appearance == 1:
			pommes += int(pres)
	_assert(au_bois * 10 >= bois * 8 and pommes <= 2, "Wood is gathered by the woods (%d/%d), apples elsewhere (%d)" % [au_bois, bois, pommes])
	var F: ForetRendu = ForetRendu.creer(S, ImageTexture.create_from_image(Image.create(2160, 384, false, Image.FORMAT_RGBA8)))
	_assert(F != null and F.pieds.size() > 200 and F._coupes.size() >= bois, "The trees are planted, the wood to gather has its logs")
	# a house in the heart of a wood: its trees are felled, then grow again
	var coeur: int = 0
	for i in range(F.pieds.size()):
		if F.debout[i] == 1 and F._dans(Rect2(F.pieds[i] - Vector2(60, 60), Vector2(120, 120))).size() > F._dans(Rect2(F.pieds[coeur] - Vector2(60, 60), Vector2(120, 120))).size():
			coeur = i
	var avant: PackedByteArray = F.debout.duplicate()
	var h: VendettaBuilding = S.houses[0]
	h.set_type_batiment(0)
	h.width = int(GameDB.buildings[0].width)
	h.height = int(GameDB.buildings[0].height)
	h.x = int(F.pieds[coeur].x) - h.width / 2
	h.y = int(F.pieds[coeur].y) - h.height / 2
	h.max_hp = 100
	h.hp = 100.0
	h.built = true
	_assert(S.ai.batissable(0, 0, h.x, h.y), "A wood does not forbid to build")
	F._regarder(S)
	var dessus: int = 0
	for i in F._dans(Rect2(h.x, h.y, h.width, h.height)):
		dessus += F.debout[i]
	_assert(dessus == 0 and F.debout.count(1) < avant.count(1), "The trees are felled where a house stands")
	h.hp = 0.0
	h.built = false
	F._regarder(S)
	_assert(F.debout == avant, "They grow again once it is gone")
	# somebody behind a tree is seen through that one only
	var p: VendettaCharacter = S.characters[1]
	while F.debout[coeur] == 0 or F.genres[coeur] >= ForetRendu.BUISSONS[0]:
		coeur += 1
	var pos: Vector2 = F.pieds[coeur] - Vector2(p.width * 0.5, p.height + 14.0)
	var gens: Array[Dictionary] = [{"pied": pos.y + p.height, "obj": p, "pos": pos}]
	_assert(F.devant(gens).size() == 1, "One tree hides who walks behind it")
	S.evenement = {}
	_assert(ForetRendu.creer(S, F.texture) == null, "No forest in the campaigns")
	for b in F.bandes:
		b.free()


func _test_lumieres() -> void:
	print("[5a6b] The lights of the night...")
	var sans: Array = []
	var dehors: Array = []
	var devant: Array = []   # a lamp over a window or the door
	var h := VendettaBuilding.new()
	for i in range(GameDB.buildings.size()):
		var bd: Dictionary = GameDB.buildings[i]
		h.set_type_batiment(i)
		h.built = true
		h.hp = 100.0
		h.max_hp = 100
		h.stock = 5.0
		var pts: Array = LumieresRendu.points(h)
		if pts.is_empty() and not Phares.est(i):
			sans.append(bd["name"])
		for p in pts:
			var v: Vector2 = p[1]
			if not LumieresRendu.SORTES.has(p[0]) or not Rect2(0, 0, h.width, h.height).grow(1.0).has_point(v):
				dehors.append(bd["name"])
		var r: Dictionary = LumieresRendu._releve(h)
		if not r.is_empty() and not (r["facade"] as Dictionary).is_empty() and not LumieresRendu.PLACES.has(str(bd["image"])):
			for b: Vector2i in r["facade"]["baies"]:
				for k in range(2):
					var x: float = (pts[k][1] as Vector2).x * r["taille"].x / h.width
					if x > b.x and x < b.y:
						devant.append(bd["name"])
	_assert(sans.is_empty(), "Every building has something that gives light %s" % [sans])
	_assert(dehors.is_empty(), "...on it %s" % [dehors])
	_assert(devant.is_empty(), "...never before a door or a window %s" % [devant])
	_assert(LumieresRendu.eclaire(h), "A finished building is lit")
	h.built = false
	_assert(not LumieresRendu.eclaire(h), "Not one under construction")
	var noirs: Array = []
	for pd in GameDB.peoples:
		if (LumieresRendu.CHATEAUX.get(str(pd["image"]), []) as Array).is_empty():
			noirs.append(pd["image"])
	_assert(noirs.is_empty(), "Every castle has its lights %s" % [noirs])
	var a: bool = true
	for k in range(200):
		a = a and LumieresRendu.allume(k, 0.0) == 0.0 and LumieresRendu.allume(k, 1.0) == 1.0
	_assert(a, "All out by day, all lit in the middle of the night")


func _test_nuit() -> void:
	print("[5a6] The night...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 128
	GameConfig.world_height = 128
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	var v: VendettaCharacter = sim.characters[2]
	v.changer_race_personnage(0)   # an undead may be drawn, and they see at night
	var ennemi: VendettaCharacter = null
	for c in sim.characters:
		if c.team_id != v.team_id:
			ennemi = c
			break
	var maison: VendettaBuilding = sim.houses[v.id]
	maison.creer(int(v.x) + 80, int(v.y), 0, v.id)
	maison.set_vie(float(maison.max_hp))
	maison.built = true
	v.ai_pacific = true
	v.set_argent(0.0)
	v.action = 0

	sim.heures = 12
	_assert(not Nuit.ia(sim, v) and Nuit.obscurite(sim) == 0.0 and Nuit.vue(sim, v, 100.0) == 100.0, "Nothing changes by day")
	sim.heures = 1
	sim.minutes = 0.0
	_assert(Nuit.obscurite(sim) == 1.0 and Nuit.vue(sim, v, 100.0) < 100.0, "At night it is dark, they see less far")
	_assert(Nuit.ia(sim, v) and v.action == 101 and v.target_house_id == v.id, "The villager goes home (action %d)" % v.action)
	v.action = 0
	v.ai_pacific = false
	_assert(not Nuit.ia(sim, v), "The fighters keep watch")
	v.ai_pacific = true
	v.attaquer_perso(ennemi.id)
	_assert(v.is_in_combat() and not Nuit.ia(sim, v), "Nobody leaves a fight to go to bed")
	v.arreter()
	maison.hp = maison.max_hp * 0.5
	_assert(not Nuit.ia(sim, v), "A damaged house is repaired, even at night")
	maison.set_vie(float(maison.max_hp))
	sim.characters[0].is_ai = true
	sim.characters[0].ai_pacific = true
	_assert(not Nuit.ia(sim, sim.characters[0]), "The player's hero is never sent to bed")

	# the evening, with a tavern
	var type_taverne: int = -1
	for i in range(GameDB.buildings.size()):
		if bool(GameDB.buildings[i].get("is_shop", false)) and int(GameDB.buildings[i].get("crafted_resource", -1)) == 10:
			type_taverne = i
			break
	var hote: VendettaCharacter = sim.characters[3]
	var taverne: VendettaBuilding = sim.houses[hote.id]
	taverne.creer(int(v.x) - 120, int(v.y), type_taverne, hote.id)
	taverne.set_vie(float(taverne.max_hp))
	taverne.built = true
	taverne.set_stock(10.0)
	_assert(hote.fief_id == v.fief_id and Nuit.est_taverne(sim, hote.id) and not Nuit.est_taverne(sim, v.id), "The tavern is open")
	sim.heures = 22
	v.in_own_house = false
	v.action = 0
	v.set_moral(0.0)
	Nuit.ia(sim, v)
	_assert(v.action == 101, "Without money the evening is spent at home")
	v.action = 0
	v.set_argent(1000.0)
	Nuit.ia(sim, v)
	_assert(v.action == 201 and v.target_house_id == hote.id, "With money, in the tavern (action %d)" % v.action)
	v.action = 0
	v.in_other_house = true
	var caisse: float = taverne.gold
	for _i in range(60):
		Nuit.ia(sim, v)
	_assert(taverne.gold > caisse and v.get_argent() < 1000.0 and v.action == 0, "They drink, the tavern earns money")
	_assert(int(Nuit.occupants(sim).get(hote.id, 0)) >= 1, "The tavern is lit")
	sim.heures = 0
	Nuit.ia(sim, v)
	_assert(v.action == 101, "At midnight they go home")

	# the undead: same blow, by day then by night
	var mort: VendettaCharacter = ennemi
	mort.race_idx = 22
	_assert(Nuit.vue(sim, mort, 100.0) == 100.0, "The undead see in the dark")
	_assert(Nuit.coef_attaque(sim, mort) > 1.0 and Nuit.coef_attaque(sim, v) == 1.0, "Only the undead are stronger")
	var degats: Array[float] = []
	for heure in [12, 1]:
		sim.heures = heure
		var total: float = 0.0
		for _i in range(300):
			mort.attack = 12.0
			v.hp = float(v.get_max_vie())
			v.defense = 10.0
			sim.combat.perso_attaquer_perso(mort, v, false)
			total += float(v.get_max_vie()) - v.hp
		degats.append(total)
	_assert(degats[1] > degats[0] * 1.1, "They hurt more at night (%d, %d)" % [degats[0], degats[1]])
	# the scenarios have no world events: their nights stay as they were
	sim.evenement = {}
	_assert(not Nuit.active(sim) and Nuit.obscurite(sim) == 0.0 and not Nuit.ia(sim, v), "The scenarios are unchanged")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## Seasons and weather: slow crops in winter, rain against the fires
func _test_saisons() -> void:
	print("[5a7] Seasons and weather...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 128
	GameConfig.world_height = 128
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	var annonces: Array[String] = []
	sim.evenement_annonce.connect(func(a: Dictionary) -> void:
		annonces.append(str(a["cle"]))
		var t: Array[String] = EvenementsMonde.textes(a)
		_assert(t[0] != "" and t[1] != "", "The announcement %s has its words" % a["cle"]))
	var hz: int = sim.speed_hz
	var saison: int = int(Saisons.DUREE_SAISON) * hz

	_assert(Saisons.saison(sim) == Saisons.PRINTEMPS and Saisons.neige(sim) == 0.0 and Saisons.pluie(sim) == 0.0, "The game starts in a dry spring, without snow")
	Saisons.actualiser(sim)
	_assert(annonces.is_empty(), "Nothing to announce at the start")
	var vues: Array[int] = []
	for i in range(5):
		sim.duree_partie = saison * i + saison / 2
		vues.append(Saisons.saison(sim))
	_assert(vues == [0, 1, 2, 3, 0], "The four seasons follow each other (%s)" % str(vues))
	sim.duree_partie = saison * 3 + 5
	Saisons.actualiser(sim)
	sim.duree_partie += 10
	Saisons.actualiser(sim)
	_assert(annonces == ["saison_3"], "Winter is announced, once (%s)" % str(annonces))
	sim.duree_partie = saison * 3 + saison / 2
	_assert(Saisons.neige(sim) == 1.0, "The ground is white")
	_assert(Saisons.coef_recolte(sim, 7) < 1.0 and Saisons.coef_recolte(sim, 2) == 1.0, "Wheat grows slowly in winter, wood does not mind")

	# what a farmer really gathers
	var v: VendettaCharacter = sim.characters[2]
	var gains: Array[float] = []
	for t in [saison, saison * 3 + saison / 2]:
		sim.duree_partie = t
		v.set_ressource(7, 0.0)
		v.action = VendettaCharacter.ACTION_GATHER
		v.recolter_ressources(7, sim.houses[v.id])
		gains.append(v.get_ressource(7))
	_assert(gains[0] > 0.0 and is_equal_approx(gains[1], gains[0] * Saisons.rendement(Saisons.HIVER)), "The farmer gathers less (%s)" % str(gains))
	v.arreter()

	# the weather: a wet and a dry moment of the first year
	var pluie: int = -1
	var sec: int = -1
	var averses: int = 0
	var periode: float = Saisons.DUREE_METEO * hz
	for i in range(1, 200):
		sim.duree_partie = int((i + 0.5) * periode)
		if Saisons.pluie(sim) == 1.0:
			averses += 1
			pluie = sim.duree_partie
		else:
			sec = sim.duree_partie
	_assert(averses > 30 and averses < 120, "It rains now and then (%d of 199)" % averses)
	var h: VendettaBuilding = sim.houses[v.id]
	h.creer(int(v.x) + 80, int(v.y), 0, v.id)
	h.set_vie(float(h.max_hp))
	sim.duree_partie = sec
	Saisons.actualiser(sim)
	_assert(not Saisons.brule(h) and h.hp == h.max_hp, "A sound house does not burn")
	h.set_vie(h.max_hp * 0.4)
	Saisons.actualiser(sim)
	_assert(Saisons.brule(h) and h.hp < h.max_hp * 0.4, "A badly damaged house burns and loses life")
	for _i in range(2000):
		Saisons.actualiser(sim)
	_assert(is_equal_approx(h.hp, h.max_hp * Saisons.RESTE_FEU) and h.is_visible(), "The fire alone does not destroy it")
	sim.duree_partie = pluie
	h.set_vie(h.max_hp * 0.4)
	var vie: float = h.hp
	Saisons.actualiser(sim)
	_assert(not Saisons.brule(h) and h.hp == vie, "The rain puts the fire out")
	sim.duree_partie = sec
	Saisons.actualiser(sim)
	_assert(not Saisons.brule(h) and h.hp == vie, "It stays out after the rain")

	# saves and network play find the same weather
	sim.duree_partie = pluie
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false), "A world with seasons loads")
	_assert(Saisons.pluie(copie) == Saisons.pluie(sim) and Saisons.nom(copie) == Saisons.nom(sim) and copie.houses[v.id].eteinte, "A save keeps the weather and the fires")
	VB.sim = sim
	var hote := Replication.Hote.new(sim)
	var client := Replication.Client.new(GameSimulation.new())
	client.initialiser(bytes_to_var(var_to_bytes(hote.complet())), 0)
	_assert(Saisons.pluie(client.sim) == Saisons.pluie(sim) and client.sim.houses[v.id].eteinte, "The clients see the same weather")
	VB.sim = sim

	sim.duree_partie = sec
	sim.combat.perso_attaquer_batiment(sim.characters[9], h, v)
	_assert(Saisons.brule(h), "A new blow lights it again")
	# no seasons in the scenarios
	sim.evenement = {}
	sim.duree_partie = saison * 3 + saison / 2
	vie = h.hp
	Saisons.actualiser(sim)
	_assert(Saisons.neige(sim) == 0.0 and Saisons.coef_recolte(sim, 7) == 1.0 and h.hp == vie, "The scenarios are unchanged")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## "Mode auto" of a hero without a chosen IA: the one of its race
func _test_mode_auto() -> void:
	print("[5a8] Auto mode...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 128
	GameConfig.world_height = 128
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	for r in GameDB.races:
		if bool(r.get("playable", false)):
			_assert(AIScript.charger_ia(str(r.get("ia_default", ""))) >= 0, "The race %s has its IA (%s)" % [r.get("name_m", r.get("name", "")), r.get("ia_default", "")])
	var p: VendettaCharacter = sim.characters[sim.nopersos[0]]
	p.joueur = GameSimulation.PLAYER_ID
	p.choose_ai = false
	p.choose_ai_script = false
	p.is_ai = false
	p.changer_race_personnage(1)
	p.choose_ai = false
	_assert(p.ia_par_defaut() == "Forgeron.ia", "A dwarf plays the blacksmith (%s)" % p.ia_par_defaut())
	sim.cmd_perso_definir_ia(p.id, true)
	sim.lire_commandes()
	_assert(p.is_ai and not p.choose_ai, "The key starts the auto mode, the hero's file is unchanged")
	for _i in range(20):
		sim.ai.comportement_ia_persos(p.id)
	_assert(p.action != 0 or sim.ai.batiment_a_construire[p.id] >= 0 or sim.houses[p.id].is_visible(), "The hero finds something to do (action %d)" % p.action)

	# its house and its objects are safe
	var h: VendettaBuilding = sim.houses[p.id]
	h.creer(int(p.x) + 80, int(p.y), 7, p.id)
	h.set_vie(float(h.max_hp))
	p.set_argent(5000.0)
	for i in range(GameDB.resources.size()):
		p.set_ressource(i, 20.0)
	sim.ai.batiment_a_construire[p.id] = 20
	for _i in range(300):
		p.action = 0
		sim.ai.comportement_ia_persos(p.id)
	_assert(h.is_visible() and h.building_type == 7, "The auto mode keeps the player's house")
	h.par_ia = true
	var copie := VendettaBuilding.new()
	copie.from_dict(h.to_dict())
	_assert(copie.par_ia, "A save remembers who built the house")
	h.creer(h.x, h.y, 7, p.id)
	_assert(not h.par_ia, "A house the player builds is the player's again")

	sim.cmd_perso_definir_ia(p.id, false)
	sim.lire_commandes()
	_assert(not p.is_ai, "The key again gives the hero back")
	p.ai_file = "Archer.ia"
	p.choose_ai = true
	_assert(p.ia_par_defaut() == "", "An IA chosen in the menu comes first")
	var v: VendettaCharacter = sim.characters[3]
	v.choose_ai = false
	_assert(v.ia_par_defaut() == "", "Only the heroes have a default one")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## Fishing: the schools, the hut, the fishermen, and nothing without water
## The animals, the jetties and the boats (VieEau)
func _verifier_vie_eau(sim: GameSimulation) -> void:
	var W: WorldMap = sim.world
	var vie: VieEau = VieEau.creer(W)
	_assert(vie != null and not vie.spots.is_empty(), "The waters are lived in")
	_assert(vie.spots.all(func(s: Dictionary) -> bool:
		var i: int = int(s["pos"].y / W.tile_h) * W.width + int(s["pos"].x / W.tile_w)
		return W.terrain_type[i] == WorldMap.T_EAU and s["rayon"] > 0.0), "Animals live well inside the water")
	var types_avant: PackedInt32Array = W.terrain_type.duplicate()
	W.terrain_type.fill(WorldMap.T_PLAINE)
	W.oublier_eaux()
	var hutte := VendettaBuilding.new()
	hutte.id = 3
	hutte.x = 30 * W.tile_w
	hutte.y = 30 * W.tile_h
	hutte.width = 64
	hutte.height = 64
	_assert(vie._ponton(hutte)["dir"] == Vector2i.ZERO, "No jetty without water")
	for y in range(20, 45):   # a lake on the right of the hut
		for x in range(38, 55):
			W.terrain_type[y * W.width + x] = WorldMap.T_EAU
	W.oublier_eaux()
	hutte.x += 16
	var p: Dictionary = vie._ponton(hutte)
	_assert(p["dir"] == Vector2i.RIGHT and p["x"] == 37, "The jetty goes out from the nearest shore: %s" % [p])
	# boats: only the owner of a hut, hero or not, in the water next to it
	for y in range(20, 30):   # another lake, further
		for x in range(5, 12):
			W.terrain_type[y * W.width + x] = WorldMap.T_EAU
	W.oublier_eaux()
	var pecheur: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.joueur == 0 and c.alive and not c.is_summon and not c.effective_flying())[0]
	var garde: Array = [pecheur.x, pecheur.y, pecheur.in_own_castle, pecheur.in_own_house, pecheur.joueur, pecheur.max_step_len]
	var maison: VendettaBuilding = sim.houses[pecheur.id]
	pecheur.in_own_castle = false
	pecheur.in_own_house = false
	hutte.id = pecheur.id
	hutte.building_type = int(GameDB.building_id_map[Peche.PECHERIE])
	hutte.hp = 100.0
	hutte.built = true
	var dans := func(x: int, y: int) -> bool:
		pecheur.x = x * W.tile_w
		pecheur.y = y * W.tile_h
		return W.barques().en_barque(sim, pecheur)
	var pas := func(x: int, y: int) -> int:   # the length of a step there
		dans.call(x, y)
		pecheur.bonus_move = 8
		pecheur.vitality = 1.0
		pecheur.max_step_len = 16
		pecheur.step_len_tmp = 1000
		pecheur.calculer_longueur_pas()
		return pecheur.step_len
	var a_pied: int = pas.call(25, 40)
	var a_la_nage: int = pas.call(45, 30)
	_assert(a_la_nage < a_pied, "Swimming is slow (%d, %d on land)" % [a_la_nage, a_pied])
	_assert(not dans.call(45, 30), "Without a hut: swims")
	sim.houses[pecheur.id] = hutte
	_assert(dans.call(45, 30), "With a hut: a boat in its lake")
	pecheur.temp_effects.clear()
	_assert(pas.call(45, 30) == a_pied and pecheur.temp_effects.is_empty(), "A boat goes faster than a swimmer, and keeps dry")
	_assert(not dans.call(8, 25) and pas.call(8, 25) == a_la_nage, "...but not in another lake")
	_assert(not dans.call(25, 40), "...nor on land")
	var B: Barques = W.barques()
	var bord := Vector2(38 * W.tile_w, 32 * W.tile_h)   # the lake starts there, on the right
	_assert(B.immersion(bord - Vector2(1, 0), 8.0) == 0.0 and B.immersion(bord + Vector2(6, 0), 8.0) == 0.0, "Dry on the grass and on the bank")
	var peu: float = B.immersion(bord + Vector2(20, 0), 8.0)
	_assert(peu > 0.0 and peu < 1.0 and B.immersion(bord + Vector2(40, 0), 8.0) == 1.0, "Deeper and deeper away from it (%.2f)" % peu)
	_assert(not B.en_barque(sim, pecheur, bord + Vector2(12, 0)) and B.en_barque(sim, pecheur, bord + Vector2(26, 0)), "No boat against the bank")
	pecheur.joueur = 1
	_assert(dans.call(45, 30) and not dans.call(8, 25), "The same for a hero")
	hutte.built = false
	_assert(not dans.call(45, 30), "Not before the hut is built")
	sim.houses[pecheur.id] = maison
	pecheur.x = garde[0]
	pecheur.y = garde[1]
	pecheur.in_own_castle = garde[2]
	pecheur.in_own_house = garde[3]
	pecheur.joueur = garde[4]
	pecheur.temp_effects.clear()
	pecheur.step_len_tmp = 0
	pecheur.max_step_len = garde[5]
	pecheur.actualiser_bonus()
	pecheur.calculer_vitalite()
	W.terrain_type = types_avant
	W.oublier_eaux()


## The sea: its depth, and what floats on it
func _verifier_mer(sim: GameSimulation) -> void:
	var W: WorldMap = sim.world
	var d: PackedInt32Array = TerrainMZ._profondeurs(W)
	var juste: bool = true
	for i in range(d.size()):
		juste = juste and (d[i] == 0) == (W.terrain_type[i] != WorldMap.T_EAU)
		if i % W.width > 0:
			juste = juste and absi(d[i] - d[i - 1]) <= 3
	_assert(juste, "Depth: 0 on the land only, one cell per step at most")
	var mz: TerrainMZ = TerrainMZ.creer()
	if mz == null:
		return   # without the RPG Maker MZ sheets
	var sur := func(r: Rect2, types: Array) -> bool:   # the middle of the drawing, mirrored or not
		var c := Vector2(r.position.x + absf(r.size.x) * 0.5, r.position.y + r.size.y * 0.5)
		return types.has(W.terrain_type[int(c.y / W.tile_h) * W.width + int(c.x / W.tile_w)])
	var bien: bool = true
	for n in mz._creer_decors(W, mz._types_visuels(W), d):
		for r in n.cibles:
			var c: Vector2 = r.position + r.size.abs() * 0.5
			var k: int = int(c.y / W.tile_h) * W.width + int(c.x / W.tile_w)
			bien = bien and (W.terrain_type[k] != WorldMap.T_EAU or d[k] <= (TerrainMZ.NENUPHAR_MAX + 1.0) * 3.0)
		n.free()
	_assert(bien, "Lily pads stay near the shore")
	for n in VieEau.rives(W, d):
		for r in n.cibles:
			var c: Vector2 = r.position + Vector2(absf(r.size.x) * 0.5, r.size.y * 0.7)
			bien = bien and d[clampi(int(c.y / W.tile_h), 0, W.height - 1) * W.width + int(c.x / W.tile_w)] <= 4
		n.free()
	_assert(bien, "Stones lie along the shores")
	_verifier_vie_eau(sim)
	var pics: Node2D = mz._creer_montagnes(W, mz._types_visuels(W))
	_assert((pics.pics as Array).all(func(r: Rect2) -> bool: return sur.call(r, [WorldMap.T_MONTAGNE])), "The peaks stand on the mountains")
	pics.free()
	_assert(TerrainMZ._miroir(Rect2(10, 0, 4, 4)).position.x == 10.0, "A mirrored drawing stays in place")


func _test_grimoire() -> void:
	print("[5a12] The spells of the four schools...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 60
	GameConfig.world_height = 60
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	GameConfig.starting_age = 4
	var royaumes: Array[Dictionary] = [{"people_idx": 0, "team_id": 1, "citizens": 6, "name": "A"}, {"people_idx": 0, "team_id": 2, "citizens": 14, "name": "B"}]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	sim.speed_hz = 10
	# the chain: vellum from the scriptorium, spells from the schools
	var sorts: Array = range(Alliages.premier, GameDB.objects.size()).filter(func(o: int) -> bool: return GameDB.objects[o].has("magie") and not GameDB.objects[o]["magie"]["genre"] in Techniques.GENRES)
	_assert(sorts.size() == 20, "Twenty spells")
	var faits: Array = []
	for id: String in Grimoire.ECOLES:
		var b: Dictionary = GameDB.buildings[int(GameDB.building_id_map[id])]
		faits.append_array(b["crafted_objects"])
		_assert(Alliages.a_part(int(GameDB.building_id_map[id])) and not Alliages.est_atelier(int(GameDB.building_id_map[id])), "%s: a school" % id)
	for o: int in sorts:
		var od: Dictionary = GameDB.objects[o]
		_assert(faits.count(o) == 1 and int((od["price_resources"] as Dictionary).get(Grimoire.VELIN, 0)) > 0, "%s: made in one school, of vellum" % od["name"])
		_assert(float(od["cost_magic"]) > 0.0 and int(od["cooldown"]) > 0 and Grimoire.fiche(od).size() > 0 or od["magie"]["genre"] == "invocation", "%s: costs magic, has a card" % od["name"])
	_assert(not faits.any(func(o: int) -> bool: return Grimoire.effets.values().has(o)), "The effects are not goods")
	var scr: Dictionary = GameDB.buildings[int(GameDB.building_id_map[Grimoire.SCRIPTORIUM])]
	_assert(int(scr["crafted_resource"]) == Grimoire.VELIN and Alliages.matieres(Grimoire.VELIN).size() == 3 and Alliages.est_materiau(Grimoire.VELIN), "The scriptorium makes the vellum of three things")
	_assert(not Alliages.matieres(Grimoire.VELIN).any(func(m: Array) -> bool: return (scr["price_resources"] as Dictionary).has(m[0])), "... and is not built with them")
	for f: String in [Grimoire.IA_COPISTE, Grimoire.IA_ENCHANTEUR]:
		_assert(GameDB.ai_player_list.has(f), "%s is offered" % f)

	var nous: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)
	var eux: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 1)
	# those on foot first: roots, quakes and flames let who flies go
	eux = eux.filter(func(c: VendettaCharacter) -> bool: return not c.get_volant()) + eux.filter(func(c: VendettaCharacter) -> bool: return c.get_volant())
	var a: VendettaCharacter = nous[0]
	var ami: VendettaCharacter = nous[1]
	var c0 := Vector2.ZERO
	for r in sim.resources:   # a treant wants a tree
		if r.appearance == 1 or r.appearance == 2:
			c0 = Vector2(r.x + 50, r.y)
			break
	var pret := func() -> void:
		sim.sorts = []
		sim.corps = []
		for c: VendettaCharacter in sim.characters:
			if c.is_summon:
				if c.is_alive():
					c.set_vivant(false)
				continue
			if not c.is_alive():
				c.set_vivant(true)
			c.is_ai = false
			c.arreter()
			c.set_visible(false)
			c.temp_effects.clear()
			c.entrave_fin = 0
			c.actualiser_bonus()
			c.max_hp = ceili(90.0 / c.coef_race_hp)   # citizens may be of a frailer people
			c.actualiser_bonus()
			c.hp = 80
			c.defense = 0
			c.attack = c.get_max_attaque()
		for k in range(6):
			var q: VendettaCharacter = ([a, ami] + eux)[k]
			q.set_visible(true)
			q.width = mini(q.width, 32)   # nor giants
			q.height = mini(q.height, 32)
			q.in_own_house = false
			q.in_own_castle = false
			q.x = int(c0.x) + [0, -30, 60, 72, 84, 96][k]
			q.y = int(c0.y) + (k % 3) * 18
			q.dir_x = q.x
			q.dir_y = q.y
	var num := func(en: String) -> int:
		for k in range(Alliages.LISTE.size()):
			if Alliages.LISTE[k]["en"] == en:
				return Alliages.premier + k
		return -1
	var lance := func(p: VendettaCharacter, en: String) -> bool:
		var od: Dictionary = GameDB.objects[num.call(en)]
		if not Sorts.utilisable(sim, p, od):
			return false
		Grimoire.lancer(sim, p, num.call(en))
		return true
	var passe := func(ticks: int) -> void:
		for _t in range(ticks):
			sim.duree_partie += 1
			Grimoire.actualiser(sim)
			sim.deplacer_persos()
	var perdu := func(k: int) -> float: return 80.0 - eux[k].hp

	pret.call()
	# through the bag: never spent, costs magic
	var cercle: int = num.call("Healing circle")
	a.inventory.assign(range(32).map(func(_i: int) -> Dictionary: return {"obj_idx": -1, "qty": 0}))
	a.objet_ajouter_inventaire(cercle, true)
	a.magic = a.get_max_magie()
	var magie: float = a.magic
	for i in range(a.inventory.size()):
		if a._inv_actif(i):
			a.objet_equiper(i)
			break
	sim.capacities.gestion_utilisation_speciale()
	_assert(sim.sorts.size() == 1 and a.objet_nombre_type(cercle) == 1 and is_equal_approx(magie - a.magic, float(GameDB.objects[cercle]["cost_magic"])), "Cast from the bag, kept, paid in magic")
	passe.call(40)
	_assert(ami.hp > 80.0, "The circle heals who stands in it")
	passe.call(80)
	_assert(sim.sorts.is_empty(), "... then fades")
	pret.call()
	_assert(not lance.call(a, "Purification"), "Nobody to purify")
	ami.entrave_fin = sim.duree_partie + 500
	_assert(lance.call(a, "Purification") and not Sorts.retenu(sim, ami), "Purification frees")
	pret.call()
	lance.call(a, "War banner")
	passe.call(1)
	_assert(Grimoire.a_effet(ami, "galvanise"), "The banner strengthens")
	pret.call()
	lance.call(a, "Life bond")
	a.set_vie(a.hp - Grimoire.amortir(sim, a, 20.0))
	_assert(is_equal_approx(a.hp, 70.0) and is_equal_approx(ami.hp, 70.0), "The bond shares")
	pret.call()
	lance.call(a, "Rune shield")
	_assert(Grimoire.amortir(sim, a, 10.0) == 0.0 and Grimoire.amortir(sim, a, 500.0) > 400.0, "The shield takes so much, no more")
	passe.call(2)
	_assert(sim.sorts.is_empty(), "... and breaks")
	pret.call()
	lance.call(a, "Mirror")
	lance.call(eux[0], "Life drain")
	_assert(a.hp == 80.0 and eux[0].hp < 80.0, "The mirror sends back")
	pret.call()
	lance.call(a, "Curse")
	_assert(Grimoire.maudit(eux[0]), "Cursed")
	eux[0].hp = 10.0
	Grimoire._soigner(sim, eux[0], 5.0)
	_assert(eux[0].hp == 10.0, "... and beyond healing")
	pret.call()
	lance.call(a, "Leaping lightning")
	_assert(range(4).all(func(k: int) -> bool: return perdu.call(k) > 0.0), "The lightning strikes four")
	pret.call()
	lance.call(a, "Roots")
	_assert(perdu.call(0) > 0.0 and Sorts.retenu(sim, eux[0]) and Sorts.retenu(sim, eux[1]), "The roots hold a group")
	pret.call()
	lance.call(a, "Wall of flames")
	passe.call(20)
	_assert(perdu.call(0) > 0.0 and a.hp == 80.0, "The flames burn enemies only")
	pret.call()
	lance.call(a, "Wall of ice")
	var z: Dictionary = sim.sorts[0]
	var mur := [Vector2(z["x"], z["y"]), Vector2(z["x2"], z["y2"])]
	var pied: Vector2 = Sorts._pieds(eux[0])
	var de := Vector2(eux[0].x, eux[0].y)
	eux[0].x = a.x   # one big step through
	eux[0].y = a.y
	Grimoire.buter(eux[0], de, Grimoire.murs(sim))
	_assert(Geometry2D.segment_intersects_segment(pied, Sorts._pieds(eux[0]), mur[0], mur[1]) == null, "Nobody walks through the ice")
	pret.call()
	lance.call(a, "Earthquake")
	_assert(perdu.call(0) > 0.0 and Grimoire.a_effet(eux[0], "ebranle") and ami.hp == 80.0, "The earth shakes")
	pret.call()
	lance.call(a, "Blizzard")
	passe.call(35)
	_assert(perdu.call(0) > 0.0 and Sorts.givre(eux[0]) and Sorts.retenu(sim, eux[0]), "The blizzard freezes")
	pret.call()
	lance.call(a, "Black hole")
	var loin: float = eux[3].x - eux[0].x
	passe.call(25)
	_assert(eux[3].x - eux[0].x < loin and perdu.call(3) == 0.0, "The black hole draws in")
	passe.call(10)
	_assert(perdu.call(3) > 0.0, "... then bursts")
	pret.call()
	a.hp = 20.0
	lance.call(a, "Life drain")
	_assert(perdu.call(0) > 0.0 and is_equal_approx(a.hp - 20.0, perdu.call(0)), "The drain gives what it takes")
	pret.call()
	_assert(not lance.call(a, "Raise the fallen") and not lance.call(a, "Corpse explosion"), "Nobody has fallen yet")
	for k in range(4, 7):
		eux[k].set_visible(true)
		eux[k].x = eux[0].x
		eux[k].y = eux[0].y
		sim.combat.perso_tuer_perso(a, eux[k])
	_assert(sim.corps.size() == 3 and lance.call(a, "Corpse explosion") and perdu.call(0) > 0.0 and sim.corps.size() == 2, "A body blows up")
	_assert(lance.call(a, "Raise the fallen") and sim.corps.is_empty(), "The others rise")
	var appeles := func() -> int: return sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.is_summon and c.master_id == a.id and c.is_alive()).size()
	_assert(appeles.call() == 2, "... two of them")
	# saved in the middle, loaded, over at the same time
	var copie: Dictionary = JSON.parse_string(JSON.stringify({"sorts": sim.sorts}))
	Grimoire.charger(sim, copie["sorts"])
	_assert(sim.sorts.size() > 0 and sim.sorts.any(func(s: Dictionary) -> bool: return s["genre"] == "releve" and s["gens"][0] is int), "Saved and loaded")
	passe.call(610)
	_assert(appeles.call() == 0, "... for a minute")
	pret.call()
	_assert(lance.call(a, "Spectral pack") and appeles.call() == 3 and not lance.call(a, "Spectral pack"), "One pack of three")
	pret.call()
	_assert(lance.call(a, "Treant") and appeles.call() == 1, "A treant near a tree")
	pret.call()
	_assert(lance.call(a, "Phoenix") and appeles.call() == 1, "A phoenix")
	for fois in range(2):
		for c: VendettaCharacter in sim.characters:
			if c.is_summon and c.is_alive():
				c.set_vivant(false)
		passe.call(40)
		_assert(appeles.call() == 1 - fois, "It rises once from its ashes" if fois == 0 else "... and once only")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


func _test_techniques() -> void:
	print("[5a12] What warriors, rogues and engineers can do...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	# The scenarios keep the figures of VB
	Alliages.synchroniser(null)
	var vb: Array = [GameDB.objects[12]["bonus_attack"], GameDB.races[79]["coef_hp"], GameDB.objects[210]["attack_cooldown"]]
	GameConfig.use_premade_map = false
	GameConfig.world_width = 60
	GameConfig.world_height = 60
	GameConfig.resource_count = 4
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [{"people_idx": 0, "team_id": 1, "citizens": 4, "name": "A"}, {"people_idx": 0, "team_id": 2, "citizens": 6, "name": "B"}]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	sim.speed_hz = 10
	sim.evenement["prochain"] = 1 << 30
	_assert(int(GameDB.objects[12]["bonus_attack"]) == int(Equilibre.OBJETS[12]["bonus_attack"]) and int(vb[0]) == 4, "A better dagger in the custom worlds")
	# each comes from one of the three schools, costs energy, and is not built with what it is made of
	var appris: Array = range(Alliages.premier, GameDB.objects.size()).filter(func(o: int) -> bool: return GameDB.objects[o].has("magie") and GameDB.objects[o]["magie"]["genre"] in Techniques.GENRES)
	var faits: Array = []
	for id: String in Techniques.ECOLES:
		var b: Dictionary = GameDB.buildings[int(GameDB.building_id_map[id])]
		faits.append_array(b["crafted_objects"])
		_assert(Alliages.a_part(int(GameDB.building_id_map[id])) and GameDB.resolve_image("Batiments/" + str(b["image"])) != "", "%s: a building of its own, with its picture" % id)
		for o: int in b["crafted_objects"]:
			for r: int in GameDB.objects[o]["price_resources"]:
				_assert(not (b["price_resources"] as Dictionary).has(r), "%s: not built with what it uses" % id)
	_assert(appris.size() == 18, "Twelve techniques, six plans")
	for o: int in appris:
		var od: Dictionary = GameDB.objects[o]
		_assert(faits.count(o) == 1 and float(od["cost_energy"]) > 0.0 and float(od["cost_magic"]) == 0.0 and int(od["cooldown"]) > 0, "%s: costs energy" % od["name"])
		_assert(TechniquesRendu.GESTES.has(od["magie"]["genre"]) and Choregraphie.GESTES.has(TechniquesRendu.GESTES[od["magie"]["genre"]]), "%s: a gesture" % od["name"])
	for o in range(Alliages.premier, GameDB.objects.size()):
		var od: Dictionary = GameDB.objects[o]
		_assert(GameDB.resolve_image("Objets/" + str(od["image"])) != "", "%s: an icon" % od["name"])
		if od.get("propre", false):
			_assert(Panoplies.genre(o) != Panoplies.POING and GameDB.resolve_image("Apparences/Objets/Armes/" + str(od["image"])) != "", "%s: held in the hand" % od["name"])
	_assert(GameDB.ai_player_list.has(Techniques.IA_INSTRUCTEUR), "The instructor is offered")

	var a: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)[0]
	var ami: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)[1]
	var eux: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 1).slice(0, 4)
	var c0 := Vector2(900, 900)
	var mieux: int = -1
	for gx in range(300, 1500, 60):   # dry, even ground
		for gy in range(300, 1300, 60):
			var n: int = 0
			for k in range(49):
				var la := Vector2(gx + (k % 7 - 2) * 40, gy + (k / 7 - 3) * 30)
				n += 1 if sim.world.speed_coef_at(la.x, la.y) == 1.0 and sim.world.water_offset_at(la.x, la.y).y == 0 else 0
			for h in sim.castles:
				n -= 100 if Vector2(h.x - gx, h.y - gy).length() < 320.0 else 0
			if n > mieux:
				mieux = n
				c0 = Vector2(gx, gy)
	var pret := func(ecart: float = 60.0) -> void:
		sim.sorts = []
		sim.pieges = []
		for c: VendettaCharacter in sim.characters:
			if c.is_summon:
				if c.is_alive():
					c.set_vivant(false)
				continue
			if not c.is_alive():
				c.set_vivant(true)
			c.is_ai = false
			c.arreter()
			c.set_visible(false)
			c.temp_effects.clear()
			c.cooldowns.clear()
			c.entrave_fin = 0
			c.envol_fin = 0
			c.voile_fin = 0
			c.max_hp = 200
			c.actualiser_bonus()
			c.set_vie(100.0)
			c.defense = 0.0
			c.attack = 30.0
			c.energy = c.get_max_energie()
		for k in range(6):
			var q: VendettaCharacter = ([a, ami] + eux)[k]
			q.set_visible(true)
			q.flying = false
			q.width = mini(q.width, 32)
			q.height = mini(q.height, 32)
			q.x = int(c0.x) + int([0.0, -30.0, ecart, ecart + 12.0, ecart + 24.0, ecart + 36.0][k])
			q.y = int(c0.y) + (k % 3) * 18
			q.dir_x = q.x
			q.dir_y = q.y
	var num := func(en: String) -> int:
		for k in range(Alliages.LISTE.size()):
			if Alliages.LISTE[k]["en"] == en:
				return Alliages.premier + k
		return -1
	var lance := func(p: VendettaCharacter, en: String) -> bool:
		if not Sorts.utilisable(sim, p, GameDB.objects[num.call(en)]):
			return false
		Grimoire.lancer(sim, p, num.call(en))
		return true
	var passe := func(ticks: int) -> void:
		for _t in range(ticks):
			sim.step_tick()
	var perdu := func(k: int) -> float: return 100.0 - eux[k].hp

	# warriors
	pret.call(150.0)
	_assert(lance.call(a, "Charge") and sim.sorts.size() == 1, "They charge")
	passe.call(9)
	_assert(perdu.call(0) > 0.0 and Sorts.retenu(sim, eux[0]) and a.x > c0.x + 60.0, "... and slam into the opponent")
	pret.call()
	eux[0].is_ai = true
	lance.call(a, "War cry")
	_assert(eux[0].action == VendettaCharacter.ACTION_ATTACK_CHAR and eux[0].target_char_id == a.id and Grimoire.a_effet(a, "campe"), "The cry draws them")
	pret.call(24.0)
	lance.call(a, "Blade whirl")
	passe.call(32)
	_assert(perdu.call(0) > 10.0 and perdu.call(1) > 10.0 and ami.hp > 90.0 and sim.sorts.is_empty(), "The whirl strikes all round, for a while")
	pret.call()
	a.set_vie(20.0)
	lance.call(a, "Second wind")
	_assert(a.hp > 60.0, "A second wind")
	pret.call()
	var force: float = a.get_max_attaque()
	lance.call(a, "Rage")
	_assert(a.get_max_attaque() > force and not lance.call(a, "Rage"), "Rage, once at a time")
	pret.call()
	lance.call(a, "Shatter")
	_assert(perdu.call(0) > 0.0 and Sorts.retenu(sim, eux[0]), "The ground throws them down")

	# rogues
	pret.call(110.0)
	_assert(lance.call(a, "Shadow step") and a.x > eux[0].x and perdu.call(0) > 0.0, "Behind them in one step")
	pret.call()
	eux[0].attaquer_perso(a.id)
	lance.call(a, "Shadow veil")
	_assert(not a.is_attackable() and eux[0].action == 0 and not lance.call(a, "Shadow veil"), "Nobody finds them any more")
	_assert(Techniques.surprise(sim, a) == Techniques.SURPRISE and Techniques.surprise(sim, a) == 1.0 and a.is_attackable(), "One blow by surprise, and they are seen")
	passe.call(3)
	_assert(sim.sorts.is_empty(), "... the veil falls")
	pret.call()
	lance.call(a, "Shadow veil")
	passe.call(82)
	_assert(a.is_attackable() and a.voile_fin == 0, "It does not last")
	pret.call()
	lance.call(a, "Smoke bomb")
	passe.call(3)
	_assert(Grimoire.a_effet(eux[0], "aveugle") and not Grimoire.a_effet(ami, "aveugle"), "The smoke blinds the enemy only")
	pret.call(22.0)
	lance.call(a, "Poisoned blades")
	_assert(a.attack_cause_effects.has(201), "The blades carry poison")
	pret.call()
	lance.call(a, "Shuriken storm")
	_assert(range(4).all(func(k: int) -> bool: return perdu.call(k) > 0.0), "A star for each of them")
	pret.call(24.0)
	eux[0].set_vie(1000.0)
	eux[0].max_hp = 1000
	eux[0].actualiser_bonus()
	eux[0].set_vie(eux[0].get_max_vie())
	var plein: float = eux[0].hp
	a.attaquer_perso(eux[0].id)
	lance.call(a, "Execution")
	var coup: float = plein - eux[0].hp
	eux[0].defense = 0.0
	eux[0].set_vie(plein * 0.3)
	Grimoire.lancer(sim, a, num.call("Execution"))
	_assert(plein * 0.3 - eux[0].hp > coup * 1.8, "Far worse for who is nearly down")

	# engineers
	pret.call()
	lance.call(a, "Barricade")
	var z: Dictionary = sim.sorts[0]
	for q: VendettaCharacter in [eux[0], ami]:
		var de := Vector2(c0.x + 140.0, c0.y)
		q.x = int(a.x)
		q.y = int(a.y)
		Grimoire.buter(q, de, Grimoire.murs(sim))
	_assert(Geometry2D.segment_intersects_segment(Vector2(c0.x + 152.0, c0.y + 26.0), Sorts._pieds(eux[0]), Vector2(z["x"], z["y"]), Vector2(z["x2"], z["y2"])) == null and ami.x == a.x, "The enemy goes round the barricade, friends walk through")
	for en: String in ["Crossbow turret", "Flame turret", "Cannon turret", "Lightning coil"]:
		pret.call(70.0)
		_assert(lance.call(a, en), "%s is set up" % en)
		var t: VendettaCharacter = sim.get_character(int(sim.sorts[0]["cible"]))
		var ou := Vector2(t.x, t.y)
		eux[0].is_ai = false
		passe.call(60)
		_assert(Techniques.est_tourelle(t) and range(4).any(func(k: int) -> bool: return perdu.call(k) > 0.0) and ami.hp > 90.0, "%s shoots the enemy" % en)
		_assert(Vector2(t.x, t.y) == ou, "%s stays where it is" % en)
	pret.call(400.0)
	lance.call(a, "Guardian pylon")
	passe.call(12)
	_assert(Grimoire.a_effet(ami, "abrite") and not Grimoire.a_effet(eux[0], "abrite"), "The pylon shelters friends")
	for _k in range(4):
		lance.call(a, "Crossbow turret")
	var debout := func() -> int: return sim.characters.filter(func(c: VendettaCharacter) -> bool: return Techniques.est_tourelle(c) and c.is_alive()).size()
	_assert(debout.call() == Techniques.TOURELLES_MAX, "Three at once, no more")
	var copie: Dictionary = JSON.parse_string(JSON.stringify({"sorts": sim.sorts}))
	Grimoire.charger(sim, copie["sorts"])
	_assert(sim.sorts.size() == Techniques.TOURELLES_MAX, "Saved and loaded")
	passe.call(610)
	_assert(debout.call() == 0 and sim.sorts.is_empty(), "... for a minute")
	pret.call()
	Sorts.poser(sim, a, num.call("Net trap"))
	passe.call(16)
	eux[0].x = a.x
	eux[0].y = a.y
	eux[1].x = a.x + 20
	eux[1].y = a.y
	passe.call(1)
	_assert(Sorts.retenu(sim, eux[0]) and Sorts.retenu(sim, eux[1]), "The net holds those around")
	# back to the scenarios
	Alliages.synchroniser(null)
	_assert([GameDB.objects[12]["bonus_attack"], GameDB.races[79]["coef_hp"], GameDB.objects[210]["attack_cooldown"]] == vb, "The figures of VB are back")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


func _test_souffles() -> void:
	print("[5a11b] What the monsters breathe...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 60
	GameConfig.world_height = 60
	GameConfig.resource_count = 10
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [{"people_idx": 0, "team_id": 1, "citizens": 5, "name": "A"}, {"people_idx": 0, "team_id": 2, "citizens": 5, "name": "B"}, {"people_idx": 0, "team_id": 3, "citizens": 3, "name": "C"}]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	sim.speed_hz = 10
	var race := func(dossier: String) -> int:
		for r in range(GameDB.races.size()):
			if str(GameDB.races[r].get("appearance_path_m", "")).replace("\\", "/").get_file() == dossier:
				return r
		return -1
	var chef: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)[0]
	var ennemis: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 1)
	var tiers: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 2)[0]
	var placer := func(c: VendettaCharacter, x: float, y: float) -> void:
		c.arreter()
		c.set_visible(true)
		c.is_ai = false
		c.x = int(x)
		c.y = int(y)
		c.hp = 500.0
		c.defense = 0.0
	var appeler := func(dossier: String) -> VendettaCharacter:
		var m: VendettaCharacter = sim.characters[sim.capacities.creer_invocation(race.call(dossier), 1.0, chef.id, 45)]
		placer.call(m, 800, 800)
		return m
	# Every kind there is can be drawn, and leaves from somewhere
	for d: String in Souffles.LISTE:
		var e: Array = Souffles.LISTE[d]
		_assert(SoufflesRendu.POINTES.has(e[0]) if e[1] == Souffles.CHOC else SoufflesRendu.RANGS.has(e[0]), "The breath of %s has its picture" % d)
	for d: String in ["DragonsBleus", "GolemsdePierre", "Tempetes", "ElementauxdeTerreMajeur"]:
		_assert(not Souffles.don(appeler.call(d)).is_empty(), "%s can do more than strike" % d)
	_assert(Souffles.don(chef).is_empty(), "Not a hero")
	_assert(Replication.SCALAIRES.has("souffles"), "The clients see it")
	var frapper := func(m: VendettaCharacter) -> void:
		sim.souffles.clear()
		sim.duree_partie += 500
		m.action = VendettaCharacter.ACTION_ATTACK_CHAR
		m.target_char_id = ennemis[0].id
		Souffles.porter(sim, m, ennemis[0])
		_assert(sim.souffles.is_empty(), "The fight begins with plain blows")
		sim.duree_partie += int(Souffles.REPOS * 10)
		Souffles.porter(sim, m, ennemis[0])
		_assert(sim.souffles.size() == 1, "Then comes the breath")
		Souffles.porter(sim, m, ennemis[0])
		_assert(sim.souffles.size() == 1, "... once, then it rests")
	var passer := func(n: int) -> void:
		for i in range(n):
			sim.duree_partie += 1
			Souffles.actualiser(sim)
	var dragon: VendettaCharacter = appeler.call("DragonsBleus")
	var dx: float = dragon.width
	placer.call(ennemis[0], 800 + dx, 810)
	placer.call(ennemis[1], 830 + dx, 815)   # in the breath
	placer.call(ennemis[2], 700, 810)        # behind it
	placer.call(tiers, 835 + dx, 800)        # in it, but this war is not theirs
	frapper.call(dragon)
	passer.call(2)
	_assert(ennemis[1].hp == 500.0, "It draws breath first")
	passer.call(4)
	_assert(ennemis[1].hp < 500.0 and Sorts.givre(ennemis[1]) and Sorts.givre(ennemis[0]), "The blue dragon freezes those before it")
	_assert(ennemis[2].hp == 500.0 and tiers.hp == 500.0 and chef.is_alive(), "Nobody behind, nobody of another side")
	_assert(ennemis[0].hp == 500.0, "Its target has had the blow")
	passer.call(20)
	_assert(sim.souffles.is_empty(), "It ends")
	# Dead, or replaced by another: nothing more comes out
	placer.call(ennemis[1], 830 + dx, 815)
	frapper.call(dragon)
	dragon.spawn_gen += 1
	passer.call(8)
	_assert(ennemis[1].hp == 500.0 and sim.souffles.is_empty(), "Another in its place does not go on with it")
	dragon.set_vivant(false)
	var golem: VendettaCharacter = appeler.call("GolemsdePierre")
	placer.call(ennemis[0], 826, 800)
	placer.call(ennemis[1], 850, 812)
	placer.call(ennemis[2], 990, 800)
	frapper.call(golem)
	passer.call(6)
	_assert(ennemis[1].hp < 500.0 and ennemis[2].hp == 500.0, "The ground hurts round its target only")
	# Each monster has its attack sheet, 6 poses by 3 directions, as large on both sides
	for d in DirAccess.get_directories_at("res://assets/images/Persos/Monstres"):
		if not Souffles.LISTE.has(d.to_lower()):
			continue
		for f: String in GameDB.list_appearance_files("Persos/Monstres/" + d):
			var chemin: String = GameDB.resolve_image("Persos/Attaques/" + f.get_file())
			_assert(chemin != "", "%s has its attack sheet" % f)
			if chemin != "":
				var t: Texture2D = load(chemin)
				_assert(t.get_width() % 36 == 0 and t.get_height() % 9 == 0, "%s: 6 poses by 3, its middle in the middle" % f)
	VB.sim = vb_avant
	for k in avant:
		GameConfig.set(k, avant[k])


func _test_croissants() -> void:
	print("[5a11d] What a blow leaves in the air...")
	var composer := AppearanceComposer.new()
	Croissants.charger(composer)
	_assert(Croissants._tex != null and Croissants._tex.get_size() == Vector2(4 * Croissants.IMAGES, Croissants.ECLAT + 1) * Croissants.CASE, "The sheet of the crescents is whole")
	var justes: int = 0
	for d in range(16):
		for sens: int in [1, -1]:
			var p: Array = Croissants.pose(d * TAU / 16.0, sens)
			var base: Array = Croissants.BASES[p[0]]
			var u := Vector2.from_angle(int(base[0]) * TAU / 16.0)
			var vers: Vector2 = p[1] * u.x + p[2] * u.y
			var tourne: int = int(base[1]) * int(signf((p[1] as Vector2).cross(p[2])))
			if vers.distance_to(Vector2.from_angle(d * TAU / 16.0)) < 0.01 and tourne == sens:
				justes += 1
	_assert(justes == 32, "Sixteen directions, both ways round: %d of 32" % justes)
	_assert(Croissants.image(0.0) == 0 and Croissants.image(Croissants.DUREE) == -1, "A crescent begins and ends")
	_assert(Choregraphie.sens("taillade") == 1 and Choregraphie.sens("revers") == -1 and Choregraphie.sens("estoc") == 0, "A cut, the other way, a thrust")
	# ---- those struck are squeezed, those who die sink and crumble, then it is over
	var g := Gestes.new()
	var c := VendettaCharacter.new()
	c.alive = false
	_assert(g.corps(c, []) == [Vector2.ZERO, 0.0, Vector2.ONE], "Nobody strikes: nothing moves")
	g._reculs[c.get_instance_id()] = [0.0, Vector2.RIGHT]
	var k: Array = g.corps(c, [])
	_assert(k[0].x > 0.0 and k[2].y < 1.0 and k[2].x > 1.0, "Struck: pushed back and squashed")
	g.mourir(c)
	_assert(g.morts().size() == 1 and Gestes.etat_mort(g.morts()[0])[2] == 0.0, "Dying: still whole")
	g.avancer(Gestes.DUREE_MORT * 0.8)
	var e: Array = Gestes.etat_mort(g.morts()[0])
	_assert(e[1].y < 0.6 and e[2] > 0.3, "... then flat and crumbling")
	g.avancer(Gestes.DUREE_MORT)
	_assert(g.morts().is_empty() and g._reculs.is_empty(), "... then gone")
	g.mourir(c)
	c.spawn_gen += 1
	g.avancer(0.01)
	_assert(g.morts().is_empty(), "Somebody else has taken its place: no body")


func _test_panoplies() -> void:
	print("[5a11c] Everybody fights in their own ways...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	# ---- the tables hold together
	var genres: Array = Panoplies.GENRES.keys()
	for f in DirAccess.get_files_at("res://assets/images/Apparences/Objets/Armes"):
		if f.ends_with(".png"):
			_assert(f.get_basename().to_lower() in genres, "%s is of some kind" % f)
	for d in [Panoplies.CAMPS, Panoplies.OUTILS]:
		for k in d:
			for f: String in (d[k] if d[k] is Array else [d[k]]):
				_assert(GameDB.resolve_image(f.get_basename()) != "" and Panoplies.genre_feuille(f) != Panoplies.POING, "%s holds something known: %s" % [k, f])
	for a: String in Souffles.ARTS:
		var e: Array = Souffles.ARTS[a]
		_assert(Choregraphie.GESTES.has(e[4]) or Choregraphie.CORPS.has(e[4]), "%s has its gesture" % a)
		_assert(e[1] != Souffles.CHOC or SoufflesRendu.POINTES.has(e[0]), "%s has its rocks" % a)
	var listes: Array = Souffles.CREATURES.values() + Souffles.PAR_ARME + Souffles.PAR_METIER.values()
	_assert(listes.all(func(l: Array) -> bool: return l.all(func(a: String) -> bool: return Souffles.ARTS.has(a))) and Souffles.PAR_PEUPLE.values().all(func(a: String) -> bool: return Souffles.ARTS.has(a)), "Every art they know exists")
	var dossiers: Array = range(GameDB.races.size()).map(func(r: int) -> String: return Panoplies.dossier(r)) + ["treants", "phenix", "loupsspectraux", "gardiensastraux"]
	for d: String in Souffles.CREATURES.keys() + Choregraphie.FAMILLE.keys():
		_assert(d in dossiers, "%s are a race" % d)
	_assert(Choregraphie.PAR_GENRE.size() == Souffles.PAR_ARME.size() and AppearanceComposer.PORT.size() == Souffles.PAR_ARME.size(), "One line for each kind of weapon")
	for l in Choregraphie.PAR_GENRE:
		_assert(l.all(func(g: String) -> bool: return Choregraphie.GESTES.has(g)), "Known gestures")
	for l in Choregraphie.FAMILLES.values():
		_assert(l.size() >= 2 and l.all(func(g: String) -> bool: return Choregraphie.CORPS.has(g)), "At least two ways to strike")
	# ---- in a fight
	GameConfig.use_premade_map = false
	GameConfig.world_width = 60
	GameConfig.world_height = 60
	GameConfig.resource_count = 10
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [{"people_idx": 0, "team_id": 1, "citizens": 6, "name": "A"}, {"people_idx": 0, "team_id": 2, "citizens": 6, "name": "B"}]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	sim.speed_hz = 10
	var siens: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)
	var autres: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 1)
	var poser := func(c: VendettaCharacter, x: int, y: int) -> void:
		c.arreter()
		c.set_visible(true)
		c.in_own_house = false
		c.is_ai = false
		c.joueur = 0
		c.x = x
		c.y = y
		c.equipped.fill(-1)
		c.actualiser_bonus()
		c.hp = 500.0
		c.max_hp = 500
		c.defense = 0.0
	var heros: VendettaCharacter = siens[0]
	var p: VendettaCharacter = siens[1]
	var q: VendettaCharacter = autres[1]
	poser.call(p, 800, 800)
	poser.call(q, 820, 800)
	var objet := func(nom: String) -> int:
		for i in range(GameDB.objects.size()):
			if str(GameDB.objects[i].get("image", "")) == nom:
				return i
		return -1
	var viser := func(c: VendettaCharacter, but: VendettaCharacter) -> void:
		c.action = VendettaCharacter.ACTION_ATTACK_CHAR
		c.target_char_id = but.id
	viser.call(p, q)
	p.race_idx = 0
	p.ai_file = "Bucheron.ia"
	_assert(Panoplies.tenue(p) == [Panoplies.A + "Hache.png"] and p.get_effet_attaque() == 15, "A lumberjack who is attacked takes their axe")
	p.arreter()
	_assert(Panoplies.tenue(p).is_empty(), "... and puts it down afterwards")
	p.ai_file = "Archer.ia"
	p.equipped[0] = objet.call("Arc long")
	p.actualiser_bonus()
	viser.call(p, q)
	_assert(p.projectile_race >= 0 and Panoplies.degaine(p) and Panoplies.genres(p)[0] == Panoplies.DAGUE, "An archer draws a blade when the enemy is upon them")
	p.attack = p.get_max_attaque()
	p.auto_attack = true
	p.attack_cooldown = 0
	p.projectile_launched = -1
	var pv: float = q.hp
	for i in range(30):   # a blow may miss
		if q.hp < pv:
			break
		p.attack = p.get_max_attaque()
		p.attack_cooldown = 0
		p.deplacement2(q, sim.get_house(0), sim.get_castle(0))
	_assert(p.projectile_launched == -1 and q.hp < pv, "... and strikes with it")
	q.x = 900
	_assert(not Panoplies.degaine(p) and Panoplies.genres(p)[0] == Panoplies.ARC, "Farther away it is the bow again")
	p.joueur = 1
	q.x = 820
	_assert(not Panoplies.degaine(p) and Souffles.repertoire(p).is_empty(), "A hero does what their player decides")
	p.joueur = 0
	# What they can do suits who they are
	p.equipped[0] = objet.call("Epee")
	p.equipped[1] = objet.call("Bouclier")
	p.ai_file = "Paladin offensif.ia"
	var l: Array = Souffles.repertoire(p)
	_assert("heurt" in l and "parade" in l and "rayon" in l and not "volee" in l and not "trait_ame" in l, "Sword, shield and light for a paladin")
	p.race_idx = 8
	_assert("haleine" in Souffles.repertoire(p), "A drake breathes fire")
	p.race_idx = 0
	p.equipped.fill(-1)
	p.ai_file = "Necromancien.ia"
	l = Souffles.repertoire(p)
	_assert("trait_ame" in l and not "rayon" in l, "Souls for a necromancer, not light")
	# Several ways in the same fight, and a spell has its price
	p.max_magic = 100
	p.actualiser_bonus()
	p.magic = 50.0
	var vus: Dictionary = {}
	p.souffle_pret = 0
	for i in range(400):
		sim.duree_partie += 1
		Souffles.porter(sim, p, q)
		for z: Dictionary in sim.souffles:
			vus[z["art"]] = true
		Souffles.actualiser(sim)
	_assert(vus.size() >= 2 and p.magic < 50.0, "Not always the same: %s" % str(vus.keys()))
	p.magic = 0.0
	sim.souffles.clear()
	p.souffle_pret = sim.duree_partie
	Souffles.porter(sim, p, q)
	_assert(sim.souffles.is_empty(), "No magic left, no spell")
	var lancer := func(c: VendettaCharacter, but: VendettaCharacter, art: String) -> void:
		sim.souffles.clear()
		sim.souffles.append({"type": Souffles.ARTS[art][0], "art": art, "loin": 0, "x": int(but.x), "y": int(but.y + but.height), "auteur": c.id, "gen": c.spawn_gen, "equipe": but.team_id,
			"cible": but.id, "debut": sim.duree_partie, "coup": sim.duree_partie + 1, "fin": sim.duree_partie + 13})
		sim.duree_partie += 1
		Souffles.actualiser(sim)
	# Each does what it says
	q.hp = 400.0
	q.entrave_fin = 0
	lancer.call(p, q, "heurt")
	_assert(q.hp < 400.0 and Sorts.retenu(sim, q), "A shield stuns")
	q.attack = 10.0
	lancer.call(p, q, "hurlement")
	_assert(q.attack < 10.0, "A roar unsettles")
	var ami: VendettaCharacter = siens[2]
	poser.call(ami, 790, 830)
	ami.actualiser_bonus()
	ami.hp = 100.0
	lancer.call(p, ami, "soin")
	_assert(ami.hp > 100.0, "A healer heals in the fight")
	lancer.call(q, p, "parade")
	_assert(is_equal_approx(Grimoire.amortir(sim, q, 10.0), 4.0) and is_equal_approx(Grimoire.amortir(sim, p, 10.0), 10.0), "Behind their shield, and nobody else")
	pv = q.hp
	for a: String in Souffles.ARTS:   # none of them breaks anything
		lancer.call(p, q, a)
	_assert(q.hp < pv and heros.is_alive(), "All of them can be thrown")
	sim.souffles.clear()
	# ---- what is seen: no two blows alike in a row
	for g in [["Epee", ""], ["Hallebarde", ""], ["Dague", ""]]:
		p.equipped[0] = objet.call(g[0])
		_assert(Choregraphie.coup(p, 1) != Choregraphie.coup(p, 2), "%s: two different blows" % g[0])
	for nom: String in Choregraphie.GESTES:
		var k: Array = Choregraphie.GESTES[nom][3]
		_assert(k[0][0] == 0.0 and k.back()[0] == 1.0 and k.all(func(e: Array) -> bool: return e.size() == 7), "%s goes from the beginning to the end" % nom)
		_assert(k.back().slice(2) == [0, 0, 0, 0, 0], "%s ends at rest" % nom)
	for nom: String in Choregraphie.CORPS:
		var k: Array = Choregraphie.CORPS[nom][1]
		_assert(k[0][0] == 0.0 and k.back() == [1.0, 0, 0, 0] and k.all(func(e: Array) -> bool: return e.size() == 4), "%s ends at rest" % nom)
	VB.sim = vb_avant
	for k in avant:
		GameConfig.set(k, avant[k])


func _test_textes_flottants() -> void:
	print("[5a11d] The figures above the fighters...")
	var f: Font = TextesFlottants.police()
	_assert(f != null and ThemeDB.fallback_font.resource_path.ends_with("FiraSans-Medium.ttf"), "The game has its own fonts")
	for t: String in ["0123456789", "+-!'%", "éèêàâîïôûùçœÉÀÇ", "Apprivoisé"]:
		for k in range(t.length()):
			_assert(f.has_char(t.unicode_at(k)) and ThemeDB.fallback_font.has_char(t.unicode_at(k)), "%s can be written" % t[k])
	var txt := func(t: String, genre: int, critique: bool) -> Array:
		return TextesFlottants.aspect({"text": t, "color_type": genre, "critical": critique})
	_assert(txt.call("18", 1, false)[0] == "+18" and txt.call("18", 1, false)[1] == TextesFlottants.SOIN, "Healing is green, with a plus")
	_assert(txt.call("18", 0, false)[1] == TextesFlottants.COUPE and txt.call("18", 2, false)[1] == TextesFlottants.VENTE, "A wound is red, money is gold")
	_assert(txt.call("18", 0, true)[2] > txt.call("18", 0, false)[2] and txt.call("18", 0, true)[1] == TextesFlottants.CRITIQUE, "A critical blow is larger, in orange")
	_assert(txt.call("Affaibli", 0, false)[1] == TextesFlottants.ETAT, "A state is not a wound")
	# Three at the same place: none covers another
	var l: Array = []
	for t in ["9", "27", "138"]:
		var d: Dictionary = {"x": 100.0, "y": 50.0, "text": t}
		l.append(d)
		d["vu"] = [100.0, 20.0, 12.0, TextesFlottants._place(l, d, 100.0, 20.0, 12.0)]
	var hauts: Array = l.map(func(d: Dictionary) -> float: return d["vu"][3])
	_assert(hauts == [0.0, 12.0, 24.0], "One above the other: %s" % str(hauts))
	var loin: Dictionary = {"x": 200.0, "y": 50.0, "text": "5"}
	l.append(loin)
	_assert(TextesFlottants._place(l, loin, 200.0, 20.0, 12.0) == 0.0, "Farther away, it stays where it is")


func _test_sorts() -> void:
	print("[5a11] Frost, tornado and traps...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	var num := func(en: String) -> int:
		for k in range(Alliages.LISTE.size()):
			if Alliages.LISTE[k]["en"] == en:
				return Alliages.premier + k
		return -1
	GameConfig.use_premade_map = false
	GameConfig.world_width = 60
	GameConfig.world_height = 60
	GameConfig.resource_count = 10
	GameConfig.repaires = 0
	GameConfig.starting_age = 2
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 5, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 5, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	sim.speed_hz = 10
	for w in [["Ice shard", "11"], ["Frost ball", "32"], ["Tornado", "29"], ["Stake trap", "11"], ["Jaw trap", "21"], ["Runic trap", "29"],
			["Meteor", "30"], ["Great healing", "32"], ["Explosive trap", "37"], ["Astral storm", "29"], ["Astral guardian", "38"], ["Wind trap", "37"]]:
		_assert((GameDB.buildings[int(GameDB.building_id_map[w[1]])]["crafted_objects"] as Array).has(num.call(w[0])), "%s is made in its trade" % w[0])
	_assert(not GameDB.buildings.any(func(b: Dictionary) -> bool: return (b.get("crafted_objects", []) as Array).any(func(o: int) -> bool: return Sorts.effets.values().has(o))), "Their effects are not goods")
	var a: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)[0]
	var ennemis: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 1)
	var b: VendettaCharacter = ennemis[0]
	var pret := func(c: VendettaCharacter, x: int, y: int) -> void:
		if not c.is_alive():
			c.set_vivant(true)
		c.set_visible(true)
		c.arreter()
		c.action = 0
		c.is_ai = false
		c.x = x
		c.y = y
		c.dir_x = x
		c.dir_y = y
		c.temp_effects.clear()
		c.flying = false   # a winged race may be drawn, and coming back to life gives the wings back
		for k in range(c.equipped.size()):   # the wings of some races are an object they wear
			if int(c.equipped[k]) >= 0 and bool(GameDB.objects[int(c.equipped[k])].get("flying", false)):
				c.equipped[k] = -1
		c.actualiser_bonus()
		c.hp = c.get_max_vie()
		c.defense = c.get_max_defense()
		c.magic = c.get_max_magie()
		c.morale = c.get_max_moral()
		c.energy = c.get_max_energie()
	# the chain goes round its target, not round the caster; fangs show; every weapon has its picture
	if ennemis.size() >= 2:
		var voisin: VendettaCharacter = ennemis[1]
		var ou: Array = [a.x, a.y, b.x, b.y, voisin.x, voisin.y]
		pret.call(a, 600, 600)
		pret.call(b, 760, 600)
		pret.call(voisin, 790, 600)
		var mains: Array = [a.equipped[0], a.equipped[1]]
		a.equipped[0] = num.call("Chain lightning")
		a.equipped[1] = -1
		a.action = VendettaCharacter.ACTION_ATTACK_CHAR
		a.target_char_id = b.id
		a.attack = 40.0
		var etat := func(c: VendettaCharacter) -> float: return c.hp + c.defense
		var n0: float = etat.call(voisin)
		var b0: float = etat.call(b)
		for essai in range(8):   # a blow may miss (fumble_chance)
			if etat.call(b) >= b0 or etat.call(voisin) >= n0:
				a.attack = 40.0
				sim.combat.perso_attaquer_surface(a, b.x, b.y, 48, false)
		_assert(etat.call(b) < b0 and etat.call(voisin) < n0, "Chain lightning strikes who stands by its target")
		var crocs: int = GameDB.objects.find_custom(func(o: Dictionary) -> bool: return o.get("image", "") == "Crocs aceres")
		a.equipped[0] = -1
		a.equipped[1] = crocs
		_assert(crocs >= 0 and a.get_effet_attaque() == int(GameDB.objects[crocs]["attack_effect"]), "Fangs have their own effect, with bare hands")
		a.equipped[0] = mains[0]
		a.equipped[1] = mains[1]
		pret.call(a, ou[0], ou[1])
		pret.call(b, ou[2], ou[3])
		pret.call(voisin, ou[4], ou[5])
	var dessins := AppearanceComposer.new()
	_assert(dessins.feuille_arme(GameDB.objects.find_custom(func(o: Dictionary) -> bool: return o.get("name", "") == "Bombarde" or o.get("image", "") == "Canon")) != null, "The bombard is seen in the hands")
	for e: Dictionary in GameDB.effects:
		if e.get("file", "") != "":
			var tex: Texture2D = dessins.get_tex("Effets/" + e["file"])
			_assert(tex != null and tex.get_width() * float(e["height"]) / tex.get_height() >= float(e["width"]) * int(e["steps"]) - 0.5, "%s: its picture has all its steps" % e["name"])
	var sol := Vector2(400, 400)
	for _i in range(400):
		sol = Vector2(200 + VB.vint(VB.rnd() * 1400), 200 + VB.vint(VB.rnd() * 1400))
		if range(12).all(func(k: int) -> bool: return sim.world.constructible(int(sol.x) + k * 16 - 32, int(sol.y) - 16, 32, 64)):
			break

	# the cold
	pret.call(a, sol.x, sol.y)
	pret.call(b, sol.x + 90, sol.y)
	var vite: int = b.bonus_move
	b.effet_temp_ajouter(Sorts.effets["givre"], 6, 6, a.id)
	_assert(Sorts.givre(b) and b.bonus_move <= maxi(1, vite - 2) and b.bonus_move >= 1, "Frozen: slower (%d -> %d)" % [vite, b.bonus_move])
	for _i in range(7):
		b.gestion_effets_temporaires()
	_assert(not Sorts.givre(b) and b.bonus_move == vite, "...for a while")

	# the three spells: cast again and again, the weapon stays in hand
	for w in [["Ice shard", "givre"], ["Frost ball", "grand_givre"], ["Tornado", "tornade"]]:
		var o: int = num.call(w[0])
		_assert(bool(GameDB.objects[o]["usable"]) and not bool(GameDB.objects[o]["single_use"]), "%s: used, not used up" % w[0])
		a.objet_ajouter_inventaire(o, true)
		var place: int = range(a.inventory.size()).filter(func(k: int) -> bool: return a._inv_actif(k) and int(a.inventory[k]["obj_idx"]) == o)[0]
		pret.call(a, sol.x, sol.y)
		pret.call(b, sol.x + 1200, sol.y)
		_assert(not a.objet_equiper(place) and a.magic == a.get_max_magie(), "%s: nobody near, nothing spent" % w[0])
		var touches: int = 0
		var lances: int = 0
		var blesse: bool = false
		var arme: Array = a.equipped.duplicate()
		for _essai in range(15):
			pret.call(a, sol.x, sol.y)
			pret.call(b, sol.x + 60, sol.y)
			b.envol_fin = 0
			a.cooldowns.clear()
			a.attack = 0.0   # a tired arm does not weaken a spell
			lances += int(a.objet_equiper(place))
			if _essai == 0:
				_assert(a.magic < a.get_max_magie() and not a.effet_recharge_pret(o) and not a.objet_equiper(place), "%s: costs magic and time" % w[0])
			for _t in range(40):
				sim.duree_partie += 1
				sim.capacities.gestion_utilisation_speciale()
				sim.deplacer_persos()
				blesse = blesse or b.hp < b.get_max_vie() or b.defense < b.get_max_defense()
				if (Sorts.givre(b) if w[1] != "tornade" else b.envol_fin > sim.duree_partie):
					touches += 1
					break
			if touches >= 2 and w[1] == "tornade":
				break   # one is in the air for what follows
		_assert(lances >= 2 and touches >= 2 and a.objet_nombre_type(o) == 1 and a.equipped == arme, "%s: hits (%d of %d), stays in the bag" % [w[0], touches, lances])
		_assert(blesse, "%s: wounds" % w[0])
	# in the air
	var x0: float = b.x
	b.aller_a(int(b.x) + 200, int(b.y))
	_assert(Sorts.hauteur(sim, b) >= 0.0 and not Sorts.utilisable(sim, b, {}), "Nothing can be used in the air")
	for _t in range(10):
		sim.duree_partie += 1
		sim.deplacer_persos()
	_assert(b.x == x0 and Sorts.hauteur(sim, b) > 0.9, "In the air: does not move, is high")
	var copie := VendettaCharacter.new()
	copie.from_dict(b.to_dict())
	_assert(copie.envol_fin == b.envol_fin and copie.envol_debut == b.envol_debut, "Saved and sent to the other players")
	sim.duree_partie = b.envol_fin
	_assert(not Sorts.soulever(sim, b, 0), "Not twice in a row")
	b.stun_ticks = 0
	b.energy = b.get_max_energie()
	for _t in range(10):
		sim.duree_partie += 1
		sim.deplacer_persos()
	_assert(b.x != x0, "Back on the ground they walk again")
	sim.duree_partie += Sorts._ticks(sim, Sorts.REPIT)
	b.set_vivant(false)
	_assert(not Sorts.soulever(sim, b, 0), "Not the dead")
	sim.fiefs[1].repaire_chef = ennemis[1].id
	_assert(not Sorts.soulever(sim, ennemis[1], 0) and Sorts.trop_lourd(sim, ennemis[1]), "Not the chief of a lair")
	sim.fiefs[1].repaire_chef = -1

	# what falls from the sky, the great healing and the guardian
	var lance := func(en: String) -> bool:
		var o: int = num.call(en)
		if a.objet_nombre_type(o) == 0:
			a.objet_ajouter_inventaire(o, true)
		a.cooldowns.clear()
		a.used_obj_idx = -1
		a.magic = a.get_max_magie()
		a.x = sol.x
		a.y = sol.y
		var k: int = range(a.inventory.size()).filter(func(i: int) -> bool: return a._inv_actif(i) and int(a.inventory[i]["obj_idx"]) == o)[0]
		return a.objet_equiper(k)
	for w in [["Meteor", 1], ["Astral storm", 12]]:
		pret.call(a, sol.x, sol.y)
		pret.call(b, sol.x + 90, sol.y)
		pret.call(ennemis[1], sol.x + 110, sol.y)
		_assert(lance.call(w[0]) and a.magic < a.get_max_magie(), "%s: cast" % w[0])
		sim.capacities.gestion_utilisation_speciale()
		_assert(sim.chutes.size() == w[1] and b.hp == b.get_max_vie(), "%s: %d on their way" % [w[0], w[1]])
		var relu_c := GameSimulation.new()
		relu_c.from_save_dict(sim.to_save_dict())
		_assert(relu_c.chutes.size() == w[1], "...and saved")
		VB.sim = sim
		for c in [b, ennemis[1]]:
			c.hp = 200.0
		for _t in range(70):
			sim.duree_partie += 1
			Sorts.actualiser_chutes(sim)
		_assert(sim.chutes.is_empty() and b.hp < 200.0 and ennemis[1].hp < 200.0 and a.hp == a.get_max_vie(), "%s: wounds all of them (%.0f, %.0f), not its side" % [w[0], 200.0 - b.hp, 200.0 - ennemis[1].hp])
		_assert(a.objet_nombre_type(num.call(w[0])) == 1, "%s stays in the bag" % w[0])
	for w in ["Meteor", "Great healing", "Astral storm", "Astral guardian"]:
		_assert(bool(GameDB.objects[num.call(w)]["usable"]) and not bool(GameDB.objects[num.call(w)]["single_use"]), "%s: a spell to keep" % w)
	var ami: VendettaCharacter = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0)[1]
	pret.call(a, sol.x, sol.y)
	pret.call(ami, sol.x + 40, sol.y)
	for c in [a, ami]:
		c.hp = 1.0
		c.hp_regen_pool = 0.0
	_assert(lance.call("Great healing"), "Great healing: cast")
	sim.capacities.gestion_utilisation_speciale()
	_assert(a.hp_regen_pool + a.hp > 10.0 and ami.hp_regen_pool + ami.hp > 10.0 and a.objet_nombre_type(num.call("Great healing")) == 1, "Great healing: the healer and the ally (%.0f, %.0f)" % [a.hp_regen_pool, ami.hp_regen_pool])
	var gardiens := func() -> Array:
		return sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.master_id == a.id and c.is_alive() and c.race_idx == Sorts.races["gardien"])
	_assert(lance.call("Astral guardian"), "Astral guardian: cast")
	sim.capacities.gestion_utilisation_speciale()
	_assert(gardiens.call().size() == 1 and gardiens.call()[0].get_max_vie() >= 50.0 and gardiens.call()[0].team_id == a.team_id, "One guardian, on our side")
	_assert(not lance.call("Astral guardian") and a.objet_nombre_type(num.call("Astral guardian")) == 1, "Never two")
	gardiens.call()[0].set_vivant(false)

	# traps
	for c in sim.characters:
		if c != a:
			c.set_visible(false)
	for w in ["Stake trap", "Jaw trap", "Runic trap", "Explosive trap", "Wind trap"]:
		var o: int = num.call(w)
		pret.call(a, sol.x, sol.y)
		pret.call(b, sol.x + 90, sol.y)
		b.entrave_fin = 0
		b.envol_fin = 0
		sim.pieges.clear()
		a.cooldowns.clear()
		a.used_obj_idx = -1
		a.objet_ajouter_inventaire(o, true)
		for k in range(a.inventory.size()):
			if a._inv_actif(k) and int(a.inventory[k]["obj_idx"]) == o:
				a.objet_equiper(k)
				break
		sim.capacities.gestion_utilisation_speciale()
		_assert(sim.pieges.size() == 1 and a.objet_nombre_type(o) == 0, "%s: laid, and spent" % w)
		_assert(not Sorts.utilisable(sim, a, GameDB.objects[o]), "Not two in the same place")
		sim.duree_partie += Sorts._ticks(sim, Sorts.PIEGE_ARMEMENT) + 1
		Sorts.actualiser_pieges(sim)
		_assert(int(sim.pieges[0]["ferme"]) == 0, "Harmless for its own side")
		pret.call(b, sol.x, sol.y)
		b.hp = 200.0   # enough to live through it
		var pv: float = b.hp
		Sorts.actualiser_pieges(sim)
		_assert(int(sim.pieges[0]["ferme"]) > 0 and b.hp < pv, "%s: wounds (%.0f)" % [w, pv - b.hp])
		_assert(Sorts.retenu(sim, b) == (not w in ["Explosive trap", "Wind trap"]) and (b.envol_fin > sim.duree_partie) == (w == "Wind trap"), "%s: holds, or not" % w)
		_assert(Sorts.givre(b) == (w == "Runic trap"), "Only the runes freeze")
		var bx: float = b.x
		b.aller_a(int(b.x) + 200, int(b.y))
		sim.duree_partie += 1
		sim.deplacer_persos()
		_assert((b.x == bx) == (w != "Explosive trap"), "Held in place")
		sim.duree_partie += Sorts._ticks(sim, 5.0)
		Sorts.actualiser_pieges(sim)
		_assert(sim.pieges.is_empty() and not Sorts.retenu(sim, b), "Then it is gone")
	for k in range(Sorts.PIEGES_MAX + 2):
		Sorts.poser(sim, a, num.call("Jaw trap"))
	_assert(sim.pieges.size() == Sorts.PIEGES_MAX, "No more than %d each" % Sorts.PIEGES_MAX)
	var d: Dictionary = sim.to_save_dict()
	var relu := GameSimulation.new()
	relu.from_save_dict(d)
	_assert(relu.pieges.size() == Sorts.PIEGES_MAX and relu.pieges[0]["objet"] == num.call("Jaw trap"), "Traps are saved")
	VB.sim = sim
	sim.pieges.clear()

	# the computer: lays one only against somebody it fights, buys them
	pret.call(a, sol.x, sol.y)
	pret.call(b, sol.x + 60, sol.y)
	a.is_ai = true
	_assert(not Sorts.utilisable(sim, a, GameDB.objects[num.call("Ice shard")]), "The AI casts nothing at people it is at peace with")
	var od: Dictionary = GameDB.objects[num.call("Stake trap")]
	_assert(not Sorts.utilisable(sim, a, od), "The AI keeps its traps in peace")
	a.attaquer_perso(b.id)
	_assert(Sorts.utilisable(sim, a, od), "...and lays them in a fight")
	_assert(Sorts.utilisable(sim, a, GameDB.objects[num.call("Ice shard")]), "...where it casts its spells too")
	var forge: int = int(GameDB.building_id_map["21"])
	var h: VendettaBuilding = sim.houses[a.id]
	h.creer(int(sol.x), int(sol.y), forge, a.id)
	h.built = true
	h.set_vie(float(h.max_hp))
	var place: int = (GameDB.buildings[forge]["crafted_objects"] as Array).find(num.call("Jaw trap"))
	a.set_argent(5000.0)
	var achats := func() -> Array:
		return range(4).map(func(k: int) -> int:
			sim.duree_partie = k * 300 + 1
			return Sorts.a_acheter(sim, a))
	_assert(achats.call().all(func(o: int) -> bool: return o == -1), "Nothing to buy in an empty shop")
	h.set_stock_objets(place, 1.0)
	_assert(achats.call().has(num.call("Jaw trap")), "The AI buys the trap for sale")
	a.set_argent(1.0)
	_assert(achats.call().all(func(o: int) -> bool: return o == -1), "...when it can pay")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


func _test_alliages() -> void:
	print("[5a10] Alloys...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs", "starting_age"]:
		avant[k] = GameConfig.get(k)
	var forge: int = int(GameDB.building_id_map["21"])
	Alliages.synchroniser(null)
	var n_vb: int = (GameDB.buildings[forge]["crafted_objects"] as Array).size()
	_assert(not Alliages.actifs and not (GameDB.buildings[forge]["crafted_objects"] as Array).any(Alliages.est), "No alloys in the scenarios")
	for k in range(Alliages.LISTE.size()):
		var o: Dictionary = GameDB.objects[Alliages.premier + k]
		var b: Dictionary = GameDB.objects[int(Alliages.LISTE[k]["base"])]
		if o.has("givre") or o.has("envol") or o.has("sort") or o.has("piege") or o.has("ia") or o.has("magie") or o.has("marque"):
			continue   # of Sorts and Grimoire: see _test_sorts, _test_grimoire
		var force := func(d: Dictionary) -> float:
			return float(d["bonus_attack"]) + float(d["bonus_defense"]) + float(d["bonus_armor"]) + float(d["bonus_hp"]) + float(d["bonus_magic"])
		_assert((force.call(o) > force.call(b) or o.get("propre", false)) and (float(o["craft_duration"]) > float(b["craft_duration"]) or o.get("propre", false)) \
			and (o["price_resources"] as Dictionary).keys().any(Alliages.est_materiau), "%s: stronger and harder to make" % o["name"])
	for id: String in Alliages.ATELIERS:   # one house at a time: no going back to the sawmill
		var at: Dictionary = GameDB.buildings[int(GameDB.building_id_map[id])]
		_assert(not Alliages.matieres(int(at["crafted_resource"])).any(func(m: Array) -> bool: return (at["price_resources"] as Dictionary).has(m[0])), "%s: not built with what it uses" % at["name"])
	for k in range(Alliages.LISTE.size()):
		var prix: Dictionary = GameDB.objects[Alliages.premier + k]["price_resources"]
		_assert(prix.values().all(func(q: int) -> bool: return q <= int(GameDB.persos_cfg["max_resources"])), "%s: can be carried" % Alliages.LISTE[k]["en"])
	var comp := AppearanceComposer.new()
	_assert(range(Alliages.LISTE.size()).all(func(k: int) -> bool: return comp.get_item_icon(Alliages.premier + k) is CanvasTexture and comp.get_item_icon(Alliages.premier + k).get_width() == 96), "Each has its own 96x96 icon, smoothed")
	_assert(GameDB.objects.size() == Alliages.premier + Alliages.LISTE.size() and Epiques.est(Alliages.premier - 1) and not Epiques.est(Alliages.premier), "After the epic objects, last of all")

	GameConfig.use_premade_map = false
	GameConfig.world_width = 100
	GameConfig.world_height = 100
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	GameConfig.starting_age = 2
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 22, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 5, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	var liste: Array = GameDB.buildings[forge]["crafted_objects"]
	_assert(Alliages.actifs and liste.size() > n_vb and not (liste.slice(0, n_vb)).any(Alliages.est), "Custom worlds add them at the end of the trades")
	var grand: int = 0 if sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == 0).size() > 11 else 1
	var maitres: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.ai_file == Alliages.IA_MAITRE and c.fief_id == grand)
	_assert(maitres.size() >= 2, "Masters in the big village (%d)" % maitres.size())
	_assert(sim.fiefs.all(func(f: Fief) -> bool: return f.get_ressource(Alliages.BOIS_RENFORCE) == 0.0), "Castles start without alloys")

	_verifier_mer(sim)

	# several materials used together, or none
	var p: VendettaCharacter = maitres[0]
	var h: VendettaBuilding = sim.houses[p.id]
	p.action = 1
	for m: Array in Alliages.matieres(Alliages.ACIER_RUNIQUE):
		p.set_ressource(m[0], 10.0)
	p.set_ressource(Alliages.ACIER_RUNIQUE, 0.0)
	for _i in range(200):
		p.recolter_ressources(Alliages.ACIER_RUNIQUE, h)
	var fait: float = p.get_ressource(Alliages.ACIER_RUNIQUE)
	_assert(fait > 0.0 and Alliages.matieres(Alliages.ACIER_RUNIQUE).size() == 3 \
		and Alliages.matieres(Alliages.ACIER_RUNIQUE).all(func(m: Array) -> bool: return p.get_ressource(m[0]) < 10.0), "Runic steel uses its three materials (%.1f made)" % fait)
	p.set_ressource(17, 0.0)
	var acier: float = p.get_ressource(16)
	p.recolter_ressources(Alliages.ACIER_RUNIQUE, h)
	_assert(p.get_ressource(Alliages.ACIER_RUNIQUE) == fait and p.get_ressource(16) == acier, "Nothing made nor lost when one is missing")

	# a master at the castle buys a bit of everything and leaves: they used to
	# go in again and again. Without gold, the village provides
	var rf: int = Alliages.ACIER_RUNIQUE
	h.creer(int(h.x), int(h.y), int(GameDB.building_id_map["RUNES"]), p.id)
	h.built = true
	h.set_vie(float(h.max_hp))
	for bourse in [400.0, 0.0]:
		for m: Array in Alliages.matieres(rf):
			p.set_ressource(m[0], 0.0)
			sim.fiefs[p.fief_id].set_ressource(m[0], 50.0)
		p.set_argent(bourse)
		p.arreter()
		p.action = 0
		p.in_own_house = false
		p.in_own_castle = true
		sim.ai.quitter_batiment[p.id] = false
		sim.ai.ia_chercher_matieres_premiere(p.id)
		_assert(p.is_inactif(), "Already at the castle: stays to buy")
		sim.ai.ia_travail(p.id)
		_assert(Alliages.matieres(rf).all(func(m: Array) -> bool: return p.get_ressource(m[0]) >= m[1]), "With %d gold: enough of all the materials" % bourse)
	p.in_own_castle = false

	# a smith buys the alloy at the castle, makes the object, and it is sold
	var forgeron: VendettaCharacter = null
	for c in sim.characters:
		if c.fief_id == p.fief_id and c.joueur == 0 and c.choose_ai and c.ai_file != Alliages.IA_MAITRE and c.ai_file != Peche.IA_PECHEUR and not sim.nopersos.has(c.id):
			forgeron = c
			break
	var chez: VendettaBuilding = sim.houses[forgeron.id]
	var place: Array = sim.ai.trouver_emplacement_maison(forgeron.id, forge)
	chez.creer(place[1], place[2], forge, forgeron.id)
	chez.built = true
	chez.set_vie(float(chez.max_hp))
	var epee: int = Alliages.premier + 6
	var k_epee: int = liste.find(epee)
	var f: Fief = sim.fiefs[forgeron.fief_id]
	f.set_ressource(Alliages.ACIER_RUNIQUE, 20.0)
	forgeron.set_argent(100.0)
	for k in range(liste.size()):   # they have some of the others
		if Alliages.est(liste[k]) and liste[k] != epee:
			chez.set_stock_objets(k, 1.0)
	_assert(Alliages.objet_vise(sim, forgeron, forge) == epee, "The smith aims for the runic sword")
	Alliages.acheter_au_chateau(f, forgeron, forge)
	_assert(forgeron.get_ressource(Alliages.ACIER_RUNIQUE) == 6.0 and f.get_ressource(Alliages.ACIER_RUNIQUE) == 14.0 and forgeron.get_argent() == 50.0, "The village supplies him for half his purse")
	forgeron.joueur = 3
	forgeron.set_ressource(Alliages.ACIER_RUNIQUE, 0.0)
	Alliages.acheter_au_chateau(f, forgeron, forge)
	_assert(forgeron.get_ressource(Alliages.ACIER_RUNIQUE) == 0.0, "A hero pays the full price")
	forgeron.joueur = 0
	forgeron.set_ressource(Alliages.ACIER_RUNIQUE, 6.0)
	forgeron.set_ressource(14, 20.0)
	_assert(Alliages.a_fabriquer(forgeron, chez, 2, 0) == k_epee and Alliages.a_fabriquer(forgeron, chez, 1, 0) == 0, "The AI makes it, once in its age")
	for k in range(liste.size()):
		if Alliages.est(liste[k]):
			chez.set_stock_objets(k, 0.0)
	forgeron.craft_idx = k_epee
	forgeron.vitality = 1.0   # rested: a tired beginner takes ten times longer
	for _i in range(5000):
		forgeron.fabriquer_objet(chez)
		if chez.get_stock_objets(k_epee) >= 1.0:
			break
	_assert(chez.get_stock_objets(k_epee) == 1.0 and forgeron.get_ressource(Alliages.ACIER_RUNIQUE) == 0.0, "Forged from the alloy")
	var client: VendettaCharacter = maitres[1]
	client.set_argent(0.0)
	_assert(Alliages.mieux(sim, client, 13) == 13, "Too poor: the ordinary sword")
	client.set_argent(100000.0)
	_assert(Alliages.mieux(sim, client, 13) == epee and Alliages.mieux(sim, client, 2) == 2, "AI scripts, heroes' auto mode too, take the runic one instead")

	# granite skin: an effect that ends
	var peau: int = Alliages.premier + 10
	var arm: float = client.get_armure()
	sim.capacities.effet_sur_perso(client, peau, 0, 0, client.id)
	_assert(client.get_armure() > arm, "Granite skin hardens (%s > %s)" % [client.get_armure(), arm])

	# saves, and those from before the alloys
	var d: Dictionary = sim.to_save_dict()
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(d) and copie.houses[forgeron.id].get_stock_objets(k_epee) == 1.0, "Saves keep the stock")
	var vieille := VendettaBuilding.new()
	var dv: Dictionary = chez.to_dict().duplicate(true)
	dv["crafted_object_stock"] = (dv["crafted_object_stock"] as Array).slice(0, n_vb)
	vieille.from_dict(dv)
	vieille.set_stock_objets(k_epee, 1.0)
	_assert(vieille.get_stock_objets(k_epee) == 1.0, "A smithy saved before the alloys can sell them")
	Alliages.synchroniser(null)
	_assert((GameDB.buildings[forge]["crafted_objects"] as Array).size() == n_vb, "Trades as before after the world")
	VB.sim = vb_avant
	Alliages.synchroniser(vb_avant)
	for k in avant:
		GameConfig.set(k, avant[k])


func _test_peche() -> void:
	print("[5a9] Fishing...")
	# snow on the buildings
	var mur := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	mur.fill_rect(Rect2i(2, 6, 8, 10), Color(0.4, 0.2, 0.1))
	mur.fill_rect(Rect2i(10, 12, 6, 4), Color(0.0, 0.0, 0.0, 0.4))
	NeigeBatiments.coiffer(mur, 2)
	_assert(mur.get_pixel(4, 6).get_luminance() > 0.8 and mur.get_pixel(4, 12).get_luminance() < 0.5 and mur.get_pixel(4, 5).a == 0.0, "Snow on the top edge only")
	_assert(mur.get_pixel(13, 12).get_luminance() < 0.1, "No snow on a shadow")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "world_preset_idx", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 128
	GameConfig.world_height = 128
	GameConfig.resource_count = 40
	GameConfig.repaires = 0
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var bt: int = int(GameDB.building_id_map.get(Peche.PECHERIE, -1))
	_assert(VendettaWindows._constr_res_sous(VendettaWindows._constr_res_rect(Peche.POISSON).get_center()) == Peche.POISSON \
		and VendettaWindows._constr_res_sous(VendettaWindows._constr_res_rect(Peche.POISSON_FUME).get_center()) == -1, "Build window: a fish filter, none for the smoked fish")
	_assert(VendettaWindows.batiment_lie_a_ressource(GameDB.buildings[bt], Peche.POISSON), "The fish filter finds the hut")
	_assert(GameDB.ai_player_list.has("Pecheur.ia"), "The fisherman is among the AIs offered to heroes and villagers")
	_assert(bt == int(GameDB.building_id_map["RENFORT"]) - 1 and int(GameDB.building_id_map["INVOCATEURS"]) == GameDB.buildings.size() - 4 and int(GameDB.building_id_map[Techniques.INGENIEUR]) == GameDB.buildings.size() - 1 and int(GameDB.building_id_map[Phares.PHARE]) == GameDB.buildings.size() - 9 and int(GameDB.building_id_map[Auberge.AUBERGE]) == GameDB.buildings.size() - 11, "The fishing hut comes after the VB buildings, before the alloy workshops; the inn, the two towers, the scriptorium and the schools are the last")
	_assert(int(GameDB.resources[Peche.POISSON]["terrain_res_type"]) == Peche.BANC and bool(GameDB.resources[Peche.POISSON]["harvestable"]), "Fish is caught in the schools")
	_assert(int(GameDB.buildings[bt]["crafted_resource"]) == Peche.POISSON_FUME and int(GameDB.resources[Peche.POISSON_FUME]["raw_material"]) == Peche.POISSON, "The hut smokes it")
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	VB.sim = sim
	var bancs: Array = sim.resources.filter(func(r: ResourceNode) -> bool: return r.appearance == Peche.BANC)
	_assert(bancs.size() > 0 and sim.resources.size() == 41 + bancs.size(), "%d schools, on top of the other deposits" % bancs.size())
	# building orders are refused on mountains, walls and water, whoever sends them
	var interdit := Vector2i(-1, -1)
	for i in range(sim.world.terrain_type.size()):
		if bool(GameDB.terrains[sim.world.terrain_type[i]].get("unbuildable", false)):
			interdit = Vector2i(i % sim.world.width * sim.world.tile_w, i / sim.world.width * sim.world.tile_h)
			break
	var heros: VendettaCharacter = sim.get_player()
	_assert(interdit.x >= 0, "The world has mountains or water")
	sim.cmd_perso_creer_maison(heros.id, interdit.x, interdit.y, 0)
	sim.lire_commandes()
	_assert(not sim.houses[heros.id].is_visible(), "No house on unbuildable ground")
	# the object hotkeys belong to a game, not to the hero's file
	heros.obj_hotkeys[3] = 2
	_assert(not (heros.to_interface_dict()["interface"] as Dictionary).has("obj_hotkeys"), "Hotkeys are not saved with the hero")
	var neuf := VendettaCharacter.new()
	neuf.charger_sauvegarde_interface({"interface": {"obj_hotkeys": {"3": 2}}})
	_assert(neuf.obj_hotkeys.is_empty(), "An old hero file brings no hotkeys into a new game")
	heros.charger_sauvegarde_interface({"interface": {}})
	_assert(int(heros.obj_hotkeys.get(3, 0)) == 2, "A loaded world keeps its own hotkeys")
	heros.obj_hotkeys.clear()
	# two deposits of the same kind are never side by side
	var jumeaux: int = 0
	for ra: ResourceNode in sim.resources:
		for rb: ResourceNode in sim.resources:
			if ra != rb and ra.appearance == rb.appearance and Vector2(ra.x, ra.y).distance_to(Vector2(rb.x, rb.y)) < 150.0:
				jumeaux += 1
	_assert(jumeaux == 0, "Deposits of the same kind keep apart (%d pairs too close)" % jumeaux)
	var au_sec: int = 0
	for r in bancs:
		for d in [Vector2i(1, 1), Vector2i(30, 1), Vector2i(1, 30), Vector2i(30, 30)]:
			if sim.world.get_tile((r.x + d.x) / sim.world.tile_w, (r.y + d.y) / sim.world.tile_h) != WorldMap.T_EAU:
				au_sec += 1
	_assert(au_sec == 0, "All of them in the water")
	var d_rive: PackedByteArray = sim.world.distance_terrain(range(WorldMap.T_EAU), Peche.RIVE_MAX)
	var trop_pres: int = 0
	for lac: Array in Peche._lacs(Peche._cases(sim.world, d_rive, 2, 2)):
		var marges: Array = lac.map(func(c: Vector2i) -> int: return Peche._au_large(d_rive, sim.world, c.x, c.y, 2, 2))
		for r in bancs:
			var k: int = lac.find(Vector2i(r.x / sim.world.tile_w, r.y / sim.world.tile_h))
			if k >= 0 and marges[k] < mini(Peche.MARGE_RIVE, marges.max()):
				trop_pres += 1
	_assert(trop_pres == 0, "Schools keep off the shore as far as their lake allows (%d too close)" % trop_pres)
	for f in range(sim.fiefs.size()):
		var gens: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.fief_id == f and c.joueur == 0 and c.choose_ai and not sim.nopersos.has(c.id))
		if Peche.a_portee(sim, f) and gens.size() >= Peche.VILLAGE_MIN:
			_assert(gens.any(func(c: VendettaCharacter) -> bool: return c.ai_file == Peche.IA_PECHEUR), "Village %d has its fisherman" % f)

	# catch, smoke, eat
	var p: VendettaCharacter = sim.characters[sim.nopersos[0]]
	var banc: ResourceNode = bancs[0]
	p.is_ai = false
	p.x = banc.x
	p.y = banc.y
	p.set_ressource(Peche.POISSON, 0.0)
	p.set_ressource(Peche.POISSON_FUME, 0.0)
	p.aller_ressource(banc, banc.id, sim.AFF_RES_W, sim.AFF_RES_H)
	for _i in range(600):
		p.hp = p.get_max_vie()   # a passing enemy could kill the hero
		sim.step_tick()
	_assert(p.is_alive() and p.get_ressource(Peche.POISSON) >= 1.0, "The hero catches fish (%.1f)" % p.get_ressource(Peche.POISSON))
	_assert(Peche.rendement(1.0, 0) > Peche.rendement(0.0, 0), "They bite better in the rain")
	p.set_energie(1.0)
	var poissons: float = p.get_ressource(Peche.POISSON)
	p.manger_ressources(Peche.POISSON)
	_assert(p.get_ressource(Peche.POISSON) < poissons, "Raw fish can be eaten")

	# smoked fish: well fed for a while
	p.set_ressource(Peche.POISSON_FUME, 5.0)
	p.set_ressource(8, 5.0)
	p.manger_ressources(8)
	_assert(Peche.bien_nourri(sim, p) == 0.0, "Bread does not leave you well fed")
	p.manger_ressources(Peche.POISSON_FUME)
	_assert(is_equal_approx(Peche.bien_nourri(sim, p), 90.0) and Peche.coef_recharge(sim, p) > 1.0, "Smoked fish does (%.0f s)" % Peche.bien_nourri(sim, p))
	var essai: Array[float] = []
	for avec in [true, false]:
		p.nourri_fin = sim.duree_partie + 100000 if avec else 0
		p.energy_regen_pool = 0.0
		p.hp_regen_pool = 0.0
		p.action = 0
		p.moving = false
		p.set_energie(p.get_max_energie() * 0.5)
		var e0: float = p.energy
		for _i in range(20):
			p.recuperation_lente(sim.houses[p.id], sim.fiefs[p.fief_id])
		essai.append(p.energy - e0)
	_assert(essai[0] > essai[1], "Energy comes back faster (%s)" % str(essai))
	p.nourri_fin = sim.duree_partie + 500
	var copie := VendettaCharacter.new()
	copie.from_dict(p.to_dict())
	_assert(copie.nourri_fin == p.nourri_fin, "Saves remember the meal")

	# rare catches
	p.set_ressource(Peche.POISSON, 0.0)
	Peche.pecher_gros(p)
	_assert(p.get_ressource(Peche.POISSON) == Peche.GROS_POISSON, "A big fish")
	var annonces: Array = []
	var noter := func(a: Dictionary) -> void: annonces.append(a)
	sim.evenement_annonce.connect(noter)
	var or_avant: float = p.get_argent()
	Peche.pecher_tresor(sim, p)
	_assert(p.get_argent() > or_avant and annonces.size() == 1 and EvenementsMonde.textes(annonces[0])[1].contains(p.name), "A sunken treasure, announced")
	sim.evenement_annonce.disconnect(noter)
	var pecheur: VendettaCharacter = sim.characters[3]
	var or_v: float = pecheur.get_argent()
	var joueur: int = p.joueur
	p.joueur = GameSimulation.PLAYER_ID
	or_avant = p.get_argent()
	for _i in range(3000):
		Peche.prise(sim, p, 1.0)
		Peche.prise(sim, pecheur, 1.0)
	_assert(p.get_argent() > or_avant and pecheur.get_argent() == or_v, "Only for the heroes")
	p.joueur = joueur

	# a hut goes to the water; the trade needs fish
	sim.castles[p.fief_id].x = clampi(banc.x - 300, 0, 1700)
	sim.castles[p.fief_id].y = clampi(banc.y - 100, 0, 1700)
	_assert(Peche.a_portee(sim, p.fief_id) and Peche.maison_voulue(sim, p.fief_id, bt) == bt, "Fish within reach of the castle")
	var place: Array = Peche.emplacement(sim, p.id, 64, 64)
	var pres: bool = bancs.any(func(r: ResourceNode) -> bool: return Vector2(r.x, r.y).distance_to(Vector2(place[1] + 32, place[2] + 32)) < 400.0)
	_assert(bool(place[0]) and pres, "The hut stands by a school")
	p.set_ressource(2, 50.0)
	_assert(p.peut_construire_maison(bt), "With wood the hero can build it")
	var ia: AIScript = AIScript.get_ia(AIScript.charger_ia("Pecheur.ia"))
	_assert(ia != null and ia.batiment_defini(0), "The fisherman's IA builds the hut")

	# an older save gets its schools once
	var d: Dictionary = sim.to_save_dict()
	d["resources"] = (d["resources"] as Array).filter(func(r: Dictionary) -> bool: return int(r["appearance"]) != Peche.BANC)
	(d["evenement"] as Dictionary).erase("peche")
	var ancien := GameSimulation.new()
	ancien.from_save_dict(d)
	_assert(Peche.il_y_en_a(ancien), "Fish come to an older save")
	var relu := GameSimulation.new()
	relu.from_save_dict(ancien.to_save_dict())
	_assert(relu.resources.size() == ancien.resources.size(), "But only once")

	# without fish
	VB.sim = sim
	sim.resources = sim.resources.filter(func(r: ResourceNode) -> bool: return r.appearance != Peche.BANC)
	_assert(not p.peut_construire_maison(bt) and Peche.maison_voulue(sim, p.fief_id, bt) == Peche.METIER_DE_SECOURS, "Without fish nobody takes up the trade")
	p.action = 0
	sim.ai.ia_chercher_ressource(p.id, Peche.POISSON)
	_assert(p.action == 0, "Nor looks for them")
	var choisie: bool = false
	for _i in range(300):
		choisie = choisie or sim.ai.choisir_batiment(3, sim.characters[3].fief_id, 0) == bt
	_assert(not choisie, "Nor picks the hut")
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## Epic objects: stronger than what can be crafted, never made nor found by chance
func _test_epiques() -> void:
	print("[5a4] Epic objects...")
	var n: int = 0
	var fabriques: Array = []
	for b in GameDB.buildings:
		fabriques.append_array(b.get("crafted_objects", []))
	for i in range(GameDB.objects.size()):
		var o: Dictionary = GameDB.objects[i]
		if not Epiques.est(i):
			continue
		var base: Dictionary = GameDB.objects[Epiques.LISTE[n][0]]
		n += 1
		_assert(i >= GameDB.nb_objets_base and int(o["id"]) == i, "%s comes after the ordinary objects" % o["name"])
		_assert(fabriques.has(int(base["id"])) and not fabriques.has(i) and bool(o["secret"]), "%s cannot be crafted, %s can" % [o["name"], base["name"]])
		var mieux: int = 0
		for c in Epiques.ENTIERS:
			_assert(int(o[c]) >= int(base[c]), "%s: %s not below %s" % [o["name"], c, base["name"]])
			if int(o[c]) > int(base[c]):
				mieux += 1
		_assert(mieux > 0, "%s is stronger than %s" % [o["name"], base["name"]])
		# a melee or shooting weapon beats every craftable one of its skill (the siege gun aside)
		if int(o["category"]) <= 1 and int(o["bonus_attack"]) > 0:
			for k in fabriques:
				var x: Dictionary = GameDB.objects[k]
				if int(x["skill_idx"]) == int(o["skill_idx"]) and int(x["category"]) == int(o["category"]) and str(x["image"]) != "Canon":
					_assert(int(o["bonus_attack"]) > int(x["bonus_attack"]), "%s hits harder than %s" % [o["name"], x["name"]])
		var comp := AppearanceComposer.new()
		var ico: Texture2D = comp.get_item_icon(i)
		_assert(ico != null and ico != comp.get_item_icon(int(base["id"])), "%s has its own icon" % o["name"])
	_assert(n == Epiques.LISTE.size(), "Every epic object exists (%d)" % n)
	# a full bag still takes it, and leaves its cheapest object on the ground
	var vb_avant = VB.sim
	var sim := GameSimulation.new()
	VB.sim = sim
	var p := VendettaCharacter.new()
	p.init(0)
	p.equip_level = 0
	for i in range(p.inventory.size()):
		p.inventory[i] = {"obj_idx": 13 if i != 3 else 7, "count": 1}
	var t := Treasure.new()
	t.init()
	t.ajouter_objet(GameDB.nb_objets_base)
	t.ramasser_tresor(p)
	_assert(int(p.inventory[3]["obj_idx"]) == GameDB.nb_objets_base, "A full bag takes an epic object")
	_assert(sim.treasures.size() == 1 and sim.treasures[0].objects == [7], "The cheapest object is put on the ground")
	VB.sim = vb_avant


func _test_repaires() -> void:
	print("[5a2] Monster lairs...")
	var vb_avant = VB.sim
	var avant: Dictionary = {}
	for k in ["world_width", "world_height", "resource_count", "use_premade_map", "repaires", "fief_configs"]:
		avant[k] = GameConfig.get(k)
	GameConfig.use_premade_map = false
	GameConfig.world_width = 256
	GameConfig.world_height = 256
	GameConfig.resource_count = 40
	GameConfig.repaires = 2
	var royaumes: Array[Dictionary] = [
		{"people_idx": 0, "team_id": 1, "citizens": 8, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 8, "name": "B"},
	]
	GameConfig.fief_configs = royaumes
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var l: Array = sim.fiefs.filter(func(f: Fief) -> bool: return f.repaire)
	_assert(l.size() == 4, "4 lairs on a 256 x 256 map (got %d)" % l.size())
	_assert(sim.castles.size() == sim.fiefs.size() and sim.houses.size() == sim.characters.size(), "Castles and houses stay aligned with fiefs and characters")
	if l.is_empty():
		VB.sim = vb_avant
		return
	for f in l:
		var c: VendettaBuilding = sim.castles[f.id]
		_assert(sim.world.constructible(c.x, c.y, c.width, c.height), "%s stands on buildable ground" % f.name)
		_assert(not Repaires._sur_route(sim.world, c.x, c.y, c.width, c.height), "%s is not on a road" % f.name)
		for i in range(2):
			# on an island, water keeps it apart: it may be nearer (Iles.place_repaire)
			var mini_: float = 700.0 * 0.7 - 60.0 if Iles.sur(sim.world, Repaires._centre(c)) else 700.0
			_assert(Vector2(c.x, c.y).distance_to(Vector2(sim.castles[i].x, sim.castles[i].y)) >= mini_, "%s is away from the kingdoms" % f.name)
		_assert(f.repaire_chef >= 0 and sim.characters[f.repaire_chef].fief_id == f.id, "%s has its boss" % f.name)
	print("  ", l.map(func(f: Fief) -> String: return "%s, %s" % [f.name, sim.characters[f.repaire_chef].name]))
	_assert(GameDB.names_m.size() > 10 and GameDB.names_f.size() > 10, "The lists of names are read (%d, %d)" % [GameDB.names_m.size(), GameDB.names_f.size()])
	# guards stay home while nobody comes; each lair lives on
	# (the villagers kept still: one passing by would start a fight)
	for p in sim.characters:
		if not sim.fiefs[p.fief_id].repaire:
			p.is_ai = false
	for _i in range(600):
		sim.step_tick()
	for f in l:
		_assert(not f.repaire_vaincu and f.dead_count == 0, "%s holds with nobody around" % f.name)
		for p in Repaires._membres(sim, f):
			_assert(Repaires._centre(sim.castles[f.id]).distance_to(Vector2(p.x, p.y)) <= Repaires.RAYON_LAISSE + 64.0, "The guards of %s stay near it" % f.name)
	# an intruder is attacked, and chased no further than the leash
	var f0: Fief = l[0]
	var c0: VendettaBuilding = sim.castles[f0.id]
	var garde: VendettaCharacter = sim.characters[f0.repaire_chef]
	var intrus: VendettaCharacter = sim.characters[1]
	intrus.set_visible(true)
	intrus.x = c0.x
	intrus.y = c0.y
	Repaires.ia_garde(sim, garde)
	_assert(garde.action == 300 and sim.characters[garde.target_char_id].team_id != garde.team_id, "A guard attacks an intruder (action %d, alive %s, distance %d)" % [garde.action, garde.alive, int(Repaires._centre(c0).distance_to(Vector2(garde.x, garde.y)))])
	garde.x = c0.x + (900.0 if c0.x < 2000 else -900.0)
	Repaires.ia_garde(sim, garde)
	_assert(garde.action == 1, "A guard too far gives up and walks home")
	# the kingdoms' AI does not look for lairs, the player may
	intrus.is_ai = true
	var j: int = sim.ai.trouver_ennemi(intrus.id)
	_assert(j < 0 or not sim.fiefs[sim.characters[j].fief_id].repaire, "A villager beside a lair looks for another enemy")
	intrus.is_ai = false
	j = sim.ai.trouver_ennemi(intrus.id)
	_assert(j >= 0 and sim.fiefs[sim.characters[j].fief_id].repaire, "The player beside a lair finds its people")
	intrus.set_visible(false)
	# growth: a stronger boss, the dead guards replaced
	var niveau: int = f0.repaire_niveau
	var vie: float = garde.get_max_vie()
	var mort: VendettaCharacter = Repaires._membres(sim, f0)[1]
	mort.set_vivant(false)
	_assert(f0.dead_count == 1, "A dead guard is counted")
	var duree: int = sim.duree_partie
	sim.duree_partie = sim.speed_hz * 60 * 60 * 5
	Repaires.actualiser(sim)
	_assert(f0.repaire_niveau > niveau and f0.repaire_niveau <= Repaires.NIVEAU_MAX, "A lair grows with time (%d -> %d)" % [niveau, f0.repaire_niveau])
	_assert(mort.alive and f0.dead_count == 0, "Growing replaces the dead guards")
	_assert(garde.get_max_vie() > vie, "Growing makes the boss stronger")
	sim.duree_partie = duree
	Repaires.actualiser(sim)
	_assert(f0.repaire_niveau > niveau, "A lair never loses a level")
	# saves
	var copie := GameSimulation.new()
	_assert(copie.from_save_dict(JSON.parse_string(JSON.stringify(sim.to_save_dict())), false), "A world with lairs loads")
	var fc: Fief = copie.fiefs[f0.id]
	_assert(fc.repaire and fc.repaire_niveau == f0.repaire_niveau and fc.repaire_chef == f0.repaire_chef and not fc.repaire_vaincu, "A save keeps its lairs")
	VB.sim = sim
	# the network replica
	var hote := Replication.Hote.new(sim)
	var client := Replication.Client.new(GameSimulation.new())
	client.initialiser(bytes_to_var(var_to_bytes(hote.complet())), 0)
	VB.sim = sim
	# the boss dies: the lair falls and leaves its hoard, once
	var n_tresors: int = sim.treasures.size()
	garde.set_vivant(false)
	Repaires.actualiser(sim)
	Repaires.actualiser(sim)
	_assert(f0.repaire_vaincu and not c0.is_visible(), "A lair falls with its boss")
	# (the boss died far from its lair: its epic object lies apart from the hoard)
	_assert(sim.treasures.size() == n_tresors + 2 and sim.treasures[-2].get_argent() >= f0.repaire_niveau * 250.0, "A fallen lair leaves one hoard")
	var butin: Array[int] = sim.treasures[-1].objects
	_assert(f0.repaire_niveau >= 8 and butin.size() in [2, 3] and butin.all(Epiques.est) and not Epiques.dans(sim.treasures[-2]), "A late boss drops 2 or 3 epic objects (level %d, %d)" % [f0.repaire_niveau, butin.size()])
	_assert(butin.all(func(o: int) -> bool: return butin.count(o) == 1), "They are all different")
	_assert(Repaires.nombre_epiques(5, 0.0) == 1 and Repaires.nombre_epiques(6, 0.0) == 2 and Repaires.nombre_epiques(6, 0.9) == 1 \
		and Repaires.nombre_epiques(8, 0.0) == 3 and Repaires.nombre_epiques(8, 0.9) == 2, "The number of epic objects follows the level")
	_assert(Vector2(sim.treasures[-1].x, sim.treasures[-1].y).distance_to(Vector2(garde.x, garde.y)) < 64.0, "The epic object lies where the boss died")
	client.appliquer(bytes_to_var(var_to_bytes(hote.delta())))
	_assert(client.sim.fiefs[f0.id].repaire_vaincu and client.sim.treasures.size() == sim.treasures.size(), "The clients see the lair fall")
	VB.sim = sim
	# minutes later, it comes back elsewhere, as strong as the moment asks
	var n_persos: int = sim.characters.size()
	var ancien := Vector2(c0.x, c0.y)
	Repaires.actualiser(sim)
	_assert(f0.repaire_vaincu, "A fallen lair does not come back at once")
	duree = sim.duree_partie
	sim.duree_partie = sim.speed_hz * 60 * 60
	_assert(sim.duree_partie >= f0.repaire_retour, "The return is due")
	for _e in range(20):   # no free spot found: it tries again later
		Repaires.actualiser(sim)
		if not f0.repaire_vaincu:
			break
		sim.duree_partie = f0.repaire_retour
	_assert(not f0.repaire_vaincu and c0.is_visible() and Vector2(c0.x, c0.y) != ancien, "A new lair appears elsewhere (%s)" % f0.name)
	_assert(sim.characters.size() == n_persos and f0.dead_count == 0 and Repaires._membres(sim, f0).all(func(p: VendettaCharacter) -> bool: return p.alive and p.is_ai and p.get_vie() == p.get_max_vie()), "Its guards and boss are all there")
	_assert(f0.repaire_niveau >= 7, "Late in the game it starts at a high level (%d)" % f0.repaire_niveau)
	_assert(sim.world.constructible(c0.x, c0.y, c0.width, c0.height) and not Repaires._sur_route(sim.world, c0.x, c0.y, c0.width, c0.height), "It stands on free ground")
	for p in sim.characters:
		if p.alive and p.fief_id != f0.id:
			_assert(Repaires._centre(c0).distance_to(Vector2(p.x, p.y)) >= (900.0 if p.joueur > 0 else 300.0 if p.unattackable else 400.0), "It does not appear beside anyone")
	client.appliquer(bytes_to_var(var_to_bytes(hote.delta())))
	var cc: VendettaBuilding = client.sim.castles[f0.id]
	_assert(not client.sim.fiefs[f0.id].repaire_vaincu and cc.is_visible() and cc.x == c0.x and client.sim.fiefs[f0.id].people_idx == f0.people_idx \
		and client.sim.characters[f0.repaire_chef].alive and client.sim.characters[f0.repaire_chef].name == garde.name, "The clients see the new lair")
	VB.sim = sim
	sim.duree_partie = duree
	# victory: the other lairs do not count
	sim.victoire = [false]
	sim.victory_standard = true
	var moi: int = sim.characters[sim.nopersos[0]].team_id
	for f in sim.fiefs:
		if f.team_id != moi and not f.repaire:
			sim.castles[f.id].set_vie(0.0)
			for p in sim.characters:
				if p.fief_id == f.id and p.alive:
					p.set_vivant(false)
	sim._victoire_defaite(0)
	_assert(sim.victoire[0], "Standing lairs do not prevent the victory")
	GameConfig.repaires = 0
	var sans := GameSimulation.new()
	sans.setup_custom_world(GameConfig)
	_assert(sans.fiefs.size() == 2, "No lair when the setup asks for none")
	# a crowded little map must still start
	GameConfig.repaires = 3
	GameConfig.world_width = 128
	GameConfig.world_height = 128
	var petit := GameSimulation.new()
	petit.setup_custom_world(GameConfig)
	print("  128 x 128: %d lair(s)" % (petit.fiefs.size() - 2))
	for k in avant:
		GameConfig.set(k, avant[k])
	VB.sim = vb_avant


## Two ENet sessions in one process (each SessionReseau has its own
## MultiplayerAPI): lobby, start, world, deltas, orders, drop
func _test_session_reseau() -> void:
	print("[5a2] Network session over ENet (localhost)...")
	var vb_avant = VB.sim
	var sh := SessionReseau.new()
	var sc := SessionReseau.new()
	sh.name = "SessionHote"
	sc.name = "SessionClient"
	add_child(sh)
	add_child(sc)
	var heros_hote := VendettaCharacter.new()
	heros_hote.init(0)
	heros_hote.changer_race_personnage(0)
	heros_hote.name = "HoteReseauTest"
	var heros_ami := VendettaCharacter.new()
	heros_ami.init(0)
	heros_ami.changer_race_personnage(0)
	heros_ami.name = "AmiReseauTest"
	var port_test: int = 24690
	_assert(sh.heberger(heros_hote.to_persistent_dict(), port_test, false) == OK, "A game can be hosted")
	_assert(sc.rejoindre("127.0.0.1", heros_ami.to_persistent_dict(), port_test) == OK, "A friend can join by address")
	for _i in range(120):
		await get_tree().process_frame
		if sh.noms.size() == 2 and sc.noms.size() == 2:
			break
	_assert(Array(sh.noms) == ["HoteReseauTest", "AmiReseauTest"] and Array(sc.noms) == Array(sh.noms), "Both lobbies list the host then the friend (%s / %s)" % [str(sh.noms), str(sc.noms)])
	# the host starts: its hero (a hero file, as FrmParam selects one) and the friend's
	SaveManager.save_character(heros_hote.to_persistent_dict(), "HoteReseauTest")
	var noms_avant: Array[String] = GameConfig.selected_character_names.duplicate()
	var nom_avant: String = GameConfig.selected_character_name
	GameConfig.set_selected_characters(["HoteReseauTest"] as Array[String])
	GameConfig.heros_reseau = sh.heros_invites(0)
	var hs := GameSimulation.new()
	hs.setup_custom_world(GameConfig)
	GameConfig.heros_reseau.clear()
	GameConfig.set_selected_characters(noms_avant)
	GameConfig.selected_character_name = nom_avant
	SaveManager.delete_character("HoteReseauTest")
	var recu := [false]
	sc.monde_recu.connect(func() -> void: recu[0] = true)
	sh.commencer(hs)
	var perso_ami: int = int(sh.joueurs[sh.joueurs.keys().filter(func(k): return k != 1)[0]]["perso"])
	_assert(perso_ami >= 0 and hs.characters[perso_ami].name == "AmiReseauTest" and not hs.characters[perso_ami].is_ai, "The friend's hero is placed in the host's world, not run by the AI")
	for _i in range(120):
		await get_tree().process_frame
		if recu[0]:
			break
	_assert(recu[0] and sc.client != null and sc.client.sim.get_player().name == "AmiReseauTest", "The friend receives the world and plays their hero")
	# everyone begins together, once the friend has loaded the world
	_assert(sh.attendus() == (["AmiReseauTest"] as Array[String]) and not sc.lance, "The host waits for the friend's loading (%s)" % str(sh.attendus()))
	sc.pret()
	for _i in range(120):
		await get_tree().process_frame
		if sh.attendus().is_empty():
			break
	_assert(sh.attendus().is_empty() and not sc.lance, "The friend says it is ready, and waits for the start")
	sh.lancer()
	for _i in range(120):
		await get_tree().process_frame
		if sc.lance:
			break
	_assert(sc.lance, "The host gives the start")
	_assert(sc.client.sim.joueurs_reseau == [hs.no_perso, perso_ami] and sc.client.sim.est_ami(sc.client.sim.characters[hs.no_perso])
		and hs.est_ami(hs.characters[perso_ami]) and not hs.est_ami(hs.get_player()), "Each knows who the other players are (%s)" % str(sc.client.sim.joueurs_reseau))
	# the friend orders a move; the host runs it, the friend sees it
	var cs: GameSimulation = sc.client.sim if sc.client != null else null
	if cs != null:
		var depart: float = hs.characters[perso_ami].x
		cs.cmd_perso_deplacer(perso_ami, int(cs.get_player().x) + 150, int(cs.get_player().y))
		for _t in range(60):
			await get_tree().process_frame
			VB.sim = hs
			hs.step_tick()
			sh.diffuser_tick()
		for _i in range(30):
			await get_tree().process_frame
		_assert(absf(hs.characters[perso_ami].x - depart) > 1.0, "The friend's order reaches the host (hero moved %.0f px)" % absf(hs.characters[perso_ami].x - depart))
		_assert(cs.characters[perso_ami].x == hs.characters[perso_ami].x, "The friend sees their hero where the host has it")
		# orders for someone else's character are refused
		var autre: int = hs.no_perso
		_assert(not SessionReseau.commandes_permises(hs, perso_ami, [{"c": GameSimulation.C_DEPLACER, "i": autre, "v1": 0, "v2": 0}]), "A friend cannot order the host's hero")
		# the friend's hero file, saved on their side from the replica, is the host's
		var p_hote: Dictionary = hs.characters[perso_ami].to_persistent_dict()
		var p_ami: Dictionary = cs.characters[perso_ami].to_persistent_dict()
		var ecarts_p: Array[String] = []
		for k in p_hote:
			if str(p_hote[k]) != str(p_ami.get(k)):
				ecarts_p.append(k)
		_assert(ecarts_p.is_empty(), "The friend's hero file from the replica matches the host's (%s)" % ", ".join(ecarts_p))
		# a co-op save names the friends; loaded without them, their heroes play as AI
		_assert(hs.heros_distants.has("AmiReseauTest"), "The host's world lists the friend's hero")
		var sim_charge := GameSimulation.new()
		sim_charge.from_save_dict(hs.to_save_dict(), false)
		_assert(sim_charge.characters[perso_ami].name == "AmiReseauTest" and sim_charge.characters[perso_ami].is_ai, "A co-op save loaded alone: the friend's hero plays as AI")
		VB.sim = hs
		# a friend not in the world takes a free place in the host's team
		var tard := VendettaCharacter.new()
		tard.init(0)
		tard.changer_race_personnage(0)
		tard.name = "AmiTardifTest"
		var place: int = SessionReseau.placer_heros(hs, tard.to_persistent_dict())
		_assert(place >= 0 and hs.characters[place].name == "AmiTardifTest" and hs.characters[place].team_id == hs.get_player().team_id, "A late friend's hero takes a place in the host's team")
	# the friend leaves: their hero plays on by itself
	sc.fermer()
	for _i in range(120):
		await get_tree().process_frame
		if sh.noms.size() == 1:
			break
	_assert(sh.noms.size() == 1 and hs.characters[perso_ami].is_ai, "A friend who leaves: the lobby drops them, their hero goes on as AI")
	sh.fermer()
	sh.queue_free()
	sc.queue_free()
	# A friend's game screen: the game scene takes the replica and applies the
	# host's deltas as they come (the Reseau autoload set up as a client)
	var hs2 := GameSimulation.new()
	hs2.setup_custom_world(GameConfig)
	var hote2 := Replication.Hote.new(hs2)
	Reseau.client = Replication.Client.new(GameSimulation.new())
	Reseau.client.initialiser(hote2.complet(), 1)
	Reseau.actif = true
	Reseau.est_hote = false
	var gw_client: Node = (load("res://scenes/game_world.tscn") as PackedScene).instantiate()
	add_child(gw_client)
	Reseau._recevoir_delta(SessionReseau._compresser(hote2.delta()))
	_assert(Reseau.en_chargement and Reseau._file.size() == 1 and not gw_client.lancee, "What comes during a friend's loading waits")
	if not gw_client.charge:
		await gw_client.chargement_termine
	_assert(gw_client.lancee and not Reseau.en_chargement and Reseau._file.is_empty(), "...and is applied before the game begins")
	_assert(gw_client.sim == Reseau.client.sim and gw_client.sim.mode_reseau == GameSimulation.RESEAU_CLIENT, "A friend's game screen shows the host's world")
	var avant_t: int = gw_client.sim.duree_partie
	for _t in range(3):
		VB.sim = hs2
		hs2.step_tick()
		Reseau._recevoir_delta(SessionReseau._compresser(hote2.delta()))
	await get_tree().process_frame
	_assert(gw_client.sim.duree_partie == hs2.duree_partie and gw_client.sim.duree_partie > avant_t and gw_client._tick_accum < 0.5, "The friend's screen follows the host's ticks")
	gw_client.queue_free()
	Reseau.fermer()
	await get_tree().process_frame
	VB.sim = vb_avant


func _test_interface_joueur() -> void:
	print("[5b] InterfaceJoueur: keys, pause, army selection, placement, dialogue, hotkeys...")
	GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
	GameConfig.use_premade_map = false
	GameConfig.world_width = 80
	GameConfig.world_height = 60
	GameConfig.world_preset_idx = 1
	GameConfig.resource_count = 20
	GameConfig.set_selected_characters([])
	GameConfig.selected_character_name = ""
	GameConfig.fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 6, "name": "A"},
		{"people_idx": 0, "team_id": 2, "citizens": 6, "name": "B"},
	]
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var ij := InterfaceJoueur.new(sim)
	var p: VendettaCharacter = sim.get_player()
	sim._commandes.clear()

	# ---- windows and pause (Touches.ini scan codes)
	ij.presser_touche(48, false, false, false, false, Rect2())
	_assert(ij.boutons_infos[0] and ij.fenetres_visibles[0], "B (48) opens the building window")
	ij.presser_touche(46, false, false, false, false, Rect2())
	_assert(ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS] and ij.fenetres_visibles[8], "C (46) opens the Constructions window")
	ij.presser_touche(68, false, false, false, false, Rect2())
	_assert(sim.paused and ij.boutons_infos[7], "F10 (68) presses the pause button")
	ij.presser_touche(68, false, false, false, false, Rect2())
	_assert(not sim.paused, "F10 again releases the pause")
	ij.presser_touche(57, false, false, false, false, Rect2())
	_assert(not ij.boutons_infos[0] and not ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS], "Space (57) closes every window")
	p.hp = maxf(10.0, p.hp)
	sim._commandes.clear()
	ij.presser_touche(49, false, false, false, false, Rect2())
	_assert(_cmds(sim, GameSimulation.C_TROUVER_CHATEAU_ENNEMI) == 1, "N (49) queues TrouverChateauEnnemi")
	sim._commandes.clear()
	ij.presser_touche(78, false, false, false, false, Rect2())
	ij.presser_touche(74, false, false, false, false, Rect2())
	ij.presser_touche(74, false, false, false, false, Rect2())
	ij.presser_touche(74, false, false, false, false, Rect2())
	_assert(is_equal_approx(ij.zoom, WorldRenderer.ZOOM_MIN), "Zoom - goes below the default, down to ZOOM_MIN (got %.2f)" % ij.zoom)
	ij.zoom = 1.0
	ij.presser_touche(59, false, false, false, false, Rect2())
	_assert(_cmds(sim, GameSimulation.C_TROUVER_RESSOURCE) == 1, "F1 (59) queues TrouverRessource")
	sim._commandes.clear()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_B
	_assert(InterfaceJoueur.scan_code(ev) == 48, "Godot physical B -> DIK 48")
	ev.physical_keycode = KEY_Q
	_assert(InterfaceJoueur.scan_code(ev) == 16, "Godot physical Q (AZERTY A) -> DIK 16")

	# ---- army: selection box, move order, deselection
	var soldat: VendettaCharacter = null
	for c in sim.characters:
		if c.id != p.id and c.team_id == p.team_id and c.alive and not c.is_projectile:
			soldat = c
			break
	_assert(soldat != null, "An ally exists to become a soldier")
	if soldat != null:
		soldat.master_id = p.id
		soldat.incommandable = false
		soldat.choose_ai = true
		p.soldiers_count = 1
		p.hp = maxf(p.hp, 10.0)
		var box := Rect2(soldat.x - 4.0, soldat.y - 4.0, float(soldat.width + 8), float(soldat.height + 8))
		var ok: bool = ij.selectionner_soldats(box, false, false, true, false, true)
		_assert(ok and ij.armee_selectionnee and ij.soldats_selectionnes.has(soldat.id), "Selection box selects the soldier")
		_assert(_cmds(sim, GameSimulation.C_DEFINIR_IA) >= 1, "Selected soldier gets Cmd_Perso_Definir_IA False")
		sim.lire_commandes()
		var vide := Vector2(-1, -1)
		for k in range(400):
			var tx: float = 32.0 + float((k * 37) % maxi(1, sim.world.pixel_w - 64))
			var ty: float = 32.0 + float((k * 53) % maxi(1, sim.world.pixel_h - 64))
			if int(sim.type_curseur(VB.clng(tx), VB.clng(ty), false, true)[0]) == 0:
				vide = Vector2(tx, ty)
				break
		_assert(vide.x >= 0.0, "Found an empty terrain point")
		sim._commandes.clear()
		ij.clic_gauche_armee(vide.x, vide.y, false)
		_assert(sim._commandes.size() >= 1, "Left release with an army orders the soldiers (got %d)" % sim._commandes.size())
		sim._commandes.clear()
		ij.clic_droit_armee(Rect2(vide, Vector2.ZERO), false, false)
		_assert(not ij.armee_selectionnee, "Right release on empty terrain deselects the army")
		var vie: float = p.hp
		p.hp = 0.0
		ij.armee_selectionnee = true
		ij.verifier_armee()
		_assert(not ij.armee_selectionnee, "A dead hero has no army")
		p.hp = vie
		sim._commandes.clear()

	# ---- building placement (TypeCurseur 2 / 3), Shift keeps the cursor
	var bt: int = -1
	for b in GameDB.buildings_sorted:
		if int(GameDB.buildings[b].get("age", 1)) <= 1 and not bool(GameDB.buildings[b].get("emperor_only", false)):
			bt = b
			break
	p.gold = 100000.0
	for r in range(GameDB.resources.size()):
		p.resources[r] = p.get_max_ressources(r)
	p.in_own_castle = false
	p.in_own_house = false
	if bt >= 0 and p.peut_construire_maison(bt):
		ij.no_batiment = bt
		var lieu := Vector2(-1, -1)
		for k in range(600):
			var tx2: float = 80.0 + float((k * 41) % maxi(1, sim.world.pixel_w - 160))
			var ty2: float = 80.0 + float((k * 67) % maxi(1, sim.world.pixel_h - 160))
			if ij.emplacement_valide(Vector2(tx2, ty2), 12.0):
				lieu = Vector2(tx2, ty2)
				break
		_assert(lieu.x >= 0.0, "Found a valid building spot")
		_assert(int(ij.calculer_curseur(lieu, 12.0, false)[0]) == 2, "Cursor 2 on a valid spot")
		# who or what stands there does not matter, but the buildings of others do
		var pose: Vector2i = ij.position_batiment(lieu, 12.0)
		var passant: VendettaCharacter = null
		for c: VendettaCharacter in sim.characters:
			if c.team_id != p.team_id and c.is_alive():
				passant = c
				break
		if passant != null:
			var ou := Vector2i(passant.x, passant.y)
			passant.x = pose.x + 10
			passant.y = pose.y + 10
			_assert(ij.emplacement_valide(lieu, 12.0), "An enemy or an animal there does not forbid to build")
			passant.x = ou.x
			passant.y = ou.y
		var gis: ResourceNode = sim.resources[0]
		var gis_ou := Vector2i(gis.x, gis.y)
		gis.x = pose.x
		gis.y = pose.y
		_assert(ij.emplacement_valide(lieu, 12.0) and not sim.ai.batissable(p.id, bt, pose.x, pose.y, true), "Nor does a deposit; the computer keeps off it")
		gis.x = gis_ou.x
		gis.y = gis_ou.y
		for proprio: int in [p.id, (p.id + 1) % sim.houses.size()]:
			var m_: VendettaBuilding = sim.houses[proprio]
			var avant_m: Array = [m_.x, m_.y, m_.width, m_.height, m_.hp, m_.built]
			m_.x = pose.x + 5
			m_.y = pose.y + 5
			m_.width = 40
			m_.height = 40
			m_.hp = 10.0
			m_.built = true
			_assert(m_.is_visible() and ij.emplacement_valide(lieu, 12.0) == (proprio == p.id), "One's own old house gives way, another's does not")
			m_.x = avant_m[0]
			m_.y = avant_m[1]
			m_.width = avant_m[2]
			m_.height = avant_m[3]
			m_.hp = avant_m[4]
			m_.built = avant_m[5]
		_assert(ij.placer_batiment(lieu, 12.0, false, true) and ij.no_batiment == bt, "Shift keeps the placement cursor")
		_assert(_cmds(sim, GameSimulation.C_CREER_MAISON_COORDONNEES) == 1, "Cmd_Perso_Creer_Maison queued")
		ij.placer_batiment(lieu, 12.0, false, false)
		_assert(ij.no_batiment == -1, "Without Ctrl / Shift the placement ends")
		ij.no_batiment = bt
		p.gold = 0.0
		for r in range(GameDB.resources.size()):
			p.resources[r] = 0.0
		if not p.peut_construire_maison(bt):
			ij.calculer_curseur(lieu, 12.0, false)
			_assert(ij.no_batiment == -1, "Placement ends when the house cannot be paid any more")
	sim._commandes.clear()

	# ---- dialogue bar (Dialogue_Valider)
	ij.presser_touche(86, false, false, false, false, Rect2())
	_assert(ij.afficher_dialogue, "'<' (86) opens the dialogue bar")
	for ch in "_heure=5":
		ij.touche_dialogue(0, false, ch)
	ij.touche_dialogue(203, false, "")
	ij.touche_dialogue(205, false, "")
	ij.touche_dialogue(28, false, "")
	_assert(sim.heures == 5 and not ij.afficher_dialogue, "_heure=5 sets the hour and closes the bar (got %d)" % sim.heures)
	ij.afficher_dialogue = true
	for ch in "Salut":
		ij.touche_dialogue(0, false, ch)
	ij.touche_dialogue(28, false, "")
	_assert(_cmds(sim, GameSimulation.C_ENVOYER_COMMENTAIRE) == 1, "A message is sent as a comment command")
	ij.afficher_dialogue = true
	ij.touche_dialogue(200, false, "")
	_assert(ij.dialogue_texte1 == "Salut", "Up recalls the previous message (got '%s')" % ij.dialogue_texte1)
	ij.touche_dialogue(1, false, "")
	_assert(not ij.afficher_dialogue and ij.dialogue_texte1 == "", "Esc cancels the dialogue")
	sim._commandes.clear()

	# ---- hotkey assignment over an inventory slot, then equip with the key
	var oi: int = -1
	for o in range(GameDB.objects.size()):
		if not bool(GameDB.objects[o].get("usable", false)) and int(GameDB.objects[o].get("category", -1)) == 2:
			oi = o
			break
	if oi >= 0:
		for i in range(p.inventory.size()):
			p.inventory[i]["obj_idx"] = -1
			p.inventory[i]["count"] = 0
		p.objet_ajouter_inventaire(oi)
		_assert(ij.touche_sur_objet(0, 4) == 0 and int(p.obj_hotkeys.get(oi, 0)) == 3, "Key 3 (DIK 4) over the slot sets hotkey 3")
		ij.presser_touche(4, false, false, false, false, Rect2())
		_assert(_cmds(sim, GameSimulation.C_OBJET_EQUIPER) == 1, "Key 3 equips the object with that hotkey")
		ij.touche_sur_objet(0, 11)
		_assert(int(p.obj_hotkeys.get(oi, 0)) == -1, "Key 0 (DIK 11) over the slot clears the hotkey")
	sim._commandes.clear()

	# ---- tooltips
	for c in sim.characters:
		if c.team_id != p.team_id and c.alive and not c.is_projectile:
			_assert(ij.info_bulle_terrain(9, c.id).begins_with("&"), "Enemy tooltip is red")
			break

	# ---- skills window: Actualiser_Competences (TabComp snapshot)
	ij.tab_comp.clear()
	ij.competences_toutes = false
	ij.competences_tri = 0
	ij.fenetres_visibles[3] = true
	_assert(ij.tab_comp.is_empty(), "Opening the skills window does not rebuild TabComp")
	ij.actualiser_competences(p, sim.houses[p.id])
	var attendu: int = 0
	for i in range(p.special_skills.size()):
		if p.lvl_special_skills[i] > 0 or p.progression_comp_speciale(i) > 0.0:
			attendu += 1
	for i in range(p.resource_skills.size()):
		if p.resource_skills[i] > 0 or p.progression_comp_ressource(i) > 0.0:
			attendu += 1
	for i in range(p.service_skills.size()):
		if p.lvl_service_skills[i] > 0 or p.progression_comp_service(i) > 0.0:
			attendu += 1
	for i in range(1, p.object_skills.size()):
		var j: int = int(GameDB.object_skills[i].get("list_order", i))
		if p.lvl_object_skills[j] > 0 or p.progression_comp_objet(j) > 0.0:
			attendu += 1
	_assert(ij.tab_comp.size() == attendu, "TabComp keeps skills with a level or progress (got %d, expected %d)" % [ij.tab_comp.size(), attendu])
	var ok_nom := true
	for r in ij.tab_comp:
		if not str(r["nom"]).ends_with(" :"):
			ok_nom = false
	_assert(ok_nom, "Every TabComp name ends with \" :\"")
	ij.bouton_competences(3)
	var toutes: int = p.special_skills.size() + p.resource_skills.size() + p.service_skills.size() + maxi(0, p.object_skills.size() - 1)
	_assert(ij.tab_comp.size() == toutes, "AfficherToutes lists every skill but object skill 0 (got %d, expected %d)" % [ij.tab_comp.size(), toutes])
	var pmr: int = int(GameDB.persos_cfg.get("max_resources", 20))
	var r0: Dictionary = {}
	for r in ij.tab_comp:
		if str(r["nom"]) == str(VB.res(0).get("skill_name", "")) + " :":
			r0 = r
	_assert(not r0.is_empty() and int(r0["valeur"]) == p.get_niveau_comp_ressources(0) + pmr, "Resource skills show level + PersosMaxRessources")
	ij.bouton_competences(1)
	var trie := true
	for i in range(1, ij.tab_comp.size()):
		if VB.str_gt(str(ij.tab_comp[i - 1]["nom"]), str(ij.tab_comp[i]["nom"])):
			trie = false
	_assert(trie, "Tri 1: names in binary order")
	ij.bouton_competences(2)
	var avant: Array = ij.tab_comp.duplicate()
	ij.bouton_competences(0)
	ij.bouton_competences(2)
	_assert(ij.tab_comp == avant, "Tri 2 is stable (bubble sort)")
	for i in range(1, ij.tab_comp.size()):
		if float(ij.tab_comp[i - 1]["valeur"]) + float(ij.tab_comp[i - 1]["niv_plus"]) < float(ij.tab_comp[i]["valeur"]) + float(ij.tab_comp[i]["niv_plus"]):
			trie = false
	_assert(trie, "Tri 2: value + progress, highest first")
	# Bestiary: alphabetical over NomMPluriel, binary compare, cached
	var alpha: Array[int] = DocumentsStastistiques._bestiaire_ordre_alpha()
	var alpha_ok: bool = alpha.size() == GameDB.races.size()
	for i in range(1, alpha.size()):
		if VB.str_gt(str(GameDB.races[alpha[i - 1]].get("name_m_plural", "")), str(GameDB.races[alpha[i]].get("name_m_plural", ""))):
			alpha_ok = false
	_assert(alpha_ok and DocumentsStastistiques._bestiaire_ordre_alpha() == alpha, "Bestiaire_Ordre_Alpha: every race, NomMPluriel binary order")
	var cd: Array = GameSimulation.cfg_degats.get("couleurs", [])
	_assert(cd.size() == 3 and cd[0] == Color8(255, 0, 0) and cd[1] == Color8(0, 0, 255) and cd[2] == Color8(255, 255, 0), "Combat.ini damage colours: &HFF& red, &HFF0000& blue, &HFFFF& yellow (BGR)")
	_assert(VB.str_gt("b", "a") and VB.str_gt("a", "Z") and VB.str_gt("é", "z") and VB.str_gt("Œ", "z") and not VB.str_gt("Œ", "é") and VB.str_gt("ab", "a"), "Option Compare Binary follows Windows-1252 bytes")


## frmOptions (OptionsJeu) and ClsJeuStastistiques / Document_Stastistiques
func _test_options_et_stastistiques() -> void:
	print("[5d] frmOptions round trip, AfficherDegats quirk, statistics document...")
	GameDB.set_language(0)
	var sauve_settings: Dictionary = SaveManager.settings.duplicate(true)
	var sauve_ini: Dictionary = SaveManager.options_ini.duplicate(true)
	var sauve_degats: int = SaveManager.afficher_degats_session
	SaveManager.options_ini.clear()
	_assert(not DocumentsStastistiques.afficher_stastistiques_en_quittant(), "Doc_Stastistiques does not open on exit by default")
	SaveManager.options_ini = sauve_ini.duplicate(true)
	var v: Dictionary = OptionsJeu.charger()
	for champ in OptionsJeu.CHAMPS.keys():
		_assert(v.has(champ), "Form_Load fills %s" % champ)
	OptionsJeu.appliquer(v.duplicate())
	var v2: Dictionary = OptionsJeu.charger()
	var diff: Array = []
	for k in v.keys():
		if str(v[k]) != str(v2.get(k)):
			diff.append("%s: %s -> %s" % [k, v[k], v2.get(k)])
	_assert(diff.is_empty(), "cmdOK then Form_Load keeps every value (diff %s)" % str(diff))
	# A changed option reaches the INI the game reads
	v2["CheckMessagesAfficherArgent"] = not bool(v["CheckMessagesAfficherArgent"])
	v2["SliderVitesse"] = 17
	OptionsJeu.appliquer(v2)
	var msg: VendettaIni = SaveManager.lire_ini(GameDB.lang_dir + "Messages.ini")
	_assert((msg.get_int("Messages", "AfficherArgent", -1) != 0) == bool(v2["CheckMessagesAfficherArgent"]), "Messages.ini AfficherArgent follows the checkbox")
	_assert(SaveManager.lire_ini("Jeu.ini").get_int("Jeu", "Vitesse", 0) == 17, "Jeu.ini Vitesse follows the slider")
	# AffDegat.Definir_AfficherDegats writes "AfficherInfoBulle": the choice lasts the session only
	var fichier_degats: bool = SaveManager.lire_ini("Combat.ini").get_int("Degats", "AfficherDegats", 1) != 0
	v2["CheckAfficherDegats"] = not fichier_degats
	OptionsJeu.appliquer(v2)
	_assert(SaveManager.afficher_degats() == (not fichier_degats), "AfficherDegats changed for the session")
	_assert((SaveManager.lire_ini("Combat.ini").get_int("Degats", "AfficherDegats", 1) != 0) == fichier_degats, "Combat.ini AfficherDegats left unchanged (VB key bug)")
	SaveManager.afficher_degats_session = -1
	_assert(SaveManager.afficher_degats() == fichier_degats, "Next launch reads AfficherDegats again")
	# Unchecked EnregistrerStastistiques forces AfficherStastistiquesEnQuittant off
	SaveManager.definir_option_ini("Documents.ini", "Documents", "EnregistrerStastistiques", "0")
	SaveManager.definir_option_ini("Documents.ini", "Documents", "AfficherStastistiquesEnQuittant", "1")
	_assert(not bool(OptionsJeu.charger()["CheckAfficherStastistiquesEnQuittant"]), "Stastistiques on exit needs EnregistrerStastistiques")

	# Statistics document
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var p: VendettaCharacter = sim.get_player()
	_assert(sim.stastistiques.nombre_persos() >= 1, "Stastistiques.Init keeps the human heroes")
	var chemin: String = "user://_test_stastistiques.html"
	DirAccess.remove_absolute(chemin)
	sim.stastistiques.document(sim, chemin)
	_assert(not FileAccess.file_exists(chemin), "No document when EnregistrerStastistiques = 0")
	SaveManager.definir_option_ini("Documents.ini", "Documents", "EnregistrerStastistiques", "1")
	p.kills_chars += 3
	var race: int = 1 if GameDB.races.size() > 1 else 0
	p.set_bestiaire(race, p.get_bestiaire(race) + 2)
	sim.stastistiques.fin_partie(sim)
	_assert(p.temp_effects.is_empty(), "Fin_Partie clears the temporary effects")
	sim.stastistiques.document(sim, chemin)
	_assert(FileAccess.file_exists(chemin), "Document_Stastistiques written")
	if FileAccess.file_exists(chemin):
		var octets: PackedByteArray = FileAccess.get_file_as_bytes(chemin)  # ANSI, as VB
		var latin := ""
		for b in octets:
			latin += char(b)
		_assert(latin.begins_with("<HTML><BODY>\r\n<B>"), "PageDebut then the date in <B>...<B>")
		_assert(latin.contains("<td align=center><B>PERSONNAGES</B></td>") and latin.contains("<td><B>BESTIAIRE</B></td>"), "Header cells (bold, centred / left)")
		_assert(latin.contains("<td align=center>%s</td>" % p.name), "Hero row")
		_assert(latin.contains("%d Personnages" % p.kills_chars), "Frags cell")
		_assert(latin.contains("2 " + str(GameDB.races[race]["name_m_plural"])), "Bestiary gain uses the plural name")
		_assert(latin.ends_with("</TABLE></BODY></HTML>\r\n"), "PageFin")
	DirAccess.remove_absolute(chemin)

	SaveManager.settings = sauve_settings
	SaveManager.options_ini = sauve_ini
	SaveManager.afficher_degats_session = sauve_degats
	SaveManager.save_settings()
	SaveManager.recharger_options()



func _test_affichage() -> void:
	print("[5f] Screen sizes, pixel scale, smooth motion, builders on top, effect glow...")
	# Auto scale: height / 720 in half steps, as long as a 1024 x 672 interface fits
	_assert(DisplaySettings.auto_scale(Vector2i(1920, 1080)) == 1.5, "1920x1080 -> x1.5 (got %s)" % DisplaySettings.auto_scale(Vector2i(1920, 1080)))
	_assert(DisplaySettings.auto_scale(Vector2i(1920, 1200)) == 1.5, "1920x1200 -> x1.5")
	_assert(DisplaySettings.auto_scale(Vector2i(1366, 768)) == 1.0, "1366x768 -> x1")
	_assert(DisplaySettings.auto_scale(Vector2i(1600, 900)) == 1.0, "1600x900 -> x1 (x1.5 would leave less than 672 lines)")
	_assert(DisplaySettings.auto_scale(Vector2i(2560, 1600)) == 2.0, "2560x1600 -> x2")
	_assert(DisplaySettings.auto_scale(Vector2i(2560, 1440)) == 2, "2560x1440 -> x2")
	_assert(DisplaySettings.auto_scale(Vector2i(3440, 1440)) == 2, "3440x1440 -> x2")
	_assert(DisplaySettings.auto_scale(Vector2i(3440, 1371)) == 2, "3440x1440 maximized window -> x2")
	_assert(DisplaySettings.auto_scale(Vector2i(3840, 2160)) == 3, "3840x2160 -> x3")
	_assert(DisplaySettings.auto_scale(Vector2i(800, 600)) == 1, "Small windows stay at x1")
	_assert(DisplaySettings.scale_for(Vector2i(1920, 1080), 4) == 2, "A manual factor is capped to keep 640x480")
	_assert(DisplaySettings.scale_for(Vector2i(1920, 1080), 2) == 2, "A manual factor that fits is kept")
	var tailles: Array[Vector2i] = DisplaySettings.window_sizes(Vector2i(2560, 1440))
	_assert(tailles.has(Vector2i(2560, 1440)) and tailles.has(Vector2i(1920, 1080)) and not tailles.has(Vector2i(3840, 2160)), "Window sizes fit the screen and include it (%s)" % str(tailles))
	_assert(DisplaySettings.window_sizes(Vector2i(1700, 1000)).back() == Vector2i(1700, 1000), "An unusual screen size is offered too")
	_assert(OptionsJeu.resolutions()[0] == Vector2i.ZERO and not OptionsJeu.resolutions().has(DisplaySettings.screen_size()), "ComboResolution starts with the screen's size, listed once")
	var defauts: Dictionary = (load("res://scripts/core/save_manager.gd").new() as Node).settings
	_assert(bool(defauts["fullscreen"]) and int(defauts["window_width"]) == 0, "By default: full screen at the screen's size")
	var sauve_l: int = int(SaveManager.settings["window_width"])
	var sauve_h: int = int(SaveManager.settings["window_height"])
	SaveManager.settings["window_width"] = DisplaySettings.screen_size().x
	SaveManager.settings["window_height"] = DisplaySettings.screen_size().y
	_assert(SaveManager.resolution() == Vector2i.ZERO, "A saved size equal to the screen is the screen entry")
	SaveManager.settings["window_width"] = 1280
	SaveManager.settings["window_height"] = 720
	_assert(SaveManager.resolution() == Vector2i(1280, 720), "A smaller saved size is kept")
	SaveManager.settings["window_width"] = sauve_l
	SaveManager.settings["window_height"] = sauve_h
	_assert(ProjectSettings.get_setting("display/window/size/mode") == DisplayServer.WINDOW_MODE_FULLSCREEN, "The game window opens in full screen")
	# Automatique: whole-factor scale; a chosen resolution: rendered at that
	# size and stretched to the window / screen, shape kept
	var auto_m: Dictionary = DisplaySettings.mode_affichage(Vector2i(3440, 1440), Vector2i.ZERO, 0)
	_assert(auto_m["mode"] == Window.CONTENT_SCALE_MODE_DISABLED and auto_m["facteur"] == 2.0, "Automatique on 3440x1440: x2 (%s)" % str(auto_m))
	var fixe: Dictionary = DisplaySettings.mode_affichage(Vector2i(3440, 1440), Vector2i(1280, 720), 0)
	_assert(fixe["mode"] == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and fixe["taille"] == Vector2i(1280, 720) and fixe["facteur"] == 1.0 and fixe["echelle"] == 2,
		"1280x720 on a 3440x1440 screen: rendered at 1280x720, shown x2 (%s)" % str(fixe))
	var m_1200: Dictionary = DisplaySettings.mode_affichage(Vector2i(1920, 1200), Vector2i(1920, 1200), 0)
	_assert(m_1200["taille"] == Vector2i(1280, 800) and m_1200["echelle"] == 1.5, "1920x1200 chosen: laid out at 1280x800 (interface x1.5) (%s)" % str(m_1200))
	var m_x3: Dictionary = DisplaySettings.mode_affichage(Vector2i(3440, 1440), Vector2i(2560, 1440), 3)
	_assert(m_x3["taille"] == Vector2i(853, 480) and m_x3["echelle"] == 3.0, "2560x1440 with interface x3: laid out at 853x480 (%s)" % str(m_x3))
	_assert(DisplaySettings.taille_fenetre(Vector2i(1920, 1080), Vector2i(3440, 1408)) == Vector2i(1920, 1080), "A window that fits takes the resolution")
	_assert(DisplaySettings.taille_fenetre(Vector2i(3440, 1440), Vector2i(3440, 1408)) == Vector2i(3363, 1408), "A window too big for the screen shrinks, same shape")
	_assert(int(SaveManager.settings.get("settings_version", 0)) == SaveManager.SETTINGS_VERSION, "Settings carry their version")

	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var r := WorldRenderer.new()
	get_tree().root.add_child(r)
	r.bind_simulation(sim)
	var p: VendettaCharacter = sim.get_player()
	# Smooth motion: drawn between the positions before and after a tick
	r._lisser = true
	var depart := Vector2(p.x, p.y)
	r.avant_tick()
	p.x += 10.0
	r.interp_alpha = 0.5
	_assert(r.position_affichee(p).is_equal_approx(depart + Vector2(5.0, 0.0)), "Halfway through a tick, drawn halfway (%s)" % str(r.position_affichee(p)))
	r.interp_alpha = 1.0
	_assert(r.position_affichee(p).is_equal_approx(Vector2(p.x, p.y)), "At the end of the tick, drawn where the simulation is")
	r.interp_alpha = 0.5
	p.x += 400.0
	_assert(r.position_affichee(p).is_equal_approx(Vector2(p.x, p.y)), "A teleport is not lerped")
	r.figer()
	_assert(r.position_affichee(p).is_equal_approx(Vector2(p.x, p.y)), "Paused: drawn where the simulation is")
	r._lisser = false
	r.avant_tick()
	p.x -= 410.0
	r.interp_alpha = 0.5
	_assert(r.position_affichee(p).is_equal_approx(Vector2(p.x, p.y)), "Smooth motion off: raw positions")
	r._lisser = true

	# Pooled projectile slot reuse must not interpolate backwards from previous impact
	var proj := VendettaCharacter.new()
	proj.init(sim.characters.size())
	proj.is_projectile = true
	proj.master_id = p.id
	proj.x = depart.x + 80.0
	proj.y = depart.y
	proj.hp = 0.0
	sim.characters.append(proj)
	# 1. Next-tick reused projectile slot
	r.avant_tick()
	proj.init(proj.id)
	proj.is_projectile = true
	proj.master_id = p.id
	proj.x = depart.x
	proj.y = depart.y
	proj.hp = 10.0
	r.interp_alpha = 0.5
	_assert(r.position_affichee(proj).is_equal_approx(depart), "Next-tick reused projectile slot is not lerped backwards (%s)" % str(r.position_affichee(proj)))
	# 2. Same-tick reused projectile slot (alive at enemy during avant_tick, dies and respawns before draw)
	proj.x = depart.x + 80.0
	proj.y = depart.y
	proj.hp = 10.0
	r.avant_tick()
	proj.hp = 0.0
	proj.init(proj.id)
	proj.is_projectile = true
	proj.master_id = p.id
	proj.x = depart.x
	proj.y = depart.y
	proj.hp = 10.0
	r.interp_alpha = 0.5
	_assert(r.position_affichee(proj).is_equal_approx(depart), "Same-tick reused projectile slot is not lerped backwards (%s)" % str(r.position_affichee(proj)))
	# 3. Normal in-flight projectile still interpolates smoothly
	r.avant_tick()
	proj.x = depart.x + 16.0
	r.interp_alpha = 0.5
	_assert(r.position_affichee(proj).is_equal_approx(depart + Vector2(8.0, 0.0)), "Normal in-flight projectile interpolates smoothly (%s)" % str(r.position_affichee(proj)))
	# 4. Network client from_dict round-trip preserves spawn_gen and smooth motion
	var gen_host: int = proj.spawn_gen
	var snap: Dictionary = proj.to_dict()
	proj.from_dict(snap)
	_assert(proj.spawn_gen == gen_host and r.position_affichee(proj).is_equal_approx(depart + Vector2(8.0, 0.0)), "from_dict preserves spawn_gen and smooth motion (%d vs %d)" % [proj.spawn_gen, gen_host])
	sim.characters.pop_back()
	r.figer()

	# FrmMoteur2D layers: every building is drawn before every character
	# (Afficher_Batiments then Afficher_Persos), so a unit standing in front
	# of, inside or above a house footprint is never hidden by it
	var h: VendettaBuilding = sim.houses[p.id]
	var h_avant := {"x": h.x, "y": h.y, "built": h.built, "hp": h.hp, "max_hp": h.max_hp}
	var p_avant := [p.in_own_house, p.in_other_house, p.in_own_castle, p.in_other_castle]
	p.in_own_house = false   # out in the world (the hero starts in its castle)
	p.in_other_house = false
	p.in_own_castle = false
	p.in_other_castle = false
	h.built = true
	h.max_hp = 100
	h.hp = 100.0
	h.x = int(p.x) - 8
	h.y = int(p.y) - 16
	r.avant_tick()
	var vue: Rect2 = Rect2(Vector2(p.x, p.y) - Vector2(400.0, 400.0), Vector2(800.0, 800.0))
	_assert(p.y + float(p.height) < float(h.y + h.height), "Staging: the unit's feet are above the house's bottom edge")
	_assert(r._batiments_a_dessiner(vue).has(h), "The house is in the building layer")
	var persos_dessines: Array = r._persos_a_dessiner(vue).map(func(e: Dictionary) -> VendettaCharacter: return e["obj"])
	_assert(persos_dessines.has(p), "The unit is in the character layer, drawn after every building")
	var bats: Array[VendettaBuilding] = r._batiments_a_dessiner(Rect2(-1e6, -1e6, 2e6, 2e6))
	var ordre_ok := true
	for i in range(1, bats.size()):
		if bats[i - 1].y + bats[i - 1].height > bats[i].y + bats[i].height:
			ordre_ok = false
	_assert(ordre_ok, "Buildings are drawn back to front among themselves")
	h.x = int(h_avant["x"])
	h.y = int(h_avant["y"])
	h.built = bool(h_avant["built"])
	h.hp = float(h_avant["hp"])
	h.max_hp = int(h_avant["max_hp"])
	p.in_own_house = p_avant[0]
	p.in_other_house = p_avant[1]
	p.in_own_castle = p_avant[2]
	p.in_other_castle = p_avant[3]

	# ChoisirApparence: "Fixée" (or a metamorphosis) draws the race's fixed
	# sheet even when the hero has layers; otherwise the layers
	var layers_avant: Array[String] = p.appearance_files.duplicate()
	var fixe_avant: bool = p.choose_appearance
	var race_p: Dictionary = GameDB.races[p.race_idx]
	if int(race_p.get("appearance_categories", 0)) > 0:
		p.appearance_files = ["a.png"] as Array[String]
		p.choose_appearance = true
		_assert(AppearanceComposer.utilise_apparence_fixe(p), "Fixée: the fixed sprite sheet is drawn, not the layers")
		p.choose_appearance = false
		_assert(not AppearanceComposer.utilise_apparence_fixe(p), "Personnalisée: the layers are drawn")
		p.appearance_files = [] as Array[String]
		_assert(AppearanceComposer.utilise_apparence_fixe(p), "No layers: the fixed sprite sheet")
	p.appearance_files = layers_avant
	p.choose_appearance = fixe_avant
	_test_tenues()

	# Hit flash after a tick that cost life
	r._effets = true
	r.avant_tick()
	p.hp = maxf(1.0, p.hp - 5.0)
	r.avant_tick()
	_assert(r._flashs.has(p.get_instance_id()), "Losing life starts a hit flash")
	r._suivre_flashs(1.0)
	_assert(not r._flashs.has(p.get_instance_id()), "The flash ends")

	# Effect glow: fire glows orange
	var brasier: int = -1
	for i in range(GameDB.effects.size()):
		if str(GameDB.effects[i].get("file", "")).begins_with("Brasier"):
			brasier = i
	_assert(brasier >= 0, "Brasier effect found")
	if brasier >= 0:
		var lueur: Color = r._couleur_lueur(brasier)
		_assert(lueur.a > 0.1 and lueur.r > lueur.b, "Brasier glows warm (%s)" % str(lueur))

	# world_to_screen / screen_to_world round-trip
	var test_pt := Vector2(p.x + 24.0, p.y - 12.0)
	_assert(r.screen_to_world(r.world_to_screen(test_pt)).is_equal_approx(test_pt), "world_to_screen round-trips with screen_to_world")

	# Floating work card state machine (VendettaHUD.etat_travail_carte)
	var wc_saved_p := {
		"alive": p.alive,
		"moving": p.moving,
		"action": p.action,
		"current_resource": p.current_resource,
		"in_own_house": p.in_own_house,
		"craft_idx": p.craft_idx,
		"craft_progress": p.craft_progress,
		"resources": p.resources.duplicate(),
	}
	var wc_saved_h := {
		"hp": h.hp,
		"max_hp": h.max_hp,
		"built": h.built,
		"building_type": h.building_type,
		"service_type": h.service_type,
		"stock": h.stock,
		"max_stock": h.max_stock,
	}
	p.alive = true
	p.moving = false
	h.max_hp = 100
	h.hp = 100.0
	h.built = true
	h.max_stock = 40.0
	h.stock = 0.0
	p.in_own_house = true

	# Idle in own empty house -> hidden
	p.action = 100
	p.current_resource = -1
	_assert(VendettaHUD.etat_travail_carte(sim, p).is_empty(), "Idle in empty house hides work card")

	# Gathering outside
	p.in_own_house = false
	p.action = 2
	p.current_resource = 0
	var c_gather: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
	_assert(str(c_gather.get("mode", "")) == "gather" and (c_gather.get("inputs", [1]) as Array).is_empty() and bool((c_gather.get("output", {}) as Dictionary).get("active", false)) and c_gather.get("stock") == null, "Gathering card shows output only with no stock")

	# Find a resource with a raw material and one without
	var res_with_mp: int = -1
	var res_mp: int = -1
	var res_no_mp: int = -1
	for ri in range(GameDB.resources.size()):
		if GameDB.resources[ri].is_empty():
			continue
		var mp_i: int = int(GameDB.resources[ri].get("raw_material", -1))
		if mp_i >= 0 and res_with_mp < 0:
			res_with_mp = ri
			res_mp = mp_i
		elif mp_i < 0 and res_no_mp < 0:
			res_no_mp = ri

	p.in_own_house = true
	p.action = 102
	if res_with_mp >= 0:
		p.current_resource = res_with_mp
		p.set_ressource(res_with_mp, 0.0)
		p.set_ressource(res_mp, 5.0)
		h.stock = 0.0
		var c_prod: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
		var prod_in: Array = c_prod.get("inputs", [])
		_assert(str(c_prod.get("mode", "")) == "produce" and prod_in.size() == 1 and int((prod_in[0] as Dictionary).get("res_idx", -1)) == res_mp, "Production card includes raw material input")
		_assert(bool((c_prod.get("output", {}) as Dictionary).get("active", false)) and c_prod.get("stock") == null and not bool(c_prod.get("storing", true)), "Production card hides empty stock while filling carry")

		# Full carry -> storing starts
		p.set_ressource(res_with_mp, p.get_max_ressources(res_with_mp))
		var c_store: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
		_assert(bool(c_store.get("storing", false)) and not bool((c_store.get("output", {}) as Dictionary).get("active", true)) and c_store.get("stock") != null and bool((c_store.get("stock") as Dictionary).get("active", false)), "Production card reveals and highlights stock when storing starts")
		_assert(p.get_action_status_text(sim).contains(GameDB.tr_ui("EtiquetteStock", "Stock")), "Action status text shows stock when storing starts")

		# Carry < max with pre-existing stock -> stock shown calmly (inactive)
		p.set_ressource(res_with_mp, 0.0)
		h.stock = 5.0
		var c_pre: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
		_assert(not bool(c_pre.get("storing", true)) and c_pre.get("stock") != null and not bool((c_pre.get("stock") as Dictionary).get("active", true)), "Production card shows pre-existing stock calmly")

	if res_no_mp >= 0:
		p.current_resource = res_no_mp
		p.set_ressource(res_no_mp, 0.0)
		h.stock = 0.0
		var c_nomp: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
		_assert((c_nomp.get("inputs", [1]) as Array).is_empty(), "Production without raw material has no input chip")

	# Crafting object in a factory
	var fac_bt: int = -1
	var fac_slot: int = -1
	var fac_expected_inputs: int = 0
	for bi in range(GameDB.buildings.size()):
		var co: Array = GameDB.buildings[bi].get("crafted_objects", [])
		for si in range(co.size()):
			var oi: int = int(co[si])
			var pr: Dictionary = VB.of(oi, "price_resources", {})
			var nz: int = 0
			for rk in pr.keys():
				if int(pr[rk]) > 0:
					nz += 1
			if nz > 0:
				fac_bt = bi
				fac_slot = si
				fac_expected_inputs = nz
				break
		if fac_bt >= 0:
			break
	if fac_bt >= 0:
		h.building_type = fac_bt
		h.stock = 0.0
		p.action = 500
		p.craft_idx = fac_slot
		p.craft_progress = 1.0
		var c_craft: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
		var craft_in: Array = c_craft.get("inputs", [])
		_assert(str(c_craft.get("mode", "")) == "craft" and str((c_craft.get("output", {}) as Dictionary).get("kind", "")) == "item" and craft_in.size() == fac_expected_inputs, "Craft card lists all non-zero object ingredients")
		if not craft_in.is_empty():
			_assert(bool((craft_in[0] as Dictionary).get("discrete", false)), "Craft ingredients are marked discrete")

	# Preparing service
	p.action = 600
	p.current_resource = -1
	h.service_type = 1
	h.max_stock = 20.0
	h.stock = 3.0
	var c_srv: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
	_assert(str(c_srv.get("mode", "")) == "service" and bool(c_srv.get("storing", false)) and c_srv.get("stock") != null and bool((c_srv.get("stock") as Dictionary).get("active", false)), "Service card highlights active stock")

	# Idle in own house with non-empty stock
	p.action = 100
	h.stock = 4.0
	var c_idle: Dictionary = VendettaHUD.etat_travail_carte(sim, p)
	_assert(str(c_idle.get("mode", "")) == "idle_stock" and c_idle.get("stock") != null and not bool((c_idle.get("stock") as Dictionary).get("active", true)), "Idle house with stock shows calm stock card")

	# Restore character & house state
	p.alive = bool(wc_saved_p["alive"])
	p.moving = bool(wc_saved_p["moving"])
	p.action = int(wc_saved_p["action"])
	p.current_resource = int(wc_saved_p["current_resource"])
	p.in_own_house = bool(wc_saved_p["in_own_house"])
	p.craft_idx = int(wc_saved_p["craft_idx"])
	p.craft_progress = float(wc_saved_p["craft_progress"])
	p.resources = wc_saved_p["resources"]
	h.hp = float(wc_saved_h["hp"])
	h.max_hp = int(wc_saved_h["max_hp"])
	h.built = bool(wc_saved_h["built"])
	h.building_type = int(wc_saved_h["building_type"])
	h.service_type = int(wc_saved_h["service_type"])
	h.stock = float(wc_saved_h["stock"])
	h.max_stock = float(wc_saved_h["max_stock"])

	r.queue_free()
	await get_tree().process_frame


func _test_messages_et_scripts() -> void:
	print("[5c] ClsJeuMessages port, VBScript engine, Initiation 1 script...")
	GameDB.set_language(0)
	var sim := GameSimulation.new()
	sim.setup_custom_world(GameConfig)
	var p: VendettaCharacter = sim.get_player()
	var m := VendettaMessages.new()
	m.afficher = true          # whatever the saved options say
	m.afficher_argent = true
	m.reset_tracking(sim)
	m.actualiser_messages(p)
	_assert(m.messages.is_empty(), "First Actualiser_Messages only takes the snapshot")
	p.gen_gold = 0.0
	p.gold += 10.0
	m.actualiser_messages(p)
	_assert(m.messages.back() == "- Vous avez gagné 10 pièces d'argent.", "Gold gain message (got %s)" % str(m.messages))
	p.max_hp += 1
	m.actualiser_messages(p)
	_assert(str(m.messages.back()).begins_with("+ Vous avez gagné 1 niveau supplémentaire"), "Experience message uses MessageGain (got %s)" % m.messages.back())
	var r: int = 0 if p.current_resource != 0 else 1
	if r < p.gen_resources.size():
		p.gen_resources[r] = 0.0
	p.set_ressource(r, p.get_ressource(r) + 3.0)
	m.actualiser_messages(p)
	_assert(m.messages.back() == "- Vous avez gagné 3 %s." % str(GameDB.resources[r]["name"]).to_lower(), "Resource gain message (got %s)" % m.messages.back())
	# the balloons: remarks are rationed, players and campaigns are not
	var bulles := BullesParole.new()
	var police_b: Font = ThemeDB.fallback_font
	var gens: Array = sim.characters.filter(func(c: VendettaCharacter) -> bool: return c.id != sim.no_perso and not c.is_projectile).slice(0, 12)
	var maintenant: float = 1000.0
	var nb_admis: int = 0
	for c: VendettaCharacter in gens:
		c.set_visible(true)
		c.speech_text = BullesParole.BAVARDAGE + "Remarque %d" % c.id
		c.speech_time = maintenant
		if bulles.admettre(c, false, maintenant):
			bulles.ajouter(c, false, police_b, maintenant)
			nb_admis += 1
	_assert(gens.size() == 12 and nb_admis == 1, "Twelve remarks at once: one is shown (%d)" % nb_admis)
	for tour in range(10):
		maintenant += 2.0
		for c: VendettaCharacter in gens:
			c.speech_time = maintenant
			if bulles.admettre(c, false, maintenant):
				bulles.ajouter(c, false, police_b, maintenant)
				nb_admis += 1
	_assert(nb_admis == BullesParole.BAVARDS_MAX, "Never more than %d on the screen (%d)" % [BullesParole.BAVARDS_MAX, nb_admis])
	gens[5].speech_text = BullesParole.CHAT + "Bonjour"
	gens[6].speech_text = "Dialogue d'une campagne"
	_assert(bulles.admettre(gens[5], false, maintenant) and bulles.admettre(gens[6], false, maintenant), "A player's words and a campaign's are always shown")
	for c: VendettaCharacter in gens:
		c.speech_text = ""
	_assert(sim.commentaire_message(0, p).begins_with(BullesParole.BAVARDAGE), "The remarks of Commentaires.ini are marked")
	var pris: Array[Rect2] = [Rect2(0.0, 100.0, 80.0, 20.0)]
	_assert(BullesParole.placer(Rect2(40.0, 105.0, 80.0, 20.0), pris, true) and pris[1].end.y < 100.0, "A balloon climbs over another")
	_assert(VendettaMessages.couper(police_b, "a".repeat(200), 100.0, 10, "", true).size() > 5, "An endless word is cut")
	# the console: a history one scrolls
	var police: Font = ThemeDB.fallback_font
	var place_c: Rect2 = VendettaMessages.cadre(Vector2(2.0, 600.0))
	m.clear()
	m.add_message("a#b")
	m._couper_nouveaux(police)
	_assert(m.messages.size() == 1 and m._lignes.size() == 2, "A message of 2 lines (got %s)" % str(m._lignes))
	m.clear()
	m.add_message("- " + "mot ".repeat(60))
	m._couper_nouveaux(police)
	_assert(m._lignes.size() > 2 and m._lignes.all(func(l: Array) -> bool: return police.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, VendettaMessages.TAILLE).x < place_c.size.x), "A long message is cut to the width (%d lines)" % m._lignes.size())
	m.clear()
	for k in range(VendettaMessages.HISTORIQUE + 20):
		m.add_message("message %d" % k)
		if k % 3 == 0:
			m._couper_nouveaux(police)
	m._couper_nouveaux(police)
	_assert(m.messages.size() == VendettaMessages.HISTORIQUE and m._lignes.size() == VendettaMessages.HISTORIQUE and m._lignes[0][0] == "message 20" and m._recul == 0, "The last messages are kept, and the end is in sight (%s)" % str(m._lignes[0]))
	m.molette(1)
	var lue: int = m._lignes.size() - m._recul
	var texte_lu: String = m._lignes[lue - 1][0]
	m.add_message("nouveau")
	m._couper_nouveaux(police)
	_assert(m._lignes[m._lignes.size() - m._recul - 1][0] == texte_lu, "What is being read does not move when a message comes")
	m.presser(place_c, Vector2(m._rainure(place_c).position.x + 1.0, place_c.position.y + 5.0))
	_assert(m.tenue() and m._recul == m._recul_max(), "The scroll bar goes to the oldest ones (%d / %d)" % [m._recul, m._recul_max()])
	m.glisser(place_c, Vector2(0.0, place_c.end.y + 50.0))
	m.lacher()
	_assert(not m.tenue() and m._recul == 0, "...and back")
	m.clear()
	_assert(not m.visible_a_l_ecran(), "Nothing to say: no console")
	sim.chrono_label = "Temps : "
	sim.chrono = 1000
	_assert(m.visible_a_l_ecran() and m._en_vue() == VendettaMessages.LIGNES - 1, "The chrono is pinned at the top")
	sim.chrono_label = ""
	m.afficher_conseil = true
	m.show_tip()
	_assert(not m.messages.is_empty() and str(m.messages[0]).begins_with("Le saviez-vous ?# -"), "Afficher_Conseil: prefix line + tip (got %s)" % (str(m.messages[0]).left(30) if not m.messages.is_empty() else "nothing"))

	# ActualiserLent counter is a Single: at speed 11 it fires on the 12th tick
	var itf: InterfaceJoueur = sim.interface_joueur(0)
	var vitesse: int = sim.speed_hz
	sim.speed_hz = 11
	itf.compteur = 0.0
	var nb_ticks: int = 1
	while not itf.actualiser_lent() and nb_ticks < 50:
		nb_ticks += 1
	_assert(nb_ticks == 12, "ActualiserLent fires every 12 ticks at speed 11 (got %d)" % nb_ticks)
	sim.speed_hz = vitesse

	# ---- VBScript semantics through the campaign host
	sim.evenements = VBScriptEngine.compiler("""Sub Doubler(x)
	x = x * 2
End Sub
Sub Test()
	Dim a, s, n
	a = 7 \\ 2 : s = "x" & a
	If Not 0 Then s = s & "N"
	s = s & CInt(2.5) & CInt(3.5) & (5 Mod 3)
	Select Case a
	Case 1, 2: s = s & "a"
	Case 3 To 4: s = s & "b"
	End Select
	For i = 1 To 3 : s = s & i : Next
	n = 3 : Doubler n : s = s & n
	If "10" > 9 Then s = s & "!"
	Jeu.IntituleChrono = s
End Sub
Sub Erreur()
	Jeu.IntituleChrono = "avant"
	x = 1 / 0
	Jeu.IntituleChrono = "apres"
End Sub
""")
	_assert(sim.evenements.parse_error == "", "Test script parses (%s)" % sim.evenements.parse_error)
	sim.evenements_lancer("Test")
	_assert(sim.chrono_label == "x3N242b1236!", "VBScript semantics (got %s)" % sim.chrono_label)
	sim.evenements_lancer("Erreur")
	_assert(sim.chrono_label == "avant" and sim._derniere_erreur_script != "", "A runtime error stops the run (got %s)" % sim.chrono_label)
	sim.chrono_label = ""

	# ---- Initiation 1: bread with low energy -> eat objective; then victory
	var camp: Dictionary = GameDB.campaigns_list["Francais"][0]
	var ok: bool = sim.setup_campaign(str(camp["name"]), str(camp["missions"][0]), GameConfig)
	_assert(ok, "Initiation 1 loads")
	p = sim.characters[0]
	_assert(not sim.characters[1].is_ai and absf(p.energy - p.max_energy * 0.45) < 0.01, "Commencer: guide not AI, energy 45%")
	p.set_ressource(8, 1.0)
	sim.step_tick()
	_assert(sim.objectives.has("- Manger un morceau de pain."), "Bread + low energy adds the eat objective (got %s)" % str(sim.objectives))
	p.energy = p.max_energy
	sim.step_tick()
	_assert(sim.victoire[0] and sim.objectives.back() == " ", "Energy restored: victory and the blank objective (got %s)" % str(sim.objectives))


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
	for _t in range(40):
		sim.actualiser_effets_visuel()
	_assert(world_sfx_hits.size() == 1 and global_sfx_hits.is_empty(), "An effect plays its sound once, positioned in the world (got %d)" % world_sfx_hits.size())


func _test_gameplay_fixes() -> void:
	print("[5c] Testing resource icons...")
	var comp := AppearanceComposer.new()
	_assert(GameDB.resources.size() == 35, "26 VB resources, 2 of fish, 5 alloys, the meal and the vellum defined")
	for ri in range(GameDB.resources.size()):
		var rtex: Texture2D = comp.get_resource_icon(ri)
		_assert(rtex != null and rtex.get_width() == 64 and rtex.get_height() == 64, "Resource %d icon resolved as 64x64" % ri)
		_assert(rtex is CanvasTexture and (rtex as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Resource %d icon uses linear-mipmap filtering" % ri)
	var gtex: Texture2D = comp.get_tex("Ressources/Pieces d or")
	_assert(gtex != null and gtex.get_width() == 64 and gtex.get_height() == 64, "Gold icon resolved as 64x64")
	_assert(gtex is CanvasTexture and (gtex as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Gold icon uses linear-mipmap filtering")
	var map_rtex: Texture2D = comp.get_tex("Decors/Ressources")
	_assert(map_rtex != null and Vector2i(map_rtex.get_size()) == WorldRenderer.RES_TAILLE * AppearanceComposer.FINESSE * Vector2i(8 * WorldRenderer.RES_VARIANTES, WorldRenderer.RES_RANGS), "Map deposits: three drawings of each kind, with their snow and their feet")
	_assert(map_rtex is CanvasTexture and (map_rtex as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Map deposits are smoothed when scaled")
	# All 23 redesigned medieval-fantasy HUD icons resolve as 64x64 linear-mipmap CanvasTextures
	var hud_ui_icons: Array[String] = []
	for k in VendettaHUD.INFO_ICON_NAMES.values():
		hud_ui_icons.append(str(k))
	for k in VendettaHUD.DEPL_ICON_NAMES.values():
		hud_ui_icons.append(str(k))
	hud_ui_icons.append("act_ai_off")
	hud_ui_icons.append("act_ai_on")
	_assert(hud_ui_icons.size() == 23, "23 HUD UI icon names registered (got %d)" % hud_ui_icons.size())
	for inm in hud_ui_icons:
		var htex: Texture2D = comp.get_tex("Boutons/UI/" + inm)
		_assert(htex != null and htex.get_width() == 64 and htex.get_height() == 64, "HUD icon %s resolved as 64x64" % inm)
		_assert(htex is CanvasTexture and (htex as CanvasTexture).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "HUD icon %s uses linear-mipmap filtering" % inm)


func _test_param_partie() -> void:
	print("[5e] FrmParam model (Partie.ini), hero CRC, hero creation, documents...")
	GameDB.set_language(0)
	var sauve_settings: Dictionary = SaveManager.settings.duplicate(true)
	var sauve_ini: Dictionary = SaveManager.options_ini.duplicate(true)
	SaveManager.options_ini.erase(ParamPartie.FICHIER)
	var ini: VendettaIni = SaveManager.lire_ini(ParamPartie.FICHIER)
	var pp := ParamPartie.new()
	pp.charger()
	_assert(not pp.tailles.is_empty() and not pp.difficultes.is_empty() and not pp.epoques.is_empty(), "Form_Load fills the Partie.ini lists")
	_assert(pp.fiefs.x == ini.get_int("Fiefs", "MinFiefs", -1) and pp.fiefs.y == ini.get_int("Fiefs", "MaxFiefs", -1), "SliderFiefs range comes from Partie.ini")
	if pp.option_carte == 0 and pp.fiefs_actif:
		_assert(pp.fiefs.z == int(pp.tailles[pp.taille].get("fiefs", -1)), "ComboTaille_Click sets the fiefs of the chosen size (load-order quirk)")
		var t_avant: Array = [pp.taille, pp.largeur, pp.hauteur, pp.nombre_arbres, pp.fiefs]
		pp.choisir_taille(3)
		var l6: int = pp.largeur.z
		pp.definir_nombre_peuples(pp.fiefs.z + 2)
		_assert(pp.largeur.z == int(pp.tailles[4]["largeur"]) and pp.largeur.z > l6 and pp.taille == 4, "More peoples: a larger map")
		pp.definir_nombre_peuples(7)
		_assert(pp.largeur.z > l6 and pp.largeur.z < int(pp.tailles[4]["largeur"]), "...between two sizes of the list")
		pp.largeur.z = 200
		pp.definir_nombre_peuples(10)
		_assert(pp.largeur.z == 200, "A size set by hand is kept")
		pp.taille = t_avant[0]
		pp.largeur = t_avant[1]
		pp.hauteur = t_avant[2]
		pp.nombre_arbres = t_avant[3]
		pp.fiefs = t_avant[4]
	# LstCartes_Click: the map's castles fix the number of peoples
	pp.selectionner_onglet(ParamPartie.NOUVEAU_MONDE)
	if not pp.cartes.is_empty():
		pp.choisir_option_carte(1)
		pp.choisir_carte(0)
		_assert(pp.fiefs.z == ParamPartie.nombre_chateaux(pp.cartes[0]) and not pp.fiefs_actif, "A premade map sets fiefs = its castles and locks the slider")
		pp.choisir_option_carte(0)
	# Champ de bataille forces a generated map
	pp.selectionner_onglet(ParamPartie.NOUVELLE_BATAILLE)
	_assert(pp.option_carte == 0 and not pp.option_carte_choisir_active, "The battle tab forces OptionCarte(0) and disables OptionCarte(1)")
	pp.selectionner_onglet(ParamPartie.NOUVEAU_MONDE)
	# EquilibreFiefs: every slider follows the one moved
	pp.definir_equilibre(true)
	pp.definir_villageois(0, 37)
	var tous: bool = true
	for i in range(pp.fiefs.z):
		tous = tous and pp.villageois[i] == 37
	_assert(tous, "With EquilibreFiefs every village slider follows (got %s)" % str(pp.villageois.slice(0, pp.fiefs.z)))
	# TxtNomPerso_Change
	_assert(pp.valider_nom("") == GameDB.tr_ui("ErreurNomPersonnage1"), "Empty name -> ErreurNomPersonnage1")
	_assert(pp.valider_nom("a/b") == GameDB.tr_ui("ErreurNomPersonnage2"), "Forbidden character -> ErreurNomPersonnage2")
	_assert(pp.valider_nom("x.y") == GameDB.tr_ui("ErreurNomPersonnage2"), "A dot is forbidden too")
	# PersoToCRC + CRC16 on a hand-computed hero: "A" & "0" & "0" & six Hex(0) -> sum 449 -> -449 -> &HFFFFFE3F -> "3F" & "FE"
	var zero := VendettaCharacter.new()
	zero.init(0)
	zero.name = "A"
	zero.xp_hp = 0.0
	zero.xp_energy = 0.0
	zero.xp_magic = 0.0
	zero.xp_morale = 0.0
	zero.xp_attack = 0.0
	zero.xp_defense = 0.0
	for a in [zero.xp_special_skills, zero.xp_resource_skills, zero.xp_service_skills, zero.xp_object_skills]:
		for k in range(a.size()):
			a[k] = 0.0
	zero.bestiary.clear()
	_assert(zero.perso_crc() == 0x3FFE, "CRC16 of PersoToCRC matches the VB arithmetic (got %d)" % zero.perso_crc())
	# CmdCreerPerso_Click
	var nom_test: String = "zztest param"
	SaveManager.delete_character("Zztest param")
	pp.actualiser_liste_persos()
	pp.choisir_race(0)
	# The look is chosen before the hero is made, for each race and sex apart
	pp.onglet_personnage = 0
	for r_e in range(pp.races_jouables.size()):
		pp.choisir_race(r_e)
		_assert(pp.porteur() == pp.essai() and pp.essai().race_idx == pp.races_jouables[r_e] and pp.essai().female == pp.feminin, "The hero being made is of race %d" % r_e)
		_assert(not pp.essai().choose_appearance and pp.reglages_apparence().size() >= 4 and pp.fichiers_apparence().size() >= 8, "Layers first, and ready-made heroes to see, for race %d" % r_e)
	pp.choisir_race(1)
	pp.basculer_apparence(true)
	pp.choisir_apparence(true, pp.fichiers_apparence()[3])
	var tenue_vue: String = pp.essai().race_sprite_file
	pp.choisir_race(0)
	_assert(not pp.essai().choose_appearance, "Another race has its own look")
	pp.choisir_race(1)
	_assert(pp.essai().choose_appearance and pp.essai().race_sprite_file == tenue_vue, "Back to a race: its look is still there")
	pp.basculer_apparence(false)
	pp.changer_reglage(pp.reglages_apparence()[0], 1)
	pp.apparence_au_hasard()
	_assert(pp.essai().race_sprite_file == tenue_vue and not pp.essai().choose_appearance, "A random look keeps the other one")
	pp.basculer_apparence(true)
	var couches_vues: Array = pp.essai().appearance_files.duplicate()
	var sexe_vu: bool = pp.feminin
	var cree: String = pp.creer_perso(nom_test)
	_assert(pp.perso.race_idx == pp.races_jouables[1] and pp.perso.female == sexe_vu and pp.perso.choose_appearance and pp.perso.race_sprite_file == tenue_vue
		and pp.perso.appearance_files == couches_vues and pp.porteur() == pp.perso, "The hero is made with the look that was chosen")
	_assert(cree == "Zztest param", "The created hero's name starts with a capital (got %s)" % cree)
	_assert(pp.valider_nom("ZZTEST PARAM") == GameDB.tr_ui("ErreurNomPersonnage3"), "An existing name (any case) -> ErreurNomPersonnage3")
	_assert(pp.nom == cree and pp.onglet_personnage == 1 and pp.onglet_fiche == 4, "The new hero is shown, on the Trésors tab")
	var d: Dictionary = SaveManager.load_character(cree)
	_assert(d.has(VendettaCharacter.CLE_CRC), "A new hero is saved with its CRC")
	var relu := VendettaCharacter.new()
	relu.init(0)
	relu.charger_sauvegarde(d)
	_assert(relu.protege, "The saved CRC makes the hero protected (locker closed)")
	d["xp_hp"] = float(d.get("xp_hp", 0.0)) + 500.0
	var triche := VendettaCharacter.new()
	triche.init(0)
	triche.charger_sauvegarde(d)
	_assert(not triche.protege and not triche.to_persistent_dict().has(VendettaCharacter.CLE_CRC), "An edited hero loses its protection and its CRC")
	var objets_race: Array = VB.race(relu.race_idx).get("objects", [])
	var gratuits_ok: bool = true
	for k in range(objets_race.size()):
		var gratuit: bool = int(VB.of(int(objets_race[k]), "treasure_points", 0)) <= 0
		gratuits_ok = gratuits_ok and bool(d.get("tresors", [])[k]) == gratuit
	_assert(gratuits_ok, "The free treasures are checked, the others not")
	# Export (Document_Perso)
	var doc_perso: String = DocumentsStastistiques.document_perso(pp)
	_assert(doc_perso != "" and FileAccess.file_exists(doc_perso), "MenuPersonnageExporter writes Doc_Perso_<name>")
	if doc_perso != "":
		var t: String = ParamPartie._latin1(FileAccess.get_file_as_bytes(doc_perso))   # written in ANSI
		_assert(t.contains("ZZTEST PARAM") and t.contains("CARACTERISTIQUES"), "The hero page has the name and the characteristics")
		DirAccess.remove_absolute(doc_perso)
	SaveManager.delete_character(cree)
	# remplir_config: difficulty and battle settings reach the game
	pp.actualiser_liste_persos()
	pp.difficulte = pp.difficultes.size() - 1
	pp.selectionner_onglet(ParamPartie.NOUVELLE_BATAILLE)
	if not pp.armees.is_empty() and not pp.objets_armee.is_empty():
		pp.armees[0]["equipement"] = true
		pp.armees[0]["objets"][0] = true
	var cfg: Node = load("res://scripts/core/game_config.gd").new()
	pp.remplir_config(cfg)
	var dif: Dictionary = pp.difficultes[pp.difficulte]
	_assert(cfg.bonus_xp == int(dif.get("bonus_xp", -1)) and is_equal_approx(cfg.castle_hp_coef, float(dif.get("coef_vie_chateaux", -1.0))), "The difficulty gives BonusXP and CoefVieChateaux")
	if not pp.armees.is_empty() and not pp.objets_armee.is_empty():
		_assert(bool(cfg.battle_equip_enabled[0]) and (cfg.battle_objects[0] as Array).size() == 1, "The checked army objects reach the battle")
	cfg.free()
	# Form_Unload then Form_Load keeps the choices
	pp.enregistrer()
	var pp2 := ParamPartie.new()
	pp2.charger()
	_assert(pp2.type_partie == ParamPartie.NOUVELLE_BATAILLE and pp2.difficulte == pp.difficulte, "Form_Unload / Form_Load keep the tab and the difficulty")
	# settings saved before the maps grew
	pp2.choisir_taille(3)
	var l6: int = pp2.largeur.z
	for version in [1, 2]:
		pp2.largeur.z = 384
		pp2.hauteur.z = 384
		pp2.enregistrer()
		SaveManager.definir_option_ini(ParamPartie.FICHIER, "Monde", "VersionTailles", str(version))
		var pp3 := ParamPartie.new()
		pp3.charger()
		_assert(pp3.largeur.z == (l6 if version == 1 else 384) and pp3.hauteur.z == pp3.largeur.z, "Settings with the former size take the new one, once (%d)" % pp3.largeur.z)
	pp.enregistrer()
	# Listes documents
	var documents: Array = [Documents.batiments(), Documents.bestiaire(), Documents.objets(), Documents.ressources(),
		Documents.peuples(), Documents.artworks()]
	for k in range(documents.size()):
		var doc_nom: String = ["batiments", "bestiaire", "objets", "ressources", "peuples", "artworks"][k]
		var chemin: String = documents[k]
		_assert(chemin != "" and FileAccess.file_exists(chemin) and FileAccess.get_file_as_bytes(chemin).size() > 200, "Listes: Document_%s is written" % doc_nom)
		if chemin != "":
			DirAccess.remove_absolute(chemin)
	SaveManager.settings = sauve_settings
	SaveManager.options_ini = sauve_ini
	SaveManager.save_settings()


func _test_menu_principal() -> void:
	print("[6b] Main menu: FrmParam at once, MDI menus, FrmInfoRaces, FrmApparence...")
	GameDB.set_language(0)
	var sauve_settings: Dictionary = SaveManager.settings.duplicate(true)
	var sauve_ini: Dictionary = SaveManager.options_ini.duplicate(true)
	var main_ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var m: Node = main_ps.instantiate()
	get_tree().root.add_child(m)
	await get_tree().process_frame
	# No FrmChargement: the menu opens on FrmParam, which has no Retour button
	_assert(m._setup_panel.visible, "The menu opens on FrmParam")
	_assert(not "_chargement_frame" in m, "FrmChargement (8 buttons, wizard) is gone")
	var retour_vu := false
	for b in m._setup_panel.find_children("*", "Button", true, false):
		if (b as Button).text == GameDB.tr_ui("BoutonRetour", "Retour").replace("&", ""):
			retour_vu = true
	_assert(not retour_vu, "FrmParam has no Retour button")
	# INI: the first of two equal keys wins (GetPrivateProfileString)
	var ini_test := VendettaIni.new()
	ini_test.parse_text("[A]\nCle = 1\n;[B]\nCle = 2\nT(3) = x\nT(3) = y\n")
	_assert(ini_test.get_str("A", "Cle") == "1" and str(ini_test.get_indexed_map("A", "T").get(3, "")) == "x", "INI: a repeated key keeps its first value")
	_assert(is_equal_approx(float(VB.srv(2).get("coefficient", 0.0)), 0.3), "Mercenary bounty coefficient is 0.3, not the commented room service's 120 (got %s)" % str(VB.srv(2).get("coefficient", 0.0)))
	var quitter_vu: Button = null
	var options_vu: Button = null
	for b in m._setup_panel.find_children("*", "Button", true, false):
		if (b as Button).text == GameDB.tr_ui("MenuPartieQuitter", "Quitter").replace("&", ""):
			quitter_vu = b
		elif (b as Button).text == GameDB.tr_ui("MenuOptions", "Options").replace("&", ""):
			options_vu = b
	_assert(quitter_vu != null and options_vu != null and quitter_vu.get_parent() == options_vu.get_parent() and quitter_vu.get_index() == options_vu.get_index() + 1, "A Quitter button sits right after Options")
	_assert(m._setup_panel.quit_requested.is_connected(m._quitter), "Quitter quits the game (saving FrmParam first)")
	# Nouveau personnage: the chosen race's portrait beside its description
	m._setup_panel._rafraichir_nouveau()
	_assert(m._setup_panel._portrait_race.texture != null, "The new hero tab shows the race's portrait")
	var multi_vu: bool = false
	for b in m._setup_panel.find_children("*", "Button", true, false):
		if (b as Button).text == "Multijoueur":
			multi_vu = true
	_assert(multi_vu, "The setup screen has a Multijoueur button")
	m._open_multijoueur()
	await get_tree().process_frame
	await get_tree().process_frame
	var r_multi: Rect2 = m._multijoueur.get_global_rect()
	_assert(m._multijoueur.visible and r_multi.size.y < m.get_viewport_rect().size.y and r_multi.size.x < m.get_viewport_rect().size.x, "The lobby opens inside the screen (%s)" % str(r_multi.size))
	m._multijoueur.hide()
	Reseau.ecouter_lan(false)
	_assert(not m._setup_panel.has_signal("closed"), "FrmParam cannot be closed to another screen")
	_assert(not m.find_children("*", "MenuBar", true, false).is_empty(), "The MDIFrmMain menu bar is there")
	m._open_options_modal()
	m._options_modal._ok()
	_assert(m._setup_panel.visible and not m._options_modal.visible, "Closing the options shows FrmParam again")
	# A hero from the Nouveau personnage frame (the wizard did the same)
	SaveManager.delete_character("Zzwizard")
	m._setup_panel.param.actualiser_liste_persos()
	m._setup_panel.definir_nom_nouveau("zzwizard")
	_assert(m._setup_panel.param.erreur_nom == "", "A valid name")
	m._setup_panel.creer_perso()
	_assert(SaveManager.has_character("Zzwizard"), "CmdCreerPerso creates the hero (capitalised)")
	m._setup_panel.definir_nom_nouveau("zzwizard")
	_assert(m._setup_panel.param.erreur_nom == GameDB.tr_ui("ErreurNomPersonnage3"), "The same name is then refused")
	# A game tab
	m._open_setup(ParamPartie.NOUVELLE_BATAILLE)
	_assert(m._setup_panel.visible and m._setup_panel.param.type_partie == ParamPartie.NOUVELLE_BATAILLE, "FrmParam opens on Champ de bataille")
	# MenuMonde follows the tab
	m._setup_panel.open_tab(ParamPartie.CHARGER_SCENARIO)
	m._setup_panel.actualiser_menus()
	var mm: PopupMenu = m._setup_panel._menu_monde
	_assert(mm.get_item_index(2) >= 0 and not mm.is_item_disabled(0), "On Charger scénario the Mondes menu is enabled with Editer")
	m._setup_panel.open_tab(ParamPartie.CHARGER_MONDE)
	m._setup_panel.actualiser_menus()
	_assert(mm.get_item_index(2) < 0, "On Charger partie Editer is hidden")
	m._setup_panel.open_tab(ParamPartie.NOUVEAU_MONDE)
	m._setup_panel.actualiser_menus()
	_assert(mm.is_item_disabled(0), "Elsewhere the Mondes menu is disabled")
	# FrmInfoRaces (F6): opens on FrmParam's race when its "Nouveau" tab shows
	var pr: ParamPartie = m._setup_panel.param
	var nr: int = pr.races_jouables.size()
	_assert(nr >= 3, "At least three playable races to test FrmInfoRaces")
	if nr >= 3:
		pr.onglet_personnage = 0
		pr.choisir_race(2)
		m._open_races_modal()
		var w: InfoRacesWindow = m._races_modal
		_assert(w.visible and w._liste.item_count == nr and w._liste.is_selected(2), "FrmInfoRaces lists the playable races and selects FrmParam's race")
		w._liste.select(1)
		w._clic(1)
		_assert(pr.race == 1, "LstRaces_Click in FrmInfoRaces moves FrmParam.LstRaces")
		pr.onglet_personnage = 1
		m._open_races_modal()
		_assert(w._liste.is_selected(0) and pr.race == 0, "From the Charger tab it opens on the first race (and FrmParam follows)")
		# Every race: the bars cap at 200, the labels are CSng*100 & "% "
		var ok_barres := true
		var ok_res := true
		var vu_bonus := false
		for k in range(nr):
			w._clic(k)
			var r: Dictionary = GameDB.races[pr.races_jouables[k]]
			if w._barres[0].value > 200.0 or w._lbl_carac[0].text != VB.cstr(VB.csng(VB.csng(float(r.get("coef_hp", 1.0))) * 100.0)) + "% ":
				ok_barres = false
			var res: Array = r.get("resistances", [])
			for j in range(res.size()):
				if float(res[j]) != GameDB.res_default:
					var trouve := false
					for it in range(w._particularites.item_count):
						if w._particularites.get_item_text(it).begins_with(str(GameDB.resistances[j].get("full_name", "")) + " : "):
							trouve = true
					if not trouve:
						ok_res = false
			if w._bonus.item_count > 0 and w._bonus.get_item_text(0).begins_with("+"):
				vu_bonus = true
		_assert(ok_barres, "Characteristic bars cap at 200 with CStr labels")
		_assert(ok_res, "Every non-default resistance is listed in Particularités")
		_assert(vu_bonus, "Skill coefficients above 1 show as + bonuses")
		w.hide()
	# FrmApparence (CmdApparence): FrmParam hides, one list per category, Unload saves
	m._setup_panel.refresh_all()
	var iz: int = pr.persos.find("Zzwizard")
	_assert(iz >= 0, "The new hero is in FrmParam's list")
	if iz >= 0:
		pr.cliquer_perso(iz)
		var nc: int = int(VB.race(pr.perso.race_idx).get("appearance_categories", 0))
		if nc > 0:   # the layers, chosen on the hero's sheet
			pr.changer_couche(-1, 0)
			pr.onglet_fiche = 0
			m._setup_panel.aller(GameSetupPanel.HEROS)
			m._setup_panel.refresh_all()
			var avant: Array = pr.perso.appearance_files.duplicate()
			_assert(avant.size() == nc and not avant.has("") and m._setup_panel._boite_couches.visible and m._setup_panel._grille_couches.get_child_count() == pr.reglages_apparence().size() and m._setup_panel._angles.is_visible_in_tree(), "Personnalisée shows one choice per layer, two for the eyes")
			pr.changer_couche(0, 1)
			_assert(pr.perso.appearance_files[0] != avant[0] and pr.perso.appearance_files.slice(1) == avant.slice(1), "The arrow changes that layer only")
			pr.changer_couche(0, -1)
			_assert(Array(pr.perso.appearance_files) == avant, "And back")
			# The eyes came last: a hero made before them keeps the eyes of the body
			_assert(pr.couches_apparence()[nc - 1][0] in ["Yeux", "Eyes"], "The eyes are the last layer")
			pr.perso.appearance_files.assign(avant.slice(0, nc - 1))
			pr.changer_couche(0, 1)
			_assert(pr.perso.appearance_files[nc - 1] == "", "Another layer changed: the eyes stay the body's")
			# From one look to the other and back, the game closed in between: both are kept
			var mien: Array = Array(pr.perso.appearance_files)
			var fixes: Array[String] = pr.fichiers_apparence()
			pr.basculer_apparence(true)
			_assert(pr.perso.race_sprite_file in fixes, "Fixée begins with a sheet, shown in the list")
			pr.perso.race_sprite_file = "FF7-Cloud.png"   # a hero saved when the sheets had other names
			pr.basculer_apparence(true)
			_assert(pr.perso.race_sprite_file in fixes and pr.noms_apparence().size() == fixes.size(), "An old sheet name becomes one of those there are")
			pr.choisir_apparence(true, fixes[-1])
			pr.cliquer_perso(iz)
			_assert(pr.perso.choose_appearance and pr.perso.race_sprite_file == fixes[-1] and Array(pr.perso.appearance_files) == mien, "Fixée: the layers are kept in the hero's file")
			pr.basculer_apparence(false)
			pr.cliquer_perso(iz)
			_assert(not pr.perso.choose_appearance and Array(pr.perso.appearance_files) == mien, "Personnalisée: they are back as they were")
			pr.basculer_apparence(true)
			_assert(pr.perso.race_sprite_file == fixes[-1], "And Fixée is back on the last sheet chosen")
			pr.basculer_apparence(false)
			pr.changer_couche(nc - 1, 1)
			_assert(pr.perso.appearance_files[nc - 1] == pr.couches_apparence()[nc - 1][1][0], "Their arrow gives the first ones")
			# Their shape and their colour, each with its arrows
			var regl: Array = pr.reglages_apparence()
			var regle := func(part: int) -> Array:
				return pr.reglages_apparence().filter(func(l: Array) -> bool: return l[4] == part)[0]
			var yeux_1: String = pr.perso.appearance_files[nc - 1]
			_assert(regl.size() >= nc + 1 and regle.call(0)[2] * regle.call(1)[2] == pr.couches_apparence()[nc - 1][1].size(), "Every shape has every colour")
			pr.changer_reglage(regle.call(0), 1)
			var yeux_2: String = pr.perso.appearance_files[nc - 1]
			_assert(yeux_2.get_slice(" ", 0) != yeux_1.get_slice(" ", 0) and yeux_2.get_slice(" ", 1) == yeux_1.get_slice(" ", 1), "Another shape, the same colour")
			pr.changer_reglage(regle.call(1), -1)
			var yeux_3: String = pr.perso.appearance_files[nc - 1]
			_assert(yeux_3.get_slice(" ", 0) == yeux_2.get_slice(" ", 0) and yeux_3.get_slice(" ", 1) != yeux_2.get_slice(" ", 1) and yeux_3 in pr.couches_apparence()[nc - 1][1], "Another colour, the same shape")
			pr.perso.appearance_files.assign(avant)
	# VB: a race without EffetAttaque / AttaqueResistance keeps 0, not -1
	var ini_r := VendettaIni.load_file(GameDB.DONNEES_DIR + "Parametres_Races.ini")
	var r_sans: int = -1
	for sec in ini_r.sections_order:
		if str(sec).begins_with("Race_") and str(sec).substr(5).is_valid_int() and not ini_r.has_key(sec, "EffetAttaque") and not ini_r.has_key(sec, "AttaqueResistance"):
			r_sans = int(str(sec).substr(5)) - 1
			break
	_assert(r_sans >= 0 and r_sans < GameDB.races.size(), "Some race has neither EffetAttaque nor AttaqueResistance")
	if r_sans >= 0 and r_sans < GameDB.races.size():
		_assert(int(GameDB.races[r_sans]["attack_effect"]) == 0 and int(GameDB.races[r_sans]["attack_resistance"]) == 0, "A race without EffetAttaque/AttaqueResistance hits with effect 0 and resistance 0")
	SaveManager.delete_character("Zzwizard")
	m.queue_free()
	await get_tree().process_frame
	SaveManager.settings = sauve_settings
	SaveManager.options_ini = sauve_ini
	SaveManager.save_settings()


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
		main_inst._open_races_modal()
		main_inst._open_options_modal()
		await get_tree().process_frame
		var opt_rect: Rect2 = main_inst._options_modal.get_rect()
		# The headless viewport is 1024 x 1024 (64 x 64 window, stretch expand)
		var vue_menu: Rect2 = main_inst.get_viewport_rect()
		_assert(opt_rect.position.y >= 0.0 and opt_rect.end.y <= vue_menu.end.y and opt_rect.size.y < 700.0, "Options modal fits inside the viewport (got %s in %s)" % [str(opt_rect), str(vue_menu)])
		# Every control of every frame stays inside the window, whatever its caption
		var ow: OptionsWindow = main_inst._options_modal
		for _k in range(4):
			await get_tree().process_frame
		var taille_options: Vector2 = ow.size
		var tailles_vues: Array[String] = []
		var debordements: Array[String] = []
		for j in range(ow._cadres.size()):
			ow._selectionner(j)
			ow._redemarrer.visible = j % 2 == 1   # the restart warning comes and goes
			await get_tree().process_frame
			await get_tree().process_frame
			if not ow.size.is_equal_approx(taille_options):
				tailles_vues.append("%s %s" % [OptionsWindow.CADRES[j], str(ow.size)])
			var bord: Rect2 = ow.get_global_rect()
			var controles: Array = ow._cadres[j].find_children("*", "Control", true, false)
			controles.append(ow._cadres[j])
			for c in controles:
				var ctl := c as Control
				if ctl.is_visible_in_tree():
					var r: Rect2 = ctl.get_global_rect()
					if r.position.x < bord.position.x - 0.5 or r.end.x > bord.end.x + 0.5:
						debordements.append("%s/%s %s" % [OptionsWindow.CADRES[j], ctl.name, str(r)])
			if bord.end.x > 1024.0 or bord.position.x < 0.0:
				debordements.append("%s: window %s" % [OptionsWindow.CADRES[j], str(bord)])
		_assert(debordements.is_empty(), "No options control sticks out of the window (%s)" % ", ".join(debordements))
		_assert(tailles_vues.is_empty(), "The options window keeps one size %s on every frame (%s)" % [str(taille_options), ", ".join(tailles_vues)])
		ow._redemarrer.visible = false
		var titre_options: String = (ow.get_child(0).get_child(0) as Label).text
		_assert(not titre_options.contains("propos") and not titre_options.contains("About"), "Options window title is its own (got '%s')" % titre_options)
		ow._selectionner(0)
		# Removed options: no Reseau / Terrain frame in the tree, no control for
		# the fixed values, the music player or the web browser
		var noms_arbre: Array[String] = []
		var it_o: TreeItem = ow._arbre.get_root()
		while it_o != null:
			if it_o != ow._arbre.get_root():
				noms_arbre.append(OptionsWindow.CADRES[int(it_o.get_metadata(0))])
			it_o = it_o.get_next_in_tree()
		_assert(not noms_arbre.has("Reseau") and not noms_arbre.has("Terrain") and noms_arbre.has("Sons"), "The options tree has no Reseau or Terrain (%s)" % ", ".join(noms_arbre))
		var retires: Array[String] = []
		for nom_c in ["CheckOptimiserAffichage", "CheckMouvementsFluides", "CheckEffetsGraphiques", "CheckTerrainAnime",
				"CheckAfficherTemps", "OptionLecteurMusique1", "CheckReseauActif", "ComboNavigateurWeb"]:
			if ow._controles.has(nom_c):
				retires.append(nom_c)
		_assert(retires.is_empty(), "Removed options have no control (%s)" % ", ".join(retires))
		_assert(bool(SaveManager.settings["smooth_motion"]) and bool(SaveManager.settings["enhanced_fx"]), "Smooth movement and graphic effects are always on")
		_assert(SaveManager.lire_ini(GameDB.lang_dir + "Terrain.ini").get_int("Terrains", "TerrainAnime", 0) == 1 \
			and SaveManager.lire_ini("Temps.ini").get_int("Temps", "Afficher", 1) == 0, "Animated water on, time of day off")
		_assert(SaveManager.OPTIONS_FIXES.has("Terrains|TerrainAnime"), "A saved TerrainAnime is ignored")
		# Simulate embedded-editor hint label with min width to ensure it never collapses to 1px and explodes vertically
		var test_hint := Label.new()
		test_hint.text = "Plein écran / taille OS indisponibles en fenêtre intégrée (désactivez 'Embed Game' dans l'éditeur)."
		test_hint.custom_minimum_size = Vector2(540, 0)
		test_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		main_inst._options_modal.get_child(0).add_child(test_hint)
		main_inst._recenter_modal(main_inst._options_modal)
		await get_tree().process_frame
		var opt_emb_rect: Rect2 = main_inst._options_modal.get_rect()
		_assert(opt_emb_rect.position.y >= 0.0 and opt_emb_rect.end.y <= vue_menu.end.y and opt_emb_rect.size.y < vue_menu.size.y - 20.0, "Options modal with embedded hint fits inside the viewport (got %s in %s)" % [str(opt_emb_rect), str(vue_menu)])
		# FrmParam: the Fixée / IA file lists show at least 5 files
		var sp: GameSetupPanel = main_inst._setup_panel
		_assert(sp._lst_fichiers_apparence.custom_minimum_size.y >= GameSetupPanel.hauteur_lignes(sp._lst_fichiers_apparence, 5) and sp._lst_fichiers_apparence.custom_minimum_size.y >= 100.0,
			"Appearance file list fits 5 rows (%.0f px)" % sp._lst_fichiers_apparence.custom_minimum_size.y)
		_assert(sp._lst_ia.custom_minimum_size.y >= 100.0, "AI file list fits 5 rows (%.0f px)" % sp._lst_ia.custom_minimum_size.y)
		# FrmParam fits the smallest view (MIN_LOGICAL less the menu bar and the
		# margins of its scroll area) unscrolled, on every world tab, with the
		# hero card and its Fixée file list shown
		var place_sp := Vector2(DisplaySettings.MIN_LOGICAL) - Vector2(28.0, 58.0)
		var onglet_monde_avant: int = sp._onglets_monde.current_tab
		var perso_avant: int = sp._onglets_perso.current_tab
		var etape_avant: int = sp.etape
		sp.aller(GameSetupPanel.PARTIE)
		await get_tree().process_frame
		_assert(sp.get_combined_minimum_size().x <= place_sp.x and sp._cartes_partie.size() == ParamPartie.NOMBRE_ONGLETS, "The five kinds of game fit")
		sp.aller(GameSetupPanel.REGLAGES)
		sp._maj = true
		sp._onglets_perso.current_tab = 1
		sp._fiche.visible = true
		sp._onglets_fichiers.current_tab = 0
		sp._lst_fichiers_apparence.visible = true
		sp._boite_couches.visible = false
		for t in range(sp._onglets_monde.get_tab_count()):
			sp._onglets_monde.current_tab = t
			await get_tree().process_frame
			var m_sp: Vector2 = sp.get_combined_minimum_size()
			for a_sp in sp._cadre_armees.get_children():   # armies with a list of equipment
				a_sp.get_child(0).get_node("Objets").visible = true
			m_sp = m_sp.max(sp.get_combined_minimum_size())
			_assert(m_sp.x <= place_sp.x and m_sp.y <= place_sp.y, "FrmParam world tab %d fits a %s view unscrolled (needs %s)" % [t, str(DisplaySettings.MIN_LOGICAL), str(m_sp)])
		sp.aller(GameSetupPanel.HEROS)
		var m_he: Vector2 = sp.get_combined_minimum_size()
		_assert(m_he.x <= place_sp.x and m_he.y <= place_sp.y, "The hero's sheet fits (needs %s)" % str(m_he))
		# The same with the layers of a "Personnalisée" look: four, three and five
		sp._lst_fichiers_apparence.visible = false
		sp._boite_couches.visible = true
		var race_avant: int = sp.param.perso.race_idx
		for r_sp in sp.param.races_jouables:
			sp.param.perso.race_idx = r_sp
			sp._remplir_couches()
			await get_tree().process_frame
			var m_co: Vector2 = sp.get_combined_minimum_size()
			_assert(sp._grille_couches.get_child_count() >= 4 and not sp.param.apparence_imposee() and m_co.y <= place_sp.y, "The layers of race %d fit too (needs %s)" % [r_sp, str(m_co)])
		sp.param.perso.race_idx = race_avant
		# The tab where a hero is made: the layers, then the ready-made heroes
		sp._onglets_perso.current_tab = 0
		var onglet_param: int = sp.param.onglet_personnage
		var race_param: int = sp.param.race
		sp.param.onglet_personnage = 0
		for r_n in range(sp.param.races_jouables.size()):
			for fixe_n: bool in [false, true]:
				sp.param.choisir_race(r_n)
				sp.param.basculer_apparence(fixe_n)
				sp._rafraichir_nouveau()
				await get_tree().process_frame
				var m_n: Vector2 = sp.get_combined_minimum_size()
				_assert(m_n.x <= place_sp.x and m_n.y <= place_sp.y, "Making a hero of race %d fits (needs %s)" % [r_n, str(m_n)])
				_assert(sp._galerie.visible == fixe_n and (not fixe_n or sp._galerie.get_child_count() == sp.param.fichiers_apparence().size()), "All the ready-made heroes of race %d are shown" % r_n)
		sp.param.choisir_race(race_param)
		sp.param.onglet_personnage = onglet_param
		sp._maj = true
		sp._onglets_monde.current_tab = onglet_monde_avant
		sp._onglets_perso.current_tab = perso_avant
		sp._maj = false
		sp._rafraichir()
		sp.aller(etape_avant)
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
		# the game is prepared on a worker thread behind the loading screen
		var attente: int = 0
		while not gw_inst.charge and attente < 1200:
			await get_tree().process_frame
			attente += 1
		_assert(gw_inst.charge, "GameWorld finishes loading behind the loading screen")
		var humeur_avant: String = VendettaAudio.get_singleton()._desired_mood if VendettaAudio.get_singleton() != null else ""
		gw_inst.lancee = false
		gw_inst._jouer_musique("Combat", true)
		_assert(gw_inst._humeur == "Debut" and (VendettaAudio.get_singleton() == null or VendettaAudio.get_singleton()._desired_mood == humeur_avant), "No music before the game is on the screen")
		gw_inst.lancee = true
		await get_tree().process_frame
		_assert(gw_inst.sim != null and gw_inst.renderer != null and gw_inst.vendetta_hud != null, "GameWorld initialized sim, renderer, & vendetta_hud cleanly")
		var vhud: VendettaHUD = gw_inst.vendetta_hud
		_assert(vhud._vp_w() >= 1024.0 and vhud._vp_h() >= 768.0, "VendettaHUD dynamic viewport helpers valid")
		_assert(vhud.size.x >= 1024.0 and vhud.size.y >= 768.0, "VendettaHUD stretches to viewport size (got %s)" % str(vhud.size))
		_assert(vhud._tex_cursor != null and vhud._tex_cursor.get_width() == 1152 and vhud._tex_cursor.get_height() == 64, "ArrowCursor spritesheet resolved as 1152x64 (18x64x64)")
		_assert(vhud._cursor_textures.size() == 18, "VendettaHUD sliced 18 cursor textures (got %d)" % vhud._cursor_textures.size())
		var exp_cur_sz: int = maxi(24, roundi(24.0 * SaveManager.ui_scale()))
		for ci in range(vhud._cursor_textures.size()):
			var ctex: ImageTexture = vhud._cursor_textures[ci]
			_assert(ctex != null and ctex.get_width() == exp_cur_sz and ctex.get_height() == exp_cur_sz, "Cursor %d scaled to %dx%d" % [ci, exp_cur_sz, exp_cur_sz])
		# Cursor selection clears cleanly when a resource is deselected to 0
		var cp: VendettaCharacter = gw_inst.sim.get_player()
		var cp_saved_res: PackedFloat64Array = cp.resources.duplicate()
		var cp_saved_sel_res: Dictionary = cp.selected_resources.duplicate()
		var cp_saved_sel_flag: bool = cp.selected_res_flag
		var cp_saved_sel_gold: float = cp.selected_gold
		cp.clear_selection()
		cp.resources[0] = 5.0
		cp.resources[2] = 5.0
		cp.ressources_prendre(0, 1.0)
		_assert(cp.has_selection() and vhud._cursor_attached_resource(cp) == 0, "Selecting resource 0 attaches it to cursor")
		cp.ressources_prendre(0, 1.0, false, true)
		_assert(not cp.selected_resources.has(0) and not cp.selected_res_flag and not cp.has_selection() and vhud._cursor_attached_resource(cp) == -1, "Deselecting resource 0 to 0 removes it from cursor")
		cp.ressources_prendre(0, 2.0)
		cp.ressources_prendre(2, 3.0)
		cp.ressources_prendre(0, 2.0, false, true)
		_assert(not cp.selected_resources.has(0) and cp.selected_res_flag and vhud._cursor_attached_resource(cp) == 2, "Deselecting first resource advances cursor attachment to next non-zero resource")
		cp.resources = cp_saved_res
		cp.selected_resources = cp_saved_sel_res
		cp.selected_res_flag = cp_saved_sel_flag
		cp.selected_gold = cp_saved_sel_gold
		_assert(Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE, "OS mouse cursor remains visible")
		var mm := InputEventMouseMotion.new()
		mm.position = Vector2(300.0, 300.0)
		vhud._gui_input(mm)
		_assert(vhud._mouse_pos == Vector2(300.0, 300.0), "VendettaHUD tracks mouse motion in _gui_input")
		for bi in range(9):
			vhud.windows.toggle_info_button(bi)
		_assert(vhud.windows.win_pos.size() == 9, "VendettaWindows has 9 window positions")
		# the dead look at their bag and resources, without touching them
		var mort: VendettaCharacter = vhud.windows.sim.get_player()
		var en_vie: bool = mort.alive
		var ouverts: Array = vhud.windows.info_btn_on.duplicate()
		mort.alive = false
		for bi in [1, 4]:
			if not vhud.windows.info_btn_on[bi]:
				vhud.windows.toggle_info_button(bi)
			_assert(vhud.windows.is_window_visible(bi), "The dead see window %d" % bi)
			_assert(vhud.windows._consulter(bi, Vector2(60.0, 200.0), MOUSE_BUTTON_LEFT, mort) and not vhud.windows._consulter(bi, Vector2(60.0, 10.0), MOUSE_BUTTON_LEFT, mort), "...and cannot use it")
			if vhud.windows.info_btn_on[bi] != ouverts[bi]:
				vhud.windows.toggle_info_button(bi)
		vhud.windows._live_drag_win_idx = -1
		mort.alive = en_vie
		vhud.open_radial_at(Vector2(512, 384), 0)
		_assert(vhud.radial_open and vhud.radial_cat == 0, "Radial menu opened")
		vhud.windows.open_confirmation(0)
		_assert(vhud.windows.confirm_visible, "Confirmation popup opened")
		vhud.windows.cancel_confirmation()
		_assert(not vhud.windows.confirm_visible, "Confirmation popup cancelled")
		var kb := InputEventKey.new()
		kb.physical_keycode = KEY_B
		kb.pressed = true
		var avant: bool = vhud.ij.boutons_infos[0]
		gw_inst._unhandled_input(kb)
		_assert(vhud.ij.boutons_infos[0] != avant, "Key B through hud_controller toggles window 0")
		# Temps: a flat tint as dark as the dithered image (no dot grid)
		var t_soir: Color = gw_inst.renderer.teinte_temps("Soir1")
		var t_nuit: Color = gw_inst.renderer.teinte_temps("Nuit")
		_assert(is_equal_approx(t_soir.a, 0.125) and is_equal_approx(t_nuit.a, 0.5), "Temps tints cover as the dithered images did (%s, %s)" % [str(t_soir), str(t_nuit)])
		_assert(t_nuit.v < t_soir.v, "The night tint is darker than the evening's")
		# Each resource row shows its own maximum (they grow with the skills)
		var pj: VendettaCharacter = gw_inst.sim.get_player()
		pj.max_resources_arr[1] += 3
		_assert(pj.max_resources(1) == pj.max_resources(0) + 3.0, "Resources have their own maximum")
		pj.max_resources_arr[1] -= 3
		# The inventory window draws a bag holding objects (it read a "hotkey"
		# key that inventory slots don't have, and crashed), plus all redesigned states
		var pi: VendettaCharacter = gw_inst.sim.get_player()
		var hi: VendettaBuilding = gw_inst.sim.get_house(pi.id)
		var sauve_slot: Dictionary = pi.inventory[0].duplicate()
		var sauve_eq0: int = pi.equipped[0]
		var sauve_sel: int = pi.selected_obj_idx
		var sauve_hk: Dictionary = pi.obj_hotkeys.duplicate()
		var sauve_cd: Array = pi.cooldowns.duplicate(true)
		var sauve_fem: bool = pi.female
		var sauve_inh: bool = pi.in_own_house
		var sauve_alive: bool = pi.alive
		var sauve_basc: int = vhud.ij.bascule
		var sauve_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var sauve_hinv0: int = hi.house_inventory[0] if hi != null and not hi.house_inventory.is_empty() else -1
		var sauve_wp4: Vector2 = vhud.windows.win_pos[4]

		var two_hand_oi: int = -1
		for k in GameDB.objects.size():
			if not GameDB.objects[k].is_empty() and int(GameDB.objects[k].get("category", 0)) == 1:
				two_hand_oi = k
				break
		pi.inventory[0] = {"obj_idx": 0, "count": 2}
		pi.obj_hotkeys[0] = 3
		pi.add_cooldown(0, 50)
		if two_hand_oi >= 0:
			pi.equipped[0] = two_hand_oi
			pi.selected_obj_idx = two_hand_oi
		pi.alive = true
		pi.in_own_house = true
		if hi != null and not hi.house_inventory.is_empty():
			hi.house_inventory[0] = 0

		var dessine := [0]
		var dessiner_inv := func() -> void:
			pi.female = false
			vhud.ij.bascule = 0
			vhud.windows._draw_win_inventory(vhud, ThemeDB.fallback_font, Vector2.ZERO, pi)
			pi.female = true
			vhud.windows._draw_win_inventory(vhud, ThemeDB.fallback_font, Vector2.ZERO, pi)
			vhud.ij.bascule = 1
			vhud.windows._draw_win_inventory(vhud, ThemeDB.fallback_font, Vector2.ZERO, pi)
			dessine[0] += 1
		vhud.draw.connect(dessiner_inv)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_inv)
		_assert(dessine[0] > 0, "The inventory window draws bag (M/F, stacks, hotkeys, cooldown, 2H ghost) and house storage")

		# Hit testing, campaign position_element, and hover tooltips on window 4
		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 4)
		vhud.ij.bascule = 0
		vhud.windows.win_pos[4] = Vector2(120.0, 40.0)
		var wp4: Vector2 = vhud.windows.win_pos[4]
		var n_inv: int = pi.inventory.size()
		for es in range(VendettaWindows.EQUIP_SLOTS_POS.size()):
			var ec: Vector2 = wp4 + VendettaWindows.EQUIP_SLOTS_POS[es] + Vector2(16.0, 16.0)
			_assert(vhud.windows.slot_inventaire_survole(ec) == n_inv + es, "Equipment slot %d hit-test matches" % es)
			_assert(vhud.windows.position_element("inventaire", n_inv + es, 0) == Vector2i(wp4 + VendettaWindows.EQUIP_SLOTS_POS[es]), "position_element matches equipment slot %d" % es)
		var g0_pos: Vector2 = VendettaWindows._inv_grid_slot_pos(0)
		var g31_pos: Vector2 = VendettaWindows._inv_grid_slot_pos(31)
		_assert(vhud.windows.slot_inventaire_survole(wp4 + g0_pos + Vector2(16.0, 16.0)) == 0, "Bag slot 0 hit-test matches")
		_assert(vhud.windows.slot_inventaire_survole(wp4 + g31_pos + Vector2(16.0, 16.0)) == 31, "Bag slot 31 hit-test matches")
		_assert(vhud.windows.position_element("inventaire", 0, 0) == Vector2i(wp4 + g0_pos), "position_element matches bag slot 0")
		_assert(vhud.windows.position_element("inventaire", 31, 0) == Vector2i(wp4 + g31_pos), "position_element matches bag slot 31")
		vhud.ij.bascule = 1
		_assert(vhud.windows.slot_inventaire_survole(wp4 + g0_pos + Vector2(16.0, 16.0)) == -1, "House storage mode returns -1 for bag slot hit-test")
		vhud.ij.bascule = 0
		# Tooltips: gold pill, house toggle (only when in_own_house), move, close
		var tt_gold: String = vhud.windows.update_hover(wp4 + VendettaWindows.INV_GOLD_RECT.get_center(), false, false)
		_assert(tt_gold == GameDB.tr_fen("ArgentBoutonsPrendreEtiquette", "Prendre Argent"), "Inventory gold pill tooltip matches (%s)" % tt_gold)
		var tt_tog_in: String = vhud.windows.update_hover(wp4 + VendettaWindows.HOUSE_INV_TOGGLE_RECT.get_center(), false, false)
		_assert(tt_tog_in == GameDB.tr_fen("InventaireMaisonMessagePerso", "Basculer"), "House toggle tooltip shows in own house (%s)" % tt_tog_in)
		pi.in_own_house = false
		var tt_tog_out: String = vhud.windows.update_hover(wp4 + VendettaWindows.HOUSE_INV_TOGGLE_RECT.get_center(), false, false)
		_assert(tt_tog_out.is_empty(), "House toggle tooltip hidden outside own house")
		var tt_close: String = vhud.windows.update_hover(wp4 + VendettaWindows._btn_close_pos(4) + Vector2(12.0, 12.0), false, false)
		_assert(tt_close == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Inventory close button tooltip matches (%s)" % tt_close)
		# Continuous drag without a grip button
		var drag_start: Vector2 = wp4 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(drag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 4, "LMB on inventory header starts live drag")
		vhud.windows.handle_mouse_motion(drag_start + Vector2(35.0, 22.0))
		_assert(vhud.windows.win_pos[4].is_equal_approx(wp4 + Vector2(35.0, 22.0)), "Mouse motion continuously moves inventory window")
		_assert(vhud.windows.update_hover(drag_start + Vector2(35.0, 22.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging inventory")
		vhud.windows.handle_mouse_button(drag_start + Vector2(35.0, 22.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends live drag")
		var settled_wp4: Vector2 = vhud.windows.win_pos[4]
		vhud.windows.handle_mouse_motion(drag_start + Vector2(90.0, 60.0))
		_assert(vhud.windows.win_pos[4].is_equal_approx(settled_wp4), "Mouse motion after release leaves inventory window in place")
		vhud.windows.handle_mouse_button(settled_wp4 + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_inv: Vector2 = vhud.windows._vp_size()
		var expected_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[4].x, 0.0, maxf(0.0, vp_inv.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[4].y, 0.0, maxf(0.0, vp_inv.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[4].is_equal_approx(expected_reset), "RMB on inventory header resets position to DEFAULT_POS[4]")
		# Top-HUD safe zone clamping (windows cannot open or be dragged over top docks)
		_assert(VendettaWindows.TOP_HUD_SAFE_Y > VendettaHUD.HOTBAR_DOCK_RECT.end.y, "TOP_HUD_SAFE_Y clears the top HUD dock bar")
		vhud.windows.clamp_to_viewport()
		for wi_t in range(vhud.windows.win_pos.size()):
			_assert(vhud.windows.win_pos[wi_t].y >= VendettaWindows.TOP_HUD_SAFE_Y, "Window %d stays below top HUD bar after clamp (y=%.1f)" % [wi_t, vhud.windows.win_pos[wi_t].y])
		var up_drag_start: Vector2 = vhud.windows.win_pos[4] + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(up_drag_start, MOUSE_BUTTON_LEFT, true, false, false)
		vhud.windows.handle_mouse_motion(Vector2(up_drag_start.x, 0.0))
		_assert(is_equal_approx(vhud.windows.win_pos[4].y, VendettaWindows.TOP_HUD_SAFE_Y), "Live-dragging window to top edge clamps at TOP_HUD_SAFE_Y (got %.1f)" % vhud.windows.win_pos[4].y)
		vhud.windows.handle_mouse_button(Vector2(up_drag_start.x, 0.0), MOUSE_BUTTON_LEFT, false, false, false)
		var saved_wp7: Vector2 = vhud.windows.win_pos[7]
		vhud.windows.dragging_win_idx = 7
		vhud.windows.handle_mouse_button(Vector2(200.0, 0.0), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(is_equal_approx(vhud.windows.win_pos[7].y, VendettaWindows.TOP_HUD_SAFE_Y), "Legacy drag placement to top edge clamps at TOP_HUD_SAFE_Y (got %.1f)" % vhud.windows.win_pos[7].y)
		vhud.windows.win_pos[7] = saved_wp7
		vhud.windows.win_pos[4] = expected_reset
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[4] + g0_pos + Vector2(16.0, 16.0), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB on bag slot does not start live drag")
		vhud.windows._live_drag_win_idx = -1

		pi.inventory[0] = sauve_slot
		pi.equipped[0] = sauve_eq0
		pi.selected_obj_idx = sauve_sel
		pi.obj_hotkeys = sauve_hk
		pi.cooldowns = sauve_cd
		pi.female = sauve_fem
		pi.in_own_house = sauve_inh
		pi.alive = sauve_alive
		vhud.ij.bascule = sauve_basc
		vhud.ij.boutons_infos = sauve_infos
		if hi != null and not hi.house_inventory.is_empty():
			hi.house_inventory[0] = sauve_hinv0
		vhud.windows.win_pos[4] = sauve_wp4

		# Resources window (win_idx = 1): rendering, tooltips, scrollbar drag, live drag & position_element
		var pr: VendettaCharacter = gw_inst.sim.get_player()
		var hr: VendettaBuilding = gw_inst.sim.get_house(pr.id)
		var rs_saved_p := {
			"alive": pr.alive,
			"in_own_house": pr.in_own_house,
			"in_own_castle": pr.in_own_castle,
			"in_other_castle": pr.in_other_castle,
			"in_other_house": pr.in_other_house,
			"resources": pr.resources.duplicate(),
			"selected_resources": pr.selected_resources.duplicate(),
		}
		var rs_saved_h := {
			"building_type": hr.building_type if hr != null else 0,
			"is_shop": hr.is_shop if hr != null else false,
			"max_stock": hr.max_stock if hr != null else 0.0,
			"is_market": hr.is_market if hr != null else false,
		}
		var rs_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var rs_saved_wp1: Vector2 = vhud.windows.win_pos[1]
		var rs_saved_sc: Array[int] = [vhud.windows.scroll_res, vhud.windows.scroll_castle_res]

		var shop_bt: int = -1
		var shop_res: int = -1
		for bi in range(GameDB.buildings.size()):
			var rf: int = int(GameDB.buildings[bi].get("crafted_resource", -1))
			if rf >= 0 and bool(GameDB.buildings[bi].get("is_shop", false)) and float(GameDB.buildings[bi].get("max_stock", 0.0)) > 0.0:
				shop_bt = bi
				shop_res = rf
				break
		pr.alive = true
		pr.in_own_house = false
		pr.in_own_castle = false
		pr.in_other_castle = false
		pr.in_other_house = false
		if GameDB.resources.size() > 0:
			pr.resources[0] = 3.0
			pr.selected_resources[0] = 1.0
		var res_dessine := [0]
		var dessiner_res := func() -> void:
			vhud.windows.scroll_res = 0
			pr.in_own_castle = false
			pr.in_own_house = false
			vhud.windows._draw_win_resources(vhud, ThemeDB.fallback_font, Vector2.ZERO, pr)
			pr.in_own_castle = true
			vhud.windows._draw_win_resources(vhud, ThemeDB.fallback_font, Vector2.ZERO, pr)
			pr.in_own_castle = false
			if hr != null and shop_bt >= 0:
				pr.in_own_house = true
				hr.building_type = shop_bt
				hr.is_shop = true
				hr.is_market = false
				hr.max_stock = 40.0
				vhud.windows._draw_win_resources(vhud, ThemeDB.fallback_font, Vector2.ZERO, pr)
			res_dessine[0] += 1
		vhud.draw.connect(dessiner_res)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_res)
		_assert(res_dessine[0] > 0, "The resources window draws normal, trade and own-shop modes")

		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 1)
		vhud.windows.win_pos[1] = Vector2(140.0, 60.0)
		var wp1: Vector2 = vhud.windows.win_pos[1]
		vhud.windows.scroll_res = 0
		vhud.windows.scroll_castle_res = 0
		pr.in_own_castle = false
		pr.in_other_castle = false
		pr.in_other_house = false
		pr.in_own_house = false

		# position_element hooks
		var r_manger0: int = vhud.windows._ressource_mangeable(0)
		if r_manger0 >= 0 and r_manger0 < VendettaWindows.RES_ROWS:
			_assert(vhud.windows.position_element("manger", 0, 0) == Vector2i(wp1 + VendettaWindows._res_eat_rect(r_manger0).position), "position_element manger matches modern eat button")
		_assert(vhud.windows.position_element("defilement", 1, 0) == Vector2i(wp1 + VendettaWindows.RES_SCROLL_UP_RECT.position), "position_element defilement up matches win 1")
		_assert(vhud.windows.position_element("defilement", 1, 1) == Vector2i(wp1 + VendettaWindows.RES_SCROLL_DOWN_RECT.position), "position_element defilement down matches win 1")
		_assert(vhud.windows.position_element("defilement", 1, 2) == Vector2i(wp1 + VendettaWindows.RES_SCROLL_TRACK_RECT.position), "position_element defilement track matches win 1")

		# Tooltips: gold pill, close, bulk (outside / trade / own house), eat, row button (normal / own shop)
		_assert(vhud.windows.update_hover(wp1 + VendettaWindows.INV_GOLD_RECT.get_center(), false, false) == GameDB.tr_fen("ArgentBoutonsPrendreEtiquette", "Prendre Argent"), "Resources gold pill tooltip matches")
		_assert(vhud.windows.update_hover(wp1 + VendettaWindows._btn_close_pos(1) + Vector2(12.0, 12.0), false, false) == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Resources close button tooltip matches")
		_assert(vhud.windows.update_hover(wp1 + VendettaWindows._res_bulk_rect(2).get_center(), false, false) == GameDB.tr_fen("BoutonsRessourcesTotalEtiquette4", ""), "Resources bulk take-all tooltip matches")
		pr.in_own_castle = true
		_assert(vhud.windows.update_hover(wp1 + VendettaWindows._res_bulk_rect(2).get_center(), false, false) == GameDB.tr_fen("BoutonsRessourcesTotalEtiquette1", ""), "Resources bulk sell-all tooltip matches")
		pr.in_own_castle = false
		if r_manger0 >= 0 and r_manger0 < VendettaWindows.RES_ROWS:
			var tt_eat: String = vhud.windows.update_hover(wp1 + VendettaWindows._res_eat_rect(r_manger0).get_center(), false, false)
			_assert(tt_eat.contains(GameDB.tr_ui("EtiquetteMangeable", "Manger")), "Eat button tooltip shows Manger (%s)" % tt_eat)
		_assert(vhud.windows.update_hover(wp1 + VendettaWindows._res_row_btn_rect(0, 0).get_center(), false, false) == vhud.windows.info_bulle_commerce(0, 0, false, pr), "Resources row button tooltip matches")
		if hr != null and shop_bt >= 0:
			pr.in_own_house = true
			hr.building_type = shop_bt
			hr.is_shop = true
			hr.is_market = false
			hr.max_stock = 40.0
			_assert(vhud.windows.update_hover(wp1 + VendettaWindows._res_bulk_rect(0).get_center(), false, false) == GameDB.tr_fen("BoutonTransferArgentPerso1Etiquette", "Déposer argent"), "Own house bulk gold deposit tooltip matches")
			vhud.windows.scroll_res = clampi(shop_res, 0, maxi(0, GameDB.resources.size() - VendettaWindows.RES_ROWS))
			var shop_row: int = shop_res - vhud.windows.scroll_res
			_assert(vhud.windows.update_hover(wp1 + VendettaWindows._res_row_btn_rect(shop_row, 0).get_center(), false, false) == GameDB.tr_fen("BoutonTransferStockPerso1Etiquette", "Déposer stock"), "Own shop stock deposit row tooltip matches")
			pr.in_own_house = false

		# Scrollbar click & thumb drag update both scroll_res and scroll_castle_res
		vhud.windows.scroll_res = 0
		vhud.windows.scroll_castle_res = 0
		var max_rsc: int = maxi(0, GameDB.resources.size() - VendettaWindows.RES_ROWS)
		if max_rsc > 0:
			vhud.windows.handle_mouse_button(wp1 + VendettaWindows.RES_SCROLL_DOWN_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_res == 1 and vhud.windows.scroll_castle_res == 1, "Resources scrollbar down increments both scroll offsets")
			vhud.windows.handle_mouse_button(wp1 + VendettaWindows.RES_SCROLL_UP_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_res == 0 and vhud.windows.scroll_castle_res == 0, "Resources scrollbar up decrements both scroll offsets")
			var tr_bot: Vector2 = wp1 + Vector2(VendettaWindows.RES_SCROLL_TRACK_RECT.get_center().x, VendettaWindows.RES_SCROLL_TRACK_RECT.end.y - 2.0)
			vhud.windows.handle_mouse_button(wp1 + VendettaWindows.RES_SCROLL_TRACK_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == 1, "LMB on resources scrollbar track starts drag")
			vhud.windows.handle_mouse_motion(tr_bot)
			_assert(vhud.windows.scroll_res == max_rsc and vhud.windows.scroll_castle_res == max_rsc, "Dragging resources scrollbar thumb updates both offsets")
			vhud.windows.handle_mouse_button(tr_bot, MOUSE_BUTTON_LEFT, false, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == -1, "Releasing scrollbar thumb stops drag")

		# Continuous live drag & RMB reset on window 1 header
		var rdrag_start: Vector2 = wp1 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(rdrag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 1, "LMB on resources header starts live drag")
		vhud.windows.handle_mouse_motion(rdrag_start + Vector2(30.0, 20.0))
		_assert(vhud.windows.win_pos[1].is_equal_approx(wp1 + Vector2(30.0, 20.0)), "Mouse motion continuously moves resources window")
		_assert(vhud.windows.update_hover(rdrag_start + Vector2(30.0, 20.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging resources")
		vhud.windows.handle_mouse_button(rdrag_start + Vector2(30.0, 20.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends resources live drag")
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[1] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_r: Vector2 = vhud.windows._vp_size()
		var expected_r_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[1].x, 0.0, maxf(0.0, vp_r.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[1].y, 0.0, maxf(0.0, vp_r.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[1].is_equal_approx(expected_r_reset), "RMB on resources header resets position to DEFAULT_POS[1]")

		# Restore resources test state
		pr.alive = bool(rs_saved_p["alive"])
		pr.in_own_house = bool(rs_saved_p["in_own_house"])
		pr.in_own_castle = bool(rs_saved_p["in_own_castle"])
		pr.in_other_castle = bool(rs_saved_p["in_other_castle"])
		pr.in_other_house = bool(rs_saved_p["in_other_house"])
		pr.resources = rs_saved_p["resources"]
		pr.selected_resources = rs_saved_p["selected_resources"]
		if hr != null:
			hr.building_type = int(rs_saved_h["building_type"])
			hr.is_shop = bool(rs_saved_h["is_shop"])
			hr.max_stock = float(rs_saved_h["max_stock"])
			hr.is_market = bool(rs_saved_h["is_market"])
		vhud.ij.boutons_infos = rs_saved_infos
		vhud.windows.win_pos[1] = rs_saved_wp1
		vhud.windows.scroll_res = rs_saved_sc[0]
		vhud.windows.scroll_castle_res = rs_saved_sc[1]
		vhud.windows._live_drag_win_idx = -1
		vhud.windows._dragging_scrollbar_win = -1

		# Map window (win_idx = 6): compact/expanded rendering, toggles, snap buttons, tooltips & live drag
		var pm_map: VendettaCharacter = gw_inst.sim.get_player()
		var map_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var map_saved_wp6: Vector2 = vhud.windows.win_pos[6]
		var map_saved_flags: Array[bool] = [vhud.windows.map_expanded, vhud.windows.map_show_resources, vhud.windows.map_show_labels]
		_assert(not vhud.windows.map_expanded, "Map opens small by default")
		var map_saved_follow: Array[bool] = [vhud.ij.scrolling_auto, gw_inst.renderer.follow_player]
		var map_saved_move: Array = [pm_map.moving, pm_map.dir_x, pm_map.dir_y, pm_map.path_x.duplicate(), pm_map.path_y.duplicate(), pm_map.alive]

		pm_map.alive = true
		pm_map.moving = true
		pm_map.dir_x = int(pm_map.x) + 120
		pm_map.dir_y = int(pm_map.y) + 80
		pm_map.path_x = [int(pm_map.x) + 60, int(pm_map.x) + 120] as Array[int]
		pm_map.path_y = [int(pm_map.y) + 40, int(pm_map.y) + 80] as Array[int]
		vhud.windows.map_show_resources = true
		vhud.windows.map_show_labels = true
		var map_dessine := [0]
		var dessiner_map := func() -> void:
			vhud.windows.map_expanded = false
			vhud.windows._draw_win_map(vhud, ThemeDB.fallback_font, Vector2.ZERO, pm_map)
			vhud.windows.map_expanded = true
			vhud.windows._draw_win_map(vhud, ThemeDB.fallback_font, Vector2.ZERO, pm_map)
			map_dessine[0] += 1
		vhud.draw.connect(dessiner_map)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_map)
		_assert(map_dessine[0] > 0, "The map window draws both compact and expanded views with all layers")

		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 6)
		vhud.windows.map_expanded = false
		vhud.windows.map_show_resources = false
		vhud.windows.map_show_labels = true
		vhud.windows.win_pos[6] = Vector2(100.0, 40.0)
		var wp6: Vector2 = vhud.windows.win_pos[6]
		var ws6_compact: Vector2 = vhud.windows.win_size(6)
		_assert(ws6_compact == Vector2(VendettaWindows.WIN_W, VendettaWindows.WIN_H), "Compact map uses standard 320x368 size")

		# Expand/compact toggle button
		vhud.windows.handle_mouse_button(wp6 + VendettaWindows._map_header_btn_rect(2, ws6_compact.x).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.map_expanded and vhud.windows.win_size(6).x > ws6_compact.x, "Map expand button enlarges window 6")
		var ws6_exp: Vector2 = vhud.windows.win_size(6)
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[6] + VendettaWindows._map_header_btn_rect(2, ws6_exp.x).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not vhud.windows.map_expanded and vhud.windows.win_size(6) == ws6_compact, "Map compact button restores 320x368 size")

		# Bottom layer filter pills
		vhud.windows.win_pos[6] = wp6
		vhud.windows.handle_mouse_button(wp6 + VendettaWindows._map_filter_rect(0, ws6_compact.y).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.map_show_resources, "Resources filter pill toggles map_show_resources")
		vhud.windows.handle_mouse_button(wp6 + VendettaWindows._map_filter_rect(1, ws6_compact.y).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not vhud.windows.map_show_labels, "Names filter pill toggles map_show_labels")

		# Center & follow hero header button
		vhud.ij.scrolling_auto = false
		gw_inst.renderer.follow_player = false
		vhud.windows.handle_mouse_button(wp6 + VendettaWindows._map_header_btn_rect(0, ws6_compact.x).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.ij.scrolling_auto and gw_inst.renderer.follow_player, "Map center button re-enables hero follow")

		# Header, filter & close tooltips + rich castle tooltip
		_assert(not vhud.windows.update_hover(wp6 + VendettaWindows._map_header_btn_rect(0, ws6_compact.x).get_center(), false, false).is_empty(), "Map center button has tooltip")
		_assert(not vhud.windows.update_hover(wp6 + VendettaWindows._map_header_btn_rect(1, ws6_compact.x).get_center(), false, false).is_empty(), "Map home button has tooltip")
		_assert(not vhud.windows.update_hover(wp6 + VendettaWindows._map_header_btn_rect(2, ws6_compact.x).get_center(), false, false).is_empty(), "Map expand button has tooltip")
		_assert(not vhud.windows.update_hover(wp6 + VendettaWindows._map_filter_rect(0, ws6_compact.y).get_center(), false, false).is_empty(), "Map resources filter has tooltip")
		_assert(vhud.windows.update_hover(wp6 + VendettaWindows._btn_close_pos(6, ws6_compact.x) + Vector2(12.0, 12.0), false, false) == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Map close button tooltip matches")
		var mr6: Rect2 = vhud.windows._map_fit_rect()
		var cs_own: VendettaBuilding = gw_inst.sim.get_castle(pm_map.fief_id)
		if cs_own != null and cs_own.is_visible():
			var c_pt: Vector2 = wp6 + mr6.position + Vector2((float(cs_own.x) + float(cs_own.width) * 0.5) / float(maxi(1, gw_inst.sim.world.pixel_w)) * mr6.size.x, (float(cs_own.y) + float(cs_own.height) * 0.5) / float(maxi(1, gw_inst.sim.world.pixel_h)) * mr6.size.y)
			var tt_cs: String = vhud.windows.update_hover(c_pt, false, false)
			_assert(tt_cs.contains(gw_inst.sim.fiefs[cs_own.fief_id].name), "Hovering own castle on map shows fief name (%s)" % tt_cs)
		# Verify VendettaHUD._is_point_in_map_rect matches expanded map rect
		vhud.windows.map_expanded = true
		vhud.windows.win_pos[6] = Vector2(20.0, 20.0)
		var mr_exp: Rect2 = vhud.windows._map_fit_rect()
		_assert(vhud._is_point_in_map_rect(vhud.windows.win_pos[6] + mr_exp.end - Vector2(2.0, 2.0)), "VendettaHUD._is_point_in_map_rect covers expanded map")
		vhud.windows.map_expanded = false
		vhud.windows.win_pos[6] = wp6

		# Continuous live drag & RMB reset on map header
		var mdrag_start: Vector2 = wp6 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(mdrag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 6, "LMB on map header starts live drag")
		vhud.windows.handle_mouse_motion(mdrag_start + Vector2(28.0, 16.0))
		_assert(vhud.windows.win_pos[6].is_equal_approx(wp6 + Vector2(28.0, 16.0)), "Mouse motion continuously moves map window")
		_assert(vhud.windows.update_hover(mdrag_start + Vector2(28.0, 16.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging map")
		vhud.windows.handle_mouse_button(mdrag_start + Vector2(28.0, 16.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends map live drag")
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[6] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_m: Vector2 = vhud.windows._vp_size()
		var expected_m_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[6].x, 0.0, maxf(0.0, vp_m.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[6].y, 0.0, maxf(0.0, vp_m.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[6].is_equal_approx(expected_m_reset), "RMB on map header resets position to DEFAULT_POS[6]")

		vhud.windows.win_pos[6] = wp6
		# Resource sub-filter strip & zoom/pan tests
		var mr_no_res: Rect2
		vhud.windows.map_show_resources = false
		mr_no_res = vhud.windows._map_fit_rect()
		vhud.windows.map_show_resources = true
		var mr_with_res: Rect2 = vhud.windows._map_fit_rect()
		_assert(mr_with_res.position.y > mr_no_res.position.y, "Enabling resources layer reserves sub-filter strip above map")
		var map_rtypes: Array[int] = VendettaWindows._map_terrain_res_types()
		_assert(not map_rtypes.is_empty(), "Terrain resource types list is non-empty for map sub-filter")
		var tt_all_res: String = vhud.windows.update_hover(wp6 + VendettaWindows._map_res_sub_rect(0).get_center(), false, false)
		_assert(not tt_all_res.is_empty(), "Map resource 'All' sub-filter chip has tooltip")
		var chip1_pt: Vector2 = wp6 + VendettaWindows._map_res_sub_rect(1).get_center()
		var tt_chip1: String = vhud.windows.update_hover(chip1_pt, false, false)
		_assert(tt_chip1.contains("(") and tt_chip1.contains(")"), "Map resource sub-filter chip tooltip shows name and count (%s)" % tt_chip1)
		vhud.windows.handle_mouse_button(chip1_pt, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.map_res_filter == map_rtypes[0], "Clicking resource sub-filter chip activates filter")
		vhud.windows.handle_mouse_button(chip1_pt, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.map_res_filter == -1, "Clicking active resource sub-filter chip clears filter")
		vhud.windows.handle_mouse_button(chip1_pt, MOUSE_BUTTON_LEFT, true, false, false)
		vhud.windows.handle_mouse_button(wp6 + VendettaWindows._map_res_sub_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.map_res_filter == -1, "Clicking 'All' resource sub-filter chip resets filter to -1")
		vhud.windows.map_res_filter = map_rtypes[0]

		# Scroll-wheel zoom inside map pins cursor world coordinate & doesn't scroll window 1
		var saved_scroll_res_m: int = vhud.windows.scroll_res
		vhud.windows.scroll_res = 2
		vhud.ij.boutons_infos[1] = true
		var z_mr: Rect2 = vhud.windows._map_fit_rect()
		var z_cursor_lp: Vector2 = z_mr.position + z_mr.size * Vector2(0.32, 0.44)
		var z_cursor_abs: Vector2 = wp6 + z_cursor_lp
		var z_world_before: Vector2 = vhud.windows._map_rect_to_world(z_cursor_lp, z_mr)
		vhud.windows.handle_mouse_wheel(z_cursor_abs, 1)
		vhud.windows.handle_mouse_wheel(z_cursor_abs, 1)
		_assert(vhud.windows.map_zoom > 1.5, "Wheel up inside map zooms in (got %.2f)" % vhud.windows.map_zoom)
		_assert(vhud.windows.scroll_res == 2, "Wheel inside map does not scroll resources window")
		var z_world_after: Vector2 = vhud.windows._map_rect_to_world(z_cursor_lp, z_mr)
		_assert(z_world_after.distance_to(z_world_before) < 2.0, "Map wheel zoom pins world coordinate under cursor (%s -> %s)" % [str(z_world_before), str(z_world_after)])
		vhud.ij.boutons_infos[1] = false
		vhud.windows.scroll_res = saved_scroll_res_m

		# Zoomed LMB drag pans without issuing move order; short click still issues move order
		var pan_c0: Vector2 = vhud.windows.map_view_center
		var pan_start: Vector2 = wp6 + z_mr.get_center()
		gw_inst.sim._commandes.clear()
		vhud.windows.handle_mouse_button(pan_start, MOUSE_BUTTON_LEFT, true, false, false)
		vhud.windows.handle_mouse_motion(pan_start + Vector2(-24.0, -18.0))
		_assert(vhud.windows._map_panning, "Dragging >=4px on zoomed map enters panning mode")
		_assert(vhud.windows.map_view_center.distance_to(pan_c0) > 0.01, "Zoomed map drag shifts map_view_center")
		_assert(vhud.windows.update_hover(pan_start + Vector2(-24.0, -18.0), false, false).is_empty(), "Hover tooltips suppressed while panning zoomed map")
		vhud.windows.handle_mouse_button(pan_start + Vector2(-24.0, -18.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(not vhud.windows._map_panning and gw_inst.sim._commandes.is_empty(), "Releasing zoomed map pan does not queue a stray move order")
		# Short click (<4px) while zoomed still issues move order
		vhud.windows.handle_mouse_button(pan_start, MOUSE_BUTTON_LEFT, true, false, false)
		vhud.windows.handle_mouse_motion(pan_start + Vector2(1.0, 1.0))
		vhud.windows.handle_mouse_button(pan_start + Vector2(1.0, 1.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(not gw_inst.sim._commandes.is_empty(), "Short LMB click on zoomed map still issues a move order")
		gw_inst.sim._commandes.clear()

		# Render zoomed + filtered map view
		var map_zf_dessine := [0]
		var dessiner_map_zf := func() -> void:
			vhud.windows._draw_win_map(vhud, ThemeDB.fallback_font, Vector2.ZERO, pm_map)
			map_zf_dessine[0] += 1
		vhud.draw.connect(dessiner_map_zf)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_map_zf)
		_assert(map_zf_dessine[0] > 0, "Zoomed and resource-filtered map renders cleanly")

		# Zoom-reset badge tooltip and click
		var zr_pt: Vector2 = wp6 + VendettaWindows._map_zoom_reset_rect(z_mr).get_center()
		_assert(not vhud.windows.update_hover(zr_pt, false, false).is_empty(), "Map zoom-reset badge has tooltip")
		vhud.windows.handle_mouse_button(zr_pt, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(is_equal_approx(vhud.windows.map_zoom, 1.0) and vhud.windows.map_view_center.is_equal_approx(Vector2(0.5, 0.5)), "Clicking zoom-reset badge restores 1.0x centered view")
		# Wheel-down snaps back to 1.0
		vhud.windows.handle_mouse_wheel(z_cursor_abs, 1)
		_assert(vhud.windows.map_zoom > 1.0, "Map zooms back in before wheel-out check")
		vhud.windows.handle_mouse_wheel(z_cursor_abs, -1)
		_assert(is_equal_approx(vhud.windows.map_zoom, 1.0), "Wheel down snaps map_zoom cleanly back to 1.0")

		# Dead enemies/summons must not show on the map or trigger map tooltips
		var en_map: VendettaCharacter = null
		for c_m in gw_inst.sim.characters:
			if c_m.id != pm_map.id and c_m.team_id != pm_map.team_id and not c_m.is_projectile:
				en_map = c_m
				break
		_assert(en_map != null, "Map dead-enemy test found an enemy character")
		if en_map != null:
			var en_saved := {
				"hp": en_map.hp, "x": en_map.x, "y": en_map.y, "name": en_map.name,
				"master_id": en_map.master_id, "is_projectile": en_map.is_projectile,
				"in_own_house": en_map.in_own_house, "in_other_house": en_map.in_other_house,
				"in_own_castle": en_map.in_own_castle, "in_other_castle": en_map.in_other_castle,
			}
			en_map.in_own_house = false
			en_map.in_other_house = false
			en_map.in_own_castle = false
			en_map.in_other_castle = false
			en_map.is_projectile = false
			en_map.master_id = -1
			en_map.hp = 10.0
			en_map.name = "__MapDeadEnemy__"
			_assert(VendettaWindows._map_shows_char(en_map), "Living visible non-projectile enemy is shown on map")
			vhud.windows.map_zoom = 1.0
			vhud.windows.map_view_center = Vector2(0.5, 0.5)
			vhud.windows.map_show_resources = false
			var mr_check: Rect2 = vhud.windows._map_fit_rect()
			var clear_found := false
			var clear_wx: float = 0.0
			var clear_wy: float = 0.0
			for gy in range(15, 86, 7):
				for gx in range(15, 86, 7):
					var cx: float = float(gw_inst.sim.world.pixel_w) * (float(gx) / 100.0)
					var cy: float = float(gw_inst.sim.world.pixel_h) * (float(gy) / 100.0)
					var pt_c: Vector2 = vhud.windows._map_world_to_rect(cx, cy, mr_check)
					var ok_c := true
					for cs_m in gw_inst.sim.castles:
						if not cs_m.is_visible(): continue
						var csp: Vector2 = vhud.windows._map_world_to_rect(float(cs_m.x) + float(cs_m.width) * 0.5, float(cs_m.y) + float(cs_m.height) * 0.5, mr_check)
						if csp.distance_to(pt_c) < 12.0:
							ok_c = false
							break
					if ok_c:
						for h_m in gw_inst.sim.houses:
							if not h_m.is_visible(): continue
							var hsp: Vector2 = vhud.windows._map_world_to_rect(float(h_m.x) + float(h_m.width) * 0.5, float(h_m.y) + float(h_m.height) * 0.5, mr_check)
							if hsp.distance_to(pt_c) < 12.0:
								ok_c = false
								break
					if ok_c:
						clear_found = true
						clear_wx = cx
						clear_wy = cy
						break
				if clear_found:
					break
			_assert(clear_found, "Map dead-enemy test found a clear map spot")
			if clear_found:
				en_map.x = clear_wx
				en_map.y = clear_wy
				var ep_abs: Vector2 = wp6 + vhud.windows._map_world_to_rect(en_map.x, en_map.y, mr_check)
				_assert(vhud.windows.update_hover(ep_abs, false, false).contains("__MapDeadEnemy__"), "Living enemy triggers map hover tooltip")
				en_map.hp = 0.0
				_assert(not VendettaWindows._map_shows_char(en_map), "Dead enemy outside buildings is hidden from map")
				_assert(not vhud.windows.update_hover(ep_abs, false, false).contains("__MapDeadEnemy__"), "Dead enemy does not trigger map hover tooltip")
			en_map.hp = 0.0
			en_map.master_id = 0
			en_map.is_projectile = false
			_assert(not VendettaWindows._map_shows_char(en_map), "Dead summon is hidden from map")
			en_map.hp = 10.0
			en_map.master_id = -1
			en_map.in_own_castle = true
			_assert(not VendettaWindows._map_shows_char(en_map), "Living enemy inside castle is hidden from map")
			en_map.in_own_castle = false
			en_map.is_projectile = true
			_assert(not VendettaWindows._map_shows_char(en_map), "Living projectile is hidden from map")
			en_map.hp = float(en_saved["hp"])
			en_map.x = float(en_saved["x"])
			en_map.y = float(en_saved["y"])
			en_map.name = str(en_saved["name"])
			en_map.master_id = int(en_saved["master_id"])
			en_map.is_projectile = bool(en_saved["is_projectile"])
			en_map.in_own_house = bool(en_saved["in_own_house"])
			en_map.in_other_house = bool(en_saved["in_other_house"])
			en_map.in_own_castle = bool(en_saved["in_own_castle"])
			en_map.in_other_castle = bool(en_saved["in_other_castle"])

		# Restore map test state
		pm_map.alive = bool(map_saved_move[5])
		pm_map.moving = bool(map_saved_move[0])
		pm_map.dir_x = int(map_saved_move[1])
		pm_map.dir_y = int(map_saved_move[2])
		pm_map.path_x = map_saved_move[3]
		pm_map.path_y = map_saved_move[4]
		vhud.windows.map_expanded = map_saved_flags[0]
		vhud.windows.map_show_resources = map_saved_flags[1]
		vhud.windows.map_show_labels = map_saved_flags[2]
		vhud.windows.map_zoom = 1.0
		vhud.windows.map_view_center = Vector2(0.5, 0.5)
		vhud.windows.map_res_filter = -1
		vhud.windows._map_lmb_down = false
		vhud.windows._map_panning = false
		vhud.ij.scrolling_auto = map_saved_follow[0]
		gw_inst.renderer.follow_player = map_saved_follow[1]
		vhud.ij.boutons_infos = map_saved_infos
		vhud.windows.win_pos[6] = map_saved_wp6
		vhud.windows._live_drag_win_idx = -1

		# Building window (win_idx = 0): castle trade, shop, service, factory, plain house, tooltips, scrollbar drag, live drag & position_element
		var pb0: VendettaCharacter = gw_inst.sim.get_player()
		var b_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var b_saved_wp0: Vector2 = vhud.windows.win_pos[0]
		var b_saved_sc: Array[int] = [vhud.windows.scroll_res, vhud.windows.scroll_castle_res, vhud.windows.scroll_craft, vhud.windows._craft_batiment]
		var b_saved_p: Array = [pb0.in_own_castle, pb0.in_other_castle, pb0.in_own_house, pb0.in_other_house, pb0.alive, pb0.auto_service, pb0.action, pb0.craft_idx, pb0.craft_progress, pb0.gold]
		var bh0: VendettaBuilding = gw_inst.sim.get_house(pb0.id)
		var b_saved_h: Array = [bh0.building_type, bh0.built, bh0.hp, bh0.max_hp, bh0.gold, bh0.stock, bh0.max_stock, bh0.crafted_object_stock.duplicate(), bh0.craft_queue.duplicate(), bh0.can_shoot]

		var bt_shop: int = -1
		var bt_srv: int = -1
		var bt_fac: int = -1
		var bt_plain: int = -1
		for bti in range(GameDB.buildings.size()):
			var bdic: Dictionary = GameDB.buildings[bti]
			if bt_shop < 0 and bool(bdic.get("is_shop", false)) and not bool(bdic.get("is_factory", false)) and not bool(bdic.get("is_market", false)) and int(bdic.get("crafted_resource", -1)) >= 0:
				var rf_t: int = int(bdic.get("crafted_resource", -1))
				if rf_t >= 0 and rf_t < GameDB.resources.size() and int(GameDB.resources[rf_t].get("raw_material", -1)) >= 0:
					bt_shop = bti
			if bt_srv < 0 and int(bdic.get("service", 0)) > 0 and float(bdic.get("max_stock", 0.0)) > 0.0:
				bt_srv = bti
			if bool(bdic.get("is_factory", false)):
				var co_len: int = (bdic.get("crafted_objects", []) as Array).size()
				if bt_fac < 0 or (co_len > VendettaWindows.BLD_CRAFT_ROWS and (GameDB.buildings[bt_fac].get("crafted_objects", []) as Array).size() <= VendettaWindows.BLD_CRAFT_ROWS):
					bt_fac = bti
			if bt_plain < 0 and not bool(bdic.get("is_shop", false)) and not bool(bdic.get("is_factory", false)) and int(bdic.get("service", 0)) == 0 and not bool(bdic.get("is_market", false)):
				bt_plain = bti
		_assert(bt_shop >= 0 and bt_srv >= 0 and bt_fac >= 0 and bt_plain >= 0, "Found all building subtypes for window 0 tests (shop=%d srv=%d fac=%d plain=%d)" % [bt_shop, bt_srv, bt_fac, bt_plain])

		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 0)
		var wp0 := Vector2(180.0, 50.0)
		vhud.windows.win_pos[0] = wp0
		pb0.alive = true

		# Render all 5 building views via draw callback
		var b_dessine := [0]
		var dessiner_bld := func() -> void:
			# 1. Castle trade
			pb0.in_own_castle = true
			pb0.in_other_castle = false
			pb0.in_own_house = false
			pb0.in_other_house = false
			vhud.windows._draw_win_building(vhud, ThemeDB.fallback_font, Vector2.ZERO, pb0)
			# 2. Shop house (with recipe)
			pb0.in_own_castle = false
			pb0.in_own_house = true
			bh0.set_type_batiment(bt_shop)
			bh0.built = true
			bh0.hp = 400.0
			bh0.max_hp = 500
			bh0.gold = 75.0
			bh0.stock = 12.0
			bh0.max_stock = 40.0
			vhud.windows._draw_win_building(vhud, ThemeDB.fallback_font, Vector2.ZERO, pb0)
			# 3. Service house (with auto_service)
			bh0.set_type_batiment(bt_srv)
			bh0.built = true
			bh0.stock = 5.0
			bh0.max_stock = 20.0
			pb0.auto_service = true
			vhud.windows._draw_win_building(vhud, ThemeDB.fallback_font, Vector2.ZERO, pb0)
			# 4. Factory house (with queue & active craft)
			bh0.set_type_batiment(bt_fac)
			bh0.built = true
			bh0.stock = 3.0
			bh0.max_stock = 20.0
			bh0.craft_queue = [0, 0] as Array[int]
			pb0.action = 500
			pb0.craft_idx = 0
			pb0.craft_progress = 40.0
			vhud.windows._draw_win_building(vhud, ThemeDB.fallback_font, Vector2.ZERO, pb0)
			# 5. Plain house / tower
			bh0.set_type_batiment(bt_plain)
			bh0.built = false
			bh0.can_shoot = true
			vhud.windows._draw_win_building(vhud, ThemeDB.fallback_font, Vector2.ZERO, pb0)
			b_dessine[0] += 1
		vhud.draw.connect(dessiner_bld)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_bld)
		_assert(b_dessine[0] > 0, "Window 0 draws castle, shop, service, factory, and plain house views")

		# Castle trade mode: tooltips, commands, scrollbar & position_element
		pb0.in_own_castle = true
		pb0.in_other_castle = false
		pb0.in_own_house = false
		pb0.in_other_house = false
		vhud.windows.scroll_res = 0
		vhud.windows.scroll_castle_res = 0
		_assert(not vhud.windows.update_hover(wp0 + VendettaWindows.BLD_EMPEROR_RECT.get_center(), false, false).is_empty(), "Castle emperor crown button has tooltip")
		for j in range(3):
			_assert(not vhud.windows.update_hover(wp0 + VendettaWindows._bld_castle_repair_rect(j).get_center(), false, false).is_empty(), "Castle repair button %d has tooltip" % j)
		_assert(not vhud.windows.update_hover(wp0 + VendettaWindows._bld_trade_btn_rect(0, 0).get_center(), false, false).is_empty(), "Castle buy pill has tooltip")
		_assert(vhud.windows.update_hover(wp0 + VendettaWindows._btn_close_pos(0) + Vector2(12.0, 12.0), false, false) == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Building close button tooltip matches")
		_assert(vhud.windows.position_element("defilement", 0, 0) == Vector2i(wp0 + VendettaWindows.RES_SCROLL_UP_RECT.position), "position_element defilement up matches castle mode")
		_assert(vhud.windows.position_element("defilement", 0, 1) == Vector2i(wp0 + VendettaWindows.RES_SCROLL_DOWN_RECT.position), "position_element defilement down matches castle mode")
		_assert(vhud.windows.position_element("defilement", 0, 2) == Vector2i(wp0 + VendettaWindows.RES_SCROLL_TRACK_RECT.position), "position_element defilement track matches castle mode")
		gw_inst.sim._commandes.clear()
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows._bld_castle_repair_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not gw_inst.sim._commandes.is_empty(), "Clicking castle repair pill queues a command")
		gw_inst.sim._commandes.clear()
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows._bld_trade_btn_rect(0, 0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not gw_inst.sim._commandes.is_empty(), "Clicking castle buy pill queues a command")
		if GameDB.resources.size() > VendettaWindows.RES_ROWS:
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.RES_SCROLL_DOWN_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_castle_res == 1 and vhud.windows.scroll_res == 1, "Castle scrollbar down syncs scroll_castle_res and scroll_res")
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.RES_SCROLL_UP_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_castle_res == 0 and vhud.windows.scroll_res == 0, "Castle scrollbar up syncs scroll_castle_res and scroll_res")
			var max_sc_b: int = GameDB.resources.size() - VendettaWindows.RES_ROWS
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.RES_SCROLL_TRACK_RECT.position + Vector2(6.0, 20.0), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == 0, "LMB on castle scrollbar track starts drag")
			vhud.windows.handle_mouse_motion(wp0 + Vector2(298.0, VendettaWindows.RES_SCROLL_TRACK_RECT.end.y))
			_assert(vhud.windows.scroll_castle_res == max_sc_b and vhud.windows.scroll_res == max_sc_b, "Dragging castle scrollbar thumb updates both scroll offsets")
			vhud.windows.handle_mouse_button(wp0 + Vector2(298.0, VendettaWindows.RES_SCROLL_TRACK_RECT.end.y), MOUSE_BUTTON_LEFT, false, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == -1, "Releasing LMB ends castle scrollbar drag")

		# Shop house mode: position_element, gold withdraw & stock take tooltips/clicks
		pb0.in_own_castle = false
		pb0.in_own_house = true
		bh0.set_type_batiment(bt_shop)
		bh0.built = true
		bh0.gold = 50.0
		bh0.stock = 10.0
		for j in range(3):
			_assert(vhud.windows.position_element("transfert_stock_maison", j, 0) == Vector2i(wp0 + VendettaWindows._bld_shop_btn_rect(j).position), "position_element transfert_stock_maison matches shop pill %d" % j)
		_assert(not vhud.windows.update_hover(wp0 + VendettaWindows._bld_gold_btn_rect(0).get_center(), false, false).is_empty(), "Own house gold withdraw pill has tooltip")
		_assert(not vhud.windows.update_hover(wp0 + VendettaWindows._bld_shop_btn_rect(0).get_center(), false, false).is_empty(), "Own shop stock take pill has tooltip")
		gw_inst.sim._commandes.clear()
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows._bld_gold_btn_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not gw_inst.sim._commandes.is_empty(), "Clicking gold withdraw pill queues a command")
		gw_inst.sim._commandes.clear()
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows._bld_shop_btn_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(not gw_inst.sim._commandes.is_empty(), "Clicking shop stock take pill queues a command")

		# Service house mode: price tooltip & RMB auto_service toggle
		bh0.set_type_batiment(bt_srv)
		bh0.built = true
		bh0.stock = 5.0
		bh0.max_stock = 20.0
		pb0.auto_service = false
		var tt_srv: String = vhud.windows.update_hover(wp0 + VendettaWindows.BLD_SERVICE_BTN_RECT.get_center(), false, false)
		_assert(tt_srv.contains(GameDB.tr_ui("EtiquettePrix", "Prix")), "Service button tooltip includes price (%s)" % tt_srv)
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows.BLD_SERVICE_BTN_RECT.get_center(), MOUSE_BUTTON_RIGHT, true, false, false)
		_assert(pb0.auto_service, "RMB on service button toggles auto_service on")
		vhud.windows.handle_mouse_button(wp0 + VendettaWindows.BLD_SERVICE_BTN_RECT.get_center(), MOUSE_BUTTON_RIGHT, true, false, false)
		_assert(not pb0.auto_service, "RMB again on service button toggles auto_service off")

		# Factory house mode: position_element, tooltips, craft queue & scrollbar
		bh0.set_type_batiment(bt_fac)
		bh0.built = true
		bh0.craft_queue.clear()
		vhud.windows.scroll_craft = 0
		var fac_co: Array = GameDB.buildings[bt_fac].get("crafted_objects", [])
		var fac_oi0: int = int(fac_co[0]) if not fac_co.is_empty() else -1
		_assert(vhud.windows.position_element("fabriquer", 0, 0) == Vector2i(wp0 + VendettaWindows._bld_craft_btn_rect(0).position), "position_element fabriquer matches modern craft button")
		_assert(vhud.windows.position_element("objets_maison", 0, 0) == Vector2i(wp0 + VendettaWindows._bld_craft_obj_icon_rect(0).position), "position_element objets_maison matches modern object icon slot")
		_assert(vhud.windows.position_element("defilement", 0, 0) == Vector2i(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_UP_RECT.position), "position_element defilement up matches factory mode")
		_assert(vhud.windows.position_element("defilement", 0, 1) == Vector2i(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_DOWN_RECT.position), "position_element defilement down matches factory mode")
		_assert(vhud.windows.position_element("defilement", 0, 2) == Vector2i(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_TRACK_RECT.position), "position_element defilement track matches factory mode")
		if fac_oi0 >= 0:
			_assert(vhud.windows.update_hover(wp0 + VendettaWindows._bld_craft_obj_icon_rect(0).get_center(), false, false) == vhud.windows.format_object_tooltip(fac_oi0, pb0), "Factory object row tooltip matches format_object_tooltip")
			_assert(vhud.windows.update_hover(wp0 + VendettaWindows._bld_craft_btn_rect(0).get_center(), false, false) == vhud.windows.info_bulle_fabriquer(fac_oi0, pb0), "Factory craft button tooltip matches info_bulle_fabriquer")
		# Force afford + age for craft queue click test if row 0 is craftable
		var b_saved_age: int = gw_inst.sim.fiefs[pb0.fief_id].age
		var b_saved_res0: Dictionary = {}
		if fac_oi0 >= 0:
			gw_inst.sim.fiefs[pb0.fief_id].age = maxi(b_saved_age, int(GameDB.objects[fac_oi0].get("age", 1)) - 1)
			var pr0: Dictionary = GameDB.objects[fac_oi0].get("price_resources", {})
			for rk0 in pr0.keys():
				var ri0: int = int(rk0)
				b_saved_res0[ri0] = pb0.get_resource(ri0)
				pb0.set_resource(ri0, maxf(pb0.get_resource(ri0), float(pr0[rk0])))
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows._bld_craft_btn_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(bh0.craft_queue.size() == 1 and bh0.craft_queue[0] == 0, "Clicking craft button queues item 0 in factory craft_queue")
			gw_inst.sim.fiefs[pb0.fief_id].age = b_saved_age
			for ri0 in b_saved_res0.keys():
				pb0.set_resource(int(ri0), float(b_saved_res0[ri0]))
		if fac_co.size() > VendettaWindows.BLD_CRAFT_ROWS:
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_DOWN_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_craft == 1, "Factory scrollbar down increments scroll_craft")
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_UP_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_craft == 0, "Factory scrollbar up decrements scroll_craft")
			var max_cf: int = fac_co.size() - VendettaWindows.BLD_CRAFT_ROWS
			vhud.windows.handle_mouse_button(wp0 + VendettaWindows.BLD_CRAFT_SCROLL_TRACK_RECT.position + Vector2(6.0, 20.0), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == 0, "LMB on factory scrollbar track starts drag")
			vhud.windows.handle_mouse_motion(wp0 + Vector2(298.0, VendettaWindows.BLD_CRAFT_SCROLL_TRACK_RECT.end.y))
			_assert(vhud.windows.scroll_craft == max_cf, "Dragging factory scrollbar thumb updates scroll_craft")
			vhud.windows.handle_mouse_button(wp0 + Vector2(298.0, VendettaWindows.BLD_CRAFT_SCROLL_TRACK_RECT.end.y), MOUSE_BUTTON_LEFT, false, false, false)

		# Continuous live drag & RMB reset on building window header
		var bdrag_start: Vector2 = wp0 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(bdrag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 0, "LMB on building header starts live drag")
		vhud.windows.handle_mouse_motion(bdrag_start + Vector2(24.0, 14.0))
		_assert(vhud.windows.win_pos[0].is_equal_approx(wp0 + Vector2(24.0, 14.0)), "Mouse motion continuously moves building window")
		_assert(vhud.windows.update_hover(bdrag_start + Vector2(24.0, 14.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging building window")
		vhud.windows.handle_mouse_button(bdrag_start + Vector2(24.0, 14.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends building live drag")
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[0] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_b: Vector2 = vhud.windows._vp_size()
		var expected_b_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[0].x, 0.0, maxf(0.0, vp_b.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[0].y, 0.0, maxf(0.0, vp_b.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[0].is_equal_approx(expected_b_reset), "RMB on building header resets position to DEFAULT_POS[0]")

		# Restore building test state
		gw_inst.sim._commandes.clear()
		bh0.set_type_batiment(int(b_saved_h[0]))
		bh0.built = bool(b_saved_h[1])
		bh0.hp = float(b_saved_h[2])
		bh0.max_hp = int(b_saved_h[3])
		bh0.gold = float(b_saved_h[4])
		bh0.stock = float(b_saved_h[5])
		bh0.max_stock = float(b_saved_h[6])
		bh0.crafted_object_stock = b_saved_h[7]
		bh0.craft_queue = b_saved_h[8]
		bh0.can_shoot = bool(b_saved_h[9])
		pb0.in_own_castle = bool(b_saved_p[0])
		pb0.in_other_castle = bool(b_saved_p[1])
		pb0.in_own_house = bool(b_saved_p[2])
		pb0.in_other_house = bool(b_saved_p[3])
		pb0.alive = bool(b_saved_p[4])
		pb0.auto_service = bool(b_saved_p[5])
		pb0.action = int(b_saved_p[6])
		pb0.craft_idx = int(b_saved_p[7])
		pb0.craft_progress = float(b_saved_p[8])
		pb0.gold = float(b_saved_p[9])
		vhud.ij.boutons_infos = b_saved_infos
		vhud.windows.win_pos[0] = b_saved_wp0
		vhud.windows.scroll_res = b_saved_sc[0]
		vhud.windows.scroll_castle_res = b_saved_sc[1]
		vhud.windows.scroll_craft = b_saved_sc[2]
		vhud.windows._craft_batiment = b_saved_sc[3]
		vhud.windows._live_drag_win_idx = -1
		vhud.windows._dragging_scrollbar_win = -1

		# Character window (win_idx = 2): rendering (plain/job/emperor), resistance chips & tooltip, live drag & RMB reset
		var pc2: VendettaCharacter = gw_inst.sim.get_player()
		var hc2: VendettaBuilding = gw_inst.sim.get_house(pc2.id)
		var c_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var c_saved_wp2: Vector2 = vhud.windows.win_pos[2]
		var c_saved_emp: bool = pc2.emperor
		var c_saved_bh: int = pc2.bonus_max_hp
		var c_saved_arm: int = pc2.bonus_armor
		var c_saved_spd: int = pc2.bonus_speed
		var c_saved_res: PackedFloat32Array = pc2.bonus_resistances.duplicate()
		var c_saved_built: bool = hc2.built if hc2 != null else false

		var c_dessine := [0]
		var dessiner_char := func() -> void:
			# 1. Plain hero with bonuses & positive/negative resistances
			pc2.emperor = false
			if hc2 != null:
				hc2.built = false
			pc2.bonus_max_hp = pc2.max_hp + 25
			pc2.bonus_armor = pc2.armor + 4
			pc2.bonus_speed = 2
			if pc2.bonus_resistances.size() >= 2:
				pc2.bonus_resistances[0] = 0.75
				pc2.bonus_resistances[1] = 1.25
			vhud.windows._draw_win_character(vhud, ThemeDB.fallback_font, Vector2.ZERO, pc2)
			# 2. Built-house job hero
			if hc2 != null:
				hc2.built = true
			vhud.windows._draw_win_character(vhud, ThemeDB.fallback_font, Vector2.ZERO, pc2)
			# 3. Emperor hero
			pc2.emperor = true
			vhud.windows._draw_win_character(vhud, ThemeDB.fallback_font, Vector2.ZERO, pc2)
			c_dessine[0] += 1
		vhud.draw.connect(dessiner_char)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_char)
		_assert(c_dessine[0] > 0, "Window 2 draws plain, job, and emperor character views")

		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 2)
		var wp2 := Vector2(120.0, 48.0)
		vhud.windows.win_pos[2] = wp2
		_assert(vhud.windows.update_hover(wp2 + VendettaWindows._btn_close_pos(2) + Vector2(12.0, 12.0), false, false) == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Character close button tooltip matches")

		var res_tt: String = vhud.windows.update_hover(wp2 + VendettaWindows.CHAR_RES_RECT.get_center(), false, false)
		_assert(vhud.windows._char_hover_part == "resistances", "Hovering resistances card sets _char_hover_part")
		for ri_c in range(mini(pc2.bonus_resistances.size(), GameDB.resistances.size())):
			var exp_pct: int = int(round((1.0 - pc2.bonus_resistances[ri_c]) * 100.0))
			_assert(res_tt.contains("%+d%%" % exp_pct), "Resistances tooltip contains %+d%% (%s)" % [exp_pct, res_tt])

		# Continuous live drag & RMB reset on character window header
		var cdrag_start: Vector2 = wp2 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(cdrag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 2, "LMB on character header starts live drag")
		vhud.windows.handle_mouse_motion(cdrag_start + Vector2(30.0, 20.0))
		_assert(vhud.windows.win_pos[2].is_equal_approx(wp2 + Vector2(30.0, 20.0)), "Mouse motion continuously moves character window")
		_assert(vhud.windows.update_hover(cdrag_start + Vector2(30.0, 20.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging character window")
		vhud.windows.handle_mouse_button(cdrag_start + Vector2(30.0, 20.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends character live drag")
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[2] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_c: Vector2 = vhud.windows._vp_size()
		var expected_c_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[2].x, 0.0, maxf(0.0, vp_c.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[2].y, 0.0, maxf(0.0, vp_c.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[2].is_equal_approx(expected_c_reset), "RMB on character header resets position to DEFAULT_POS[2]")

		# Restore character test state
		pc2.emperor = c_saved_emp
		pc2.bonus_max_hp = c_saved_bh
		pc2.bonus_armor = c_saved_arm
		pc2.bonus_speed = c_saved_spd
		pc2.bonus_resistances = c_saved_res
		if hc2 != null:
			hc2.built = c_saved_built
		vhud.ij.boutons_infos = c_saved_infos
		vhud.windows.win_pos[2] = c_saved_wp2
		vhud.windows._live_drag_win_idx = -1

		# Skills window (win_idx = 3): empty/populated render, sort/filter pills, tooltips, scrollbar drag, position_element, live drag & RMB reset
		var ps3: VendettaCharacter = gw_inst.sim.get_player()
		var s_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var s_saved_wp3: Vector2 = vhud.windows.win_pos[3]
		var s_saved_sc: int = vhud.windows.scroll_skills
		var s_saved_tri: int = vhud.ij.competences_tri
		var s_saved_all: bool = vhud.ij.competences_toutes
		var s_saved_tab: Array[Dictionary] = vhud.ij.tab_comp.duplicate(true)

		var mock_skills: Array[Dictionary] = []
		mock_skills.append({"nom": "Épée :", "valeur": 25, "active": true, "bonus": true, "niv_plus": 0.65})
		mock_skills.append({"nom": "Minage :", "valeur": 12, "active": false, "bonus": false, "niv_plus": 0.30})
		mock_skills.append({"nom": "Forge :", "valeur": 0, "active": false, "bonus": false, "niv_plus": 0.0})
		for si_k in range(18):
			mock_skills.append({"nom": "Skill %d :" % si_k, "valeur": si_k, "active": false, "bonus": false, "niv_plus": 0.1})

		var s_dessine := [0]
		var dessiner_skills := func() -> void:
			vhud.ij.tab_comp.clear()
			vhud.windows._draw_win_skills(vhud, ThemeDB.fallback_font, Vector2.ZERO, ps3)
			vhud.ij.tab_comp = mock_skills.duplicate(true)
			vhud.windows._draw_win_skills(vhud, ThemeDB.fallback_font, Vector2.ZERO, ps3)
			s_dessine[0] += 1
		vhud.draw.connect(dessiner_skills)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_skills)
		_assert(s_dessine[0] > 0, "Window 3 draws empty and populated skills views")

		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = (bi == 3)
		var wp3 := Vector2(140.0, 60.0)
		vhud.windows.win_pos[3] = wp3
		vhud.ij.tab_comp = mock_skills.duplicate(true)
		vhud.windows.scroll_skills = 0
		_assert(vhud.windows.update_hover(wp3 + VendettaWindows._btn_close_pos(3) + Vector2(12.0, 12.0), false, false) == GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)"), "Skills close button tooltip matches")
		for i_sb in range(4):
			var exp_tt: String = GameDB.tr_fen("BoutonCompetence%dEtiquette" % (i_sb + 1), "")
			var got_tt: String = vhud.windows.update_hover(wp3 + VendettaWindows._skills_btn_rect(i_sb).get_center(), false, false)
			_assert(got_tt == exp_tt, "Skills pill %d tooltip matches (%s vs %s)" % [i_sb, got_tt, exp_tt])

		# Sort pills update sort mode & reset scroll; View all pill toggles skills_show_all
		vhud.windows.scroll_skills = 2
		vhud.ij.competences_tri = 0
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows._skills_btn_rect(1).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.skills_sort_mode == 1 and vhud.windows.scroll_skills == 0, "Clicking A-Z sort pill updates sort mode and resets scroll_skills")
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows._skills_btn_rect(2).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.skills_sort_mode == 2, "Clicking 0-9 sort pill updates sort mode")
		var before_all: bool = vhud.windows.skills_show_all
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows._skills_btn_rect(3).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.skills_show_all != before_all, "Clicking View all pill toggles skills_show_all")

		# Re-populate mock rows for scrollbar test (since bouton_competences rebuilt tab_comp)
		vhud.ij.tab_comp = mock_skills.duplicate(true)
		vhud.windows.scroll_skills = 0
		_assert(vhud.windows.position_element("defilement", 3, 0) == Vector2i(wp3 + VendettaWindows.SKILLS_SCROLL_UP_RECT.position), "position_element defilement up matches skills window")
		_assert(vhud.windows.position_element("defilement", 3, 1) == Vector2i(wp3 + VendettaWindows.SKILLS_SCROLL_DOWN_RECT.position), "position_element defilement down matches skills window")
		_assert(vhud.windows.position_element("defilement", 3, 2) == Vector2i(wp3 + VendettaWindows.SKILLS_SCROLL_TRACK_RECT.position), "position_element defilement track matches skills window")
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows.SKILLS_SCROLL_DOWN_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.scroll_skills == 1, "Skills scrollbar down increments scroll_skills")
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows.SKILLS_SCROLL_UP_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.scroll_skills == 0, "Skills scrollbar up decrements scroll_skills")
		var max_sk_t: int = mock_skills.size() - VendettaWindows.SKILLS_ROWS
		vhud.windows.handle_mouse_button(wp3 + VendettaWindows.SKILLS_SCROLL_TRACK_RECT.position + Vector2(6.0, 20.0), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._dragging_scrollbar_win == 3, "LMB on skills scrollbar track starts drag")
		vhud.windows.handle_mouse_motion(wp3 + Vector2(298.0, VendettaWindows.SKILLS_SCROLL_TRACK_RECT.end.y))
		_assert(vhud.windows.scroll_skills == max_sk_t, "Dragging skills scrollbar thumb updates scroll_skills")
		vhud.windows.handle_mouse_button(wp3 + Vector2(298.0, VendettaWindows.SKILLS_SCROLL_TRACK_RECT.end.y), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._dragging_scrollbar_win == -1, "Releasing LMB ends skills scrollbar drag")

		# Continuous live drag & RMB reset on skills window header
		var sdrag_start: Vector2 = wp3 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(sdrag_start, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 3, "LMB on skills header starts live drag")
		vhud.windows.handle_mouse_motion(sdrag_start + Vector2(26.0, 18.0))
		_assert(vhud.windows.win_pos[3].is_equal_approx(wp3 + Vector2(26.0, 18.0)), "Mouse motion continuously moves skills window")
		_assert(vhud.windows.update_hover(sdrag_start + Vector2(26.0, 18.0), false, false).is_empty(), "Hover tooltips suppressed while live-dragging skills window")
		vhud.windows.handle_mouse_button(sdrag_start + Vector2(26.0, 18.0), MOUSE_BUTTON_LEFT, false, false, false)
		_assert(vhud.windows._live_drag_win_idx == -1, "LMB release ends skills live drag")
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[3] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_s: Vector2 = vhud.windows._vp_size()
		var expected_s_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[3].x, 0.0, maxf(0.0, vp_s.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[3].y, 0.0, maxf(0.0, vp_s.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[3].is_equal_approx(expected_s_reset), "RMB on skills header resets position to DEFAULT_POS[3]")

		# Restore skills test state
		vhud.ij.boutons_infos = s_saved_infos
		vhud.windows.win_pos[3] = s_saved_wp3
		vhud.windows.scroll_skills = s_saved_sc
		vhud.ij.competences_tri = s_saved_tri
		vhud.ij.competences_toutes = s_saved_all
		vhud.ij.tab_comp = s_saved_tab
		vhud.windows._live_drag_win_idx = -1
		vhud.windows._dragging_scrollbar_win = -1
		# Bag objects say how to sell them in a castle (EtiquetteObjetVendre)
		var arc: int = -1
		for k in GameDB.objects.size():
			if str(GameDB.objects[k].get("name", "")) == "Arc court":
				arc = k
				break
		if arc >= 0:
			var pv: VendettaCharacter = gw_inst.sim.get_player()
			var sauve_lieu: Array = [pv.in_own_castle, pv.in_other_castle, pv.in_other_house]
			var indice_vendre: String = GameDB.tr_ui("EtiquetteObjetVendre", "(Déposez l'objet pour le vendre)")
			pv.in_own_castle = true
			var tt_dedans: String = vhud.windows.format_object_tooltip(arc, pv, true)
			_assert(tt_dedans.contains(indice_vendre) and tt_dedans.contains("Ctrl"), "In a castle a bag bow says how to sell it")
			pv.in_own_castle = false
			pv.in_other_castle = false
			pv.in_other_house = false
			_assert(not vhud.windows.format_object_tooltip(arc, pv, true).contains(indice_vendre), "Outside a castle or market there is no selling hint")
			pv.in_own_castle = sauve_lieu[0]
			pv.in_other_castle = sauve_lieu[1]
			pv.in_other_house = sauve_lieu[2]
		# Mousquet: the sulfur each shot uses, red when the hero has less
		var mousquet: int = -1
		for k in GameDB.objects.size():
			if str(GameDB.objects[k].get("name", "")) == "Mousquet":
				mousquet = k
				break
		if mousquet >= 0:
			var pm: VendettaCharacter = gw_inst.sim.get_player()
			var ri_m: int = int(GameDB.objects[mousquet]["cost_res_idx"])
			var sauve_m: float = pm.get_ressource(ri_m)
			pm.resources[ri_m] = 1.0
			var tt_m: String = vhud.windows.format_object_tooltip(mousquet, pm)
			_assert(tt_m.contains("&Par attaque : 1.8 soufre (1)"), "A mousquet's tooltip shows 1.8 sulfur a shot, red with 1 (%s)" % tt_m.replace("\n", " | "))
			pm.resources[ri_m] = 5.0
			_assert(vhud.windows.format_object_tooltip(mousquet, pm).contains("\nPar attaque : 1.8 soufre"), "With enough sulfur the shot cost is not red")
			pm.resources[ri_m] = sauve_m
			# the craft button of an object from a later age: red, with the age
			var fief_m = gw_inst.sim.fiefs[pm.fief_id]
			var age_m: int = fief_m.age
			fief_m.age = 0
			var tt_fab: String = vhud.windows.info_bulle_fabriquer(mousquet, pm)
			_assert(tt_fab.begins_with("&") and tt_fab.contains("&(Epoque : "), "A craft button of a later age is red and names the age (%s)" % tt_fab.replace("\n", " | "))
			fief_m.age = age_m
		# Bottom right: one line per nation still in the game
		var nations: Array[Fief] = vhud.nations_en_jeu()
		_assert(nations.size() >= 1 and nations.size() <= gw_inst.sim.fiefs.size(), "The bottom right lists the nations in the game (%d)" % nations.size())
		var fn: Fief = nations[0]
		var sauve_morts: int = fn.dead_count
		var cn: VendettaBuilding = gw_inst.sim.get_castle(fn.id)
		var sauve_pv: float = cn.hp if cn != null else 0.0
		fn.dead_count = fn.citizen_count
		if cn != null:
			cn.hp = 0.0
		_assert(not vhud.nations_en_jeu().has(fn), "A nation with no castle and nobody alive leaves the list")
		fn.dead_count = sauve_morts
		if cn != null:
			cn.hp = sauve_pv
		# Saving again writes over the save this game was loaded from or saved to
		var sauve_nom: String = gw_inst.nom_sauvegarde
		var sauve_campagne: bool = gw_inst.sim.campagne
		gw_inst.sim.campagne = false
		gw_inst.nom_sauvegarde = "TestMemeSauvegarde"
		gw_inst._quick_save()
		gw_inst._quick_save()
		_assert(gw_inst.nom_sauvegarde == "TestMemeSauvegarde" and not SaveManager.load_world("TestMemeSauvegarde").is_empty(), "Saving a loaded or saved game writes over the same save")
		SaveManager.delete_world("TestMemeSauvegarde")
		gw_inst.nom_sauvegarde = ""
		var dt: Dictionary = Time.get_datetime_dict_from_system()
		var deja: bool = not SaveManager.load_world("%02d_%02d_%04d__%02d_%02d" % [dt.day, dt.month, dt.year, dt.hour, dt.minute]).is_empty()
		gw_inst._quick_save()
		var nom_date: String = gw_inst.nom_sauvegarde
		_assert(nom_date.contains("__"), "A game never saved gets a new dated save (%s)" % nom_date)
		# Saving after loading an automatic save creates a new manual save and subsequent saves overwrite that manual save
		_assert(gw_inst.est_sauvegarde_automatique("Sauvegarde automatique"), "Detects FR automatic save name")
		_assert(gw_inst.est_sauvegarde_automatique("Automatic save"), "Detects EN automatic save name")
		_assert(gw_inst.est_sauvegarde_automatique(GameSimulation.cfg_sav_monde_nom), "Detects configured automatic save name")
		_assert(not gw_inst.est_sauvegarde_automatique("TestMemeSauvegarde"), "Manual save name is not treated as automatic")
		gw_inst.nom_sauvegarde = GameSimulation.cfg_sav_monde_nom
		gw_inst._quick_save()
		var nom_auto1: String = gw_inst.nom_sauvegarde
		_assert(nom_auto1 != GameSimulation.cfg_sav_monde_nom and nom_auto1.contains("__") and SaveManager.world_exists(nom_auto1), "Manual save after automatic save creates a new manual save (%s)" % nom_auto1)
		gw_inst._quick_save()
		_assert(gw_inst.nom_sauvegarde == nom_auto1, "Subsequent manual save overwrites the newly created manual save")
		# Same-minute collision picks a unique suffix and subsequent save reuses it
		gw_inst.nom_sauvegarde = "Automatic save"
		gw_inst._quick_save()
		var nom_auto2: String = gw_inst.nom_sauvegarde
		_assert(nom_auto2 != nom_auto1 and SaveManager.world_exists(nom_auto1) and SaveManager.world_exists(nom_auto2), "Second manual save from automatic save in same minute gets a distinct name (%s vs %s)" % [nom_auto2, nom_auto1])
		gw_inst._quick_save()
		_assert(gw_inst.nom_sauvegarde == nom_auto2, "Subsequent manual save reuses the second distinct manual save")
		if nom_auto2 != "" and nom_auto2 != nom_date:
			SaveManager.delete_world(nom_auto2)
		if nom_auto1 != "" and nom_auto1 != nom_date:
			SaveManager.delete_world(nom_auto1)
		if nom_date != "" and not deja:   # never delete a save of the player's
			SaveManager.delete_world(nom_date)
		gw_inst.nom_sauvegarde = sauve_nom
		gw_inst.sim.campagne = sauve_campagne
		# Eating tooltips list only what a resource gives (no "+0 Énergie")
		var g_herbes: String = VendettaWindows.gains_ressource({"gain_hp": 0.5, "gain_energy": 0.0})
		var g_biere: String = VendettaWindows.gains_ressource({"gain_morale": 2.0})
		_assert(g_herbes.contains("+0.5") and not g_herbes.contains("+0 "), "Herbs: +0.5 Vie, no zero gain (%s)" % g_herbes.strip_edges())
		_assert(g_biere.contains("+2") and not g_biere.contains(GameDB.tr_ui("EtiquetteVie", "Vie")), "Beer: its Moral only (%s)" % g_biere.strip_edges())
		_assert(VendettaWindows.gains_ressource({}) == "", "Nothing given: no line")
		# Age change progress: a float, half way when half the time is gone
		var fe: Fief = gw_inst.sim.fiefs[0]
		var sauve_fe: Array = [fe.changing_age, fe.age_timer, fe.age_timer_max]
		fe.changing_age = true
		fe.age_timer_max = 1000
		fe.age_timer = 500
		_assert(is_equal_approx(fe.progression_epoque(), 0.5), "Age change at half time is 50 %% (got %.2f)" % fe.progression_epoque())
		fe.age_timer_max = 0   # an older save
		_assert(fe.progression_epoque() >= 0.0 and fe.progression_epoque() <= 1.0, "Without age_timer_max the progress comes from the age's duration")
		fe.changing_age = sauve_fe[0]
		fe.age_timer = sauve_fe[1]
		fe.age_timer_max = sauve_fe[2]
		# Redesigned top-center age card (idle & advancing + FPS pill) and bottom-right stats card
		var hud_p: VendettaCharacter = gw_inst.sim.get_player()
		var hud_f: Fief = gw_inst.sim.fiefs[hud_p.fief_id]
		var hud_f_saved: Array = [hud_f.changing_age, hud_f.age_timer, hud_f.age_timer_max]
		var hud_fps_saved: bool = InterfaceJoueur.afficher_fps
		hud_f.changing_age = false
		var r_age_idle: Rect2 = vhud._age_card_rect(ThemeDB.fallback_font, hud_f)
		_assert(is_equal_approx(r_age_idle.position.y, 1.0) and r_age_idle.end.y <= 39.0 and r_age_idle.end.y < VendettaWindows.TOP_HUD_SAFE_Y, "Idle age card clears TOP_HUD_SAFE_Y (%s)" % str(r_age_idle))
		hud_f.changing_age = true
		hud_f.age_timer_max = 1000
		hud_f.age_timer = 320
		var r_age_adv: Rect2 = vhud._age_card_rect(ThemeDB.fallback_font, hud_f)
		_assert(is_equal_approx(r_age_adv.position.y, 1.0) and is_equal_approx(r_age_adv.size.y, 38.0) and r_age_adv.end.y < VendettaWindows.TOP_HUD_SAFE_Y, "Advancing age card matches top dock height and clears TOP_HUD_SAFE_Y (%s)" % str(r_age_adv))
		InterfaceJoueur.afficher_fps = true
		var panels_drawn := [0]
		var dessiner_panels := func() -> void:
			hud_f.changing_age = false
			vhud._draw_age_and_fps(ThemeDB.fallback_font, hud_p)
			hud_f.changing_age = true
			vhud._draw_age_and_fps(ThemeDB.fallback_font, hud_p)
			vhud._draw_stats_bottom_right(ThemeDB.fallback_font, hud_p)
			panels_drawn[0] += 1
		vhud.draw.connect(dessiner_panels)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_panels)
		_assert(panels_drawn[0] > 0, "Redesigned age card, FPS pill, and bottom-right stats card render cleanly")
		hud_f.changing_age = hud_f_saved[0]
		hud_f.age_timer = hud_f_saved[1]
		hud_f.age_timer_max = hud_f_saved[2]
		InterfaceJoueur.afficher_fps = hud_fps_saved
		# Equipment looks are found by name under Apparences (horses, helmets...)
		var sans_image: Array[String] = []
		for o in GameDB.objects:
			var fo: String = str(o.get("appearance_file_m", ""))
			if fo != "" and wr_comp_test(gw_inst)._resolve_overlay_tex(str(o.get("appearance_path", "")), fo) == null:
				sans_image.append(str(o.get("name", "")))
		_assert(sans_image.is_empty(), "Every object look has its image (missing: %s)" % ", ".join(sans_image))
		# Attack orders: the first strike is forced, a re-click while the gauge
		# refills is not
		var tireur: VendettaCharacter = gw_inst.sim.get_player()
		var cible_t: int = -1
		for ct in gw_inst.sim.characters:
			if ct != tireur and ct.is_alive():
				cible_t = ct.id
				break
		if cible_t >= 0:
			var sauve_action: int = tireur.action
			tireur.en_recharge = false
			tireur.attaquer_perso(cible_t)
			_assert(tireur.force_attack, "A first attack order strikes at once")
			tireur.en_recharge = true
			tireur.attaquer_perso(cible_t)
			_assert(not tireur.force_attack, "Clicking again while reloading does not force another shot")
			tireur.attack = tireur.get_max_attaque()
			tireur.recuperation_rapide()
			_assert(not tireur.en_recharge, "A full attack gauge ends the reload")
			tireur.force_attack = false
			tireur.arreter()
			tireur.action = sauve_action
		# Build button tooltip: what the building makes, red when out of reach
		var bt_fab: int = -1
		for bi in range(GameDB.buildings.size()):
			if not (GameDB.buildings[bi].get("crafted_objects", []) as Array).is_empty():
				bt_fab = bi
				break
		_assert(bt_fab >= 0, "Some building makes objects")
		if bt_fab >= 0:
			var nb_fab: int = (GameDB.buildings[bt_fab]["crafted_objects"] as Array).size()
			var lf: Array[String] = VendettaHUD.lignes_fabrication(bt_fab, gw_inst.sim.get_player(), -1)
			_assert(lf.size() == nb_fab + 2, "The tooltip lists the %d objects it makes (got %d lines)" % [nb_fab, lf.size() - 2])
			var tous_rouges := true
			for l in lf.slice(2):
				if not l.begins_with("&"):
					tous_rouges = false
			_assert(tous_rouges, "Before their age every object is red")
			_assert(lf[2].contains(" / "), "Each resource shows have / need (%s)" % lf[2])
		# Escape: pause menu over the game, which pauses under it
		var echap := InputEventKey.new()
		echap.physical_keycode = KEY_ESCAPE
		echap.keycode = KEY_ESCAPE
		echap.pressed = true
		var mp: MenuPause = gw_inst.menu_pause
		gw_inst.sim.paused = false
		gw_inst._unhandled_input(echap)
		_assert(mp.visible and gw_inst.sim.paused, "Escape opens the pause menu and pauses the game")
		vhud._process(0.016)
		_assert(vhud.entree_bloquee and vhud._cur_cursor == 0 and vhud._hud_tooltip == "" and vhud._world_tooltip == "", "Under the pause menu the game gives no cursor or tooltip")
		_assert(not vhud.windows.confirm_visible, "Escape no longer asks to quit at once")
		var avant_b: bool = vhud.ij.boutons_infos[0]
		gw_inst._unhandled_input(kb)
		_assert(vhud.ij.boutons_infos[0] == avant_b, "Game keys do nothing under the pause menu")
		mp.ouvrir_options()
		await get_tree().process_frame
		_assert(mp.options.visible and not mp._cadre.visible, "Options opens from the pause menu, in its place")
		gw_inst._unhandled_input(echap)
		_assert(not mp.options.visible and mp._cadre.visible and mp.visible and gw_inst.sim.paused, "Escape closes the options, back to the menu, still paused")
		_assert(not InterfaceJoueur.touches.is_empty(), "The keys are read again after the options")
		mp._demander_confirmation()
		_assert(mp._confirmation.visible and not mp._menu.visible, "Quitter asks for a confirmation in the menu")
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(mp._cadre.size.y < 200.0, "The quit question's frame fits its two lines (%.0f px)" % mp._cadre.size.y)
		gw_inst._unhandled_input(echap)
		_assert(mp._menu.visible and mp.visible, "Escape answers no")
		gw_inst._unhandled_input(echap)
		_assert(not mp.visible and not gw_inst.sim.paused, "Escape again closes the menu and resumes")
		_assert(not vhud.entree_bloquee, "The game has the mouse back after the menu")
		# Redesigned Hotbar 1-9 and Temp Effects strip: render, hover, dock gap, bind/clear, temp effect tooltip
		var ph: VendettaCharacter = gw_inst.sim.get_player()
		var hb_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var hb_saved_hk: Dictionary = ph.obj_hotkeys.duplicate()
		var hb_saved_tfx: Array = ph.temp_effects.duplicate(true)
		var hb_saved_eq: Array = ph.equipped.duplicate()
		var hb_saved_inv0: Dictionary = ph.inventory[0].duplicate()
		var hb_saved_cd: Array = ph.cooldowns.duplicate(true)
		var hb_saved_atk: float = ph.attack
		var hb_saved_def: float = ph.defense
		var hb_saved_sel: int = ph.selected_obj_idx
		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = false
		ph.obj_hotkeys.clear()
		ph.obj_hotkeys[0] = 1
		ph.equipped[0] = 0
		ph.attack = float(ph.bonus_max_attack) * 0.5
		ph.defense = float(ph.bonus_max_defense) * 0.5
		ph.inventory[0] = {"obj_idx": 1, "count": 3}
		ph.obj_hotkeys[1] = 3
		ph.add_cooldown(1, 30)
		ph.obj_hotkeys[2] = 4  # out-of-stock ghost
		ph.temp_effects = [{"obj_idx": 0, "duration": 12, "max_duration": 20}]
		var hb_dessine := [0]
		var dessiner_hb := func() -> void:
			vhud._draw_hotbar_and_temp_effects(ThemeDB.fallback_font, ph)
			hb_dessine[0] += 1
		vhud.draw.connect(dessiner_hb)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_hb)
		_assert(hb_dessine[0] > 0, "Redesigned hotbar and temp effects strip render cleanly")

		# Slot 0 hover tooltip shows bound item name
		vhud._mouse_pos = VendettaHUD._hotbar_slot_rect(0).get_center()
		vhud._refresh_hover_state()
		_assert(vhud._hotbar_hover_idx == 0 and vhud._hud_tooltip.contains(str(GameDB.objects[0].get("name", ""))), "Hovering hotbar slot 0 shows bound item tooltip (%s)" % vhud._hud_tooltip)
		# Gap inside dock stays on interface (does not fall through to terrain)
		vhud._mouse_pos = Vector2(VendettaHUD._hotbar_slot_rect(0).end.x + 1.5, VendettaHUD.HOTBAR_ORIGIN.y + 10.0)
		vhud._refresh_hover_state()
		_assert(vhud._sur_interface and vhud._hotbar_hover_idx == -1, "Hotbar dock gap stays on interface without hovering terrain")
		# Bind carried item to slot 2 via LMB, clear via RMB
		ph.selected_obj_idx = 1
		var ev_hb := InputEventMouseButton.new()
		ev_hb.button_index = MOUSE_BUTTON_LEFT
		ev_hb.position = VendettaHUD._hotbar_slot_rect(1).get_center()
		ev_hb.pressed = true
		_assert(vhud._handle_hud_button_input(ev_hb, false, false, false), "Clicking hotbar slot 2 is handled by HUD")
		_assert(int(ph.obj_hotkeys.get(1, 0)) == 2, "LMB on hotbar slot 2 while carrying item binds it to slot 2")
		ph.selected_obj_idx = -1
		ev_hb.button_index = MOUSE_BUTTON_RIGHT
		_assert(vhud._handle_hud_button_input(ev_hb, false, false, false), "Right-clicking hotbar slot 2 is handled by HUD")
		_assert(int(ph.obj_hotkeys.get(1, -1)) == 0, "RMB on hotbar slot 2 clears the binding")
		# Temp effect hover tooltip
		vhud._mouse_pos = VendettaHUD._temp_effect_rect(0).get_center()
		vhud._refresh_hover_state()
		_assert(vhud._temp_fx_hover_idx == 0 and vhud._hud_tooltip.contains("(12s)"), "Hovering temp effect slot 0 shows item name and duration (%s)" % vhud._hud_tooltip)
		# Restore hotbar test state
		vhud.ij.boutons_infos = hb_saved_infos
		ph.obj_hotkeys = hb_saved_hk
		ph.temp_effects = hb_saved_tfx
		for eq_i in range(ph.equipped.size()):
			ph.equipped[eq_i] = hb_saved_eq[eq_i]
		ph.inventory[0] = hb_saved_inv0
		ph.cooldowns = hb_saved_cd
		ph.attack = hb_saved_atk
		ph.defense = hb_saved_def
		ph.selected_obj_idx = hb_saved_sel
		# the console of the messages, over the status bars
		vhud.messages.afficher = true
		for k_msg in range(30):
			vhud.messages.add_message("- message %d" % k_msg)
		vhud.messages._couper_nouveaux(ThemeDB.fallback_font)
		var r_console: Rect2 = vhud._console_rect()
		_assert(r_console.end.y <= vhud._vp_h() - 82.0 and r_console.position.y > 250.0 and r_console.position.x < 10.0, "The console sits over the status bars (%s)" % str(r_console))
		vhud._mouse_pos = r_console.position + Vector2(40.0, 40.0)
		if not vhud._is_point_in_any_window(vhud._mouse_pos):
			vhud._refresh_hover_state()
			var ev_mol := InputEventMouseButton.new()
			ev_mol.button_index = MOUSE_BUTTON_WHEEL_UP
			ev_mol.pressed = true
			ev_mol.position = vhud._mouse_pos
			vhud._gui_input(ev_mol)
			_assert(vhud._console_hovered and vhud._sur_interface and vhud.messages._recul == VendettaMessages.PAS_MOLETTE, "The wheel over it scrolls the messages, not the map (%d)" % vhud.messages._recul)
			ev_mol.button_index = MOUSE_BUTTON_LEFT
			_assert(vhud._handle_hud_button_input(ev_mol, false, false, false), "A click on it does not reach the ground")
		# a network game goes on under the menu (Escape pauses only in solo)
		Reseau.actif = true
		gw_inst.ouvrir_menu_pause()
		_assert(mp.visible and not gw_inst.sim.paused, "In a network game Escape opens the menu without pausing")
		gw_inst._fermer_menu_pause()
		mp.hide()
		Reseau.actif = false
		gw_inst.sim.paused = true   # the pause button (F10) was down
		gw_inst.ouvrir_menu_pause()
		mp.fermer()
		_assert(gw_inst.sim.paused, "Closing the menu keeps a pause made before it")
		gw_inst.sim.paused = false
		vhud.radial_open = false
		vhud.ij.fermer_toutes_les_fenetres()
		if vhud.ij.boutons_infos[7]:
			vhud.ij.actionner_boutons_infos(7)
		_assert(not gw_inst.sim.paused, "Pause released")
		# ThemeFactory focus outlines match each control's rounded corners with zero outer gap
		var th_fx: Theme = ThemeFactory.build_theme()
		for f_cls in ["Button", "OptionButton", "MenuButton", "LineEdit", "ItemList"]:
			var fsb: StyleBoxFlat = th_fx.get_stylebox("focus", f_cls) as StyleBoxFlat
			_assert(fsb != null and not fsb.draw_center and is_equal_approx(fsb.expand_margin_left, 0.0) and fsb.corner_radius_top_left == 4, "%s focus stylebox matches rounded radius 4 without expand margin" % f_cls)
		for t_cls in ["TabContainer", "TabBar"]:
			var tfsb: StyleBoxFlat = th_fx.get_stylebox("tab_focus", t_cls) as StyleBoxFlat
			_assert(tfsb != null and not tfsb.draw_center and is_equal_approx(tfsb.expand_margin_left, 0.0) and tfsb.corner_radius_top_left == 3, "%s tab_focus stylebox matches rounded radius 3 without expand margin" % t_cls)
		var cb_fsb: StyleBoxFlat = th_fx.get_stylebox("focus", "CheckBox") as StyleBoxFlat
		_assert(cb_fsb != null and not cb_fsb.draw_center and cb_fsb.corner_radius_top_left == 4, "CheckBox focus stylebox matches rounded radius 4")
		# TooltipPanel theme & in-game _tooltip_layout (single-line, multi-line, hostile, viewport flip)
		var tip_sb: StyleBoxFlat = th_fx.get_stylebox("panel", "TooltipPanel") as StyleBoxFlat
		_assert(tip_sb != null and tip_sb.corner_radius_top_left == 5 and tip_sb.bg_color.r < 0.2, "TooltipPanel stylebox uses dark-slate rounded design")
		_assert(th_fx.get_color("font_color", "TooltipLabel") == ThemeFactory.COL_TEXT, "TooltipLabel uses light theme text color")
		var tt_font: Font = ThemeDB.fallback_font
		var lay_single: Dictionary = vhud._tooltip_layout(tt_font, "Attaquer ses alliés (H) ", Vector2(120.0, 120.0))
		_assert(not lay_single.is_empty() and not bool(lay_single["multi"]) and not bool(lay_single["hostile"]) and lay_single["entries"].size() == 1 and str(lay_single["entries"][0]["text"]) == "Attaquer ses alliés (H)" and is_equal_approx((lay_single["rect"] as Rect2).size.y, 24.0), "Single-line tooltip layout trims trailing spaces and uses compact 24px height")
		var lay_multi: Dictionary = vhud._tooltip_layout(tt_font, "Épée#Attaque : +5#&Par attaque : 1 fer#", Vector2(120.0, 120.0))
		_assert(bool(lay_multi["multi"]) and not bool(lay_multi["hostile"]) and lay_multi["entries"].size() == 3 and bool(lay_multi["entries"][2]["red"]) and (lay_multi["rect"] as Rect2).size.y > 50.0, "Multi-line tooltip layout drops trailing blank lines and preserves red alert lines")
		var lay_hostile: Dictionary = vhud._tooltip_layout(tt_font, "&Soldat#&(Empoisonné)", Vector2(120.0, 120.0))
		_assert(bool(lay_hostile["multi"]) and bool(lay_hostile["hostile"]) and lay_hostile["entries"].size() == 2, "Hostile tooltip layout detects leading '&' alert state")
		var flip_origin := Vector2(vhud._vp_w() - 5.0, vhud._vp_h() - 5.0)
		var lay_flip: Dictionary = vhud._tooltip_layout(tt_font, "Attaquer ses alliés (H)", flip_origin)
		var r_flip: Rect2 = lay_flip["rect"]
		_assert(r_flip.position.x >= 4.0 and r_flip.position.y >= 4.0 and r_flip.end.x <= vhud._vp_w() - 4.0 and r_flip.end.y <= vhud._vp_h() - 4.0 and r_flip.end.x < flip_origin.x - 24.0 and r_flip.end.y < flip_origin.y - 20.0, "Tooltip flips left and above cursor near viewport edge")
		# Long lines go on below: no tooltip wider than its limit, taller than the smallest view
		var tt_p: VendettaCharacter = gw_inst.sim.get_player()
		var tt_mal: Array[String] = []
		var tt_textes: Dictionary = {}
		for bi in range(GameDB.buildings.size()):
			tt_textes[str(GameDB.buildings[bi]["name"])] = vhud.windows.format_build_tooltip(bi, tt_p)
		for oi in range(GameDB.objects.size()):
			tt_textes[str(GameDB.objects[oi]["name"])] = vhud.windows.format_object_tooltip(oi, tt_p, true)
			tt_textes["+" + str(GameDB.objects[oi]["name"])] = vhud.windows.info_bulle_fabriquer(oi, tt_p)
		for nom_tt: String in tt_textes:
			var lay_tt: Dictionary = vhud._tooltip_layout(tt_font, tt_textes[nom_tt], Vector2(120.0, 120.0))
			if not lay_tt.is_empty() and ((lay_tt["rect"] as Rect2).size.x > VendettaHUD.BULLE_MAX + 22.0 or (lay_tt["rect"] as Rect2).size.y > 664.0):
				tt_mal.append("%s %s" % [nom_tt, (lay_tt["rect"] as Rect2).size])
		_assert(tt_mal.is_empty(), "Every tooltip fits (%s)" % ", ".join(tt_mal))
		for b_tt: Dictionary in GameDB.buildings:   # the production card has room for four lines
			if int(b_tt.get("crafted_resource", -1)) >= 0:
				var n_tt: int = VendettaWindows._wrap_text(tt_font, str(b_tt.get("description", "")), 280.0, 10).size()
				_assert(n_tt <= 4, "%s: its description fits its window (%d lines)" % [b_tt["name"], n_tt])
		# Redesigned left Deplacement dock: Hotbar clearance, pull-tab hover, expanded tooltips/clicks, army sub-dock
		_assert(VendettaHUD._depl_dock_rect(0.0).end.x <= VendettaHUD.HOTBAR_DOCK_RECT.position.x, "Deplacement dock clears Hotbar horizontally when expanded")
		var dp_p: VendettaCharacter = gw_inst.sim.get_player()
		var dp_saved_slide: float = vhud._depl_slide
		var dp_saved_ai: bool = dp_p.is_ai
		var dp_saved_choose_ai: bool = dp_p.choose_ai
		var dp_saved_form: int = dp_p.formation
		var dp_saved_soldiers: int = dp_p.soldiers_count
		var dp_saved_army_sel: bool = vhud.ij.armee_selectionnee
		var dp_saved_auto: bool = InterfaceJoueur.masquer_auto_boutons_deplacement
		InterfaceJoueur.masquer_auto_boutons_deplacement = true
		dp_p.choose_ai = true
		vhud.ij.armee_selectionnee = false
		vhud._depl_slide = 1.0
		vhud._mouse_pos = VendettaHUD._depl_tab_rect(-54.0).get_center()
		vhud._refresh_hover_state()
		_assert(vhud._depl_dock_hovered, "Hovering tucked Deplacement pull-tab sets _depl_dock_hovered")
		vhud._depl_slide = 0.0
		vhud._mouse_pos = VendettaHUD._depl_btn_rect(2, 0.0).get_center()
		vhud._refresh_hover_state()
		_assert(vhud._depl_hover_idx == 2 and not vhud._hud_tooltip.is_empty(), "Hovering resource button 2 shows tooltip (%s)" % vhud._hud_tooltip)
		var ev_d14 := InputEventMouseButton.new()
		ev_d14.button_index = MOUSE_BUTTON_LEFT
		ev_d14.position = VendettaHUD._depl_btn_rect(14, 0.0).get_center()
		ev_d14.pressed = true
		var before_ai: bool = dp_p.is_ai
		_assert(vhud._handle_hud_button_input(ev_d14, false, false, false), "Clicking Auto AI button 14 consumed")
		gw_inst.sim.lire_commandes()
		_assert(dp_p.is_ai != before_ai, "Clicking button 14 toggled Auto AI")
		var ev_d17 := InputEventMouseButton.new()
		ev_d17.button_index = MOUSE_BUTTON_LEFT
		ev_d17.position = VendettaHUD._depl_btn_rect(17, 0.0).get_center()
		ev_d17.pressed = true
		var before_form: int = dp_p.formation
		_assert(vhud._handle_hud_button_input(ev_d17, false, false, false), "Clicking Formation button 17 consumed")
		gw_inst.sim.lire_commandes()
		_assert(dp_p.formation == (before_form + 1) % 5, "Clicking button 17 cycled formation (%d -> %d)" % [before_form, dp_p.formation])
		# The fish button (not in VB), only where there are fish
		var dp_peche: bool = VendettaHUD.depl_peche
		_assert(dp_peche == Peche.il_y_en_a(gw_inst.sim), "The fish button follows the loaded world")
		var dp_banc := ResourceNode.new()
		dp_banc.appearance = Peche.BANC
		gw_inst.sim.resources.append(dp_banc)
		vhud._lister_constructions()
		_assert(VendettaHUD.depl_peche and vhud._build_list.any(func(b: int) -> bool: return b >= 0 and Peche.est_pecherie(b)), "With fish: the button and the hut in the build menu")
		var dp_cases: Array = VendettaHUD._depl_boutons()
		var dp_chevauche: bool = false
		for ba: int in dp_cases:
			for bb: int in dp_cases:
				if ba < bb and VendettaHUD._depl_btn_rect(ba, 0.0).intersects(VendettaHUD._depl_btn_rect(bb, 0.0)):
					dp_chevauche = true
			if not VendettaHUD._depl_dock_rect(0.0).encloses(VendettaHUD._depl_btn_rect(ba, 0.0)):
				dp_chevauche = true
		_assert(not dp_chevauche, "The dock's buttons stay inside it and apart")
		var ev_poisson := InputEventMouseButton.new()
		ev_poisson.button_index = MOUSE_BUTTON_LEFT
		ev_poisson.position = VendettaHUD._depl_btn_rect(InterfaceJoueur.BOUTON_POISSON, 0.0).get_center()
		ev_poisson.pressed = true
		vhud._mouse_pos = ev_poisson.position
		vhud._refresh_hover_state()
		_assert(vhud._depl_hover_idx == InterfaceJoueur.BOUTON_POISSON and vhud._hud_tooltip.contains("(O)"), "Its tooltip (%s)" % vhud._hud_tooltip)
		_assert(vhud._handle_hud_button_input(ev_poisson, false, false, false), "Clicking the fish button is consumed")
		gw_inst.sim.lire_commandes()
		gw_inst.sim.resources.erase(dp_banc)
		vhud._lister_constructions()
		dp_p.soldiers_count = 3
		vhud.ij.armee_selectionnee = true
		for oi in range(5):
			vhud._mouse_pos = VendettaHUD._depl_army_btn_rect(oi, 0.0).get_center()
			vhud._refresh_hover_state()
			_assert(vhud._depl_hover_idx == 18 + oi and not vhud._hud_tooltip.is_empty(), "Hovering army order button %d sets hover and tooltip" % (18 + oi))
		dp_p.is_ai = dp_saved_ai
		dp_p.choose_ai = dp_saved_choose_ai
		dp_p.formation = dp_saved_form
		dp_p.soldiers_count = dp_saved_soldiers
		vhud.ij.armee_selectionnee = dp_saved_army_sel
		vhud._depl_slide = dp_saved_slide
		InterfaceJoueur.masquer_auto_boutons_deplacement = dp_saved_auto
		# Legacy top-right menu/pause arrow (info button 7) and Save/Quit dropdown are removed
		var hud_saved_obj: bool = vhud.ij.afficher_objectifs
		var hud_saved_infos: Array[bool] = vhud.ij.boutons_infos.duplicate()
		var hud_saved_paused: bool = gw_inst.sim.paused
		for bi in range(vhud.ij.boutons_infos.size()):
			vhud.ij.boutons_infos[bi] = false
		gw_inst.sim.paused = false
		vhud.ij.afficher_objectifs = false
		var slot7_pt := Vector2(vhud._info_dock_rect().position.x - 18.0, 12.0)
		vhud._mouse_pos = slot7_pt
		vhud._refresh_hover_state()
		var ev_slot7 := InputEventMouseButton.new()
		ev_slot7.button_index = MOUSE_BUTTON_LEFT
		ev_slot7.position = slot7_pt
		ev_slot7.pressed = true
		var slot7_hit: bool = vhud._handle_hud_button_input(ev_slot7, false, false, false)
		_assert(not vhud._visible_info_ids().has(7) and not slot7_hit and vhud._info_hover_idx == -1 and not vhud.ij.boutons_infos[7] and not gw_inst.sim.paused, "Legacy top-right menu arrow (button 7) is not rendered or clickable")
		# Even when paused via F10 (boutons_infos[7] = true), no Save/Quit dropdown handles clicks
		vhud.ij.boutons_infos[7] = true
		var dd_pt := Vector2(vhud._vp_w() - 346.0 + 16.0, 40.0)
		var ev_dd := InputEventMouseButton.new()
		ev_dd.button_index = MOUSE_BUTTON_LEFT
		ev_dd.position = dd_pt
		ev_dd.pressed = true
		_assert(not vhud._handle_hud_button_input(ev_dd, false, false, false), "Legacy menu dropdown does not intercept clicks while F10 pause is active")
		# Objectives button (index 8) shifts directly beside Map (6), and Map (6) beside Inventory (4)
		var hud_saved_fps: bool = InterfaceJoueur.afficher_fps
		var hud_saved_new_obj: bool = vhud.ij.nouveaux_objectifs
		var hud_saved_ropen: bool = vhud.radial_open
		var saved_rcat: int = vhud.radial_cat
		vhud.ij.boutons_infos[7] = false
		vhud.ij.afficher_objectifs = false
		var dock_no_obj: Rect2 = vhud._info_dock_rect()
		vhud.ij.afficher_objectifs = true
		var dock_with_obj: Rect2 = vhud._info_dock_rect()
		_assert(is_equal_approx(dock_with_obj.position.y, 1.0) and is_equal_approx(dock_with_obj.size.y, 38.0), "Info dock matches hotbar dock height and Y (%s)" % str(dock_with_obj))
		_assert(is_equal_approx(dock_with_obj.size.x, dock_no_obj.size.x + VendettaHUD.INFO_BTN_STRIDE), "Info dock widens by one slot when objectives are visible")
		InterfaceJoueur.afficher_fps = true
		_assert(vhud._info_dock_rect().end.x <= vhud._vp_w() - 88.0, "Info dock clears top-right FPS readout when afficher_fps is true")
		InterfaceJoueur.afficher_fps = false
		_assert(is_equal_approx(vhud._info_dock_rect().end.x, vhud._vp_w() - 10.0), "Info dock sits tucked near right edge when afficher_fps is false")
		InterfaceJoueur.afficher_fps = hud_saved_fps
		var pos4: Vector2 = vhud._info_btn_pos(4)
		var pos6: Vector2 = vhud._info_btn_pos(6)
		var pos8: Vector2 = vhud._info_btn_pos(8)
		var half_info: float = VendettaHUD.INFO_BTN_CELL * 0.5
		_assert(is_equal_approx(pos6.x, pos4.x - VendettaHUD.INFO_BTN_STRIDE) and is_equal_approx(pos6.y, pos4.y), "Map button (6) shifts cleanly into slot 5 next to Inventory (4)")
		_assert(is_equal_approx(pos8.x, pos6.x - VendettaHUD.INFO_BTN_STRIDE) and is_equal_approx(pos8.y, pos6.y), "Objectives button (8) shifts cleanly into slot 6 next to Map (6)")
		_assert(vhud.position_element("info_centre", 8, 0) == Vector2i(pos8 + Vector2(half_info, half_info)), "position_element info_centre matches shifted objectives button")
		vhud._mouse_pos = pos8 + Vector2(half_info, half_info)
		vhud._refresh_hover_state()
		_assert(vhud._info_hover_idx == 8, "Hovering shifted objectives button selects index 8")
		# Constructions button (index 9) sits beside Building (0) and replaces old left-side build bar
		var pos9: Vector2 = vhud._info_btn_pos(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS)
		var pos0: Vector2 = vhud._info_btn_pos(0)
		_assert(is_equal_approx(pos0.x, pos9.x - VendettaHUD.INFO_BTN_STRIDE) and is_equal_approx(pos0.y, pos9.y), "Building button (0) sits directly left of Constructions button (9)")
		vhud._mouse_pos = pos9 + Vector2(half_info, half_info)
		vhud._refresh_hover_state()
		_assert(vhud._info_hover_idx == InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS and vhud._hud_tooltip.contains("Constructions") and vhud._hud_tooltip.contains("(C)"), "Hovering Constructions button shows its tooltip with (C) (%s)" % vhud._hud_tooltip)
		_assert(GameDB.deplacement_tooltips.size() > 12 and GameDB.deplacement_tooltips[12].contains("(N)"), "Attack nearest castle tooltip updated to (N) (%s)" % (GameDB.deplacement_tooltips[12] if GameDB.deplacement_tooltips.size() > 12 else ""))
		var kc := InputEventKey.new()
		kc.physical_keycode = KEY_C
		kc.pressed = true
		var avant_c: bool = vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS]
		gw_inst._unhandled_input(kc)
		_assert(vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS] != avant_c, "Key C through hud_controller toggles Constructions window")
		gw_inst._unhandled_input(kc)
		_assert(vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS] == avant_c, "Key C again restores Constructions window state")
		# Old left-side sliding build bar coordinates do not intercept clicks
		var old_build_pt := Vector2(14.0, 246.0)
		var ev_old_b := InputEventMouseButton.new()
		ev_old_b.button_index = MOUSE_BUTTON_LEFT
		ev_old_b.position = old_build_pt
		ev_old_b.pressed = true
		vhud.ij.no_batiment = -1
		_assert(not vhud._handle_hud_button_input(ev_old_b, false, false, false) and vhud.ij.no_batiment == -1, "Removed left-side build bar no longer intercepts clicks")
		# Clicking Constructions icon opens window 8
		var ev_cbtn := InputEventMouseButton.new()
		ev_cbtn.button_index = MOUSE_BUTTON_LEFT
		ev_cbtn.position = pos9 + Vector2(half_info, half_info)
		ev_cbtn.pressed = true
		_assert(vhud._handle_hud_button_input(ev_cbtn, false, false, false) and vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS] and vhud.windows.is_window_visible(8), "Clicking Constructions icon opens window 8")
		# Render Constructions window across filters (including empty Ready state)
		var pc8: VendettaCharacter = gw_inst.sim.get_player()
		var c8_saved_gold: float = pc8.gold
		var c8_saved_res: PackedFloat64Array = pc8.resources.duplicate()
		var c8_saved_wp8: Vector2 = vhud.windows.win_pos[8]
		var c8_saved_alive: float = pc8.hp
		pc8.hp = maxf(10.0, pc8.hp)
		pc8.gold = 0.0
		for ri_c8 in range(pc8.resources.size()):
			pc8.resources[ri_c8] = 0.0
		vhud.windows.win_pos[8] = Vector2(200.0, 60.0)
		var wp8: Vector2 = vhud.windows.win_pos[8]
		var c8_dessine := [0]
		var dessiner_c8 := func() -> void:
			for fi_c8 in range(4):
				vhud.windows.constructions_filter = fi_c8
				vhud.windows.scroll_constructions = 0
				vhud.windows._draw_win_constructions(vhud, ThemeDB.fallback_font, Vector2.ZERO, pc8)
			vhud.windows.constructions_filter = 0
			c8_dessine[0] += 1
		vhud.draw.connect(dessiner_c8)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_c8)
		_assert(c8_dessine[0] > 0, "Window 8 renders all construction filters cleanly")
		# Hover row tooltip, filter pills, scrollbar & wheel scrolling
		vhud.windows.constructions_filter = 0
		vhud.windows.scroll_constructions = 0
		var r0_pt: Vector2 = wp8 + Vector2(80.0, VendettaWindows.CONSTR_LIST_Y + 14.0)
		var r0_tt: String = vhud.windows.update_hover(r0_pt, false, false)
		_assert(not r0_tt.is_empty(), "Hovering building row in window 8 shows rich tooltip")
		vhud.windows.handle_mouse_button(wp8 + VendettaWindows._constr_filter_rect(2).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows.constructions_filter == 2 and vhud.windows.scroll_constructions == 0, "Clicking Prod. filter pill updates constructions_filter")
		vhud.windows.handle_mouse_button(wp8 + VendettaWindows._constr_filter_rect(0).get_center(), MOUSE_BUTTON_LEFT, true, false, false)
		var max_c8_sc: int = maxi(0, vhud.windows._constructions_list(pc8).size() - VendettaWindows.CONSTR_ROWS)
		if max_c8_sc > 0:
			vhud.windows.handle_mouse_button(wp8 + VendettaWindows.CONSTR_SCROLL_DOWN_RECT.get_center(), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows.scroll_constructions == 1, "Constructions scrollbar down increments scroll_constructions")
			vhud.windows.handle_mouse_wheel(r0_pt, 1)
			_assert(vhud.windows.scroll_constructions == 0, "Mouse wheel up scrolls Constructions list back up")
			vhud.windows.handle_mouse_button(wp8 + VendettaWindows.CONSTR_SCROLL_TRACK_RECT.position + Vector2(6.0, 20.0), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.windows._dragging_scrollbar_win == 8, "LMB on Constructions scrollbar track starts drag")
			vhud.windows.handle_mouse_motion(wp8 + Vector2(298.0, VendettaWindows.CONSTR_SCROLL_TRACK_RECT.end.y))
			_assert(vhud.windows.scroll_constructions == max_c8_sc, "Dragging Constructions scrollbar thumb reaches end")
			vhud.windows.handle_mouse_button(wp8 + Vector2(298.0, VendettaWindows.CONSTR_SCROLL_TRACK_RECT.end.y), MOUSE_BUTTON_LEFT, false, false, false)
			vhud.windows.scroll_constructions = 0
		# Live drag (clamped at TOP_HUD_SAFE_Y) & RMB reset on window 8 header
		var c8_hdr: Vector2 = wp8 + Vector2(40.0, 18.0)
		vhud.windows.handle_mouse_button(c8_hdr, MOUSE_BUTTON_LEFT, true, false, false)
		_assert(vhud.windows._live_drag_win_idx == 8, "LMB on Constructions header starts live drag")
		vhud.windows.handle_mouse_motion(Vector2(c8_hdr.x + 20.0, 0.0))
		_assert(is_equal_approx(vhud.windows.win_pos[8].y, VendettaWindows.TOP_HUD_SAFE_Y), "Constructions window live drag clamps at TOP_HUD_SAFE_Y")
		vhud.windows.handle_mouse_button(Vector2(c8_hdr.x + 20.0, 0.0), MOUSE_BUTTON_LEFT, false, false, false)
		vhud.windows.handle_mouse_button(vhud.windows.win_pos[8] + Vector2(40.0, 18.0), MOUSE_BUTTON_RIGHT, true, false, false)
		var vp_c8: Vector2 = vhud.windows._vp_size()
		var exp_c8_reset := Vector2(clampf(VendettaWindows.DEFAULT_POS[8].x, 0.0, maxf(0.0, vp_c8.x - VendettaWindows.WIN_W)), clampf(VendettaWindows.DEFAULT_POS[8].y, VendettaWindows.TOP_HUD_SAFE_Y, maxf(VendettaWindows.TOP_HUD_SAFE_Y, vp_c8.y - VendettaWindows.WIN_H)))
		_assert(vhud.windows.win_pos[8].is_equal_approx(exp_c8_reset), "RMB on Constructions header resets position to DEFAULT_POS[8]")
		# Space closes window 8
		vhud.ij.fermer_toutes_les_fenetres()
		_assert(not vhud.windows.is_window_visible(8) and not vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS], "fermer_toutes_les_fenetres closes Constructions window")
		# Picking a buildable row enters placement mode and closes window 8 automatically
		vhud.ij.actionner_boutons_infos(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS)
		vhud.windows.win_pos[8] = wp8
		pc8.gold = 100000.0
		for ri_c8 in range(pc8.resources.size()):
			pc8.resources[ri_c8] = pc8.get_max_ressources(ri_c8)
		vhud.windows.constructions_filter = 1
		vhud.windows.scroll_constructions = 0
		var ready_list: Array[int] = vhud.windows._constructions_list(pc8)
		_assert(not ready_list.is_empty(), "Ready filter lists buildable buildings when player has full resources")
		if not ready_list.is_empty():
			var pick_bt: int = ready_list[0]
			vhud.ij.no_batiment = -1
			vhud.windows.handle_mouse_button(wp8 + Vector2(80.0, VendettaWindows.CONSTR_LIST_Y + 14.0), MOUSE_BUTTON_LEFT, true, false, false)
			_assert(vhud.ij.no_batiment == pick_bt and not vhud.windows.is_window_visible(8) and not vhud.ij.boutons_infos[InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS], "Clicking buildable row enters placement mode and closes Constructions window")
			vhud.ij.no_batiment = -1
		pc8.gold = c8_saved_gold
		pc8.resources = c8_saved_res
		pc8.hp = c8_saved_alive
		vhud.windows.win_pos[8] = c8_saved_wp8
		vhud.windows.constructions_filter = 0
		vhud.windows.scroll_constructions = 0
		vhud.windows._live_drag_win_idx = -1
		vhud.windows._dragging_scrollbar_win = -1
		# Hovering & clicking the 3px gap inside the info dock is absorbed without selecting a button
		var info_gap_pt := Vector2(pos6.x + VendettaHUD.INFO_BTN_CELL + 1.5, VendettaHUD.INFO_BTN_Y + half_info)
		vhud._mouse_pos = info_gap_pt
		vhud._refresh_hover_state()
		var ev_igap := InputEventMouseButton.new()
		ev_igap.button_index = MOUSE_BUTTON_LEFT
		ev_igap.position = info_gap_pt
		ev_igap.pressed = true
		_assert(vhud._info_hover_idx == -1 and vhud._sur_interface and vhud._handle_hud_button_input(ev_igap, false, false, false), "Info dock gap absorbs hover and LMB click without picking a button")
		# Render vector info dock (active, hovered, notify) and radial info menu cleanly
		var info_saved_active: bool = vhud.windows.info_btn_on[0]
		vhud.windows.info_btn_on[0] = true
		vhud._info_hover_idx = 2
		vhud.ij.nouveaux_objectifs = true
		vhud.radial_cat = 0
		vhud.radial_open = true
		var info_dessine := [0]
		var dessiner_info := func() -> void:
			vhud._draw_info_buttons()
			vhud._draw_radial_menu(gw_inst.sim.get_player())
			info_dessine[0] += 1
		vhud.draw.connect(dessiner_info)
		vhud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		vhud.draw.disconnect(dessiner_info)
		_assert(info_dessine[0] > 0, "Redesigned vector info dock and radial info menu render cleanly")
		vhud.windows.info_btn_on[0] = info_saved_active
		vhud.ij.nouveaux_objectifs = hud_saved_new_obj
		vhud.radial_open = hud_saved_ropen
		# Bestiary (index 5) cannot be opened via toggle, forced flag, or hotkey, and is omitted from radial menu
		vhud.windows.toggle_info_button(5)
		_assert(not vhud.ij.boutons_infos[5] and not vhud.ij.fenetres_visibles[5] and not vhud.windows.is_window_visible(5), "Bestiary button 5 toggle is disabled")
		vhud.ij.boutons_infos[5] = true
		_assert(not vhud.windows.is_window_visible(5), "Bestiary window 5 never renders even if boutons_infos[5] is true")
		vhud.ij.boutons_infos[5] = false
		if InterfaceJoueur.touches.has("ToucheFenetreBestiaire"):
			vhud.ij.presser_touche(int(InterfaceJoueur.touches["ToucheFenetreBestiaire"]), false, false, false, false, Rect2())
			_assert(not vhud.ij.boutons_infos[5] and not vhud.windows.is_window_visible(5), "Bestiary hotkey does not open window 5")
		vhud.radial_cat = 0
		_assert(VendettaHUD.RADIAL_INFO_IDS.size() == 6 and not VendettaHUD.RADIAL_INFO_IDS.has(5) and vhud._radial_positions().size() == 6, "Radial info menu has 6 buttons without bestiary (5)")
		vhud.radial_cat = saved_rcat
		vhud.ij.afficher_objectifs = hud_saved_obj
		vhud.ij.boutons_infos = hud_saved_infos
		gw_inst.sim.paused = hud_saved_paused
		gw_inst.sim._commandes.clear()
		var clic_pos := Vector2(vhud._vp_w() * 0.5, vhud._vp_h() * 0.5 + 40.0)
		vhud._mouse_pos = clic_pos
		vhud._refresh_hover_state()
		var mb_down := InputEventMouseButton.new()
		mb_down.button_index = MOUSE_BUTTON_LEFT
		mb_down.position = clic_pos
		mb_down.pressed = true
		vhud._gui_input(mb_down)
		var mb_up := mb_down.duplicate() as InputEventMouseButton
		mb_up.pressed = false
		vhud._gui_input(mb_up)
		_assert(not vhud._sur_interface, "Screen centre is terrain")
		_assert(not gw_inst.sim._commandes.is_empty(), "A terrain click queues a command (cursor %d)" % vhud._cur_cursor)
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

		# in the fog the default view is not wider than what one sees around
		var brouillard_avant = wr.sim.evenement.get("brouillard", 0)
		wr.sim.evenement["brouillard"] = 1
		var large_ecran: float = wr.get_viewport_rect().size.x
		_assert(large_ecran / wr.zoom_defaut() <= WorldRenderer.LARGEUR_VUE_BROUILLARD + 0.5, "Default view in the fog: %.0f px wide" % (large_ecran / wr.zoom_defaut()))
		_assert(WorldRenderer.largeur_brouillard(3000.0, 6000.0) == WorldRenderer.LARGEUR_VUE_BROUILLARD
			and WorldRenderer.largeur_brouillard(100.0, 6000.0) == WorldRenderer.LARGEUR_VUE_BORD, "Closer for who begins at the edge of the world")
		wr.sim.evenement["brouillard"] = 0
		# Default camera: HAUTEUR_VUE world pixels high; the wheel multiplies it
		var vue_h: float = wr.get_viewport_rect().size.y
		_assert(is_equal_approx(wr.zoom_defaut(), maxf(1.0, vue_h / WorldRenderer.HAUTEUR_VUE)), "Default zoom = view height / %d (got %.3f for %.0f)" % [WorldRenderer.HAUTEUR_VUE, wr.zoom_defaut(), vue_h])
		wr.definir_zoom_utilisateur(1.0, false)
		_assert(is_equal_approx(wr.get_view_world_rect().size.y, WorldRenderer.HAUTEUR_VUE) or vue_h < WorldRenderer.HAUTEUR_VUE, "The default view is %d world pixels high (got %.1f)" % [WorldRenderer.HAUTEUR_VUE, wr.get_view_world_rect().size.y])
		wr.sim.evenement["brouillard"] = brouillard_avant
		wr.appliquer_zoom()
		var z0: float = wr.zoom_level
		wr.zoomer(2, Vector2(vue_h * 0.5, vue_h * 0.5), false)
		_assert(is_equal_approx(wr.zoom_level, z0), "The wheel glides: the zoom has not jumped yet")
		wr._avancer_zoom(0.15)
		_assert(absf(wr.zoom_level / (z0 * 2.0) - 1.0) < 0.02, "The glide is all but done in 0.15 s (%.3f of %.3f)" % [wr.zoom_level, z0 * 2.0])
		wr.finir_glissement_zoom()
		_assert(is_equal_approx(wr.zoom_level, z0 * 2.0), "Two wheel notches double the zoom (%.3f -> %.3f)" % [z0, wr.zoom_level])
		_assert(is_equal_approx(vhud.ij.zoom, wr.zoom_utilisateur), "The keyboard zoom continues from the wheel's")
		wr.definir_zoom_utilisateur(1.0, false)
		wr.pan_camera_to(Vector2(gw_inst.sim.world.pixel_w * 0.5, gw_inst.sim.world.pixel_h * 0.5))
		var ancre := Vector2(300.0, 200.0)
		var sous_curseur: Vector2 = wr.screen_to_world(ancre)
		wr.zoomer(1, ancre, false)
		wr._avancer_zoom(0.03)
		_assert(wr.screen_to_world(ancre).distance_to(sous_curseur) < 0.5, "Mid-glide the point under the cursor stays put")
		wr.finir_glissement_zoom()
		_assert(wr.screen_to_world(ancre).distance_to(sous_curseur) < 0.5, "Zooming keeps the point under the cursor (%s -> %s)" % [str(sous_curseur), str(wr.screen_to_world(ancre))])
		wr.zoomer(-40, ancre, false)
		wr.finir_glissement_zoom()
		_assert(is_equal_approx(wr.zoom_utilisateur, WorldRenderer.ZOOM_MIN), "The wheel stops at ZOOM_MIN")
		wr.definir_zoom_utilisateur(1.0, false)
		var bouton_molette := InputEventMouseButton.new()
		bouton_molette.button_index = MOUSE_BUTTON_WHEEL_UP
		bouton_molette.pressed = true
		bouton_molette.position = Vector2(vhud._vp_w() * 0.5, vhud._vp_h() * 0.5 + 40.0)
		vhud._mouse_pos = bouton_molette.position
		vhud._refresh_hover_state()
		# the wheel saves the zoom in settings.cfg: put the player's file back
		var sauve_reglages: Dictionary = SaveManager.settings.duplicate(true)
		wr.zoom_utilisateur = 1.0
		vhud._gui_input(bouton_molette)
		_assert(wr.zoom_utilisateur > 1.0, "The wheel over the map zooms in (got %.3f)" % wr.zoom_utilisateur)
		_assert(wr._sauver_zoom_dans > 0.0, "The zoom is written to the settings later, not on each notch")
		wr._sauver_zoom_dans = -1.0
		SaveManager.settings = sauve_reglages
		SaveManager.save_settings()
		wr.definir_zoom_utilisateur(float(sauve_reglages.get("zoom_camera", 1.0)), false)

		await get_tree().process_frame
		gw_inst.queue_free()
		VendettaAudio.stop_music()
		await get_tree().create_timer(0.1).timeout


## People of the kingdom f that can be put anywhere, in good health
func _soldats_essai(sim: GameSimulation, f: int, n: int, v: Vector2) -> Array:
	var l: Array = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == f and not p.is_summon and p.joueur == 0).slice(0, n)
	for k in range(l.size()):
		l[k].is_ai = true
		l[k].in_own_house = false
		l[k].in_own_castle = false
		l[k].set_visible(true)
		l[k].x = v.x + k * 12.0
		l[k].y = v.y
		l[k].dir_x = int(l[k].x)
		l[k].dir_y = int(l[k].y)
		l[k].action = 0
		l[k].hp = l[k].get_max_vie()
	return l


func _test_tactique() -> void:
	print("[5a16] The computer's people fight with their heads...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	for f in sim.fiefs:
		if not f.repaire:
			Strategie.preparer(sim, f)
	_assert(Strategie.niveau(sim, sim.fiefs[0]) == 1, "Nations think, unless told otherwise")
	for p in sim.characters:   # nobody else about
		p.x = -9000.0 - p.id * 700.0
		p.y = -9000.0
	var centre: Vector2 = Repaires._centre(sim.castles[1]) + Vector2(260.0, 60.0)
	var bons: Array = _soldats_essai(sim, 1, 1, centre)
	var forts: Array = _soldats_essai(sim, 0, 5, centre + Vector2(60.0, 0.0))
	var seul: VendettaCharacter = bons[0]
	for q: VendettaCharacter in forts:
		q.attaquer_perso(seul.id)
	seul.attaquer_perso(forts[0].id)
	Tactique._observer(sim)
	_assert(Tactique.rapport(sim, seul, centre) < Tactique.PERDU and Tactique.rapport(sim, forts[0], centre) > 2.0, "One against five: they know who is stronger")
	Tactique.actualiser(sim)
	_assert(not Tactique.fuit(sim, seul), "Untouched, it stands")
	seul.hp = seul.get_max_vie() * 0.5
	Tactique.actualiser(sim)
	_assert(Tactique.fuit(sim, seul) and seul.action in [101, 202, 1], "Wounded and alone, it runs home (action %d)" % seul.action)
	_assert(Tactique.ia(sim, seul), "...and does not go back to work")
	_assert(not Tactique.ose(sim, seul, centre), "...nor picks another fight")
	sim.duree_partie += int(Tactique.DUREE_FUITE * sim.speed_hz) + 1
	seul.arreter()
	for q: VendettaCharacter in forts:
		q.arreter()
	Tactique.actualiser(sim)
	_assert(not Tactique.fuit(sim, seul), "It gets over it")
	# together on the wounded one
	var proies: Array = _soldats_essai(sim, 1, 2, centre)
	proies[1].x = proies[0].x
	proies[1].y = proies[0].y + 10.0
	for q: VendettaCharacter in forts:
		q.x = centre.x + 60.0
		q.y = centre.y
		q.hp = q.get_max_vie()
		q.attaquer_perso(proies[0].id)
	for q: VendettaCharacter in proies:
		q.max_hp = 400
		q.ajuster_bonus()
		q.hp = q.get_max_vie()
		q.attaquer_perso(forts[0].id)
	proies[1].hp = 20.0
	proies[1].defense = 0.0
	Tactique._observer(sim)
	Tactique._combattre(sim, forts[1])
	_assert(forts[1].target_char_id == proies[1].id, "They finish off the wounded first")
	# the neighbours help
	for p in sim.characters:
		p.action = 0
		p.x = -9000.0 - p.id * 700.0
	var gens: Array = _soldats_essai(sim, 0, 6, Repaires._centre(sim.castles[0]) + Vector2(300.0, 0.0))
	var intrus: VendettaCharacter = _soldats_essai(sim, 1, 1, Vector2(gens[0].x + 40.0, gens[0].y))[0]
	intrus.attaquer_perso(gens[0].id)
	Tactique.actualiser(sim)
	var aides: Array = gens.filter(func(p: VendettaCharacter) -> bool: return p.action == 300 and p.target_char_id == intrus.id)
	_assert(aides.size() >= 1 and Raids.force(aides) >= Raids.force([intrus]), "Somebody attacked: the neighbours come (%d)" % aides.size())
	for p: VendettaCharacter in gens:
		p.arreter()
		p.action = 0
	sim.fiefs[0].cerveau["niv"] = 0
	Tactique.actualiser(sim)
	_assert(gens.all(func(p: VendettaCharacter) -> bool: return p.action == 0), "With the classic AI nothing changes")
	_fin_monde_essai(essai[1])


func _test_eclaireurs() -> void:
	print("[5a18] Nations attack only what they know of...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	var a: Fief = sim.fiefs[0]
	var b: Fief = sim.fiefs[1]
	Strategie.preparer(sim, a)
	Strategie.preparer(sim, b)
	for f in sim.fiefs:
		if f.repaire:
			f.team_id = a.team_id   # out of this
	for p in sim.characters:
		p.is_ai = true
		if f_repaire(sim, p):
			p.team_id = a.team_id
	var guetteur: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 1 and p.joueur == 0)[0]
	var cible: VendettaCharacter = sim.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == 0 and p.joueur == 0)[0]
	for p in sim.characters:   # everybody at home, but these two
		p.arreter()
		p.set_visible(p == guetteur or p == cible)
	var loin: Vector2 = Repaires._centre(sim.castles[0])
	sim.castles[1].x = int(loin.x) + (1500 if loin.x < sim.world.pixel_w * 0.5 else -1500)
	guetteur.x = sim.castles[1].x + 40.0
	guetteur.y = sim.castles[1].y + 140.0
	cible.x = loin.x
	cible.y = loin.y + 100.0
	sim.heures = 12
	_assert(sim.ai.trouver_ennemi(guetteur.id) >= 0 and sim.ai.trouver_chateau_ennemi(guetteur.id) == 0 and Eclaireurs.renseigne(sim, b, a), "Without the fog, as before")
	sim.evenement["brouillard"] = 1
	sim.brouillards.clear()
	_assert(sim.ai.trouver_ennemi(guetteur.id) == -1 and sim.ai.trouver_chateau_ennemi(guetteur.id) == -1 and sim.ai.trouver_maison_ennemi(guetteur.id) == -1, "In the fog, it finds nobody it has not seen")
	_assert(Brouillard.pour(sim, 1) != null and sim.fiefs.all(func(f: Fief) -> bool: return not f.repaire or Brouillard.pour(sim, f.id) == null), "Monsters are not bound by it")
	_assert(not Eclaireurs.renseigne(sim, b, a) and Strategie.choisir_cible(sim, b).is_empty(), "No war on a village nobody has found")
	# somebody goes and looks
	guetteur.x = loin.x + 120.0
	guetteur.y = loin.y + 120.0
	Brouillard.de(sim, 1).regarder(sim)
	Eclaireurs._observer(sim, b)
	_assert(sim.ai.trouver_ennemi(guetteur.id) == cible.id and sim.ai.trouver_chateau_ennemi(guetteur.id) == 0, "What it sees, it may attack")
	_assert(Eclaireurs.renseigne(sim, b, a) and float(Eclaireurs.rapport(b, a)[0]) > 0.0, "It comes back with a report")
	var copie := Fief.new()
	copie.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	_assert(JSON.stringify(copie.cerveau) == JSON.stringify(b.cerveau), "Saved with the fief")
	# the target slips away
	guetteur.attaquer_perso(cible.id)
	Eclaireurs._perdre_de_vue(sim)
	_assert(guetteur.action == 300, "It chases whom it sees")
	guetteur.x = sim.castles[1].x + 40.0
	guetteur.y = sim.castles[1].y + 140.0
	Brouillard.de(sim, 1).regarder(sim)
	Eclaireurs._perdre_de_vue(sim)
	_assert(guetteur.action == 1 and Vector2(guetteur.dir_x, guetteur.dir_y).distance_to(Vector2(cible.x, cible.y)) < 3.0, "Out of sight: it goes where the other was last seen (action %d)" % guetteur.action)
	_assert(sim.ai.trouver_chateau_ennemi(guetteur.id) == 0, "A castle seen once is remembered")
	sim.duree_partie += Strategie._ticks(sim, Eclaireurs.PERIME + 1.0)
	_assert(not Eclaireurs.renseigne(sim, b, a), "An old report is worth no war")
	# the scouts, and the merchants
	for f in sim.fiefs:
		if f.repaire:
			f.team_id = b.team_id   # a lair near B would show it to A
	Brouillard.de(sim, 0).regarder(sim)
	_assert(not Eclaireurs.connait_village(sim, a, b), "A does not know B")
	for p in sim.characters:
		p.hp = p.get_max_vie()
	Eclaireurs._envoyer(sim, a)
	_assert(int(a.cerveau["ecl"]) >= 0 or Strategie.empereur_humain(sim, a), "A sends a scout")
	if int(a.cerveau["ecl"]) >= 0:
		var e: VendettaCharacter = sim.characters[a.cerveau["ecl"]]
		Eclaireurs._mener(sim, a)
		_assert(e.fief_id == 0 and e.joueur == 0 and e.action == 1 and Eclaireurs.ia_membre(sim, e) and not Raids._peut_partir(e), "...who walks, and does nothing else")
		e.hp = 0.0
		Eclaireurs._mener(sim, a)
		_assert(int(a.cerveau["ecl"]) == -1 and int(a.cerveau["ecd"]) > sim.duree_partie, "...and may die")
	Eclaireurs.au_marche(sim, a, loin)
	Brouillard.de(sim, 0).regarder(sim)
	_assert(Eclaireurs.connait_village(sim, a, b) and not Eclaireurs.renseigne(sim, a, b), "At the market one hears where B is, not how strong")
	_fin_monde_essai(essai[1])


func f_repaire(sim: GameSimulation, p: VendettaCharacter) -> bool:
	return p.fief_id >= 0 and sim.fiefs[p.fief_id].repaire


func _test_strategie() -> void:
	print("[5a17] What the nations want...")
	var essai: Array = _monde_essai()
	var sim: GameSimulation = essai[0]
	var a: Fief = sim.fiefs[0]
	var b: Fief = sim.fiefs[1]
	Strategie.preparer(sim, a)
	Strategie.preparer(sim, b)
	_assert(Strategie.CARACTERES.has(a.cerveau["car"]) and int(a.cerveau["cd"]) >= Strategie._ticks(sim, Strategie.DEBUT_GUERRE), "A character, and peace at first")
	# grudges and truces
	Strategie.en_vouloir(sim, a, 1, 2.0)
	_assert(is_equal_approx(Strategie.rancune(a, 1), 2.0) and Strategie.rancune(b, 0) == 0.0, "It remembers who wronged it")
	Strategie.conclure(sim, a, b)
	_assert(Strategie.treve(sim, 0, 1) and Strategie.treve(sim, 1, 0) and Strategie.rancune(a, 1) < 2.0, "A truce, on both sides")
	var pa: VendettaCharacter = _soldats_essai(sim, 0, 1, Repaires._centre(sim.castles[1]))[0]
	_assert(Repaires.ignore(sim, pa, 1), "Nobody looks for a fight during a truce")
	_assert(Strategie.choisir_cible(sim, a).is_empty(), "...and no war either")
	var copie := Fief.new()
	copie.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	_assert(JSON.stringify(copie.cerveau) == JSON.stringify(a.cerveau) and copie.cerveau["tr"]["1"] is int, "Saved with the fief")
	copie.from_dict({"id": 0})
	_assert(copie.cerveau.is_empty() and Strategie.niveau(sim, copie) == 1, "An older save loads")
	var heros: VendettaCharacter = sim.characters[sim.nopersos[0]]
	heros.is_ai = false
	heros.action = 301
	Strategie._griefs(sim, b, [heros])
	_assert(not Strategie.treve(sim, 0, 1) and Strategie.rancune(b, 0) >= 2.0, "A player who attacks breaks it")
	heros.action = 0
	# an expedition
	for p in sim.characters:
		if p.fief_id == 0 and p != heros:
			p.is_ai = true
			p.alive = true
			p.hp = p.get_max_vie()
			p.action = 0
	_assert(Strategie.partir(sim, a, b, Strategie.PILLER) or a.cerveau["mem"].is_empty(), "Too few people for a small part of them")
	Strategie._finir(sim, a)
	_assert(Strategie.partir(sim, a, b, Strategie.CONQUERIR), "An expedition leaves")
	var c: Dictionary = a.cerveau
	_assert(c["mem"].size() >= Strategie.MEMBRES_MIN and not c["mem"].has(heros.id) and Strategie.en_guerre(a), "...without the player (%d people)" % c["mem"].size())
	var soldat: VendettaCharacter = sim.characters[c["mem"][0]]
	_assert(Strategie.ia_membre(sim, soldat) and Raids._peut_partir(soldat) and Caravanes._volontaires(sim, a, 1.0, 1, 99, Vector2.ZERO).all(func(i: int) -> bool: return not c["mem"].has(i)), "They serve nobody else meanwhile")
	Strategie.mener(sim)
	_assert(soldat.action == 1, "They walk to the meeting point")
	for etape in range(80):
		for i: int in c["mem"]:
			var v: Vector2 = Strategie._point(c)
			sim.characters[i].x = v.x
			sim.characters[i].y = v.y
		Strategie._suivre(sim, a)
		if int(c["ph"]) == 2:
			break
	_assert(int(c["ph"]) == 2, "Together all along the road, up to the assault")
	Strategie.mener(sim)
	_assert(c["mem"].any(func(i: int) -> bool: return sim.characters[i].is_in_combat()), "They attack")
	b.gold = 100.0
	a.gold = 0.0
	sim.castles[1].set_vie(0.0)
	Strategie._suivre(sim, a)
	_assert(is_equal_approx(a.gold, 50.0) and is_equal_approx(b.gold, 50.0) and int(c["ph"]) == 3, "The castle falls: half of its gold changes hands, none is made")
	Strategie._finir(sim, a)
	_assert(not Strategie.en_guerre(a) and not Strategie.membre(sim, soldat), "Then everybody goes back to work")
	sim.castles[1].set_vie(500.0)
	# a human emperor
	a.emperor_id = heros.id
	heros.in_own_castle = true
	c["prop"] = 1
	c["pg"] = Strategie.CONQUERIR
	c["dem"] = 1
	_assert(FenetreNation.possible(sim, heros) and FenetreNation.question(sim, heros), "The castle asks the emperor")
	sim.cmd_perso_conseil(heros.id, true)
	sim.lire_commandes()
	_assert(Strategie.treve(sim, 0, 1) and int(c["dem"]) < 0, "They accept the truce")
	sim.cmd_perso_conseil(heros.id, false)
	sim.lire_commandes()
	_assert(int(c["prop"]) < 0 and not Strategie.en_guerre(a), "...and refuse the war")
	_assert(not Strategie.repondre(sim, soldat, true), "Nobody else answers for them")
	for cle in Strategie.TEXTES:
		_assert(EvenementsMonde.textes({"cle": cle, "nom": "Zork"})[1].contains("Zork"), "The announcement %s names the nation" % cle)
	# trades
	a.emperor_id = -1
	for r in range(GameDB.resources.size()):
		a.set_ressource(r, 0.0)
	c["cdm"] = 0
	Strategie._lire_metiers()
	var gens: Array = Strategie._des_villageois(sim, a)
	for p: VendettaCharacter in gens:
		p.ai_file = "Bucheron.ia"
	Strategie._repartir_metiers(sim, a)
	var nouveaux: Array = gens.filter(func(p: VendettaCharacter) -> bool: return p.ai_file != "Bucheron.ia")
	_assert(nouveaux.size() == 1 and nouveaux[0].ai_file in Strategie.NOURRICIERS and nouveaux[0].ai_number >= 0, "Nothing to eat: one villager changes trade")
	Strategie._repartir_metiers(sim, a)
	_assert(gens.filter(func(p: VendettaCharacter) -> bool: return p.ai_file != "Bucheron.ia").size() == 1, "...one at a time")
	_assert(not gens.has(heros), "Never the player's hero")
	_fin_monde_essai(essai[1])


func wr_comp_test(gw: Node) -> AppearanceComposer:
	return gw.renderer.composer


## The ready-made heroes: every sheet is named, every name has its sheet, and what
## they hold exists; a new hero is a personalised one, whatever the race
func _test_tenues() -> void:
	var comp := AppearanceComposer.new()
	var vus: Dictionary = {}
	var fautes: Array[String] = []
	for r: Dictionary in GameDB.races:
		if not bool(r.get("playable", false)):
			continue
		for k: String in ["appearance_path_m", "appearance_path_f"]:
			var dossier: String = "Persos/" + str(r[k]).replace("\\", "/")
			for f in GameDB.list_appearance_files(dossier):
				vus[dossier.get_file().to_lower() + "/" + f.to_lower()] = true
				if Tenues.nom(dossier, f) == f.get_basename() and not Tenues.PERSONNAGES.has(dossier.get_file().to_lower() + "/" + f.to_lower()):
					fautes.append(f)
				for a: String in Tenues.armes(dossier, f):
					if comp.get_tex(a) == null:
						fautes.append(a)
	_assert(fautes.is_empty() and vus.size() == Tenues.PERSONNAGES.size() and vus.size() >= 140, "Every ready-made hero has a name, a sheet and a weapon (%d, %s)" % [vus.size(), fautes])
	var h := VendettaCharacter.new()
	h.init_from_race(0, 0, false, 0, 1)
	h.race_sprite_file = "Paladin.png"
	var tenus: Array = comp._feuille_fixe(h, VB.race(0))[2]
	_assert(tenus[0] != null and tenus[1] == null and tenus[2] != null, "The paladin has a sword and a shield")
	h.female = true
	h.race_sprite_file = "Danseuse des lames.png"
	tenus = comp._feuille_fixe(h, VB.race(0))[2]
	_assert(tenus[0] != null and tenus[1] != null and tenus[2] == null, "The blade dancer has two blades")
