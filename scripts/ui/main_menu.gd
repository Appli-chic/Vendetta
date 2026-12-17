extends Control
## Faithful 1-for-1 recreation of MDIFrmMain + FrmChargement + inline 3-step Wizard +
## FrmParam (GameSetupPanel) + FrmApparence (CharacterCreator) + Races/Options/Help dialogs.

var _composer: AppearanceComposer = AppearanceComposer.new()
var _setup_panel: GameSetupPanel
var _char_creator: CharacterCreator
var _races_modal: PanelContainer
var _options_modal: PanelContainer
var _help_modal: PanelContainer

# FrmChargement panel & 3-step wizard state
var _chargement_frame: Control
var _wizard_step: int = 0  # 0=8 buttons, 1=Nom, 2=Race, 3=Sexe
var _wiz_name_edit: LineEdit
var _wiz_race_list: ItemList
var _wiz_portrait_btn: TextureButton
var _wiz_desc_btn: Button
var _wiz_show_desc: bool = false
var _wiz_male_chk: CheckBox
var _wiz_female_chk: CheckBox
var _wiz_sex_hint: Label


func _ready() -> void:
	theme = ThemeFactory.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_ui()
	VendettaAudio.play_music_mood("Menu", false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo and kev.alt_pressed and (kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER):
			_toggle_fullscreen()


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var win: Window = get_window()
	if win == null:
		return
	var to_fs: bool = not (win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN)
	win.mode = Window.MODE_FULLSCREEN if to_fs else Window.MODE_WINDOWED
	SaveManager.settings["fullscreen"] = to_fs
	SaveManager.save_settings()


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()

	# 1. Backdrop (Fond1024 stretches cleanly on resize)
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var bg_tex: Texture2D = _composer.get_tex("Fond1024")
	if bg_tex != null:
		bg.texture = bg_tex
	add_child(bg)

	# 2. FrmChargement (640x640 Chargement.png centered in dark workspace)
	_chargement_frame = Control.new()
	_chargement_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_chargement_frame)

	var mdi_black := ColorRect.new()
	mdi_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mdi_black.color = Color(0.0, 0.0, 0.0, 0.92)
	_chargement_frame.add_child(mdi_black)

	var ch_center := CenterContainer.new()
	ch_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chargement_frame.add_child(ch_center)

	var ch_card := Control.new()
	ch_card.custom_minimum_size = Vector2(640, 640)
	ch_card.size = Vector2(640, 640)
	ch_center.add_child(ch_card)

	var ch_bg := TextureRect.new()
	ch_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ch_bg.texture = _composer.get_tex("Chargement")
	ch_card.add_child(ch_bg)

	_build_chargement_contents(ch_card)

	# 3. FrmParam Unified Setup Panel (responsive to any window size)
	_setup_panel = GameSetupPanel.new()
	_setup_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_setup_panel.offset_left = 14.0
	_setup_panel.offset_top = 14.0
	_setup_panel.offset_right = -14.0
	_setup_panel.offset_bottom = -14.0
	_setup_panel.visible = false
	_setup_panel.launch_requested.connect(_on_launch_game)
	_setup_panel.closed.connect(_show_chargement)
	_setup_panel.open_char_creator_requested.connect(_open_char_creator)
	_setup_panel.open_races_requested.connect(_open_races_modal)
	_setup_panel.open_options_requested.connect(_open_options_modal)
	_setup_panel.open_help_requested.connect(_open_help_modal)
	add_child(_setup_panel)

	# 5. FrmApparence & Auxiliary Modals
	_char_creator = CharacterCreator.new()
	_char_creator.visible = false
	_char_creator.closed.connect(func() -> void: _setup_panel.refresh_all())
	add_child(_char_creator)
	_center_modal(_char_creator)

	_races_modal = _build_races_modal()
	_races_modal.visible = false
	add_child(_races_modal)
	_center_modal(_races_modal)

	_options_modal = _build_options_modal()
	_options_modal.visible = false
	add_child(_options_modal)
	_center_modal(_options_modal)

	_help_modal = _build_help_modal()
	_help_modal.visible = false
	add_child(_help_modal)
	_center_modal(_help_modal)


func _build_chargement_contents(ch_card: Control) -> void:
	for c in ch_card.get_children():
		if c is TextureRect: continue
		c.queue_free()

	var fr: bool = GameDB.lang_idx == 0
	if _wizard_step == 0:
		# Exact 8 stacked buttons from FrmChargement.frm (CmdChoix 0..7)
		var btn_specs: Array = [
			["Créer un personnage" if fr else "Create a character", func() -> void: _start_wizard()],
			["Campagne" if fr else "Campaign", func() -> void: _open_setup(0)],
			["Monde personnalisé" if fr else "Custom World", func() -> void: _open_setup(1)],
			["Champ de bataille" if fr else "Battlefield", func() -> void: _open_setup(2)],
			["Charger un scénario" if fr else "Load Scenario", func() -> void: _open_setup(3)],
			["Charger partie" if fr else "Load Saved Game", func() -> void: _open_setup(4)],
			["Options", func() -> void: _open_options_modal()],
			["Quitter" if fr else "Quit", func() -> void: get_tree().quit()],
		]
		var stack := VBoxContainer.new()
		stack.position = Vector2(184, 188)
		stack.size = Vector2(272, 322)
		stack.add_theme_constant_override("separation", 6)
		ch_card.add_child(stack)
		for bs in btn_specs:
			var b := Button.new()
			b.text = str(bs[0])
			b.custom_minimum_size = Vector2(272, 34)
			var cb: Callable = bs[1]
			b.pressed.connect(cb)
			stack.add_child(b)

		var util_h := HBoxContainer.new()
		util_h.position = Vector2(184, 522)
		util_h.size = Vector2(272, 30)
		util_h.add_theme_constant_override("separation", 6)
		ch_card.add_child(util_h)
		for us in [
			["Apparence" if fr else "Customize", func() -> void: _open_char_creator("")],
			["Races", func() -> void: _open_races_modal()],
			["Aide" if fr else "Help", func() -> void: _open_help_modal()],
		]:
			var ub := Button.new()
			ub.text = str(us[0])
			ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ucb: Callable = us[1]
			ub.pressed.connect(ucb)
			util_h.add_child(ub)
	else:
		# Inline 3-Step Character Creation Wizard over Chargement.png
		var wiz := VBoxContainer.new()
		wiz.position = Vector2(96, 260)
		wiz.size = Vector2(448, 300)
		wiz.add_theme_constant_override("separation", 10)
		ch_card.add_child(wiz)

		var step_lbl := Label.new()
		step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		step_lbl.add_theme_font_size_override("font_size", 16)
		step_lbl.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
		wiz.add_child(step_lbl)

		if _wizard_step == 1:
			step_lbl.text = "Entrez un nom" if fr else "Enter character name"
			var nh := HBoxContainer.new()
			wiz.add_child(nh)
			_wiz_name_edit = LineEdit.new()
			_wiz_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_wiz_name_edit.text = str(GameConfig.quick_hero.get("name", GameDB.get_random_name(false)))
			nh.add_child(_wiz_name_edit)
			var rnd_b := Button.new()
			rnd_b.text = "🎲"
			rnd_b.pressed.connect(func() -> void: _wiz_name_edit.text = GameDB.get_random_name(false))
			nh.add_child(rnd_b)
		elif _wizard_step == 2:
			step_lbl.text = "Choix de la race" if fr else "Choose your race"
			var rh := HBoxContainer.new()
			rh.size_flags_vertical = Control.SIZE_EXPAND_FILL
			rh.add_theme_constant_override("separation", 12)
			wiz.add_child(rh)

			_wiz_race_list = ItemList.new()
			_wiz_race_list.custom_minimum_size = Vector2(180, 180)
			for r_idx in GameDB.playable_race_indices:
				var idx: int = _wiz_race_list.add_item(GameDB.get_race_name(r_idx, false))
				_wiz_race_list.set_item_metadata(idx, r_idx)
			_wiz_race_list.select(0)
			rh.add_child(_wiz_race_list)

			var right_box := PanelContainer.new()
			right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rh.add_child(right_box)
			_wiz_portrait_btn = TextureButton.new()
			_wiz_portrait_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			_wiz_portrait_btn.pressed.connect(func() -> void:
				_wiz_show_desc = true
				_refresh_wiz_race_preview()
			)
			right_box.add_child(_wiz_portrait_btn)
			_wiz_desc_btn = Button.new()
			_wiz_desc_btn.flat = true
			_wiz_desc_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_wiz_desc_btn.pressed.connect(func() -> void:
				_wiz_show_desc = false
				_refresh_wiz_race_preview()
			)
			right_box.add_child(_wiz_desc_btn)

			_wiz_race_list.item_selected.connect(func(_i: int) -> void: _refresh_wiz_race_preview())
			_refresh_wiz_race_preview()
		elif _wizard_step == 3:
			step_lbl.text = "Choix du sexe" if fr else "Choose gender"
			var ri: int = int(GameConfig.quick_hero.get("race_idx", 0))
			var rd: Dictionary = GameDB.races[ri]
			var grp := ButtonGroup.new()
			var sh := HBoxContainer.new()
			sh.alignment = BoxContainer.ALIGNMENT_CENTER
			sh.add_theme_constant_override("separation", 24)
			wiz.add_child(sh)
			_wiz_male_chk = CheckBox.new()
			_wiz_male_chk.text = "Masculin" if fr else "Male"
			_wiz_male_chk.button_group = grp
			_wiz_male_chk.disabled = bool(rd.get("restrict_male", false))
			sh.add_child(_wiz_male_chk)
			_wiz_female_chk = CheckBox.new()
			_wiz_female_chk.text = "Féminin" if fr else "Female"
			_wiz_female_chk.button_group = grp
			_wiz_female_chk.disabled = bool(rd.get("restrict_female", false))
			sh.add_child(_wiz_female_chk)
			_wiz_female_chk.button_pressed = _wiz_male_chk.disabled or bool(GameConfig.quick_hero.get("female", false)) and not _wiz_female_chk.disabled
			_wiz_male_chk.button_pressed = not _wiz_female_chk.button_pressed

			_wiz_sex_hint = Label.new()
			_wiz_sex_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_wiz_sex_hint.text = ("Ce choix est imposé par votre race." if (_wiz_male_chk.disabled or _wiz_female_chk.disabled) else "")
			wiz.add_child(_wiz_sex_hint)

		var nav_h := HBoxContainer.new()
		nav_h.alignment = BoxContainer.ALIGNMENT_CENTER
		nav_h.add_theme_constant_override("separation", 24)
		wiz.add_child(nav_h)

		var b_prev := Button.new()
		b_prev.text = "<- Retour" if fr else "<- Back"
		b_prev.pressed.connect(func() -> void:
			_wizard_step = maxi(0, _wizard_step - 1)
			_rebuild_chargement()
		)
		nav_h.add_child(b_prev)

		var b_next := Button.new()
		b_next.text = ("Terminer" if _wizard_step == 3 else "Suite ->") if fr else ("Finish" if _wizard_step == 3 else "Next ->")
		b_next.pressed.connect(func() -> void:
			if _wizard_step == 1:
				GameConfig.quick_hero["name"] = _wiz_name_edit.text.strip_edges() if not _wiz_name_edit.text.strip_edges().is_empty() else GameDB.get_random_name(false)
				_wizard_step = 2
				_rebuild_chargement()
			elif _wizard_step == 2:
				var sel: PackedInt32Array = _wiz_race_list.get_selected_items()
				if not sel.is_empty():
					GameConfig.quick_hero["race_idx"] = int(_wiz_race_list.get_item_metadata(sel[0]))
				_wizard_step = 3
				_rebuild_chargement()
			else:
				_finish_wizard()
		)
		nav_h.add_child(b_next)


func _refresh_wiz_race_preview() -> void:
	if _wiz_race_list == null: return
	var sel: PackedInt32Array = _wiz_race_list.get_selected_items()
	if sel.is_empty(): return
	var ri: int = int(_wiz_race_list.get_item_metadata(sel[0]))
	_wiz_portrait_btn.texture_normal = _composer.get_portrait(ri)
	_wiz_desc_btn.text = str(GameDB.races[ri].get("description", ""))
	_wiz_portrait_btn.visible = not _wiz_show_desc
	_wiz_desc_btn.visible = _wiz_show_desc


func _rebuild_chargement() -> void:
	var ch_card: Control = _chargement_frame.get_child(1)
	_build_chargement_contents(ch_card)


func _start_wizard() -> void:
	_hide_modals()
	_setup_panel.hide()
	_chargement_frame.show()
	_wizard_step = 1
	_rebuild_chargement()


func _finish_wizard() -> void:
	var is_fem: bool = _wiz_female_chk.button_pressed
	var ri: int = int(GameConfig.quick_hero.get("race_idx", 0))
	var ch := VendettaCharacter.new()
	ch.init_from_race(0, ri, is_fem, 0, 1)
	ch.name = str(GameConfig.quick_hero.get("name", ch.name))
	SaveManager.save_character(ch.to_persistent_dict())
	GameConfig.set_selected_characters([ch.name])
	_wizard_step = 0
	_rebuild_chargement()
	if bool(GameDB.races[ri].get("define_appearance", false)):
		_open_char_creator(ch.name)


func _show_chargement() -> void:
	_hide_modals()
	_setup_panel.hide()
	_chargement_frame.show()


func _center_modal(p: Control) -> void:
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_recenter_modal(p)


func _recenter_modal(p: Control) -> void:
	if p == null or not is_instance_valid(p):
		return
	var min_sz: Vector2 = p.get_combined_minimum_size()
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1024.0, 768.0)
	p.size = Vector2(
		minf(maxf(p.custom_minimum_size.x, min_sz.x), maxf(320.0, vp.x - 24.0)),
		minf(maxf(p.custom_minimum_size.y, min_sz.y), maxf(240.0, vp.y - 24.0))
	)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func _hide_modals() -> void:
	_char_creator.hide()
	_races_modal.hide()
	_options_modal.hide()
	_help_modal.hide()


func _open_setup(tab_idx: int) -> void:
	_hide_modals()
	_chargement_frame.hide()
	_setup_panel.open_tab(tab_idx)


func _open_char_creator(cname: String = "") -> void:
	_hide_modals()
	_char_creator.refresh_all()
	_char_creator.show()
	call_deferred("_recenter_modal", _char_creator)


func _open_races_modal() -> void:
	_hide_modals()
	_races_modal.show()
	call_deferred("_recenter_modal", _races_modal)


func _open_options_modal() -> void:
	_hide_modals()
	_options_modal.show()
	call_deferred("_recenter_modal", _options_modal)


func _open_help_modal() -> void:
	_hide_modals()
	_help_modal.show()
	call_deferred("_recenter_modal", _help_modal)


func _build_races_modal() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(800, 500)
	var v := VBoxContainer.new()
	p.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var ttl := Label.new()
	ttl.text = "Encyclopédie des Races" if GameDB.lang_idx == 0 else "Races Compendium"
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ttl)
	var bx := Button.new(); bx.text = "✕"; bx.pressed.connect(p.hide); top.add_child(bx)

	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(210, 0)
	h.add_child(list)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(detail)
	var port := TextureRect.new()
	port.custom_minimum_size = Vector2(96, 96)
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail.add_child(port)
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(info)

	for r_idx in GameDB.playable_race_indices:
		var idx: int = list.add_item(GameDB.get_race_name(r_idx, false), _composer.get_portrait(r_idx))
		list.set_item_metadata(idx, r_idx)

	list.item_selected.connect(func(i: int) -> void:
		var ri: int = int(list.get_item_metadata(i))
		var r: Dictionary = GameDB.races[ri]
		port.texture = _composer.get_portrait(ri)
		var txt: String = "[b]%s[/b]\n%s\n\n" % [GameDB.get_race_name(ri, false), str(r.get("description", ""))]
		txt += "Vie: %d (x%.2f) | Énergie: %d (x%.2f) | Magie: %d (x%.2f) | Moral: %d (x%.2f)\n" % [
			int(r.get("hp", 20)), float(r.get("coef_hp", 1.0)),
			int(r.get("energy", 20)), float(r.get("coef_energy", 1.0)),
			int(r.get("magic", 20)), float(r.get("coef_magic", 1.0)),
			int(r.get("morale", 20)), float(r.get("coef_morale", 1.0)),
		]
		txt += "Attaque: %d (x%.2f) | Défense: %d (x%.2f) | Armure: %d | Vitesse: %d\n" % [
			int(r.get("attack", 20)), float(r.get("coef_attack", 1.0)),
			int(r.get("defense", 20)), float(r.get("coef_defense", 1.0)),
			int(r.get("armor", 0)), int(r.get("speed", 4)),
		]
		info.text = txt
	)
	if list.item_count > 0:
		list.select(0)
		list.item_selected.emit(0)
	return p


func _build_options_modal() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(580, 480)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var ttl := Label.new(); ttl.text = "Options"; ttl.add_theme_font_size_override("font_size", 18); ttl.add_theme_color_override("font_color", ThemeFactory.COL_GOLD); ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(ttl)
	var bx := Button.new(); bx.text = "✕"; bx.pressed.connect(p.hide); top.add_child(bx)

	var fr: bool = GameDB.lang_idx == 0
	var lang_h := HBoxContainer.new()
	v.add_child(lang_h)
	var lang_l := Label.new(); lang_l.text = "Langue :" if fr else "Language:"; lang_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lang_h.add_child(lang_l)
	var lang_opt := OptionButton.new(); lang_opt.add_item("Français", 0); lang_opt.add_item("English", 1); lang_opt.select(GameDB.lang_idx); lang_h.add_child(lang_opt)

	# Window Size (Presets + Custom Width x Height)
	var res_presets: Array[Vector2i] = [
		Vector2i(800, 600), Vector2i(1024, 768), Vector2i(1280, 720),
		Vector2i(1280, 1024), Vector2i(1366, 768), Vector2i(1600, 900),
		Vector2i(1600, 1200), Vector2i(1920, 1080), Vector2i(2560, 1440),
	]
	var cur_w: int = int(SaveManager.settings.get("window_width", 1024))
	var cur_h: int = int(SaveManager.settings.get("window_height", 768))
	var res_h := HBoxContainer.new()
	v.add_child(res_h)
	var res_l := Label.new(); res_l.text = "Taille fenêtre :" if fr else "Window Size:"; res_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; res_h.add_child(res_l)
	var res_opt := OptionButton.new()
	for rsz in res_presets:
		res_opt.add_item("%dx%d" % [rsz.x, rsz.y])
	res_opt.add_item("Personnalisée" if fr else "Custom")
	res_h.add_child(res_opt)
	var w_sb := SpinBox.new(); w_sb.min_value = 640; w_sb.max_value = 7680; w_sb.step = 1; w_sb.value = cur_w; res_h.add_child(w_sb)
	var x_l := Label.new(); x_l.text = "x"; res_h.add_child(x_l)
	var h_sb := SpinBox.new(); h_sb.min_value = 480; h_sb.max_value = 4320; h_sb.step = 1; h_sb.value = cur_h; res_h.add_child(h_sb)
	var sync_res_preset: Callable = func() -> void:
		var wi: int = int(w_sb.value)
		var hi: int = int(h_sb.value)
		var matched: int = res_presets.size()
		for ri in range(res_presets.size()):
			if res_presets[ri].x == wi and res_presets[ri].y == hi:
				matched = ri
				break
		res_opt.select(matched)
	sync_res_preset.call()
	res_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < res_presets.size():
			w_sb.value = res_presets[idx].x
			h_sb.value = res_presets[idx].y
	)
	w_sb.value_changed.connect(func(_val: float) -> void: sync_res_preset.call())
	h_sb.value_changed.connect(func(_val: float) -> void: sync_res_preset.call())

	# Refresh Rate / Max FPS (Presets + Custom + Screen Hz readout)
	var fps_presets: Array[int] = [0, 30, 60, 75, 120, 144, 165, 240]
	var cur_fps: int = int(SaveManager.settings.get("max_fps", 60))
	var fps_h := HBoxContainer.new()
	v.add_child(fps_h)
	var hz_hint: String = ""
	if DisplayServer.get_name() != "headless":
		var scr_hz: float = DisplayServer.screen_get_refresh_rate()
		if scr_hz > 0.0:
			hz_hint = (" (Écran: %d Hz)" if fr else " (Screen: %d Hz)") % int(round(scr_hz))
	var fps_l := Label.new()
	fps_l.text = ("Rafraîchissement%s :" if fr else "Refresh Rate%s:") % hz_hint
	fps_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_h.add_child(fps_l)
	var fps_opt := OptionButton.new()
	fps_opt.add_item("Illimité (0)" if fr else "Unlimited (0)")
	for fi in range(1, fps_presets.size()):
		fps_opt.add_item("%d FPS" % fps_presets[fi])
	fps_opt.add_item("Personnalisé" if fr else "Custom")
	fps_h.add_child(fps_opt)
	var fps_sb := SpinBox.new(); fps_sb.min_value = 0; fps_sb.max_value = 500; fps_sb.step = 1; fps_sb.suffix = " FPS"; fps_sb.value = cur_fps; fps_h.add_child(fps_sb)
	var sync_fps_preset: Callable = func() -> void:
		var fv: int = int(fps_sb.value)
		var matched: int = fps_presets.size()
		for fi in range(fps_presets.size()):
			if fps_presets[fi] == fv:
				matched = fi
				break
		fps_opt.select(matched)
	sync_fps_preset.call()
	fps_opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < fps_presets.size():
			fps_sb.value = fps_presets[idx]
	)
	fps_sb.value_changed.connect(func(_val: float) -> void: sync_fps_preset.call())

	var vsync_chk := CheckBox.new(); vsync_chk.text = "Synchronisation verticale (V-Sync)" if fr else "V-Sync"; vsync_chk.button_pressed = bool(SaveManager.settings.get("vsync", true)); v.add_child(vsync_chk)

	var is_embedded: bool = Engine.is_embedded_in_editor()
	var fs_chk := CheckBox.new(); fs_chk.text = "Plein écran (Alt+Entrée)" if fr else "Fullscreen (Alt+Enter)"
	if is_embedded:
		fs_chk.disabled = true
		fs_chk.button_pressed = false
		fs_chk.tooltip_text = "Désactivez 'Embed Game' dans l'éditeur Godot pour utiliser le plein écran." if fr else "Uncheck 'Embed Game' in the Godot Editor to enable fullscreen."
	else:
		fs_chk.button_pressed = bool(SaveManager.settings.get("fullscreen", false))
	v.add_child(fs_chk)
	if is_embedded:
		var emb_hint := Label.new()
		emb_hint.text = "Plein écran / taille OS indisponibles en fenêtre intégrée (désactivez 'Embed Game' dans l'éditeur)." if fr else "Fullscreen & OS resize disabled while embedded (uncheck 'Embed Game' in editor)."
		emb_hint.custom_minimum_size = Vector2(540, 0)
		emb_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emb_hint.add_theme_font_size_override("font_size", 11)
		emb_hint.add_theme_color_override("font_color", Color(0.85, 0.72, 0.45))
		v.add_child(emb_hint)
	var mus_chk := CheckBox.new(); mus_chk.text = "Musique activée" if fr else "Music Enabled"; mus_chk.button_pressed = bool(SaveManager.settings["music_enabled"]); v.add_child(mus_chk)
	var mus_sl := HSlider.new(); mus_sl.min_value = -30.0; mus_sl.max_value = 0.0; mus_sl.step = 1.0; mus_sl.value = float(SaveManager.settings["music_volume_db"]); v.add_child(mus_sl)
	var sfx_chk := CheckBox.new(); sfx_chk.text = "Bruitages activés" if fr else "SFX Enabled"; sfx_chk.button_pressed = bool(SaveManager.settings["sfx_enabled"]); v.add_child(sfx_chk)
	var sfx_sl := HSlider.new(); sfx_sl.min_value = -30.0; sfx_sl.max_value = 0.0; sfx_sl.step = 1.0; sfx_sl.value = float(SaveManager.settings["sfx_volume_db"]); v.add_child(sfx_sl)
	var dmg_chk := CheckBox.new(); dmg_chk.text = "Afficher les dégâts" if fr else "Show Floating Damage"; dmg_chk.button_pressed = bool(SaveManager.settings["show_damage_numbers"]); v.add_child(dmg_chk)
	var tips_chk := CheckBox.new(); tips_chk.text = "Afficher les conseils au démarrage (F9)" if fr else "Show Tips (F9)"; tips_chk.button_pressed = bool(SaveManager.settings.get("show_tips", true)); v.add_child(tips_chk)

	var save_b := Button.new()
	save_b.text = "Appliquer" if fr else "Apply"
	save_b.pressed.connect(func() -> void:
		SaveManager.settings["music_enabled"] = mus_chk.button_pressed
		SaveManager.settings["sfx_enabled"] = sfx_chk.button_pressed
		SaveManager.settings["music_volume_db"] = mus_sl.value
		SaveManager.settings["sfx_volume_db"] = sfx_sl.value
		SaveManager.settings["show_damage_numbers"] = dmg_chk.button_pressed
		SaveManager.settings["show_tips"] = tips_chk.button_pressed
		SaveManager.settings["window_width"] = int(w_sb.value)
		SaveManager.settings["window_height"] = int(h_sb.value)
		SaveManager.settings["max_fps"] = int(fps_sb.value)
		SaveManager.settings["vsync"] = vsync_chk.button_pressed
		if not is_embedded:
			SaveManager.settings["fullscreen"] = fs_chk.button_pressed
		var new_lang: int = lang_opt.selected
		var lang_changed: bool = (new_lang != GameDB.lang_idx)
		SaveManager.settings["language"] = new_lang
		SaveManager.save_settings()
		if lang_changed:
			GameDB.set_language(new_lang)
			_build_ui()
		else:
			p.hide()
	)
	v.add_child(save_b)
	return p


func _build_help_modal() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(680, 480)
	var v := VBoxContainer.new()
	p.add_child(v)
	var top := HBoxContainer.new(); v.add_child(top)
	var ttl := Label.new(); ttl.text = "Commandes & Conseils" if GameDB.lang_idx == 0 else "Controls & Tips"; ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ttl.add_theme_color_override("font_color", ThemeFactory.COL_GOLD); top.add_child(ttl)
	var bx := Button.new(); bx.text = "✕"; bx.pressed.connect(p.hide); top.add_child(bx)
	var rt := RichTextLabel.new()
	rt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rt.text = "B/R/P/T/I/U/Tab/F11 : Fenêtres | Espace : Tout fermer | Backspace : Plein écran\nF1..F8 : Récolter | W/X/C/V : Attaquer/Trésor | G/M : Château/Maison (Ctrl=sans réparer)\nClic Droit : Menu Radial / Charger / Annuler | Molette sur jauge bas : Seuil auto\n² : Changer de personnage | < : Dialogue | F9 : Conseil | F10 : Pause/Menu | F12 : Sauvegarder\n\n" + "\n\n".join(GameDB.tips_list)
	v.add_child(rt)
	return p


func _on_launch_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")
