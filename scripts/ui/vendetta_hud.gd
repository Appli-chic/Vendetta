class_name VendettaHUD
extends Control
## Faithful 1-for-1 recreation of Vendetta 3.0.0.17 HUD (ClsInterface.cls & Interface1024.ini):
## Auto-hiding left bars, top-right Info toggles, Hotbar 1-9, Temp Effects,
## 4 interactive Status Bars, Action line, Radial Right-Click Menu, Modern Tooltips,
## 18 Custom Cursors + Cursor-Attached Item, Loading Splash, and Victory/Defeat Banner.

signal quit_to_menu_requested()
signal save_world_requested()

const SCREEN_W: float = 1024.0
const SCREEN_H: float = 768.0
const RADIAL_INFO_IDS: Array[int] = [0, 1, 2, 3, 4, 6]
const HOTBAR_ORIGIN := Vector2(60.0, 4.0)
const HOTBAR_CELL: float = 32.0
const HOTBAR_GAP: float = 3.0
const HOTBAR_STRIDE: float = HOTBAR_CELL + HOTBAR_GAP
const HOTBAR_DOCK_RECT := Rect2(56.0, 1.0, 320.0, 38.0)
const INFO_BTN_CELL: float = 32.0
const INFO_BTN_GAP: float = 3.0
const INFO_BTN_STRIDE: float = INFO_BTN_CELL + INFO_BTN_GAP
const INFO_BTN_Y: float = 4.0
const RADIAL_INFO_CELL: float = 28.0
const DEPL_CELL: float = 23.0
const DEPL_STRIDE: float = 25.0
const DEPL_DOCK_W: float = 53.0
const DEPL_DOCK_H: float = 243.0
const INFO_ICON_NAMES: Dictionary = {
	0: "info_building",
	1: "info_resources",
	2: "info_character",
	3: "info_skills",
	4: "info_inventory",
	6: "info_map",
	8: "info_objectives",
	9: "info_constructions",
}
const DEPL_ICON_NAMES: Dictionary = {
	0: "act_castle",
	1: "act_house",
	10: "act_atk_enemy",
	11: "act_atk_house",
	12: "act_atk_castle",
	13: "act_treasure",
	15: "act_atk_allies",
	16: "act_stop",
	18: "act_army_cover",
	19: "act_army_wait",
	20: "act_army_defend",
	21: "act_army_attack",
	22: "act_army_berserk",
}

var sim: GameSimulation
var renderer: WorldRenderer
var composer: AppearanceComposer = AppearanceComposer.new()
var messages: VendettaMessages = VendettaMessages.new()
var bulles: BullesParole = BullesParole.new()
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
const BULLE_MAX: float = 320.0   # widest line of a tooltip

# Auto-hiding Left Bars slide fractions (0.0 = visible, 1.0 = tucked offscreen)
var _depl_slide: float = 1.0
var _depl_hover_idx: int = -1
var _depl_dock_hovered: bool = false
var _info_hover_idx: int = -1
var _bar_hover_idx: int = -1
var _hotbar_hover_idx: int = -1
var _temp_fx_hover_idx: int = -1
var _console_hovered: bool = false
var _sur_interface: bool = false  # CurseurSurInterface

# Radial Right-Click Menu
var radial_open: bool = false
var radial_cat: int = 0  # 0 = Infos (6 buttons), 1 = Build buttons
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
var _tex_deplacement: Texture2D
var _tex_demolir: Texture2D
var _tex_vic_fr: Texture2D
var _tex_vic_en: Texture2D
var _tex_gold: Texture2D
var _tex_action: Texture2D
var _cursor_textures: Array[ImageTexture] = []
## Half the hardware cursor on screen, in interface pixels (12 for VB's 24 px)
static var demi_curseur: float = 12.0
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
	_tex_deplacement = composer.get_tex("Boutons/Deplacement")
	_tex_demolir = composer.get_demolish_icon()
	_tex_vic_fr = composer.get_tex("Fenetres/VictoireDefaiteFR")
	_tex_vic_en = composer.get_tex("Fenetres/VictoireDefaiteEN")
	_tex_gold = composer.get_tex("Ressources/Pieces d or")   # money: coins, not the ore
	_tex_action = composer.get_tex("Boutons/Action")

	_build_hw_cursors(SaveManager.ui_scale())

	_lister_constructions()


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
	Alliages.synchroniser(sim)   # a client of a network game
	_lister_constructions()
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


## The build menu and the fish button, which depend on the world: made again
## once it is loaded
func _lister_constructions() -> void:
	depl_peche = Peche.il_y_en_a(sim)
	_build_list = [-1]
	for bi in GameDB.buildings_sorted:
		if bool(GameDB.buildings[bi].get("playable", true)) and (not Peche.est_pecherie(bi) or Peche.il_y_en_a(sim)) and (Alliages.actifs or not Alliages.a_part(bi)) and (not Chasse.est_cabane(bi) or Chasse.possible(sim)) and (not Phares.est(bi) or Phares.possible(sim, bi)):
			_build_list.append(bi)


## Interface.ActualiserLent -> Messages.Actualiser_Messages
func _on_interface_actualiser_lent(i: int) -> void:
	if i == 0 and sim != null:
		messages.actualiser_messages(sim.characters[sim.nopersos[0]])


func _demander_sauvegarde_monde() -> void:
	save_world_requested.emit()


# ---------------------------------------------------------------- positions for InterfaceJoueur
## Definir_Bouton*Position* of ClsInterface (screen coordinates of the
## element's top-left corner) and info_centre (centre of info button a).
func _visible_info_ids() -> Array[int]:
	var ids: Array[int] = [InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS, 0, 1, 2, 3, 4, 6]
	if ij != null and ij.afficher_objectifs:
		ids.append(8)
	return ids


func _info_btn_pos(ii: int) -> Vector2:
	var slot: int = 0
	if ii != InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS:
		slot = ii + 1
		if ii > 5:
			slot -= 1
		if ii > 7:
			slot -= 1
	var right_margin: float = 90.0 if InterfaceJoueur.afficher_fps else 10.0
	var slot0_x: float = _vp_w() - right_margin - 4.0 - INFO_BTN_CELL
	return Vector2(slot0_x - float(slot) * INFO_BTN_STRIDE, INFO_BTN_Y)


func _info_btn_rect(ii: int) -> Rect2:
	return Rect2(_info_btn_pos(ii), Vector2(INFO_BTN_CELL, INFO_BTN_CELL))


func _info_dock_rect() -> Rect2:
	var ids: Array[int] = _visible_info_ids()
	if ids.is_empty():
		return Rect2()
	var leftmost: Vector2 = _info_btn_pos(ids[ids.size() - 1])
	var rightmost: Vector2 = _info_btn_pos(ids[0])
	return Rect2(leftmost.x - 4.0, 1.0, (rightmost.x + INFO_BTN_CELL + 4.0) - (leftmost.x - 4.0), 38.0)


static func _hotbar_slot_rect(hi: int) -> Rect2:
	return Rect2(HOTBAR_ORIGIN.x + float(hi) * HOTBAR_STRIDE, HOTBAR_ORIGIN.y, HOTBAR_CELL, HOTBAR_CELL)


static func _temp_effect_rect(ti: int) -> Rect2:
	return Rect2(HOTBAR_DOCK_RECT.end.x + 6.0 + float(ti) * HOTBAR_STRIDE, HOTBAR_ORIGIN.y, HOTBAR_CELL, HOTBAR_CELL)


## The console of the messages: over the status bars, or in their place
func _console_rect() -> Rect2:
	return VendettaMessages.cadre(Vector2(2.0, _vp_h() - (86.0 if ij != null and ij.affiche("BarresStatut") else 30.0)), _saisie_visible())


## The line to write in: always there with friends, else while writing
func _saisie_visible() -> bool:
	return Reseau.actif or (ij != null and ij.afficher_dialogue)


func _console_visible() -> bool:
	return (ij != null and ij.afficher_dialogue) or (not hud_hidden and (Reseau.actif or messages.visible_a_l_ecran()))


func _sur_console(pt: Vector2) -> bool:
	return _console_visible() and _console_rect().has_point(pt) and not _is_point_in_any_window(pt)


func position_element(nom: String, a: int, b: int) -> Vector2i:
	match nom:
		"info":
			return Vector2i(_info_btn_pos(a))
		"info_centre":
			return Vector2i(_info_btn_pos(a) + Vector2(INFO_BTN_CELL * 0.5, INFO_BTN_CELL * 0.5))
		"construire":
			if windows != null and windows.is_window_visible(8):
				return windows.position_element("construire", a, b)
			return Vector2i(_info_btn_pos(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS))
	return windows.position_element(nom, a, b)


func element_visible(nom: String, a: int) -> bool:
	return windows.element_visible(nom, a)


## Fenetres(0).DefilementObjetDecalageX
func defilement_objets() -> int:
	return windows.defilement_objets()


## A world event starts or ends: a banner, for a few seconds
const DUREE_ANNONCE: float = 7.0
const COL_MENACE := Color(0.92, 0.30, 0.24)
var _annonce: Dictionary = {}
var _annonce_reste: float = 0.0

func annoncer(a: Dictionary) -> void:
	var p: VendettaCharacter = sim.get_player()
	if p != null and (int(a.get("fief", p.fief_id)) != p.fief_id or int(a.get("perso", p.id)) != p.id):
		return   # another kingdom's, or player's, business
	_annonce = a
	_annonce_reste = DUREE_ANNONCE


## Under the age: the announcement, then a small reminder with the time left
## while the event goes on
func _draw_evenement(font: Font) -> void:
	var type: String = EvenementsMonde.en_cours(sim)
	var y: float = 46.0
	if _annonce_reste > 0.0:
		var t: Array[String] = EvenementsMonde.textes(_annonce)
		var a: float = clampf(minf(_annonce_reste, (DUREE_ANNONCE - _annonce_reste) * 3.0), 0.0, 1.0)
		var menace: bool = EvenementsMonde.MENACES.has(str(_annonce.get("cle", ""))) or str(_annonce.get("cle", "")) in ["embuscade", "caravane_perdue"]
		var col: Color = COL_MENACE if menace else ThemeFactory.COL_GOLD
		var w: float = maxf(font.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, font.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 48.0
		w = minf(w, _vp_w() - 16.0)
		var r := Rect2(roundf((_vp_w() - w) * 0.5), y, w, 62.0)
		draw_rect(r, Color(ThemeFactory.COL_PANEL, 0.92 * a), true)
		draw_rect(r, Color(col, a), false, 2.0)
		_texte_ombre(font, r.position + Vector2(0.0, 29.0), t[0], HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(col.lightened(0.25), a))
		_texte_ombre(font, r.position + Vector2(0.0, 50.0), t[1], HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(ThemeFactory.COL_TEXT, a))
	elif type != "":
		var s: int = maxi(0, (int(sim.evenement["fin"]) - sim.duree_partie) / maxi(1, sim.speed_hz))
		var nom: String = "%s  %d:%02d" % [EvenementsMonde.textes({"cle": type})[0], s / 60, s % 60]
		var col: Color = COL_MENACE if type in EvenementsMonde.MENACES else ThemeFactory.COL_GOLD
		var w: float = font.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 24.0
		var r := Rect2(roundf((_vp_w() - w) * 0.5), y, w, 20.0)
		_boite(r, Color(ThemeFactory.COL_PANEL, 0.86), Color(col, 0.85), 5)
		_texte_ombre(font, r.position + Vector2(0.0, 14.0), nom, HORIZONTAL_ALIGNMENT_CENTER, w, 11, col.lightened(0.25))
		y += 24.0
	if _annonce_reste <= 0.0:
		_draw_caravane(font, y)


## The caravan of this kingdom: how far it is, what the escort is worth, and
## the part of the way done with it so far
func _draw_caravane(font: Font, y: float) -> void:
	var p: VendettaCharacter = sim.get_player()
	if p == null or not p.alive:
		return
	var en: bool = GameDB.lang_idx == 1
	for f in Caravanes.en_route(sim):
		var chef: VendettaCharacter = Caravanes.membre(sim, f, Caravanes.MARCHAND)
		if int(f.convoi["n"]) == 0 or chef == null:
			continue
		var distance: float = Vector2(p.x, p.y).distance_to(Vector2(chef.x, chef.y))
		if not Caravanes.concerne(f, p):   # one to plunder, near here or waited for by this village
			if f.team_id != p.team_id and (int(f.convoi["pf"]) == p.fief_id or distance < PRES_CARAVANE):
				y = _etiquette_caravane(font, y, "%s %s · %d %s" % ["Enemy caravan" if en else "Caravane ennemie", Caravanes.trajet(sim, f),
					int(f.convoi["n"]), str(VB.res(f.convoi["r"]).get("name", ""))] + (" · %d gold each if destroyed" if en else " · %d or chacun si détruite") % Caravanes.recompense(sim, f), COL_MENACE, Caravanes.vie(sim, f))
			continue
		var pres: bool = distance < Caravanes.RAYON_ESCORTE
		var part: float = Caravanes.part_escorte(f, p)
		var txt: String = "%s %s  %d %%" % ["Caravan" if en else "Caravane", Caravanes.trajet(sim, f), int(Caravanes.avancement(f) * 100.0)]
		txt += (" · %d gold each · escort: +%d" if en else " · %d or chacun · escorte : +%d") % [Caravanes.recompense(sim, f), Caravanes.prime(sim, f)]
		if pres or part > 0.0:
			txt += " (%d %%)" % int(part * 100.0)
		y = _etiquette_caravane(font, y, txt, Color(0.55, 0.78, 0.40) if pres else ThemeFactory.COL_GOLD_DIM, Caravanes.vie(sim, f))


const PRES_CARAVANE: float = 1400.0   # px

## Returns where the next line goes
func _etiquette_caravane(font: Font, y: float, txt: String, col: Color, vie: float) -> float:
	var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 24.0
	var r := Rect2(roundf((_vp_w() - w) * 0.5), y, w, 20.0)
	_boite(r, Color(ThemeFactory.COL_PANEL, 0.86), Color(col, 0.85), 5)
	_texte_ombre(font, r.position + Vector2(0.0, 14.0), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 11, Color(1.0, 0.94, 0.72))
	# the life of the caravan
	var b := Rect2(r.position + Vector2(8.0, 18.0), Vector2(w - 16.0, 3.0))
	draw_rect(b, Color(0.05, 0.05, 0.07, 0.9))
	draw_rect(Rect2(b.position, Vector2(b.size.x * vie, 3.0)), Color(0.45, 0.80, 0.42) if vie > 0.5 else Color(0.92, 0.60, 0.22) if vie > 0.25 else Color(0.90, 0.28, 0.22))
	return y + 26.0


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
		var ridx: int = RADIAL_INFO_IDS.find(no_bouton)
		if ridx >= 0 and ridx < pts.size():
			var cible: Vector2 = pts[ridx] + Vector2(RADIAL_INFO_CELL * 0.5, RADIAL_INFO_CELL * 0.5)
			_mouse_pos = cible
			if DisplayServer.get_name() != "headless" and get_viewport() != null:
				get_viewport().warp_mouse(get_global_transform_with_canvas() * cible)
	queue_redraw()


func _radial_positions() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if radial_cat == 0:
		var ang_step: float = TAU / float(RADIAL_INFO_IDS.size())
		for i in range(RADIAL_INFO_IDS.size()):
			var a: float = ang_step * float(i) + radial_angles[0]
			pts.append(Vector2(radial_center.x + cos(a) * 42.0 - RADIAL_INFO_CELL * 0.5, radial_center.y + sin(a) * 42.0 - RADIAL_INFO_CELL * 0.5))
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
	return lerp(0.0, -54.0, 0.0 if army_selected else _depl_slide)


## Where there are fish the dock has one more row, for the button that finds
## them (not in the VB game), under the other resources
static var depl_peche: bool = false


static func _depl_rang_peche() -> float:
	return DEPL_STRIDE if depl_peche else 0.0


static func _depl_boutons() -> Array:
	return range(18) + ([InterfaceJoueur.BOUTON_POISSON] if depl_peche else [])


## The deposit a button finds (in GameDB.terrain_resources), -1: another button
static func _depl_gisement(di: int) -> int:
	if di == InterfaceJoueur.BOUTON_POISSON:
		return Peche.BANC
	return di - 2 if di >= 2 and di <= 9 else -1


static func _depl_dock_rect(dx_off: float) -> Rect2:
	return Rect2(dx_off + 1.0, 1.0, DEPL_DOCK_W, DEPL_DOCK_H + _depl_rang_peche())


static func _depl_tab_rect(dx_off: float) -> Rect2:
	return Rect2(dx_off + DEPL_DOCK_W, 96.0, 12.0, 52.0)


## Where the tab answers the mouse: always its closed place (drawn, it slides
## with the dock and could pass back under a still mouse)
static func _depl_tab_rect_survol() -> Rect2:
	return _depl_tab_rect(-54.0)


## Where the dock answers the mouse: as drawn, stretched to the screen's left
## edge. The closed tab reaches the edge but the open dock starts 1 px in, so
## a mouse pushed against the edge opened the dock through the tab, was then
## over neither, closed it, met the tab again...: it shook every frame
static func _depl_dock_rect_survol(dx_off: float) -> Rect2:
	var r: Rect2 = _depl_dock_rect(dx_off)
	var gauche: float = minf(r.position.x, -16.0)
	return Rect2(gauche, r.position.y, r.end.x - gauche, r.size.y)


static func _depl_btn_rect(di: int, dx_off: float) -> Rect2:
	if di == InterfaceJoueur.BOUTON_POISSON:
		return Rect2(dx_off + 16.0, 33.0 + 4.0 * DEPL_STRIDE, DEPL_CELL, DEPL_CELL)
	var col: int = di % 2
	var row: int = di / 2
	var x: float = dx_off + (3.5 if col == 0 else 28.5)
	var y: float
	if row == 0:
		y = 4.0
	elif row <= 4:
		y = 33.0 + float(row - 1) * DEPL_STRIDE
	elif row <= 6:
		y = 137.0 + float(row - 5) * DEPL_STRIDE + _depl_rang_peche()
	else:
		y = 191.0 + float(row - 7) * DEPL_STRIDE + _depl_rang_peche()
	return Rect2(x, y, DEPL_CELL, DEPL_CELL)


static func _depl_nb_rect(dx_off: float) -> Rect2:
	return Rect2(dx_off + 58.0, 86.0, 52.0, 20.0)


static func _depl_army_dock_rect(dx_off: float) -> Rect2:
	return Rect2(dx_off + 58.0, 110.0, 29.0, 131.0)


static func _depl_army_btn_rect(oi: int, dx_off: float) -> Rect2:
	return Rect2(dx_off + 61.0, 113.0 + float(oi) * DEPL_STRIDE, DEPL_CELL, DEPL_CELL)


## The cursors of Curseurs/ArrowCursor, scaled from cell height to the interface scale
## (the OS draws hardware cursors at screen pixels, not interface pixels)
func _build_hw_cursors(echelle: float) -> void:
	_cursor_textures.clear()
	_last_hw_cursor = -1
	if _tex_cursor == null:
		return
	var c_img: Image = _tex_cursor.get_image()
	if c_img == null:
		return
	if c_img.is_compressed():
		c_img.decompress()
	var cell: int = maxi(1, c_img.get_height())
	var n_cur: int = int(c_img.get_width()) / cell
	# macOS (Retina) and scaled Wayland screens draw a cursor image in points,
	# already multiplied by the screen's scale: divide it out, or the cursor
	# is twice as big there as on a screen of the same resolution elsewhere
	var ecran: float = 1.0
	if DisplayServer.get_name() != "headless":
		ecran = maxf(1.0, DisplayServer.screen_get_scale(DisplayServer.window_get_current_screen()))
	var cote: int = maxi(16, roundi(24.0 * echelle / ecran))
	# Half the cursor as it shows, in interface pixels: buildings are centred
	# on the cursor's middle (MoteurJeu: + AffSouris.Largeur / 2)
	demi_curseur = float(cote) * ecran / (2.0 * maxf(1.0, echelle))
	var interp: Image.Interpolation = Image.INTERPOLATE_LANCZOS if cell > 24 else Image.INTERPOLATE_NEAREST
	for ci in range(n_cur):
		var sub: Image = c_img.get_region(Rect2i(ci * cell, 0, cell, cell))
		if cote != cell:
			sub.resize(cote, cote, interp)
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
	_depl_dock_hovered = false
	_info_hover_idx = -1
	_bar_hover_idx = -1
	_hotbar_hover_idx = -1
	_temp_fx_hover_idx = -1
	radial_hover_idx = -1
	_cur_cursor = 0
	_apply_hw_cursor(0)


func _process(delta: float) -> void:
	if get_viewport() != null and DisplayServer.get_name() != "headless":
		_mouse_pos = get_local_mouse_position()
	if splash_timer > 0.0:
		splash_timer = maxf(0.0, splash_timer - delta)
	_annonce_reste = maxf(0.0, _annonce_reste - delta)
	if sim != null:
		if messages.tenue() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and DisplayServer.get_name() != "headless":
			messages.lacher()
	# Auto-hide slide animation for left bars
	if ij != null and sim != null:
		ij.verifier_armee()
	var army_sel: bool = ij != null and ij.armee_selectionnee
	# Deplacer_BoutonsDeplacement: out while the cursor is on one of the buttons
	# (or the army is selected). MasquerAutoBoutonsDeplacement off keeps them out.
	var want_depl: bool = army_sel or _depl_hover_idx >= 0 or _depl_dock_hovered or not InterfaceJoueur.masquer_auto_boutons_deplacement
	_depl_slide = move_toward(_depl_slide, 0.0 if want_depl else 1.0, delta * 5.0)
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
	_depl_dock_hovered = false
	_info_hover_idx = -1
	_bar_hover_idx = -1
	_hotbar_hover_idx = -1
	_temp_fx_hover_idx = -1
	_console_hovered = false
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
		var sz: float = RADIAL_INFO_CELL if radial_cat == 0 else 28.0
		for i in range(pts.size()):
			if Rect2(pts[i], Vector2(sz, sz)).has_point(_mouse_pos):
				radial_hover_idx = i
				_hud_tooltip = _get_info_tooltip(RADIAL_INFO_IDS[i]) if radial_cat == 0 else _get_build_tooltip(i, p)
				_cur_cursor = 0
				return
		_cur_cursor = 0
		return

	# Check HUD widgets first (top -> bottom priority matching ClsInterface.Interieur_Boutons)
	if not hud_hidden:
		# Top-right Info buttons (5 = bestiary removed, 7 = legacy menu/pause arrow removed)
		if ij.affiche("BoutonsInfos"):
			for ii in _visible_info_ids():
				if _info_btn_rect(ii).has_point(_mouse_pos):
					_info_hover_idx = ii
					_hud_tooltip = _get_info_tooltip(ii)
					_cur_cursor = 0
					return
			if _info_dock_rect().has_point(_mouse_pos):
				_cur_cursor = 0
				return

	# Open Bitmap Windows
	var win_tt: String = windows.update_hover(_mouse_pos, alt, shift)
	if _is_point_in_any_window(_mouse_pos):
		_hud_tooltip = win_tt
		_cur_cursor = 15 if _is_point_in_map_rect(_mouse_pos) else 0
		return

	if not hud_hidden:
		# Deplacement Bar (left top)
		var dx_off: float = _depl_offset_x(army_sel)
		var depl_affiche: bool = ij.affiche("BoutonsDeplacement")
		for di: int in (_depl_boutons() if depl_affiche else []):
			if not _is_depl_btn_visible(di, p): continue
			if _depl_btn_rect(di, dx_off).has_point(_mouse_pos):
				_depl_hover_idx = di
				_depl_dock_hovered = true
				_hud_tooltip = _get_depl_tooltip(di, p)
				_cur_cursor = 0
				return
		if p.soldiers_count > 0 and army_sel and depl_affiche:
			for oi in range(5):
				if _depl_army_btn_rect(oi, dx_off).has_point(_mouse_pos):
					_depl_hover_idx = 18 + oi
					_depl_dock_hovered = true
					_hud_tooltip = _get_depl_tooltip(18 + oi, p)
					_cur_cursor = 0
					return
		if depl_affiche:
			var over_tab: bool = InterfaceJoueur.masquer_auto_boutons_deplacement and not army_sel and _depl_slide > 0.15 and _depl_tab_rect_survol().has_point(_mouse_pos)
			var over_army_dock: bool = p.soldiers_count > 0 and army_sel and _depl_army_dock_rect(dx_off).has_point(_mouse_pos)
			if _depl_dock_rect_survol(dx_off).has_point(_mouse_pos) or over_army_dock or over_tab:
				_depl_dock_hovered = true
				_cur_cursor = 0
				return
		# Hotbar 1-9
		var page: int = 1 if alt else (2 if shift else 0)
		if ij.affiche("RaccourciObjets"):
			for hi in range(9):
				if _hotbar_slot_rect(hi).has_point(_mouse_pos):
					_hotbar_hover_idx = hi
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
			if HOTBAR_DOCK_RECT.has_point(_mouse_pos):
				_cur_cursor = 0
				return
		# Temp effects strip
		for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
			if _temp_effect_rect(ti).has_point(_mouse_pos):
				_temp_fx_hover_idx = ti
				var te: Dictionary = p.temp_effects[ti]
				var oi: int = int(te["obj_idx"])
				var onm: String = str(GameDB.objects[oi].get("name", "")) if oi >= 0 and oi < GameDB.objects.size() else ""
				_hud_tooltip = "%s (%ds)" % [onm, int(te["duration"])]
				_cur_cursor = 0
				return
		if _sur_console(_mouse_pos):
			_console_hovered = true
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
		if Rect2(windows.win_pos[wi], windows.win_size(wi)).has_point(pt):
			return true
	return false


func _is_point_in_map_rect(pt: Vector2) -> bool:
	if not windows.is_window_visible(6):
		return false
	var wp: Vector2 = windows.win_pos[6]
	var mr: Rect2 = windows._map_fit_rect()
	return Rect2(wp + mr.position, mr.size).has_point(pt)


func _gui_input(event: InputEvent) -> void:
	if ij == null:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_pos = mm.position
		if messages.tenue():
			messages.glisser(VendettaMessages.zone_lignes(_console_rect(), _saisie_visible()), _mouse_pos)
			accept_event()
			return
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
			elif _sur_console(_mouse_pos):
				messages.molette(z_dir)
			elif _sur_interface or renderer == null:
				windows.handle_mouse_wheel(_mouse_pos, z_dir)
			else:
				renderer.zoomer(z_dir, _mouse_pos)
			return

		if messages.tenue() and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			messages.lacher()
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
		if radial_hover_idx < RADIAL_INFO_IDS.size():
			ij.actionner_boutons_infos(RADIAL_INFO_IDS[radial_hover_idx])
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

	# Info buttons 0..4, 6 and 8 (5 = bestiary removed, 7 = legacy menu/pause arrow removed)
	if ij.affiche("BoutonsInfos"):
		for ii in _visible_info_ids():
			if _info_btn_rect(ii).has_point(mb.position):
				if clic:
					_spawn_click_fx(mb.position)
					ij.actionner_boutons_infos(ii)
				return true
		if _info_dock_rect().has_point(mb.position):
			return true

	# Movement buttons (0 and 1 act when the left button is released on them)
	var dx_off: float = _depl_offset_x(ij.armee_selectionnee)
	var depl_affiche: bool = ij.affiche("BoutonsDeplacement")
	for di: int in (_depl_boutons() if depl_affiche else []):
		if not _is_depl_btn_visible(di, p): continue
		if _depl_btn_rect(di, dx_off).has_point(mb.position):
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
			if _depl_army_btn_rect(oi, dx_off).has_point(mb.position):
				if clic:
					_spawn_click_fx(mb.position)
					ij.bouton_deplacement(18 + oi, gauche, droit, ctrl, shift, alt)
				return true
	if depl_affiche:
		var hit_tab: bool = InterfaceJoueur.masquer_auto_boutons_deplacement and not ij.armee_selectionnee and _depl_slide > 0.15 and _depl_tab_rect_survol().has_point(mb.position)
		var hit_army_dock: bool = p.soldiers_count > 0 and ij.armee_selectionnee and _depl_army_dock_rect(dx_off).has_point(mb.position)
		if _depl_dock_rect_survol(dx_off).has_point(mb.position) or hit_army_dock or hit_tab:
			return true

	# Object hotkey bar (Alt / Shift pages)
	ij.actualiser_decalage_raccourcis(shift, alt)
	if ij.affiche("RaccourciObjets"):
		for hi in range(9):
			if _hotbar_slot_rect(hi).has_point(mb.position):
				if clic:
					_spawn_click_fx(mb.position)
					ij.bouton_raccourci(hi, gauche, droit)
				return true
		if HOTBAR_DOCK_RECT.has_point(mb.position):
			return true

	# Temporary effects
	for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
		if _temp_effect_rect(ti).has_point(mb.position):
			if clic:
				_spawn_click_fx(mb.position)
				ij.bouton_effet_temporaire(ti, gauche, droit)
			return true

	if _sur_console(mb.position):
		if mb.pressed and gauche:
			if _saisie_visible() and VendettaMessages.saisie(_console_rect()).has_point(mb.position):
				ij.afficher_dialogue = true
			else:
				messages.presser(VendettaMessages.zone_lignes(_console_rect(), _saisie_visible()), mb.position)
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
	if ii == InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS:
		return "Constructions Window (C)" if GameDB.lang_idx == 1 else "Fenêtre Constructions (C)"
	if ii >= 0 and ii < GameDB.infos_tooltips.size():
		return GameDB.infos_tooltips[ii]
	return ""


func _get_depl_tooltip(di: int, p: VendettaCharacter) -> String:
	var base: String = GameDB.deplacement_tooltips[di] if di >= 0 and di < GameDB.deplacement_tooltips.size() else ""
	if di == InterfaceJoueur.BOUTON_POISSON:
		base = "Find Fish (O)" if GameDB.lang_idx == 1 else "Chercher du poisson (O)"
	var tr_idx: int = _depl_gisement(di)
	if tr_idx >= 0 and p != null:
		var r_type: int = int(GameDB.terrain_resources[tr_idx].get("resource_type", tr_idx)) if tr_idx < GameDB.terrain_resources.size() else tr_idx
		if r_type >= 0 and r_type < GameDB.resources.size():
			base += "\n%s : %d / %d" % [str(GameDB.resources[r_type].get("name", "")), int(p.get_resource(r_type)), int(p.max_resources(r_type))]
	return base


func _get_build_tooltip(bi: int, p: VendettaCharacter) -> String:
	if bi == 0:
		return GameDB.tr_iface("BoutonDemolirEtiquette", "Démolir maison (Suppr)")
	if bi < 0 or bi >= _build_list.size():
		return ""
	return windows.format_build_tooltip(_build_list[bi], p)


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

	# What the characters say
	if renderer != null:
		bulles.dessiner(self, font, sim, renderer)

	# 0. Floating work / recipe card above the working player or building
	_draw_work_card(font, p)

	# 2. ClsInterface.Afficher: each element behind its Afficher* flag
	_draw_status_bars_and_action(font, p)
	if _console_visible():   # the messages (ClsJeuMessages)
		messages.dessiner(self, font, _console_rect(), _console_hovered, _saisie_visible(), ij if ij.afficher_dialogue else null)
	if ij.affiche("Stastistiques"):
		_draw_stats_bottom_right(font, p)
	_draw_age_and_fps(font, p)
	_draw_evenement(font)
	_draw_hotbar_and_temp_effects(font, p)
	if ij.affiche("BoutonsDeplacement"):
		_draw_deplacement_bar(font, p, army_sel)
	if InterfaceJoueur.afficher_message_mode_auto and p.is_ai:  # Afficher_ModeAuto
		VendettaMessages.afficher_texte(self, font, _ancrer(InterfaceJoueur.mode_auto_position), GameDB.tr_iface("MessageModeAutoMessage", "Mode#Auto"), InterfaceJoueur.mode_auto_couleur)
	_draw_info_buttons()

	# 3. Windows, radial buttons, interface effects, dialogue, confirmation
	windows.draw_all(self, font)
	if radial_open:
		_draw_radial_menu(p)
	_draw_effets_interface()
	windows.draw_confirmation(self, font)

	# 5. End-game Victory / Defeat Banner
	if sim.victory or sim.defeat:
		var b_tex: Texture2D = _tex_vic_fr if GameDB.lang_idx == 0 else _tex_vic_en
		if b_tex != null:
			var sy: float = 0.0 if sim.victory else 200.0
			draw_texture_rect_region(b_tex, Rect2((_vp_w() - 320.0) * 0.5, (_vp_h() - 200.0) * 0.4, 320.0, 200.0), Rect2(0.0, sy, 320.0, 200.0))

	# 7. Dark-slate & warm-gold Tooltip Box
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
			draw_multiline_string(font, Vector2((vw - tip_w) * 0.5, minf(vh - 48.0, sy_img + 524.0)), _splash_tip, HORIZONTAL_ALIGNMENT_CENTER, tip_w, 14, 3, Color(1, 0.95, 0.8, a))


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

	var nourri: float = Peche.bien_nourri(sim, p)
	if nourri > 0.0 and p.alive and ij.affiche("BarresStatut"):
		var repas: float = Auberge.repas(sim, p)   # of the inn: well fed, and stronger
		var txt: String = ("Well fed  %d s" if GameDB.lang_idx == 1 else "Bien nourri  %d s") % ceili(nourri)
		if repas > 0.0:
			txt = ("Good meal, strength +15 %%  %d s" if GameDB.lang_idx == 1 else "Bon repas, force +15 %%  %d s") % ceili(repas)
		var rn := Rect2(152.0, _vp_h() - 48.0, font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 32.0, 20.0)
		_boite(rn, Color(ThemeFactory.COL_PANEL, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
		_draw_fitted_icon(composer.get_resource_icon(Auberge.REPAS if repas > 0.0 else Peche.POISSON_FUME), Rect2(rn.position + Vector2(5.0, 2.0), Vector2(16.0, 16.0)), Color.WHITE)
		_texte_ombre(font, rn.position + Vector2(25.0, 14.0), txt, HORIZONTAL_ALIGNMENT_LEFT, 200, 11, Color(1.0, 0.94, 0.72))

	if ij.affiche("Action"):
		var act: String = p.get_action_status_text(sim)
		if p.is_ai:   # not in VB: the "mode auto" could not be told from the manual one
			var ia: String = (p.ai_file if p.choose_ai else p.ia_par_defaut()).get_basename()
			act = "Auto%s : %s" % [" (%s)" % ia if ia != "" else "", act]
		if act != "":
			var lg: float = font.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			_boite(Rect2(152.0, _vp_h() - 25.0, lg + 14.0, 19.0), Color(ThemeFactory.COL_PANEL, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.7), 5)
			_texte_ombre(font, Vector2(159.0, _vp_h() - 11.0), act, HORIZONTAL_ALIGNMENT_LEFT, 480, 12, Color.WHITE)


## Pure state snapshot for the floating recipe / storage card above the player
## or occupied building. Returns {} when nothing should be displayed.
static func etat_travail_carte(p_sim: GameSimulation, p: VendettaCharacter) -> Dictionary:
	if p_sim == null or p == null or not p.alive:
		return {}

	if p.action == 2 and p.current_resource >= 0:
		var r_ext: int = p.current_resource
		return {
			"mode": "gather",
			"anchor_kind": "player",
			"inputs": [],
			"output": {
				"kind": "resource",
				"idx": r_ext,
				"cur": p.get_ressource(r_ext),
				"max": p.get_max_ressources(r_ext),
				"active": true,
				"full": false,
			},
			"stock": null,
			"storing": false,
			"shop_res_idx": -1,
		}

	var h: VendettaBuilding = p_sim.houses[p.id] if p.id >= 0 and p.id < p_sim.houses.size() else null
	if h == null or not h.is_visible():
		return {}

	if not p.moving and p.action == 102 and p.current_resource >= 0:
		var r: int = p.current_resource
		var rd: Dictionary = VB.res(r)
		var carry_cur: float = p.get_ressource(r)
		var carry_max: float = p.get_max_ressources(r)
		var carry_full: bool = carry_cur >= carry_max
		var storing: bool = p.in_own_house and h.max_stock > 0.0 and carry_full and h.get_stock() < h.max_stock
		var inputs: Array = []
		for mat: Array in ([] if Chasse.est_cabane(h.building_type) else Alliages.matieres(r)):
			var mp: int = mat[0]
			var qmp: float = mat[1]
			var mp_cur: float = p.get_ressource(mp)
			var mp_max: float = p.get_max_ressources(mp)
			inputs.append({
				"res_idx": mp,
				"cur": mp_cur,
				"max": mp_max,
				"need": qmp,
				"discrete": false,
				"low": mp_cur < maxf(qmp * 3.0, mp_max * 0.2),
			})
		var output: Dictionary = {
			"kind": "resource",
			"idx": r,
			"cur": carry_cur,
			"max": carry_max,
			"active": not storing,
			"full": carry_full,
		}
		var stock = null
		if p.in_own_house and h.max_stock > 0.0 and (storing or h.get_stock() >= 0.01):
			stock = {
				"cur": h.get_stock(),
				"max": h.max_stock,
				"active": storing,
			}
		return {
			"mode": "produce",
			"anchor_kind": "house",
			"house": h,
			"inputs": inputs,
			"output": output,
			"stock": stock,
			"storing": storing,
			"shop_res_idx": r,
		}

	if not p.moving and p.action == 500:
		var co: Array = VB.bat(h.building_type).get("crafted_objects", [])
		var oi: int = int(co[p.craft_idx]) if p.craft_idx >= 0 and p.craft_idx < co.size() else -1
		var dur: float = maxf(1.0, float(VB.of(oi, "craft_duration", 1)))
		var pr: Dictionary = VB.of(oi, "price_resources", {})
		var res_keys: Array[int] = []
		for rk in pr.keys():
			var ri: int = int(rk)
			if int(pr[rk]) > 0:
				res_keys.append(ri)
		res_keys.sort()
		var inputs: Array = []
		for ri in res_keys:
			var req: int = int(pr.get(ri, pr.get(str(ri), 0)))
			var cur_r: float = p.get_ressource(ri)
			inputs.append({
				"res_idx": ri,
				"cur": cur_r,
				"max": p.get_max_ressources(ri),
				"need": float(req),
				"discrete": true,
				"low": cur_r < float(req) * 2.0,
			})
		var stock = null
		if p.in_own_house and h.max_stock > 0.0 and h.get_stock() >= 0.01:
			stock = {
				"cur": h.get_stock(),
				"max": h.max_stock,
				"active": false,
			}
		return {
			"mode": "craft",
			"anchor_kind": "house",
			"house": h,
			"inputs": inputs,
			"output": {
				"kind": "item",
				"idx": oi,
				"cur": p.craft_progress,
				"max": dur,
				"pct": clampi(int(p.craft_progress / dur * 100.0), 0, 100),
				"active": true,
				"full": false,
			},
			"stock": stock,
			"storing": false,
			"shop_res_idx": -1,
		}

	if not p.moving and p.action == 600 and p.in_own_house and h.max_stock > 0.0:
		var sd: Dictionary = VB.srv(h.service_type)
		var mp_s: int = int(sd.get("raw_material", -1))
		var qmp_s: float = float(sd.get("raw_qty", 1.0))
		var inputs: Array = []
		if mp_s >= 0:
			var mp_cur_s: float = p.get_ressource(mp_s)
			var mp_max_s: float = p.get_max_ressources(mp_s)
			inputs.append({
				"res_idx": mp_s,
				"cur": mp_cur_s,
				"max": mp_max_s,
				"need": qmp_s,
				"discrete": false,
				"low": mp_cur_s < maxf(qmp_s * 3.0, mp_max_s * 0.2),
			})
		return {
			"mode": "service",
			"anchor_kind": "house",
			"house": h,
			"inputs": inputs,
			"output": null,
			"stock": {
				"cur": h.get_stock(),
				"max": h.max_stock,
				"active": true,
			},
			"storing": true,
			"shop_res_idx": -1,
		}

	if p.in_own_house and h.max_stock > 0.0 and h.get_stock() >= 0.01:
		var rf: int = int(VB.bat(h.building_type).get("crafted_resource", -1))
		return {
			"mode": "idle_stock",
			"anchor_kind": "house",
			"house": h,
			"inputs": [],
			"output": null,
			"stock": {
				"cur": h.get_stock(),
				"max": h.max_stock,
				"active": false,
			},
			"storing": false,
			"shop_res_idx": rf,
		}

	return {}


## Floating recipe card (input -> output -> stock) drawn in UI space above
## the working building or gathering character.
func _draw_work_card(font: Font, p: VendettaCharacter) -> void:
	if renderer == null:
		return
	var etat: Dictionary = etat_travail_carte(sim, p)
	if etat.is_empty():
		return

	var anchor_top_w: Vector2
	var anchor_bot_w: Vector2
	if str(etat["anchor_kind"]) == "player":
		var pp: Vector2 = renderer.position_affichee(p)
		var cx: float = pp.x + float(p.width) * 0.5
		anchor_top_w = Vector2(cx, pp.y)
		anchor_bot_w = Vector2(cx, pp.y + float(p.height))
	else:
		var h: VendettaBuilding = etat["house"]
		var cx: float = float(h.x) + float(h.width) * 0.5
		anchor_top_w = Vector2(cx, float(h.y))
		anchor_bot_w = Vector2(cx, float(h.y + h.height))

	var anchor_top: Vector2 = renderer.world_to_screen(anchor_top_w)
	var anchor_bot: Vector2 = renderer.world_to_screen(anchor_bot_w)
	var vw: float = _vp_w()
	var vh: float = _vp_h()
	if anchor_top.x < -140.0 or anchor_top.x > vw + 140.0 or anchor_top.y < -100.0 or anchor_top.y > vh + 140.0:
		return

	const PAD_X: float = 7.0
	const CARD_H: float = 34.0
	const INNER_H: float = 26.0
	const GAP: float = 6.0

	var inputs: Array = etat["inputs"]
	var output = etat["output"]
	var stock = etat["stock"]
	var storing: bool = bool(etat["storing"])
	var mode: String = str(etat["mode"])
	var stock_label: String = GameDB.tr_ui("EtiquetteStock", "Stock")
	var t_s: float = float(Time.get_ticks_msec()) / 1000.0

	# Measure input chips
	var input_layouts: Array = []
	var inputs_w: float = 0.0
	for i in range(inputs.size()):
		var inp: Dictionary = inputs[i]
		var discrete: bool = bool(inp["discrete"])
		var ic_sz: float = 16.0 if discrete else 18.0
		var ic_gap: float = 3.0 if discrete else 4.0
		var txt: String = ("%d/%d" % [VB.vint(float(inp["cur"])), int(inp["need"])]) if discrete else ("%d" % VB.vint(float(inp["cur"])))
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var col_w: float = maxf(34.0, tw + 2.0)
		var w: float = ic_sz + ic_gap + col_w
		input_layouts.append({"inp": inp, "ic_sz": ic_sz, "ic_gap": ic_gap, "txt": txt, "col_w": col_w, "w": w})
		if i > 0:
			inputs_w += GAP
		inputs_w += w

	# Measure output section
	var out_w: float = 0.0
	var out_col_w: float = 0.0
	var out_txt: String = ""
	var out_font_sz: int = 11
	if output != null:
		var out_d: Dictionary = output
		if str(out_d["kind"]) == "item":
			out_txt = "%d%%" % int(out_d["pct"])
			out_col_w = 68.0
		elif bool(out_d["active"]):
			out_txt = "%d / %d" % [VB.vint(float(out_d["cur"])), int(out_d["max"])]
			var tw_o: float = font.get_string_size(out_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			out_col_w = maxf(68.0, tw_o + 4.0)
		else:
			out_font_sz = 10
			out_txt = "%d/%d" % [VB.vint(float(out_d["cur"])), int(out_d["max"])]
			var tw_o2: float = font.get_string_size(out_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			out_col_w = maxf(44.0, tw_o2 + 4.0)
		out_w = 20.0 + 4.0 + out_col_w

	# Measure stock section
	var stock_w: float = 0.0
	var stock_col_w: float = 0.0
	var stock_txt: String = ""
	var stock_active: bool = false
	var show_stock_prod_icon: bool = false
	var stock_prod_idx: int = int(etat["shop_res_idx"])
	if stock != null:
		var st_d: Dictionary = stock
		stock_active = bool(st_d["active"])
		stock_txt = "%d / %d" % [VB.vint(float(st_d["cur"])), int(st_d["max"])]
		var tw_sv: float = font.get_string_size(stock_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		if stock_active:
			var tw_sl: float = font.get_string_size(stock_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			stock_col_w = maxf(86.0, tw_sl + 6.0 + tw_sv + 6.0)
			stock_w = 5.0 + 18.0 + 4.0 + stock_col_w + 5.0
		elif mode == "idle_stock":
			show_stock_prod_icon = stock_prod_idx >= 0
			var tw_sl2: float = font.get_string_size(stock_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			stock_col_w = maxf(82.0, tw_sl2 + 6.0 + tw_sv + 6.0)
			stock_w = 16.0 + (4.0 + 16.0 if show_stock_prod_icon else 0.0) + 4.0 + stock_col_w
		else:
			stock_col_w = maxf(52.0, tw_sv + 4.0)
			stock_w = 16.0 + 4.0 + stock_col_w

	var has_in_arrow: bool = not inputs.is_empty() and (output != null or stock != null)
	var has_out_conn: bool = output != null and stock != null
	var conn_w: float = (16.0 if stock_active else 9.0) if has_out_conn else 0.0
	var in_arrow_w: float = 14.0 if has_in_arrow else 0.0

	var card_w: float = PAD_X * 2.0 + inputs_w + in_arrow_w + out_w + conn_w + stock_w
	var card_x: float = clampf(anchor_top.x - card_w * 0.5, 4.0, maxf(4.0, vw - card_w - 4.0))
	var card_y: float = anchor_top.y - CARD_H - 10.0
	var flipped: bool = card_y < 4.0
	if flipped:
		card_y = minf(vh - CARD_H - 4.0, anchor_bot.y + 10.0)

	# Outer golden glow when actively storing (direct draw_rect, no _boites cache churn)
	var card_rect := Rect2(card_x, card_y, card_w, CARD_H)
	if storing:
		var glow_a: float = 0.22 + 0.14 * (0.5 + 0.5 * sin(t_s * 4.5))
		draw_rect(card_rect.grow(2.0), Color(0.98, 0.82, 0.34, glow_a), false, 2.0)

	var border_col: Color = ThemeFactory.COL_GOLD if storing else Color(ThemeFactory.COL_GOLD_DIM, 0.9)
	_boite(card_rect, Color(ThemeFactory.COL_PANEL, 0.88), border_col, 5)

	# Pointer tail toward the building / character
	var tail_x: float = clampf(anchor_top.x, card_x + 10.0, card_x + card_w - 10.0)
	var tail_pts: PackedVector2Array
	var tail_edge: PackedVector2Array
	if flipped:
		tail_pts = PackedVector2Array([Vector2(tail_x - 5.0, card_y), Vector2(tail_x + 5.0, card_y), Vector2(tail_x, card_y - 5.0)])
		tail_edge = PackedVector2Array([Vector2(tail_x - 5.0, card_y), Vector2(tail_x, card_y - 5.0), Vector2(tail_x + 5.0, card_y)])
	else:
		var by: float = card_y + CARD_H
		tail_pts = PackedVector2Array([Vector2(tail_x - 5.0, by), Vector2(tail_x + 5.0, by), Vector2(tail_x, by + 5.0)])
		tail_edge = PackedVector2Array([Vector2(tail_x - 5.0, by), Vector2(tail_x, by + 5.0), Vector2(tail_x + 5.0, by)])
	draw_polygon(tail_pts, PackedColorArray([Color(ThemeFactory.COL_PANEL, 0.88), Color(ThemeFactory.COL_PANEL, 0.88), Color(ThemeFactory.COL_PANEL, 0.88)]))
	draw_polyline(tail_edge, border_col, 1.0, true)

	var x: float = card_x + PAD_X
	var cy: float = card_y + CARD_H * 0.5
	var inner_y: float = card_y + (CARD_H - INNER_H) * 0.5

	# Draw input chips
	for i in range(input_layouts.size()):
		if i > 0:
			x += GAP
		var lay: Dictionary = input_layouts[i]
		var inp: Dictionary = lay["inp"]
		var ic_sz: float = float(lay["ic_sz"])
		var ic_gap: float = float(lay["ic_gap"])
		var col_w: float = float(lay["col_w"])
		var cur_i: float = float(inp["cur"])
		var discrete: bool = bool(inp["discrete"])
		var low: bool = bool(inp["low"])
		_draw_card_icon(composer.get_resource_icon(int(inp["res_idx"])), Rect2(x, cy - ic_sz * 0.5, ic_sz, ic_sz))
		var tx: float = x + ic_sz + ic_gap
		var txt_col: Color = Color(1.0, 0.96, 0.88)
		var bar_col: Color = Color(0.85, 0.52, 0.28)
		var bar_max: float = maxf(1.0, float(inp["max"]))
		if discrete:
			var need: float = float(inp["need"])
			bar_max = maxf(1.0, need)
			if cur_i < need:
				txt_col = Color(1.0, 0.38, 0.32)
				bar_col = Color(0.92, 0.28, 0.22)
			elif low:
				txt_col = Color(1.0, 0.72, 0.35)
				bar_col = Color(0.95, 0.62, 0.24)
		elif low:
			txt_col = Color(1.0, 0.45, 0.35)
			bar_col = Color(0.92, 0.28, 0.22)
		_texte_ombre(font, Vector2(tx, inner_y + 12.0), str(lay["txt"]), HORIZONTAL_ALIGNMENT_LEFT, col_w, 10, txt_col)
		_draw_card_bar(Rect2(tx, inner_y + 18.0, col_w, 4.0), cur_i, bar_max, bar_col, false, t_s)
		x += float(lay["w"])

	# Arrow between inputs and output/stock
	if has_in_arrow:
		var arrow_a: float = 0.65 + 0.35 * (0.5 + 0.5 * sin(t_s * 5.0))
		_draw_flow_arrow(Vector2(x + in_arrow_w * 0.5, cy), Color(0.95, 0.80, 0.36, arrow_a))
		x += in_arrow_w

	# Draw output section
	if output != null:
		var out_d: Dictionary = output
		var out_tex: Texture2D = composer.get_item_icon(int(out_d["idx"])) if str(out_d["kind"]) == "item" else composer.get_resource_icon(int(out_d["idx"]))
		_draw_card_icon(out_tex, Rect2(x, cy - 10.0, 20.0, 20.0))
		var ox: float = x + 24.0
		var out_active: bool = bool(out_d["active"])
		var out_bar_col: Color = Color(0.95, 0.78, 0.32) if out_active else Color(0.55, 0.76, 0.42)
		var out_txt_col: Color = Color.WHITE if out_active else Color(0.84, 0.90, 0.78)
		_texte_ombre(font, Vector2(ox, inner_y + 12.0), out_txt, HORIZONTAL_ALIGNMENT_LEFT, out_col_w, out_font_sz, out_txt_col)
		_draw_card_bar(Rect2(ox, inner_y + 16.0, out_col_w, 6.0), float(out_d["cur"]), float(out_d["max"]), out_bar_col, false, t_s)
		x += out_w

	# Connector between output and stock
	if has_out_conn:
		if stock_active:
			_draw_double_chevron(Vector2(x + conn_w * 0.5, cy), t_s)
		else:
			draw_line(Vector2(x + conn_w * 0.5, inner_y + 2.0), Vector2(x + conn_w * 0.5, inner_y + INNER_H - 2.0), Color(ThemeFactory.COL_GOLD_DIM, 0.45), 1.0)
		x += conn_w

	# Draw stock section
	if stock != null:
		var st_d: Dictionary = stock
		var st_cur: float = float(st_d["cur"])
		var st_max: float = float(st_d["max"])
		if stock_active:
			_boite(Rect2(x, inner_y, stock_w, INNER_H), Color(0.84, 0.69, 0.30, 0.16), Color(0.98, 0.84, 0.38, 0.95), 4)
			var sx: float = x + 5.0
			_draw_stock_icon(Rect2(sx, cy - 9.0, 18.0, 18.0), true)
			var scx: float = sx + 22.0
			_texte_ombre(font, Vector2(scx, inner_y + 12.0), stock_label, HORIZONTAL_ALIGNMENT_LEFT, stock_col_w, 10, Color(0.98, 0.85, 0.42))
			_texte_ombre(font, Vector2(scx, inner_y + 12.0), stock_txt, HORIZONTAL_ALIGNMENT_RIGHT, stock_col_w, 10, Color.WHITE)
			_draw_card_bar(Rect2(scx, inner_y + 16.0, stock_col_w, 6.0), st_cur, st_max, Color(0.96, 0.84, 0.48), true, t_s)
		elif mode == "idle_stock":
			var sx2: float = x
			_draw_stock_icon(Rect2(sx2, cy - 8.0, 16.0, 16.0), false)
			sx2 += 20.0
			if show_stock_prod_icon:
				_draw_card_icon(composer.get_resource_icon(stock_prod_idx), Rect2(sx2, cy - 8.0, 16.0, 16.0))
				sx2 += 20.0
			var full_st: bool = st_cur >= st_max
			var st_bar_col: Color = Color(0.55, 0.76, 0.42) if full_st else Color(0.84, 0.80, 0.72)
			_texte_ombre(font, Vector2(sx2, inner_y + 12.0), stock_label, HORIZONTAL_ALIGNMENT_LEFT, stock_col_w, 10, Color(0.85, 0.82, 0.74))
			_texte_ombre(font, Vector2(sx2, inner_y + 12.0), stock_txt, HORIZONTAL_ALIGNMENT_RIGHT, stock_col_w, 10, Color(0.95, 0.93, 0.86))
			_draw_card_bar(Rect2(sx2, inner_y + 16.0, stock_col_w, 6.0), st_cur, st_max, st_bar_col, false, t_s)
		else:
			_draw_stock_icon(Rect2(x, cy - 8.0, 16.0, 16.0), false)
			var scx3: float = x + 20.0
			_texte_ombre(font, Vector2(scx3, inner_y + 12.0), stock_txt, HORIZONTAL_ALIGNMENT_LEFT, stock_col_w, 10, Color(0.84, 0.80, 0.72))
			_draw_card_bar(Rect2(scx3, inner_y + 17.0, stock_col_w, 5.0), st_cur, st_max, Color(0.78, 0.74, 0.65), false, t_s)


func _draw_card_icon(tex: Texture2D, box: Rect2) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	var k: float = minf(box.size.x / maxf(1.0, ts.x), box.size.y / maxf(1.0, ts.y))
	var sz: Vector2 = ts * k
	draw_texture_rect(tex, Rect2(box.position + (box.size - sz) * 0.5, sz), false)


func _draw_stock_icon(box: Rect2, active: bool) -> void:
	if _tex_action != null:
		# Column 7, row 0 of Boutons/Action.png (24x24 tiles): crop inside the black frame
		draw_texture_rect_region(_tex_action, box, Rect2(170.0, 2.0, 20.0, 20.0), Color.WHITE if active else Color(0.88, 0.86, 0.80, 0.9))
		return
	var col: Color = Color(0.95, 0.80, 0.36) if active else Color(0.78, 0.74, 0.65)
	draw_rect(box.grow(-2.0), Color(0.18, 0.14, 0.08, 0.9), true)
	draw_rect(box.grow(-2.0), col, false, 1.0)
	var mid_y: float = box.position.y + box.size.y * 0.5
	draw_line(Vector2(box.position.x + 2.0, mid_y), Vector2(box.end.x - 2.0, mid_y), col, 1.0)


func _draw_card_bar(r: Rect2, cur: float, max_v: float, fill_col: Color, glint: bool, t_s: float) -> void:
	var ratio: float = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
	_boite(r, Color(0.03, 0.03, 0.05, 0.9), Color(0, 0, 0, 0.6), 2)
	if ratio <= 0.0:
		return
	var inner_w: float = maxf(0.0, r.size.x - 2.0)
	var fill_w: float = maxf(2.0, inner_w * ratio)
	var fr := Rect2(r.position.x + 1.0, r.position.y + 1.0, fill_w, maxf(1.0, r.size.y - 2.0))
	_barre_degrade(fr, fill_col)
	if glint and fill_w > 6.0:
		var gw: float = minf(18.0, fill_w * 0.45)
		var travel: float = fill_w + gw
		var gx0: float = fr.position.x + fmod(t_s * 34.0, travel) - gw
		var cx0: float = maxf(fr.position.x, gx0)
		var cx1: float = minf(fr.end.x, gx0 + gw)
		if cx1 > cx0:
			draw_rect(Rect2(cx0, fr.position.y, cx1 - cx0, fr.size.y), Color(1.0, 0.98, 0.85, 0.38), true)


func _draw_flow_arrow(centre: Vector2, col: Color) -> void:
	draw_line(centre + Vector2(-4.5, 0.0), centre + Vector2(1.0, 0.0), col, 1.5, true)
	var tri := PackedVector2Array([
		centre + Vector2(0.5, -3.2),
		centre + Vector2(4.5, 0.0),
		centre + Vector2(0.5, 3.2),
	])
	draw_polygon(tri, PackedColorArray([col, col, col]))


func _draw_double_chevron(centre: Vector2, t_s: float) -> void:
	var a1: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(t_s * 7.0))
	var a2: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(t_s * 7.0 - 1.2))
	var c1 := Color(0.98, 0.84, 0.36, a1)
	var c2 := Color(0.98, 0.84, 0.36, a2)
	var t1 := PackedVector2Array([
		centre + Vector2(-5.0, -3.6),
		centre + Vector2(-1.0, 0.0),
		centre + Vector2(-5.0, 3.6),
	])
	var t2 := PackedVector2Array([
		centre + Vector2(0.5, -3.6),
		centre + Vector2(4.5, 0.0),
		centre + Vector2(0.5, 3.6),
	])
	draw_polygon(t1, PackedColorArray([c1, c1, c1]))
	draw_polygon(t2, PackedColorArray([c2, c2, c2]))


## A filled bar: rounded, lighter at the top, a soft shine on its upper half
func _barre_degrade(r: Rect2, col: Color) -> void:
	_boite(r, col.darkened(0.12), Color.TRANSPARENT, 2)
	_boite(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(col.lightened(0.35), 0.45 * col.a), Color.TRANSPARENT, 2)


var _boites: Dictionary = {}

## A rounded box (StyleBoxFlat), reused per colour set
func _boite(r: Rect2, fond: Color, bord: Color, rayon: int, bord_w: int = 1) -> void:
	var cle := Vector4i(fond.to_rgba32(), bord.to_rgba32(), rayon, bord_w)
	var sb: StyleBoxFlat = _boites.get(cle)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fond
		sb.set_corner_radius_all(rayon)
		sb.anti_aliasing = true
		if bord.a > 0.0:
			sb.border_color = bord
			sb.set_border_width_all(bord_w)
		if _boites.size() > 256:
			_boites.clear()
		_boites[cle] = sb
	draw_style_box(sb, r)


func _texte_ombre(font: Font, pos: Vector2, t: String, al: HorizontalAlignment, w: float, taille: int, col: Color) -> void:
	draw_string(font, pos + Vector2(1, 1), t, al, w, taille, Color(0, 0, 0, 0.75))
	draw_string(font, pos, t, al, w, taille, col)


func _draw_stats_bottom_right(font: Font, p: VendettaCharacter) -> void:
	# Dark-slate & warm-gold card: frags header, then each active nation row
	var noms: Dictionary = {}
	for f in sim.fiefs:
		noms[f.name] = int(noms.get(f.name, 0)) + 1
	var nations: Array[Fief] = nations_en_jeu()
	var rows: Array[Dictionary] = []
	var max_name_w: float = 0.0
	for f in nations:
		var nom: String = f.name if int(noms[f.name]) == 1 else "%s %d" % [f.name, f.id + 1]
		var living: int = maxi(0, f.citizen_count - f.dead_count)
		var pop_txt: String = "%d/%d" % [living, f.citizen_count]
		max_name_w = maxf(max_name_w, font.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
		rows.append({"nom": nom, "pop": pop_txt, "living": living, "total": f.citizen_count, "own": f.id == p.fief_id, "ally": f.team_id == p.team_id})

	var w: float = clampf(max_name_w + 80.0, 168.0, 236.0)
	var h: float = 24.0 + float(rows.size()) * 17.0 + 5.0
	var card := Rect2(roundf(_vp_w() - w - 4.0), roundf(_vp_h() - h - 4.0), w, h)
	_boite(Rect2(card.position + Vector2(2.0, 2.0), card.size), Color(0.0, 0.0, 0.0, 0.30), Color.TRANSPARENT, 6)
	_boite(card, Color(ThemeFactory.COL_PANEL, 0.86), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)

	# Header strip: Frags
	_boite(Rect2(card.position + Vector2(1.0, 1.0), Vector2(w - 2.0, 21.0)), Color(0.06, 0.07, 0.11, 0.78), Color.TRANSPARENT, 4)
	draw_line(card.position + Vector2(6.0, 22.0), Vector2(card.end.x - 6.0, card.position.y + 22.0), Color(ThemeFactory.COL_GOLD_DIM, 0.45), 1.0)
	_texte_ombre(font, card.position + Vector2(9.0, 15.0), "Frags", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 10, ThemeFactory.COL_GOLD_DIM)
	_texte_ombre(font, card.position + Vector2(90.0, 15.5), "%d" % p.kills_chars, HORIZONTAL_ALIGNMENT_RIGHT, w - 99.0, 11, ThemeFactory.COL_GOLD)

	# Nation rows
	for i in range(rows.size()):
		var rd: Dictionary = rows[i]
		var ry: float = card.position.y + 25.0 + float(i) * 17.0
		var row_r := Rect2(card.position.x + 4.0, ry, w - 8.0, 16.0)
		var is_own: bool = bool(rd["own"])
		var is_ally: bool = bool(rd["ally"])
		var living: int = int(rd["living"])
		var total: int = int(rd["total"])
		if is_own:
			_boite(row_r, Color(0.24, 0.19, 0.09, 0.55), Color(ThemeFactory.COL_GOLD, 0.45), 3)
		elif i % 2 == 1:
			_boite(row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)
		var dot_col: Color = ThemeFactory.COL_GOLD if is_own else (Color(0.36, 0.68, 1.0) if is_ally else Color(0.94, 0.30, 0.26))
		draw_circle(Vector2(card.position.x + 11.0, ry + 7.5), 2.6, dot_col)
		var nm_col: Color = Color(1.0, 0.92, 0.58) if is_own else ThemeFactory.COL_TEXT
		_texte_ombre(font, Vector2(card.position.x + 19.0, ry + 11.5), str(rd["nom"]), HORIZONTAL_ALIGNMENT_LEFT, w - 74.0, 10, nm_col)
		var low_pop: bool = total > 0 and float(living) / float(total) <= 0.25
		var pop_col: Color = Color(1.0, 0.92, 0.58) if is_own else (Color(0.96, 0.46, 0.42) if low_pop else ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(font, Vector2(card.end.x - 56.0, ry + 11.5), str(rd["pop"]), HORIZONTAL_ALIGNMENT_RIGHT, 48.0, 10, pop_col)


## The fiefs still in the game, as the victory check counts them: the castle
## stands or some of the people live
func nations_en_jeu() -> Array[Fief]:
	var l: Array[Fief] = []
	for f in sim.fiefs:
		if f.repaire:
			continue
		var c: VendettaBuilding = sim.get_castle(f.id)
		if (c != null and c.is_visible()) or f.dead_count < f.citizen_count:
			l.append(f)
	return l


func _age_card_rect(font: Font, f: Fief) -> Rect2:
	var cur_name: String = str(GameDB.fief_ages[f.age].get("name", ""))
	var cur_w: float = font.get_string_size(cur_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var w: float
	var h: float
	if f.changing_age and f.age + 1 < GameDB.fief_ages.size():
		var next_name: String = str(GameDB.fief_ages[f.age + 1].get("name", ""))
		var next_lbl: String = "%s  %d%%" % [next_name, int(f.progression_epoque() * 100.0)]
		var next_w: float = font.get_string_size(next_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		w = clampf(maxf(cur_w, next_w) + 34.0, 168.0, 224.0)
		h = 38.0
	else:
		w = clampf(cur_w + 32.0, 112.0, 210.0)
		h = 26.0
	return Rect2(roundf(_vp_w() * 0.5 - w * 0.5), 1.0, w, h)


func _draw_age_and_fps(font: Font, p: VendettaCharacter) -> void:
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	if ij.affiche("Epoques") and f != null and f.age >= 0 and f.age < GameDB.fief_ages.size():
		var card: Rect2 = _age_card_rect(font, f)
		var advancing: bool = f.changing_age and f.age + 1 < GameDB.fief_ages.size()
		_boite(Rect2(card.position + Vector2(2.0, 2.0), card.size), Color(0.0, 0.0, 0.0, 0.32), Color.TRANSPARENT, 6)
		_boite(card, Color(ThemeFactory.COL_PANEL, 0.90), ThemeFactory.COL_GOLD if advancing else Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
		var cur_name: String = str(GameDB.fief_ages[f.age].get("name", ""))
		if not advancing:
			var dc_y: float = card.get_center().y
			draw_circle(Vector2(card.position.x + 10.0, dc_y), 2.0, Color(ThemeFactory.COL_GOLD_DIM, 0.85))
			draw_circle(Vector2(card.end.x - 10.0, dc_y), 2.0, Color(ThemeFactory.COL_GOLD_DIM, 0.85))
			_texte_ombre(font, Vector2(card.position.x, card.position.y + 17.5), cur_name, HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 12, ThemeFactory.COL_GOLD)
		else:
			_texte_ombre(font, Vector2(card.position.x, card.position.y + 13.5), cur_name, HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 11, ThemeFactory.COL_GOLD)
			var prog: float = clampf(f.progression_epoque(), 0.0, 1.0)
			var barre := Rect2(card.position.x + 8.0, card.position.y + 18.0, card.size.x - 16.0, 14.0)
			_boite(barre, Color(0.03, 0.03, 0.06, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 3)
			if prog > 0.0:
				_barre_degrade(Rect2(barre.position + Vector2(1.0, 1.0), Vector2(maxf(2.0, (barre.size.x - 2.0) * prog), barre.size.y - 2.0)), Color(0.86, 0.68, 0.22))
			var legende: String = "%s  %d%%" % [str(GameDB.fief_ages[f.age + 1].get("name", "")), int(prog * 100.0)]
			_texte_ombre(font, barre.position + Vector2(0.0, 10.5), legende, HORIZONTAL_ALIGNMENT_CENTER, barre.size.x, 10, Color(1.0, 0.98, 0.90))
		if Saisons.actives(sim):   # not in VB: the season and the weather, beside the age
			var temps: String = Saisons.nom(sim)
			var sr := Rect2(card.end.x + 6.0, card.position.y, font.get_string_size(temps, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 20.0, 22.0)
			_boite(sr, Color(ThemeFactory.COL_PANEL, 0.84), Color(ThemeFactory.COL_GOLD_DIM, 0.65), 4)
			_texte_ombre(font, sr.position + Vector2(0.0, 15.0), temps, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 11, ThemeFactory.COL_TEXT)
	if InterfaceJoueur.afficher_fps:  # Afficher_FPS
		var fps_r := Rect2(_vp_w() - 82.0, 1.0, 72.0, 22.0)
		_boite(fps_r, Color(ThemeFactory.COL_PANEL, 0.84), Color(ThemeFactory.COL_GOLD_DIM, 0.65), 4)
		_texte_ombre(font, fps_r.position + Vector2(0.0, 14.5), "FPS : %d" % int(Engine.get_frames_per_second()), HORIZONTAL_ALIGNMENT_CENTER, fps_r.size.x, 10, ThemeFactory.COL_TEXT_DIM)


func _draw_hotbar_and_temp_effects(font: Font, p: VendettaCharacter) -> void:
	var page: int = 1 if Input.is_key_pressed(KEY_ALT) else (2 if Input.is_key_pressed(KEY_SHIFT) else 0)
	var en: bool = GameDB.lang_idx == 1
	if ij.affiche("RaccourciObjets"):
		# Dark-slate & warm-gold dock frame with soft drop shadow
		_boite(Rect2(HOTBAR_DOCK_RECT.position + Vector2(2.0, 2.0), HOTBAR_DOCK_RECT.size), Color(0.0, 0.0, 0.0, 0.32), Color.TRANSPARENT, 6)
		_boite(HOTBAR_DOCK_RECT, Color(ThemeFactory.COL_PANEL, 0.90), ThemeFactory.COL_GOLD if page > 0 else Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
		for hi in range(9):
			var sr: Rect2 = _hotbar_slot_rect(hi)
			var slot_num: int = hi + 1 + page * 9
			var has_equipped: bool = false
			var disp_oi: int = -1
			var ghost_oi: int = -1
			for ok in p.obj_hotkeys.keys():
				if int(p.obj_hotkeys[ok]) == slot_num:
					var oi: int = int(ok)
					if ghost_oi < 0:
						ghost_oi = oi
					if p.equipped.has(oi):
						has_equipped = true
						disp_oi = oi
						break
					elif disp_oi < 0 and p.find_inventory_slot(oi) >= 0:
						disp_oi = oi
			var is_hov: bool = _hotbar_hover_idx == hi
			var cell_bg: Color
			var cell_bd: Color
			var bord_w: int = 1
			if p.selected_obj_idx >= 0 and is_hov:
				cell_bg = Color(0.22, 0.13, 0.06, 0.95)
				cell_bd = VendettaWindows.COL_ORANGE
				bord_w = 2
			elif has_equipped:
				cell_bg = Color(0.26, 0.19, 0.08, 0.96) if is_hov else Color(0.20, 0.15, 0.07, 0.94)
				cell_bd = ThemeFactory.COL_GOLD
				bord_w = 2
			elif is_hov:
				cell_bg = Color(0.14, 0.15, 0.22, 0.96)
				cell_bd = ThemeFactory.COL_GOLD
			elif disp_oi >= 0:
				cell_bg = Color(0.04, 0.05, 0.08, 0.92)
				cell_bd = Color(ThemeFactory.COL_GOLD_DIM, 0.80)
			elif ghost_oi >= 0:
				cell_bg = Color(0.06, 0.04, 0.05, 0.86)
				cell_bd = Color(0.55, 0.26, 0.24, 0.65)
			else:
				cell_bg = Color(0.04, 0.05, 0.08, 0.84)
				cell_bd = Color(0.24, 0.26, 0.34, 0.72)
			if Epiques.est(disp_oi) and not is_hov:
				cell_bd = Epiques.COULEUR
			_boite(sr, cell_bg, cell_bd, 4, bord_w)

			var icon_rect := Rect2(sr.position + Vector2(2.0, 2.0), Vector2(28.0, 28.0))
			if disp_oi >= 0:
				var itex: Texture2D = composer.get_item_icon(disp_oi)
				windows._draw_inv_item_icon(self, itex, icon_rect, Color.WHITE)
				var cd: int = p.cooldown_remaining(disp_oi)
				if cd > 0:
					draw_rect(Rect2(sr.position + Vector2(1.0, 1.0), Vector2(30.0, 30.0)), Color(0.0, 0.0, 0.0, 0.58), true)
					_texte_ombre(font, sr.position + Vector2(0.0, 20.0), "%ds" % cd, HORIZONTAL_ALIGNMENT_CENTER, HOTBAR_CELL, 10, Color(1.0, 0.92, 0.30))
				if has_equipped:
					var cat: int = int(GameDB.objects[disp_oi].get("category", 0))
					if cat == 0 or cat == 1:
						if p.attack < float(p.bonus_max_attack):
							var ar := Rect2(sr.position.x + 2.0, sr.end.y - 6.5, 28.0, 2.5)
							draw_rect(ar, Color(0.02, 0.02, 0.04, 0.85), true)
							draw_rect(Rect2(ar.position, Vector2(ar.size.x * clampf(p.attack / maxf(1.0, float(p.bonus_max_attack)), 0.0, 1.0), ar.size.y)), Color(0.94, 0.32, 0.24), true)
						if p.defense < float(p.bonus_max_defense):
							var dr := Rect2(sr.position.x + 2.0, sr.end.y - 3.5, 28.0, 2.5)
							draw_rect(dr, Color(0.02, 0.02, 0.04, 0.85), true)
							draw_rect(Rect2(dr.position, Vector2(dr.size.x * clampf(p.defense / maxf(1.0, float(p.bonus_max_defense)), 0.0, 1.0), dr.size.y)), Color(0.28, 0.62, 0.98), true)
				var cnt: int = p.count_item_owned(disp_oi)
				if cnt > 1 and bool(GameDB.objects[disp_oi].get("usable", false)):
					_texte_ombre(font, sr.position + Vector2(1.0, 29.0), "x%d" % cnt, HORIZONTAL_ALIGNMENT_RIGHT, 29.0, 9, Color.WHITE)
			elif ghost_oi >= 0:
				var gtex: Texture2D = composer.get_item_icon(ghost_oi)
				windows._draw_inv_item_icon(self, gtex, icon_rect, Color(1.0, 1.0, 1.0, 0.32))

			var key_lbl: String = ("%d" % (hi + 1)) if page == 0 else (("Alt%d" % (hi + 1)) if page == 1 else (("Shf%d" if en else "Maj%d") % (hi + 1)))
			var key_sz: int = 9 if page == 0 else 8
			var key_col: Color = Color(1.0, 0.94, 0.72) if (has_equipped or is_hov) else (Color(0.88, 0.86, 0.80) if disp_oi >= 0 else ThemeFactory.COL_TEXT_DIM)
			_texte_ombre(font, sr.position + Vector2(3.0, 10.0), key_lbl, HORIZONTAL_ALIGNMENT_LEFT, 28.0, key_sz, key_col)

	for ti in range(p.temp_effects.size() if ij.affiche("EffetsTemporaires") else 0):
		var te: Dictionary = p.temp_effects[ti]
		var tr: Rect2 = _temp_effect_rect(ti)
		var oi: int = int(te["obj_idx"])
		var dur: int = int(te["duration"])
		var max_d: int = maxi(1, int(te["max_duration"]))
		var a: float = (cos(float(Time.get_ticks_msec()) * 0.012) + 1.0) * 0.5 if (dur >= 0 and dur < 5 and p.alive) else 1.0
		var t_hov: bool = _temp_fx_hover_idx == ti
		_boite(Rect2(tr.position + Vector2(2.0, 2.0), tr.size), Color(0.0, 0.0, 0.0, 0.32), Color.TRANSPARENT, 5)
		_boite(tr, Color(0.14, 0.15, 0.22, 0.95) if t_hov else Color(ThemeFactory.COL_PANEL, 0.90), ThemeFactory.COL_GOLD if t_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.85), 4)
		var itex: Texture2D = composer.get_item_icon(oi)
		windows._draw_inv_item_icon(self, itex, Rect2(tr.position + Vector2(3.0, 2.0), Vector2(26.0, 26.0)), Color(1.0, 1.0, 1.0, a))
		if dur > 0:
			var dbar := Rect2(tr.position.x + 2.0, tr.end.y - 4.5, 28.0, 3.0)
			draw_rect(dbar, Color(0.02, 0.02, 0.04, 0.85), true)
			var dcol: Color = Color(0.95, 0.80, 0.30) if dur >= 5 else Color(0.94, 0.36, 0.30)
			draw_rect(Rect2(dbar.position, Vector2(dbar.size.x * clampf(float(dur) / float(max_d), 0.0, 1.0), dbar.size.y)), dcol, true)


func _draw_deplacement_bar(font: Font, p: VendettaCharacter, army_sel: bool) -> void:
	var dx_off: float = _depl_offset_x(army_sel)
	var dock: Rect2 = _depl_dock_rect(dx_off)

	# Auto-hide pull-tab peeks from the left edge when tucked
	if InterfaceJoueur.masquer_auto_boutons_deplacement and not army_sel and _depl_slide > 0.15:
		var tab: Rect2 = _depl_tab_rect(dx_off)
		_boite(Rect2(tab.position + Vector2(2.0, 2.0), tab.size), Color(0.0, 0.0, 0.0, 0.30), Color.TRANSPARENT, 5)
		_boite(tab, Color(ThemeFactory.COL_PANEL, 0.92), ThemeFactory.COL_GOLD if _depl_dock_hovered else Color(ThemeFactory.COL_GOLD_DIM, 0.85), 4)
		var tc: Vector2 = tab.get_center()
		var chev_col: Color = Color(1.0, 0.92, 0.62) if _depl_dock_hovered else ThemeFactory.COL_GOLD
		draw_line(tc + Vector2(-2.0, -5.0), tc + Vector2(2.5, 0.0), chev_col, 1.5, true)
		draw_line(tc + Vector2(2.5, 0.0), tc + Vector2(-2.0, 5.0), chev_col, 1.5, true)

	# Main dark-slate & warm-gold dock shell
	_boite(Rect2(dock.position + Vector2(2.0, 2.0), dock.size), Color(0.0, 0.0, 0.0, 0.34), Color.TRANSPARENT, 6)
	_boite(dock, Color(ThemeFactory.COL_PANEL, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)

	# Subtle warm-gold section dividers (Home | Resources | Combat/Loot | Control/Formation)
	var div_col: Color = Color(ThemeFactory.COL_GOLD_DIM, 0.42)
	for dy in [30.0, 134.0 + _depl_rang_peche(), 188.0 + _depl_rang_peche()]:
		draw_line(Vector2(dock.position.x + 5.0, dy), Vector2(dock.end.x - 5.0, dy), div_col, 1.0)

	# 18 main buttons
	var own_h: VendettaBuilding = sim.get_house(p.id)
	for di: int in _depl_boutons():
		var r: Rect2 = _depl_btn_rect(di, dx_off)
		if not _is_depl_btn_visible(di, p):
			_boite(r, Color(0.04, 0.05, 0.08, 0.62), Color(0.18, 0.20, 0.28, 0.48), 4)
			continue
		var hovered: bool = _depl_hover_idx == di
		var active: bool = di == 14 and p.is_ai
		var danger: bool = di == 15 or di == 16
		var disabled: bool = not p.alive and di != 0 and di != 14 and di != 17 and di != 16 and not (di == 1 and own_h != null and own_h.service_type == 1)
		_draw_depl_btn_cell(di, r, hovered, active, danger, disabled, p)

	# Soldier count badge & 5 army-order sub-dock
	if p.soldiers_count > 0:
		if dx_off > -10.0:
			var nb_r: Rect2 = _depl_nb_rect(dx_off)
			_boite(Rect2(nb_r.position + Vector2(2.0, 2.0), nb_r.size), Color(0.0, 0.0, 0.0, 0.30), Color.TRANSPARENT, 5)
			_boite(nb_r, Color(ThemeFactory.COL_PANEL, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 4)
			draw_circle(Vector2(nb_r.position.x + 7.5, nb_r.get_center().y), 2.1, ThemeFactory.COL_GOLD)
			_texte_ombre(font, Vector2(nb_r.position.x + 12.0, nb_r.position.y + 13.5), "Nb:%d" % p.soldiers_count, HORIZONTAL_ALIGNMENT_LEFT, nb_r.size.x - 14.0, 10, Color(1.0, 0.92, 0.62))
		if army_sel:
			var adock: Rect2 = _depl_army_dock_rect(dx_off)
			_boite(Rect2(adock.position + Vector2(2.0, 2.0), adock.size), Color(0.0, 0.0, 0.0, 0.32), Color.TRANSPARENT, 6)
			_boite(adock, Color(ThemeFactory.COL_PANEL, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
			for oi in range(5):
				var di_a: int = 18 + oi
				_draw_depl_btn_cell(di_a, _depl_army_btn_rect(oi, dx_off), _depl_hover_idx == di_a, false, di_a == 22, false, p)


func _draw_depl_btn_cell(di: int, r: Rect2, hovered: bool, active: bool, danger: bool, disabled: bool, p: VendettaCharacter) -> void:
	var bg: Color
	var bd: Color
	var bw: int = 1
	if active:
		bg = Color(0.22, 0.17, 0.08, 0.96)
		bd = ThemeFactory.COL_GOLD
		bw = 2
	elif hovered and danger:
		bg = Color(0.26, 0.11, 0.12, 0.96)
		bd = Color(0.95, 0.42, 0.38, 0.95)
	elif hovered:
		bg = Color(0.18, 0.17, 0.24, 0.96)
		bd = Color(0.92, 0.82, 0.52, 0.95)
	elif disabled:
		bg = Color(0.05, 0.06, 0.09, 0.80)
		bd = Color(0.18, 0.20, 0.27, 0.65)
	else:
		bg = Color(0.07, 0.08, 0.12, 0.90)
		bd = Color(0.24, 0.27, 0.36, 0.85)
	_boite(r, bg, bd, 4, bw)

	var ic_box: Rect2 = r.grow(-2.0)
	var tr_idx: int = _depl_gisement(di)
	if tr_idx >= 0:
		var r_type: int = int(GameDB.terrain_resources[tr_idx].get("resource_type", tr_idx)) if tr_idx < GameDB.terrain_resources.size() else tr_idx
		var rtex: Texture2D = composer.get_resource_icon(r_type)
		_draw_fitted_icon(rtex, ic_box, Color(1.0, 1.0, 1.0, 0.42) if disabled else Color.WHITE)
		if p != null and r_type >= 0 and r_type < GameDB.resources.size() and p.get_resource(r_type) >= p.max_resources(r_type):
			draw_circle(Vector2(r.end.x - 3.8, r.position.y + 3.8), 2.1, Color(0.04, 0.05, 0.08, 0.90))
			draw_circle(Vector2(r.end.x - 3.8, r.position.y + 3.8), 1.4, Color(0.55, 0.88, 0.44))
	elif di == 17:
		_draw_formation_icon(self, r, hovered, disabled, p)
	else:
		var dtex: Texture2D = _get_depl_icon_tex(di, active)
		var dmod: Color = Color(1.0, 1.0, 1.0, 0.42) if disabled else (Color(1.08, 1.04, 0.96) if (hovered or active) else Color(0.94, 0.92, 0.90))
		_draw_fitted_icon(dtex, ic_box, dmod)

	if active:
		draw_rect(Rect2(r.position.x + 5.0, r.end.y - 3.0, r.size.x - 10.0, 1.5), Color(1.0, 0.88, 0.42, 0.95), true)


func _get_info_icon_tex(ii: int) -> Texture2D:
	var nm: String = str(INFO_ICON_NAMES.get(ii, ""))
	if nm.is_empty():
		return null
	return composer.get_tex("Boutons/UI/" + nm)


func _get_depl_icon_tex(di: int, ai_on: bool) -> Texture2D:
	if di == 14:
		return composer.get_tex("Boutons/UI/act_ai_on" if ai_on else "Boutons/UI/act_ai_off")
	var nm: String = str(DEPL_ICON_NAMES.get(di, ""))
	if nm.is_empty():
		return null
	return composer.get_tex("Boutons/UI/" + nm)


func _draw_fitted_icon(tex: Texture2D, box: Rect2, mod: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	var k: float = minf(box.size.x / maxf(1.0, ts.x), box.size.y / maxf(1.0, ts.y))
	var sz: Vector2 = ts * k
	draw_texture_rect(tex, Rect2(box.position + (box.size - sz) * 0.5, sz), false, mod)


static func _draw_formation_icon(canvas: CanvasItem, r: Rect2, hovered: bool, disabled: bool, p: VendettaCharacter) -> void:
	var c: Vector2 = r.get_center()
	var s: float = minf(r.size.x, r.size.y) / 23.0
	var a: float = 0.45 if disabled else 1.0
	var step: float = 5.4 * s
	# Subtle medieval war-table connecting lines
	var grid_col := Color(0.55, 0.43, 0.20, 0.42 * a)
	for gi in [-1.0, 0.0, 1.0]:
		canvas.draw_line(c + Vector2(gi * step, -step), c + Vector2(gi * step, step), grid_col, maxf(0.8, 0.9 * s), true)
		canvas.draw_line(c + Vector2(-step, gi * step), c + Vector2(step, gi * step), grid_col, maxf(0.8, 0.9 * s), true)
	var fm: int = p.formation if p != null else 0
	var hero_cell := Vector2i(1, 1)
	match fm:
		1: hero_cell = Vector2i(1, 2)
		2: hero_cell = Vector2i(1, 0)
		3: hero_cell = Vector2i(2, 1)
		4: hero_cell = Vector2i(0, 1)
	var rim := Color(0.16, 0.12, 0.05, 0.92 * a)
	var gold := Color(0.98, 0.80, 0.30, a) if hovered else Color(0.88, 0.68, 0.26, a)
	var gold_hi := Color(1.0, 0.95, 0.68, 0.9 * a)
	var ruby := Color(0.96, 0.28, 0.24, a) if hovered else Color(0.84, 0.20, 0.18, a)
	var ruby_hi := Color(1.0, 0.68, 0.62, 0.9 * a)
	for gy in range(3):
		for gx in range(3):
			var pt := c + Vector2((float(gx) - 1.0) * step, (float(gy) - 1.0) * step)
			if gx == hero_cell.x and gy == hero_cell.y:
				var d_out := PackedVector2Array([pt + Vector2(0.0, -3.2 * s), pt + Vector2(3.2 * s, 0.0), pt + Vector2(0.0, 3.2 * s), pt + Vector2(-3.2 * s, 0.0)])
				var d_in := PackedVector2Array([pt + Vector2(0.0, -2.4 * s), pt + Vector2(2.4 * s, 0.0), pt + Vector2(0.0, 2.4 * s), pt + Vector2(-2.4 * s, 0.0)])
				canvas.draw_colored_polygon(d_out, rim)
				canvas.draw_colored_polygon(d_in, ruby)
				canvas.draw_circle(pt + Vector2(-0.6 * s, -0.6 * s), 0.7 * s, ruby_hi)
			else:
				canvas.draw_circle(pt, 2.3 * s, rim)
				canvas.draw_circle(pt, 1.7 * s, gold)
				canvas.draw_circle(pt + Vector2(-0.5 * s, -0.5 * s), 0.6 * s, gold_hi)

func _draw_info_buttons() -> void:
	if not ij.affiche("BoutonsInfos"):
		return
	var dock: Rect2 = _info_dock_rect()
	if dock.size.x > 0.0:
		_boite(Rect2(dock.position + Vector2(2.0, 2.0), dock.size), Color(0.0, 0.0, 0.0, 0.32), Color.TRANSPARENT, 6)
		_boite(dock, Color(ThemeFactory.COL_PANEL, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.85), 5)
	for ii in _visible_info_ids():
		var r: Rect2 = _info_btn_rect(ii)
		var active: bool = windows.info_btn_on[ii]
		var notify: bool = ii == 8 and ij.nouveaux_objectifs and not active
		_draw_info_btn_cell(ii, r, _info_hover_idx == ii, active, notify)


func _draw_info_btn_cell(ii: int, r: Rect2, hovered: bool, active: bool, notify: bool) -> void:
	var bg: Color
	var bd: Color
	var bw: int = 1
	if active:
		bg = Color(0.20, 0.16, 0.09, 0.95)
		bd = ThemeFactory.COL_GOLD
		bw = 2
	elif notify:
		bg = Color(0.22, 0.17, 0.08, 0.95)
		bd = Color(1.0, 0.86, 0.34, 0.98)
		bw = 2
	elif hovered:
		bg = Color(0.18, 0.17, 0.24, 0.96)
		bd = Color(0.92, 0.82, 0.52, 0.95)
	else:
		bg = Color(0.07, 0.08, 0.12, 0.90)
		bd = Color(0.24, 0.27, 0.36, 0.85)
	_boite(r, bg, bd, 4, bw)
	var itex: Texture2D = _get_info_icon_tex(ii)
	var imod: Color = Color(1.08, 1.04, 0.96) if (active or hovered or notify) else Color(0.92, 0.90, 0.88)
	_draw_fitted_icon(itex, r.grow(-3.0), imod)
	if active:
		draw_rect(Rect2(r.position.x + 7.0, r.end.y - 3.5, r.size.x - 14.0, 1.5), Color(1.0, 0.88, 0.42, 0.95), true)
	if notify:
		var pulse: float = 0.78 + 0.22 * sin(float(Time.get_ticks_msec()) / 240.0)
		var pip := Vector2(r.end.x - 5.0, r.position.y + 5.0)
		draw_circle(pip, 3.6, Color(0.04, 0.04, 0.06, 0.90))
		draw_circle(pip, 2.5, Color(1.0, 0.86, 0.30, pulse))


func _draw_radial_menu(p: VendettaCharacter) -> void:
	var pts: Array[Vector2] = _radial_positions()
	var f: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	var age_idx: int = f.age if f != null else 0
	for i in range(pts.size()):
		if radial_cat == 0:
			var ii: int = RADIAL_INFO_IDS[i]
			var rr := Rect2(pts[i], Vector2(RADIAL_INFO_CELL, RADIAL_INFO_CELL))
			_boite(Rect2(rr.position + Vector2(2.0, 2.0), rr.size), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 5)
			_draw_info_btn_cell(ii, rr, i == radial_hover_idx, windows.info_btn_on[ii], false)
		else:
			if i == 0:
				var own_h: VendettaBuilding = sim.get_house(p.id)
				VendettaWindows._draw_build_button(self, _tex_demolir, pts[i], 1 if (own_h != null and own_h.is_visible()) else 0)
			else:
				var b_type: int = _build_list[i]
				var row: int = ij.etat_bouton_construire(b_type)
				VendettaWindows._draw_build_button(self, composer.get_building_icon(b_type), pts[i], row)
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
		var k: float = etex.get_height() / eh   # the fineness of the sheet
		draw_texture_rect_region(etex, Rect2(float(ve.x), float(ve.y), ew, eh), Rect2(ve.etape_effet() * ew * k, 0.0, ew * k, eh * k))


func _tooltip_layout(font: Font, raw_txt: String, origin: Vector2) -> Dictionary:
	# ClsIntBouton.Afficher_Info_Bulle: "#" and Chr(13) break lines; "&" marks red/alert lines
	var lines: PackedStringArray = raw_txt.replace("#", "\n").replace("\r", "\n").split("\n")
	var entries: Array[Dictionary] = []
	for ln in lines:
		var is_red: bool = ln.begins_with("&")
		var epique: bool = ln.begins_with("§")   # not in VB: the "epic object" line, in purple
		var clean: String = (ln.substr(1) if is_red or epique else ln).strip_edges()
		# not in VB: long lines go on below, in the same colour
		var suite: Array[String] = VendettaWindows._wrap_text(font, clean, BULLE_MAX, 11)
		if suite.is_empty():
			suite.append("")
		for bout: String in suite:
			entries.append({"text": bout, "red": is_red, "epique": epique})
	while not entries.is_empty() and str(entries[entries.size() - 1]["text"]).is_empty():
		entries.pop_back()
	if entries.is_empty():
		return {}

	var multi: bool = entries.size() >= 2
	var hostile: bool = bool(entries[0]["red"])
	var max_w: float = 0.0
	for i in range(entries.size()):
		var fsz: int = 12 if (multi and i == 0) else 11
		max_w = maxf(max_w, font.get_string_size(str(entries[i]["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x)

	var pad_x: float = 10.0
	var bw: float = ceilf(max_w) + pad_x * 2.0
	var header_h: float = 24.0
	var line_h: float = 15.0
	var body_top: float = 5.0
	var body_bot: float = 7.0
	var bh: float = (header_h + body_top + float((entries.size() - 1) * 15) + body_bot) if multi else 24.0

	var cur: Vector2 = origin - Vector2(24.0, 20.0)
	var vp_w: float = _vp_w()
	var vp_h: float = _vp_h()
	var rx: float = origin.x
	if rx + bw > vp_w - 4.0:
		rx = cur.x - bw - 10.0
	var ry: float = origin.y
	if ry + bh > vp_h - 4.0:
		ry = cur.y - bh - 10.0
	rx = roundf(clampf(rx, 4.0, maxf(4.0, vp_w - bw - 4.0)))
	ry = roundf(clampf(ry, 4.0, maxf(4.0, vp_h - bh - 4.0)))

	return {
		"entries": entries,
		"rect": Rect2(rx, ry, bw, bh),
		"multi": multi,
		"hostile": hostile,
		"pad_x": pad_x,
		"header_h": header_h,
		"line_h": line_h,
		"body_top": body_top,
	}


func _draw_tooltip_box(font: Font, raw_txt: String, origin: Vector2) -> void:
	var lay: Dictionary = _tooltip_layout(font, raw_txt, origin)
	if lay.is_empty():
		return
	var card: Rect2 = lay["rect"]
	var entries: Array = lay["entries"]
	var multi: bool = bool(lay["multi"])
	var hostile: bool = bool(lay["hostile"])
	var pad_x: float = float(lay["pad_x"])
	var header_h: float = float(lay["header_h"])
	var body_top: float = float(lay["body_top"])

	var border_col: Color = Color(0.84, 0.34, 0.30, 0.94) if hostile else Color(ThemeFactory.COL_GOLD_DIM, 0.95)
	var red_col: Color = Color(1.0, 0.48, 0.44)
	var titre_col: Color = ThemeFactory.COL_GOLD
	if entries.any(func(e: Dictionary) -> bool: return bool(e["epique"])):
		titre_col = Color(0.90, 0.66, 1.0)
		border_col = Epiques.COULEUR

	# Soft drop shadow
	_boite(Rect2(card.position + Vector2(2.0, 3.0), card.size), Color(0.0, 0.0, 0.0, 0.44), Color.TRANSPARENT, 6)

	if not multi:
		var panel_bg: Color = Color(0.14, 0.08, 0.09, 0.96) if hostile else Color(0.09, 0.10, 0.15, 0.96)
		_boite(card, panel_bg, border_col, 5)
		var accent_col: Color = Color(1.0, 0.54, 0.50, 0.22) if hostile else Color(ThemeFactory.COL_GOLD, 0.24)
		draw_line(card.position + Vector2(5.0, 1.5), Vector2(card.end.x - 5.0, card.position.y + 1.5), accent_col, 1.0)
		_texte_ombre(font, Vector2(card.position.x + pad_x, card.position.y + 15.5), str(entries[0]["text"]), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - pad_x * 2.0 + 2.0, 11, red_col if hostile else ThemeFactory.COL_TEXT)
	else:
		_boite(card, Color(0.09, 0.10, 0.15, 0.96), border_col, 5)
		var hdr_bg: Color = Color(0.16, 0.08, 0.09, 0.92) if hostile else Color(0.05, 0.06, 0.10, 0.90)
		_boite(Rect2(card.position.x + 1.0, card.position.y + 1.0, card.size.x - 2.0, header_h - 1.0), hdr_bg, Color.TRANSPARENT, 4)
		var div_col: Color = Color(0.84, 0.34, 0.30, 0.50) if hostile else Color(ThemeFactory.COL_GOLD_DIM, 0.52)
		draw_line(Vector2(card.position.x + 6.0, card.position.y + header_h), Vector2(card.end.x - 6.0, card.position.y + header_h), div_col, 1.0)
		_texte_ombre(font, Vector2(card.position.x + pad_x, card.position.y + 16.0), str(entries[0]["text"]), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - pad_x * 2.0 + 2.0, 12, red_col if hostile else titre_col)
		for i in range(1, entries.size()):
			var e: Dictionary = entries[i]
			var ly: float = card.position.y + header_h + body_top + 11.0 + float((i - 1) * 15)
			_texte_ombre(font, Vector2(card.position.x + pad_x, ly), str(e["text"]), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - pad_x * 2.0 + 2.0, 11, red_col if bool(e["red"]) else (Epiques.COULEUR if bool(e["epique"]) else ThemeFactory.COL_TEXT))


func _cursor_attached_resource(p: VendettaCharacter) -> int:
	if p == null or not p.selected_res_flag:
		return -1
	for rk in p.selected_resources.keys():
		if int(p.selected_resources[rk]) > 0:
			return int(rk)
	return -1


func _draw_cursor_and_attached_item(font: Font, p: VendettaCharacter) -> void:
	var cur_pos: Vector2 = _mouse_pos + Vector2(14.0, 14.0)
	if p.selected_obj_idx >= 0:
		var itex: Texture2D = composer.get_item_icon(p.selected_obj_idx)
		if itex != null:
			draw_texture_rect(itex, Rect2(cur_pos, Vector2(28, 28)), false)
	elif int(p.selected_gold) > 0:
		if _tex_gold != null:
			draw_texture_rect(_tex_gold, Rect2(cur_pos, Vector2(24, 24)), false)
		_texte_ombre(font, cur_pos + Vector2(14, 24), "%d$" % int(p.selected_gold), HORIZONTAL_ALIGNMENT_LEFT, 48, 10, ThemeFactory.COL_GOLD)
	else:
		var att_ri: int = _cursor_attached_resource(p)
		if att_ri >= 0:
			var rtex: Texture2D = composer.get_resource_icon(att_ri)
			if rtex != null:
				draw_texture_rect(rtex, Rect2(cur_pos, Vector2(24, 24)), false)
			_texte_ombre(font, cur_pos + Vector2(14, 24), "%d" % int(p.selected_resources[att_ri]), HORIZONTAL_ALIGNMENT_LEFT, 40, 10, Color.WHITE)

	if _cursor_textures.is_empty() and _tex_cursor != null:
		var c_cell: float = maxf(1.0, float(_tex_cursor.get_height()))
		var ci: int = clampi(_cur_cursor, 0, maxi(0, int(_tex_cursor.get_width() / c_cell) - 1))
		draw_texture_rect_region(_tex_cursor, Rect2(_mouse_pos, Vector2(24.0, 24.0)), Rect2(float(ci) * c_cell, 0.0, c_cell, c_cell))
