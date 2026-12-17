class_name VendettaHUD
extends Control
## Faithful 1-for-1 recreation of Vendetta 3.0.0.17 HUD (ClsInterface.cls & Interface1024.ini):
## Auto-hiding left bars, 9 top-right Info toggles, Menu dropdown, Hotbar 1-9, Temp Effects,
## 4 interactive Status Bars, Action line, Radial Right-Click Menu, Yellow Tooltips,
## 18 Custom Cursors + Cursor-Attached Item, Loading Splash, and Victory/Defeat Banner.

signal quit_to_menu_requested()
signal save_world_requested()

const SCREEN_W: float = 1024.0
const SCREEN_H: float = 768.0

var sim: GameSimulation
var renderer: WorldRenderer
var composer: AppearanceComposer = AppearanceComposer.new()
var messages: VendettaMessages = VendettaMessages.new()
var windows: VendettaWindows = VendettaWindows.new()

var hud_hidden: bool = false  # Backspace toggles Interface_PleinEcran
var _mouse_pos: Vector2 = Vector2(512.0, 384.0)
var _cur_cursor: int = 0
var _world_tooltip: String = ""
var _hud_tooltip: String = ""
var _click_effect_pos: Vector2 = Vector2(-100, -100)
var _click_effect_timer: float = 0.0

# Auto-hiding Left Bars slide fractions (0.0 = visible, 1.0 = tucked offscreen)
var _depl_slide: float = 1.0
var _build_slide: float = 1.0
var _depl_hover_idx: int = -1
var _build_hover_idx: int = -1
var _info_hover_idx: int = -1
var _menu_hover_idx: int = -1
var _bar_hover_idx: int = -1

# Radial Right-Click Menu
var radial_open: bool = false
var radial_cat: int = 0  # 0 = Infos (7 buttons), 1 = Build buttons
var radial_center: Vector2 = Vector2.ZERO
var radial_angles: Array[float] = [0.0, 0.0]
var radial_hover_idx: int = -1

# Loading Splash Overlay
var splash_timer: float = 0.0
var _splash_tex: Texture2D = null
var _splash_tip: String = ""

# End Game Banner
var _end_banner_btns_box: HBoxContainer

# Textures
var _tex_cursor: Texture2D
var _tex_infos: Texture2D
var _tex_deplacement: Texture2D
var _tex_menu: Texture2D
var _tex_objets_slot: Texture2D
var _tex_demolir: Texture2D
var _tex_vic_fr: Texture2D
var _tex_vic_en: Texture2D
var _tex_gold: Texture2D
var _cursor_textures: Array[ImageTexture] = []
var _last_hw_cursor: int = -1

var _build_list: Array[int] = []  # index 0 = -1 (Demolish), 1..N = building indices in GameDB.buildings_sorted


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sync_viewport_size()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_sync_viewport_size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_assets()
	_build_end_buttons()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_apply_hw_cursor(0)


func _vp_w() -> float:
	return maxf(640.0, size.x if size.x > 0.0 else get_viewport_rect().size.x)


func _vp_h() -> float:
	return maxf(480.0, size.y if size.y > 0.0 else get_viewport_rect().size.y)


func _sync_viewport_size() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _end_banner_btns_box != null:
		_end_banner_btns_box.position = Vector2((_vp_w() - 300.0) * 0.5, (_vp_h() - 200.0) * 0.4 + 210.0)
	if windows != null and windows.win_pos.size() >= 8:
		windows.clamp_to_viewport()


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _load_assets() -> void:
	windows.init_assets(composer)
	_tex_cursor = composer.get_tex("Curseurs/ArrowCursor")
	_tex_infos = composer.get_tex("Boutons/Infos")
	_tex_deplacement = composer.get_tex("Boutons/Deplacement")
	_tex_menu = composer.get_tex("Boutons/Menu")
	_tex_objets_slot = composer.get_tex("Boutons/Objets")
	_tex_demolir = composer.get_demolish_icon()
	_tex_vic_fr = composer.get_tex("Fenetres/VictoireDefaiteFR")
	_tex_vic_en = composer.get_tex("Fenetres/VictoireDefaiteEN")
	_tex_gold = composer.get_tex("Ressources/Or")

	_cursor_textures.clear()
	if _tex_cursor != null:
		var c_img: Image = _tex_cursor.get_image()
		if c_img != null:
			var n_cur: int = int(c_img.get_width()) / 24
			for ci in range(n_cur):
				var sub: Image = c_img.get_region(Rect2i(ci * 24, 0, 24, mini(24, c_img.get_height())))
				_cursor_textures.append(ImageTexture.create_from_image(sub))

	_build_list = [-1]
	for bi in GameDB.buildings_sorted:
		if bool(GameDB.buildings[bi].get("playable", true)):
			_build_list.append(bi)


func _build_end_buttons() -> void:
	_end_banner_btns_box = HBoxContainer.new()
	_end_banner_btns_box.position = Vector2((_vp_w() - 300.0) * 0.5, (_vp_h() - 200.0) * 0.4 + 210.0)
	_end_banner_btns_box.size = Vector2(300.0, 36.0)
	_end_banner_btns_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_banner_btns_box.add_theme_constant_override("separation", 12)
	_end_banner_btns_box.visible = false
	add_child(_end_banner_btns_box)

	var b_cont := Button.new()
	b_cont.text = "Continuer" if GameDB.lang_idx == 0 else "Continue"
	b_cont.pressed.connect(func() -> void: _end_banner_btns_box.hide())
	_end_banner_btns_box.add_child(b_cont)

	var b_menu := Button.new()
	b_menu.text = "Menu Principal" if GameDB.lang_idx == 0 else "Main Menu"
	b_menu.pressed.connect(func() -> void: quit_to_menu_requested.emit())
	_end_banner_btns_box.add_child(b_menu)


func bind_world(p_sim: GameSimulation, p_renderer: WorldRenderer) -> void:
	sim = p_sim
	renderer = p_renderer
	messages.reset_tracking(sim)
	windows.bind(sim, renderer, messages)
	var load_imgs: Array[String] = GameDB.get_loading_images()
	if not load_imgs.is_empty():
		_splash_tex = composer.get_tex(load_imgs[randi() % load_imgs.size()])
	_splash_tip = GameDB.get_random_tip()
	splash_timer = 1.1 if DisplayServer.get_name() != "headless" else 0.0
	messages.show_tip()
	_end_banner_btns_box.visible = false


func show_end_banner() -> void:
	_end_banner_btns_box.visible = true


func open_radial_at(screen_pos: Vector2, category: int = 0) -> void:
	if radial_open:
		radial_cat = (radial_cat + 1) % 2
	else:
		radial_open = true
		radial_cat = clampi(category, 0, 1)
	radial_center = Vector2(clampf(screen_pos.x, 48.0, _vp_w() - 48.0), clampf(screen_pos.y, 48.0, _vp_h() - 48.0))
	queue_redraw()


func _radial_positions() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if radial_cat == 0:
		var ang_step: float = TAU / 7.0
		for i in range(7):
			var a: float = ang_step * float(i) + radial_angles[0]
			pts.append(Vector2(radial_center.x + cos(a) * 40.0 - 12.0, radial_center.y + sin(a) * 40.0 - 12.0))
	else:
		var ring: int = -1
		var k: int = 0
		var ring_count: int = 7
		for i in range(_build_list.size()):
			if i == 0 or k >= ring_count:
				ring += 1
				k = 0
				ring_count = 7 + 7 * ring
			var a_step: float = TAU / float(ring_count)
			var r_dist: float = 40.0 + 40.0 * float(ring)
			var a: float = a_step * float(k) + radial_angles[1]
			pts.append(Vector2(radial_center.x + cos(a) * r_dist - 14.0, radial_center.y + sin(a) * r_dist - 14.0))
			k += 1
	return pts


func _depl_offset_x(army_selected: bool) -> float:
	return lerp(0.0, -52.0, 0.0 if army_selected else _depl_slide)


func _build_offset_x() -> float:
	return lerp(0.0, -80.0, _build_slide)


func _apply_hw_cursor(cur_idx: int) -> void:
	var idx: int = clampi(cur_idx, 0, maxi(0, _cursor_textures.size() - 1))
	if idx == _last_hw_cursor:
		return
	_last_hw_cursor = idx
	if DisplayServer.get_name() != "headless" and idx < _cursor_textures.size():
		Input.set_custom_mouse_cursor(_cursor_textures[idx], Input.CURSOR_ARROW, Vector2.ZERO)


func _process(delta: float) -> void:
	if get_viewport() != null and DisplayServer.get_name() != "headless":
		_mouse_pos = get_local_mouse_position()
	if splash_timer > 0.0:
		splash_timer = maxf(0.0, splash_timer - delta)
	if _click_effect_timer > 0.0:
		_click_effect_timer = maxf(0.0, _click_effect_timer - delta)
	if sim != null:
		messages.update(delta, sim)
	# Auto-hide slide animation for left bars
	var army_sel: bool = renderer != null and not renderer.selected_soldier_ids.is_empty()
	var want_depl: bool = army_sel or (_mouse_pos.x < 58.0 and _mouse_pos.y < 260.0) or _depl_hover_idx >= 0
	var want_build: bool = (_mouse_pos.x < 86.0 and _mouse_pos.y >= 224.0) or _build_hover_idx >= 0
	_depl_slide = move_toward(_depl_slide, 0.0 if want_depl else 1.0, delta * 5.0)
	_build_slide = move_toward(_build_slide, 0.0 if want_build else 1.0, delta * 5.0)
	_refresh_hover_state()
	_apply_hw_cursor(_cur_cursor)
	queue_redraw()


func _refresh_hover_state() -> void:
	_hud_tooltip = ""
	_world_tooltip = ""
	_depl_hover_idx = -1
	_build_hover_idx = -1
	_info_hover_idx = -1
	_menu_hover_idx = -1
	_bar_hover_idx = -1
	radial_hover_idx = -1

	if sim == null or renderer == null:
		_cur_cursor = 0
		return
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		_cur_cursor = 0
		return

	var alt: bool = Input.is_key_pressed(KEY_ALT)
	var shift: bool = Input.is_key_pressed(KEY_SHIFT)
	var ctrl: bool = Input.is_key_pressed(KEY_CTRL)
	var army_sel: bool = not renderer.selected_soldier_ids.is_empty()

	if windows.confirm_visible:
		_hud_tooltip = windows.update_hover(_mouse_pos, alt, shift)
		_cur_cursor = 0
		return

	if radial_open:
		var pts: Array[Vector2] = _radial_positions()
		var sz: float = 24.0 if radial_cat == 0 else 28.0
		for i in range(pts.size()):
			if Rect2(pts[i], Vector2(sz, sz)).has_point(_mouse_pos):
				radial_hover_idx = i
				_hud_tooltip = _get_info_tooltip(i) if radial_cat == 0 else _get_build_tooltip(i, p)
				_cur_cursor = 0
				return
		_cur_cursor = 0
		return

	# Check HUD widgets first (top -> bottom priority matching ClsInterface.Interieur_Boutons)
	if not hud_hidden:
		# Menu dropdown when Btn 7 (Menu/Pause) is ON
		if windows.info_btn_on[7]:
			var m_start: int = 1 if not sim.campaign.mission_id.is_empty() else 0
			for mi in range(m_start, 2):
				var mp := Vector2(_vp_w() - 346.0, 24.0 + float((mi - m_start) * 32))
				if Rect2(mp, Vector2(32, 32)).has_point(_mouse_pos):
					_menu_hover_idx = mi
					_hud_tooltip = GameDB.menu_tooltips[mi] if mi < GameDB.menu_tooltips.size() else ""
					_cur_cursor = 0
					return
		# 9 Top-right Info buttons
		for ii in range(9):
			if ii == 8 and sim.objectives.is_empty():
				continue
			var ip := Vector2((_vp_w() - 136.0) - float(ii * 30), 0.0)
			if Rect2(ip, Vector2(24, 24)).has_point(_mouse_pos):
				_info_hover_idx = ii
				_hud_tooltip = _get_info_tooltip(ii)
				_cur_cursor = 0
				return

	# Open Bitmap Windows
	var win_tt: String = windows.update_hover(_mouse_pos, alt, shift)
	if _is_point_in_any_window(_mouse_pos):
		_hud_tooltip = win_tt
		_cur_cursor = 15 if _is_point_in_map_rect(_mouse_pos) else 0
		return

	if not hud_hidden:
		# Build Bar (left mid)
		var bx_off: float = _build_offset_x()
		for bi in range(_build_list.size()):
			var col: int = bi % 3
			var row: int = bi / 3
			var bp := Vector2(bx_off + float(col * 28), 232.0 + float(row * 28))
			if Rect2(bp, Vector2(28, 28)).has_point(_mouse_pos):
				_build_hover_idx = bi
				_hud_tooltip = _get_build_tooltip(bi, p)
				_cur_cursor = 0
				return
		# Deplacement Bar (left top)
		var dx_off: float = _depl_offset_x(army_sel)
		for di in range(18):
			if not _is_depl_btn_visible(di, p): continue
			var col: int = di % 2
			var row: int = di / 2
			var dp := Vector2(dx_off + float(col * 28), float(row * 28))
			if Rect2(dp, Vector2(28, 28)).has_point(_mouse_pos):
				_depl_hover_idx = di
				_hud_tooltip = _get_depl_tooltip(di, p)
				_cur_cursor = 0
				return
		if p.soldiers_count > 0 and army_sel:
			for oi in range(5):
				var op := Vector2(56.0, 112.0 + float(oi * 28))
				if Rect2(op, Vector2(28, 28)).has_point(_mouse_pos):
					_depl_hover_idx = 18 + oi
					_hud_tooltip = _get_depl_tooltip(18 + oi, p)
					_cur_cursor = 0
					return
		# Hotbar 1-9
		var page: int = 1 if alt else (2 if shift else 0)
		for hi in range(9):
			var hp := Vector2(56.0 + float(hi * 32), 0.0)
			if Rect2(hp, Vector2(32, 32)).has_point(_mouse_pos):
				var slot_num: int = hi + 1 + page * 9
				var pref: String = "Alt+" if alt else ("Maj+" if shift else "")
				var tt: String = "%s(%s%d)" % [GameDB.tr_iface("BoutonRaccourciObjetEtiquette", "Equiper Objets "), pref, hi + 1]
				for o_k in p.obj_hotkeys.keys():
					if int(p.obj_hotkeys[o_k]) == slot_num:
						var o_idx: int = int(o_k)
						var mark: String = "" if p.count_item_owned(o_idx) > 0 else "&"
						tt += "\n%s- %s" % [mark, str(GameDB.objects[o_idx].get("name", ""))]
				_hud_tooltip = tt
				_cur_cursor = 0
				return
		# Temp effects strip
		for ti in range(p.temp_effects.size()):
			var tp := Vector2(56.0 + float((9 + ti) * 32), 0.0)
			if Rect2(tp, Vector2(32, 32)).has_point(_mouse_pos):
				var te: Dictionary = p.temp_effects[ti]
				var oi: int = int(te["obj_idx"])
				var onm: String = str(GameDB.objects[oi].get("name", "")) if oi >= 0 and oi < GameDB.objects.size() else ""
				_hud_tooltip = "%s (%ds)" % [onm, int(te["duration"])]
				_cur_cursor = 0
				return
		# 4 Bottom-Left Status Bars
		var by0: float = _vp_h() - 77.0
		var bar_ys: Array[float] = [by0, by0 + 18.0, by0 + 36.0, by0 + 54.0]
		var bar_cur: Array[float] = [p.hp, p.energy, p.magic, p.morale]
		var bar_max: Array[int] = [p.bonus_max_hp, p.bonus_max_energy, p.bonus_max_magic, p.bonus_max_morale]
		for si in range(4):
			var br := Rect2(7.0, bar_ys[si], 136.0, 16.0)
			if br.has_point(_mouse_pos):
				_bar_hover_idx = si
				var thr_x: float = 7.0 + 136.0 * p.auto_restore_thresholds[si]
				if p.auto_restore[si] and absf(_mouse_pos.x - thr_x) <= 6.0:
					_hud_tooltip = "%s->%d / %d (%d%%)%s" % [
						GameDB.tr_iface("BarresStatutSeuilMessage1", "Auto restauration à\n"),
						int(float(bar_max[si]) * p.auto_restore_thresholds[si]),
						bar_max[si],
						int(round(p.auto_restore_thresholds[si] * 100.0)),
						GameDB.tr_iface("BarresStatutSeuilMessage2", "\n(Roulette souris)"),
					]
				else:
					_hud_tooltip = "%.2f / %d" % [bar_cur[si], bar_max[si]]
				_cur_cursor = 0
				return

	# World Hover & Context Cursor 0..17
	var wpos: Vector2 = renderer.screen_to_world(_mouse_pos)
	var ct: Dictionary = renderer.compute_cursor_target(wpos, ctrl, army_sel)
	_cur_cursor = int(ct.get("cursor", 0))
	_world_tooltip = str(ct.get("tooltip", ""))


func _is_point_in_any_window(pt: Vector2) -> bool:
	for wi in windows._visible_order():
		if Rect2(windows.win_pos[wi], Vector2(VendettaWindows.WIN_W, VendettaWindows.WIN_H)).has_point(pt):
			return true
	return false


func _is_point_in_map_rect(pt: Vector2) -> bool:
	if not windows.is_window_visible(6):
		return false
	var wp: Vector2 = windows.win_pos[6]
	return Rect2(wp + Vector2(16, 54), Vector2(288, 288)).has_point(pt)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_pos = mm.position
		windows.handle_mouse_motion(_mouse_pos)
		if renderer != null and (renderer._is_box_selecting or renderer._is_dragging_cam or (not _is_point_in_any_window(_mouse_pos) and not radial_open and not windows.confirm_visible)):
			renderer.handle_world_input(mm)
		accept_event()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		_mouse_pos = mb.position
		var ctrl: bool = mb.ctrl_pressed or Input.is_key_pressed(KEY_CTRL)
		var shift: bool = mb.shift_pressed or Input.is_key_pressed(KEY_SHIFT)
		var alt: bool = mb.alt_pressed or Input.is_key_pressed(KEY_ALT)

		if not mb.pressed and renderer != null and ((mb.button_index == MOUSE_BUTTON_LEFT and renderer._is_box_selecting) or (mb.button_index == MOUSE_BUTTON_RIGHT and renderer._is_dragging_cam)):
			renderer.handle_world_input(mb)
			accept_event()
			return

		if splash_timer > 0.0 and mb.pressed:
			splash_timer = 0.0
			accept_event()
			return

		# Mouse wheel
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var z_dir: int = 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if radial_open:
				radial_angles[radial_cat] = fmod(radial_angles[radial_cat] + 1.57 * float(z_dir) + TAU, TAU)
				accept_event()
				return
			if windows.handle_mouse_wheel(_mouse_pos, z_dir):
				accept_event()
				return
			if _bar_hover_idx >= 0 and sim != null:
				var p: VendettaCharacter = sim.get_player()
				if p != null:
					p.auto_restore[_bar_hover_idx] = true
					p.auto_restore_thresholds[_bar_hover_idx] = clampf(p.auto_restore_thresholds[_bar_hover_idx] + float(z_dir) * 0.025, 0.0, 1.0)
				accept_event()
				return
			if renderer != null:
				renderer.handle_world_input(mb)
			accept_event()
			return

		# Radial menu clicks
		if radial_open:
			if mb.pressed:
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					radial_cat = (radial_cat + 1) % 2
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					_execute_radial_click()
					radial_open = false
			accept_event()
			return

		# Windows / Confirmation modal clicks
		var w_res: Dictionary = windows.handle_mouse_button(_mouse_pos, mb.button_index, mb.pressed, ctrl, shift)
		if bool(w_res.get("consumed", false)):
			if str(w_res.get("action", "")) == "quit":
				quit_to_menu_requested.emit()
			accept_event()
			return

		# Fixed HUD buttons
		if not hud_hidden and _handle_hud_button_input(mb, ctrl, shift, alt):
			accept_event()
			return

		# Forward to WorldRenderer
		if renderer != null:
			renderer.handle_world_input(mb)
		accept_event()


func _execute_radial_click() -> void:
	if radial_hover_idx < 0:
		return
	_spawn_click_fx(_mouse_pos)
	if radial_cat == 0:
		windows.toggle_info_button(radial_hover_idx)
	else:
		_trigger_build_btn(radial_hover_idx, MOUSE_BUTTON_LEFT, Input.is_key_pressed(KEY_CTRL))


func _handle_hud_button_input(mb: InputEventMouseButton, ctrl: bool, shift: bool, alt: bool) -> bool:
	if sim == null or renderer == null:
		return false
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return false

	# Menu dropdown
	if windows.info_btn_on[7]:
		var m_start: int = 1 if not sim.campaign.mission_id.is_empty() else 0
		for mi in range(m_start, 2):
			if Rect2(_vp_w() - 346.0, 24.0 + float((mi - m_start) * 32), 32.0, 32.0).has_point(mb.position):
				if mb.pressed:
					_spawn_click_fx(mb.position)
					if mi == 0:
						save_world_requested.emit()
					else:
						windows.open_confirmation(0)
				return true

	# 9 Top-Right Info toggles
	for ii in range(9):
		if ii == 8 and sim.objectives.is_empty(): continue
		if Rect2((_vp_w() - 136.0) - float(ii * 30), 0.0, 24.0, 24.0).has_point(mb.position):
			if mb.pressed:
				_spawn_click_fx(mb.position)
				windows.toggle_info_button(ii)
			return true

	# Build Bar
	var bx_off: float = _build_offset_x()
	for bi in range(_build_list.size()):
		var col: int = bi % 3
		var row: int = bi / 3
		if Rect2(bx_off + float(col * 28), 232.0 + float(row * 28), 28.0, 28.0).has_point(mb.position):
			if mb.pressed:
				_trigger_build_btn(bi, mb.button_index, ctrl)
			return true

	# Movement Bar
	var army_sel: bool = not renderer.selected_soldier_ids.is_empty()
	var dx_off: float = _depl_offset_x(army_sel)
	for di in range(18):
		if not _is_depl_btn_visible(di, p): continue
		var col: int = di % 2
		var row: int = di / 2
		if Rect2(dx_off + float(col * 28), float(row * 28), 28.0, 28.0).has_point(mb.position):
			if mb.pressed:
				_trigger_depl_btn(di, mb.button_index, ctrl, p)
			return true
	if p.soldiers_count > 0 and army_sel:
		for oi in range(5):
			if Rect2(56.0, 112.0 + float(oi * 28), 28.0, 28.0).has_point(mb.position):
				if mb.pressed:
					_trigger_depl_btn(18 + oi, mb.button_index, ctrl, p)
				return true

	# Hotbar 1-9
	var page: int = 1 if alt else (2 if shift else 0)
	for hi in range(9):
		if Rect2(56.0 + float(hi * 32), 0.0, 32.0, 32.0).has_point(mb.position):
			if mb.pressed:
				_spawn_click_fx(mb.position)
				var slot_num: int = hi + 1 + page * 9
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					for ok in p.obj_hotkeys.keys().duplicate():
						if int(p.obj_hotkeys[ok]) == slot_num:
							p.set_obj_hotkey(int(ok), 0)
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					if p.selected_obj_idx >= 0:
						p.set_obj_hotkey(p.selected_obj_idx, slot_num)
						sim.cmd_deselect_cursor_items()
					else:
						p.trigger_obj_hotkey(slot_num, sim)
			return true

	# Temp effects strip
	for ti in range(p.temp_effects.size()):
		if Rect2(56.0 + float((9 + ti) * 32), 0.0, 32.0, 32.0).has_point(mb.position):
			if mb.pressed:
				_spawn_click_fx(mb.position)
				var te: Dictionary = p.temp_effects[ti]
				var oi: int = int(te["obj_idx"])
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					if oi >= 0 and oi < GameDB.objects.size() and not bool(GameDB.objects[oi].get("unremovable_effect", false)):
						p.temp_effects.remove_at(ti)
						p.recalculate_bonuses()
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					var s_idx: int = p.find_inventory_slot(oi)
					if s_idx >= 0:
						sim.combat.use_object(p, s_idx, sim)
			return true

	# Status Bars 0..3
	var by0: float = _vp_h() - 77.0
	var bar_ys: Array[float] = [by0, by0 + 18.0, by0 + 36.0, by0 + 54.0]
	for si in range(4):
		if Rect2(7.0, bar_ys[si], 136.0, 16.0).has_point(mb.position):
			if mb.pressed:
				_spawn_click_fx(mb.position)
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					p.auto_restore[si] = not p.auto_restore[si]
				elif mb.button_index == MOUSE_BUTTON_LEFT and p.alive:
					p.eat_for_stat(si)
			return true

	return false


func _trigger_build_btn(bi: int, btn: int, ctrl: bool) -> void:
	if sim == null or renderer == null or bi < 0 or bi >= _build_list.size():
		return
	_spawn_click_fx(_mouse_pos)
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	if bi == 0:
		if btn == MOUSE_BUTTON_LEFT:
			sim.cmd_demolish_house()
		return
	var b_type: int = _build_list[bi]
	if btn == MOUSE_BUTTON_RIGHT:
		sim.cmd_find_ally_building(b_type, ctrl)
	elif btn == MOUSE_BUTTON_LEFT and _can_build(p, b_type):
		renderer.pending_build_type = b_type


func _trigger_depl_btn(di: int, btn: int, ctrl: bool, p: VendettaCharacter) -> void:
	_spawn_click_fx(_mouse_pos)
	var army_sel: bool = renderer != null and not renderer.selected_soldier_ids.is_empty()
	match di:
		0:
			var cs: VendettaBuilding = sim.get_castle(p.fief_id)
			if cs != null and cs.is_visible():
				p.is_ai = false
				p.go_enter_castle(cs, false)
		1:
			sim.cmd_enter_own_house(ctrl)
		2, 3, 4, 5, 6, 7, 8, 9:
			sim.cmd_find_resource(di - 2)
		10, 11, 12:
			sim.cmd_find_nearest_enemy(di - 10, renderer.selected_soldier_ids if army_sel else [])
		13:
			sim.cmd_find_nearest_treasure()
		14:
			p.is_ai = not p.is_ai
		15:
			if p.alive: windows.open_confirmation(1)
		16:
			if btn == MOUSE_BUTTON_RIGHT:
				for cid in renderer.selected_soldier_ids:
					var sc: VendettaCharacter = sim.get_character(cid)
					if sc != null: sc.stop_action()
			else:
				if army_sel:
					sim.cmd_army_order(renderer.selected_soldier_ids, 5, -1, 0, 0)
				else:
					p.stop_action()
		17:
			sim.cmd_toggle_formation()
		18, 19, 20, 21, 22:
			var att: int = di - 18
			if army_sel:
				for cid in renderer.selected_soldier_ids:
					var sc: VendettaCharacter = sim.get_character(cid)
					if sc != null: sc.attitude = att
			else:
				for sc in sim.characters:
					if sc.is_summon and sc.master_id == p.id and sc.alive:
						sc.attitude = att


func _spawn_click_fx(pos: Vector2) -> void:
	_click_effect_pos = pos
	_click_effect_timer = 0.18
	if sim != null:
		sim.sfx_requested.emit(GameDB.get_click_sound())


func _is_depl_btn_visible(di: int, p: VendettaCharacter) -> bool:
	if di == 0:
		var cs: VendettaBuilding = sim.get_castle(p.fief_id)
		return cs != null and cs.is_visible()
	elif di == 1:
		var h: VendettaBuilding = sim.get_house(p.id)
		return h != null and h.is_visible()
	return true


func _can_build(p: VendettaCharacter, b_type: int) -> bool:
	if not p.alive or b_type < 0 or b_type >= GameDB.buildings.size():
		return false
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var age_idx: int = f.age if f != null else 0
	var bd: Dictionary = GameDB.buildings[b_type]
	if int(bd.get("age", 1)) - 1 > age_idx: return false
	if bool(bd.get("emperor_only", false)) and not p.emperor: return false
	if p.gold < float(bd.get("price_gold", 0)): return false
	var pr: Dictionary = bd.get("price_resources", {})
	for rk in pr.keys():
		if p.get_resource(int(rk)) < float(pr[rk]):
			return false
	return true


func _get_info_tooltip(ii: int) -> String:
	if ii >= 0 and ii < GameDB.infos_tooltips.size():
		return GameDB.infos_tooltips[ii]
	return ""


func _get_depl_tooltip(di: int, p: VendettaCharacter) -> String:
	var base: String = GameDB.deplacement_tooltips[di] if di >= 0 and di < GameDB.deplacement_tooltips.size() else ""
	if di >= 2 and di <= 9 and p != null:
		var tr_idx: int = di - 2
		var r_type: int = int(GameDB.terrain_resources[tr_idx].get("resource_type", tr_idx)) if tr_idx < GameDB.terrain_resources.size() else tr_idx
		if r_type >= 0 and r_type < GameDB.resources.size():
			base += "\n%s : %d / %d" % [str(GameDB.resources[r_type].get("name", "")), int(p.get_resource(r_type)), int(p.max_resources())]
	return base


func _get_build_tooltip(bi: int, p: VendettaCharacter) -> String:
	if bi == 0:
		return GameDB.tr_iface("BoutonDemolirEtiquette", "Démolir maison (Suppr)")
	var b_type: int = _build_list[bi]
	var bd: Dictionary = GameDB.buildings[b_type]
	var lines: Array[String] = [str(bd.get("name", ""))]
	var desc: String = str(bd.get("description", "")).strip_edges()
	if not desc.is_empty(): lines.append(desc)
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var age_idx: int = f.age if f != null else 0
	var req_age: int = int(bd.get("age", 1)) - 1
	if req_age > age_idx and req_age < GameDB.fief_ages.size():
		lines.append("&(%s)" % str(GameDB.fief_ages[req_age].get("name", "")))
	var pg: int = int(bd.get("price_gold", 0))
	if pg > 0:
		var pref: String = "&" if p.gold < float(pg) else ""
		lines.append("%s%d %s" % [pref, pg, GameDB.tr_ui("EtiquetteArgent", "argent")])
	var pr: Dictionary = bd.get("price_resources", {})
	for rk in pr.keys():
		var ri: int = int(rk)
		var req: int = int(pr[rk])
		var have: float = p.get_resource(ri)
		var pref: String = "&" if have < float(req) else ""
		lines.append("%s(%d %s)" % [pref, req, str(GameDB.resources[ri].get("name", "")).to_lower()])
	return "\n".join(lines)


# ---------- Main HUD Draw Pass ----------
func _draw() -> void:
	if sim == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	var font: Font = ThemeDB.fallback_font
	var army_sel: bool = renderer != null and not renderer.selected_soldier_ids.is_empty()

	# 1. Floating messages (ClsJeuMessages)
	messages.draw(self, font)

	# 2. Permanent HUD strips (unless Backspace fullscreen toggle)
	if not hud_hidden:
		_draw_status_bars_and_action(font, p)
		_draw_stats_bottom_right(font, p)
		_draw_age_and_fps(font, p)
		_draw_hotbar_and_temp_effects(font, p)
		_draw_deplacement_bar(font, p, army_sel)
		_draw_build_bar(p)
		_draw_info_and_menu_buttons()

	# 3. Draggable 320x368 Bitmap Windows + Confirmation + Dialogue
	windows.draw_all(self, font)

	# 4. Radial Right-Click Menu
	if radial_open:
		_draw_radial_menu(p)

	# 5. End-game Victory / Defeat Banner
	if sim.victory or sim.defeat:
		var b_tex: Texture2D = _tex_vic_fr if GameDB.lang_idx == 0 else _tex_vic_en
		if b_tex != null:
			var sy: float = 0.0 if sim.victory else 200.0
			draw_texture_rect_region(b_tex, Rect2((_vp_w() - 320.0) * 0.5, (_vp_h() - 200.0) * 0.4, 320.0, 200.0), Rect2(0.0, sy, 320.0, 200.0))

	# 6. Click feedback ring
	if _click_effect_timer > 0.0:
		draw_arc(_click_effect_pos, 10.0 * (1.0 - _click_effect_timer / 0.18), 0.0, TAU, 16, Color(1, 1, 1, _click_effect_timer / 0.18), 1.5)

	# 7. Yellow Tooltip Box (#FFFFC0)
	var tt: String = _hud_tooltip if not _hud_tooltip.is_empty() else _world_tooltip
	if not tt.is_empty() and windows.dragging_win_idx < 0:
		_draw_tooltip_box(font, tt, _mouse_pos + Vector2(24.0, 20.0))

	# 8. Cursor-Attached Selection (ObjetSelectionne) + 18 Custom Cursors (ArrowCursor.png)
	_draw_cursor_and_attached_item(font, p)

	# 9. In-Game Loading Splash Overlay (Chargement/*.png + Tip)
	if splash_timer > 0.0:
		var vw: float = _vp_w()
		var vh: float = _vp_h()
		var a: float = clampf(splash_timer * 2.5, 0.0, 1.0)
		draw_rect(Rect2(0, 0, vw, vh), Color(0, 0, 0, a), true)
		var sx: float = (vw - 640.0) * 0.5
		var sy_img: float = maxf(16.0, (vh - 480.0) * 0.35)
		if _splash_tex != null:
			draw_texture_rect(_splash_tex, Rect2(sx, sy_img, 640.0, 480.0), false, Color(1, 1, 1, a))
		if not _splash_tip.is_empty():
			var tip_w: float = minf(784.0, vw - 32.0)
			draw_string(font, Vector2((vw - tip_w) * 0.5, minf(vh - 32.0, sy_img + 520.0)), _splash_tip, HORIZONTAL_ALIGNMENT_CENTER, int(tip_w), 14, Color(1, 0.95, 0.8, a))


func _draw_status_bars_and_action(font: Font, p: VendettaCharacter) -> void:
	var labels: Array[String] = [
		GameDB.tr_ui("EtiquetteVie", "Vie") + " :",
		GameDB.tr_ui("EtiquetteEnergie", "Énergie") + " :",
		GameDB.tr_ui("EtiquetteMagie", "Magie") + " :",
		GameDB.tr_ui("EtiquetteMoral", "Moral") + " :",
	]
	var cur_v: Array[float] = [p.hp, p.energy, p.magic, p.morale]
	var max_v: Array[int] = [p.bonus_max_hp, p.bonus_max_energy, p.bonus_max_magic, p.bonus_max_morale]
	var pools: Array[float] = [p.hp_regen_pool, p.energy_regen_pool, p.magic_regen_pool, p.morale_regen_pool]
	var by0: float = _vp_h() - 77.0
	var ys: Array[float] = [by0, by0 + 18.0, by0 + 36.0, by0 + 54.0]
	for si in range(4):
		var bx: float = 7.0
		var by: float = ys[si]
		var bw: float = 136.0
		var bh: float = 16.0
		var mv: float = float(maxi(1, max_v[si]))
		var cv: float = clampf(cur_v[si], 0.0, mv)
		var r1: float = cv / mv
		var r2: float = clampf((cv + pools[si]) / mv, r1, 1.0)
		var col: Color = Color(0.1, 0.72, 0.18) if r1 > 0.5 else (Color(0.92, 0.55, 0.05) if r1 > 0.25 else (Color(0.88, 0.12, 0.12) if r1 > 0.1 else Color(0.5, 0.04, 0.04)))
		draw_rect(Rect2(bx, by, bw, bh), Color.BLACK, true)
		if r2 > r1:
			draw_rect(Rect2(bx, by, bw * r2, bh), col.lightened(0.3), true)
		draw_rect(Rect2(bx, by, bw * r1, bh), col, true)
		var border_col: Color = Color(1.0, 0.5, 0.0) if p.auto_restore[si] else Color(0.75, 0.75, 0.75)
		draw_rect(Rect2(bx - 1, by - 1, bw + 2, bh + 2), border_col, false, 1.0)
		if p.auto_restore[si]:
			var tx: float = bx + bw * p.auto_restore_thresholds[si]
			draw_rect(Rect2(tx, by, 2.0, bh), border_col, true)
		draw_string(font, Vector2(10.0, by + 12.0), labels[si], HORIZONTAL_ALIGNMENT_LEFT, 90, 11, Color.WHITE)
		draw_string(font, Vector2(44.0, by + 12.0), "%d / %d" % [int(cv), int(mv)], HORIZONTAL_ALIGNMENT_RIGHT, 96, 10, Color.WHITE)

	draw_string(font, Vector2(152.0, _vp_h() - 11.0), p.get_action_status_text(sim), HORIZONTAL_ALIGNMENT_LEFT, 480, 12, Color.WHITE)


func _draw_stats_bottom_right(font: Font, p: VendettaCharacter) -> void:
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var cit_str: String = ("%d/%d" % [maxi(0, f.citizen_count - f.dead_count), f.citizen_count]) if f != null else ""
	var lives_str: String = "∞" if p.resurrection_lives < 0 else str(p.resurrection_lives)
	var mins: int = int(sim.elapsed_seconds) / 60
	var secs: int = int(sim.elapsed_seconds) % 60
	draw_string(font, Vector2(_vp_w() - 208.0, _vp_h() - 11.0), "Frags:%d Vies:%s Pop:%s %02d:%02d" % [p.kills_chars, lives_str, cit_str, mins, secs], HORIZONTAL_ALIGNMENT_LEFT, 204, 11, Color.WHITE)


func _draw_age_and_fps(font: Font, p: VendettaCharacter) -> void:
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	if f != null and f.age >= 0 and f.age < GameDB.fief_ages.size():
		draw_string(font, Vector2(_vp_w() * 0.5 + 16.0, 14.0), str(GameDB.fief_ages[f.age].get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 160, 12, Color(0.55, 0.55, 0.55))
	draw_string(font, Vector2(_vp_w() - 84.0, 14.0), "%s%d" % [GameDB.tr_iface("FPSMessage", "FPS : "), int(Engine.get_frames_per_second())], HORIZONTAL_ALIGNMENT_LEFT, 80, 11, Color.WHITE)


func _draw_hotbar_and_temp_effects(font: Font, p: VendettaCharacter) -> void:
	var page: int = 1 if Input.is_key_pressed(KEY_ALT) else (2 if Input.is_key_pressed(KEY_SHIFT) else 0)
	for hi in range(9):
		var pos := Vector2(56.0 + float(hi * 32), 0.0)
		var slot_num: int = hi + 1 + page * 9
		var has_equipped: bool = false
		var disp_oi: int = -1
		var msg: String = ""
		for ok in p.obj_hotkeys.keys():
			if int(p.obj_hotkeys[ok]) == slot_num:
				var oi: int = int(ok)
				if p.equipped.has(oi):
					has_equipped = true
					disp_oi = oi
					break
				elif disp_oi < 0 and p.find_inventory_slot(oi) >= 0:
					disp_oi = oi
		VendettaWindows._draw_sprite(self, _tex_objets_slot, pos, hi, page * 2 + (1 if has_equipped else 0), 32, 32, 0.85)
		if disp_oi >= 0:
			var itex: Texture2D = composer.get_item_icon(disp_oi)
			if itex != null:
				draw_texture_rect(itex, Rect2(pos, Vector2(32, 32)), false)
			var cnt: int = p.count_item_owned(disp_oi)
			if cnt > 1 and bool(GameDB.objects[disp_oi].get("usable", false)):
				msg = "x%d" % cnt
			if has_equipped:
				var cat: int = int(GameDB.objects[disp_oi].get("category", 0))
				if cat == 0 or cat == 1:
					if p.attack < float(p.bonus_max_attack):
						draw_rect(Rect2(pos.x, pos.y + 22.0, 32.0 * (p.attack / maxf(1.0, float(p.bonus_max_attack))), 4.0), Color.RED, true)
					if p.defense < float(p.bonus_max_defense):
						draw_rect(Rect2(pos.x, pos.y + 27.0, 32.0 * (p.defense / maxf(1.0, float(p.bonus_max_defense))), 4.0), Color(0.2, 0.5, 1.0), true)
			if not msg.is_empty():
				draw_string(font, pos + Vector2(3, 28), msg, HORIZONTAL_ALIGNMENT_LEFT, 28, 9, Color.WHITE)

	for ti in range(p.temp_effects.size()):
		var te: Dictionary = p.temp_effects[ti]
		var pos := Vector2(56.0 + float((9 + ti) * 32), 0.0)
		var oi: int = int(te["obj_idx"])
		var dur: int = int(te["duration"])
		var max_d: int = maxi(1, int(te["max_duration"]))
		var a: float = (cos(float(Time.get_ticks_msec()) * 0.012) + 1.0) * 0.5 if (dur >= 0 and dur < 5 and p.alive) else 1.0
		var itex: Texture2D = composer.get_item_icon(oi)
		if itex != null:
			draw_texture_rect(itex, Rect2(pos, Vector2(32, 32)), false, Color(1, 1, 1, a))
		if dur > 0:
			draw_rect(Rect2(pos.x + 2.0, pos.y + 25.0, 28.0 * clampf(float(dur) / float(max_d), 0.0, 1.0), 4.0), Color.WHITE, true)


func _draw_deplacement_bar(font: Font, p: VendettaCharacter, army_sel: bool) -> void:
	var dx_off: float = _depl_offset_x(army_sel)
	for di in range(18):
		if not _is_depl_btn_visible(di, p): continue
		var pos := Vector2(dx_off + float((di % 2) * 28), float((di / 2) * 28))
		var row: int = 1 if (di == 14 and p.is_ai) else (p.formation if di == 17 else (1 if di == _depl_hover_idx else 0))
		VendettaWindows._draw_sprite(self, _tex_deplacement, pos, di, row, 28, 28)
	if p.soldiers_count > 0:
		if army_sel:
			for oi in range(5):
				VendettaWindows._draw_sprite(self, _tex_deplacement, Vector2(56.0, 112.0 + float(oi * 28)), 18 + oi, 1 if (18 + oi) == _depl_hover_idx else 0, 28, 28)
		if dx_off > -10.0:
			draw_string(font, Vector2(56.0 + dx_off, 96.0), "Nb:%d" % p.soldiers_count, HORIZONTAL_ALIGNMENT_LEFT, 48, 10, Color.WHITE)


func _draw_build_bar(p: VendettaCharacter) -> void:
	var bx_off: float = _build_offset_x()
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var age_idx: int = f.age if f != null else 0
	for bi in range(_build_list.size()):
		var pos := Vector2(bx_off + float((bi % 3) * 28), 232.0 + float((bi / 3) * 28))
		if bi == 0:
			var own_h: VendettaBuilding = sim.get_house(p.id)
			var can_dem: bool = (own_h != null and own_h.is_visible()) or p.in_other_house
			VendettaWindows._draw_sprite(self, _tex_demolir, pos, 0, 1 if can_dem else 0, 28, 28)
		else:
			var b_type: int = _build_list[bi]
			var row: int = 2 if int(GameDB.buildings[b_type].get("age", 1)) - 1 > age_idx else (1 if _can_build(p, b_type) else 0)
			VendettaWindows._draw_sprite(self, composer.get_building_icon(b_type), pos, 0, row, 28, 28)


func _draw_info_and_menu_buttons() -> void:
	for ii in range(9):
		if ii == 8 and sim.objectives.is_empty(): continue
		var pos := Vector2((_vp_w() - 136.0) - float(ii * 30), 0.0)
		var row: int = 1 if windows.info_btn_on[ii] else 0
		VendettaWindows._draw_sprite(self, _tex_infos, pos, ii, row, 24, 24, 0.9)
	if windows.info_btn_on[7]:
		var m_start: int = 1 if not sim.campaign.mission_id.is_empty() else 0
		for mi in range(m_start, 2):
			var mp := Vector2(_vp_w() - 346.0, 24.0 + float((mi - m_start) * 32))
			VendettaWindows._draw_sprite(self, _tex_menu, mp, mi, 1 if mi == _menu_hover_idx else 0, 32, 32)


func _draw_radial_menu(p: VendettaCharacter) -> void:
	var pts: Array[Vector2] = _radial_positions()
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var age_idx: int = f.age if f != null else 0
	for i in range(pts.size()):
		if radial_cat == 0:
			VendettaWindows._draw_sprite(self, _tex_infos, pts[i], i, 1 if windows.info_btn_on[i] else 0, 24, 24)
			if i == radial_hover_idx:
				draw_rect(Rect2(pts[i] - Vector2(1, 1), Vector2(26, 26)), Color.WHITE, false, 1.5)
		else:
			if i == 0:
				var own_h: VendettaBuilding = sim.get_house(p.id)
				VendettaWindows._draw_sprite(self, _tex_demolir, pts[i], 0, 1 if (own_h != null and own_h.is_visible()) else 0, 28, 28)
			else:
				var b_type: int = _build_list[i]
				var row: int = 2 if int(GameDB.buildings[b_type].get("age", 1)) - 1 > age_idx else (1 if _can_build(p, b_type) else 0)
				VendettaWindows._draw_sprite(self, composer.get_building_icon(b_type), pts[i], 0, row, 28, 28)
			if i == radial_hover_idx:
				draw_rect(Rect2(pts[i] - Vector2(1, 1), Vector2(30, 30)), Color.WHITE, false, 1.5)
	draw_circle(radial_center, 3.0, Color.WHITE)
	draw_line(radial_center, _mouse_pos, Color.WHITE, 2.5)


func _draw_tooltip_box(font: Font, raw_txt: String, origin: Vector2) -> void:
	var lines: PackedStringArray = raw_txt.split("\n")
	var max_w: float = 0.0
	for ln in lines:
		var clean: String = ln.substr(1) if ln.begins_with("&") else ln
		max_w = maxf(max_w, font.get_string_size(clean, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	var bw: float = max_w + 12.0
	var bh: float = float(lines.size() * 14 + 8)
	var rx: float = clampf(origin.x, 2.0, _vp_w() - bw - 2.0)
	var ry: float = clampf(origin.y, 2.0, _vp_h() - bh - 2.0)
	draw_rect(Rect2(rx, ry, bw, bh), Color(1.0, 1.0, 0.75, 0.96), true)
	draw_rect(Rect2(rx, ry, bw, bh), Color.BLACK, false, 2.0)
	for i in range(lines.size()):
		var ln: String = lines[i]
		var is_red: bool = ln.begins_with("&")
		var clean: String = ln.substr(1) if is_red else ln
		draw_string(font, Vector2(rx + 6.0, ry + 14.0 + float(i * 14)), clean, HORIZONTAL_ALIGNMENT_LEFT, int(bw - 8.0), 11, Color(0.8, 0.0, 0.0) if is_red else Color.BLACK)


func _draw_cursor_and_attached_item(font: Font, p: VendettaCharacter) -> void:
	var cur_pos: Vector2 = _mouse_pos + Vector2(14.0, 14.0)
	if p.selected_obj_idx >= 0:
		var itex: Texture2D = composer.get_item_icon(p.selected_obj_idx)
		if itex != null:
			draw_texture_rect(itex, Rect2(cur_pos, Vector2(28, 28)), false)
	elif p.selected_gold > 0.0:
		if _tex_gold != null:
			draw_texture_rect(_tex_gold, Rect2(cur_pos, Vector2(24, 24)), false)
		draw_string(font, cur_pos + Vector2(14, 24), "%d$" % int(p.selected_gold), HORIZONTAL_ALIGNMENT_LEFT, 48, 10, Color.YELLOW)
	elif not p.selected_resources.is_empty():
		var first_ri: int = int(p.selected_resources.keys()[0])
		var rtex: Texture2D = composer.get_resource_icon(first_ri)
		if rtex != null:
			draw_texture_rect(rtex, Rect2(cur_pos, Vector2(24, 24)), false)
		draw_string(font, cur_pos + Vector2(14, 24), "%d" % int(p.selected_resources[first_ri]), HORIZONTAL_ALIGNMENT_LEFT, 40, 10, Color.WHITE)

	if _cursor_textures.is_empty() and _tex_cursor != null:
		VendettaWindows._draw_sprite(self, _tex_cursor, _mouse_pos, clampi(_cur_cursor, 0, 17), 0, 24, 24)
