extends Node2D
## Root controller for GameWorld scene: owns GameSimulation, WorldRenderer,
## VendettaHUD (1-for-1 UI), fixed-tick simulation driver, and full Touches.ini shortcuts.

var sim: GameSimulation
var renderer: WorldRenderer
var vendetta_hud: VendettaHUD

var _hud_layer: CanvasLayer
var _tick_accum: float = 0.0
var _speed_mult: float = 1.0


func _ready() -> void:
	sim = GameSimulation.new()
	sim.sfx_requested.connect(func(fn: String) -> void: VendettaAudio.play_sfx(fn, true))
	sim.world_sfx_requested.connect(_on_world_sfx_requested)
	sim.music_mood_changed.connect(func(mood: String, optional: bool) -> void: VendettaAudio.play_music_mood(mood, optional))
	sim.game_ended.connect(_on_game_ended)
	sim.log_message.connect(_on_sim_log)

	renderer = WorldRenderer.new()
	add_child(renderer)
	renderer.build_placed.connect(_on_build_placed)
	renderer.right_clicked_world.connect(_on_right_clicked_world)

	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)
	vendetta_hud = VendettaHUD.new()
	vendetta_hud.quit_to_menu_requested.connect(_return_to_menu)
	vendetta_hud.save_world_requested.connect(_quick_save)
	_hud_layer.add_child(vendetta_hud)

	_launch_configured_game()


func _launch_configured_game() -> void:
	match GameConfig.mode:
		GameConfig.LaunchMode.CUSTOM_WORLD:
			sim.setup_custom_world(GameConfig)
		GameConfig.LaunchMode.BATTLEFIELD:
			sim.setup_battlefield(GameConfig)
		GameConfig.LaunchMode.SCENARIO:
			if not sim.setup_scenario(GameConfig.scenario_name, GameConfig):
				sim.setup_custom_world(GameConfig)
		GameConfig.LaunchMode.CAMPAIGN:
			if not sim.setup_campaign(GameConfig.campaign_name, GameConfig.campaign_mission, GameConfig):
				sim.setup_custom_world(GameConfig)
		GameConfig.LaunchMode.LOAD_SAVE:
			var sdata: Dictionary = SaveManager.load_world(GameConfig.save_name)
			if sdata.is_empty() or not sim.from_save_dict(sdata):
				sim.setup_custom_world(GameConfig)

	renderer.bind_simulation(sim)
	vendetta_hud.bind_world(sim, renderer)


func _process(delta: float) -> void:
	if sim == null:
		return
	var step_dt: float = 1.0 / maxf(1.0, float(sim.speed_hz) * _speed_mult)
	if not sim.paused:
		_tick_accum += minf(delta, 0.25)
		var steps: int = 0
		while _tick_accum >= step_dt and steps < 6:
			_tick_accum -= step_dt
			sim.step_tick()
			steps += 1
	else:
		_tick_accum = 0.0


func _on_world_sfx_requested(effect_idx: int, wx: float, wy: float, half_ext: float) -> void:
	if sim == null or sim.paused or renderer == null:
		return
	var vr: Rect2 = renderer.get_view_world_rect()
	if wx + half_ext >= vr.position.x and wx - half_ext <= vr.end.x \
		and wy + half_ext >= vr.position.y and wy - half_ext <= vr.end.y:
		VendettaAudio.play_effect_sfx(effect_idx)


func _on_build_placed(b_type: int, wx: int, wy: int) -> void:
	var p: VendettaCharacter = sim.get_player()
	if p != null and sim.start_building_for_character(p, b_type, wx, wy):
		VendettaAudio.play_sfx(GameDB.get_click_sound(), true)


func _on_right_clicked_world(screen_pos: Vector2, world_pos: Vector2) -> void:
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	if p.has_selection():
		sim.cmd_deselect_cursor_items()
		return
	if vendetta_hud.radial_open:
		vendetta_hud.open_radial_at(screen_pos, 0)
		return
	var ct: Dictionary = renderer.compute_cursor_target(world_pos, Input.is_key_pressed(KEY_CTRL), false)
	var cur: int = int(ct.get("cursor", 0))
	var tid: int = int(ct.get("target_id", -1))
	match cur:
		9, 10, 11:
			sim.cmd_army_charge(cur - 9, tid)
		1:
			vendetta_hud.open_radial_at(screen_pos, 0)
		4, 5, 6, 7, 8, 12:
			vendetta_hud.open_radial_at(screen_pos, 0)
		0:
			vendetta_hud.open_radial_at(screen_pos, 0)


func _on_sim_log(msg: String) -> void:
	vendetta_hud.messages.add_message(msg)


func _on_game_ended(_is_victory: bool) -> void:
	vendetta_hud.show_end_banner()


func _quick_save() -> void:
	if sim == null or not sim.campaign.mission_id.is_empty():
		return
	var p: VendettaCharacter = sim.get_player()
	var sname: String = (p.name + "_World") if p != null else "VendettaWorld"
	if SaveManager.save_world(sname, sim.to_save_dict()):
		vendetta_hud.messages.add_message(str(GameDB.messages_strings.get("messagesauvegardemonde", "- SAUVEGARDE DU MONDE TERMINEE !")))
	if p != null and not GameConfig.selected_character_name.is_empty():
		SaveManager.save_character(p.to_persistent_dict())


func _return_to_menu() -> void:
	var p: VendettaCharacter = sim.get_player() if sim != null else null
	if p != null and sim.elapsed_seconds > 1.0 and not GameConfig.selected_character_name.is_empty():
		SaveManager.save_character(p.to_persistent_dict())
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if sim == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var kev: InputEventKey = event
	var p: VendettaCharacter = sim.get_player()
	var ctrl: bool = kev.ctrl_pressed
	var shift: bool = kev.shift_pressed
	var alt: bool = kev.alt_pressed

	# Confirmation modal intercepts Enter / Escape
	if vendetta_hud.windows.confirm_visible:
		if kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER:
			if vendetta_hud.windows.validate_confirmation() == "quit":
				_return_to_menu()
		elif kev.keycode == KEY_ESCAPE:
			vendetta_hud.windows.cancel_confirmation()
		return

	# Dialogue bar intercepts text input
	if vendetta_hud.windows.dialogue_open:
		_handle_dialogue_key(kev, p)
		return

	# Dialogue open trigger ('<')
	if kev.unicode == 60 or kev.keycode == KEY_LESS:
		vendetta_hud.windows.dialogue_open = true
		vendetta_hud.windows.dialogue_text = ""
		return

	# Alt+Enter toggles fullscreen <-> windowed
	if alt and (kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER):
		if Engine.is_embedded_in_editor():
			var fr: bool = GameDB.lang_idx == 0
			vendetta_hud.messages.add_message("Plein écran indisponible en fenêtre intégrée (désactivez 'Embed Game' dans l'éditeur)." if fr else "Fullscreen disabled while embedded (uncheck 'Embed Game' in editor).")
		elif DisplayServer.get_name() != "headless" and get_window() != null:
			var win: Window = get_window()
			var to_fs: bool = not (win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN)
			win.mode = Window.MODE_FULLSCREEN if to_fs else Window.MODE_WINDOWED
			SaveManager.settings["fullscreen"] = to_fs
			SaveManager.save_settings()
		return

	# Hotbar 1..9 & 0 (either bind hovered item or save Ctrl+N loadout or trigger equip/use)
	if kev.keycode >= KEY_1 and kev.keycode <= KEY_9:
		var num: int = kev.keycode - KEY_0
		var page: int = 1 if alt else (2 if shift else 0)
		var slot_1_27: int = num + page * 9
		if p != null:
			var hov_inv: int = vendetta_hud.windows.hovered_inv_slot
			var hov_eq: int = vendetta_hud.windows.hovered_eq_slot
			if ctrl:
				p.save_loadout_to_hotkey(slot_1_27)
			elif hov_inv >= 0 and hov_inv < p.inventory.size() and int(p.inventory[hov_inv]["obj_idx"]) >= 0:
				p.set_obj_hotkey(int(p.inventory[hov_inv]["obj_idx"]), slot_1_27)
			elif hov_eq >= 0 and hov_eq < p.equipped.size() and p.equipped[hov_eq] >= 0:
				p.set_obj_hotkey(p.equipped[hov_eq], slot_1_27)
			else:
				p.trigger_obj_hotkey(slot_1_27, sim)
		return
	elif kev.keycode == KEY_0 and p != null:
		if ctrl:
			p.clear_all_hotkeys()
		elif vendetta_hud.windows.hovered_inv_slot >= 0 and int(p.inventory[vendetta_hud.windows.hovered_inv_slot]["obj_idx"]) >= 0:
			p.set_obj_hotkey(int(p.inventory[vendetta_hud.windows.hovered_inv_slot]["obj_idx"]), 0)
		elif vendetta_hud.windows.hovered_eq_slot >= 0 and p.equipped[vendetta_hud.windows.hovered_eq_slot] >= 0:
			p.set_obj_hotkey(p.equipped[vendetta_hud.windows.hovered_eq_slot], 0)
		return

	# Ctrl+ army selection & music shortcuts (Touches.ini)
	if ctrl:
		if kev.keycode == KEY_M:
			SaveManager.settings["music_enabled"] = not bool(SaveManager.settings.get("music_enabled", true))
			SaveManager.save_settings()
			if bool(SaveManager.settings["music_enabled"]):
				VendettaAudio.play_music_mood("Debut", false, true)
			return
		var f_name: String = ""
		match kev.keycode:
			KEY_A: f_name = "all"
			KEY_Z: f_name = "same_type"
			KEY_W: f_name = "armed"
			KEY_E: f_name = "screen"
			KEY_R: f_name = "rested"
			KEY_S: f_name = "idle"
			KEY_Q: f_name = "fast"
			KEY_X: f_name = "unassigned"
			KEY_C: f_name = "ground"
			KEY_V: f_name = "flying"
			KEY_D: f_name = "defensive"
			KEY_F: f_name = "offensive"
			KEY_I: f_name = "invert"
			KEY_DELETE: f_name = "dismiss"
		if not f_name.is_empty():
			renderer.selected_soldier_ids = sim.cmd_select_soldiers_filtered(f_name, renderer.selected_soldier_ids, renderer.get_view_world_rect())
			return

	# Switch hero ('²' / section / quoteleft / asciitilde)
	if kev.unicode in [178, 126] or kev.keycode in [KEY_QUOTELEFT, KEY_ASCIITILDE, KEY_SECTION]:
		var new_p: VendettaCharacter = sim.cmd_switch_player(shift)
		if new_p != null:
			renderer.follow_player = true
			renderer.center_on_player()
			vendetta_hud.messages.reset_tracking(sim)
		return

	match kev.keycode:
		KEY_ESCAPE:
			if vendetta_hud.radial_open:
				vendetta_hud.radial_open = false
			elif renderer.pending_build_type >= 0:
				renderer.pending_build_type = -1
			elif p != null and p.has_selection():
				sim.cmd_deselect_cursor_items()
			else:
				vendetta_hud.windows.open_confirmation(0)
		KEY_SPACE:
			vendetta_hud.windows.close_all()
			vendetta_hud.messages.clear()
			vendetta_hud.radial_open = false
		KEY_BACKSPACE:
			vendetta_hud.hud_hidden = not vendetta_hud.hud_hidden
		KEY_B: vendetta_hud.windows.toggle_info_button(0)
		KEY_R: vendetta_hud.windows.toggle_info_button(1)
		KEY_P: vendetta_hud.windows.toggle_info_button(2)
		KEY_T: vendetta_hud.windows.toggle_info_button(3)
		KEY_I: vendetta_hud.windows.toggle_info_button(4)
		KEY_U: vendetta_hud.windows.toggle_info_button(5)
		KEY_TAB: vendetta_hud.windows.toggle_info_button(6)
		KEY_F10: vendetta_hud.windows.toggle_info_button(7)
		KEY_F11:
			if not sim.objectives.is_empty():
				vendetta_hud.windows.toggle_info_button(8)
		KEY_F12: _quick_save()
		KEY_F9: vendetta_hud.messages.show_tip()
		KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8:
			sim.cmd_find_resource(kev.keycode - KEY_F1)
		KEY_G:
			if p != null:
				var cs: VendettaBuilding = sim.get_castle(p.fief_id)
				if cs != null and cs.is_visible():
					p.is_ai = false
					p.go_enter_castle(cs, false)
		KEY_M:
			sim.cmd_enter_own_house(ctrl)
		KEY_ENTER, KEY_KP_ENTER:
			_trigger_contextual_enter(p, ctrl)
		KEY_W: sim.cmd_find_nearest_enemy(0, renderer.selected_soldier_ids)
		KEY_X: sim.cmd_find_nearest_enemy(1, renderer.selected_soldier_ids)
		KEY_C: sim.cmd_find_nearest_enemy(2, renderer.selected_soldier_ids)
		KEY_V: sim.cmd_find_nearest_treasure()
		KEY_A:
			if p != null: p.is_ai = not p.is_ai
		KEY_H:
			if p != null and p.alive: vendetta_hud.windows.open_confirmation(1)
		KEY_S:
			if not renderer.selected_soldier_ids.is_empty():
				sim.cmd_army_order(renderer.selected_soldier_ids, 5, -1, 0, 0)
			elif p != null:
				p.stop_action()
		KEY_F: sim.cmd_toggle_formation()
		KEY_D: _set_army_attitude(0, p)
		KEY_Z: _set_army_attitude(1, p)
		KEY_L: _set_army_attitude(2, p)
		KEY_Q: _set_army_attitude(3, p)
		KEY_K: _set_army_attitude(4, p)
		KEY_PAGEUP:
			if p != null and p.in_own_house:
				var h: VendettaBuilding = sim.get_house(p.id)
				if h != null: sim.cmd_transfer_house_gold(h.gold)
		KEY_PAGEDOWN:
			if p != null and p.in_own_house:
				sim.cmd_transfer_house_gold(-p.gold)
		KEY_DELETE: sim.cmd_demolish_house()
		KEY_HOME:
			renderer.follow_player = true
			renderer.center_on_player()
		KEY_KP_MULTIPLY:
			renderer.set_zoom_level(1.0)
		KEY_KP_ADD:
			renderer.set_zoom_level(renderer.zoom_level + 0.5)
		KEY_KP_SUBTRACT:
			renderer.set_zoom_level(renderer.zoom_level - 0.5)
		KEY_KP_PERIOD:
			if p != null and p.projectile_race >= 0:
				var wp: Vector2 = renderer.screen_to_world(vendetta_hud._mouse_pos)
				p.target_ground_x = wp.x
				p.target_ground_y = wp.y
				p.action = VendettaCharacter.ACTION_ATTACK_GROUND
		KEY_BRACKETLEFT: _speed_mult = maxf(0.5, _speed_mult * 0.5)
		KEY_BRACKETRIGHT: _speed_mult = minf(4.0, _speed_mult * 2.0)


func _set_army_attitude(att: int, p: VendettaCharacter) -> void:
	if not renderer.selected_soldier_ids.is_empty():
		for cid in renderer.selected_soldier_ids:
			var sc: VendettaCharacter = sim.get_character(cid)
			if sc != null: sc.attitude = att
	elif p != null:
		for sc in sim.characters:
			if sc.is_summon and sc.master_id == p.id and sc.alive:
				sc.attitude = att


func _trigger_contextual_enter(p: VendettaCharacter, ctrl: bool) -> void:
	if p == null:
		return
	if p.in_own_castle:
		sim.cmd_claim_emperor()
	elif p.in_own_house or p.in_other_house:
		var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id)
		if h != null and h.service_type > 0:
			sim.cmd_use_service_for(p, h)
	else:
		sim.cmd_interact_at(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5, ctrl)


func _handle_dialogue_key(kev: InputEventKey, p: VendettaCharacter) -> void:
	if kev.keycode == KEY_ESCAPE:
		vendetta_hud.windows.dialogue_open = false
	elif kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER:
		var msg: String = vendetta_hud.windows.dialogue_text.strip_edges()
		vendetta_hud.windows.dialogue_open = false
		vendetta_hud.windows.dialogue_text = ""
		if not msg.is_empty():
			if msg == "/tip":
				vendetta_hud.messages.show_tip()
			elif p != null:
				p.speech_text = msg
				p.speech_timer = 45
	elif kev.keycode == KEY_BACKSPACE:
		if not vendetta_hud.windows.dialogue_text.is_empty():
			vendetta_hud.windows.dialogue_text = vendetta_hud.windows.dialogue_text.left(vendetta_hud.windows.dialogue_text.length() - 1)
	elif kev.unicode >= 32 and kev.unicode != 127:
		vendetta_hud.windows.dialogue_text += char(kev.unicode)
