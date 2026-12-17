class_name GameSetupPanel
extends PanelContainer
## Faithful 1-for-1 recreation of Vendetta's FrmParam unified setup window:
## Left: Multi-hero checklist, animated hero preview, stats, Create/Appearance/Delete/Select All.
## Right: Exact 5 tabs in original order (Campaign, Custom World, Battlefield, Scenarios, Load Save).
## Bottom: <- Retour & Jouer buttons.

signal launch_requested()
signal closed()
signal open_char_creator_requested(selected_name: String)
signal open_races_requested()
signal open_options_requested()
signal open_help_requested()

var _tabs: TabContainer
var _composer: AppearanceComposer = AppearanceComposer.new()

# Left: Multi-Hero FrmParam Panel
var _hero_checks_box: VBoxContainer
var _hero_checkboxes: Array[CheckBox] = []
var _active_hero_name: String = ""
var _hero_portrait: TextureRect
var _hero_preview_ctrl: Control
var _hero_stats_lbl: Label
var _hero_preview_step: int = 0
var _hero_anim_accum: float = 0.0

# Custom world controls
var _map_mode_opt: OptionButton
var _premade_list: OptionButton
var _map_preview_rect: TextureRect
var _map_desc_lbl: Label
var _size_opt: OptionButton
var _relief_opt: OptionButton
var _res_density_opt: OptionButton
var _start_age_opt: OptionButton
var _start_res_opt: OptionButton
var _age_speed_opt: OptionButton
var _resurrect_opt: OptionButton
var _day_night_chk: CheckBox
var _fief_rows_box: VBoxContainer

# Battlefield controls
var _bf_p1_opt: OptionButton
var _bf_p1_cnt: SpinBox
var _bf_p2_opt: OptionButton
var _bf_p2_cnt: SpinBox
var _bf_equip_opt: OptionButton

# Campaign controls
var _camp_list: ItemList
var _camp_missions_list: ItemList
var _camp_desc: RichTextLabel

# Scenario & Save controls
var _scen_list: ItemList
var _scen_desc: RichTextLabel
var _saves_list: ItemList


func _ready() -> void:
	custom_minimum_size = Vector2(640, 480)
	_build_ui()
	refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return
	_hero_anim_accum += delta
	if _hero_anim_accum >= 0.24:
		_hero_anim_accum = 0.0
		_hero_preview_step = (_hero_preview_step + 1) % 4
		if _hero_preview_ctrl != null:
			_hero_preview_ctrl.queue_redraw()


func open_tab(tab_idx: int) -> void:
	refresh_all()
	_tabs.current_tab = clampi(tab_idx, 0, _tabs.get_tab_count() - 1)
	show()


func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	var main_h := HBoxContainer.new()
	main_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_h.add_theme_constant_override("separation", 10)
	root_v.add_child(main_h)

	# LEFT PANEL: Hero List + Preview + Stats (FrmParam FrameChargerPersonnage)
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(330, 0)
	main_h.add_child(left_card)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_card.add_child(lv)

	var l_hdr := Label.new()
	l_hdr.text = GameDB.tr_ui("TitrePersonnages", "Sélectionnez un ou plusieurs personnages")
	l_hdr.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	lv.add_child(l_hdr)

	var char_scroll := ScrollContainer.new()
	char_scroll.custom_minimum_size = Vector2(0, 175)
	char_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(char_scroll)
	_hero_checks_box = VBoxContainer.new()
	_hero_checks_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_scroll.add_child(_hero_checks_box)

	var h_btns := HBoxContainer.new()
	h_btns.add_theme_constant_override("separation", 4)
	lv.add_child(h_btns)
	var fr: bool = GameDB.lang_idx == 0

	var b_sel_all := Button.new()
	b_sel_all.text = "Tout" if fr else "All"
	b_sel_all.pressed.connect(_on_select_all_heroes)
	h_btns.add_child(b_sel_all)

	var b_create := Button.new()
	b_create.text = "Créer" if fr else "Create"
	b_create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_create.pressed.connect(func() -> void: open_char_creator_requested.emit(""))
	h_btns.add_child(b_create)

	var b_app := Button.new()
	b_app.text = "Apparence" if fr else "Customize"
	b_app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_app.pressed.connect(func() -> void: open_char_creator_requested.emit(_active_hero_name))
	h_btns.add_child(b_app)

	var b_del := Button.new()
	b_del.text = "Suppr." if fr else "Del"
	b_del.pressed.connect(_on_delete_active_hero)
	h_btns.add_child(b_del)

	lv.add_child(HSeparator.new())

	# Active hero visual preview & stats
	var prev_h := HBoxContainer.new()
	prev_h.add_theme_constant_override("separation", 10)
	lv.add_child(prev_h)
	_hero_portrait = TextureRect.new()
	_hero_portrait.custom_minimum_size = Vector2(72, 72)
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_h.add_child(_hero_portrait)
	_hero_preview_ctrl = Control.new()
	_hero_preview_ctrl.custom_minimum_size = Vector2(64, 72)
	_hero_preview_ctrl.draw.connect(_draw_hero_preview)
	prev_h.add_child(_hero_preview_ctrl)

	_hero_stats_lbl = Label.new()
	_hero_stats_lbl.custom_minimum_size = Vector2(0, 150)
	_hero_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_hero_stats_lbl)

	# RIGHT PANEL: Exact 5 FrmParam World Tabs
	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_h.add_child(_tabs)

	_build_campaign_tab()     # 0: Campagne
	_build_custom_tab()       # 1: Monde personnalisé
	_build_battlefield_tab()  # 2: Champ de bataille
	_build_scenario_tab()     # 3: Charger scénario
	_build_save_tab()         # 4: Charger partie

	# BOTTOM ROW: <- Retour | Jouer
	var foot_h := HBoxContainer.new()
	root_v.add_child(foot_h)
	var btn_back := Button.new()
	btn_back.custom_minimum_size = Vector2(140, 36)
	btn_back.text = "<- " + ("Retour" if fr else "Back")
	btn_back.pressed.connect(func() -> void:
		hide()
		closed.emit()
	)
	foot_h.add_child(btn_back)

	for ub_spec in [
		["Races", func() -> void: open_races_requested.emit()],
		["Options", func() -> void: open_options_requested.emit()],
		["Aide" if fr else "Help", func() -> void: open_help_requested.emit()],
	]:
		var ub := Button.new()
		ub.custom_minimum_size = Vector2(84, 36)
		ub.text = str(ub_spec[0])
		var ucb: Callable = ub_spec[1]
		ub.pressed.connect(ucb)
		foot_h.add_child(ub)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_h.add_child(spacer)

	var btn_launch := Button.new()
	btn_launch.custom_minimum_size = Vector2(180, 36)
	btn_launch.text = "Jouer ->" if fr else "Play ->"
	btn_launch.pressed.connect(_on_launch_pressed)
	foot_h.add_child(btn_launch)


func _build_custom_tab() -> void:
	var h := HBoxContainer.new()
	h.name = GameDB.tr_ui("BandePersonnaliser", "Monde personnalisé")
	h.add_theme_constant_override("separation", 10)
	_tabs.add_child(h)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(310, 0)
	left.add_theme_constant_override("separation", 5)
	h.add_child(left)

	_map_mode_opt = OptionButton.new()
	_map_mode_opt.add_item("Générer carte procédurale" if GameDB.lang_idx == 0 else "Procedural World", 0)
	_map_mode_opt.add_item("Carte précréée (Cartes/)" if GameDB.lang_idx == 0 else "Pre-made Map (Cartes/)", 1)
	_map_mode_opt.item_selected.connect(func(_i: int) -> void: _update_map_mode_vis())
	left.add_child(_map_mode_opt)

	_premade_list = OptionButton.new()
	_premade_list.item_selected.connect(func(_i: int) -> void: _update_premade_preview())
	left.add_child(_premade_list)

	var prev_h := HBoxContainer.new()
	left.add_child(prev_h)
	_map_preview_rect = TextureRect.new()
	_map_preview_rect.custom_minimum_size = Vector2(100, 100)
	_map_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_h.add_child(_map_preview_rect)
	_map_desc_lbl = Label.new()
	_map_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_h.add_child(_map_desc_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	left.add_child(grid)

	_size_opt = _add_grid_opt(grid, "Taille:" if GameDB.lang_idx == 0 else "Size:")
	_size_opt.item_selected.connect(_on_size_selected)

	_relief_opt = _add_grid_opt(grid, "Relief:")
	_res_density_opt = _add_grid_opt(grid, "Ressources:" if GameDB.lang_idx == 0 else "Resources:")

	_start_age_opt = _add_grid_opt(grid, "Époque départ:" if GameDB.lang_idx == 0 else "Starting Age:")
	_start_res_opt = _add_grid_opt(grid, "Ressources départ:" if GameDB.lang_idx == 0 else "Start Resources:")
	_age_speed_opt = _add_grid_opt(grid, "Vitesse époques:" if GameDB.lang_idx == 0 else "Age Speed:")
	_resurrect_opt = _add_grid_opt(grid, "Résurrections:" if GameDB.lang_idx == 0 else "Resurrections:")
	for rv in [["Illimité", -1], ["0", 0], ["1", 1], ["3", 3], ["5", 5], ["10", 10]]:
		_resurrect_opt.add_item(str(rv[0]), int(rv[1]))

	_day_night_chk = CheckBox.new()
	_day_night_chk.text = "Cycle Jour / Nuit" if GameDB.lang_idx == 0 else "Day / Night Cycle"
	left.add_child(_day_night_chk)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	h.add_child(right)

	var fief_hdr := HBoxContainer.new()
	right.add_child(fief_hdr)
	var fl := Label.new()
	fl.text = "Fiefs / Peuples :" if GameDB.lang_idx == 0 else "Fiefs / Peoples:"
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fief_hdr.add_child(fl)
	var add_f_btn := Button.new()
	add_f_btn.text = "+ Fief"
	add_f_btn.pressed.connect(_on_add_fief)
	fief_hdr.add_child(add_f_btn)
	var bal_btn := Button.new()
	bal_btn.text = "Équilibrer" if GameDB.lang_idx == 0 else "Balance"
	bal_btn.pressed.connect(_on_balance_fiefs)
	fief_hdr.add_child(bal_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	_fief_rows_box = VBoxContainer.new()
	_fief_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_fief_rows_box)


func _build_battlefield_tab() -> void:
	var v := VBoxContainer.new()
	v.name = GameDB.tr_ui("BandeBataille", "Champ de bataille")
	v.add_theme_constant_override("separation", 10)
	_tabs.add_child(v)

	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	_bf_p1_opt = _add_grid_opt(g, "Armée 1 (Alliée) Peuple:")
	var l1 := Label.new(); l1.text = "Nombre de soldats Armée 1:"; g.add_child(l1)
	_bf_p1_cnt = SpinBox.new(); _bf_p1_cnt.min_value = 2; _bf_p1_cnt.max_value = 60; _bf_p1_cnt.value = 12; g.add_child(_bf_p1_cnt)

	_bf_p2_opt = _add_grid_opt(g, "Armée 2 (Adverse) Peuple:")
	var l2 := Label.new(); l2.text = "Nombre de soldats Armée 2:"; g.add_child(l2)
	_bf_p2_cnt = SpinBox.new(); _bf_p2_cnt.min_value = 2; _bf_p2_cnt.max_value = 60; _bf_p2_cnt.value = 12; g.add_child(_bf_p2_cnt)

	_bf_equip_opt = _add_grid_opt(g, "Équipement:")
	for eq in ["Sans équipement", "Équipement léger", "Équipement de guerre"]:
		_bf_equip_opt.add_item(eq)
	_bf_equip_opt.select(2)


func _build_campaign_tab() -> void:
	var h := HBoxContainer.new()
	h.name = GameDB.tr_ui("BandeCampagne", "Campagne")
	h.add_theme_constant_override("separation", 10)
	_tabs.add_child(h)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(180, 0)
	h.add_child(left)
	_camp_list = ItemList.new()
	_camp_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_camp_list.item_selected.connect(_on_campaign_selected)
	left.add_child(_camp_list)

	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(200, 0)
	h.add_child(mid)
	_camp_missions_list = ItemList.new()
	_camp_missions_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_camp_missions_list.item_selected.connect(_on_mission_selected)
	mid.add_child(_camp_missions_list)

	_camp_desc = RichTextLabel.new()
	_camp_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_camp_desc)


func _build_scenario_tab() -> void:
	var h := HBoxContainer.new()
	h.name = GameDB.tr_ui("BandeScenario", "Charger scénario")
	h.add_theme_constant_override("separation", 10)
	_tabs.add_child(h)

	_scen_list = ItemList.new()
	_scen_list.custom_minimum_size = Vector2(260, 0)
	_scen_list.item_selected.connect(_on_scenario_selected)
	h.add_child(_scen_list)

	_scen_desc = RichTextLabel.new()
	_scen_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_scen_desc)


func _build_save_tab() -> void:
	var v := VBoxContainer.new()
	v.name = GameDB.tr_ui("BandeSauvegarde", "Charger partie")
	_tabs.add_child(v)
	_saves_list = ItemList.new()
	_saves_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_saves_list)
	var del_b := Button.new()
	del_b.text = "Supprimer sauvegarde" if GameDB.lang_idx == 0 else "Delete Save"
	del_b.pressed.connect(func() -> void:
		var sel: PackedInt32Array = _saves_list.get_selected_items()
		if not sel.is_empty():
			SaveManager.delete_world(str(_saves_list.get_item_metadata(sel[0])))
			refresh_all()
	)
	v.add_child(del_b)


func _add_grid_opt(grid: GridContainer, label_txt: String) -> OptionButton:
	var l := Label.new()
	l.text = label_txt
	grid.add_child(l)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(opt)
	return opt


func refresh_all() -> void:
	_refresh_hero_list()

	_premade_list.clear()
	for m in GameDB.premade_maps:
		_premade_list.add_item(m)

	_size_opt.clear()
	for si in range(GameDB.world_sizes.size()):
		var sz: Dictionary = GameDB.world_sizes[si]
		_size_opt.add_item("%s (%dx%d)" % [str(sz.get("name", "")), int(sz.get("width", 256)), int(sz.get("height", 256))], si)
	if _size_opt.item_count > 0:
		_size_opt.select(clampi(GameDB.default_size_idx, 0, _size_opt.item_count - 1))

	_relief_opt.clear()
	for wp in GameDB.world_presets:
		_relief_opt.add_item(str(wp.get("name", "")))
	if _relief_opt.item_count > 0:
		_relief_opt.select(clampi(GameDB.default_terrain_idx, 0, _relief_opt.item_count - 1))

	_res_density_opt.clear()
	for rm in GameDB.resource_multipliers:
		_res_density_opt.add_item(str(rm.get("name", "")))
	if _res_density_opt.item_count > 0:
		_res_density_opt.select(clampi(GameDB.default_resource_mult_idx, 0, _res_density_opt.item_count - 1))

	_start_age_opt.clear()
	for a_i in range(mini(GameDB.num_official_ages, GameDB.fief_ages.size())):
		_start_age_opt.add_item(str(GameDB.fief_ages[a_i].get("name", "")))

	_start_res_opt.clear()
	for sr in GameDB.starting_resources:
		_start_res_opt.add_item(str(sr.get("name", "")))
	if _start_res_opt.item_count > 1:
		_start_res_opt.select(1)

	_age_speed_opt.clear()
	for sp in GameDB.age_speeds:
		_age_speed_opt.add_item(str(sp.get("name", "")))
	if GameDB.default_age_speed_idx < _age_speed_opt.item_count:
		_age_speed_opt.select(GameDB.default_age_speed_idx)

	_bf_p1_opt.clear()
	_bf_p2_opt.clear()
	for pi in range(GameDB.peoples.size()):
		var pnm: String = str(GameDB.peoples[pi].get("name", ""))
		_bf_p1_opt.add_item(pnm, pi)
		_bf_p2_opt.add_item(pnm, pi)
	if _bf_p2_opt.item_count > 4:
		_bf_p2_opt.select(4)

	_rebuild_fief_rows()
	_update_map_mode_vis()

	_camp_list.clear()
	var folder: String = "Francais" if GameDB.lang_idx == 0 else "English"
	for c in GameDB.campaigns_list.get(folder, []):
		var idx: int = _camp_list.add_item(str(c["name"]))
		_camp_list.set_item_metadata(idx, c)
	if _camp_list.item_count > 0:
		_camp_list.select(0)
		_on_campaign_selected(0)

	_scen_list.clear()
	for sc in GameDB.scenarios_list.get(folder, []):
		_scen_list.add_item(str(sc))
	if _scen_list.item_count > 0:
		_scen_list.select(0)
		_on_scenario_selected(0)

	_saves_list.clear()
	for sv in SaveManager.list_world_saves():
		var idx: int = _saves_list.add_item("%s — %s (%s) [%s]" % [sv["name"], sv["player_name"], sv["map_size"], sv["saved_at"]])
		_saves_list.set_item_metadata(idx, sv["name"])


func _refresh_hero_list() -> void:
	for c in _hero_checks_box.get_children():
		c.queue_free()
	_hero_checkboxes.clear()
	var chars: Array[String] = SaveManager.list_characters()
	if _active_hero_name.is_empty() or not chars.has(_active_hero_name):
		if not GameConfig.selected_character_name.is_empty() and chars.has(GameConfig.selected_character_name):
			_active_hero_name = GameConfig.selected_character_name
		elif not chars.is_empty():
			_active_hero_name = chars[0]
		else:
			_active_hero_name = ""

	for cname in chars:
		var chk := CheckBox.new()
		chk.text = cname
		chk.button_pressed = (cname == _active_hero_name) or GameConfig.selected_character_names.has(cname)
		var this_name: String = cname
		chk.pressed.connect(func() -> void:
			_active_hero_name = this_name
			_refresh_hero_preview()
		)
		_hero_checks_box.add_child(chk)
		_hero_checkboxes.append(chk)
	_refresh_hero_preview()


func _refresh_hero_preview() -> void:
	if _active_hero_name.is_empty():
		var ri: int = int(GameConfig.quick_hero.get("race_idx", 0))
		_hero_portrait.texture = _composer.get_portrait(ri)
		_hero_stats_lbl.text = "%s\nRace: %s\nVie: 20 | Attaque: 20 | Défense: 20" % [str(GameConfig.quick_hero.get("name", "Héros")), GameDB.get_race_name(ri, false)]
		_hero_preview_ctrl.queue_redraw()
		return
	var d: Dictionary = SaveManager.load_character(_active_hero_name)
	if d.is_empty():
		return
	var ri: int = int(d.get("race_idx", 0))
	var fem: bool = bool(d.get("female", false))
	_hero_portrait.texture = _composer.get_portrait(ri)
	var sx: String = "Féminin" if fem else "Masculin"
	_hero_stats_lbl.text = "%s\nRace: %s (%s)\nVie: %d | Énergie: %d | Magie: %d\nAttaque: %d | Défense: %d | Or: %d" % [
		str(d.get("name", _active_hero_name)),
		GameDB.get_race_name(ri, fem), sx,
		int(d.get("max_hp", 20)), int(d.get("max_energy", 20)), int(d.get("max_magic", 20)),
		int(d.get("max_attack", 20)), int(d.get("max_defense", 20)), int(d.get("gold", 0)),
	]
	_hero_preview_ctrl.queue_redraw()


func _draw_hero_preview() -> void:
	var dummy := VendettaCharacter.new()
	if _active_hero_name.is_empty():
		dummy.init_from_race(0, int(GameConfig.quick_hero.get("race_idx", 0)), bool(GameConfig.quick_hero.get("female", false)), 0, 1)
	else:
		var d: Dictionary = SaveManager.load_character(_active_hero_name)
		if not d.is_empty():
			dummy.init_from_race(0, int(d.get("race_idx", 0)), bool(d.get("female", false)), 0, 1)
			dummy.apply_persistent_dict(d)
	dummy.facing = 3
	dummy.walk_step = _hero_preview_step
	_hero_preview_ctrl.draw_set_transform(Vector2(8, 4), 0.0, Vector2(2.0, 2.0))
	_composer.draw_character(_hero_preview_ctrl, dummy, Vector2.ZERO, 1.0, 0)


func _on_select_all_heroes() -> void:
	for chk in _hero_checkboxes:
		chk.button_pressed = true


func _on_delete_active_hero() -> void:
	if _active_hero_name.is_empty():
		return
	SaveManager.delete_character(_active_hero_name)
	_active_hero_name = ""
	refresh_all()


func _rebuild_fief_rows() -> void:
	for c in _fief_rows_box.get_children():
		c.queue_free()
	for fi in range(GameConfig.fief_configs.size()):
		var fc: Dictionary = GameConfig.fief_configs[fi]
		var row := HBoxContainer.new()
		_fief_rows_box.add_child(row)

		var num_l := Label.new()
		num_l.text = "#%d" % (fi + 1)
		num_l.custom_minimum_size = Vector2(26, 0)
		row.add_child(num_l)

		var ppl_opt := OptionButton.new()
		ppl_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for pi in range(GameDB.peoples.size()):
			ppl_opt.add_item(str(GameDB.peoples[pi].get("name", "")), pi)
		ppl_opt.select(clampi(int(fc.get("people_idx", 0)), 0, maxi(0, ppl_opt.item_count - 1)))
		var f_idx: int = fi
		ppl_opt.item_selected.connect(func(sel: int) -> void:
			GameConfig.fief_configs[f_idx]["people_idx"] = sel
			GameConfig.fief_configs[f_idx]["name"] = str(GameDB.peoples[sel].get("name", "Fief %d" % (f_idx + 1)))
		)
		row.add_child(ppl_opt)

		var team_sb := SpinBox.new()
		team_sb.min_value = 1; team_sb.max_value = 16; team_sb.prefix = "Eq "
		team_sb.value = int(fc.get("team_id", fi + 1))
		team_sb.value_changed.connect(func(v: float) -> void:
			GameConfig.fief_configs[f_idx]["team_id"] = int(v)
		)
		row.add_child(team_sb)

		var cit_sb := SpinBox.new()
		cit_sb.min_value = 1; cit_sb.max_value = 40; cit_sb.prefix = "Pop "
		cit_sb.value = int(fc.get("citizens", 10))
		cit_sb.value_changed.connect(func(v: float) -> void:
			GameConfig.fief_configs[f_idx]["citizens"] = int(v)
		)
		row.add_child(cit_sb)

		if GameConfig.fief_configs.size() > 2:
			var rem_b := Button.new()
			rem_b.text = "✕"
			rem_b.pressed.connect(func() -> void:
				GameConfig.fief_configs.remove_at(f_idx)
				_rebuild_fief_rows()
			)
			row.add_child(rem_b)


func _sync_fief_count(target_count: int) -> void:
	var n: int = clampi(target_count, 2, 16)
	while GameConfig.fief_configs.size() < n:
		var next_t: int = GameConfig.fief_configs.size() + 1
		GameConfig.fief_configs.append({"people_idx": 0, "team_id": next_t, "citizens": 10, "name": "Fief %d" % next_t})
	while GameConfig.fief_configs.size() > n:
		GameConfig.fief_configs.pop_back()
	_rebuild_fief_rows()


func _on_size_selected(idx: int) -> void:
	if idx >= 0 and idx < GameDB.world_sizes.size():
		_sync_fief_count(int(GameDB.world_sizes[idx].get("fiefs", 4)))


func _on_add_fief() -> void:
	if GameConfig.fief_configs.size() >= 16: return
	_sync_fief_count(GameConfig.fief_configs.size() + 1)


func _on_balance_fiefs() -> void:
	for i in range(GameConfig.fief_configs.size()):
		GameConfig.fief_configs[i]["citizens"] = 12
	_rebuild_fief_rows()


func _update_map_mode_vis() -> void:
	var premade: bool = (_map_mode_opt.selected == 1)
	_premade_list.visible = premade
	_map_preview_rect.visible = premade
	_map_desc_lbl.visible = premade
	_size_opt.disabled = premade
	_relief_opt.disabled = premade
	if premade:
		_update_premade_preview()


func _update_premade_preview() -> void:
	if _premade_list.selected < 0: return
	var mname: String = _premade_list.get_item_text(_premade_list.selected)
	var mdir: String = GameDB.get_map_dir(mname)
	var img_p: String = mdir + "Apercu.png"
	if not ResourceLoader.exists(img_p): img_p = mdir + "Terrain.png"
	if ResourceLoader.exists(img_p):
		_map_preview_rect.texture = load(img_p) as Texture2D
	var desc_p: String = mdir + ("Description%s.txt" % GameDB.lang_suffix)
	if not FileAccess.file_exists(desc_p): desc_p = mdir + "Description.txt"
	var desc_txt: String = FileAccess.open(desc_p, FileAccess.READ).get_as_text().strip_edges() if FileAccess.file_exists(desc_p) else mname
	var info_p: String = mdir + "Informations.ini"
	var nc: int = 0
	if FileAccess.file_exists(info_p):
		var info_ini := VendettaIni.load_file(info_p)
		nc = info_ini.get_int("Chateaux", "NombreChateaux", 0)
	var dim_str: String = ""
	var t_img: Image = WorldMap._load_png_image(mdir + "Terrain.png")
	if t_img != null:
		dim_str = "%dx%d" % [t_img.get_width(), t_img.get_height()]
	if nc > 0:
		if _map_mode_opt.selected == 1:
			_sync_fief_count(nc)
		var hdr: String = "[%s | %d Châteaux]" % [dim_str, nc] if not dim_str.is_empty() else "[%d Châteaux]" % nc
		_map_desc_lbl.text = "%s\n%s" % [hdr, desc_txt]
	else:
		_map_desc_lbl.text = ("%s\n%s" % [dim_str, desc_txt]) if not dim_str.is_empty() else desc_txt


func _on_campaign_selected(idx: int) -> void:
	var c: Dictionary = _camp_list.get_item_metadata(idx)
	_camp_missions_list.clear()
	for m in c.get("missions", []): _camp_missions_list.add_item(str(m))
	if _camp_missions_list.item_count > 0:
		_camp_missions_list.select(0)
		_on_mission_selected(0)


func _on_mission_selected(idx: int) -> void:
	var c_sel: PackedInt32Array = _camp_list.get_selected_items()
	if c_sel.is_empty(): return
	var c_name: String = _camp_list.get_item_text(c_sel[0])
	var m_name: String = _camp_missions_list.get_item_text(idx)
	var folder: String = "Francais" if GameDB.lang_idx == 0 else "English"
	var txt_p: String = "res://data/sauvegardes/Campagnes/%s/%s/%s.txt" % [folder, c_name, m_name]
	_camp_desc.text = FileAccess.open(txt_p, FileAccess.READ).get_as_text() if FileAccess.file_exists(txt_p) else m_name


func _on_scenario_selected(idx: int) -> void:
	var s_name: String = _scen_list.get_item_text(idx)
	var folder: String = "Francais" if GameDB.lang_idx == 0 else "English"
	var txt_p: String = "res://data/sauvegardes/Scenarios/%s/%s.txt" % [folder, s_name]
	_scen_desc.text = FileAccess.open(txt_p, FileAccess.READ).get_as_text() if FileAccess.file_exists(txt_p) else s_name


func _apply_map_size_to_config() -> void:
	GameConfig.use_premade_map = (_map_mode_opt.selected == 1)
	if GameConfig.use_premade_map and _premade_list.selected >= 0:
		GameConfig.premade_map_name = _premade_list.get_item_text(_premade_list.selected)
	if not GameDB.world_sizes.is_empty():
		var sz: Dictionary = GameDB.world_sizes[clampi(_size_opt.selected, 0, GameDB.world_sizes.size() - 1)]
		var mult: float = 1.0
		if not GameDB.resource_multipliers.is_empty():
			mult = float(GameDB.resource_multipliers[clampi(_res_density_opt.selected, 0, GameDB.resource_multipliers.size() - 1)].get("mult", 1.0))
		GameConfig.world_width = int(sz.get("width", 256))
		GameConfig.world_height = int(sz.get("height", 256))
		GameConfig.resource_count = maxi(20, int(round(float(sz.get("resources", 200)) * mult)))
	else:
		GameConfig.world_width = 256
		GameConfig.world_height = 256
		GameConfig.resource_count = 200
	GameConfig.world_preset_idx = maxi(0, _relief_opt.selected)


func _on_launch_pressed() -> void:
	var chosen: Array[String] = []
	if not _active_hero_name.is_empty():
		chosen.append(_active_hero_name)
	for chk in _hero_checkboxes:
		if chk.button_pressed and not chosen.has(chk.text):
			chosen.append(chk.text)
	GameConfig.set_selected_characters(chosen)

	match _tabs.current_tab:
		0:  # Campaign
			var cs: PackedInt32Array = _camp_list.get_selected_items()
			var ms: PackedInt32Array = _camp_missions_list.get_selected_items()
			if cs.is_empty() or ms.is_empty(): return
			GameConfig.mode = GameConfig.LaunchMode.CAMPAIGN
			GameConfig.campaign_name = _camp_list.get_item_text(cs[0])
			GameConfig.campaign_mission = _camp_missions_list.get_item_text(ms[0])
		1:  # Custom World
			GameConfig.mode = GameConfig.LaunchMode.CUSTOM_WORLD
			_apply_map_size_to_config()
			GameConfig.starting_age = maxi(0, _start_age_opt.selected)
			GameConfig.starting_resources_tier = maxi(0, _start_res_opt.selected)
			GameConfig.age_speed_idx = maxi(0, _age_speed_opt.selected)
			GameConfig.resurrection_lives = _resurrect_opt.get_selected_id()
			GameConfig.day_night_enabled = _day_night_chk.button_pressed
		2:  # Battlefield
			GameConfig.mode = GameConfig.LaunchMode.BATTLEFIELD
			_apply_map_size_to_config()
			GameConfig.fief_configs = [
				{"people_idx": maxi(0, _bf_p1_opt.selected), "team_id": 1, "citizens": int(_bf_p1_cnt.value), "name": "Armée Alliée"},
				{"people_idx": maxi(0, _bf_p2_opt.selected), "team_id": 2, "citizens": int(_bf_p2_cnt.value), "name": "Armée Adverse"},
			]
			GameConfig.battlefield_equip_tier = maxi(0, _bf_equip_opt.selected)
		3:  # Scenarios
			var ss: PackedInt32Array = _scen_list.get_selected_items()
			if ss.is_empty(): return
			GameConfig.mode = GameConfig.LaunchMode.SCENARIO
			GameConfig.scenario_name = _scen_list.get_item_text(ss[0])
		4:  # Load Save
			var sv: PackedInt32Array = _saves_list.get_selected_items()
			if sv.is_empty(): return
			GameConfig.mode = GameConfig.LaunchMode.LOAD_SAVE
			GameConfig.save_name = str(_saves_list.get_item_metadata(sv[0]))

	launch_requested.emit()
