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

var ij: InterfaceJoueur  # ClsInterface / FrmMoteur2D player input
## Interface_PleinEcran (Affichage_PleinEcran of the player's interface)
var hud_hidden: bool:
	get:
		return ij != null and ij.affichage_plein_ecran
	set(v):
		if ij != null:
			ij.affichage_plein_ecran = v
var _mouse_pos: Vector2 = Vector2(512.0, 384.0)
var _cur_cursor: int = 0
var _world_tooltip: String = ""
var _hud_tooltip: String = ""

# Auto-hiding Left Bars slide fractions (0.0 = visible, 1.0 = tucked offscreen)
var _depl_slide: float = 1.0
var _build_slide: float = 1.0
var _depl_hover_idx: int = -1
var _build_hover_idx: int = -1
var _info_hover_idx: int = -1
var _menu_hover_idx: int = -1
var _bar_hover_idx: int = -1
var _sur_interface: bool = false  # CurseurSurInterface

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
	SaveManager.ui_scale_changed.connect(_on_ui_scale_changed)
	_build_end_buttons()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_apply_hw_cursor(0)


func _vp_w() -> float:
	return maxf(640.0, size.x if size.x > 0.0 else get_viewport_rect().size.x)


func _vp_h() -> float:
	return maxf(480.0, size.y if size.y > 0.0 else get_viewport_rect().size.y)


## A position of the 1024 x 768 layout (Interface1024.ini) on the current
## screen: what sits in the right / bottom half keeps its distance to that edge
func _ancrer(p: Vector2) -> Vector2:
	return Vector2(p.x + (_vp_w() - SCREEN_W if p.x > SCREEN_W * 0.5 else 0.0),
		p.y + (_vp_h() - SCREEN_H if p.y > SCREEN_H * 0.5 else 0.0))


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

	_build_hw_cursors(SaveManager.ui_scale())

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
	ij = sim.interface_joueur(0)
	ij.disposition = self
	renderer.ij = ij
	windows.ij = ij
	if not ij.confirmation_demandee.is_connected(windows.open_confirmation):
		ij.confirmation_demandee.connect(windows.open_confirmation)
	if not ij.sauvegarde_monde_demandee.is_connected(_demander_sauvegarde_monde):
		ij.sauvegarde_monde_demandee.connect(_demander_sauvegarde_monde)
	messages.reset_tracking(sim)
	if not sim.interface_actualiser_lent.is_connected(_on_interface_actualiser_lent):
		sim.interface_actualiser_lent.connect(_on_interface_actualiser_lent)
	windows.bind(sim, renderer, messages)
	var load_imgs: Array[String] = GameDB.get_loading_images()
	if not load_imgs.is_empty():
		_splash_tex = composer.get_tex(load_imgs[randi() % load_imgs.size()])
	_splash_tip = GameDB.get_random_tip()
	splash_timer = 1.1 if DisplayServer.get_name() != "headless" else 0.0
	messages.show_tip()
	_end_banner_btns_box.visible = false


## Interface.ActualiserLent -> Messages.Actualiser_Messages
func _on_interface_actualiser_lent(i: int) -> void:
	if i == 0 and sim != null:
		messages.actualiser_messages(sim.characters[sim.nopersos[0]])


func _demander_sauvegarde_monde() -> void:
	save_world_requested.emit()


# ---------------------------------------------------------------- positions for InterfaceJoueur
## Definir_Bouton*Position* of ClsInterface (screen coordinates of the
## element's top-left corner) and info_centre (centre of info button a).
func position_element(nom: String, a: int, b: int) -> Vector2i:
	match nom:
		"info":
			return Vector2i(int(_vp_w() - 136.0) - a * 30, 0)
		"info_centre":
			return Vector2i(int(_vp_w() - 136.0) - a * 30 + 12, 12)
		"construire":
			return Vector2i(int(_build_offset_x()) + (a % 3) * 28, 232 + (a / 3) * 28)
	return windows.position_element(nom, a, b)


func element_visible(nom: String, a: int) -> bool:
	return windows.element_visible(nom, a)


## Fenetres(0).DefilementObjetDecalageX
func defilement_objets() -> int:
	return windows.defilement_objets()


func show_end_banner() -> void:
	_end_banner_btns_box.visible = true


## Activer_BoutonsRadiaux: a second activation switches the category; the
## category is kept between openings. From the terrain (warp = true) the mouse
## is put on info button no_bouton when the info buttons are shown.
func open_radial_at(screen_pos: Vector2, no_bouton: int = 0, warp: bool = false) -> void:
	if radial_open:
		radial_cat = (radial_cat + 1) % 2
	else:
		radial_open = true
	radial_center = Vector2(clampf(screen_pos.x, 48.0, _vp_w() - 48.0), clampf(screen_pos.y, 48.0, _vp_h() - 48.0))
	if warp and radial_cat == 0:
		var pts: Array[Vector2] = _radial_positions()
		if no_bouton >= 0 and no_bouton < pts.size():
			var cible: Vector2 = pts[no_bouton] + Vector2(12.0, 12.0)
			_mouse_pos = cible
			if DisplayServer.get_name() != "headless" and get_viewport() != null:
				get_viewport().warp_mouse(get_global_transform_with_canvas() * cible)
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


## The 24 px cursors of Curseurs/ArrowCursor, enlarged by the interface scale
## (the OS draws hardware cursors at screen pixels, not interface pixels)
func _build_hw_cursors(echelle: float) -> void:
	_cursor_textures.clear()
	_last_hw_cursor = -1
	if _tex_cursor == null:
		return
	var c_img: Image = _tex_cursor.get_image()
	if c_img == null:
		return
	var n_cur: int = int(c_img.get_width()) / 24
	for ci in range(n_cur):
		var sub: Image = c_img.get_region(Rect2i(ci * 24, 0, 24, mini(24, c_img.get_height())))
		var cote: int = roundi(24.0 * echelle)
		if cote > 24:
			sub.resize(cote, roundi(float(sub.get_height()) * echelle), Image.INTERPOLATE_NEAREST)
		_cursor_textures.append(ImageTexture.create_from_image(sub))


func _on_ui_scale_changed(echelle: float) -> void:
	var cur: int = _cur_cursor
	_build_hw_cursors(echelle)
	_apply_hw_cursor(cur)


func _apply_hw_cursor(cur_idx: int) -> void:
	var idx: int = clampi(cur_idx, 0, maxi(0, _cursor_textures.size() - 1))
	if idx == _last_hw_cursor:
		return
	_last_hw_cursor = idx
	if DisplayServer.get_name() != "headless" and idx < _cursor_textures.size():
		Input.set_custom_mouse_cursor(_cursor_textures[idx], Input.CURSOR_ARROW, Vector2.ZERO)


## Set while a menu covers the game (pause menu, its options): the mouse is
## the menu's, so no hover, tooltip or game cursor from what lies beneath
var entree_bloquee: bool = false:
	set(v):
		entree_bloquee = v
		if v:
			_effacer_survol()


func _effacer_survol() -> void:
	_hud_tooltip = ""
	_world_tooltip = ""
	_depl_hover_idx = -1
	_build_hover_idx = -1
	_info_hover_idx = -1
	_menu_hover_idx = -1
	_bar_hover_idx = -1
	radial_hover_idx = -1
	_cur_cursor = 0
	_apply_hw_cursor(0)


func _process(delta: float) -> void:
	if get_viewport() != null and DisplayServer.get_name() != "headless":
		_mouse_pos = get_local_mouse_position()
	if splash_timer > 0.0:
		splash_timer = maxf(0.0, splash_timer - delta)
	if sim != null:
		messages.preparer_affichage()  # Afficher_Messages
	# Auto-hide slide animation for left bars
	if ij != null and sim != null:
		ij.verifier_armee()
	var army_sel: bool = ij != null and ij.armee_selectionnee
	# Deplacer_BoutonsDeplacement / Deplacer_BoutonsConstruire: out while the
	# cursor is on one of the buttons (or the army is selected / a script forces it)
	# MasquerAutoBoutons*: without it the buttons stay out (no slide)
	var want_depl: bool = army_sel or _depl_hover_idx >= 0 or not InterfaceJoueur.masquer_auto_boutons_deplacement
	var want_build: bool = _build_hover_idx >= 0 or (ij != null and ij.forcer_curseur_sur_bouton_construire) or not InterfaceJoueur.masquer_auto_boutons_construire
	_depl_slide = move_toward(_depl_slide, 0.0 if want_depl else 1.0, delta * 5.0)
	_build_slide = move_toward(_build_slide, 0.0 if want_build else 1.0, delta * 5.0)
	if entree_bloquee:
		_effacer_survol()
	else:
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
	_sur_interface = true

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
	var army_sel: bool = ij.armee_selectionnee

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
			var m_start: int = 1 if sim.campagne else 0
			for mi in range(m_start, 2):
				var mp := Vector2(_vp_w() - 346.0, 24.0 + float((mi - m_start) * 32))
				if Rect2(mp, Vector2(32, 32)).has_point(_mouse_pos):
					_menu_hover_idx = mi
					_hud_tooltip = GameDB.menu_tooltips[mi] if mi < GameDB.menu_tooltips.size() else ""
					_cur_cursor = 0
					return
		# 9 Top-right Info buttons
		for ii in range(9):
			if not ij.affiche("BoutonsInfos"):
				break
			if ii == 8 and not ij.afficher_objectifs:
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
		for bi in range(_build_list.size() if ij.affiche("BoutonsConstruire") else 0):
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
		var depl_affiche: bool = ij.affiche("BoutonsDeplacement")
		for di in range(18 if depl_affiche else 0):
			if not _is_depl_btn_visible(di, p): continue
			var col: int = di % 2
			var row: int = di / 2
			var dp := Vector2(dx_off + float(col * 28), float(row * 28))
			if Rect2(dp, Vector2(28, 28)).has_point(_mouse_pos):
				_depl_hover_idx = di
				_hud_tooltip = _get_depl_tooltip(di, p)
				_cur_cursor = 0
				return
		if p.soldiers_count > 0 and army_sel and depl_affiche:
			for oi in range(5):
				var op := Vector2(56.0, 112.0 + float(oi * 28))
				if Rect2(op, Vector2(28, 28)).has_point(_mouse_pos):
					_depl_hover_idx = 18 + oi
					_hud_tooltip = _get_depl_tooltip(18 + oi, p)
					_cur_cursor = 0
					return
		# Hotbar 1-9
		var page: int = 1 if alt else (2 if shift else 0)
		for hi in range(9 if ij.affiche("RaccourciObjets") else 0):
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
		for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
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
		for si in range(4 if ij.affiche("BarresStatut") else 0):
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
	_sur_interface = false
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
	if ij == null:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_pos = mm.position
		windows.handle_mouse_motion(_mouse_pos)
		if renderer != null:
			renderer.handle_world_input(mm)
		accept_event()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		_mouse_pos = mb.position
		var ctrl: bool = mb.ctrl_pressed or Input.is_key_pressed(KEY_CTRL)
		var shift: bool = mb.shift_pressed or Input.is_key_pressed(KEY_SHIFT)
		var alt: bool = mb.alt_pressed or Input.is_key_pressed(KEY_ALT)
		accept_event()

		if splash_timer > 0.0 and mb.pressed:
			splash_timer = 0.0
			return

		# Middle button: Cmd_Perso_AttaquerTerrain at the mouse, wherever it is
		if mb.pressed and mb.button_index == MOUSE_BUTTON_MIDDLE:
			_attaquer_terrain()
			return

		# Mouse wheel: radial rotation, status bar threshold, window scrolling
		# over the interface; over the map it zooms the camera (VB scrolled the
		# windows wherever the mouse was)
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var z_dir: int = 1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if radial_open:
				radial_angles[radial_cat] = fmod(radial_angles[radial_cat] + 1.57 * float(z_dir) + TAU, TAU)
			elif _bar_hover_idx >= 0:
				ij.molette_barre_statut(_bar_hover_idx, z_dir)
			elif _sur_interface or renderer == null:
				windows.handle_mouse_wheel(_mouse_pos, z_dir)
			else:
				renderer.zoomer(z_dir, _mouse_pos)
			return

		# Release of a press that started on the terrain (over the interface it is
		# an interface release, unless a selection box is being drawn)
		if not mb.pressed and renderer != null and renderer.is_terrain_pressed():
			if renderer.selection_en_cours() or not _sur_interface:
				renderer.handle_world_input(mb)
				return
			renderer.annuler_pression()

		# Radial buttons: left runs the button and closes, right switches the category
		if radial_open:
			if mb.pressed:
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					open_radial_at(_mouse_pos, 0)
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					_execute_radial_click(ctrl, shift)
					radial_open = false
			return

		# Windows / confirmation
		var w_res: Dictionary = windows.handle_mouse_button(_mouse_pos, mb.button_index, mb.pressed, ctrl, shift)
		if bool(w_res.get("consumed", false)):
			if str(w_res.get("action", "")) == "quit":
				quit_to_menu_requested.emit()
			return

		# Fixed HUD buttons
		if not hud_hidden and _handle_hud_button_input(mb, ctrl, shift, alt):
			return

		# Terrain
		if renderer != null:
			renderer.handle_world_input(mb)


func _attaquer_terrain() -> void:
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	var sur_interface: bool = _is_point_in_any_window(_mouse_pos) or radial_open or _hud_tooltip != ""
	var w: Vector2 = renderer.screen_to_world(_mouse_pos)
	var t: int = 0 if sur_interface else int(ij.calculer_curseur(w, renderer.demi_curseur_monde(), Input.is_key_pressed(KEY_CTRL))[0])
	sim.cmd_perso_attaquer_terrain(p.id, VB.clng(w.x - p.width / 2.0), VB.clng(w.y - p.height / 2.0), 1 if t == 10 else (2 if t == 11 else 0))


func _execute_radial_click(ctrl: bool, shift: bool) -> void:
	if radial_hover_idx < 0:
		return
	_spawn_click_fx(_mouse_pos)
	if radial_cat == 0:
		ij.actionner_boutons_infos(radial_hover_idx)
	elif radial_hover_idx < _build_list.size():
		ij.bouton_construire(_build_list[radial_hover_idx], true, false, ctrl, true)


func _handle_hud_button_input(mb: InputEventMouseButton, ctrl: bool, shift: bool, alt: bool) -> bool:
	if sim == null or renderer == null:
		return false
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return false
	var gauche: bool = mb.button_index == MOUSE_BUTTON_LEFT
	var droit: bool = mb.button_index == MOUSE_BUTTON_RIGHT
	var clic: bool = mb.pressed and (gauche or droit)

	# Menu buttons (shown while the pause button is down)
	if windows.info_btn_on[7]:
		var m_start: int = 1 if sim.campagne else 0
		for mi in range(m_start, 2):
			if Rect2(_vp_w() - 346.0, 24.0 + float((mi - m_start) * 32), 32.0, 32.0).has_point(mb.position):
				if clic:
					_spawn_click_fx(mb.position)
					ij.bouton_menu(mi)
				return true

	# Info buttons 0..8 (7 = pause)
	for ii in range(9 if ij.affiche("BoutonsInfos") else 0):
		if ii == 8 and not ij.afficher_objectifs: continue
		if Rect2((_vp_w() - 136.0) - float(ii * 30), 0.0, 24.0, 24.0).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.actionner_boutons_infos(ii)
			return true

	# Build buttons
	var bx_off: float = _build_offset_x()
	for bi in range(_build_list.size() if ij.affiche("BoutonsConstruire") else 0):
		if Rect2(bx_off + float((bi % 3) * 28), 232.0 + float((bi / 3) * 28), 28.0, 28.0).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.bouton_construire(_build_list[bi], gauche, droit, ctrl)
			return true

	# Movement buttons (0 and 1 act when the left button is released on them)
	var dx_off: float = _depl_offset_x(ij.armee_selectionnee)
	var depl_affiche: bool = ij.affiche("BoutonsDeplacement")
	for di in range(18 if depl_affiche else 0):
		if not _is_depl_btn_visible(di, p): continue
		if Rect2(dx_off + float((di % 2) * 28), float((di / 2) * 28), 28.0, 28.0).has_point(mb.position):
			if di <= 1:
				if not mb.pressed and gauche:
					ij.bouton_deplacement_relache(200 if di == 0 else ij.bouton_deplacement(1, false, false, ctrl, shift, alt), ctrl)
				elif clic:
					_spawn_click_fx(mb.position)
			elif clic:
				_spawn_click_fx(mb.position)
				ij.bouton_deplacement(di, gauche, droit, ctrl, shift, alt)
			return true
	if p.soldiers_count > 0 and ij.armee_selectionnee and depl_affiche:
		for oi in range(5):
			if Rect2(56.0, 112.0 + float(oi * 28), 28.0, 28.0).has_point(mb.position):
				if clic:
					_spawn_click_fx(mb.position)
					ij.bouton_deplacement(18 + oi, gauche, droit, ctrl, shift, alt)
				return true

	# Object hotkey bar (Alt / Shift pages)
	ij.actualiser_decalage_raccourcis(shift, alt)
	for hi in range(9 if ij.affiche("RaccourciObjets") else 0):
		if Rect2(56.0 + float(hi * 32), 0.0, 32.0, 32.0).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.bouton_raccourci(hi, gauche, droit)
			return true

	# Temporary effects
	for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
		if Rect2(56.0 + float((9 + ti) * 32), 0.0, 32.0, 32.0).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.bouton_effet_temporaire(ti, gauche, droit)
			return true

	# Status bars 0..3
	var by0: float = _vp_h() - 77.0
	for si in range(4 if ij.affiche("BarresStatut") else 0):
		if Rect2(7.0, by0 + 18.0 * float(si), 136.0, 16.0).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.bouton_barre_statut(si, gauche, droit)
			return true

	return false


## Activer_EffetVisuel_Clique: the click effect starts at the mouse; its
## sound plays when the effect reaches step 1
func _spawn_click_fx(pos: Vector2) -> void:
	if ij != null:
		ij.activer_effet_visuel_clique(int(pos.x), int(pos.y))


func _is_depl_btn_visible(di: int, p: VendettaCharacter) -> bool:
	if di == 0:
		var cs: VendettaBuilding = sim.get_castle(p.fief_id)
		return cs != null and cs.is_visible()
	elif di == 1:
		var h: VendettaBuilding = sim.get_house(p.id)
		return h != null and h.is_visible()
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
			base += "\n%s : %d / %d" % [str(GameDB.resources[r_type].get("name", "")), int(p.get_resource(r_type)), int(p.max_resources(r_type))]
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
		if req <= 0:
			continue   # PrixRessources(i) = 0: nothing asked
		var have: float = p.get_resource(ri)
		var pref: String = "&" if have < float(req) else ""
		lines.append("%s(%d %s)" % [pref, req, str(GameDB.resources[ri].get("name", "")).to_lower()])
	lines.append_array(lignes_fabrication(b_type, p, age_idx))
	return "\n".join(lines)


## What a building makes (not in VB's tooltip): each object with what it
## costs as "have / need"; red ("&") when the age or a resource is missing
static func lignes_fabrication(b_type: int, p: VendettaCharacter, age_fief: int) -> Array[String]:
	var out: Array[String] = []
	var co: Array = GameDB.buildings[b_type].get("crafted_objects", [])
	if co.is_empty():
		return out
	out.append(" ")
	out.append("Fabrique :" if GameDB.lang_idx != 1 else "Makes:")
	for o in co:
		var oi: int = int(o)
		if oi < 0 or oi >= GameDB.objects.size():
			continue
		var od: Dictionary = GameDB.objects[oi]
		var manque: bool = false
		var couts: Array[String] = []
		var pr: Dictionary = od.get("price_resources", {})
		for rk in pr.keys():
			var ri: int = int(rk)
			var req: int = int(pr[rk])
			if req <= 0 or ri < 0 or ri >= GameDB.resources.size():
				continue
			var have: int = int(p.get_resource(ri))
			if have < req:
				manque = true
			couts.append("%d / %d %s" % [have, req, str(GameDB.resources[ri].get("name", "")).to_lower()])
		var ligne: String = "  " + str(od.get("name", ""))
		if not couts.is_empty():
			ligne += " : " + ", ".join(couts)
		var age_obj: int = int(VB.of(oi, "age", 1)) - 1
		if age_obj > age_fief:
			manque = true
			if age_obj < GameDB.fief_ages.size():
				ligne += " [%s]" % str(GameDB.fief_ages[age_obj].get("name", ""))
		out.append(("&" if manque else "") + ligne)
	return out


# ---------- Main HUD Draw Pass ----------
func _draw() -> void:
	if sim == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	var font: Font = ThemeDB.fallback_font
	var army_sel: bool = ij != null and ij.armee_selectionnee

	# 1. Floating messages (ClsJeuMessages)
	messages.draw(self, font)

	# 2. ClsInterface.Afficher: each element behind its Afficher* flag
	_draw_status_bars_and_action(font, p)
	if ij.affiche("Stastistiques"):
		_draw_stats_bottom_right(font, p)
	_draw_age_and_fps(font, p)
	_draw_hotbar_and_temp_effects(font, p)
	if ij.affiche("BoutonsDeplacement"):
		_draw_deplacement_bar(font, p, army_sel)
	if ij.affiche("BoutonsConstruire"):
		_draw_build_bar(p)
	if InterfaceJoueur.afficher_message_mode_auto and p.is_ai:  # Afficher_ModeAuto
		VendettaMessages.afficher_texte(self, font, _ancrer(InterfaceJoueur.mode_auto_position), GameDB.tr_iface("MessageModeAutoMessage", "Mode#Auto"), InterfaceJoueur.mode_auto_couleur)
	_draw_info_and_menu_buttons()

	# 3. Windows, radial buttons, interface effects, dialogue, confirmation
	windows.draw_all(self, font)
	if radial_open:
		_draw_radial_menu(p)
	_draw_effets_interface()
	windows.draw_dialogue_et_confirmation(self, font)

	# 5. End-game Victory / Defeat Banner
	if sim.victory or sim.defeat:
		var b_tex: Texture2D = _tex_vic_fr if GameDB.lang_idx == 0 else _tex_vic_en
		if b_tex != null:
			var sy: float = 0.0 if sim.victory else 200.0
			draw_texture_rect_region(b_tex, Rect2((_vp_w() - 320.0) * 0.5, (_vp_h() - 200.0) * 0.4, 320.0, 200.0), Rect2(0.0, sy, 320.0, 200.0))

	# 7. Yellow Tooltip Box (#FFFFC0)
	# button tooltips follow Boutons.ini AfficherInfoBulle; the terrain one
	# is drawn forced (Afficher_Info_Bulles_Terrain)
	var tt: String = _hud_tooltip if not _hud_tooltip.is_empty() and InterfaceJoueur.afficher_info_bulle else _world_tooltip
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
	# one hue per characteristic (life, energy, magic, morale)
	var teintes: Array[Color] = [Color(0.82, 0.16, 0.14), Color(0.92, 0.66, 0.12), Color(0.22, 0.46, 0.95), Color(0.30, 0.72, 0.30)]
	var t_ms: float = float(Time.get_ticks_msec()) / 1000.0
	if ij.affiche("BarresStatut"):
		# the frame: the menus' dark panel with its gold edge
		var cadre := Rect2(2.0, by0 - 5.0, 146.0, 79.0)
		_boite(cadre, Color(ThemeFactory.COL_PANEL, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
	for si in range(4 if ij.affiche("BarresStatut") else 0):
		var bx: float = 7.0
		var by: float = ys[si]
		var bw: float = 136.0
		var bh: float = 15.0   # 3 px between bars (the click zones keep 18)
		var mv: float = float(maxi(1, max_v[si]))
		var cv: float = clampf(cur_v[si], 0.0, mv)
		var r1: float = cv / mv
		var r2: float = clampf((cv + pools[si]) / mv, r1, 1.0)
		var col: Color = teintes[si]
		if r1 <= 0.25:   # low: pulses towards red
			col = col.lerp(Color(1.0, 0.1, 0.05), 0.35 + 0.35 * (0.5 + 0.5 * sin(t_ms * 6.0)))
		var auto_col := Color(1.0, 0.5, 0.0)
		_boite(Rect2(bx, by, bw, bh), Color(0.03, 0.03, 0.05, 0.9),
			auto_col if p.auto_restore[si] else Color(0, 0, 0, 0.6), 3)   # groove
		if r2 > r1:   # what the regeneration pool will add
			_barre_degrade(Rect2(bx + 1.0, by + 1.0, (bw - 2.0) * r2, bh - 2.0), Color(col, 0.35))
		if r1 > 0.0:
			_barre_degrade(Rect2(bx + 1.0, by + 1.0, maxf(2.0, (bw - 2.0) * r1), bh - 2.0), col)
		var border_col: Color = auto_col
		if p.auto_restore[si]:
			var tx: float = bx + bw * p.auto_restore_thresholds[si]
			draw_rect(Rect2(tx, by, 2.0, bh), border_col, true)
		_texte_ombre(font, Vector2(11.0, by + 12.0), labels[si], HORIZONTAL_ALIGNMENT_LEFT, 90, 11, Color.WHITE)
		_texte_ombre(font, Vector2(44.0, by + 12.0), "%d / %d" % [int(cv), int(mv)], HORIZONTAL_ALIGNMENT_RIGHT, 95, 10, Color(1, 0.97, 0.88))

	if ij.affiche("Action"):
		var act: String = p.get_action_status_text(sim)
		if act != "":
			var lg: float = font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_boite(Rect2(152.0, _vp_h() - 25.0, lg + 14.0, 19.0), Color(ThemeFactory.COL_PANEL, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.7), 5)
			_texte_ombre(font, Vector2(159.0, _vp_h() - 11.0), act, HORIZONTAL_ALIGNMENT_LEFT, 480, 12, Color.WHITE)


## A filled bar: rounded, lighter at the top, a soft shine on its upper half
func _barre_degrade(r: Rect2, col: Color) -> void:
	_boite(r, col.darkened(0.12), Color.TRANSPARENT, 2)
	_boite(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(col.lightened(0.35), 0.45 * col.a), Color.TRANSPARENT, 2)


var _boites: Dictionary = {}

## A rounded box (StyleBoxFlat), reused per colour set
func _boite(r: Rect2, fond: Color, bord: Color, rayon: int) -> void:
	var cle: String = "%s|%s|%d" % [fond.to_html(), bord.to_html(), rayon]
	var sb: StyleBoxFlat = _boites.get(cle)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fond
		sb.set_corner_radius_all(rayon)
		sb.anti_aliasing = true
		if bord.a > 0.0:
			sb.border_color = bord
			sb.set_border_width_all(1)
		if _boites.size() > 256:
			_boites.clear()
		_boites[cle] = sb
	draw_style_box(sb, r)


func _texte_ombre(font: Font, pos: Vector2, t: String, al: HorizontalAlignment, w: float, taille: int, col: Color) -> void:
	draw_string(font, pos + Vector2(1, 1), t, al, w, taille, Color(0, 0, 0, 0.75))
	draw_string(font, pos, t, al, w, taille, col)


func _draw_stats_bottom_right(font: Font, p: VendettaCharacter) -> void:
	# The frags, then each nation still in the game with its living / total
	# population, the player's own in gold (no clock, no lives)
	var lignes: Array = [["Frags : %d" % p.kills_chars, Color.WHITE]]
	var noms: Dictionary = {}
	for f in sim.fiefs:
		noms[f.name] = int(noms.get(f.name, 0)) + 1
	for f in nations_en_jeu():
		# two fiefs of one people share its name: their number tells them apart
		var nom: String = f.name if int(noms[f.name]) == 1 else "%s %d" % [f.name, f.id + 1]
		lignes.append(["%s : %d/%d" % [nom, maxi(0, f.citizen_count - f.dead_count), f.citizen_count],
			Color(1.0, 0.85, 0.35) if f.id == p.fief_id else Color.WHITE])
	var largeur: float = 204.0
	var x: float = _vp_w() - largeur - 4.0
	var y: float = _vp_h() - 11.0
	for k in range(lignes.size() - 1, -1, -1):
		draw_string_outline(font, Vector2(x, y), lignes[k][0], HORIZONTAL_ALIGNMENT_RIGHT, largeur, 11, 3, Color(0.0, 0.0, 0.0, 0.8))
		draw_string(font, Vector2(x, y), lignes[k][0], HORIZONTAL_ALIGNMENT_RIGHT, largeur, 11, lignes[k][1])
		y -= 14.0


## The fiefs still in the game, as the victory check counts them: the castle
## stands or some of the people live
func nations_en_jeu() -> Array[Fief]:
	var l: Array[Fief] = []
	for f in sim.fiefs:
		var c: VendettaBuilding = sim.get_castle(f.id)
		if (c != null and c.is_visible()) or f.dead_count < f.citizen_count:
			l.append(f)
	return l


func _draw_age_and_fps(font: Font, p: VendettaCharacter) -> void:
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	if ij.affiche("Epoques") and f != null and f.age >= 0 and f.age < GameDB.fief_ages.size():
		# VB drew it grey at the left of centre: centred, white, outlined here,
		# with the change to the next age as a bar under it
		var largeur: float = 200.0
		var gx: float = roundf(_vp_w() * 0.5 - largeur * 0.5)
		draw_string_outline(font, Vector2(gx, 15.0), str(GameDB.fief_ages[f.age].get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, largeur, 13, 3, Color(0.0, 0.0, 0.0, 0.85))
		draw_string(font, Vector2(gx, 15.0), str(GameDB.fief_ages[f.age].get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, largeur, 13, Color.WHITE)
		if f.changing_age and f.age + 1 < GameDB.fief_ages.size():
			var prog: float = f.progression_epoque()
			var barre := Rect2(gx + 20.0, 20.0, largeur - 40.0, 12.0)
			draw_rect(barre.grow(1.0), Color(0.0, 0.0, 0.0, 0.75), true)
			draw_rect(Rect2(barre.position, Vector2(barre.size.x * prog, barre.size.y)), Color(0.95, 0.8, 0.25), true)
			draw_rect(barre.grow(1.0), Color(0.95, 0.85, 0.5, 0.9), false, 1.0)
			var legende: String = "%s %d %%" % [str(GameDB.fief_ages[f.age + 1].get("name", "")), int(prog * 100.0)]
			draw_string_outline(font, barre.position + Vector2(0.0, 10.0), legende, HORIZONTAL_ALIGNMENT_CENTER, barre.size.x, 10, 3, Color(0.0, 0.0, 0.0, 0.9))
			draw_string(font, barre.position + Vector2(0.0, 10.0), legende, HORIZONTAL_ALIGNMENT_CENTER, barre.size.x, 10, Color.WHITE)
	if InterfaceJoueur.afficher_fps:  # Afficher_FPS
		VendettaMessages.afficher_texte(self, font, _ancrer(InterfaceJoueur.fps_position), GameDB.tr_iface("FPSMessage", "FPS : ") + str(int(Engine.get_frames_per_second())), InterfaceJoueur.fps_couleur)


func _draw_hotbar_and_temp_effects(font: Font, p: VendettaCharacter) -> void:
	var page: int = 1 if Input.is_key_pressed(KEY_ALT) else (2 if Input.is_key_pressed(KEY_SHIFT) else 0)
	for hi in range(9 if ij.affiche("RaccourciObjets") else 0):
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

	for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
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
			VendettaWindows._draw_sprite(self, _tex_demolir, pos, 0, ij.etat_bouton_construire(-1), 28, 28)
		else:
			var b_type: int = _build_list[bi]
			var row: int = ij.etat_bouton_construire(b_type)
			VendettaWindows._draw_sprite(self, composer.get_building_icon(b_type), pos, 0, row, 28, 28)


func _draw_info_and_menu_buttons() -> void:
	for ii in range(9 if ij.affiche("BoutonsInfos") else 0):
		if ii == 8 and not ij.afficher_objectifs: continue
		var pos := Vector2((_vp_w() - 136.0) - float(ii * 30), 0.0)
		var row: int = 1 if windows.info_btn_on[ii] else 0
		if ii == 8 and ij.nouveaux_objectifs and not windows.info_btn_on[ii]:
			row = 2
		VendettaWindows._draw_sprite(self, _tex_infos, pos, ii, row, 24, 24, 0.9)
	if windows.info_btn_on[7]:
		var m_start: int = 1 if sim.campagne else 0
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
				var row: int = ij.etat_bouton_construire(b_type)
				VendettaWindows._draw_sprite(self, composer.get_building_icon(b_type), pts[i], 0, row, 28, 28)
			if i == radial_hover_idx:
				draw_rect(Rect2(pts[i] - Vector2(1, 1), Vector2(30, 30)), Color.WHITE, false, 1.5)
	draw_circle(radial_center, 3.0, Color.WHITE)
	draw_line(radial_center, _mouse_pos, Color.WHITE, 2.5)


## Afficher_Effets_Visuels of the interface (screen coordinates)
func _draw_effets_interface() -> void:
	for ve in ij.effets_visuels:
		if not ve.active:
			continue
		var etex: Texture2D = composer.get_effect_tex(ve.indice)
		if etex == null:
			continue
		var ed: Dictionary = GameDB.effects[ve.indice]
		var ew: float = float(ed.get("width", 48))
		var eh: float = float(ed.get("height", 48))
		draw_texture_rect_region(etex, Rect2(float(ve.x), float(ve.y), ew, eh), Rect2(float(ve.etape_effet()) * ew, 0.0, ew, eh))


func _draw_tooltip_box(font: Font, raw_txt: String, origin: Vector2) -> void:
	# ClsIntBouton.Afficher_Info_Bulle: "#" and Chr(13) break lines
	var lines: PackedStringArray = raw_txt.replace("#", "\n").replace("\r", "\n").split("\n")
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
