class_name VendettaWindows
extends RefCounted
## Faithful port of ClsIntFenetre.cls & ClsIntConfirmation.cls:
## Renders and handles mouse/wheel/keyboard input for all 8 draggable 320x368 bitmap windows,
## Confirmation dialog (320x160), and Dialogue chat bar.

const WIN_W: float = 320.0
const WIN_H: float = 368.0
const TOP_HUD_SAFE_Y: float = 44.0
const BTN_MOVE_X: float = 256.0
const BTN_MOVE_Y: float = 16.0
const BTN_CLOSE_X: float = 280.0
const BTN_CLOSE_Y: float = 16.0
const SCROLL_X: float = 300.0
const SCROLL_UP_Y: float = 66.0
const SCROLL_TRACK_Y: float = 110.0
const SCROLL_DOWN_Y: float = 308.0

const DEFAULT_POS: Array[Vector2] = [
	Vector2(704, 44),   # 0: Building / Castle (B)
	Vector2(704, 368),  # 1: Resources (R)
	Vector2(64, 44),    # 2: Character (P)
	Vector2(64, 368),   # 3: Skills (T)
	Vector2(384, 44),   # 4: Inventory (I)
	Vector2(384, 368),  # 5: Bestiary (U)
	Vector2(64, 44),    # 6: Map (Tab)
	Vector2(64, 44),    # 7: Objectives (F11)
	Vector2(704, 44),   # 8: Constructions
]

const EQUIP_SLOTS_POS: Array[Vector2] = [
	Vector2(28, 100),   # 0: Main1
	Vector2(260, 100),  # 1: Main2
	Vector2(144, 100),  # 2: Armure
	Vector2(144, 52),   # 3: Tete
	Vector2(144, 148),  # 4: Pieds
	Vector2(202, 100),  # 5: Dos
	Vector2(28, 148),   # 6: Anneau1
	Vector2(260, 148),  # 7: Anneau2
	Vector2(86, 100),   # 8: Bras
	Vector2(28, 52),    # 9: Orbe
	Vector2(202, 148),  # 10: Monture
]

const INV_GRID_POS: Vector2 = Vector2(21.0, 220.0)
const INV_CELL: float = 32.0
const INV_GAP: float = 3.0
const INV_STRIDE: float = INV_CELL + INV_GAP
const INV_COLS: int = 8
const INV_GOLD_RECT := Rect2(120.0, 7.0, 158.0, 24.0)
const HOUSE_INV_TOGGLE_RECT := Rect2(208.0, 193.0, 98.0, 18.0)  # centred between the equipment (ends at 190) and the bag grid (214)

const RES_ROWS: int = 11
const RES_LIST_Y: float = 78.0
const RES_ROW_H: float = 25.0
const RES_SCROLL_UP_RECT := Rect2(294.0, 78.0, 12.0, 16.0)
const RES_SCROLL_TRACK_RECT := Rect2(294.0, 96.0, 12.0, 238.0)
const RES_SCROLL_DOWN_RECT := Rect2(294.0, 336.0, 12.0, 16.0)

const BLD_EMPEROR_RECT := Rect2(258.0, 7.0, 24.0, 24.0)
const BLD_PRIMES_RECT := Rect2(176.0, 7.0, 78.0, 24.0)       # castle: opens the bounty board
const BLD_NATION_RECT := Rect2(94.0, 7.0, 78.0, 24.0)        # castle: what the nation wants (FenetreNation)
const PRIME_Y: float = 46.0
const PRIME_H: float = 104.0
const BLD_REPAS_RECT := Rect2(18.0, 320.0, 138.0, 32.0)      # inn
const BLD_MERCENAIRE_RECT := Rect2(164.0, 320.0, 138.0, 32.0)
const BLD_SERVICE_BTN_RECT := Rect2(194.0, 146.0, 108.0, 26.0)
const BLD_CRAFT_ROWS: int = 8
const BLD_CRAFT_LIST_Y: float = 138.0
const BLD_CRAFT_ROW_H: float = 27.0
const BLD_CRAFT_SCROLL_UP_RECT := Rect2(294.0, 138.0, 12.0, 16.0)
const BLD_CRAFT_SCROLL_TRACK_RECT := Rect2(294.0, 156.0, 12.0, 180.0)
const BLD_CRAFT_SCROLL_DOWN_RECT := Rect2(294.0, 338.0, 12.0, 16.0)

const CHAR_RES_RECT := Rect2(10.0, 318.0, 300.0, 41.0)

const SKILLS_ROWS: int = 13
const SKILLS_LIST_Y: float = 96.0
const SKILLS_ROW_H: float = 20.0
const SKILLS_SCROLL_UP_RECT := Rect2(294.0, 96.0, 12.0, 16.0)
const SKILLS_SCROLL_TRACK_RECT := Rect2(294.0, 114.0, 12.0, 224.0)
const SKILLS_SCROLL_DOWN_RECT := Rect2(294.0, 340.0, 12.0, 16.0)

## Constructions (window 8): a search field and a resource grid sit above the
## list, so this window is CONSTR_DY taller than the others
const CONSTR_DY: float = 80.0
const CONSTR_WIN_H: float = WIN_H + CONSTR_DY
const CONSTR_ROWS: int = 7
const CONSTR_LIST_Y: float = 73.0 + CONSTR_DY
const CONSTR_ROW_H: float = 35.0
const CONSTR_SCROLL_UP_RECT := Rect2(294.0, 73.0 + CONSTR_DY, 12.0, 16.0)
const CONSTR_SCROLL_TRACK_RECT := Rect2(294.0, 91.0 + CONSTR_DY, 12.0, 210.0)
const CONSTR_SCROLL_DOWN_RECT := Rect2(294.0, 303.0 + CONSTR_DY, 12.0, 16.0)
const CONSTR_DEMOLISH_RECT := Rect2(12.0, 330.0 + CONSTR_DY, 152.0, 26.0)
const CONSTR_SEARCH_RECT := Rect2(10.0, 43.0, 300.0, 22.0)
const CONSTR_SEARCH_CLEAR_RECT := Rect2(290.0, 46.0, 16.0, 16.0)
const CONSTR_RES_COLS: int = 17
const CONSTR_RES_CADRE := Rect2(10.0, 99.0, 300.0, 50.0)
const CONSTR_RES_CELL: float = 16.8
const CONSTR_RES_STEP := Vector2(17.3, 21.0)
const CONSTR_RES_ICONE: float = 15.0
const CONSTR_SEARCH_MAX: int = 32

const COL_INK: Color = Color(0.06, 0.05, 0.04, 1.0)
const COL_ORANGE: Color = Color(1.0, 0.5, 0.0, 1.0)

## Title slot of each frame texture, measured on the images; the title is
## centred in it (VB wrote it from (128, 32), off centre in every frame)
const TITRE_DEFAUT := Rect2(16, 16, 232, 32)       # open parchment, left of the button box
const TAILLE_TITRE: int = 12

var composer: AppearanceComposer
var sim: GameSimulation
var renderer: WorldRenderer
var messages: VendettaMessages

var ij: InterfaceJoueur  # player input state (ClsInterface)

# BoutonsInfos 0..9 (windows 0..6, 7 = pause, 8 = objectives window 7, 9 = constructions window 8)
var _infos_vides: Array[bool] = [false, false, false, false, false, false, false, false, false, false]
var info_btn_on: Array[bool]:
	get:
		return ij.boutons_infos if ij != null else _infos_vides
var win_pos: Array[Vector2] = []
var scroll_res: int = 0
var scroll_castle_res: int = 0
var scroll_craft: int = 0
var primes_ouvertes: bool = false   # the castle window shows the bounty board
var nation_ouverte: bool = false    # ... or the page of the nation
var _craft_batiment: int = 0   # the building scroll_craft belongs to (instance id)
var scroll_skills: int = 0
var scroll_constructions: int = 0
var constructions_filter: int = 0  # 0=All, 1=Buildable, 2=Prod./Shops, 3=Gear/Services
var constructions_ressource: int = -1  # resource picked in the grid, -1 = none
var constr_recherche: String = ""        # search field text
var constr_recherche_active: bool = false  # the search field has the keyboard

var skills_sort_mode: int:  # CompetencesTri: 0 = none, 1 = name, 2 = value
	get:
		return ij.competences_tri if ij != null else 1
var skills_show_all: bool:  # CompetencesAfficherToutes
	get:
		return ij != null and ij.competences_toutes
var house_storage_mode: bool:  # Fenetres(4).Bascule = 1
	get:
		return ij != null and ij.bascule == 1

var dragging_win_idx: int = -1
var dragging_mouse_pos: Vector2 = Vector2.ZERO
var hovered_inv_slot: int = -1
var hovered_eq_slot: int = -1
var hovered_house_slot: int = -1
var current_tooltip: String = ""

# Confirmation Popup (ClsIntConfirmation)
var confirm_visible: bool = false
var confirm_kind: int = 0  # 0=Quit, 1=Attack Allies
var confirm_message: String = ""
var confirm_hover: int = -1  # 0=Yes, 1=No

# Chat / Dialogue Bar (state in InterfaceJoueur)
var dialogue_open: bool:
	get:
		return ij != null and ij.afficher_dialogue

# Cached Textures
var _tex_defaut: Texture2D
var _tex_confirm: Texture2D
var _tex_action: Texture2D
var _tex_menu: Texture2D
var _tex_gold: Texture2D
var _tex_demolir: Texture2D
var _map_terrain_tex: Texture2D
var map_expanded: bool = false  # the map window opens small; its button enlarges it
var map_show_resources: bool = false
var map_show_labels: bool = true
## Map: the monster lairs and their people (neutral), apart from the red enemies
const COL_REPAIRE := Color(0.78, 0.42, 0.98)
var map_zoom: float = 1.0
var map_view_center: Vector2 = Vector2(0.5, 0.5)
var map_res_filter: int = -1
var _map_lmb_down: bool = false
var _map_lmb_start: Vector2 = Vector2.ZERO
var _map_pan_start_center: Vector2 = Vector2(0.5, 0.5)
var _map_panning: bool = false
var _dragging_scrollbar_win: int = -1
var _dragging_map_cam: bool = false
var _live_drag_win_idx: int = -1
var _live_drag_offset: Vector2 = Vector2.ZERO
var _bld_hover_part: String = ""
var _bld_hover_row: int = -1
var _bld_hover_col: int = -1
var _char_hover_part: String = ""
var _char_hover_row: int = -1
var _skills_hover_part: String = ""
var _skills_hover_row: int = -1
var _skills_hover_col: int = -1
var _inv_hover_part: String = ""
var _res_hover_part: String = ""
var _res_hover_row: int = -1
var _res_hover_col: int = -1
var _map_hover_part: String = ""
var _map_hover_col: int = -1
var _constr_hover_part: String = ""
var _constr_hover_row: int = -1
var _constr_hover_col: int = -1
var _boites: Dictionary = {}


static func _is_modern_window(wi: int) -> bool:
	return wi == 0 or wi == 1 or wi == 2 or wi == 3 or wi == 4 or wi == 6 or wi == 8


func win_size(wi: int) -> Vector2:
	if wi == 6 and map_expanded:
		var vp: Vector2 = _vp_size()
		return Vector2(minf(520.0, maxf(WIN_W, vp.x - 48.0)), minf(568.0, maxf(WIN_H, vp.y - TOP_HUD_SAFE_Y - 8.0)))
	if wi == 8:
		return Vector2(WIN_W, CONSTR_WIN_H)
	return Vector2(WIN_W, WIN_H)


static func _btn_close_pos(wi: int, win_w: float = WIN_W) -> Vector2:
	return Vector2(win_w - 32.0, 7.0) if _is_modern_window(wi) else Vector2(BTN_CLOSE_X, BTN_CLOSE_Y)


static func _map_header_btn_rect(idx: int, win_w: float) -> Rect2:
	match idx:
		0: return Rect2(win_w - 116.0, 7.0, 24.0, 24.0)
		1: return Rect2(win_w - 88.0, 7.0, 24.0, 24.0)
		_: return Rect2(win_w - 60.0, 7.0, 24.0, 24.0)


static func _map_filter_rect(idx: int, win_h: float) -> Rect2:
	match idx:
		0: return Rect2(12.0, win_h - 28.0, 78.0, 20.0)
		_: return Rect2(94.0, win_h - 28.0, 58.0, 20.0)


static func _map_zoom_reset_rect(mr: Rect2) -> Rect2:
	return Rect2(mr.end.x - 42.0, mr.position.y + 6.0, 36.0, 18.0)


static func _map_terrain_res_types() -> Array[int]:
	var out: Array[int] = []
	for tr in GameDB.terrain_resources:
		var rt: int = int(tr.get("resource_type", -1))
		if rt >= 0 and not out.has(rt):
			out.append(rt)
	return out


static func _map_res_sub_rect(slot: int) -> Rect2:
	if slot <= 0:
		return Rect2(14.0, 46.0, 34.0, 20.0)
	return Rect2(52.0 + float(slot - 1) * 25.0, 46.0, 22.0, 20.0)


static func _clip_segment_to_rect(a: Vector2, b: Vector2, r: Rect2) -> Array:
	var dx: float = b.x - a.x
	var dy: float = b.y - a.y
	var t0: float = 0.0
	var t1: float = 1.0
	var p_vals: Array[float] = [-dx, dx, -dy, dy]
	var q_vals: Array[float] = [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y]
	for i in range(4):
		var pv: float = p_vals[i]
		var qv: float = q_vals[i]
		if absf(pv) < 1e-6:
			if qv < 0.0:
				return []
		else:
			var t: float = qv / pv
			if pv < 0.0:
				if t > t1:
					return []
				if t > t0:
					t0 = t
			else:
				if t < t0:
					return []
				if t < t1:
					t1 = t
	return [a + (b - a) * t0, a + (b - a) * t1]


static func _res_bulk_rect(j: int) -> Rect2:
	match j:
		0: return Rect2(180.0, 46.0, 38.0, 20.0)
		1: return Rect2(221.0, 46.0, 38.0, 20.0)
		_: return Rect2(262.0, 46.0, 42.0, 20.0)


static func _res_eat_rect(row: int) -> Rect2:
	return Rect2(176.0, RES_LIST_Y + float(row) * RES_ROW_H + 1.5, 22.0, 21.0)


static func _res_row_btn_rect(row: int, j: int) -> Rect2:
	var xs: Array[float] = [202.0, 230.0, 258.0]
	var ws: Array[float] = [26.0, 26.0, 31.0]
	return Rect2(xs[j], RES_LIST_Y + float(row) * RES_ROW_H + 1.5, ws[j], 21.0)


static func _scroll_from_y(ly: float, track: Rect2, max_sc: int) -> int:
	if max_sc <= 0:
		return 0
	var frac: float = clampf((ly - track.position.y) / maxf(1.0, track.size.y), 0.0, 1.0)
	return clampi(int(round(frac * float(max_sc))), 0, max_sc)


static func _res_scroll_from_y(ly: float, max_sc: int) -> int:
	return _scroll_from_y(ly, RES_SCROLL_TRACK_RECT, max_sc)


static func _bld_castle_repair_rect(j: int) -> Rect2:
	return _res_bulk_rect(j)


static func _bld_trade_btn_rect(row: int, j: int) -> Rect2:
	return _res_row_btn_rect(row, j)


static func _bld_gold_btn_rect(j: int) -> Rect2:
	var xs: Array[float] = [202.0, 230.0, 258.0]
	var ws: Array[float] = [26.0, 26.0, 31.0]
	return Rect2(xs[j], 77.5, ws[j], 21.0)


static func _bld_shop_btn_rect(j: int) -> Rect2:
	var xs: Array[float] = [202.0, 230.0, 258.0]
	var ws: Array[float] = [26.0, 26.0, 31.0]
	return Rect2(xs[j], 145.5, ws[j], 21.0)


static func _bld_cuir_btn_rect(j: int) -> Rect2:
	return Rect2(210.0 + 45.0 * float(j), 284.0, 42.0, 22.0)


static func _prime_carte_rect(k: int) -> Rect2:
	return Rect2(10.0, PRIME_Y + PRIME_H * float(k), 300.0, PRIME_H - 6.0)


static func _prime_btn_rect(k: int) -> Rect2:
	return Rect2(196.0, PRIME_Y + PRIME_H * float(k) + 66.0, 106.0, 24.0)


static func _bld_craft_obj_icon_rect(row: int) -> Rect2:
	return Rect2(16.0, BLD_CRAFT_LIST_Y + float(row) * BLD_CRAFT_ROW_H + 1.5, 24.0, 23.0)


static func _bld_craft_obj_hit_rect(row: int, in_own_house: bool) -> Rect2:
	return Rect2(13.0, BLD_CRAFT_LIST_Y + float(row) * BLD_CRAFT_ROW_H, 206.0 if in_own_house else 278.0, 26.0)


static func _bld_craft_btn_rect(row: int) -> Rect2:
	return Rect2(222.0, BLD_CRAFT_LIST_Y + float(row) * BLD_CRAFT_ROW_H + 1.5, 26.0, 23.0)


static func _skills_btn_rect(i: int) -> Rect2:
	match i:
		0: return Rect2(52.0, 46.0, 36.0, 20.0)
		1: return Rect2(91.0, 46.0, 38.0, 20.0)
		2: return Rect2(132.0, 46.0, 38.0, 20.0)
		_: return Rect2(204.0, 46.0, 100.0, 20.0)


static func _wrap_text(font: Font, text: String, max_w: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	var cleaned: String = text.replace("#", "\n")
	for para in cleaned.split("\n"):
		var trimmed: String = para.strip_edges()
		if trimmed.is_empty():
			continue
		var words: PackedStringArray = trimmed.split(" ", false)
		var cur: String = ""
		for w in words:
			var cand: String = w if cur.is_empty() else (cur + " " + w)
			if not cur.is_empty() and font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_w:
				lines.append(cur)
				cur = w
			else:
				cur = cand
		if not cur.is_empty():
			lines.append(cur)
	return lines


func _is_building_trade_mode(p: VendettaCharacter) -> bool:
	return p.in_own_castle or p.in_other_castle or _occupied_is_market(p)


static func _inv_grid_slot_pos(si: int) -> Vector2:
	return Vector2(INV_GRID_POS.x + float(si % INV_COLS) * INV_STRIDE, INV_GRID_POS.y + float(si / INV_COLS) * INV_STRIDE)


func init_assets(p_composer: AppearanceComposer) -> void:
	composer = p_composer
	win_pos.clear()
	for p in DEFAULT_POS:
		win_pos.append(p)
	_tex_defaut = composer.get_tex("Fenetres/Fenetre-Defaut")
	_tex_confirm = composer.get_tex("Fenetres/Fenêtre-Confirmation")
	_tex_action = composer.get_tex("Boutons/Action")
	_tex_menu = composer.get_tex("Boutons/Menu")
	_tex_gold = composer.get_tex("Ressources/Pieces d or")   # money: coins, not the ore
	_tex_demolir = composer.get_demolish_icon()


func _vp_size() -> Vector2:
	if renderer != null:
		var rsz: Vector2 = renderer.get_viewport_rect().size
		if rsz.x > 0.0 and rsz.y > 0.0:
			return Vector2(maxf(640.0, rsz.x), maxf(480.0, rsz.y))
	return Vector2(1024.0, 768.0)


func _clamp_win_pos(wi: int, pos: Vector2) -> Vector2:
	var vp: Vector2 = _vp_size()
	var ws: Vector2 = win_size(wi)
	var min_y: float = minf(TOP_HUD_SAFE_Y, maxf(0.0, vp.y - ws.y))
	return Vector2(
		clampf(pos.x, 0.0, maxf(0.0, vp.x - ws.x)),
		clampf(pos.y, min_y, maxf(min_y, vp.y - ws.y))
	)


func clamp_to_viewport() -> void:
	for i in range(win_pos.size()):
		win_pos[i] = _clamp_win_pos(i, win_pos[i])


func bind(p_sim: GameSimulation, p_renderer: WorldRenderer, p_msgs: VendettaMessages) -> void:
	sim = p_sim
	renderer = p_renderer
	messages = p_msgs
	_map_terrain_tex = null
	map_zoom = 1.0
	map_view_center = Vector2(0.5, 0.5)
	map_res_filter = -1
	_map_lmb_down = false
	_map_panning = false
	scroll_constructions = 0
	constructions_filter = 0
	constructions_ressource = -1
	constr_recherche = ""
	constr_recherche_active = false
	_build_map_texture()
	var vp: Vector2 = _vp_size()
	if win_pos.size() >= 9:
		win_pos[0] = Vector2(maxf(0.0, vp.x - WIN_W), TOP_HUD_SAFE_Y)
		win_pos[1] = Vector2(maxf(0.0, vp.x - WIN_W), minf(368.0, maxf(TOP_HUD_SAFE_Y, vp.y - WIN_H)))
		win_pos[3] = Vector2(64.0, minf(368.0, maxf(TOP_HUD_SAFE_Y, vp.y - WIN_H)))
		win_pos[4] = Vector2(maxf(0.0, (vp.x - WIN_W) * 0.5), TOP_HUD_SAFE_Y)
		win_pos[5] = Vector2(maxf(0.0, (vp.x - WIN_W) * 0.5), minf(368.0, maxf(TOP_HUD_SAFE_Y, vp.y - WIN_H)))
		win_pos[8] = Vector2(maxf(0.0, vp.x - WIN_W), TOP_HUD_SAFE_Y)
		clamp_to_viewport()


func _build_map_texture() -> void:
	if sim == null or sim.world == null:
		return
	if GameConfig.use_premade_map and not GameConfig.premade_map_name.is_empty():
		var cp: String = GameDB.get_map_dir(GameConfig.premade_map_name) + "Carte.png"
		if ResourceLoader.exists(cp):
			_map_terrain_tex = load(cp) as Texture2D
			return
	var w: int = maxi(1, sim.world.width)
	var h: int = maxi(1, sim.world.height)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var pal: Array[Color] = [
		Color(0.28, 0.62, 0.14),  # 0: Plaine
		Color(0.18, 0.48, 0.12),  # 1: Herbe
		Color(0.68, 0.54, 0.30),  # 2: Terre
		Color(0.90, 0.80, 0.44),  # 3: Desert
		Color(0.50, 0.48, 0.42),  # 4: Montagne
		Color(0.66, 0.64, 0.68),  # 5: Route
		Color(0.60, 0.56, 0.62),  # 6: Muraille1
		Color(0.60, 0.56, 0.62),  # 7: Muraille2
		Color(0.60, 0.56, 0.62),  # 8: Muraille3
		Color(0.60, 0.56, 0.62),  # 9: Muraille4
		Color(0.94, 0.96, 0.98),  # 10: Neige
		Color(0.14, 0.44, 0.72),  # 11: Eau
	]
	var forets: PackedByteArray = sim.world.forets() if Foret.actives(sim) else PackedByteArray()
	for ty in range(h):
		for tx in range(w):
			var t: int = clampi(sim.world.terrain_type[ty * w + tx], 0, pal.size() - 1)
			var bois: bool = forets.size() > 0 and forets[ty * w + tx] > 0
			img.set_pixel(tx, ty, pal[t] if not bois else (Color(0.55, 0.68, 0.62) if t == WorldMap.T_NEIGE else Color(0.09, 0.32, 0.12)))
	_map_terrain_tex = ImageTexture.create_from_image(img)


## Actionner_Boutons_Infos
func toggle_info_button(btn_idx: int) -> void:
	if ij == null or btn_idx < 0 or btn_idx >= info_btn_on.size():
		return
	ij.actionner_boutons_infos(btn_idx)


## Fermer_Toutes_les_fenetres
func close_all() -> void:
	if ij != null:
		ij.fermer_toutes_les_fenetres()
	dragging_win_idx = -1
	_live_drag_win_idx = -1
	_dragging_scrollbar_win = -1
	_map_lmb_down = false
	_map_panning = false


func is_window_visible(win_idx: int) -> bool:
	if sim == null:
		return false
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return false
	match win_idx:
		0:
			var in_any: bool = p.in_own_house or p.in_other_house or p.in_own_castle or p.in_other_castle
			var alive_or_temple: bool = p.alive or ((p.in_own_house or p.in_other_house) and _occupied_service(p) == 1)
			return info_btn_on[0] and (in_any and alive_or_temple or MarcheNeutre.ici(sim, p) != null)
		1: return info_btn_on[1]   # (hidden from the dead in VB; now they may look, see _consulter)
		2: return info_btn_on[2]
		3: return info_btn_on[3]
		4: return info_btn_on[4]
		6: return info_btn_on[6]
		7: return info_btn_on[8] and not sim.objectives.is_empty()
		8: return info_btn_on[9]
	return false


func _occupied_service(p: VendettaCharacter) -> int:
	if sim == null:
		return 0
	var hid: int = p.id if p.in_own_house else p.target_house_id
	var h: VendettaBuilding = sim.get_house(hid)
	return h.service_type if h != null else 0


## FenetreConfirmation.Afficher_Fenetre (the game keeps running)
func open_confirmation(kind: int) -> void:
	confirm_kind = kind
	confirm_message = GameDB.tr_iface("MessageConfirmationQuitter", "Voulez-vous vraiment quitter la partie ?") if kind == 0 else GameDB.tr_iface("MessageConfirmationAttaquer", "Voulez-vous vraiment attaquer vos alliés ?")
	confirm_visible = true


## FenetreConfirmation.Valider: returns "quit" when leaving the game
func validate_confirmation() -> String:
	confirm_visible = false
	if confirm_kind == 0:
		return "quit"
	elif confirm_kind == 1 and sim != null:
		sim.cmd_attack_allies()
		return "allies"
	return ""


## FenetreConfirmation.Annuler: also releases the pause button
func cancel_confirmation() -> void:
	confirm_visible = false
	if info_btn_on[7]:
		toggle_info_button(7)


func _visible_order() -> Array[int]:
	## Exact Z/draw order from ClsInterface.Afficher: 4, 0, 1, 2, 3, 6, 7, 8 (5 bestiary removed)
	var out: Array[int] = []
	for wi in [4, 0, 1, 2, 3, 6, 7, 8]:
		if is_window_visible(wi):
			out.append(wi)
	return out


func handle_mouse_motion(mpos: Vector2) -> void:
	dragging_mouse_pos = mpos
	if _live_drag_win_idx >= 0:
		if is_window_visible(_live_drag_win_idx):
			win_pos[_live_drag_win_idx] = _clamp_win_pos(_live_drag_win_idx, mpos - _live_drag_offset)
		else:
			_live_drag_win_idx = -1
	if _dragging_scrollbar_win == 0:
		if is_window_visible(0) and sim != null and sim.get_player() != null:
			var p_sc: VendettaCharacter = sim.get_player()
			if _is_building_trade_mode(p_sc):
				var max_sc0: int = maxi(0, GameDB.resources.size() - RES_ROWS)
				scroll_castle_res = _scroll_from_y(mpos.y - win_pos[0].y, RES_SCROLL_TRACK_RECT, max_sc0)
				scroll_res = scroll_castle_res
			else:
				var max_cs0: int = _max_scroll_craft(p_sc)
				scroll_craft = _scroll_from_y(mpos.y - win_pos[0].y, BLD_CRAFT_SCROLL_TRACK_RECT, max_cs0)
		else:
			_dragging_scrollbar_win = -1
	elif _dragging_scrollbar_win == 1:
		if is_window_visible(1):
			var max_sc: int = maxi(0, GameDB.resources.size() - RES_ROWS)
			scroll_res = _res_scroll_from_y(mpos.y - win_pos[1].y, max_sc)
			scroll_castle_res = scroll_res
		else:
			_dragging_scrollbar_win = -1
	elif _dragging_scrollbar_win == 3:
		if is_window_visible(3):
			var max_sk: int = maxi(0, _tab_comp().size() - SKILLS_ROWS)
			scroll_skills = _scroll_from_y(mpos.y - win_pos[3].y, SKILLS_SCROLL_TRACK_RECT, max_sk)
		else:
			_dragging_scrollbar_win = -1
	elif _dragging_scrollbar_win == 8:
		if is_window_visible(8) and sim != null and sim.get_player() != null:
			var max_c8: int = maxi(0, _constructions_list(sim.get_player()).size() - CONSTR_ROWS)
			scroll_constructions = _scroll_from_y(mpos.y - win_pos[8].y, CONSTR_SCROLL_TRACK_RECT, max_c8)
		else:
			_dragging_scrollbar_win = -1
	if _dragging_map_cam and is_window_visible(6):
		_pan_from_map_pos(mpos - win_pos[6])
	if _map_lmb_down:
		if is_window_visible(6):
			var mr: Rect2 = _map_fit_rect()
			var delta: Vector2 = (mpos - win_pos[6]) - _map_lmb_start
			if delta.length() >= 4.0:
				_map_panning = true
			if _map_panning:
				var inv_z: float = 1.0 / maxf(1.0, map_zoom)
				map_view_center = _map_pan_start_center - Vector2(
					delta.x / maxf(1.0, mr.size.x),
					delta.y / maxf(1.0, mr.size.y)
				) * inv_z
				map_view_center = _map_view_norm_rect().get_center()
		else:
			_map_lmb_down = false
			_map_panning = false


## Mouse wheel of MoteurJeu (Defilement_Haut / Defilement_Bas): zooms the map
## when hovering window 6's map rect; otherwise scrolls every visible window
## among 0, 1, 3 and 5 wherever the mouse is. Windows 0 and 1 share the
## resource list offset. dir = +1 wheel up, -1 wheel down.
func handle_mouse_wheel(mpos: Vector2, dir: int) -> bool:
	if sim == null:
		return false
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return false
	var vis: Array[int] = _visible_order()
	for idx in range(vis.size() - 1, -1, -1):
		var wi: int = vis[idx]
		if Rect2(win_pos[wi], win_size(wi)).has_point(mpos):
			if wi == 6:
				var lp: Vector2 = mpos - win_pos[6]
				var mr: Rect2 = _map_fit_rect()
				if mr.has_point(lp):
					var vn_old: Rect2 = _map_view_norm_rect()
					var fx: float = clampf((lp.x - mr.position.x) / maxf(1.0, mr.size.x), 0.0, 1.0)
					var fy: float = clampf((lp.y - mr.position.y) / maxf(1.0, mr.size.y), 0.0, 1.0)
					var anchor := Vector2(vn_old.position.x + fx * vn_old.size.x, vn_old.position.y + fy * vn_old.size.y)
					var new_zoom: float = map_zoom * 1.35 if dir > 0 else map_zoom / 1.35
					new_zoom = clampf(new_zoom, 1.0, 6.0)
					if new_zoom < 1.05:
						new_zoom = 1.0
					map_zoom = new_zoom
					var new_span: float = 1.0 / map_zoom
					map_view_center = Vector2(
						anchor.x - (fx - 0.5) * new_span,
						anchor.y - (fy - 0.5) * new_span
					)
					map_view_center = _map_view_norm_rect().get_center()
					return true
			break
	var max_res: int = maxi(0, GameDB.resources.size() - 11)
	var fabrique: bool = p.in_own_house or (p.in_other_house and _occupied_is_factory(p))
	if is_window_visible(0) or is_window_visible(1):
		if dir > 0:
			if is_window_visible(0) and fabrique and scroll_craft > 0:
				scroll_craft -= 1
			scroll_res = maxi(0, scroll_res - 1)
		else:
			if fabrique and scroll_craft < _max_scroll_craft(p):
				scroll_craft += 1
			scroll_res = mini(max_res, scroll_res + 1)
		scroll_castle_res = scroll_res
	if is_window_visible(3):
		scroll_skills = clampi(scroll_skills - dir, 0, maxi(0, _tab_comp().size() - SKILLS_ROWS))
	if is_window_visible(8):
		scroll_constructions = clampi(scroll_constructions - dir, 0, maxi(0, _constructions_list(p).size() - CONSTR_ROWS))
	return true


func _max_scroll_craft(p: VendettaCharacter) -> int:
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id)
	if h == null:
		return 0
	return maxi(0, (GameDB.buildings[h.building_type].get("crafted_objects", []) as Array).size() - 8)


func _occupied_is_factory(p: VendettaCharacter) -> bool:
	if sim == null or not (p.in_own_house or p.in_other_house):
		return false
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id)
	return h != null and h.is_factory and not h.is_market


func handle_mouse_button(mpos: Vector2, btn: int, pressed: bool, ctrl: bool, shift: bool) -> Dictionary:
	## Returns { "consumed": bool, "action": String }
	if _dragging_map_cam and btn == MOUSE_BUTTON_RIGHT and not pressed:
		_dragging_map_cam = false
		return {"consumed": true, "action": ""}
	if _map_lmb_down:
		if btn == MOUSE_BUTTON_LEFT and not pressed:
			var was_pan: bool = _map_panning
			_map_lmb_down = false
			_map_panning = false
			if not was_pan and is_window_visible(6):
				var lp_rel: Vector2 = mpos - win_pos[6]
				var mr_rel: Rect2 = _map_fit_rect()
				if mr_rel.has_point(lp_rel) and ij != null:
					var w_pt: Vector2 = _map_rect_to_world(lp_rel, mr_rel)
					ij.clic_carte(w_pt.x, w_pt.y, true, false)
			return {"consumed": true, "action": ""}
		if pressed:
			_map_lmb_down = false
			_map_panning = false
	if _dragging_scrollbar_win >= 0 and btn == MOUSE_BUTTON_LEFT and not pressed:
		_dragging_scrollbar_win = -1
		return {"consumed": true, "action": ""}
	if _live_drag_win_idx >= 0:
		if btn == MOUSE_BUTTON_LEFT and not pressed:
			_live_drag_win_idx = -1
			return {"consumed": true, "action": ""}
		if pressed:
			_live_drag_win_idx = -1

	if confirm_visible:
		var vp: Vector2 = _vp_size()
		var cx: float = (vp.x - 320.0) * 0.5
		var cy: float = (vp.y - 160.0) * 0.5
		if pressed:
			if Rect2(cx + 64.0, cy + 100.0, 32.0, 32.0).has_point(mpos):
				return {"consumed": true, "action": validate_confirmation()}
			elif Rect2(cx + 224.0, cy + 100.0, 32.0, 32.0).has_point(mpos):
				cancel_confirmation()
				return {"consumed": true, "action": ""}
		return {"consumed": Rect2(cx, cy, 320.0, 160.0).has_point(mpos), "action": ""}

	if dragging_win_idx >= 0 and pressed:
		if btn == MOUSE_BUTTON_LEFT:
			win_pos[dragging_win_idx] = _clamp_win_pos(dragging_win_idx, Vector2(mpos.x - BTN_MOVE_X - 12.0, mpos.y - BTN_MOVE_Y - 12.0))
		dragging_win_idx = -1
		return {"consumed": true, "action": ""}

	if sim == null:
		return {"consumed": false, "action": ""}
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return {"consumed": false, "action": ""}

	# Iterate top-most visible window first
	var vis: Array[int] = _visible_order()
	for idx in range(vis.size() - 1, -1, -1):
		var wi: int = vis[idx]
		var wp: Vector2 = win_pos[wi]
		var ws: Vector2 = win_size(wi)
		if not Rect2(wp, ws).has_point(mpos):
			continue
		if not pressed:
			return {"consumed": true, "action": ""}
		var lp: Vector2 = mpos - wp

		# Common Close & Move buttons
		if Rect2(_btn_close_pos(wi, ws.x), Vector2(24.0, 24.0)).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT:
				toggle_info_button(8 if wi == 7 else (InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS if wi == 8 else wi))
				sim.sfx_requested.emit(GameDB.get_click_sound())
			return {"consumed": true, "action": ""}
		if not _is_modern_window(wi) and Rect2(BTN_MOVE_X, BTN_MOVE_Y, 24.0, 24.0).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT:
				dragging_win_idx = wi
			elif btn == MOUSE_BUTTON_RIGHT:
				win_pos[wi] = _clamp_win_pos(wi, DEFAULT_POS[wi])
			return {"consumed": true, "action": ""}

		if not p.alive and wi in [1, 4] and _consulter(wi, lp, btn, p):
			return {"consumed": true, "action": ""}
		match wi:
			0: _click_win_building(lp, btn, ctrl, shift, p)
			1: _click_win_resources(lp, btn, ctrl, p)
			2: _click_win_character(lp, btn)
			3: _click_win_skills(lp, btn, p)
			4: _click_win_inventory(lp, btn, ctrl, p)
			6: _click_win_map(lp, btn, pressed, p)
			8: _click_win_constructions(lp, btn, ctrl, p)
		return {"consumed": true, "action": ""}

	return {"consumed": false, "action": ""}


var _au_marche: bool = false

## The dead look at their things without touching them: only moving the window
## and scrolling. False: the click goes on.
func _consulter(wi: int, lp: Vector2, btn: int, _p: VendettaCharacter) -> bool:
	if lp.y < 38.0 or (wi == 1 and (RES_SCROLL_UP_RECT.has_point(lp) or RES_SCROLL_DOWN_RECT.has_point(lp) or RES_SCROLL_TRACK_RECT.has_point(lp))):
		return false
	if btn == MOUSE_BUTTON_LEFT:
		_live_drag_win_idx = wi
		_live_drag_offset = lp
	return true


## Window 0 (building / castle) buttons -> InterfaceJoueur (Interieur_Boutons)
func _click_win_building(lp: Vector2, btn: int, ctrl: bool, shift: bool, p: VendettaCharacter) -> void:
	var neutre: Fief = MarcheNeutre.ici(sim, p)
	if neutre != null:
		if btn == MOUSE_BUTTON_LEFT and not FenetreMarche.clic(self, neutre, lp, p):
			_live_drag_win_idx = 0
			_live_drag_offset = lp
		return
	var gauche: bool = btn == MOUSE_BUTTON_LEFT
	var droit: bool = btn == MOUSE_BUTTON_RIGHT
	var in_castle: bool = p.in_own_castle or p.in_other_castle
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id) if (p.in_own_house or p.in_other_house) else null
	if in_castle or (h != null and h.is_market):
		if in_castle:
			if BLD_EMPEROR_RECT.has_point(lp):
				if gauche or droit:
					ij.bouton_empereur()
				return
			if FenetreNation.possible(sim, p):
				if BLD_NATION_RECT.has_point(lp):
					if gauche:
						nation_ouverte = not nation_ouverte
						primes_ouvertes = false
					return
				if nation_ouverte and lp.y >= 38.0:
					if gauche:
						FenetreNation.clic(self, lp, p)
					return
			if _a_des_primes(p):
				if BLD_PRIMES_RECT.has_point(lp):
					if gauche:
						primes_ouvertes = not primes_ouvertes
						nation_ouverte = false
					return
				if primes_ouvertes and lp.y >= 38.0:
					for k in range(sim.fiefs[p.fief_id].primes.size()):
						if gauche and _prime_btn_rect(k).has_point(lp) and Primes.gagnee(p, sim.fiefs[p.fief_id].primes[k]):
							sim.cmd_perso_encaisser_prime(p.id, k)
							return
					if gauche:
						_live_drag_win_idx = 0
						_live_drag_offset = lp
					return
			for j in range(3):
				if _bld_castle_repair_rect(j).has_point(lp):
					if gauche:
						ij.bouton_restauration(j)
					return
		var max_sc: int = maxi(0, GameDB.resources.size() - RES_ROWS)
		if max_sc > 0:
			if RES_SCROLL_UP_RECT.has_point(lp):
				if gauche:
					scroll_castle_res = maxi(0, scroll_castle_res - 1)
					scroll_res = scroll_castle_res
				return
			if RES_SCROLL_DOWN_RECT.has_point(lp):
				if gauche:
					scroll_castle_res = mini(max_sc, scroll_castle_res + 1)
					scroll_res = scroll_castle_res
				return
			if RES_SCROLL_TRACK_RECT.has_point(lp):
				if gauche:
					scroll_castle_res = _scroll_from_y(lp.y, RES_SCROLL_TRACK_RECT, max_sc)
					scroll_res = scroll_castle_res
					_dragging_scrollbar_win = 0
				return
		for row in range(RES_ROWS):
			var r_idx: int = row + scroll_castle_res
			if r_idx >= GameDB.resources.size(): break
			for j in range(3):
				if _bld_trade_btn_rect(row, j).has_point(lp):
					if gauche:
						ij.bouton_acheter_chateau(r_idx, j)
					return
		if gauche:
			_live_drag_win_idx = 0
			_live_drag_offset = lp
		elif droit and lp.y < 38.0:
			win_pos[0] = DEFAULT_POS[0]
			clamp_to_viewport()
		return

	if h == null:
		return
	if p.in_own_house:
		for j in range(3):
			if _bld_gold_btn_rect(j).has_point(lp):
				if gauche:
					ij.bouton_argent_maison_prendre(j)
				return
	if h.is_shop and not h.is_factory and h.built:
		for j in range(3):
			if _bld_shop_btn_rect(j).has_point(lp):
				if gauche:
					if p.in_own_house:
						ij.bouton_stock_maison_prendre(j)
					else:
						ij.bouton_acheter_maison(j)
				return
	if Auberge.est_auberge(h.building_type) and h.built and gauche:
		if BLD_REPAS_RECT.has_point(lp):
			sim.cmd_perso_manger_auberge(p.id, h.id)
			return
		if BLD_MERCENAIRE_RECT.has_point(lp):
			sim.cmd_perso_engager(p.id, h.id)
			return
	if Chasse.est_cabane(h.building_type) and h.built and gauche:
		for j in range(2):
			if _bld_cuir_btn_rect(j).has_point(lp):
				sim.cmd_perso_prendre_cuir(p.id, h.id, 1.0 if j == 0 else Chasse.MAX_CUIR)
				return
	if h.service_type > 0 and h.built and h.max_stock > 0.0:
		if BLD_SERVICE_BTN_RECT.has_point(lp):
			ij.bouton_service(gauche, droit)
			return
	if h.is_factory and h.built:
		var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
		var max_cs: int = maxi(0, co.size() - BLD_CRAFT_ROWS)
		if max_cs > 0:
			if BLD_CRAFT_SCROLL_UP_RECT.has_point(lp):
				if gauche:
					scroll_craft = maxi(0, scroll_craft - 1)
				return
			if BLD_CRAFT_SCROLL_DOWN_RECT.has_point(lp):
				if gauche:
					scroll_craft = mini(max_cs, scroll_craft + 1)
				return
			if BLD_CRAFT_SCROLL_TRACK_RECT.has_point(lp):
				if gauche:
					scroll_craft = _scroll_from_y(lp.y, BLD_CRAFT_SCROLL_TRACK_RECT, max_cs)
					_dragging_scrollbar_win = 0
				return
		for row in range(BLD_CRAFT_ROWS):
			var r_slot: int = row + scroll_craft
			if r_slot >= co.size(): break
			var actif: bool = _bouton_fabriquer_actif(p, h, r_slot)
			if p.in_own_house and _bld_craft_btn_rect(row).has_point(lp):
				ij.bouton_fabriquer(r_slot, gauche, droit, ctrl, shift, actif)
				return
			if _bld_craft_obj_hit_rect(row, p.in_own_house).has_point(lp):
				ij.bouton_objets_maison(r_slot, gauche, droit, ctrl, shift, actif)
				return
	if gauche:
		_live_drag_win_idx = 0
		_live_drag_offset = lp
	elif droit and lp.y < 38.0:
		win_pos[0] = DEFAULT_POS[0]
		clamp_to_viewport()


## BoutonsFabriquer(i).Enabled: age reached and PeutConstruire_Objet
func _bouton_fabriquer_actif(p: VendettaCharacter, h: VendettaBuilding, i: int) -> bool:
	if not p.in_own_house:
		return false
	var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
	var oi: int = int(co[i]) if i < co.size() else -1
	if int(VB.of(oi, "age", 1)) - 1 > sim.fiefs[p.fief_id].age:
		return false
	return p.peut_construire_objet(i, h)


## Window 1 (character resources) buttons
func _click_win_resources(lp: Vector2, btn: int, _ctrl: bool, p: VendettaCharacter) -> void:
	var gauche: bool = btn == MOUSE_BUTTON_LEFT
	var droit: bool = btn == MOUSE_BUTTON_RIGHT
	# Gold pill -> LMB take 100, RMB take all
	if INV_GOLD_RECT.has_point(lp):
		ij.bouton_argent_prendre(gauche, droit)
		return
	# Own house: gold deposit; elsewhere: the three "all resources" buttons
	for j in range(3):
		if _res_bulk_rect(j).has_point(lp):
			if p.in_own_house and not _occupied_is_market(p):
				if gauche:
					ij.bouton_transfert_argent_perso(j)
			elif gauche or droit:
				ij.bouton_commerce_global(j, droit)
			return
	var max_sc: int = maxi(0, GameDB.resources.size() - RES_ROWS)
	if max_sc > 0:
		if RES_SCROLL_UP_RECT.has_point(lp):
			if gauche:
				scroll_res = maxi(0, scroll_res - 1)
				scroll_castle_res = scroll_res
			return
		if RES_SCROLL_DOWN_RECT.has_point(lp):
			if gauche:
				scroll_res = mini(max_sc, scroll_res + 1)
				scroll_castle_res = scroll_res
			return
		if RES_SCROLL_TRACK_RECT.has_point(lp):
			if gauche:
				scroll_res = _res_scroll_from_y(lp.y, max_sc)
				scroll_castle_res = scroll_res
				_dragging_scrollbar_win = 1
			return
	var sm: VendettaBuilding = sim.get_house(p.id)
	var shop_res: int = int(GameDB.buildings[sm.building_type].get("crafted_resource", -1)) if p.in_own_house and sm != null and sm.is_shop and sm.max_stock > 0.0 and sm.building_type >= 0 else -1
	for row in range(RES_ROWS):
		var r_idx: int = row + scroll_res
		if r_idx >= GameDB.resources.size(): break
		if bool(GameDB.resources[r_idx].get("edible", false)) and _res_eat_rect(row).has_point(lp):
			if gauche:
				ij.bouton_manger(r_idx)
			return
		for j in range(3):
			if _res_row_btn_rect(row, j).has_point(lp):
				if shop_res == r_idx:
					# BoutonsTransfertStockPerso cover the trade buttons of the product row
					if gauche:
						ij.bouton_transfert_stock_perso(j)
				elif gauche or droit:
					ij.bouton_commerce_perso(r_idx, j, droit)
				return
	if gauche:
		_live_drag_win_idx = 1
		_live_drag_offset = lp
	elif droit and lp.y < 38.0:
		win_pos[1] = DEFAULT_POS[1]
		clamp_to_viewport()


func _occupied_is_market(p: VendettaCharacter) -> bool:
	if sim == null or not (p.in_own_house or p.in_other_house):
		return false
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id)
	return h != null and h.is_market


func _click_win_character(lp: Vector2, btn: int) -> void:
	if btn == MOUSE_BUTTON_LEFT:
		_live_drag_win_idx = 2
		_live_drag_offset = lp
	elif btn == MOUSE_BUTTON_RIGHT and lp.y < 38.0:
		win_pos[2] = DEFAULT_POS[2]
		clamp_to_viewport()


## Window 3: sort buttons 0..2 and "show all" (3)
func _click_win_skills(lp: Vector2, btn: int, _p: VendettaCharacter) -> void:
	for i in range(4):
		if _skills_btn_rect(i).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT or btn == MOUSE_BUTTON_RIGHT:
				if ij.bouton_competences(i):
					scroll_skills = 0
			return
	var max_sc: int = maxi(0, _tab_comp().size() - SKILLS_ROWS)
	if max_sc > 0:
		if SKILLS_SCROLL_UP_RECT.has_point(lp):
			if btn == MOUSE_BUTTON_LEFT:
				scroll_skills = maxi(0, scroll_skills - 1)
			return
		if SKILLS_SCROLL_DOWN_RECT.has_point(lp):
			if btn == MOUSE_BUTTON_LEFT:
				scroll_skills = mini(max_sc, scroll_skills + 1)
			return
		if SKILLS_SCROLL_TRACK_RECT.has_point(lp):
			if btn == MOUSE_BUTTON_LEFT:
				scroll_skills = _scroll_from_y(lp.y, SKILLS_SCROLL_TRACK_RECT, max_sc)
				_dragging_scrollbar_win = 3
			return
	if btn == MOUSE_BUTTON_LEFT:
		_live_drag_win_idx = 3
		_live_drag_offset = lp
	elif btn == MOUSE_BUTTON_RIGHT and lp.y < 38.0:
		win_pos[3] = DEFAULT_POS[3]
		clamp_to_viewport()


## Window 4: inventory, house inventory (Bascule) and equipment slots
func _click_win_inventory(lp: Vector2, btn: int, ctrl: bool, p: VendettaCharacter) -> void:
	var gauche: bool = btn == MOUSE_BUTTON_LEFT
	var droit: bool = btn == MOUSE_BUTTON_RIGHT
	if INV_GOLD_RECT.has_point(lp):
		ij.bouton_argent_prendre(gauche, droit)
		return
	if p.in_own_house and p.alive and HOUSE_INV_TOGGLE_RECT.has_point(lp):
		if gauche or droit:
			ij.bouton_inventaire_maison()
		return
	var n_inv: int = p.inventory.size()
	for es in range(EQUIP_SLOTS_POS.size()):
		if Rect2(EQUIP_SLOTS_POS[es], Vector2(INV_CELL, INV_CELL)).has_point(lp):
			ij.bouton_inventaire(n_inv + es, gauche, droit, ctrl)
			return
	for si in range(mini(32, n_inv)):
		var sp: Vector2 = _inv_grid_slot_pos(si)
		if Rect2(sp, Vector2(INV_CELL, INV_CELL)).has_point(lp):
			ij.bouton_inventaire(si, gauche, droit, ctrl)
			return
	if gauche:
		_live_drag_win_idx = 4
		_live_drag_offset = lp
	elif droit and lp.y < 38.0:
		win_pos[4] = DEFAULT_POS[4]
		clamp_to_viewport()


## Screen position (top-left) of a window element, for the campaign scripts
## (Definir_BoutonMangerPosition, Definir_BoutonsObjetsPosition, ...)
func position_element(nom: String, a: int, b: int) -> Vector2i:
	var p: VendettaCharacter = sim.get_player() if sim != null else null
	match nom:
		"manger":
			var r: int = _ressource_mangeable(a)
			var ligne: int = r - scroll_res
			return Vector2i(win_pos[1] + _res_eat_rect(ligne).position)
		"transfert_stock_maison":
			return Vector2i(win_pos[0] + _bld_shop_btn_rect(clampi(a, 0, 2)).position)
		"fabriquer":
			return Vector2i(win_pos[0] + _bld_craft_btn_rect(a - scroll_craft).position)
		"objets_maison":
			return Vector2i(win_pos[0] + _bld_craft_obj_icon_rect(a - scroll_craft).position)
		"defilement":
			if a == 0:
				if p != null and _is_building_trade_mode(p):
					var sp0: Vector2 = RES_SCROLL_UP_RECT.position if b == 0 else (RES_SCROLL_DOWN_RECT.position if b == 1 else RES_SCROLL_TRACK_RECT.position)
					return Vector2i(win_pos[0] + sp0)
				var spc: Vector2 = BLD_CRAFT_SCROLL_UP_RECT.position if b == 0 else (BLD_CRAFT_SCROLL_DOWN_RECT.position if b == 1 else BLD_CRAFT_SCROLL_TRACK_RECT.position)
				return Vector2i(win_pos[0] + spc)
			if a == 1:
				var sp: Vector2 = RES_SCROLL_UP_RECT.position if b == 0 else (RES_SCROLL_DOWN_RECT.position if b == 1 else RES_SCROLL_TRACK_RECT.position)
				return Vector2i(win_pos[1] + sp)
			if a == 3:
				var sp3: Vector2 = SKILLS_SCROLL_UP_RECT.position if b == 0 else (SKILLS_SCROLL_DOWN_RECT.position if b == 1 else SKILLS_SCROLL_TRACK_RECT.position)
				return Vector2i(win_pos[3] + sp3)
			var y: float = SCROLL_UP_Y if b == 0 else (SCROLL_DOWN_Y if b == 1 else SCROLL_TRACK_Y)
			return Vector2i(win_pos[clampi(a, 0, win_pos.size() - 1)] + Vector2(SCROLL_X, y))
		"inventaire":
			var n_inv: int = p.inventory.size() if p != null else 32
			if a >= n_inv:
				var e: int = a - n_inv
				return Vector2i(win_pos[4] + (EQUIP_SLOTS_POS[e] if e < EQUIP_SLOTS_POS.size() else Vector2.ZERO))
			return Vector2i(win_pos[4] + _inv_grid_slot_pos(a))
		"construire":
			if a == 0:
				return Vector2i(win_pos[8] + CONSTR_DEMOLISH_RECT.position)
			var bi_idx: int = a - 1
			if bi_idx >= 0 and bi_idx < GameDB.buildings_sorted.size() and p != null:
				var target_bt: int = GameDB.buildings_sorted[bi_idx]
				var cl: Array[int] = _constructions_list(p)
				var pos_in_list: int = cl.find(target_bt)
				var vis_row: int = pos_in_list - scroll_constructions
				if pos_in_list >= 0 and vis_row >= 0 and vis_row < CONSTR_ROWS:
					return Vector2i(win_pos[8] + Vector2(18.0, CONSTR_LIST_Y + float(vis_row) * CONSTR_ROW_H))
			return Vector2i(win_pos[8] + Vector2(18.0, CONSTR_LIST_Y))
	return Vector2i.ZERO


## BoutonMangerVisible(k): the k-th edible resource row is on screen
func element_visible(nom: String, a: int) -> bool:
	if nom == "manger":
		var r: int = _ressource_mangeable(a)
		return r >= 0 and is_window_visible(1) and r >= scroll_res and r < scroll_res + 11
	return false


## Fenetres(0).DefilementObjetDecalageX
func defilement_objets() -> int:
	return scroll_craft


## IndiceRessourcesMangeable(k)
func _ressource_mangeable(k: int) -> int:
	var n: int = 0
	for r in range(GameDB.resources.size()):
		if bool(GameDB.resources[r].get("edible", false)):
			if n == k:
				return r
			n += 1
	return -1


## Slot under the mouse in window 4 (inventory 0..N-1, equipment N..), -1 if none
func slot_inventaire_survole(mpos: Vector2) -> int:
	if sim == null or not is_window_visible(4):
		return -1
	var p: VendettaCharacter = sim.get_player()
	var lp: Vector2 = mpos - win_pos[4]
	var n_inv: int = p.inventory.size()
	for es in range(EQUIP_SLOTS_POS.size()):
		if Rect2(EQUIP_SLOTS_POS[es], Vector2(INV_CELL, INV_CELL)).has_point(lp):
			return n_inv + es
	if house_storage_mode:
		return -1
	for si in range(mini(32, n_inv)):
		var sp: Vector2 = _inv_grid_slot_pos(si)
		if Rect2(sp, Vector2(INV_CELL, INV_CELL)).has_point(lp):
			return si
	return -1


func _map_view_norm_rect() -> Rect2:
	var span: float = 1.0 / clampf(map_zoom, 1.0, 6.0)
	var half: float = span * 0.5
	var cx: float = clampf(map_view_center.x, half, 1.0 - half)
	var cy: float = clampf(map_view_center.y, half, 1.0 - half)
	return Rect2(cx - half, cy - half, span, span)


func _map_world_to_rect(wx: float, wy: float, rect: Rect2) -> Vector2:
	var pw: float = float(maxi(1, sim.world.pixel_w)) if sim != null and sim.world != null else 1.0
	var ph: float = float(maxi(1, sim.world.pixel_h)) if sim != null and sim.world != null else 1.0
	var vn: Rect2 = _map_view_norm_rect()
	return rect.position + Vector2(
		((wx / pw) - vn.position.x) / vn.size.x * rect.size.x,
		((wy / ph) - vn.position.y) / vn.size.y * rect.size.y
	)


func _map_rect_to_world(lp: Vector2, mr: Rect2) -> Vector2:
	var pw: float = float(maxi(1, sim.world.pixel_w)) if sim != null and sim.world != null else 1.0
	var ph: float = float(maxi(1, sim.world.pixel_h)) if sim != null and sim.world != null else 1.0
	var vn: Rect2 = _map_view_norm_rect()
	var fx: float = clampf((lp.x - mr.position.x) / maxf(1.0, mr.size.x), 0.0, 1.0)
	var fy: float = clampf((lp.y - mr.position.y) / maxf(1.0, mr.size.y), 0.0, 1.0)
	return Vector2((vn.position.x + fx * vn.size.x) * pw, (vn.position.y + fy * vn.size.y) * ph)


func _map_fit_rect() -> Rect2:
	var ws: Vector2 = win_size(6)
	var ox0: float = 14.0
	var oy0: float = 77.0 if map_show_resources else 47.0
	var avail_w: float = maxf(64.0, ws.x - 28.0)
	var avail_h: float = maxf(64.0, ws.y - (115.0 if map_show_resources else 85.0))
	if sim == null or sim.world == null:
		var sq: float = minf(avail_w, avail_h)
		return Rect2(ox0 + (avail_w - sq) * 0.5, oy0 + (avail_h - sq) * 0.5, sq, sq)
	var ww: float = float(maxi(1, sim.world.width))
	var wh: float = float(maxi(1, sim.world.height))
	var scale: float = minf(avail_w / ww, avail_h / wh)
	var mw: float = ww * scale
	var mh: float = wh * scale
	return Rect2(ox0 + (avail_w - mw) * 0.5, oy0 + (avail_h - mh) * 0.5, mw, mh)


## Window 6: header buttons, layer toggles, resource sub-filter, wheel zoom,
## right-drag camera pan, left-click move/attack (or drag pan when zoomed),
## and live window drag from header or frame margins.
func _click_win_map(lp: Vector2, btn: int, pressed: bool, p: VendettaCharacter) -> void:
	var ws: Vector2 = win_size(6)
	var pw: float = float(maxi(1, sim.world.pixel_w)) if sim != null and sim.world != null else 1.0
	var ph: float = float(maxi(1, sim.world.pixel_h)) if sim != null and sim.world != null else 1.0
	for i in range(3):
		if _map_header_btn_rect(i, ws.x).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT and pressed:
				match i:
					0:
						if ij != null:
							ij.scrolling_auto = true
						if renderer != null:
							renderer.follow_player = true
							renderer.center_on_player()
						if map_zoom > 1.0:
							map_view_center = Vector2(p.x / pw, p.y / ph)
							map_view_center = _map_view_norm_rect().get_center()
					1:
						var target_w := Vector2(-1.0, -1.0)
						var h: VendettaBuilding = sim.get_house(p.id)
						if h != null and h.is_visible():
							target_w = Vector2(float(h.x) + float(h.width) * 0.5, float(h.y) + float(h.height) * 0.5)
						else:
							var cs: VendettaBuilding = sim.get_castle(p.fief_id)
							if cs != null and cs.is_visible():
								target_w = Vector2(float(cs.x) + float(cs.width) * 0.5, float(cs.y) + float(cs.height) * 0.5)
						if target_w.x >= 0.0:
							if renderer != null:
								renderer.pan_camera_to(target_w)
							if map_zoom > 1.0:
								map_view_center = Vector2(target_w.x / pw, target_w.y / ph)
								map_view_center = _map_view_norm_rect().get_center()
					2:
						map_expanded = not map_expanded
						clamp_to_viewport()
			return
	for i in range(2):
		if _map_filter_rect(i, ws.y).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT and pressed:
				match i:
					0: map_show_resources = not map_show_resources
					_: map_show_labels = not map_show_labels
			return
	if map_show_resources:
		var rtypes: Array[int] = _map_terrain_res_types()
		for slot in range(rtypes.size() + 1):
			if _map_res_sub_rect(slot).has_point(lp):
				if btn == MOUSE_BUTTON_LEFT and pressed:
					if slot == 0:
						map_res_filter = -1
					else:
						var rt: int = rtypes[slot - 1]
						map_res_filter = -1 if map_res_filter == rt else rt
				return
	var mr: Rect2 = _map_fit_rect()
	if mr.has_point(lp):
		if map_zoom > 1.0 and _map_zoom_reset_rect(mr).has_point(lp):
			if btn == MOUSE_BUTTON_LEFT and pressed:
				map_zoom = 1.0
				map_view_center = Vector2(0.5, 0.5)
			return
		if btn == MOUSE_BUTTON_RIGHT and pressed:
			_dragging_map_cam = true
			_pan_from_map_pos(lp)
		elif btn == MOUSE_BUTTON_LEFT and pressed:
			if map_zoom > 1.0:
				_map_lmb_down = true
				_map_lmb_start = lp
				_map_pan_start_center = _map_view_norm_rect().get_center()
				_map_panning = false
			else:
				var w_pt: Vector2 = _map_rect_to_world(lp, mr)
				ij.clic_carte(w_pt.x, w_pt.y, true, false)
		return
	if pressed:
		if btn == MOUSE_BUTTON_LEFT:
			_live_drag_win_idx = 6
			_live_drag_offset = lp
		elif btn == MOUSE_BUTTON_RIGHT and lp.y < 38.0:
			win_pos[6] = DEFAULT_POS[6]
			clamp_to_viewport()


func _pan_from_map_pos(lp: Vector2) -> void:
	if renderer == null or sim == null:
		return
	renderer.pan_camera_to(_map_rect_to_world(lp, _map_fit_rect()))


func update_hover(mpos: Vector2, alt: bool, shift: bool) -> String:
	hovered_inv_slot = -1
	hovered_eq_slot = -1
	hovered_house_slot = -1
	confirm_hover = -1
	_bld_hover_part = ""
	_bld_hover_row = -1
	_bld_hover_col = -1
	_char_hover_part = ""
	_char_hover_row = -1
	_skills_hover_part = ""
	_skills_hover_row = -1
	_skills_hover_col = -1
	_inv_hover_part = ""
	_res_hover_part = ""
	_res_hover_row = -1
	_res_hover_col = -1
	_map_hover_part = ""
	_map_hover_col = -1
	_constr_hover_part = ""
	_constr_hover_row = -1
	_constr_hover_col = -1
	current_tooltip = ""

	if _live_drag_win_idx >= 0 or _map_panning:
		return ""
	if confirm_visible:
		var vp: Vector2 = _vp_size()
		var cx: float = (vp.x - 320.0) * 0.5
		var cy: float = (vp.y - 160.0) * 0.5
		if Rect2(cx + 64.0, cy + 100.0, 32.0, 32.0).has_point(mpos):
			confirm_hover = 0
			current_tooltip = GameDB.tr_iface("MessageConfirmationOui", "Oui (Entrée)")
		elif Rect2(cx + 224.0, cy + 100.0, 32.0, 32.0).has_point(mpos):
			confirm_hover = 1
			current_tooltip = GameDB.tr_iface("MessageConfirmationNon", "Non (Echap)")
		return current_tooltip

	if sim == null:
		return ""
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return ""

	var vis: Array[int] = _visible_order()
	for idx in range(vis.size() - 1, -1, -1):
		var wi: int = vis[idx]
		var wp: Vector2 = win_pos[wi]
		var ws: Vector2 = win_size(wi)
		if not Rect2(wp, ws).has_point(mpos):
			continue
		var lp: Vector2 = mpos - wp
		if Rect2(_btn_close_pos(wi, ws.x), Vector2(24.0, 24.0)).has_point(lp):
			if wi == 0:
				_bld_hover_part = "close"
			elif wi == 2:
				_char_hover_part = "close"
			elif wi == 3:
				_skills_hover_part = "close"
			elif wi == 4:
				_inv_hover_part = "close"
			elif wi == 1:
				_res_hover_part = "close"
			elif wi == 6:
				_map_hover_part = "close"
			elif wi == 8:
				_constr_hover_part = "close"
			current_tooltip = GameDB.tr_fen("BoutonFermerEtiquette", "Fermer (espace)")
			return current_tooltip
		if not _is_modern_window(wi) and Rect2(BTN_MOVE_X, BTN_MOVE_Y, 24.0, 24.0).has_point(lp):
			current_tooltip = GameDB.tr_fen("BoutonDeplacerEtiquette", "Déplacer fenêtre")
			return current_tooltip
		match wi:
			0: current_tooltip = _hover_win_building(lp, p)
			1: current_tooltip = _hover_win_resources(lp, p)
			2: current_tooltip = _hover_win_character(lp, p)
			3: current_tooltip = _hover_win_skills(lp)
			4: current_tooltip = _hover_win_inventory(lp, p, alt, shift)
			6: current_tooltip = _hover_win_map(lp, p)
			8: current_tooltip = _hover_win_constructions(lp, p)
		return current_tooltip
	return ""


func _hover_win_building(lp: Vector2, p: VendettaCharacter) -> String:
	var neutre: Fief = MarcheNeutre.ici(sim, p)
	if neutre != null:
		return FenetreMarche.survol(self, neutre, lp, p)
	var in_castle: bool = p.in_own_castle or p.in_other_castle
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id) if (p.in_own_house or p.in_other_house) else null
	if in_castle or (h != null and h.is_market):
		if in_castle:
			if BLD_EMPEROR_RECT.has_point(lp):
				_bld_hover_part = "emperor"
				var fid: int = p.fief_id if p.in_own_castle else p.target_castle_id
				var f: Fief = sim.fiefs[fid]
				if f.emperor_id >= 0 and f.emperor_id < sim.characters.size():
					var ec: VendettaCharacter = sim.characters[f.emperor_id]
					var ad: Dictionary = GameDB.fief_ages[clampi(f.age, 0, GameDB.fief_ages.size() - 1)]
					return "%s %s" % [str(ad["emperor_title_f"] if ec.female else ad["emperor_title_m"]), ec.name]
				var ad: Dictionary = GameDB.fief_ages[clampi(f.age, 0, GameDB.fief_ages.size() - 1)]
				var pr: int = int(ad.get("emperor_price", 1000))
				var prefix: String = "" if p.gold >= float(pr) else "&"
				return "%s%s%s\n%s%d %s" % [
					GameDB.tr_fen("BoutonDevenirEmpereurPrefixe", "Devenir "),
					str(ad["emperor_title_f"] if p.female else ad["emperor_title_m"]).to_lower(),
					GameDB.tr_fen("BoutonDevenirEmpereurSuffixe", " (Entrée)"),
					prefix, pr, GameDB.tr_ui("EtiquetteArgent", "argent"),
				]
			if FenetreNation.possible(sim, p):
				if BLD_NATION_RECT.has_point(lp):
					_bld_hover_part = "nation"
					return "Your nation: its aim, its enemies, its council" if GameDB.lang_idx == 1 else "Votre nation : son but, ses ennemis, son conseil"
				if nation_ouverte and lp.y >= 38.0:
					FenetreNation.survol(self, lp, p)
					return ""
			if _a_des_primes(p):
				if BLD_PRIMES_RECT.has_point(lp):
					_bld_hover_part = "primes"
					return "Bounty board: small jobs paid in gold" if GameDB.lang_idx == 1 else "Tableau de primes : petites missions payées"
				if primes_ouvertes and lp.y >= 38.0:
					for k in range(sim.fiefs[p.fief_id].primes.size()):
						if _prime_btn_rect(k).has_point(lp):
							_bld_hover_part = "prime"
							_bld_hover_row = k
					return ""
			for j in range(3):
				if _bld_castle_repair_rect(j).has_point(lp):
					_bld_hover_part = "repair"
					_bld_hover_col = j
					return GameDB.tr_fen("BoutonsRestaurationEtiquette%d" % (j + 1), "Restaurer")
		if GameDB.resources.size() > RES_ROWS:
			if RES_SCROLL_UP_RECT.has_point(lp):
				_bld_hover_part = "scroll_up"
				return ""
			if RES_SCROLL_DOWN_RECT.has_point(lp):
				_bld_hover_part = "scroll_down"
				return ""
			if RES_SCROLL_TRACK_RECT.has_point(lp):
				_bld_hover_part = "scroll_track"
				return ""
		for row in range(RES_ROWS):
			var r_idx: int = row + scroll_castle_res
			if r_idx >= GameDB.resources.size(): break
			var ry: float = RES_LIST_Y + float(row) * RES_ROW_H
			if lp.y >= ry and lp.y < ry + RES_ROW_H and lp.x >= 12.0 and lp.x <= 292.0:
				_bld_hover_row = row
			for j in range(3):
				if _bld_trade_btn_rect(row, j).has_point(lp):
					_bld_hover_part = "trade_btn"
					_bld_hover_col = j
					return info_bulle_commerce(r_idx, j, true, p)
	elif h != null:
		if p.in_own_house:
			for j in range(3):
				if _bld_gold_btn_rect(j).has_point(lp):
					_bld_hover_part = "gold_btn"
					_bld_hover_col = j
					return GameDB.tr_fen("BoutonTransferArgentMaison%dEtiquette" % (j + 1), "Récupérer argent")
		if h.is_shop and not h.is_factory:
			for j in range(3):
				if _bld_shop_btn_rect(j).has_point(lp):
					_bld_hover_part = "shop_btn"
					_bld_hover_col = j
					if p.in_own_house:
						return GameDB.tr_fen("BoutonTransferStockMaison%dEtiquette" % (j + 1), "Récupérer stock")
					return info_bulle_commerce(int(GameDB.buildings[h.building_type].get("crafted_resource", -1)), j, true, p)
		if Auberge.est_auberge(h.building_type) and h.built:
			var ang: bool = GameDB.lang_idx == 1
			if BLD_REPAS_RECT.has_point(lp):
				_bld_hover_part = "repas"
				return ("One meal at the table: blows 15 % stronger and\n15 % better taken for 4 minutes, and well fed" if ang \
					else "Un repas à table : coups 15 % plus forts et\nmieux encaissés pendant 4 minutes, et bien nourri") \
					+ (("\n&" + ("No meal ready" if ang else "Aucun plat prêt")) if h.get_stock() < 1.0 else "")
			if BLD_MERCENAIRE_RECT.has_point(lp):
				_bld_hover_part = "mercenaire"
				var non: String = Auberge.refus(sim, p)
				return ("A mercenary armed for the age of the village.\nThey follow you and fight until they fall" if ang \
					else "Un mercenaire armé selon l'époque du village.\nIl vous suit et se bat jusqu'à sa mort") + ("\n&" + non if non != "" else "")
		if Chasse.est_cabane(h.building_type) and h.built:
			for j in range(2):
				if _bld_cuir_btn_rect(j).has_point(lp):
					_bld_hover_part = "cuir"
					_bld_hover_col = j
					return ""
		if h.service_type > 0 and h.max_stock > 0.0 and BLD_SERVICE_BTN_RECT.has_point(lp):
			_bld_hover_part = "service"
			var sd: Dictionary = GameDB.services[h.service_type]
			var sp: float = float(sd.get("price", 0.0))
			if not p.in_own_house: sp = p.bartered_price(sp)
			return "%s%s : %d%s" % [GameDB.tr_fen("ServiceBoutonInfoBullePrefixe", ""), GameDB.tr_ui("EtiquettePrix", "Prix"), int(sp), GameDB.tr_fen("ServiceBoutonInfoBulleSuffixe", " (Entrée)")]
		if h.is_factory:
			var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
			if co.size() > BLD_CRAFT_ROWS:
				if BLD_CRAFT_SCROLL_UP_RECT.has_point(lp):
					_bld_hover_part = "scroll_up"
					return ""
				if BLD_CRAFT_SCROLL_DOWN_RECT.has_point(lp):
					_bld_hover_part = "scroll_down"
					return ""
				if BLD_CRAFT_SCROLL_TRACK_RECT.has_point(lp):
					_bld_hover_part = "scroll_track"
					return ""
			for row in range(BLD_CRAFT_ROWS):
				var r_slot: int = row + scroll_craft
				if r_slot >= co.size(): break
				var oi: int = int(co[r_slot])
				var ry: float = BLD_CRAFT_LIST_Y + float(row) * BLD_CRAFT_ROW_H
				if lp.y >= ry and lp.y < ry + BLD_CRAFT_ROW_H and lp.x >= 12.0 and lp.x <= 292.0:
					_bld_hover_row = row
				if p.in_own_house and _bld_craft_btn_rect(row).has_point(lp):
					_bld_hover_part = "craft_btn"
					return info_bulle_fabriquer(oi, p)
				if _bld_craft_obj_hit_rect(row, p.in_own_house).has_point(lp):
					_bld_hover_part = "craft_obj"
					return format_object_tooltip(oi, p)
	if lp.y < 38.0:
		_bld_hover_part = "header"
	return ""


## BoutonsFabriquer(i) tooltip: the object, the age the fief must reach, the
## resources (red when missing)
func info_bulle_fabriquer(oi: int, p: VendettaCharacter) -> String:
	var o: Dictionary = GameDB.objects[oi]
	var tt: String = GameDB.tr_fen("BoutonFabriquerEtiquette", "Fabriquer : ") + str(o.get("name", ""))
	# the age the fief must reach first (BoutonsFabriquer disabled)
	var age_obj: int = int(o.get("age", 1)) - 1
	if age_obj > sim.fiefs[p.fief_id].age:
		tt = "&" + tt
		if age_obj < GameDB.fief_ages.size():
			tt += "\n&(%s : %s)" % [GameDB.tr_ui("EtiquetteEpoque", "Epoque"), str(GameDB.fief_ages[age_obj].get("name", ""))]
	var pr: Dictionary = o.get("price_resources", {})
	for rk in pr.keys():
		var ri: int = int(rk)
		var req: float = float(pr[rk])
		if req <= 0.0:
			continue   # PrixRessources(i) = 0: nothing asked
		var have: float = p.get_resource(ri)
		var pref: String = "&(" if req > have else "("
		tt += "\n%s%s%d %s)" % [pref, ("%d / " % int(have)) if req > have else "", int(req), str(GameDB.resources[ri].get("name", "")).to_lower()]
	return tt


## BoutonCommerce_Afficher_InfoBulle for resource r, column j (1, 5, all).
## Caps use the player's own fief (Fiefs(NumeroFief)) and Maisons(IndiceMaison),
## and the price is the plain PrixVente (x CoefficientAchat when buying).
func info_bulle_commerce(r: int, j: int, achat: bool, p: VendettaCharacter) -> String:
	if r < 0 or r >= GameDB.resources.size():
		return ""
	var maison: VendettaBuilding = sim.get_house(p.target_house_id)
	var marche: bool = maison != null and maison.is_market
	var chateau: bool = p.in_own_castle or p.in_other_castle
	var q: int = 1 if j == 0 else (5 if j == 1 else VB.clng(p.get_max_ressources(r) - p.get_ressource(r) if achat else p.get_ressource(r)))
	if achat:
		if chateau or marche:
			q = mini(q, VB.vint(sim.fiefs[p.fief_id].get_ressource(r)))
		elif maison != null:
			q = mini(q, VB.vint(maison.get_stock()))
	else:
		q = mini(q, VB.vint(p.get_ressource(r)))
	var prix: int = VB.clng(float(q) * float(GameDB.resources[r].get("sell_price", 1.0)) * (float(GameDB.persos_cfg.get("buy_multiplier", 2.0)) if achat else 1.0) * _coef_marchand(p, achat))
	var etiquette: String
	if chateau or p.in_other_house:
		etiquette = GameDB.tr_ui("EtiquetteObjetAcheter", "Acheter ") if achat else GameDB.tr_ui("EtiquetteObjetVente", "Vendre ")
	else:
		etiquette = GameDB.tr_fen("RessourcesBoutonsPrendreEtiquette", "Prendre") + " "
	return etiquette + str(q) + " " + str(GameDB.resources[r].get("name", "")) + "  #" \
		+ ("&" if achat and prix > p.gold else "") + GameDB.tr_ui("EtiquettePrix", "Prix") + " : " + str(prix)


func _hover_win_resources(lp: Vector2, p: VendettaCharacter) -> String:
	if INV_GOLD_RECT.has_point(lp):
		_res_hover_part = "gold"
		return GameDB.tr_fen("ArgentBoutonsPrendreEtiquette", "Prendre Argent")
	var m_cible: VendettaBuilding = sim.get_house(p.target_house_id)
	var in_trade: bool = p.in_own_castle or p.in_other_castle or (m_cible != null and m_cible.is_market)
	for j in range(3):
		if _res_bulk_rect(j).has_point(lp):
			_res_hover_part = "bulk"
			_res_hover_col = j
			if p.in_own_house and not _occupied_is_market(p):
				return GameDB.tr_fen("BoutonTransferArgentPerso%dEtiquette" % (j + 1), "Déposer argent")
			var base_i: int = (3 - j) if in_trade else (6 - j)
			return GameDB.tr_fen("BoutonsRessourcesTotalEtiquette%d" % base_i, "")
	if GameDB.resources.size() > RES_ROWS:
		if RES_SCROLL_UP_RECT.has_point(lp):
			_res_hover_part = "scroll_up"
			return ""
		if RES_SCROLL_DOWN_RECT.has_point(lp):
			_res_hover_part = "scroll_down"
			return ""
		if RES_SCROLL_TRACK_RECT.has_point(lp):
			_res_hover_part = "scroll_track"
			return ""
	var sm: VendettaBuilding = sim.get_house(p.id)
	var shop_res: int = int(GameDB.buildings[sm.building_type].get("crafted_resource", -1)) if p.in_own_house and sm != null and sm.is_shop and sm.max_stock > 0.0 and sm.building_type >= 0 else -1
	for row in range(RES_ROWS):
		var r_idx: int = row + scroll_res
		if r_idx >= GameDB.resources.size(): break
		var ry: float = RES_LIST_Y + float(row) * RES_ROW_H
		if lp.y >= ry and lp.y < ry + RES_ROW_H and lp.x >= 12.0 and lp.x <= 292.0:
			_res_hover_row = row
		if bool(GameDB.resources[r_idx].get("edible", false)) and _res_eat_rect(row).has_point(lp):
			_res_hover_part = "eat"
			var rd: Dictionary = GameDB.resources[r_idx]
			return "%s (%s)%s" % [str(rd.get("name", "")), GameDB.tr_ui("EtiquetteMangeable", "Manger"), gains_ressource(rd)]
		for j in range(3):
			if _res_row_btn_rect(row, j).has_point(lp):
				_res_hover_part = "row_btn"
				_res_hover_col = j
				if p.in_own_house and shop_res == r_idx:
					return GameDB.tr_fen("BoutonTransferStockPerso%dEtiquette" % (j + 1), "Déposer stock")
				return info_bulle_commerce(r_idx, j, false, p)
	if lp.y < 38.0:
		_res_hover_part = "header"
	return ""


func _hover_win_character(lp: Vector2, p: VendettaCharacter) -> String:
	if CHAR_RES_RECT.has_point(lp):
		_char_hover_part = "resistances"
		var lines: Array[String] = []
		for i in range(mini(p.bonus_resistances.size(), GameDB.resistances.size())):
			var pct: int = int(round((1.0 - p.bonus_resistances[i]) * 100.0))
			lines.append("%s : %+d%%" % [str(GameDB.resistances[i].get("full_name", GameDB.resistances[i].get("name", ""))), pct])
		return "\n".join(lines)
	var row_y: Array[float] = [116.0, 140.0, 164.0, 188.0, 217.0, 241.0]
	for i in range(row_y.size()):
		if lp.x >= 13.0 and lp.x <= 307.0 and lp.y >= row_y[i] and lp.y < row_y[i] + 23.0:
			_char_hover_row = i
			return ""
	if lp.y < 38.0:
		_char_hover_part = "header"
	return ""


func _hover_win_skills(lp: Vector2) -> String:
	for i in range(4):
		if _skills_btn_rect(i).has_point(lp):
			_skills_hover_part = "btn"
			_skills_hover_col = i
			return GameDB.tr_fen("BoutonCompetence%dEtiquette" % (i + 1), "")
	if _tab_comp().size() > SKILLS_ROWS:
		if SKILLS_SCROLL_UP_RECT.has_point(lp):
			_skills_hover_part = "scroll_up"
			return ""
		if SKILLS_SCROLL_DOWN_RECT.has_point(lp):
			_skills_hover_part = "scroll_down"
			return ""
		if SKILLS_SCROLL_TRACK_RECT.has_point(lp):
			_skills_hover_part = "scroll_track"
			return ""
	for row in range(SKILLS_ROWS):
		var ry: float = SKILLS_LIST_Y + float(row) * SKILLS_ROW_H
		if lp.x >= 12.0 and lp.x <= 292.0 and lp.y >= ry and lp.y < ry + SKILLS_ROW_H:
			_skills_hover_row = row
			return ""
	if lp.y < 38.0:
		_skills_hover_part = "header"
	return ""


func _hover_win_inventory(lp: Vector2, p: VendettaCharacter, _alt: bool, _shift: bool) -> String:
	if INV_GOLD_RECT.has_point(lp):
		_inv_hover_part = "gold"
		return GameDB.tr_fen("ArgentBoutonsPrendreEtiquette", "Prendre Argent")
	if p.in_own_house and p.alive and HOUSE_INV_TOGGLE_RECT.has_point(lp):
		_inv_hover_part = "toggle"
		return GameDB.tr_fen("InventaireMaisonMessageMaison" if house_storage_mode else "InventaireMaisonMessagePerso", "Basculer")
	for es in range(EQUIP_SLOTS_POS.size()):
		if Rect2(EQUIP_SLOTS_POS[es], Vector2(INV_CELL, INV_CELL)).has_point(lp):
			hovered_eq_slot = es
			if p.equipped[es] >= 0:
				return format_object_tooltip(p.equipped[es], p)
			return ""
	var use_house: bool = house_storage_mode and p.in_own_house and p.alive
	var h: VendettaBuilding = sim.get_house(p.id) if use_house else null
	for si in range(32):
		var sp: Vector2 = _inv_grid_slot_pos(si)
		if Rect2(sp, Vector2(INV_CELL, INV_CELL)).has_point(lp):
			if use_house and h != null:
				hovered_house_slot = si
				var h_oi: int = h.house_inventory[si]
				if h_oi >= 0:
					return format_object_tooltip(h_oi, p)
			else:
				hovered_inv_slot = si
				var oi: int = int(p.inventory[si]["obj_idx"])
				if oi >= 0:
					return format_object_tooltip(oi, p, true)
			return ""
	if lp.y < 38.0:
		_inv_hover_part = "header"
	return ""


func _de_repaire(c: VendettaCharacter) -> bool:
	return c.fief_id >= 0 and c.fief_id < sim.fiefs.size() and sim.fiefs[c.fief_id].repaire


## The travelling merchant's prices (world events), selling to or buying from
## the castle; a shop keeps its own
func _coef_marchand(p: VendettaCharacter, achat: bool) -> float:
	var maison: VendettaBuilding = sim.get_house(p.target_house_id)
	if p.in_other_house and not (maison != null and maison.is_market):
		return 1.0
	return EvenementsMonde.coef_achat(sim, p.fief_id) if achat else EvenementsMonde.coef_vente(sim, p.fief_id)


static func _map_shows_char(c: VendettaCharacter) -> bool:
	return c != null and c.alive and c.is_visible() and not c.is_projectile


func _hover_win_map(lp: Vector2, p: VendettaCharacter) -> String:
	var ws: Vector2 = win_size(6)
	var en: bool = GameDB.lang_idx == 1
	var brume: Brouillard = Brouillard.du_joueur(sim)
	for i in range(3):
		if _map_header_btn_rect(i, ws.x).has_point(lp):
			_map_hover_part = "hdr_btn"
			_map_hover_col = i
			match i:
				0: return "Center on hero" if en else "Centrer sur le héros"
				1:
					var h_own: VendettaBuilding = sim.get_house(p.id)
					if h_own != null and h_own.is_visible():
						return "View my house" if en else "Voir ma maison"
					return "View my castle" if en else "Voir mon château"
				_:
					return ("Compact map" if en else "Réduire la carte") if map_expanded else ("Expand map" if en else "Agrandir la carte")
	for i in range(2):
		if _map_filter_rect(i, ws.y).has_point(lp):
			_map_hover_part = "filter"
			_map_hover_col = i
			match i:
				0: return "Toggle resources" if en else "Afficher les ressources"
				_: return "Toggle fief names" if en else "Afficher les noms des fiefs"
	if map_show_resources:
		var rtypes: Array[int] = _map_terrain_res_types()
		for slot in range(rtypes.size() + 1):
			if _map_res_sub_rect(slot).has_point(lp):
				_map_hover_part = "res_sub"
				_map_hover_col = slot
				if slot == 0:
					return "All resources" if en else "Toutes les ressources"
				var rt: int = rtypes[slot - 1]
				var rname: String = str(GameDB.resources[rt].get("name", "")) if rt >= 0 and rt < GameDB.resources.size() else ""
				var cnt: int = 0
				if sim != null:
					for rn in sim.resources:
						if rn.qty > 0.0 and rn.resource_type == rt and (brume == null or brume.connait(rn.x + 16.0, rn.y + 16.0)):
							cnt += 1
				return "%s (%d)" % [rname, cnt]
	var mr: Rect2 = _map_fit_rect()
	if not mr.has_point(lp) or sim == null:
		if lp.y < 38.0:
			_map_hover_part = "header"
		return ""
	if map_zoom > 1.0 and _map_zoom_reset_rect(mr).has_point(lp):
		_map_hover_part = "zoom_reset"
		return "Reset map zoom" if en else "Réinitialiser le zoom"
	_map_hover_part = "map"
	var w_pt: Vector2 = _map_rect_to_world(lp, mr)
	# Keep exact enemy priority first
	if sim.ai.obstacle_ennemi(p, VB.clng(w_pt.x), VB.clng(w_pt.y), p.width, p.height) \
			and (brume == null or brume.voit_perso(sim, sim.characters[sim.ai.indice_obstacle])):
		return "&" + sim.characters[sim.ai.indice_obstacle].name + " "

	# Nearest castle within 8 px
	var best_d: float = 8.0 * 8.0
	var best_tt: String = ""
	for cs in sim.castles:
		if not cs.is_visible() or (brume != null and not brume.montre_batiment(sim, cs)): continue
		var cp: Vector2 = _map_world_to_rect(float(cs.x) + float(cs.width) * 0.5, float(cs.y) + float(cs.height) * 0.5, mr)
		var d2: float = cp.distance_squared_to(lp)
		if d2 <= best_d:
			best_d = d2
			var fief: Fief = sim.fiefs[cs.fief_id]
			best_tt = ("&" if fief.team_id != p.team_id else "") + fief.name
	if not best_tt.is_empty():
		return best_tt

	# Nearest house within 6 px
	best_d = 6.0 * 6.0
	for h in sim.houses:
		if not h.is_visible() or (brume != null and not brume.montre_batiment(sim, h)): continue
		var hp_pt: Vector2 = _map_world_to_rect(float(h.x) + float(h.width) * 0.5, float(h.y) + float(h.height) * 0.5, mr)
		var d2: float = hp_pt.distance_squared_to(lp)
		if d2 <= best_d:
			best_d = d2
			var h_name: String = str(VB.bat(h.building_type).get("name", ""))
			if h.owner_id == p.id:
				best_tt = h_name + (" (you)" if en else " (vous)")
			elif h.id >= 0 and h.id < sim.characters.size() and sim.characters[h.id].team_id != p.team_id:
				best_tt = "&" + h_name
			else:
				best_tt = h_name
	if not best_tt.is_empty():
		return best_tt

	# Nearest character within 5 px
	best_d = 5.0 * 5.0
	for c in sim.characters:
		if not _map_shows_char(c) or (brume != null and not brume.voit_perso(sim, c)): continue
		var cp2: Vector2 = _map_world_to_rect(c.x, c.y, mr)
		var d2: float = cp2.distance_squared_to(lp)
		if d2 <= best_d:
			best_d = d2
			var cname: String = c.name if not c.name.is_empty() else GameDB.get_race_name(c.race_idx, c.female)
			best_tt = ("&" if c.team_id != p.team_id else "") + cname
	if not best_tt.is_empty():
		return best_tt

	# Nearest resource node within 4.5 px (when layer enabled)
	if map_show_resources:
		best_d = 4.5 * 4.5
		for rn in sim.resources:
			if rn.qty <= 0.0 or (brume != null and not brume.connait(rn.x + 16.0, rn.y + 16.0)): continue
			if map_res_filter >= 0 and rn.resource_type != map_res_filter: continue
			var rp: Vector2 = _map_world_to_rect(float(rn.x), float(rn.y), mr)
			var d2: float = rp.distance_squared_to(lp)
			if d2 <= best_d:
				best_d = d2
				var rname: String = rn.name
				if rname.is_empty() and rn.resource_type >= 0 and rn.resource_type < GameDB.resources.size():
					rname = str(GameDB.resources[rn.resource_type].get("name", ""))
				best_tt = rname
	return best_tt


## en_sac: an object of the bag (Definir_InfoBulle_Objet's Inventaire), which
## in a castle or a market says how to sell it
func format_object_tooltip(obj_idx: int, p: VendettaCharacter, en_sac: bool = false) -> String:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return ""
	var o: Dictionary = GameDB.objects[obj_idx]
	var lines: Array[String] = [str(o.get("name", ""))]
	if bool(o.get("epique", false)):
		lines.append("§" + ("Epic object" if GameDB.lang_idx == 1 else "Objet épique"))
	var atk: int = int(o.get("bonus_attack", 0))
	var df: int = int(o.get("bonus_defense", 0))
	var arm: int = int(o.get("bonus_armor", 0))
	if atk != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteAttaque", "Attaque"), atk])
	if df != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteDefense", "Défense"), df])
	if arm != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteArmure", "Armure"), arm])
	if int(o.get("bonus_hp", 0)) != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteVie", "Vie"), int(o["bonus_hp"])])
	if int(o.get("bonus_energy", 0)) != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteEnergie", "Énergie"), int(o["bonus_energy"])])
	if int(o.get("bonus_magic", 0)) != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteMagie", "Magie"), int(o["bonus_magic"])])
	if int(o.get("bonus_morale", 0)) != 0: lines.append("%s : %+d" % [GameDB.tr_ui("EtiquetteMoral", "Moral"), int(o["bonus_morale"])])
	if int(o.get("bonus_range", 0)) > 0: lines.append("Portée : +%d" % int(o["bonus_range"]))
	# PerteRessource: the ammunition each attack uses (below it the weapon is put away)
	var c_ri: int = int(o.get("cost_res_idx", 0))
	if float(o.get("cost_res_qty", 0.0)) > 0.0 and c_ri >= 0 and c_ri < GameDB.resources.size():
		var munition: String = "Par attaque : %s %s" % [nombre(float(o["cost_res_qty"])), str(GameDB.resources[c_ri].get("name", "")).to_lower()]
		var stock_m: float = p.get_resource(c_ri) if p != null else INF
		if stock_m < float(o["cost_res_qty"]):
			munition = "&" + munition + " (%s)" % nombre(stock_m)
		lines.append(munition)
	if float(o.get("gain_hp", 0.0)) > 0.0: lines.append("Gain Vie : +%s" % nombre(float(o["gain_hp"])))
	if float(o.get("gain_energy", 0.0)) > 0.0: lines.append("Gain Énergie : +%s" % nombre(float(o["gain_energy"])))
	if float(o.get("gain_magic", 0.0)) > 0.0: lines.append("Gain Magie : +%s" % nombre(float(o["gain_magic"])))
	if float(o.get("gain_morale", 0.0)) > 0.0: lines.append("Gain Moral : +%s" % nombre(float(o["gain_morale"])))
	if o.has("magie") or o.has("sort"):
		var effort: bool = float(o.get("cost_energy", 0.0)) > 0.0   # what warriors, rogues and engineers do
		lines.append("%s : %s   %s : %d s" % [("Energy cost" if effort else "Magic cost") if GameDB.lang_idx == 1 else ("Coût en énergie" if effort else "Coût en magie"), nombre(float(o.get("cost_energy" if effort else "cost_magic", 0.0))),
			"Recharge", int(o.get("cooldown", 0))])
		var chiffres: Array = Grimoire.fiche(o).map(func(c: Array) -> String: return "%s : %s" % c)
		for k in range(0, chiffres.size(), 2):
			lines.append("   ".join(chiffres.slice(k, k + 2)))
	if p != null:
		lines.append("%s : %d" % [GameDB.tr_ui("EtiquettePrix", "Prix"), int(o.get("sell_price", 10))])
	var desc: String = str(o.get("description", "")).strip_edges()
	if not desc.is_empty():
		lines.append(desc)
	if en_sac and p != null and peut_vendre_ici(p):
		if bool(o.get("inseparable", false)):
			lines.append("&" + GameDB.tr_ui("EtiquetteObjetInvendable", "(Ne peut être vendu)"))
		else:
			# VB: "(Déposez l'objet pour le vendre)"; Ctrl + click does it at once
			lines.append(GameDB.tr_ui("EtiquetteObjetVendre", "(Déposez l'objet pour le vendre)"))
			lines.append("Ctrl + clic : %s%d" % [GameDB.tr_ui("EtiquetteObjetVente", "Vendre "), int(float(o.get("sell_price", 0)) * _coef_marchand(p, false))])
	return "\n".join(lines)


## DansSonChateau Or DansUnChateau Or (DansUneMaison And Marche)
func peut_vendre_ici(p: VendettaCharacter) -> bool:
	if p.in_own_castle or p.in_other_castle:
		return true
	var m: VendettaBuilding = sim.get_house(p.target_house_id) if sim != null else null
	return p.in_other_house and m != null and m.is_market


# ---------- Rendering All Visible Windows ----------
func draw_all(canvas: CanvasItem, font: Font) -> void:
	if sim == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return

	# walking up to the stalls of a market opens its window; it can be closed
	var au_marche: bool = MarcheNeutre.ici(sim, p) != null
	if au_marche and not _au_marche and not info_btn_on[0]:
		toggle_info_button(0)
	_au_marche = au_marche

	for wi in _visible_order():
		_draw_window(canvas, font, wi, win_pos[wi], p)

	var vp: Vector2 = _vp_size()
	# Dragged window outline
	if dragging_win_idx >= 0:
		var op: Vector2 = _clamp_win_pos(dragging_win_idx, Vector2(dragging_mouse_pos.x - BTN_MOVE_X - 12.0, dragging_mouse_pos.y - BTN_MOVE_Y - 12.0))
		var ows: Vector2 = win_size(dragging_win_idx)
		canvas.draw_rect(Rect2(op, ows), Color(1.0, 1.0, 1.0, 0.9), false, 2.0)



## Afficher_Dialogue + confirmation window, drawn after the radial buttons
## and the interface effects
func draw_confirmation(canvas: CanvasItem, font: Font) -> void:
	if sim == null or sim.get_player() == null:
		return
	var vp: Vector2 = _vp_size()
	# Confirmation Popup (Fenêtre-Confirmation); with one player the last
	# time-of-day image (night) is forced over the screen first
	if confirm_visible and sim.nombre_joueurs == 1 and renderer != null:
		var nb_temps: int = (GameSimulation.cfg_temps.get("temps", []) as Array).size()
		renderer.dessiner_temps(canvas, nb_temps - 1, Rect2(Vector2.ZERO, vp))
	if confirm_visible:
		var cx: float = (vp.x - 320.0) * 0.5
		var cy: float = (vp.y - 160.0) * 0.5
		if _tex_confirm != null:
			canvas.draw_texture(_tex_confirm, Vector2(cx, cy))
		else:
			canvas.draw_rect(Rect2(cx, cy, 320.0, 160.0), Color(0.85, 0.8, 0.7), true)
		_draw_sprite(canvas, _tex_menu, Vector2(cx + 64.0, cy + 100.0), 2, 1 if confirm_hover == 0 else 0, 32, 32)
		_draw_sprite(canvas, _tex_menu, Vector2(cx + 224.0, cy + 100.0), 3, 1 if confirm_hover == 1 else 0, 32, 32)
		var lns: PackedStringArray = confirm_message.split("\n")
		for li in range(lns.size()):
			canvas.draw_string(font, Vector2(cx + 16.0, cy + 32.0 + float(li * 16)), lns[li], HORIZONTAL_ALIGNMENT_LEFT, 288, 12, COL_INK)


func _draw_window(canvas: CanvasItem, font: Font, wi: int, wp: Vector2, p: VendettaCharacter) -> void:
	match wi:
		0: _draw_win_building(canvas, font, wp, p)
		1: _draw_win_resources(canvas, font, wp, p)
		2: _draw_win_character(canvas, font, wp, p)
		3: _draw_win_skills(canvas, font, wp, p)
		4: _draw_win_inventory(canvas, font, wp, p)
		6: _draw_win_map(canvas, font, wp, p)
		7: _draw_win_objectives(canvas, font, wp)
		8: _draw_win_constructions(canvas, font, wp, p)


func _draw_chrome(canvas: CanvasItem, font: Font, wp: Vector2, title: String, zone: Rect2 = TITRE_DEFAUT) -> void:
	if not title.is_empty():
		canvas.draw_string(font, wp + position_titre(font, title, zone), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE_TITRE, COL_INK)
	_draw_sprite(canvas, _tex_action, wp + Vector2(BTN_MOVE_X, BTN_MOVE_Y), 8, 0, 24, 24)
	_draw_sprite(canvas, _tex_action, wp + Vector2(BTN_CLOSE_X, BTN_CLOSE_Y), 6, 0, 24, 24)


## Baseline origin (relative to the window) that centres `title` in `zone`;
## a title wider than the slot starts at its left edge.
static func position_titre(font: Font, title: String, zone: Rect2) -> Vector2:
	var largeur: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE_TITRE).x
	var x: float = zone.position.x + maxf(4.0, (zone.size.x - largeur) * 0.5)
	var y: float = zone.get_center().y + (font.get_ascent(TAILLE_TITRE) - font.get_descent(TAILLE_TITRE)) * 0.5
	return Vector2(roundf(x), roundf(y))


func _draw_hp_bar(canvas: CanvasItem, r: Rect2, cur: float, max_v: float) -> void:
	_boite(canvas, r, Color(0.03, 0.03, 0.05, 0.90), Color.TRANSPARENT, 2)
	var ratio: float = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
	if ratio > 0.0:
		var col: Color = Color(0.36, 0.78, 0.42) if ratio >= 0.6 else (Color(0.92, 0.72, 0.24) if ratio >= 0.25 else Color(0.88, 0.28, 0.24))
		_boite(canvas, Rect2(r.position, Vector2(maxf(2.0, r.size.x * ratio), r.size.y)), col, Color.TRANSPARENT, 2)


func _draw_win_building(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var neutre: Fief = MarcheNeutre.ici(sim, p)
	if neutre != null:
		FenetreMarche.dessiner(self, canvas, font, wp, neutre, p)
		return
	var en: bool = GameDB.lang_idx == 1
	var in_castle: bool = p.in_own_castle or p.in_other_castle
	var h: VendettaBuilding = sim.get_house(p.id if p.in_own_house else p.target_house_id) if (p.in_own_house or p.in_other_house) else null
	# another building: its list starts at the top (and never past its end)
	var id_h: int = h.get_instance_id() if h != null else 0
	if id_h != _craft_batiment:
		_craft_batiment = id_h
		scroll_craft = 0
	scroll_craft = clampi(scroll_craft, 0, _max_scroll_craft(p))
	var is_trade: bool = in_castle or (h != null and h.is_market)
	var bd: Dictionary = GameDB.buildings[h.building_type] if h != null and h.building_type >= 0 and h.building_type < GameDB.buildings.size() else {}
	var title: String = GameDB.tr_iface("TitreFenetreAchat", "Acheter") if is_trade else str(bd.get("name", ""))
	if primes_ouvertes and _a_des_primes(p):
		title = "Bounties" if en else "Primes"
	elif nation_ouverte and FenetreNation.possible(sim, p):
		title = "Nation"
	var is_live_drag: bool = _live_drag_win_idx == 0

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, optional crown / status badge & close button
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _bld_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	var title_max_w: float = (78.0 if FenetreNation.possible(sim, p) else 158.0 if _a_des_primes(p) else 238.0) if in_castle else (178.0 if (h != null and not h.built) else 264.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), title, HORIZONTAL_ALIGNMENT_LEFT, title_max_w, 13, ThemeFactory.COL_GOLD)
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(0), Vector2(24.0, 24.0)), _bld_hover_part == "close")

	if is_trade:
		var target_b: VendettaBuilding = sim.castles[p.fief_id if p.in_own_castle else p.target_castle_id] if in_castle else h
		var fid: int = target_b.fief_id if target_b != null else p.fief_id
		var f: Fief = sim.fiefs[fid]
		if in_castle:
			var ad: Dictionary = GameDB.fief_ages[clampi(f.age, 0, GameDB.fief_ages.size() - 1)]
			var can_emp: bool = p.in_own_castle and not p.emperor and p.gold >= float(ad.get("emperor_price", 1000))
			var emp_lit: bool = _bld_hover_part == "emperor" or can_emp or f.emperor_id >= 0
			var emp_r := Rect2(wp + BLD_EMPEROR_RECT.position, BLD_EMPEROR_RECT.size)
			_boite(canvas, emp_r, Color(0.26, 0.20, 0.10, 0.96) if emp_lit else Color(0.09, 0.10, 0.15, 0.92), ThemeFactory.COL_GOLD if emp_lit else Color(ThemeFactory.COL_GOLD_DIM, 0.65), 4)
			if _tex_action != null:
				canvas.draw_texture_rect_region(_tex_action, Rect2(emp_r.position + Vector2(3.0, 3.0), Vector2(18.0, 18.0)), Rect2(10.0 * 24.0, 0.0 if (can_emp or f.emperor_id >= 0) else 24.0, 24.0, 24.0))

			if FenetreNation.possible(sim, p):
				_bouton(canvas, font, Rect2(wp + BLD_NATION_RECT.position, BLD_NATION_RECT.size), "Nation", FenetreNation.question(sim, p) or nation_ouverte, _bld_hover_part == "nation")
				if nation_ouverte:
					if _a_des_primes(p):
						_bouton(canvas, font, Rect2(wp + BLD_PRIMES_RECT.position, BLD_PRIMES_RECT.size), "Bounties" if en else "Primes", false, _bld_hover_part == "primes")
					FenetreNation.dessiner(self, canvas, font, wp, p)
					return
			if _a_des_primes(p):
				var pretes: bool = f.primes.any(func(b: Dictionary) -> bool: return Primes.gagnee(p, b))
				_bouton(canvas, font, Rect2(wp + BLD_PRIMES_RECT.position, BLD_PRIMES_RECT.size), "Bounties" if en else "Primes",
					pretes or primes_ouvertes, _bld_hover_part == "primes")
				if primes_ouvertes:
					_draw_primes(canvas, font, wp, p, f)
					return

		# Top HP & castle repair bar
		_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(300.0, 26.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
		if target_b != null:
			var hp_w: float = 156.0 if in_castle else 288.0
			_texte_ombre(canvas, font, wp + Vector2(16.0, 58.0), "%s : %d / %d" % [GameDB.tr_ui("EtiquetteVie", "Vie"), int(ceil(target_b.hp)), target_b.max_hp], HORIZONTAL_ALIGNMENT_LEFT, hp_w, 10, ThemeFactory.COL_TEXT)
			_draw_hp_bar(canvas, Rect2(wp + Vector2(16.0, 62.0), Vector2(hp_w, 3.5)), target_b.hp, float(target_b.max_hp))
		if in_castle:
			var rep_lbls: Array[String] = ["+1", "+10", "MAX"]
			var needs_rep: bool = p.alive and target_b != null and target_b.hp < float(target_b.max_hp)
			for j in range(3):
				var rr_rel: Rect2 = _bld_castle_repair_rect(j)
				var rr := Rect2(wp + rr_rel.position, rr_rel.size)
				var r_hov: bool = _bld_hover_part == "repair" and _bld_hover_col == j
				var r_bg: Color = Color(0.20, 0.26, 0.14, 0.96) if r_hov else (Color(0.16, 0.13, 0.07, 0.92) if needs_rep else Color(0.08, 0.09, 0.14, 0.88))
				var r_border: Color = Color(0.68, 0.88, 0.48, 0.95) if r_hov else (Color(0.84, 0.66, 0.28, 0.72) if needs_rep else Color(0.28, 0.30, 0.38, 0.65))
				var r_fg: Color = Color(0.88, 1.0, 0.78) if r_hov else (Color(1.0, 0.94, 0.74) if needs_rep else Color(0.48, 0.50, 0.56))
				_boite(canvas, rr, r_bg, r_border, 3)
				_texte_ombre(canvas, font, rr.position + Vector2(0.0, 14.0), rep_lbls[j], HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 9, r_fg)

		# 11-row buy list well
		_boite(canvas, Rect2(wp + Vector2(10.0, 73.0), Vector2(300.0, 286.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		var row_labels: Array[String] = ["1", "5", "MAX"]
		for row in range(RES_ROWS):
			var ri: int = row + scroll_castle_res
			if ri >= GameDB.resources.size(): break
			var rd: Dictionary = GameDB.resources[ri]
			var ry: float = RES_LIST_Y + float(row) * RES_ROW_H
			var is_row_hov: bool = _bld_hover_row == row
			var row_r := Rect2(wp + Vector2(13.0, ry), Vector2(278.0, RES_ROW_H - 1.0))
			if is_row_hov:
				_boite(canvas, row_r, Color(0.16, 0.18, 0.26, 0.60), Color.TRANSPARENT, 3)
			elif row % 2 == 1:
				_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)

			_draw_inv_item_icon(canvas, composer.get_resource_icon(ri), Rect2(wp + Vector2(16.0, ry + 3.0), Vector2(18.0, 18.0)))
			_texte_ombre(canvas, font, wp + Vector2(37.0, ry + 15.0), str(rd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 78.0, 10, ThemeFactory.COL_TEXT)
			var price: float = p.bartered_price(float(rd.get("sell_price", 1.0)) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0)))
			var f_stock: int = int(f.get_resource(ri))
			var afford: bool = p.gold >= price
			if _tex_gold != null:
				_draw_inv_item_icon(canvas, _tex_gold, Rect2(wp + Vector2(117.0, ry + 7.0), Vector2(10.0, 10.0)))
			_texte_ombre(canvas, font, wp + Vector2(128.0, ry + 15.0), "%d" % int(price), HORIZONTAL_ALIGNMENT_RIGHT, 28.0, 10, Color(0.96, 0.84, 0.44) if afford else Color(0.96, 0.42, 0.38))
			_texte_ombre(canvas, font, wp + Vector2(159.0, ry + 15.0), "%d" % f_stock, HORIZONTAL_ALIGNMENT_RIGHT, 38.0, 10, ThemeFactory.COL_TEXT if f_stock > 0 else ThemeFactory.COL_TEXT_DIM)

			var active_buy: bool = p.alive and f_stock > 0
			for j in range(3):
				var br_rel: Rect2 = _bld_trade_btn_rect(row, j)
				var br := Rect2(wp + br_rel.position, br_rel.size)
				var b_hov: bool = _bld_hover_part == "trade_btn" and _bld_hover_row == row and _bld_hover_col == j
				var b_bg: Color = Color(0.24, 0.19, 0.10, 0.96) if b_hov else Color(0.12, 0.11, 0.10, 0.92)
				var b_border: Color = ThemeFactory.COL_GOLD if b_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.70 if active_buy else 0.35)
				var b_fg: Color = Color(1.0, 0.92, 0.66) if active_buy else Color(0.55, 0.52, 0.45)
				_boite(canvas, br, b_bg, b_border, 3)
				_texte_ombre(canvas, font, br.position + Vector2(0.0, 14.0), row_labels[j], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 9, b_fg)

		_draw_modern_scrollbar(canvas, wp, scroll_castle_res, GameDB.resources.size(), RES_ROWS, _dragging_scrollbar_win == 0, RES_SCROLL_UP_RECT, RES_SCROLL_TRACK_RECT, RES_SCROLL_DOWN_RECT, _bld_hover_part)
		return

	if h == null:
		return

	# Under construction badge in header
	if not h.built:
		var uc_r := Rect2(wp + Vector2(194.0, 10.0), Vector2(88.0, 18.0))
		_boite(canvas, uc_r, Color(0.24, 0.17, 0.06, 0.92), Color(0.92, 0.70, 0.24, 0.85), 4)
		_texte_ombre(canvas, font, uc_r.position + Vector2(0.0, 12.5), "Building" if en else "En construction", HORIZONTAL_ALIGNMENT_CENTER, uc_r.size.x, 9, Color(1.0, 0.88, 0.52))

	# 3. Integrity (HP) card
	_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(300.0, 26.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	_texte_ombre(canvas, font, wp + Vector2(16.0, 57.0), "%s : %d / %d" % [GameDB.tr_ui("EtiquetteVie", "Vie"), int(ceil(h.hp)), h.max_hp], HORIZONTAL_ALIGNMENT_LEFT, 160.0, 10, ThemeFactory.COL_TEXT)
	if p.in_own_house:
		var job_lbl: String = str(bd.get("job_f" if p.female else "job_m", ""))
		if not job_lbl.is_empty():
			_texte_ombre(canvas, font, wp + Vector2(174.0, 57.0), job_lbl, HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 10, Color(0.96, 0.84, 0.44))
	_draw_hp_bar(canvas, Rect2(wp + Vector2(16.0, 61.0), Vector2(288.0, 4.0)), h.hp, float(h.max_hp))

	# 4. Treasury / Owner bar
	_boite(canvas, Rect2(wp + Vector2(10.0, 73.0), Vector2(300.0, 30.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	if p.in_own_house:
		if _tex_gold != null:
			_draw_inv_item_icon(canvas, _tex_gold, Rect2(wp + Vector2(16.0, 81.0), Vector2(14.0, 14.0)))
		_texte_ombre(canvas, font, wp + Vector2(34.0, 92.0), "%s : %d" % [GameDB.tr_ui("EtiquetteArgent", "Argent"), int(floor(h.gold))], HORIZONTAL_ALIGNMENT_LEFT, 160.0, 11, Color(0.96, 0.86, 0.56))
		var g_active: bool = p.alive and h.gold >= 1.0
		var g_labels: Array[String] = ["1", "5", "MAX"]
		for j in range(3):
			var gr_rel: Rect2 = _bld_gold_btn_rect(j)
			var gr := Rect2(wp + gr_rel.position, gr_rel.size)
			var g_hov: bool = _bld_hover_part == "gold_btn" and _bld_hover_col == j
			var g_bg: Color = Color(0.28, 0.21, 0.10, 0.96) if g_hov else (Color(0.18, 0.13, 0.06, 0.92) if g_active else Color(0.08, 0.09, 0.14, 0.88))
			var g_border: Color = ThemeFactory.COL_GOLD if g_hov else (Color(0.84, 0.66, 0.28, 0.78) if g_active else Color(0.28, 0.30, 0.38, 0.65))
			var g_fg: Color = Color(1.0, 0.94, 0.74) if g_active else Color(0.50, 0.52, 0.56)
			_boite(canvas, gr, g_bg, g_border, 3)
			_texte_ombre(canvas, font, gr.position + Vector2(0.0, 14.0), g_labels[j], HORIZONTAL_ALIGNMENT_CENTER, gr.size.x, 9, g_fg)
	else:
		var owner_c: VendettaCharacter = sim.characters[h.id] if h.id >= 0 and h.id < sim.characters.size() else null
		var owner_name: String = owner_c.name if owner_c != null else "-"
		var dot_col: Color = Color(0.32, 0.68, 1.0) if (owner_c != null and owner_c.team_id == p.team_id) else Color(0.95, 0.32, 0.28)
		canvas.draw_circle(wp + Vector2(21.0, 88.0), 3.5, dot_col)
		_texte_ombre(canvas, font, wp + Vector2(30.0, 92.0), "%s %s" % ["Owner:" if en else "Propriétaire :", owner_name], HORIZONTAL_ALIGNMENT_LEFT, 270.0, 11, ThemeFactory.COL_TEXT)

	# 5. Subtype body
	if h.is_shop and not h.is_factory:
		var r_fab: int = int(bd.get("crafted_resource", -1))
		var r_dic: Dictionary = GameDB.resources[r_fab] if r_fab >= 0 and r_fab < GameDB.resources.size() else {}
		var r_nm: String = str(r_dic.get("name", "Stock"))
		var s_txt: String = ("%s : %s" % [r_nm, GameDB.tr_fen("EtiquetteStockVide", "Stock vide")]) if h.stock < 1.0 else ("%s : %d / %d" % [r_nm, int(h.stock), int(h.max_stock)])
		_boite(canvas, Rect2(wp + Vector2(10.0, 108.0), Vector2(300.0, 64.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		_boite(canvas, Rect2(wp + Vector2(16.0, 114.0), Vector2(28.0, 28.0)), Color(0.04, 0.05, 0.08, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.65), 4)
		if r_fab >= 0:
			_draw_inv_item_icon(canvas, composer.get_resource_icon(r_fab), Rect2(wp + Vector2(19.0, 117.0), Vector2(22.0, 22.0)))
		_texte_ombre(canvas, font, wp + Vector2(50.0, 128.0), s_txt, HORIZONTAL_ALIGNMENT_LEFT, 250.0, 11, ThemeFactory.COL_TEXT if h.stock >= 1.0 else ThemeFactory.COL_TEXT_DIM)
		var s_bar := Rect2(wp + Vector2(50.0, 134.0), Vector2(252.0, 4.5))
		_boite(canvas, s_bar, Color(0.03, 0.03, 0.05, 0.90), Color.TRANSPARENT, 2)
		var s_ratio: float = clampf(h.stock / maxf(1.0, h.max_stock), 0.0, 1.0)
		if s_ratio > 0.0:
			_boite(canvas, Rect2(s_bar.position, Vector2(maxf(2.0, s_bar.size.x * s_ratio), s_bar.size.y)), Color(0.55, 0.78, 0.40) if s_ratio >= 0.99 else Color(0.92, 0.74, 0.30), Color.TRANSPARENT, 2)

		var shop_buy_price: float = p.bartered_price(float(r_dic.get("sell_price", 1.0)) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0)))
		var act_lbl: String = ("Take stock:" if en else "Récupérer stock :") if p.in_own_house else (("Buy (%d):" if en else "Acheter (%d) :") % int(shop_buy_price))
		_texte_ombre(canvas, font, wp + Vector2(16.0, 160.0), act_lbl, HORIZONTAL_ALIGNMENT_LEFT, 180.0, 10, Color(0.96, 0.84, 0.44))
		var s_active: bool = h.built and p.alive and h.stock >= 1.0
		var s_labels: Array[String] = ["1", "5", "MAX"]
		for j in range(3):
			var sr_rel: Rect2 = _bld_shop_btn_rect(j)
			var sr := Rect2(wp + sr_rel.position, sr_rel.size)
			var s_hov: bool = _bld_hover_part == "shop_btn" and _bld_hover_col == j
			var s_bg: Color = Color(0.28, 0.21, 0.10, 0.96) if s_hov else (Color(0.18, 0.13, 0.06, 0.92) if s_active else Color(0.08, 0.09, 0.14, 0.88))
			var s_border: Color = ThemeFactory.COL_GOLD if s_hov else (Color(0.84, 0.66, 0.28, 0.78) if s_active else Color(0.28, 0.30, 0.38, 0.65))
			var s_fg: Color = Color(1.0, 0.94, 0.74) if s_active else Color(0.50, 0.52, 0.56)
			_boite(canvas, sr, s_bg, s_border, 3)
			_texte_ombre(canvas, font, sr.position + Vector2(0.0, 14.0), s_labels[j], HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 9, s_fg)

		# Production / Recipe card
		_boite(canvas, Rect2(wp + Vector2(10.0, 178.0), Vector2(300.0, 181.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		_texte_ombre(canvas, font, wp + Vector2(18.0, 196.0), "Production", HORIZONTAL_ALIGNMENT_LEFT, 280.0, 11, ThemeFactory.COL_GOLD)
		canvas.draw_line(wp + Vector2(18.0, 202.0), wp + Vector2(302.0, 202.0), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 1.0)
		var desc_s: String = str(bd.get("description", ""))
		var y_cur: float = 218.0
		for ln in _wrap_text(font, desc_s, 280.0, 10):
			if y_cur > 268.0: break
			_texte_ombre(canvas, font, wp + Vector2(18.0, y_cur), ln, HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT)
			y_cur += 14.0
		var raw_i: int = int(r_dic.get("raw_material", -1))
		var raw_q: float = float(r_dic.get("raw_qty", 1.0))
		var rec_r := Rect2(wp + Vector2(18.0, 276.0), Vector2(284.0, 38.0))
		_boite(canvas, rec_r, Color(0.04, 0.05, 0.08, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
		var mats: Array = Alliages.matieres(r_fab)
		if Chasse.est_cabane(h.building_type):   # its second stock
			var plein: bool = h.built and p.alive and h.stock_cuir >= 1.0
			var nom_cuir: String = "%s : %d / %d" % [str(GameDB.resources[Faune.CUIR].get("name", "")), int(h.stock_cuir), int(Chasse.MAX_CUIR)]
			if not p.in_own_house:
				nom_cuir += "  (%d)" % Chasse.prix_cuir(p)
			_draw_inv_item_icon(canvas, composer.get_resource_icon(Faune.CUIR), Rect2(rec_r.position + Vector2(8.0, 9.0), Vector2(20.0, 20.0)))
			_texte_ombre(canvas, font, rec_r.position + Vector2(34.0, 23.0), nom_cuir, HORIZONTAL_ALIGNMENT_LEFT, 152.0, 10, ThemeFactory.COL_TEXT if plein else ThemeFactory.COL_TEXT_DIM)
			for j in range(2):
				var cr_rel: Rect2 = _bld_cuir_btn_rect(j)
				_bouton(canvas, font, Rect2(wp + cr_rel.position, cr_rel.size), ["1", "MAX"][j], plein, _bld_hover_part == "cuir" and _bld_hover_col == j)
		elif mats.size() > 1:   # "icon x2 + icon x1 -> name"
			var mx: float = 6.0
			for mat: Array in mats:
				var peu: bool = p.get_resource(mat[0]) < mat[1]
				_draw_inv_item_icon(canvas, composer.get_resource_icon(mat[0]), Rect2(rec_r.position + Vector2(mx, 9.0), Vector2(20.0, 20.0)))
				_texte_ombre(canvas, font, rec_r.position + Vector2(mx + 21.0, 23.0), "x" + nombre(mat[1]), HORIZONTAL_ALIGNMENT_LEFT, 20.0, 10, Color(0.96, 0.42, 0.38) if peu else ThemeFactory.COL_TEXT)
				mx += 43.0
			_texte_ombre(canvas, font, rec_r.position + Vector2(138.0, 23.0), "->", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, ThemeFactory.COL_GOLD)
			_draw_inv_item_icon(canvas, composer.get_resource_icon(r_fab), Rect2(rec_r.position + Vector2(160.0, 9.0), Vector2(20.0, 20.0)))
			_texte_ombre(canvas, font, rec_r.position + Vector2(184.0, 23.0), r_nm, HORIZONTAL_ALIGNMENT_LEFT, 94.0, 10, Color(0.96, 0.86, 0.56))
		elif raw_i >= 0 and raw_i < GameDB.resources.size():
			var raw_nm: String = str(GameDB.resources[raw_i].get("name", ""))
			var have_raw: float = p.get_resource(raw_i)
			var low_raw: bool = have_raw < raw_q
			_draw_inv_item_icon(canvas, composer.get_resource_icon(raw_i), Rect2(rec_r.position + Vector2(8.0, 9.0), Vector2(20.0, 20.0)))
			_texte_ombre(canvas, font, rec_r.position + Vector2(32.0, 23.0), "%s (x%s)" % [raw_nm, nombre(raw_q)], HORIZONTAL_ALIGNMENT_LEFT, 106.0, 10, Color(0.96, 0.42, 0.38) if low_raw else ThemeFactory.COL_TEXT)
			_texte_ombre(canvas, font, rec_r.position + Vector2(138.0, 23.0), "->", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, ThemeFactory.COL_GOLD)
			if r_fab >= 0:
				_draw_inv_item_icon(canvas, composer.get_resource_icon(r_fab), Rect2(rec_r.position + Vector2(160.0, 9.0), Vector2(20.0, 20.0)))
			_texte_ombre(canvas, font, rec_r.position + Vector2(184.0, 23.0), r_nm, HORIZONTAL_ALIGNMENT_LEFT, 94.0, 10, Color(0.96, 0.86, 0.56))
		else:
			if r_fab >= 0:
				_draw_inv_item_icon(canvas, composer.get_resource_icon(r_fab), Rect2(rec_r.position + Vector2(8.0, 9.0), Vector2(20.0, 20.0)))
			_texte_ombre(canvas, font, rec_r.position + Vector2(34.0, 23.0), "Self-producing" if en else "Production autonome", HORIZONTAL_ALIGNMENT_LEFT, 240.0, 10, Color(0.68, 0.90, 0.52))
		if Auberge.est_auberge(h.building_type):
			var prix_r: int = Auberge.prix_repas(p, h)
			_bouton(canvas, font, Rect2(wp + BLD_REPAS_RECT.position, BLD_REPAS_RECT.size),
				("Eat a meal" if en else "Manger un repas") + ("\n%d %s" % [prix_r, "gold" if en else "or"] if prix_r > 0 else ""),
				h.built and p.alive and h.stock >= 1.0 and p.gold >= prix_r, _bld_hover_part == "repas")
			_bouton(canvas, font, Rect2(wp + BLD_MERCENAIRE_RECT.position, BLD_MERCENAIRE_RECT.size),
				("Hire a mercenary" if en else "Engager un mercenaire") + "\n%d %s" % [Auberge.prix_mercenaire(sim, p), "gold" if en else "or"],
				h.built and p.alive and Auberge.refus(sim, p) == "", _bld_hover_part == "mercenaire")
		elif r_fab >= 0:
			var base_sell: int = int(r_dic.get("sell_price", 1))
			_texte_ombre(canvas, font, wp + Vector2(18.0, 336.0), "%s : %d" % [("Base price" if en else "Prix de base"), base_sell], HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT_DIM)

	elif h.service_type > 0 and h.service_type < GameDB.services.size():
		var sd: Dictionary = GameDB.services[h.service_type]
		var has_stock: bool = h.max_stock > 0.0
		var srv_h: float = 76.0 if has_stock else 38.0
		_boite(canvas, Rect2(wp + Vector2(10.0, 108.0), Vector2(300.0, srv_h)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		_texte_ombre(canvas, font, wp + Vector2(18.0, 126.0), str(sd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 168.0, 12, ThemeFactory.COL_GOLD)
		if has_stock:
			var s_txt: String = "%d / %d" % [int(h.stock), int(h.max_stock)]
			_texte_ombre(canvas, font, wp + Vector2(190.0, 126.0), s_txt, HORIZONTAL_ALIGNMENT_RIGHT, 112.0, 10, ThemeFactory.COL_TEXT if h.stock >= 1.0 else ThemeFactory.COL_TEXT_DIM)
			var sb_r := Rect2(wp + Vector2(18.0, 134.0), Vector2(284.0, 4.5))
			_boite(canvas, sb_r, Color(0.03, 0.03, 0.05, 0.90), Color.TRANSPARENT, 2)
			var sr_f: float = clampf(h.stock / maxf(1.0, h.max_stock), 0.0, 1.0)
			if sr_f > 0.0:
				_boite(canvas, Rect2(sb_r.position, Vector2(maxf(2.0, sb_r.size.x * sr_f), sb_r.size.y)), Color(0.45, 0.76, 0.92), Color.TRANSPARENT, 2)
			var sp: float = float(sd.get("price", 0.0))
			if not p.in_own_house: sp = p.bartered_price(sp)
			if sp > 0.0:
				if _tex_gold != null:
					_draw_inv_item_icon(canvas, _tex_gold, Rect2(wp + Vector2(18.0, 148.0), Vector2(12.0, 12.0)))
				_texte_ombre(canvas, font, wp + Vector2(34.0, 158.0), "%s : %d" % [GameDB.tr_ui("EtiquettePrix", "Prix"), int(sp)], HORIZONTAL_ALIGNMENT_LEFT, 150.0, 10, Color(0.96, 0.86, 0.56))
			else:
				_texte_ombre(canvas, font, wp + Vector2(18.0, 158.0), "Free" if en else "Gratuit", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 10, Color(0.68, 0.90, 0.52))
			_texte_ombre(canvas, font, wp + Vector2(18.0, 174.0), "Right-click: auto" if en else "Clic droit : auto", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 9, ThemeFactory.COL_TEXT_DIM)

			var srv_r := Rect2(wp + BLD_SERVICE_BTN_RECT.position, BLD_SERVICE_BTN_RECT.size)
			var srv_hov: bool = _bld_hover_part == "service"
			var srv_ok: bool = h.built and h.stock >= 1.0
			var srv_bg: Color = Color(0.24, 0.14, 0.06, 0.95) if p.auto_service else (Color(0.24, 0.19, 0.10, 0.96) if srv_hov else (Color(0.14, 0.15, 0.22, 0.94) if srv_ok else Color(0.08, 0.09, 0.14, 0.88)))
			var srv_border: Color = COL_ORANGE if p.auto_service else (ThemeFactory.COL_GOLD if srv_hov else (Color(ThemeFactory.COL_GOLD_DIM, 0.80) if srv_ok else Color(0.28, 0.30, 0.38, 0.65)))
			_boite(canvas, srv_r, srv_bg, srv_border, 4, 2 if p.auto_service else 1)
			if _tex_action != null:
				canvas.draw_texture_rect_region(_tex_action, Rect2(srv_r.position + Vector2(6.0, 4.0), Vector2(18.0, 18.0)), Rect2(122.0, 2.0 if srv_ok else 26.0, 20.0, 20.0))
			var srv_lbl: String = "AUTO" if p.auto_service else ("Use" if en else "Utiliser")
			_texte_ombre(canvas, font, srv_r.position + Vector2(26.0, 17.0), srv_lbl, HORIZONTAL_ALIGNMENT_CENTER, srv_r.size.x - 32.0, 10, Color(1.0, 0.92, 0.72) if (p.auto_service or srv_hov or srv_ok) else ThemeFactory.COL_TEXT_DIM)

		var desc_y0: float = 108.0 + srv_h + 6.0
		_boite(canvas, Rect2(wp + Vector2(10.0, desc_y0), Vector2(300.0, 359.0 - desc_y0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		var ly_s: float = desc_y0 + 18.0
		for ln in _wrap_text(font, str(sd.get("description", "")), 280.0, 10):
			if ly_s > 322.0: break
			_texte_ombre(canvas, font, wp + Vector2(18.0, ly_s), ln, HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT)
			ly_s += 15.0
		var raw_s: int = int(sd.get("raw_material", -1))
		if raw_s >= 0 and raw_s < GameDB.resources.size():
			var raw_sq: float = float(sd.get("raw_qty", 1.0))
			var raw_snm: String = str(GameDB.resources[raw_s].get("name", ""))
			_draw_inv_item_icon(canvas, composer.get_resource_icon(raw_s), Rect2(wp + Vector2(18.0, 330.0), Vector2(18.0, 18.0)))
			_texte_ombre(canvas, font, wp + Vector2(40.0, 343.0), "%s : %s (x%s)" % [("Supply" if en else "Matière"), raw_snm, nombre(raw_sq)], HORIZONTAL_ALIGNMENT_LEFT, 256.0, 10, ThemeFactory.COL_TEXT_DIM)

	elif h.is_factory:
		# Compact stock strip
		_boite(canvas, Rect2(wp + Vector2(10.0, 108.0), Vector2(300.0, 22.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
		_texte_ombre(canvas, font, wp + Vector2(16.0, 123.0), "%s%d / %d" % [GameDB.tr_fen("EtiquetteObjets", "Objets : "), int(h.stock), int(h.max_stock)], HORIZONTAL_ALIGNMENT_LEFT, 120.0, 10, ThemeFactory.COL_TEXT)
		var fbar := Rect2(wp + Vector2(140.0, 116.5), Vector2(162.0, 5.0))
		_boite(canvas, fbar, Color(0.03, 0.03, 0.05, 0.90), Color.TRANSPARENT, 2)
		var fr_val: float = clampf(h.stock / maxf(1.0, h.max_stock), 0.0, 1.0)
		if fr_val > 0.0:
			_boite(canvas, Rect2(fbar.position, Vector2(maxf(2.0, fbar.size.x * fr_val), fbar.size.y)), Color(0.55, 0.78, 0.40) if fr_val >= 0.99 else Color(0.92, 0.74, 0.30), Color.TRANSPARENT, 2)

		# Recessed 8-row crafted objects list well
		_boite(canvas, Rect2(wp + Vector2(10.0, 134.0), Vector2(300.0, 225.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		var co: Array = bd.get("crafted_objects", [])
		var fid: int = p.fief_id
		var cur_age: int = sim.fiefs[fid].age if fid >= 0 and fid < sim.fiefs.size() else 0
		for row in range(BLD_CRAFT_ROWS):
			var r_slot: int = row + scroll_craft
			if r_slot >= co.size(): break
			var oi: int = int(co[r_slot])
			var o: Dictionary = GameDB.objects[oi]
			var ry: float = BLD_CRAFT_LIST_Y + float(row) * BLD_CRAFT_ROW_H
			var age_ok: bool = int(o.get("age", 1)) - 1 <= cur_age
			var st_cnt: int = int(h.crafted_object_stock[r_slot]) if r_slot < h.crafted_object_stock.size() else 0
			var q_cnt: int = 0
			if p.in_own_house:
				for qi in h.craft_queue:
					if int(qi) == r_slot: q_cnt += 1
			var is_crafting: bool = p.in_own_house and p.action == 500 and p.craft_idx == r_slot
			var is_row_hov: bool = _bld_hover_row == row

			var row_r := Rect2(wp + Vector2(13.0, ry), Vector2(278.0, 26.0))
			if is_crafting or q_cnt > 0:
				_boite(canvas, row_r, Color(0.24, 0.18, 0.08, 0.55) if not is_row_hov else Color(0.30, 0.22, 0.10, 0.72), Color(0.84, 0.66, 0.28, 0.45 if is_crafting else 0.30), 3)
			elif is_row_hov:
				_boite(canvas, row_r, Color(0.16, 0.18, 0.26, 0.60), Color.TRANSPARENT, 3)
			elif row % 2 == 1:
				_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)

			var ico_rel: Rect2 = _bld_craft_obj_icon_rect(row)
			var ico_r := Rect2(wp + ico_rel.position, ico_rel.size)
			_boite(canvas, ico_r, Color(0.04, 0.05, 0.08, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.50 if age_ok else 0.22), 3)
			_draw_inv_item_icon(canvas, composer.get_item_icon(oi), Rect2(ico_r.position + Vector2(2.0, 1.5), Vector2(20.0, 20.0)), Color.WHITE if age_ok else Color(1.0, 1.0, 1.0, 0.45))

			var nm_col: Color = ThemeFactory.COL_TEXT if age_ok else ThemeFactory.COL_TEXT_DIM
			_texte_ombre(canvas, font, wp + Vector2(43.0, ry + 16.0), str(o.get("name_plural", o.get("name", ""))), HORIZONTAL_ALIGNMENT_LEFT, 136.0, 10, nm_col)
			_texte_ombre(canvas, font, wp + Vector2(181.0, ry + 16.0), "x%d" % st_cnt, HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 10, Color(0.96, 0.84, 0.44) if st_cnt > 0 else ThemeFactory.COL_TEXT_DIM)

			if p.in_own_house:
				var can_c: bool = age_ok and p.peut_construire_objet(r_slot, h)
				var cb_rel: Rect2 = _bld_craft_btn_rect(row)
				var cb := Rect2(wp + cb_rel.position, cb_rel.size)
				var c_hov: bool = _bld_hover_part == "craft_btn" and _bld_hover_row == row
				var c_bg: Color = Color(0.28, 0.21, 0.10, 0.96) if (c_hov or is_crafting) else (Color(0.16, 0.13, 0.07, 0.92) if can_c else Color(0.08, 0.09, 0.14, 0.88))
				var c_border: Color = ThemeFactory.COL_GOLD if (c_hov or is_crafting) else (Color(0.84, 0.66, 0.28, 0.72) if can_c else Color(0.28, 0.30, 0.38, 0.55))
				_boite(canvas, cb, c_bg, c_border, 3)
				if _tex_action != null:
					var c_src: Rect2 = Rect2(24.0, 48.0, 24.0, 24.0) if not age_ok else Rect2(26.0, 2.0 if can_c else 26.0, 20.0, 20.0)
					canvas.draw_texture_rect_region(_tex_action, Rect2(cb.position + Vector2(4.0, 2.5), Vector2(18.0, 18.0)), c_src)
				if is_crafting:
					var dur: float = maxf(1.0, float(o.get("craft_duration", 100)))
					var pct: float = clampf(p.craft_progress / dur, 0.0, 1.0)
					_texte_ombre(canvas, font, wp + Vector2(250.0, ry + 13.0 if q_cnt > 0 else ry + 16.0), "%d%%" % clampi(int(pct * 100.0), 0, 100), HORIZONTAL_ALIGNMENT_RIGHT, 39.0, 9, Color(1.0, 0.92, 0.56))
					if q_cnt > 0:
						_texte_ombre(canvas, font, wp + Vector2(250.0, ry + 23.0), "+%d" % q_cnt, HORIZONTAL_ALIGNMENT_RIGHT, 39.0, 8, Color(0.92, 0.94, 0.98))
					if pct > 0.0:
						canvas.draw_rect(Rect2(row_r.position.x + 2.0, row_r.end.y - 2.0, maxf(2.0, (row_r.size.x - 4.0) * pct), 2.0), Color(0.96, 0.78, 0.26, 0.92), true)
				elif q_cnt > 0:
					_texte_ombre(canvas, font, wp + Vector2(250.0, ry + 16.0), "+%d" % q_cnt, HORIZONTAL_ALIGNMENT_RIGHT, 39.0, 10, Color(1.0, 0.94, 0.76))

		_draw_modern_scrollbar(canvas, wp, scroll_craft, co.size(), BLD_CRAFT_ROWS, _dragging_scrollbar_win == 0, BLD_CRAFT_SCROLL_UP_RECT, BLD_CRAFT_SCROLL_TRACK_RECT, BLD_CRAFT_SCROLL_DOWN_RECT, _bld_hover_part)

	else:
		# Plain house / tower info card
		_boite(canvas, Rect2(wp + Vector2(10.0, 108.0), Vector2(300.0, 251.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
		var ly_p: float = 128.0
		for ln in _wrap_text(font, str(bd.get("description", "")), 280.0, 10):
			if ly_p > 300.0: break
			_texte_ombre(canvas, font, wp + Vector2(18.0, ly_p), ln, HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT)
			ly_p += 15.0
		if h.can_shoot:
			var t_r := Rect2(wp + Vector2(18.0, ly_p + 6.0), Vector2(116.0, 20.0))
			_boite(canvas, t_r, Color(0.22, 0.12, 0.10, 0.92), Color(0.90, 0.42, 0.32, 0.80), 4)
			_texte_ombre(canvas, font, t_r.position + Vector2(0.0, 13.5), "Defense tower" if en else "Tour défensive", HORIZONTAL_ALIGNMENT_CENTER, t_r.size.x, 9, Color(1.0, 0.74, 0.68))
		if p.in_own_house:
			var used_hs: int = 0
			for oi_h in h.house_inventory:
				if oi_h >= 0:
					used_hs += 1
			_texte_ombre(canvas, font, wp + Vector2(18.0, 344.0), "%s : %d / %d" % [("House storage" if en else "Stock maison"), used_hs, h.house_inventory.size()], HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT_DIM)


## A small button with one or two lines
func _bouton(canvas: CanvasItem, font: Font, r: Rect2, texte: String, actif: bool, survol: bool) -> void:
	_boite(canvas, r, Color(0.28, 0.21, 0.10, 0.96) if survol else (Color(0.18, 0.13, 0.06, 0.92) if actif else Color(0.08, 0.09, 0.14, 0.88)),
		ThemeFactory.COL_GOLD if survol else (Color(0.84, 0.66, 0.28, 0.78) if actif else Color(0.28, 0.30, 0.38, 0.65)), 4)
	var lignes: PackedStringArray = texte.split("\n")
	for i in range(lignes.size()):
		_texte_ombre(canvas, font, r.position + Vector2(2.0, r.size.y * 0.5 + 4.0 + 13.0 * (i - (lignes.size() - 1) * 0.5)), lignes[i],
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4.0, 10, (Color(1.0, 0.94, 0.74) if i == 0 else Color(0.96, 0.84, 0.44)) if actif else Color(0.50, 0.52, 0.56))


## The bounty board hangs in the player's own castle, in the worlds with events
func _a_des_primes(p: VendettaCharacter) -> bool:
	return p.in_own_castle and not sim.evenement.is_empty() and not sim.fiefs[p.fief_id].primes.is_empty()


func _draw_primes(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter, f: Fief) -> void:
	var en: bool = GameDB.lang_idx == 1
	for k in range(f.primes.size()):
		var b: Dictionary = f.primes[k]
		var r := Rect2(wp + _prime_carte_rect(k).position, _prime_carte_rect(k).size)
		var prete: bool = Primes.gagnee(p, b)
		_boite(canvas, r, Color(0.06, 0.07, 0.11, 0.78), ThemeFactory.COL_GOLD if prete else Color(ThemeFactory.COL_GOLD_DIM, 0.40), 5)
		if b["g"] == "":
			var reste: int = ceili(float(b["t"] - sim.duree_partie) / maxf(1.0, sim.speed_hz))
			_texte_ombre(canvas, font, r.position + Vector2(10.0, 52.0), ("New bounty in %d s" if en else "Nouvelle prime dans %d s") % maxi(0, reste),
				HORIZONTAL_ALIGNMENT_CENTER, 280.0, 11, ThemeFactory.COL_TEXT_DIM)
			continue
		var fait: int = Primes.fait(p, b)
		_draw_icone_prime(canvas, b, Rect2(r.position + Vector2(8.0, 8.0), Vector2(36.0, 36.0)))
		_texte_ombre(canvas, font, r.position + Vector2(54.0, 24.0), Primes.texte(b), HORIZONTAL_ALIGNMENT_LEFT, 240.0, 12, ThemeFactory.COL_TEXT)
		var barre := Rect2(r.position + Vector2(54.0, 34.0), Vector2(190.0, 5.0))
		_boite(canvas, barre, Color(0.03, 0.03, 0.05, 0.90), Color.TRANSPARENT, 2)
		if fait > 0:
			_boite(canvas, Rect2(barre.position, Vector2(barre.size.x * fait / b["n"], barre.size.y)), Color(0.55, 0.78, 0.40) if prete else Color(0.92, 0.74, 0.30), Color.TRANSPARENT, 2)
		_texte_ombre(canvas, font, r.position + Vector2(250.0, 41.0), "%d / %d" % [fait, b["n"]], HORIZONTAL_ALIGNMENT_RIGHT, 42.0, 10, ThemeFactory.COL_TEXT)
		if _tex_gold != null:
			_draw_inv_item_icon(canvas, _tex_gold, Rect2(r.position + Vector2(12.0, 70.0), Vector2(16.0, 16.0)))
		_texte_ombre(canvas, font, r.position + Vector2(34.0, 83.0), "%d %s" % [b["or"], "gold" if en else "or"], HORIZONTAL_ALIGNMENT_LEFT, 140.0, 12, Color(0.96, 0.84, 0.44))
		var br: Rect2 = _prime_btn_rect(k)
		_bouton(canvas, font, Rect2(wp + br.position, br.size), ("Deliver" if en else "Livrer") if b["g"] == Primes.LIVRER else ("Collect" if en else "Encaisser"),
			prete, prete and _bld_hover_part == "prime" and _bld_hover_row == k)


func _draw_icone_prime(canvas: CanvasItem, b: Dictionary, r: Rect2) -> void:
	_boite(canvas, r, Color(0.04, 0.05, 0.08, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.65), 4)
	if b["g"] == Primes.LIVRER:
		_draw_inv_item_icon(canvas, composer.get_resource_icon(b["c"]), r.grow(-5.0))
	elif Primes.CHASSES.has(b["g"]):
		var bete: Texture2D = composer.get_tex("Persos/Monstres/" + FauneRendu.IMAGES[int(b["c"])])
		if bete != null:   # standing, in profile, as large as it fits
			var t := Vector2(bete.get_width() / 3.0, bete.get_height() / 4.0)
			var place: Rect2 = r.grow(-3.0)
			var l: Vector2 = t * minf(place.size.x / t.x, place.size.y / t.y)
			canvas.draw_texture_rect_region(bete, Rect2(place.get_center() - l * 0.5, l), Rect2(t.x, t.y, t.x, t.y))
	else:   # crossed swords
		_draw_inv_item_icon(canvas, composer.get_item_icon(13), r.grow(-5.0))


## What eating a resource gives, without the zeros (herbs: +0.5 Vie, beer:
## +2 Moral); "" when it gives nothing
static func gains_ressource(rd: Dictionary) -> String:
	var parts: Array[String] = []
	for g in [["gain_hp", "EtiquetteVie", "Vie"], ["gain_energy", "EtiquetteEnergie", "Énergie"],
			["gain_magic", "EtiquetteMagie", "Magie"], ["gain_morale", "EtiquetteMoral", "Moral"]]:
		var v: float = float(rd.get(g[0], 0.0))
		if not is_zero_approx(v):
			parts.append("%s%s %s" % ["+" if v > 0.0 else "", nombre(v), GameDB.tr_ui(g[1], g[2])])
	var nourri: float = float(rd.get("well_fed", 0.0))
	if nourri > 0.0:
		parts.append(("\nWell fed for %d s: energy comes back,\nattack and defense recharge faster" if GameDB.lang_idx == 1 \
			else "\nBien nourri %d s : l'énergie remonte,\nattaque et défense se rechargent plus vite") % int(nourri))
	if is_same(rd, VB.res(Auberge.REPAS)):
		parts.append("\nBlows 15 % stronger and better taken" if GameDB.lang_idx == 1 else "\nCoups 15 % plus forts et mieux encaissés")
	return ("\n" + " ".join(parts)) if not parts.is_empty() else ""


## 5 or 0.5: whole numbers without decimals
static func nombre(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else String.num(v, 2)


func _can_afford_craft(p: VendettaCharacter, o: Dictionary) -> bool:
	var pr: Dictionary = o.get("price_resources", {})
	for rk in pr.keys():
		if p.get_resource(int(rk)) < float(pr[rk]):
			return false
	return true


func _draw_win_resources(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var m_cible: VendettaBuilding = sim.get_house(p.target_house_id)
	var in_trade: bool = p.in_own_castle or p.in_other_castle or (m_cible != null and m_cible.is_market)
	var in_own_non_market: bool = p.in_own_house and not _occupied_is_market(p)
	var en: bool = GameDB.lang_idx == 1
	var is_live_drag: bool = _live_drag_win_idx == 1

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, gold pill & close button (drag anywhere empty to move)
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _res_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	var title: String = GameDB.tr_iface("TitreFenetreVente", "Vendre") if in_trade else GameDB.tr_iface("TitreFenetreRessources", "Ressources")
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), title, HORIZONTAL_ALIGNMENT_LEFT, 102.0, 13, ThemeFactory.COL_GOLD)

	var gold_rect := Rect2(wp + INV_GOLD_RECT.position, INV_GOLD_RECT.size)
	var gold_hov: bool = _res_hover_part == "gold"
	_boite(canvas, gold_rect, Color(0.04, 0.05, 0.08, 0.92), ThemeFactory.COL_GOLD if gold_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.6), 4)
	if _tex_gold != null:
		_draw_inv_item_icon(canvas, _tex_gold, Rect2(gold_rect.position + Vector2(6.0, 5.0), Vector2(14.0, 14.0)))
	_texte_ombre(canvas, font, gold_rect.position + Vector2(24.0, 16.0), "%s : %d" % [GameDB.tr_ui("EtiquetteArgent", "Argent"), int(floor(p.gold))], HORIZONTAL_ALIGNMENT_LEFT, 128.0, 11, Color(1.0, 0.94, 0.72) if gold_hov else Color(0.96, 0.86, 0.56))
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(1), Vector2(24.0, 24.0)), _res_hover_part == "close")

	# 3. Bulk action sub-bar (own-house gold deposit, bulk sell, or bulk take)
	_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(300.0, 26.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	var bulk_lbl: String
	var bulk_lbl_col: Color
	var bulk_btns: Array[String]
	var warm_bulk: bool = in_own_non_market or in_trade
	if in_own_non_market:
		bulk_lbl = "Deposit gold:" if en else "Déposer argent :"
		bulk_lbl_col = Color(0.96, 0.82, 0.44)
		bulk_btns = ["1", "5", "MAX"]
	elif in_trade:
		bulk_lbl = "Sell all:" if en else "Vendre tout :"
		bulk_lbl_col = Color(0.96, 0.82, 0.44)
		bulk_btns = [">20", "I&C", "All" if en else "Tout"]
	else:
		bulk_lbl = "Take all:" if en else "Prendre tout :"
		bulk_lbl_col = ThemeFactory.COL_TEXT_DIM
		bulk_btns = [">20", "I&C", "All" if en else "Tout"]
	_texte_ombre(canvas, font, wp + Vector2(16.0, 60.0), bulk_lbl, HORIZONTAL_ALIGNMENT_LEFT, 160.0, 10, bulk_lbl_col)
	for j in range(3):
		var br_rel: Rect2 = _res_bulk_rect(j)
		var br := Rect2(wp + br_rel.position, br_rel.size)
		var b_hov: bool = _res_hover_part == "bulk" and _res_hover_col == j
		var b_bg: Color = (Color(0.26, 0.20, 0.10, 0.96) if warm_bulk else Color(0.18, 0.20, 0.28, 0.96)) if b_hov else (Color(0.16, 0.12, 0.06, 0.92) if warm_bulk else Color(0.09, 0.10, 0.15, 0.92))
		var b_border: Color = ThemeFactory.COL_GOLD if b_hov else (Color(0.84, 0.66, 0.28, 0.72) if warm_bulk else Color(0.32, 0.34, 0.44, 0.8))
		var b_fg: Color = Color(1.0, 0.94, 0.74) if (b_hov or warm_bulk) else ThemeFactory.COL_TEXT
		_boite(canvas, br, b_bg, b_border, 3)
		_texte_ombre(canvas, font, br.position + Vector2(0.0, 14.0), bulk_btns[j], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 10, b_fg)

	# 4. Resource list well (11 visible rows)
	_boite(canvas, Rect2(wp + Vector2(10.0, 73.0), Vector2(300.0, 286.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
	var h: VendettaBuilding = sim.get_house(p.id) if p.in_own_house else null
	var shop_res: int = int(GameDB.buildings[h.building_type].get("crafted_resource", -1)) if h != null and h.is_shop and h.max_stock > 0.0 and h.building_type >= 0 else -1
	var row_labels: Array[String] = ["1", "5", "MAX"]
	for row in range(RES_ROWS):
		var ri: int = row + scroll_res
		if ri >= GameDB.resources.size(): break
		var rd: Dictionary = GameDB.resources[ri]
		var ry: float = RES_LIST_Y + float(row) * RES_ROW_H
		var cur_q: float = p.get_resource(ri)
		var max_q: float = maxf(1.0, p.max_resources(ri))
		var sel_q: float = float(p.selected_resources.get(ri, 0.0))
		var is_shop_row: bool = p.in_own_house and shop_res == ri
		var is_row_hov: bool = _res_hover_row == row

		var row_r := Rect2(wp + Vector2(13.0, ry), Vector2(278.0, RES_ROW_H - 1.0))
		if is_shop_row or sel_q > 0.0:
			_boite(canvas, row_r, Color(0.24, 0.18, 0.08, 0.55) if not is_row_hov else Color(0.30, 0.22, 0.10, 0.72), Color(0.84, 0.66, 0.28, 0.35), 3)
		elif is_row_hov:
			_boite(canvas, row_r, Color(0.16, 0.18, 0.26, 0.60), Color.TRANSPARENT, 3)
		elif row % 2 == 1:
			_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)

		# Icon
		_draw_inv_item_icon(canvas, composer.get_resource_icon(ri), Rect2(wp + Vector2(16.0, ry + 3.0), Vector2(18.0, 18.0)))

		# Name (normal) or sell price (trade)
		var lbl: String = ("%s : %d" % [GameDB.tr_ui("EtiquettePrix", "Prix"), int(float(rd.get("sell_price", 1)) * _coef_marchand(p, false))]) if in_trade else str(rd.get("name", ""))
		var lbl_col: Color = Color(0.96, 0.82, 0.44) if in_trade else (ThemeFactory.COL_TEXT if cur_q >= 1.0 else ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, wp + Vector2(37.0, ry + 15.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, 84.0, 10, lbl_col)

		# Quantity + mini capacity bar
		var ratio: float = clampf(cur_q / max_q, 0.0, 1.0)
		var is_full: bool = cur_q >= max_q
		var qty_col: Color = Color(0.68, 0.90, 0.52) if is_full else (Color(1.0, 0.96, 0.86) if cur_q >= 1.0 else ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, wp + Vector2(123.0, ry + 14.0), "%d/%d" % [int(cur_q), int(max_q)], HORIZONTAL_ALIGNMENT_RIGHT, 50.0, 10, qty_col)
		var bar_r := Rect2(wp + Vector2(123.0, ry + 17.5), Vector2(50.0, 3.0))
		_boite(canvas, bar_r, Color(0.03, 0.03, 0.05, 0.9), Color.TRANSPARENT, 1)
		if ratio > 0.0:
			var bar_col: Color = Color(0.55, 0.78, 0.40) if is_full else Color(0.92, 0.74, 0.30)
			_boite(canvas, Rect2(bar_r.position, Vector2(maxf(2.0, bar_r.size.x * ratio), bar_r.size.y)), bar_col, Color.TRANSPARENT, 1)

		# Eat button (edible resources only)
		if bool(rd.get("edible", false)):
			var er_rel: Rect2 = _res_eat_rect(row)
			var er := Rect2(wp + er_rel.position, er_rel.size)
			var e_hov: bool = _res_hover_part == "eat" and _res_hover_row == row
			_draw_modern_eat_btn(canvas, er, e_hov, p.alive and cur_q >= 1.0)

		# 3 per-row action pills (1, 5, MAX)
		var active_row: bool = p.alive and (cur_q >= 1.0 or sel_q > 0.0)
		for j in range(3):
			var rr_rel: Rect2 = _res_row_btn_rect(row, j)
			var rr := Rect2(wp + rr_rel.position, rr_rel.size)
			var r_hov: bool = _res_hover_part == "row_btn" and _res_hover_row == row and _res_hover_col == j
			var r_bg: Color
			var r_border: Color
			var r_fg: Color
			if is_shop_row:
				r_bg = Color(0.28, 0.21, 0.10, 0.96) if r_hov else Color(0.18, 0.13, 0.06, 0.92)
				r_border = ThemeFactory.COL_GOLD if r_hov else Color(0.84, 0.66, 0.28, 0.78)
				r_fg = Color(1.0, 0.94, 0.74) if active_row else Color(0.68, 0.60, 0.42)
			elif in_trade:
				r_bg = Color(0.24, 0.19, 0.10, 0.96) if r_hov else Color(0.12, 0.11, 0.10, 0.92)
				r_border = ThemeFactory.COL_GOLD if r_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.70)
				r_fg = Color(1.0, 0.92, 0.66) if active_row else Color(0.55, 0.52, 0.45)
			else:
				r_bg = Color(0.18, 0.20, 0.28, 0.96) if r_hov else Color(0.08, 0.09, 0.14, 0.92)
				r_border = ThemeFactory.COL_GOLD if r_hov else Color(0.28, 0.30, 0.40, 0.80)
				r_fg = ThemeFactory.COL_TEXT if active_row else Color(0.46, 0.48, 0.54)
			_boite(canvas, rr, r_bg, r_border, 3)
			_texte_ombre(canvas, font, rr.position + Vector2(0.0, 14.0), row_labels[j], HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 9, r_fg)

	# 5. Modern rounded scrollbar
	_draw_modern_scrollbar(canvas, wp, scroll_res, GameDB.resources.size(), RES_ROWS, _dragging_scrollbar_win == 1, RES_SCROLL_UP_RECT, RES_SCROLL_TRACK_RECT, RES_SCROLL_DOWN_RECT, _res_hover_part)


func _draw_modern_scrollbar(canvas: CanvasItem, wp: Vector2, cur: int, total: int, page_rows: int, dragging: bool,
		up_rel: Rect2 = RES_SCROLL_UP_RECT, tr_rel: Rect2 = RES_SCROLL_TRACK_RECT, dn_rel: Rect2 = RES_SCROLL_DOWN_RECT,
		hover_part: String = "") -> void:
	var max_sc: int = maxi(0, total - page_rows)
	if max_sc <= 0:
		return
	var up_r := Rect2(wp + up_rel.position, up_rel.size)
	var tr_r := Rect2(wp + tr_rel.position, tr_rel.size)
	var dn_r := Rect2(wp + dn_rel.position, dn_rel.size)
	var up_hov: bool = hover_part == "scroll_up"
	var dn_hov: bool = hover_part == "scroll_down"
	var tr_hov: bool = dragging or hover_part == "scroll_track"

	_boite(canvas, up_r, Color(0.18, 0.20, 0.28, 0.96) if up_hov else Color(0.09, 0.10, 0.15, 0.90), ThemeFactory.COL_GOLD if up_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.45), 3)
	_boite(canvas, dn_r, Color(0.18, 0.20, 0.28, 0.96) if dn_hov else Color(0.09, 0.10, 0.15, 0.90), ThemeFactory.COL_GOLD if dn_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.45), 3)
	var up_c: Vector2 = up_r.get_center()
	var dn_c: Vector2 = dn_r.get_center()
	var uc: Color = ThemeFactory.COL_GOLD if up_hov else ThemeFactory.COL_TEXT_DIM
	var dc: Color = ThemeFactory.COL_GOLD if dn_hov else ThemeFactory.COL_TEXT_DIM
	canvas.draw_polygon(PackedVector2Array([up_c + Vector2(0.0, -3.0), up_c + Vector2(-3.5, 2.5), up_c + Vector2(3.5, 2.5)]), PackedColorArray([uc, uc, uc]))
	canvas.draw_polygon(PackedVector2Array([dn_c + Vector2(0.0, 3.0), dn_c + Vector2(-3.5, -2.5), dn_c + Vector2(3.5, -2.5)]), PackedColorArray([dc, dc, dc]))

	_boite(canvas, tr_r, Color(0.04, 0.05, 0.08, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.30), 3)
	var thumb_h: float = maxf(24.0, tr_r.size.y * float(page_rows) / float(maxi(1, total)))
	var frac: float = clampf(float(cur) / float(max_sc), 0.0, 1.0)
	var thumb_y: float = tr_r.position.y + (tr_r.size.y - thumb_h) * frac
	var thumb_r := Rect2(tr_r.position.x + 1.0, thumb_y, tr_r.size.x - 2.0, thumb_h)
	_boite(canvas, thumb_r, Color(0.84, 0.69, 0.30, 0.85) if tr_hov else Color(0.45, 0.39, 0.24, 0.85), ThemeFactory.COL_GOLD if tr_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.70), 3)


func _draw_win_character(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var en: bool = GameDB.lang_idx == 1
	var is_live_drag: bool = _live_drag_win_idx == 2

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: hero name & close button (drag anywhere empty to move)
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _char_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), p.name, HORIZONTAL_ALIGNMENT_LEFT, 264.0, 13, ThemeFactory.COL_GOLD)
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(2), Vector2(24.0, 24.0)), _char_hover_part == "close")

	# 3. Identity & Level Banner (y = 43..87)
	var tl: float = p.get_total_level()
	var prog_total: float = clampf(p.get_stat_progress("total"), 0.0, 1.0)
	_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(300.0, 44.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.38), 5)
	if p.emperor and p.fief_id >= 0 and p.fief_id < sim.fiefs.size():
		var ep: Dictionary = GameDB.fief_ages[clampi(sim.fiefs[p.fief_id].age, 0, GameDB.fief_ages.size() - 1)]
		if _tex_action != null:
			canvas.draw_texture_rect_region(_tex_action, Rect2(wp + Vector2(16.0, 46.0), Vector2(16.0, 16.0)), Rect2(240.0, 0.0, 24.0, 24.0))
		_texte_ombre(canvas, font, wp + Vector2(36.0, 58.0), str(ep.get("emperor_title_f" if p.female else "emperor_title_m", "")), HORIZONTAL_ALIGNMENT_LEFT, 170.0, 11, Color(1.0, 0.90, 0.50))
	elif p.id >= 0 and p.id < sim.houses.size() and sim.houses[p.id].built:
		var b_type: int = sim.houses[p.id].building_type
		var bd: Dictionary = GameDB.buildings[b_type] if b_type >= 0 and b_type < GameDB.buildings.size() else {}
		var job_txt: String = str(bd.get("job_f" if p.female else "job_m", ""))
		_texte_ombre(canvas, font, wp + Vector2(18.0, 58.0), "%s : %s" % [GameDB.tr_ui("EtiquetteMetier", "Métier"), job_txt], HORIZONTAL_ALIGNMENT_LEFT, 188.0, 11, Color(0.96, 0.84, 0.44))
	else:
		_texte_ombre(canvas, font, wp + Vector2(18.0, 58.0), GameDB.get_race_name(p.race_idx, p.female), HORIZONTAL_ALIGNMENT_LEFT, 188.0, 11, ThemeFactory.COL_TEXT)
	_texte_ombre(canvas, font, wp + Vector2(208.0, 58.0), "%s %d" % [GameDB.tr_ui("EtiquetteNiveau", "Niveau"), int(tl)], HORIZONTAL_ALIGNMENT_RIGHT, 94.0, 12, ThemeFactory.COL_GOLD)

	_texte_ombre(canvas, font, wp + Vector2(18.0, 79.0), GameDB.tr_ui("EtiquetteNivPlus", "Niv+"), HORIZONTAL_ALIGNMENT_LEFT, 38.0, 9, ThemeFactory.COL_TEXT_DIM)
	var tot_bar := Rect2(wp + Vector2(58.0, 72.5), Vector2(206.0, 7.0))
	_boite(canvas, tot_bar, Color(0.03, 0.04, 0.06, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.25), 3)
	if prog_total > 0.0:
		_boite(canvas, Rect2(tot_bar.position, Vector2(maxf(3.0, tot_bar.size.x * prog_total), tot_bar.size.y)), Color(0.92, 0.74, 0.28), Color.TRANSPARENT, 3)
	_texte_ombre(canvas, font, wp + Vector2(268.0, 79.0), "%d%%" % int(prog_total * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 9, Color(1.0, 0.94, 0.72))

	# 4. Core Attributes & Combat Stats Well (y = 92..268)
	_boite(canvas, Rect2(wp + Vector2(10.0, 92.0), Vector2(300.0, 176.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
	_texte_ombre(canvas, font, wp + Vector2(18.0, 107.0), "Attributes" if en else "Attributs", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 9, ThemeFactory.COL_GOLD_DIM)
	_texte_ombre(canvas, font, wp + Vector2(198.0, 107.0), GameDB.tr_ui("EtiquetteNivPlus", "Niv+"), HORIZONTAL_ALIGNMENT_RIGHT, 104.0, 9, ThemeFactory.COL_GOLD_DIM)
	canvas.draw_line(wp + Vector2(16.0, 112.0), wp + Vector2(304.0, 112.0), Color(ThemeFactory.COL_GOLD_DIM, 0.28), 1.0)
	canvas.draw_line(wp + Vector2(16.0, 213.5), wp + Vector2(304.0, 213.5), Color(ThemeFactory.COL_GOLD_DIM, 0.22), 1.0)

	var row_y: Array[float] = [116.0, 140.0, 164.0, 188.0, 217.0, 241.0]
	var labels: Array[String] = [
		GameDB.tr_ui("EtiquetteVie", "Vie"),
		GameDB.tr_ui("EtiquetteEnergie", "Énergie"),
		GameDB.tr_ui("EtiquetteMagie", "Magie"),
		GameDB.tr_ui("EtiquetteMoral", "Moral"),
		GameDB.tr_ui("EtiquetteAttaque", "Attaque"),
		GameDB.tr_ui("EtiquetteDefense", "Défense"),
	]
	var scores: Array[String] = [
		"%d / %d" % [int(ceil(p.hp)), p.bonus_max_hp],
		"%d / %d" % [int(ceil(p.energy)), p.bonus_max_energy],
		"%d / %d" % [int(ceil(p.magic)), p.bonus_max_magic],
		"%d / %d" % [int(ceil(p.morale)), p.bonus_max_morale],
		"%d / %d" % [int(p.attack), p.bonus_max_attack],
		"%d / %d" % [int(p.defense), p.bonus_max_defense],
	]
	var bonuses: Array[int] = [
		p.bonus_max_hp - p.max_hp,
		p.bonus_max_energy - p.max_energy,
		p.bonus_max_magic - p.max_magic,
		p.bonus_max_morale - p.max_morale,
		p.bonus_max_attack - p.max_attack,
		p.bonus_max_defense - p.max_defense,
	]
	var prog_vals: Array[float] = [
		p.get_stat_progress("hp"), p.get_stat_progress("energy"), p.get_stat_progress("magic"),
		p.get_stat_progress("morale"), p.get_stat_progress("attack"), p.get_stat_progress("defense"),
	]
	var accents: Array[Color] = [
		Color(0.86, 0.30, 0.28),  # Vie
		Color(0.92, 0.72, 0.22),  # Énergie
		Color(0.34, 0.62, 0.96),  # Magie
		Color(0.38, 0.80, 0.44),  # Moral
		Color(0.94, 0.52, 0.24),  # Attaque
		Color(0.54, 0.72, 0.90),  # Défense
	]
	for i in range(row_y.size()):
		var ry: float = row_y[i]
		var row_r := Rect2(wp + Vector2(13.0, ry), Vector2(294.0, 23.0))
		if _char_hover_row == i:
			_boite(canvas, row_r, Color(0.16, 0.18, 0.26, 0.60), Color.TRANSPARENT, 3)
		elif i % 2 == 1:
			_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)
		canvas.draw_rect(Rect2(wp + Vector2(16.0, ry + 5.0), Vector2(3.0, 13.0)), accents[i], true)
		_texte_ombre(canvas, font, wp + Vector2(24.0, ry + 15.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, 64.0, 10, ThemeFactory.COL_TEXT)
		_texte_ombre(canvas, font, wp + Vector2(88.0, ry + 15.0), scores[i], HORIZONTAL_ALIGNMENT_RIGHT, 68.0, 10, Color(1.0, 0.96, 0.86))
		if bonuses[i] != 0:
			var b_col: Color = Color(0.56, 0.92, 0.56) if bonuses[i] > 0 else Color(0.96, 0.42, 0.38)
			_texte_ombre(canvas, font, wp + Vector2(159.0, ry + 15.0), "%+d" % bonuses[i], HORIZONTAL_ALIGNMENT_LEFT, 35.0, 9, b_col)
		var prog: float = clampf(prog_vals[i], 0.0, 1.0)
		var s_bar := Rect2(wp + Vector2(198.0, ry + 7.5), Vector2(68.0, 8.0))
		_boite(canvas, s_bar, Color(0.03, 0.04, 0.06, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.18), 3)
		if prog > 0.0:
			_boite(canvas, Rect2(s_bar.position, Vector2(maxf(3.0, s_bar.size.x * prog), s_bar.size.y)), accents[i], Color.TRANSPARENT, 3)
		_texte_ombre(canvas, font, wp + Vector2(268.0, ry + 15.0), "%d%%" % int(prog * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 9, ThemeFactory.COL_TEXT_DIM)

	# 5. Secondary Stats Tiles (y = 273..313)
	var arm_diff: int = p.bonus_armor - p.armor
	var arm_txt: String = ("%d (%+d)" % [p.bonus_armor, arm_diff]) if arm_diff != 0 else str(p.bonus_armor)
	var arm_col: Color = Color(0.56, 0.92, 0.56) if arm_diff > 0 else (Color(0.96, 0.42, 0.38) if arm_diff < 0 else Color(1.0, 0.96, 0.86))
	var vit_col: Color = Color(0.56, 0.92, 0.56) if p.vitality >= 1.0 else (Color(0.96, 0.78, 0.32) if p.vitality >= 0.5 else Color(0.96, 0.42, 0.38))
	var spd_col: Color = Color(0.56, 0.92, 0.56) if p.bonus_speed > 0 else (Color(0.96, 0.42, 0.38) if p.bonus_speed < 0 else Color(1.0, 0.96, 0.86))
	var sec_tiles: Array = [
		[10.0, GameDB.tr_ui("EtiquetteArmure", "Armure"), arm_txt, arm_col],
		[112.0, GameDB.tr_ui("EtiquetteVitalite", "Vitalité"), "%d%%" % int(p.vitality * 100.0), vit_col],
		[214.0, GameDB.tr_ui("EtiquetteVitesse", "Vitesse"), "%.1f" % (p.max_step_len + p.bonus_speed), spd_col],
	]
	for st in sec_tiles:
		var tr := Rect2(wp + Vector2(float(st[0]), 273.0), Vector2(96.0, 40.0))
		_boite(canvas, tr, Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
		_texte_ombre(canvas, font, tr.position + Vector2(0.0, 14.0), str(st[1]), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 9, ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, tr.position + Vector2(0.0, 31.0), str(st[2]), HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 12, st[3])

	# 6. Interactive Resistances Card (y = 318..359)
	var res_hov: bool = _char_hover_part == "resistances"
	var res_r := Rect2(wp + CHAR_RES_RECT.position, CHAR_RES_RECT.size)
	_boite(canvas, res_r, Color(0.08, 0.09, 0.14, 0.88) if res_hov else Color(0.06, 0.07, 0.11, 0.78), ThemeFactory.COL_GOLD if res_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.38), 5)
	_texte_ombre(canvas, font, res_r.position + Vector2(8.0, 12.0), GameDB.tr_ui("EtiquetteResistances", "Résistances"), HORIZONTAL_ALIGNMENT_LEFT, 140.0, 9, ThemeFactory.COL_GOLD)
	_texte_ombre(canvas, font, res_r.position + Vector2(150.0, 12.0), "Hover for details" if en else "Survoler pour détails", HORIZONTAL_ALIGNMENT_RIGHT, 142.0, 8, ThemeFactory.COL_TEXT_DIM)

	var n_res: int = mini(8, mini(p.bonus_resistances.size(), GameDB.resistances.size()))
	for i in range(n_res):
		var rd: Dictionary = GameDB.resistances[i]
		var abbr: String = str(rd.get("abbr", ""))
		if abbr.is_empty():
			abbr = str(rd.get("name", "")).left(2).to_upper()
		var pct: int = int(round((1.0 - p.bonus_resistances[i]) * 100.0))
		var chip_r := Rect2(wp + Vector2(17.0 + float(i) * 36.0, 336.0), Vector2(34.0, 18.0))
		var chip_bg: Color = Color(0.09, 0.20, 0.12, 0.92) if pct > 0 else (Color(0.24, 0.09, 0.09, 0.92) if pct < 0 else Color(0.04, 0.05, 0.08, 0.88))
		var chip_bd: Color = Color(0.42, 0.82, 0.48, 0.78) if pct > 0 else (Color(0.90, 0.34, 0.30, 0.78) if pct < 0 else Color(0.26, 0.28, 0.36, 0.65))
		var chip_fg: Color = Color(0.76, 1.0, 0.76) if pct > 0 else (Color(1.0, 0.72, 0.68) if pct < 0 else ThemeFactory.COL_TEXT_DIM)
		_boite(canvas, chip_r, chip_bg, chip_bd, 3)
		_texte_ombre(canvas, font, chip_r.position + Vector2(0.0, 12.0), abbr.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, chip_r.size.x, 8, chip_fg)
		if pct != 0:
			var ind_col: Color = Color(0.45, 0.88, 0.50) if pct > 0 else Color(0.94, 0.36, 0.32)
			canvas.draw_rect(Rect2(chip_r.position.x + 3.0, chip_r.end.y - 2.5, chip_r.size.x - 6.0, 2.0), ind_col, true)


## TabComp of ClsInterface (Actualiser_Competences)
func _tab_comp() -> Array[Dictionary]:
	return ij.tab_comp if ij != null else ([] as Array[Dictionary])


func _draw_win_skills(canvas: CanvasItem, font: Font, wp: Vector2, _p: VendettaCharacter) -> void:
	var en: bool = GameDB.lang_idx == 1
	var rows: Array[Dictionary] = _tab_comp()
	scroll_skills = clampi(scroll_skills, 0, maxi(0, rows.size() - SKILLS_ROWS))
	var is_live_drag: bool = _live_drag_win_idx == 3

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, skill count & close button (drag anywhere empty to move)
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _skills_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), GameDB.tr_iface("TitreFenetreCompetences", "Compétences"), HORIZONTAL_ALIGNMENT_LEFT, 214.0, 13, ThemeFactory.COL_GOLD)
	_texte_ombre(canvas, font, wp + Vector2(228.0, 23.0), "%d" % rows.size(), HORIZONTAL_ALIGNMENT_RIGHT, 52.0, 10, ThemeFactory.COL_TEXT_DIM)
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(3), Vector2(24.0, 24.0)), _skills_hover_part == "close")

	# 3. Sort & Filter bar (y = 43..69)
	_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(300.0, 26.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	_texte_ombre(canvas, font, wp + Vector2(16.0, 60.0), "Sort:" if en else "Tri :", HORIZONTAL_ALIGNMENT_LEFT, 34.0, 10, ThemeFactory.COL_TEXT_DIM)
	var sort_lbls: Array[String] = ["---", "A-Z", "0-9"]
	for i in range(3):
		var br_rel: Rect2 = _skills_btn_rect(i)
		var br := Rect2(wp + br_rel.position, br_rel.size)
		var b_on: bool = skills_sort_mode == i
		var b_hov: bool = _skills_hover_part == "btn" and _skills_hover_col == i
		var b_bg: Color = (Color(0.26, 0.20, 0.10, 0.96) if b_on else Color(0.16, 0.18, 0.26, 0.95)) if b_hov else (Color(0.18, 0.14, 0.07, 0.94) if b_on else Color(0.08, 0.09, 0.14, 0.90))
		var b_bd: Color = ThemeFactory.COL_GOLD if (b_on or b_hov) else Color(0.28, 0.30, 0.40, 0.78)
		var b_fg: Color = Color(1.0, 0.94, 0.72) if (b_on or b_hov) else ThemeFactory.COL_TEXT_DIM
		_boite(canvas, br, b_bg, b_bd, 3)
		_texte_ombre(canvas, font, br.position + Vector2(0.0, 14.0), sort_lbls[i], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 9, b_fg)

	var all_rel: Rect2 = _skills_btn_rect(3)
	var all_r := Rect2(wp + all_rel.position, all_rel.size)
	var all_on: bool = skills_show_all
	var all_hov: bool = _skills_hover_part == "btn" and _skills_hover_col == 3
	var all_bg: Color = (Color(0.26, 0.20, 0.10, 0.96) if all_on else Color(0.16, 0.18, 0.26, 0.95)) if all_hov else (Color(0.18, 0.14, 0.07, 0.94) if all_on else Color(0.08, 0.09, 0.14, 0.90))
	var all_bd: Color = ThemeFactory.COL_GOLD if (all_on or all_hov) else Color(0.28, 0.30, 0.40, 0.78)
	var all_fg: Color = Color(1.0, 0.94, 0.72) if (all_on or all_hov) else ThemeFactory.COL_TEXT_DIM
	_boite(canvas, all_r, all_bg, all_bd, 3)
	var dot_col: Color = Color(0.96, 0.80, 0.32) if all_on else Color(0.55, 0.58, 0.66, 0.45)
	canvas.draw_circle(Vector2(all_r.position.x + 10.0, all_r.get_center().y), 2.8, dot_col)
	_texte_ombre(canvas, font, all_r.position + Vector2(18.0, 14.0), "View all" if en else "Toutes", HORIZONTAL_ALIGNMENT_CENTER, all_r.size.x - 22.0, 9, all_fg)

	# 4. Skills list well (y = 73..359)
	_boite(canvas, Rect2(wp + Vector2(10.0, 73.0), Vector2(300.0, 286.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
	_texte_ombre(canvas, font, wp + Vector2(18.0, 88.0), "Skill" if en else "Compétence", HORIZONTAL_ALIGNMENT_LEFT, 130.0, 9, ThemeFactory.COL_GOLD_DIM)
	_texte_ombre(canvas, font, wp + Vector2(152.0, 88.0), "Lvl" if en else "Niv.", HORIZONTAL_ALIGNMENT_RIGHT, 36.0, 9, ThemeFactory.COL_GOLD_DIM)
	_texte_ombre(canvas, font, wp + Vector2(194.0, 88.0), GameDB.tr_ui("EtiquetteNivPlus", "Niv+"), HORIZONTAL_ALIGNMENT_RIGHT, 94.0, 9, ThemeFactory.COL_GOLD_DIM)
	canvas.draw_line(wp + Vector2(14.0, 93.0), wp + Vector2(290.0, 93.0), Color(ThemeFactory.COL_GOLD_DIM, 0.28), 1.0)

	if rows.is_empty():
		_texte_ombre(canvas, font, wp + Vector2(18.0, 195.0), "No trained skills yet" if en else "Aucune compétence développée", HORIZONTAL_ALIGNMENT_CENTER, 268.0, 10, ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, wp + Vector2(18.0, 214.0), "Enable 'View all' to see all" if en else "Cliquez sur « Toutes » pour tout voir", HORIZONTAL_ALIGNMENT_CENTER, 268.0, 9, Color(0.62, 0.64, 0.72, 0.78))
		return

	for row in range(SKILLS_ROWS):
		var si: int = row + scroll_skills
		if si >= rows.size(): break
		var r: Dictionary = rows[si]
		var ry: float = SKILLS_LIST_Y + float(row) * SKILLS_ROW_H
		var is_act: bool = bool(r["active"])
		var is_bon: bool = bool(r["bonus"])
		var val: int = int(r["valeur"])
		var np_f: float = float(r["niv_plus"])

		var row_r := Rect2(wp + Vector2(13.0, ry), Vector2(278.0, 19.0))
		if is_act:
			_boite(canvas, row_r, Color(0.24, 0.18, 0.08, 0.65) if _skills_hover_row != row else Color(0.30, 0.22, 0.10, 0.78), Color(ThemeFactory.COL_GOLD, 0.55), 3)
			canvas.draw_rect(Rect2(wp + Vector2(15.0, ry + 3.5), Vector2(3.0, 12.0)), ThemeFactory.COL_GOLD, true)
		elif _skills_hover_row == row:
			_boite(canvas, row_r, Color(0.16, 0.18, 0.26, 0.60), Color.TRANSPARENT, 3)
		elif row % 2 == 1:
			_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 3)

		var clean_name: String = str(r["nom"]).trim_suffix(" :")
		var nm_col: Color = Color(1.0, 0.92, 0.56) if is_act else (ThemeFactory.COL_TEXT if (val > 0 or np_f > 0.0) else ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, wp + Vector2(21.0, ry + 13.0), clean_name, HORIZONTAL_ALIGNMENT_LEFT, 131.0, 10, nm_col)

		var val_col: Color = Color(0.56, 0.92, 0.56) if is_bon else (Color(1.0, 0.96, 0.86) if val > 0 else ThemeFactory.COL_TEXT_DIM)
		_texte_ombre(canvas, font, wp + Vector2(154.0, ry + 13.0), str(val), HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 10, val_col)

		var bar_r := Rect2(wp + Vector2(194.0, ry + 6.0), Vector2(60.0, 7.0))
		_boite(canvas, bar_r, Color(0.03, 0.04, 0.06, 0.92), Color(ThemeFactory.COL_GOLD_DIM, 0.18), 3)
		var prog: float = clampf(np_f, 0.0, 1.0)
		if prog > 0.0:
			var fill_col: Color = Color(0.98, 0.82, 0.30) if is_act else Color(0.80, 0.66, 0.30)
			_boite(canvas, Rect2(bar_r.position, Vector2(maxf(2.0, bar_r.size.x * prog), bar_r.size.y)), fill_col, Color.TRANSPARENT, 3)

		var np_pct: int = int(floor(np_f * 100.0))
		var pct_txt: String = ("-" if np_pct < 0 else "") + "%02d%%" % absi(np_pct)
		_texte_ombre(canvas, font, wp + Vector2(256.0, ry + 13.0), pct_txt, HORIZONTAL_ALIGNMENT_RIGHT, 32.0, 9, Color(1.0, 0.92, 0.56) if is_act else ThemeFactory.COL_TEXT_DIM)

	# 5. Modern rounded draggable scrollbar
	_draw_modern_scrollbar(canvas, wp, scroll_skills, rows.size(), SKILLS_ROWS, _dragging_scrollbar_win == 3, SKILLS_SCROLL_UP_RECT, SKILLS_SCROLL_TRACK_RECT, SKILLS_SCROLL_DOWN_RECT, _skills_hover_part)


func _boite(canvas: CanvasItem, r: Rect2, fond: Color, bord: Color, rayon: int, bord_w: int = 1) -> void:
	var cle := Vector4i(fond.to_rgba32(), bord.to_rgba32(), rayon, bord_w)
	var sb: StyleBoxFlat = _boites.get(cle)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = fond
		sb.set_corner_radius_all(rayon)
		sb.anti_aliasing = true
		if bord.a > 0.0 and bord_w > 0:
			sb.border_color = bord
			sb.set_border_width_all(bord_w)
		if _boites.size() > 256:
			_boites.clear()
		_boites[cle] = sb
	canvas.draw_style_box(sb, r)


func _texte_ombre(canvas: CanvasItem, font: Font, pos: Vector2, t: String, al: HorizontalAlignment, w: float, taille: int, col: Color) -> void:
	canvas.draw_string(font, pos + Vector2(1.0, 1.0), t, al, w, taille, Color(0.0, 0.0, 0.0, 0.78))
	canvas.draw_string(font, pos, t, al, w, taille, col)


func _draw_inv_item_icon(canvas: CanvasItem, tex: Texture2D, box: Rect2, mod: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	var k: float = minf(box.size.x / maxf(1.0, ts.x), box.size.y / maxf(1.0, ts.y))
	var sz: Vector2 = ts * k
	canvas.draw_texture_rect(tex, Rect2(box.position + (box.size - sz) * 0.5, sz), false, mod)


func _draw_modern_close_btn(canvas: CanvasItem, r: Rect2, hovered: bool) -> void:
	var bg: Color = Color(0.24, 0.14, 0.14, 0.96) if hovered else Color(0.11, 0.12, 0.18, 0.92)
	var border: Color = Color(0.95, 0.45, 0.38, 0.95) if hovered else Color(ThemeFactory.COL_GOLD_DIM, 0.65)
	_boite(canvas, r, bg, border, 4)
	var c: Vector2 = r.get_center()
	var fg: Color = Color(1.0, 0.85, 0.82) if hovered else ThemeFactory.COL_TEXT
	canvas.draw_line(c + Vector2(-4.5, -4.5), c + Vector2(4.5, 4.5), fg, 1.6, true)
	canvas.draw_line(c + Vector2(4.5, -4.5), c + Vector2(-4.5, 4.5), fg, 1.6, true)


func _draw_modern_eat_btn(canvas: CanvasItem, r: Rect2, hovered: bool, enabled: bool) -> void:
	var bg: Color
	var border: Color
	var fg: Color
	if hovered and enabled:
		bg = Color(0.17, 0.27, 0.15, 0.96)
		border = Color(0.66, 0.90, 0.48, 0.96)
		fg = Color(0.88, 1.0, 0.74)
	elif hovered:
		bg = Color(0.14, 0.16, 0.21, 0.94)
		border = Color(0.42, 0.46, 0.52, 0.85)
		fg = Color(0.56, 0.60, 0.66)
	elif enabled:
		bg = Color(0.09, 0.13, 0.11, 0.92)
		border = Color(0.40, 0.56, 0.34, 0.82)
		fg = Color(0.76, 0.90, 0.62)
	else:
		bg = Color(0.08, 0.09, 0.13, 0.88)
		border = Color(0.26, 0.28, 0.36, 0.72)
		fg = Color(0.42, 0.44, 0.50)
	_boite(canvas, r, bg, border, 3)
	var c: Vector2 = r.get_center()
	# Fork (left)
	var fx: float = c.x - 2.8
	canvas.draw_line(Vector2(fx - 1.8, c.y - 5.0), Vector2(fx - 1.8, c.y - 1.2), fg, 1.0, true)
	canvas.draw_line(Vector2(fx, c.y - 5.0), Vector2(fx, c.y - 1.2), fg, 1.0, true)
	canvas.draw_line(Vector2(fx + 1.8, c.y - 5.0), Vector2(fx + 1.8, c.y - 1.2), fg, 1.0, true)
	canvas.draw_line(Vector2(fx - 1.8, c.y - 1.2), Vector2(fx + 1.8, c.y - 1.2), fg, 1.2, true)
	canvas.draw_line(Vector2(fx, c.y - 1.2), Vector2(fx, c.y + 5.2), fg, 1.5, true)
	# Knife (right)
	var kx: float = c.x + 2.8
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(kx - 0.5, c.y - 5.2),
		Vector2(kx + 1.4, c.y - 3.6),
		Vector2(kx + 1.4, c.y + 0.6),
		Vector2(kx - 0.5, c.y + 0.6),
	]), fg)
	canvas.draw_line(Vector2(kx, c.y + 0.4), Vector2(kx, c.y + 5.2), fg, 1.5, true)


func _draw_inv_silhouette(canvas: CanvasItem, wp: Vector2, female: bool) -> void:
	var fill := Color(0.84, 0.69, 0.30, 0.08)
	var line := Color(0.84, 0.69, 0.30, 0.17)
	var cx: float = wp.x + 160.0
	# Subtle guide connectors behind Arms/Torso/Back and Head/Torso/Boots
	canvas.draw_line(Vector2(wp.x + 118.0, wp.y + 116.0), Vector2(wp.x + 144.0, wp.y + 116.0), line, 1.0, true)
	canvas.draw_line(Vector2(wp.x + 176.0, wp.y + 116.0), Vector2(wp.x + 202.0, wp.y + 116.0), line, 1.0, true)
	canvas.draw_line(Vector2(cx, wp.y + 84.0), Vector2(cx, wp.y + 148.0), line, 1.0, true)
	# Head
	canvas.draw_circle(Vector2(cx, wp.y + 68.0), 12.5, fill)
	canvas.draw_arc(Vector2(cx, wp.y + 68.0), 12.5, 0.0, TAU, 24, line, 1.0, true)
	# Torso / tunic
	var sh_w: float = 20.0 if female else 24.0
	var waist_w: float = 12.0 if female else 16.0
	var hem_w: float = 22.0 if female else 17.0
	var body := PackedVector2Array([
		Vector2(cx - sh_w, wp.y + 92.0),
		Vector2(cx + sh_w, wp.y + 92.0),
		Vector2(cx + waist_w, wp.y + 126.0),
		Vector2(cx + hem_w, wp.y + 150.0),
		Vector2(cx - hem_w, wp.y + 150.0),
		Vector2(cx - waist_w, wp.y + 126.0),
	])
	canvas.draw_polygon(body, PackedColorArray([fill, fill, fill, fill, fill, fill]))
	var body_closed := body.duplicate()
	body_closed.append(body[0])
	canvas.draw_polyline(body_closed, line, 1.0, true)
	# Legs
	var leg_l := PackedVector2Array([
		Vector2(cx - 13.0, wp.y + 150.0),
		Vector2(cx - 3.0, wp.y + 150.0),
		Vector2(cx - 4.0, wp.y + 181.0),
		Vector2(cx - 12.0, wp.y + 181.0),
	])
	var leg_r := PackedVector2Array([
		Vector2(cx + 3.0, wp.y + 150.0),
		Vector2(cx + 13.0, wp.y + 150.0),
		Vector2(cx + 12.0, wp.y + 181.0),
		Vector2(cx + 4.0, wp.y + 181.0),
	])
	canvas.draw_polygon(leg_l, PackedColorArray([fill, fill, fill, fill]))
	canvas.draw_polygon(leg_r, PackedColorArray([fill, fill, fill, fill]))


func _draw_equip_slot_hint(canvas: CanvasItem, sp: Vector2, es: int) -> void:
	var c: Vector2 = sp + Vector2(16.0, 16.0)
	var col := Color(0.76, 0.72, 0.62, 0.30)
	match es:
		0, 1:  # Hand / weapon
			canvas.draw_line(c + Vector2(-6.0, 6.0), c + Vector2(5.0, -5.0), col, 2.0, true)
			canvas.draw_line(c + Vector2(-4.0, 0.0), c + Vector2(1.0, 5.0), col, 1.5, true)
			canvas.draw_circle(c + Vector2(-6.5, 6.5), 1.6, col)
		2:  # Armor
			var pts := PackedVector2Array([
				c + Vector2(-7.0, -6.0), c + Vector2(-3.0, -8.0), c + Vector2(3.0, -8.0),
				c + Vector2(7.0, -6.0), c + Vector2(5.0, 7.0), c + Vector2(-5.0, 7.0),
				c + Vector2(-7.0, -6.0),
			])
			canvas.draw_polyline(pts, col, 1.3, true)
		3:  # Head / helm
			canvas.draw_arc(c + Vector2(0.0, 1.0), 6.5, PI, TAU, 16, col, 1.4, true)
			canvas.draw_line(c + Vector2(-6.5, 1.0), c + Vector2(-6.5, 6.0), col, 1.3, true)
			canvas.draw_line(c + Vector2(6.5, 1.0), c + Vector2(6.5, 6.0), col, 1.3, true)
			canvas.draw_line(c + Vector2(0.0, -5.5), c + Vector2(0.0, 6.0), col, 1.2, true)
		4:  # Boots
			var b := PackedVector2Array([
				c + Vector2(-5.0, -6.0), c + Vector2(0.0, -6.0), c + Vector2(0.0, 2.0),
				c + Vector2(6.0, 4.0), c + Vector2(6.0, 7.0), c + Vector2(-5.0, 7.0),
				c + Vector2(-5.0, -6.0),
			])
			canvas.draw_polyline(b, col, 1.3, true)
		5:  # Back / pack
			canvas.draw_rect(Rect2(c + Vector2(-5.5, -5.0), Vector2(11.0, 12.0)), col, false, 1.3)
			canvas.draw_arc(c + Vector2(0.0, -5.0), 3.0, PI, TAU, 12, col, 1.2, true)
			canvas.draw_line(c + Vector2(-5.5, -1.0), c + Vector2(5.5, -1.0), col, 1.1, true)
		6, 7:  # Ring
			canvas.draw_arc(c + Vector2(0.0, 1.0), 5.0, 0.0, TAU, 18, col, 1.5, true)
			canvas.draw_circle(c + Vector2(0.0, -4.5), 1.8, col)
		8:  # Arms / gauntlet
			var g := PackedVector2Array([
				c + Vector2(-5.0, 6.0), c + Vector2(-5.0, -3.0), c + Vector2(-2.0, -6.0),
				c + Vector2(4.0, -6.0), c + Vector2(5.0, -1.0), c + Vector2(3.0, 6.0),
				c + Vector2(-5.0, 6.0),
			])
			canvas.draw_polyline(g, col, 1.3, true)
		9:  # Orb / amulet
			canvas.draw_arc(c + Vector2(0.0, -2.5), 5.0, PI * 0.9, TAU + PI * 0.1, 14, col, 1.2, true)
			canvas.draw_circle(c + Vector2(0.0, 3.5), 4.0, Color(col.r, col.g, col.b, 0.18))
			canvas.draw_arc(c + Vector2(0.0, 3.5), 4.0, 0.0, TAU, 16, col, 1.3, true)
		10:  # Mount
			var hpts := PackedVector2Array([
				c + Vector2(-6.0, 6.0), c + Vector2(-5.0, -2.0), c + Vector2(-2.0, -7.0),
				c + Vector2(0.0, -4.5), c + Vector2(6.0, 1.0), c + Vector2(4.5, 4.0),
				c + Vector2(1.0, 2.5), c + Vector2(1.0, 6.0),
			])
			canvas.draw_polyline(hpts, col, 1.3, true)


func _draw_win_inventory(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var use_house: bool = house_storage_mode and p.in_own_house and p.alive

	# 1. Outer dark-slate & gold frame with soft drop shadow
	var is_live_drag: bool = _live_drag_win_idx == 4
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, gold pill & close button (drag anywhere empty to move)
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _inv_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), GameDB.tr_iface("TitreFenetreInventaire", "Inventaire"), HORIZONTAL_ALIGNMENT_LEFT, 100.0, 13, ThemeFactory.COL_GOLD)

	var gold_rect := Rect2(wp + INV_GOLD_RECT.position, INV_GOLD_RECT.size)
	var gold_hov: bool = _inv_hover_part == "gold"
	_boite(canvas, gold_rect, Color(0.04, 0.05, 0.08, 0.92), ThemeFactory.COL_GOLD if gold_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.6), 4)
	if _tex_gold != null:
		_draw_inv_item_icon(canvas, _tex_gold, Rect2(gold_rect.position + Vector2(6.0, 5.0), Vector2(14.0, 14.0)))
	_texte_ombre(canvas, font, gold_rect.position + Vector2(24.0, 16.0), "%s : %d" % [GameDB.tr_ui("EtiquetteArgent", "Argent"), int(floor(p.gold))], HORIZONTAL_ALIGNMENT_LEFT, 128.0, 11, Color(1.0, 0.94, 0.72) if gold_hov else Color(0.96, 0.86, 0.56))

	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(4), Vector2(24.0, 24.0)), _inv_hover_part == "close")

	# 3. Equipment stage with subtle silhouette
	_boite(canvas, Rect2(wp + Vector2(14.0, 44.0), Vector2(292.0, 146.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
	_draw_inv_silhouette(canvas, wp, p.female)

	# Determine item being hovered/carried for orange equip slot highlight
	var highlight_oi: int = p.selected_obj_idx
	if highlight_oi < 0 and hovered_inv_slot >= 0 and hovered_inv_slot < p.inventory.size():
		highlight_oi = int(p.inventory[hovered_inv_slot]["obj_idx"])

	var two_hand_ghost: bool = p.equipped[0] >= 0 and int(GameDB.objects[p.equipped[0]].get("category", 0)) == 1
	# 11 Equipment slots
	for es in range(EQUIP_SLOTS_POS.size()):
		var sp: Vector2 = wp + EQUIP_SLOTS_POS[es]
		var oi: int = p.equipped[es]
		var is_valid: bool = highlight_oi >= 0 and p.is_valid_slot_for_object(highlight_oi, es)
		var is_hov: bool = hovered_eq_slot == es
		var cell_bg: Color = Color(0.04, 0.05, 0.08, 0.92)
		var cell_border: Color = Color(0.28, 0.30, 0.38, 0.75)
		if is_valid:
			cell_bg = Color(0.22, 0.13, 0.06, 0.94)
			cell_border = COL_ORANGE
		elif is_hov:
			cell_bg = Color(0.14, 0.12, 0.09, 0.95)
			cell_border = ThemeFactory.COL_GOLD
		elif oi >= 0:
			cell_border = Color(ThemeFactory.COL_GOLD_DIM, 0.85)
			if Epiques.est(oi):
				cell_bg = Color(0.17, 0.07, 0.25, 0.95)
				cell_border = Epiques.COULEUR
		_boite(canvas, Rect2(sp - Vector2(1.0, 1.0), Vector2(34.0, 34.0)), cell_bg, cell_border, 4, 2 if is_valid else 1)
		if oi >= 0:
			var itex: Texture2D = composer.get_item_icon(oi)
			_draw_inv_item_icon(canvas, itex, Rect2(sp, Vector2(32.0, 32.0)))
			if es == 0 and two_hand_ghost:
				_draw_inv_item_icon(canvas, itex, Rect2(wp + EQUIP_SLOTS_POS[1], Vector2(32.0, 32.0)), Color(1.0, 1.0, 1.0, 0.45))
			var hk: int = int(p.obj_hotkeys.get(oi, 0))
			if hk > 0:
				var h_lbl: String = "(%d)" % hk if hk <= 9 else "(+)"
				_texte_ombre(canvas, font, sp + Vector2(2.0, 10.0), h_lbl, HORIZONTAL_ALIGNMENT_LEFT, 28.0, 9, Color(1.0, 0.96, 0.82))
		elif not (es == 1 and two_hand_ghost):
			_draw_equip_slot_hint(canvas, sp, es)

	# 4. Grid section header & house storage toggle
	var h: VendettaBuilding = sim.get_house(p.id) if use_house else null
	var used_slots: int = 0
	for si in range(32):
		if use_house and h != null:
			if si < h.house_inventory.size() and h.house_inventory[si] >= 0:
				used_slots += 1
		elif si < p.inventory.size() and int(p.inventory[si]["obj_idx"]) >= 0:
			used_slots += 1

	var en: bool = GameDB.lang_idx == 1
	if _tex_action != null:
		var src_y: float = 2.0 if use_house else 26.0
		canvas.draw_texture_rect_region(_tex_action, Rect2(wp + Vector2(16.0, 198.0), Vector2(14.0, 14.0)), Rect2(170.0, src_y, 20.0, 20.0))
	var sec_label: String = ("House storage" if en else "Stock maison") if use_house else ("Bag" if en else "Sac")
	var sec_col: Color = Color(0.96, 0.80, 0.42) if use_house else ThemeFactory.COL_TEXT
	_texte_ombre(canvas, font, wp + Vector2(34.0, 209.0), sec_label, HORIZONTAL_ALIGNMENT_LEFT, 120.0, 11, sec_col)
	var lw: float = font.get_string_size(sec_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_texte_ombre(canvas, font, wp + Vector2(34.0 + lw + 7.0, 209.0), "%d/32" % used_slots, HORIZONTAL_ALIGNMENT_LEFT, 48.0, 10, ThemeFactory.COL_TEXT_DIM)

	if p.in_own_house and p.alive:
		var tog_r := Rect2(wp + HOUSE_INV_TOGGLE_RECT.position, HOUSE_INV_TOGGLE_RECT.size)
		var tog_lit: bool = _inv_hover_part == "toggle" or p.selected_obj_idx >= 0
		var tog_bg: Color = Color(0.24, 0.20, 0.12, 0.96) if tog_lit else Color(0.12, 0.13, 0.20, 0.94)
		var tog_border: Color = ThemeFactory.COL_GOLD if tog_lit else Color(ThemeFactory.COL_GOLD_DIM, 0.8)
		_boite(canvas, tog_r, tog_bg, tog_border, 4)
		if _tex_action != null:
			var t_src_y: float = 26.0 if use_house else 2.0
			canvas.draw_texture_rect_region(_tex_action, Rect2(tog_r.position + Vector2(5.0, 2.0), Vector2(14.0, 14.0)), Rect2(170.0, t_src_y, 20.0, 20.0))
		var t_lbl: String = ("Bag" if en else "Sac") if use_house else ("House" if en else "Maison")
		_texte_ombre(canvas, font, tog_r.position + Vector2(23.0, 13.0), t_lbl, HORIZONTAL_ALIGNMENT_LEFT, 68.0, 10, Color(1.0, 0.94, 0.72) if tog_lit else ThemeFactory.COL_TEXT)

	# 5. 32-Slot Grid container & recessed cells
	var grid_well_bg: Color = Color(0.16, 0.12, 0.07, 0.82) if use_house else Color(0.06, 0.07, 0.11, 0.72)
	var grid_well_border: Color = Color(0.84, 0.66, 0.28, 0.65) if use_house else Color(ThemeFactory.COL_GOLD_DIM, 0.35)
	_boite(canvas, Rect2(wp + Vector2(14.0, 214.0), Vector2(292.0, 149.0)), grid_well_bg, grid_well_border, 5)

	var cell_idle_bg: Color = Color(0.10, 0.08, 0.05, 0.92) if use_house else Color(0.04, 0.05, 0.08, 0.92)
	var cell_idle_border: Color = Color(0.46, 0.36, 0.20, 0.75) if use_house else Color(0.24, 0.26, 0.34, 0.75)
	for si in range(32):
		var sp: Vector2 = wp + _inv_grid_slot_pos(si)
		var is_hov: bool = (hovered_house_slot == si) if use_house else (hovered_inv_slot == si)
		var oi: int = -1
		var cnt: int = 0
		if use_house and h != null:
			if si < h.house_inventory.size():
				oi = h.house_inventory[si]
				cnt = 1 if oi >= 0 else 0
		elif si < p.inventory.size():
			oi = int(p.inventory[si]["obj_idx"])
			cnt = int(p.inventory[si]["count"])
		var c_bg: Color = (Color(0.22, 0.17, 0.10, 0.96) if use_house else Color(0.12, 0.13, 0.18, 0.96)) if is_hov else cell_idle_bg
		var c_border: Color = ThemeFactory.COL_GOLD if is_hov else (Color(ThemeFactory.COL_GOLD_DIM, 0.8) if oi >= 0 else cell_idle_border)
		if Epiques.est(oi) and not is_hov:
			c_bg = Color(0.17, 0.07, 0.25, 0.96)
			c_border = Epiques.COULEUR
		_boite(canvas, Rect2(sp, Vector2(INV_CELL, INV_CELL)), c_bg, c_border, 3)
		if oi >= 0:
			var itex: Texture2D = composer.get_item_icon(oi)
			_draw_inv_item_icon(canvas, itex, Rect2(sp + Vector2(1.0, 1.0), Vector2(30.0, 30.0)))
			if not use_house:
				var hk: int = int(p.obj_hotkeys.get(oi, 0))
				if hk > 0:
					var h_lbl: String = "(%d)" % hk if hk <= 9 else "(+)"
					_texte_ombre(canvas, font, sp + Vector2(2.0, 10.0), h_lbl, HORIZONTAL_ALIGNMENT_LEFT, 28.0, 9, Color(1.0, 0.96, 0.82))
				var cd: int = p.cooldown_remaining(oi)
				if cd > 0:
					canvas.draw_rect(Rect2(sp + Vector2(1.0, 1.0), Vector2(30.0, 30.0)), Color(0.0, 0.0, 0.0, 0.58), true)
					_texte_ombre(canvas, font, sp + Vector2(0.0, 20.0), "%ds" % cd, HORIZONTAL_ALIGNMENT_CENTER, 32.0, 10, Color(1.0, 0.92, 0.30))
			if cnt > 1:
				_texte_ombre(canvas, font, sp + Vector2(1.0, 29.0), "x%d" % cnt, HORIZONTAL_ALIGNMENT_RIGHT, 29.0, 9, Color.WHITE)


static func _map_resource_color(res_type: int) -> Color:
	match res_type:
		0: return Color(0.45, 0.88, 0.42)  # Herbs
		1: return Color(0.92, 0.36, 0.32)  # Apples
		2: return Color(0.56, 0.38, 0.20)  # Wood
		12: return Color(0.76, 0.76, 0.80) # Stone
		14: return Color(0.56, 0.62, 0.74) # Iron
		17: return Color(0.42, 0.86, 0.96) # Crystal
		23: return Color(0.98, 0.84, 0.28) # Gold
		25: return Color(0.95, 0.72, 0.18) # Sulfur
		Peche.POISSON: return Color(1.0, 0.62, 0.50)  # Fish: salmon, a blue dot was lost on the water
		_: return Color(0.78, 0.86, 0.64)


func _draw_map_header_btn(canvas: CanvasItem, r: Rect2, idx: int, hovered: bool, active: bool) -> void:
	var bg: Color = Color(0.24, 0.20, 0.12, 0.96) if (hovered or active) else Color(0.11, 0.12, 0.18, 0.92)
	var border: Color = ThemeFactory.COL_GOLD if (hovered or active) else Color(ThemeFactory.COL_GOLD_DIM, 0.65)
	_boite(canvas, r, bg, border, 4)
	var c: Vector2 = r.get_center()
	var fg: Color = Color(1.0, 0.94, 0.72) if (hovered or active) else ThemeFactory.COL_TEXT
	match idx:
		0:  # Crosshair: center & follow hero
			canvas.draw_arc(c, 5.0, 0.0, TAU, 20, fg, 1.3, true)
			canvas.draw_line(c + Vector2(-7.5, 0.0), c + Vector2(-3.0, 0.0), fg, 1.3, true)
			canvas.draw_line(c + Vector2(3.0, 0.0), c + Vector2(7.5, 0.0), fg, 1.3, true)
			canvas.draw_line(c + Vector2(0.0, -7.5), c + Vector2(0.0, -3.0), fg, 1.3, true)
			canvas.draw_line(c + Vector2(0.0, 3.0), c + Vector2(0.0, 7.5), fg, 1.3, true)
			canvas.draw_circle(c, 1.4, fg)
		1:  # Home: house / castle silhouette
			var roof := PackedVector2Array([c + Vector2(-6.5, -0.5), c + Vector2(0.0, -6.5), c + Vector2(6.5, -0.5)])
			canvas.draw_polyline(roof, fg, 1.4, true)
			canvas.draw_rect(Rect2(c + Vector2(-4.5, -0.5), Vector2(9.0, 6.5)), fg, false, 1.3)
			canvas.draw_rect(Rect2(c + Vector2(-1.5, 2.5), Vector2(3.0, 3.5)), fg, true)
		_:  # Expand / compact arrows
			if map_expanded:
				canvas.draw_line(c + Vector2(-6.5, -6.5), c + Vector2(-2.0, -2.0), fg, 1.3, true)
				canvas.draw_polyline(PackedVector2Array([c + Vector2(-5.5, -2.0), c + Vector2(-2.0, -2.0), c + Vector2(-2.0, -5.5)]), fg, 1.3, true)
				canvas.draw_line(c + Vector2(6.5, 6.5), c + Vector2(2.0, 2.0), fg, 1.3, true)
				canvas.draw_polyline(PackedVector2Array([c + Vector2(5.5, 2.0), c + Vector2(2.0, 2.0), c + Vector2(2.0, 5.5)]), fg, 1.3, true)
			else:
				canvas.draw_line(c + Vector2(-2.0, -2.0), c + Vector2(-6.5, -6.5), fg, 1.3, true)
				canvas.draw_polyline(PackedVector2Array([c + Vector2(-6.5, -3.0), c + Vector2(-6.5, -6.5), c + Vector2(-3.0, -6.5)]), fg, 1.3, true)
				canvas.draw_line(c + Vector2(2.0, 2.0), c + Vector2(6.5, 6.5), fg, 1.3, true)
				canvas.draw_polyline(PackedVector2Array([c + Vector2(6.5, 3.0), c + Vector2(6.5, 6.5), c + Vector2(3.0, 6.5)]), fg, 1.3, true)


## A small fish (its body and tail) for a school, readable on the water
static func _dessiner_poisson_carte(canvas: CanvasItem, pos: Vector2, taille: float, col: Color) -> void:
	for passe in [[taille * 1.0 + 0.45, Color(0.03, 0.05, 0.12, 0.95)], [taille, col]]:
		var e: float = passe[0]
		canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-4.0, 0.0) * e, pos + Vector2(-1.5, -2.0) * e,
			pos + Vector2(1.0, -1.6) * e, pos + Vector2(2.4, 0.0) * e, pos + Vector2(1.0, 1.6) * e, pos + Vector2(-1.5, 2.0) * e]), passe[1])
		canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(1.6, 0.0) * e, pos + Vector2(4.4, -2.2) * e, pos + Vector2(4.4, 2.2) * e]), passe[1])


func _draw_win_map(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var ws: Vector2 = win_size(6)
	var en: bool = GameDB.lang_idx == 1
	var is_live_drag: bool = _live_drag_win_idx == 6
	var t_s: float = float(Time.get_ticks_msec()) / 1000.0

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), ws), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, ws), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, 3 tactical buttons & close button
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _map_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(ws.x - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(ws.x - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), GameDB.tr_iface("TitreFenetreCarte", "Carte"), HORIZONTAL_ALIGNMENT_LEFT, ws.x - 134.0, 13, ThemeFactory.COL_GOLD)

	var follow_on: bool = renderer != null and renderer.follow_player
	for i in range(3):
		var hb_rel: Rect2 = _map_header_btn_rect(i, ws.x)
		var hb := Rect2(wp + hb_rel.position, hb_rel.size)
		var hb_active: bool = (i == 0 and follow_on) or (i == 2 and map_expanded)
		_draw_map_header_btn(canvas, hb, i, _map_hover_part == "hdr_btn" and _map_hover_col == i, hb_active)
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(6, ws.x), Vector2(24.0, 24.0)), _map_hover_part == "close")

	# 3. Optional resource type sub-filter strip
	var brume: Brouillard = Brouillard.du_joueur(sim)
	var res_counts: Dictionary = {}
	if map_show_resources:
		for rn in sim.resources:
			if rn.qty > 0.0 and (brume == null or brume.connait(rn.x + 16.0, rn.y + 16.0)):
				res_counts[rn.resource_type] = int(res_counts.get(rn.resource_type, 0)) + 1
		_boite(canvas, Rect2(wp + Vector2(10.0, 43.0), Vector2(ws.x - 20.0, 26.0)), Color(0.05, 0.06, 0.09, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.38), 4)
		var rtypes: Array[int] = _map_terrain_res_types()
		var all_r_rel: Rect2 = _map_res_sub_rect(0)
		var all_r := Rect2(wp + all_r_rel.position, all_r_rel.size)
		var all_on: bool = map_res_filter < 0
		var all_hov: bool = _map_hover_part == "res_sub" and _map_hover_col == 0
		var all_bg: Color = (Color(0.24, 0.19, 0.10, 0.96) if all_on else Color(0.14, 0.16, 0.22, 0.95)) if all_hov else (Color(0.16, 0.13, 0.07, 0.92) if all_on else Color(0.08, 0.09, 0.14, 0.90))
		var all_border: Color = ThemeFactory.COL_GOLD if (all_hov or all_on) else Color(0.28, 0.30, 0.40, 0.80)
		var all_fg: Color = Color(1.0, 0.94, 0.72) if (all_on or all_hov) else ThemeFactory.COL_TEXT_DIM
		_boite(canvas, all_r, all_bg, all_border, 3)
		_texte_ombre(canvas, font, all_r.position + Vector2(0.0, 13.5), "All" if en else "Tous", HORIZONTAL_ALIGNMENT_CENTER, all_r.size.x, 9, all_fg)
		for ti in range(rtypes.size()):
			var slot: int = ti + 1
			var rt: int = rtypes[ti]
			var cr_rel: Rect2 = _map_res_sub_rect(slot)
			var cr := Rect2(wp + cr_rel.position, cr_rel.size)
			var c_on: bool = map_res_filter == rt
			var c_hov: bool = _map_hover_part == "res_sub" and _map_hover_col == slot
			var c_cnt: int = int(res_counts.get(rt, 0))
			var c_bg: Color = (Color(0.24, 0.19, 0.10, 0.96) if c_on else Color(0.14, 0.16, 0.22, 0.95)) if c_hov else (Color(0.16, 0.13, 0.07, 0.92) if c_on else Color(0.08, 0.09, 0.14, 0.90))
			var c_border: Color = ThemeFactory.COL_GOLD if (c_hov or c_on) else Color(0.28, 0.30, 0.40, 0.80)
			_boite(canvas, cr, c_bg, c_border, 3)
			if composer != null:
				var rtex: Texture2D = composer.get_resource_icon(rt)
				if rtex != null:
					var icon_alpha: float = 1.0 if (c_cnt > 0 or c_on or c_hov) else 0.38
					canvas.draw_texture_rect(rtex, Rect2(cr.position + Vector2(3.5, 1.5), Vector2(15.0, 15.0)), false, Color(1.0, 1.0, 1.0, icon_alpha))
			var bar_col: Color = _map_resource_color(rt)
			if c_cnt == 0 and not c_on:
				bar_col = Color(bar_col.r, bar_col.g, bar_col.b, 0.38)
			canvas.draw_rect(Rect2(cr.position.x + 2.0, cr.end.y - 3.0, cr.size.x - 4.0, 2.0), bar_col, true)

	# 4. Recessed map canvas well
	var well_y: float = 73.0 if map_show_resources else 43.0
	var well_h: float = ws.y - (107.0 if map_show_resources else 77.0)
	_boite(canvas, Rect2(wp + Vector2(10.0, well_y), Vector2(ws.x - 20.0, well_h)), Color(0.05, 0.06, 0.09, 0.90), Color(ThemeFactory.COL_GOLD_DIM, 0.40), 5)
	var mr: Rect2 = _map_fit_rect()
	var abs_mr := Rect2(wp + mr.position, mr.size)
	var vn: Rect2 = _map_view_norm_rect()
	if _map_terrain_tex != null:
		var ts := Vector2(_map_terrain_tex.get_width(), _map_terrain_tex.get_height())
		canvas.draw_texture_rect_region(_map_terrain_tex, abs_mr, Rect2(vn.position * ts, vn.size * ts))
	else:
		canvas.draw_rect(abs_mr, Color(0.22, 0.36, 0.22), true)
	var voile: Texture2D = renderer.texture_brouillard() if renderer != null and brume != null else null
	if voile != null:
		# its cells may go a little past the edge of the world
		var tv := Vector2(sim.world.pixel_w, sim.world.pixel_h) / Brouillard.COTE
		canvas.draw_texture_rect_region(voile, abs_mr, Rect2(vn.position * tv, vn.size * tv))
	canvas.draw_rect(abs_mr.grow(1.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), false, 1.0)

	# _map_world_to_rect written out: a call for each thing of the map was half of the drawing
	var pw: float = float(maxi(1, sim.world.pixel_w))
	var ph: float = float(maxi(1, sim.world.pixel_h))
	var ox: float = vn.position.x
	var oy: float = vn.position.y
	var ech_x: float = vn.size.x
	var ech_y: float = vn.size.y
	var large_x: float = abs_mr.size.x
	var large_y: float = abs_mr.size.y
	# Layer 1: Resources (toggleable + sub-filter)
	if map_show_resources:
		for rn in sim.resources:
			if rn.qty <= 0.0 or (brume != null and not brume.connait(rn.x + 16.0, rn.y + 16.0)): continue
			if map_res_filter >= 0 and rn.resource_type != map_res_filter: continue
			var rpos: Vector2 = abs_mr.position + Vector2((rn.x / pw - ox) / ech_x * large_x, (rn.y / ph - oy) / ech_y * large_y)
			if not abs_mr.has_point(rpos): continue
			var rcol: Color = _map_resource_color(rn.resource_type)
			if rn.appearance == Peche.BANC:
				_dessiner_poisson_carte(canvas, rpos, 1.4 if map_res_filter >= 0 else 1.0, rcol)
			elif map_res_filter >= 0:
				canvas.draw_rect(Rect2(rpos - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.04, 0.04, 0.06, 0.90), true)
				canvas.draw_rect(Rect2(rpos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), rcol, true)
			else:
				canvas.draw_rect(Rect2(rpos - Vector2(1.25, 1.25), Vector2(2.5, 2.5)), rcol, true)

	# Layer 2: Buildings / houses
	for h in sim.houses:
		if not h.is_visible() or (brume != null and not brume.montre_batiment(sim, h)): continue
		var hpos: Vector2 = abs_mr.position + Vector2(((h.x + h.width * 0.5) / pw - ox) / ech_x * large_x, ((h.y + h.height * 0.5) / ph - oy) / ech_y * large_y)
		if not abs_mr.has_point(hpos): continue
		if h.owner_id == p.id:
			canvas.draw_rect(Rect2(hpos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.96, 0.82, 0.30), true)
			canvas.draw_rect(Rect2(hpos - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color(0.18, 0.80, 0.32), true)
		elif h.is_market:
			canvas.draw_rect(Rect2(hpos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.08, 0.06, 0.02, 0.9), true)
			canvas.draw_rect(Rect2(hpos - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color(0.96, 0.78, 0.24), true)
		else:
			var h_ally: bool = h.id >= 0 and h.id < sim.characters.size() and sim.characters[h.id].team_id == p.team_id
			var hcol: Color = Color(0.45, 0.72, 1.0) if h_ally else Color(1.0, 0.42, 0.38)
			canvas.draw_rect(Rect2(hpos - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.05, 0.05, 0.08, 0.8), true)
			canvas.draw_rect(Rect2(hpos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), hcol, true)

	# Layer 4: Castles
	for cs in sim.castles:
		if not cs.is_visible() or (brume != null and not brume.montre_batiment(sim, cs)): continue
		var cpos: Vector2 = _map_world_to_rect(float(cs.x) + float(cs.width) * 0.5, float(cs.y) + float(cs.height) * 0.5, abs_mr)
		if not abs_mr.has_point(cpos): continue
		var fief: Fief = sim.fiefs[cs.fief_id]
		if cs.fief_id == p.fief_id:
			canvas.draw_rect(Rect2(cpos - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), Color(0.08, 0.06, 0.02, 0.95), true)
			canvas.draw_rect(Rect2(cpos - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), Color(0.96, 0.88, 0.58), true)
			canvas.draw_rect(Rect2(cpos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.68, 0.50, 0.14), true)
		elif fief.team_id == p.team_id:
			canvas.draw_rect(Rect2(cpos - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color(0.06, 0.08, 0.12, 0.9), true)
			canvas.draw_rect(Rect2(cpos - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.76, 0.86, 0.98), true)
		elif fief.repaire:
			# a lair: a violet diamond, no kingdom's square
			canvas.draw_colored_polygon(PackedVector2Array([cpos + Vector2(0, -7), cpos + Vector2(7, 0), cpos + Vector2(0, 7), cpos + Vector2(-7, 0)]), Color(0.10, 0.04, 0.14, 0.95))
			canvas.draw_colored_polygon(PackedVector2Array([cpos + Vector2(0, -5), cpos + Vector2(5, 0), cpos + Vector2(0, 5), cpos + Vector2(-5, 0)]), COL_REPAIRE)
		else:
			canvas.draw_rect(Rect2(cpos - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), Color(0.92, 0.25, 0.22, 0.95), true)
			canvas.draw_rect(Rect2(cpos - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.24, 0.14, 0.14), true)

	# Layer 5: Hero waypoint path
	if p.alive and p.moving:
		var prev_pt: Vector2 = _map_world_to_rect(p.x, p.y, abs_mr)
		var pts: Array[Vector2] = [prev_pt]
		if not p.path_x.is_empty() and p.path_x.size() == p.path_y.size():
			for k in range(p.path_x.size()):
				pts.append(_map_world_to_rect(float(p.path_x[k]), float(p.path_y[k]), abs_mr))
		else:
			pts.append(_map_world_to_rect(float(p.dir_x), float(p.dir_y), abs_mr))
		var path_col := Color(0.98, 0.86, 0.36, 0.78)
		for k in range(pts.size() - 1):
			var seg: Array = _clip_segment_to_rect(pts[k], pts[k + 1], abs_mr)
			if seg.size() == 2:
				canvas.draw_line(seg[0], seg[1], path_col, 1.2, true)
		var dest: Vector2 = pts[pts.size() - 1]
		if abs_mr.has_point(dest):
			canvas.draw_line(dest + Vector2(-2.5, -2.5), dest + Vector2(2.5, 2.5), path_col, 1.2, true)
			canvas.draw_line(dest + Vector2(2.5, -2.5), dest + Vector2(-2.5, 2.5), path_col, 1.2, true)

	# Layer 6: Characters & combat pings
	var ping_phase: float = fmod(t_s * 1.4, 1.0)
	var army_sel: bool = ij != null and ij.armee_selectionnee
	for c in sim.characters:
		var ppos: Vector2 = abs_mr.position + Vector2((c.x / pw - ox) / ech_x * large_x, (c.y / ph - oy) / ech_y * large_y)
		if not abs_mr.has_point(ppos): continue
		if c.id == p.id or sim.est_ami(c) or not _map_shows_char(c) or Faune.est(sim, c) or Caravanes.est(sim, c): continue
		if brume != null and not brume.voit_perso(sim, c): continue
		if c.is_in_combat():
			canvas.draw_arc(ppos, 3.0 + ping_phase * 5.0, 0.0, TAU, 14, Color(1.0, 0.22, 0.18, (1.0 - ping_phase) * 0.85), 1.3, true)
		if army_sel and ij.soldats_selectionnes.has(c.id):
			canvas.draw_rect(Rect2(ppos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.20, 0.92, 1.0), true)
		else:
			var pcol: Color = Color(0.26, 0.58, 1.0) if c.team_id == p.team_id else (COL_REPAIRE if _de_repaire(c) else Color(0.95, 0.18, 0.16))
			canvas.draw_rect(Rect2(ppos - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.04, 0.04, 0.06, 0.75), true)
			canvas.draw_rect(Rect2(ppos - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), pcol, true)

	# The neutral markets: a small stall
	for f_mar in Caravanes.marches(sim):
		var m_pt: Vector2 = _map_world_to_rect(Caravanes.lieu(sim, f_mar).x, Caravanes.lieu(sim, f_mar).y, abs_mr)
		if abs_mr.has_point(m_pt) and (brume == null or brume.connait(Caravanes.lieu(sim, f_mar).x, Caravanes.lieu(sim, f_mar).y)):
			canvas.draw_rect(Rect2(m_pt + Vector2(-6.0, -6.0), Vector2(12.0, 11.0)), Color(0.05, 0.04, 0.04, 0.95), true)
			canvas.draw_rect(Rect2(m_pt + Vector2(-3.5, -1.0), Vector2(7.0, 5.0)), Color(0.60, 0.40, 0.20), true)
			for k_m in range(5):
				canvas.draw_rect(Rect2(m_pt + Vector2(-5.0 + k_m * 2.0, -5.0), Vector2(2.0, 4.0)), Color(0.85, 0.24, 0.20) if k_m % 2 == 0 else Color(0.97, 0.94, 0.86), true)
			if map_show_labels:
				var m_l: float = font.get_string_size(f_mar.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
				_texte_ombre(canvas, font, Vector2(clampf(m_pt.x - m_l * 0.5, abs_mr.position.x + 2.0, maxf(abs_mr.position.x + 2.0, abs_mr.end.x - m_l - 2.0)), m_pt.y + 15.0), f_mar.name, HORIZONTAL_ALIGNMENT_LEFT, m_l + 4.0, 9, Color(1.0, 0.92, 0.60))

	# The caravans: a small bag, gold for those of this kingdom
	for f_car in Caravanes.en_route(sim):
		var car: VendettaCharacter = Caravanes.membre(sim, f_car, Caravanes.MARCHAND)
		if car == null or not car.alive:
			continue
		var car_pt: Vector2 = _map_world_to_rect(car.x, car.y, abs_mr)
		if not abs_mr.has_point(car_pt) or (brume != null and not Caravanes.concerne(f_car, p) and not brume.voit_perso(sim, car)):
			continue
		var car_col: Color = ThemeFactory.COL_GOLD if Caravanes.concerne(f_car, p) else Color(0.80, 0.55, 0.36)
		if int(f_car.convoi["b"]) >= 0 and str(sim.fiefs[f_car.convoi["b"]].convoi["g"]) == Caravanes.BRIGANDS:
			canvas.draw_arc(car_pt, 4.0 + ping_phase * 6.0, 0.0, TAU, 16, Color(1.0, 0.22, 0.18, 1.0 - ping_phase), 1.5, true)
		canvas.draw_circle(car_pt + Vector2(0.0, 1.0), 4.0, Color(0.05, 0.04, 0.04, 0.95))
		canvas.draw_rect(Rect2(car_pt + Vector2(-1.5, -4.5), Vector2(3.0, 3.0)), Color(0.05, 0.04, 0.04, 0.95), true)
		canvas.draw_circle(car_pt + Vector2(0.0, 1.0), 2.8, car_col)
		canvas.draw_rect(Rect2(car_pt + Vector2(-1.0, -3.5), Vector2(2.0, 1.5)), car_col, true)

	# The world event going on, where it happens
	var type_ev: String = EvenementsMonde.en_cours(sim)
	if type_ev != "" and int(sim.evenement["x"]) >= 0:
		var ev_pt: Vector2 = _map_world_to_rect(float(sim.evenement["x"]), float(sim.evenement["y"]), abs_mr)
		if abs_mr.has_point(ev_pt):
			var ev_col: Color = VendettaHUD.COL_MENACE if type_ev in EvenementsMonde.MENACES else ThemeFactory.COL_GOLD
			canvas.draw_circle(ev_pt, 3.5, Color(0.05, 0.04, 0.04, 0.9))
			canvas.draw_circle(ev_pt, 2.5, ev_col)
			canvas.draw_arc(ev_pt, 5.0 + ping_phase * 8.0, 0.0, TAU, 20, Color(ev_col, 1.0 - ping_phase), 2.0, true)

	# Hero beacon always drawn on top (even inside a building while alive)
	if p.alive:
		var hero_pt: Vector2 = _map_world_to_rect(p.x, p.y, abs_mr)
		if abs_mr.has_point(hero_pt):
			var h_pulse: float = fmod(t_s * 0.9, 1.0)
			if p.is_in_combat():
				canvas.draw_arc(hero_pt, 4.0 + ping_phase * 6.0, 0.0, TAU, 16, Color(1.0, 0.22, 0.18, (1.0 - ping_phase) * 0.95), 1.5, true)
			canvas.draw_arc(hero_pt, 3.5 + h_pulse * 4.5, 0.0, TAU, 16, Color(0.45, 1.0, 0.58, (1.0 - h_pulse) * 0.75), 1.2, true)
			canvas.draw_rect(Rect2(hero_pt - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.04, 0.06, 0.04, 0.95), true)
			canvas.draw_rect(Rect2(hero_pt - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.42, 1.0, 0.54), true)

	# Layer 7: Fief / castle labels (toggleable)
	if map_show_labels:
		for cs in sim.castles:
			if not cs.is_visible() or (brume != null and not brume.montre_batiment(sim, cs)): continue
			var fief_l: Fief = sim.fiefs[cs.fief_id]
			# a lair: its level only (its long name shows on hover)
			var fname: String = str(fief_l.repaire_niveau) if fief_l.repaire else fief_l.name
			if fname.is_empty(): continue
			var cpos_l: Vector2 = _map_world_to_rect(float(cs.x) + float(cs.width) * 0.5, float(cs.y) + float(cs.height) * 0.5, abs_mr)
			if not abs_mr.has_point(cpos_l): continue
			var tw_f: float = font.get_string_size(fname, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var lx: float = clampf(cpos_l.x - tw_f * 0.5, abs_mr.position.x + 2.0, maxf(abs_mr.position.x + 2.0, abs_mr.end.x - tw_f - 2.0))
			var ly: float = clampf(cpos_l.y + 14.0, abs_mr.position.y + 10.0, abs_mr.end.y - 3.0)
			var lcol: Color = Color(1.0, 0.92, 0.60) if cs.fief_id == p.fief_id else (Color(0.84, 0.92, 1.0) if fief_l.team_id == p.team_id else (Color(0.88, 0.68, 1.0) if fief_l.repaire else Color(1.0, 0.66, 0.62)))
			_texte_ombre(canvas, font, Vector2(lx, ly), fname, HORIZONTAL_ALIGNMENT_LEFT, tw_f + 4.0, 9, lcol)

	# The other players: a green dot and their name, wherever they are (in a
	# building, or in the fog if they are of this side)
	for i_ami: int in sim.joueurs_reseau:
		var ami: VendettaCharacter = sim.characters[i_ami] if i_ami < sim.characters.size() else null
		if ami == null or not sim.est_ami(ami) or (ami.team_id != p.team_id and brume != null and not brume.voit_perso(sim, ami)):
			continue
		var a_pt: Vector2 = _map_world_to_rect(ami.x, ami.y, abs_mr)
		if not abs_mr.has_point(a_pt):
			continue
		var a_col := Color(WorldRenderer.COL_AMI, 1.0 if ami.alive else 0.5)
		if ami.is_in_combat():
			canvas.draw_arc(a_pt, 4.0 + ping_phase * 6.0, 0.0, TAU, 16, Color(1.0, 0.22, 0.18, 1.0 - ping_phase), 1.5, true)
		canvas.draw_circle(a_pt, 4.5, Color(0.03, 0.05, 0.03, 0.95))
		canvas.draw_circle(a_pt, 3.2, a_col)
		var a_l: float = font.get_string_size(ami.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		_texte_ombre(canvas, font, Vector2(clampf(a_pt.x - a_l * 0.5, abs_mr.position.x + 2.0, maxf(abs_mr.position.x + 2.0, abs_mr.end.x - a_l - 2.0)), maxf(abs_mr.position.y + 10.0, a_pt.y - 7.0)),
			ami.name, HORIZONTAL_ALIGNMENT_LEFT, a_l + 4.0, 9, a_col)

	# Layer 8: Camera viewport box
	if renderer != null:
		var vr: Rect2 = renderer.get_view_world_rect()
		var rpos: Vector2 = _map_world_to_rect(vr.position.x, vr.position.y, abs_mr)
		var rend: Vector2 = _map_world_to_rect(vr.end.x, vr.end.y, abs_mr)
		var vrect: Rect2 = Rect2(rpos, rend - rpos).intersection(abs_mr)
		if vrect.size.x > 0.0 and vrect.size.y > 0.0:
			canvas.draw_rect(vrect.grow(0.5), Color(0.0, 0.0, 0.0, 0.55), false, 2.0)
			canvas.draw_rect(vrect, Color(1.0, 0.98, 0.90, 0.95), false, 1.2)

	# Zoom reset badge (visible only while zoomed in)
	if map_zoom > 1.0:
		var zr_rel: Rect2 = _map_zoom_reset_rect(mr)
		var zr := Rect2(wp + zr_rel.position, zr_rel.size)
		var z_hov: bool = _map_hover_part == "zoom_reset"
		_boite(canvas, zr, Color(0.22, 0.18, 0.10, 0.94) if z_hov else Color(0.06, 0.07, 0.11, 0.88), ThemeFactory.COL_GOLD if z_hov else Color(ThemeFactory.COL_GOLD_DIM, 0.85), 4)
		_texte_ombre(canvas, font, zr.position + Vector2(0.0, 12.5), "%.1f×" % map_zoom, HORIZONTAL_ALIGNMENT_CENTER, zr.size.x, 9, Color(1.0, 0.94, 0.72) if z_hov else ThemeFactory.COL_GOLD)

	# 4. Bottom layer filter pills & compact legend
	var f_labels: Array[String] = ["Resources" if en else "Ressources", "Names" if en else "Noms"]
	var f_states: Array[bool] = [map_show_resources, map_show_labels]
	var f_dots: Array[Color] = [Color(0.55, 0.88, 0.45), Color(0.96, 0.88, 0.58)]
	for i in range(2):
		var fr_rel: Rect2 = _map_filter_rect(i, ws.y)
		var fr := Rect2(wp + fr_rel.position, fr_rel.size)
		var f_on: bool = f_states[i]
		var f_hov: bool = _map_hover_part == "filter" and _map_hover_col == i
		var f_bg: Color = (Color(0.24, 0.19, 0.10, 0.96) if f_on else Color(0.14, 0.16, 0.22, 0.95)) if f_hov else (Color(0.16, 0.13, 0.07, 0.92) if f_on else Color(0.08, 0.09, 0.14, 0.90))
		var f_border: Color = ThemeFactory.COL_GOLD if (f_hov or f_on) else Color(0.28, 0.30, 0.40, 0.80)
		var f_fg: Color = Color(1.0, 0.94, 0.72) if (f_on or f_hov) else ThemeFactory.COL_TEXT_DIM
		_boite(canvas, fr, f_bg, f_border, 3)
		var dot_c := Vector2(fr.position.x + 8.0, fr.get_center().y)
		canvas.draw_circle(dot_c, 2.8, f_dots[i] if f_on else Color(f_dots[i].r, f_dots[i].g, f_dots[i].b, 0.28))
		_texte_ombre(canvas, font, fr.position + Vector2(14.0, 14.0), f_labels[i], HORIZONTAL_ALIGNMENT_LEFT, fr.size.x - 16.0, 9, f_fg)

	# Compact legend on the right side
	var leg_y: float = wp.y + ws.y - 18.0
	if map_expanded and ws.x >= 440.0:
		var leg_items: Array = [
			[Color(0.42, 1.0, 0.54), "Hero" if en else "Héros"],
			[Color(0.26, 0.58, 1.0), "Ally" if en else "Allié"],
			[Color(0.95, 0.18, 0.16), "Enemy" if en else "Ennemi"],
			[COL_REPAIRE, "Lair" if en else "Repaire"],
			[Color(0.96, 0.78, 0.24), "Market" if en else "Marché"],
		]
		var lx_leg: float = wp.x + 236.0
		for item in leg_items:
			canvas.draw_circle(Vector2(lx_leg, leg_y), 3.0, item[0])
			var lt: String = str(item[1])
			_texte_ombre(canvas, font, Vector2(lx_leg + 6.0, leg_y + 3.5), lt, HORIZONTAL_ALIGNMENT_LEFT, 56.0, 9, ThemeFactory.COL_TEXT_DIM)
			lx_leg += font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 18.0
	else:
		var lx_c: float = wp.x + ws.x - 68.0
		for col in [Color(0.42, 1.0, 0.54), Color(0.26, 0.58, 1.0), Color(0.95, 0.18, 0.16), COL_REPAIRE, Color(0.96, 0.78, 0.24)]:
			canvas.draw_circle(Vector2(lx_c, leg_y), 3.0, col)
			lx_c += 12.0


static func _constr_filter_rect(idx: int) -> Rect2:
	return Rect2(14.0 + float(idx) * 74.0, 72.0, 70.0, 20.0)


## Cell of the i-th resource in the grid under the filter pills
static func _constr_res_rect(i: int) -> Rect2:
	@warning_ignore("integer_division")
	var ligne: int = i / CONSTR_RES_COLS
	var col: int = i % CONSTR_RES_COLS
	var cellule := Vector2(CONSTR_RES_CELL, CONSTR_RES_CELL)
	var grille: Vector2 = CONSTR_RES_STEP * Vector2(CONSTR_RES_COLS - 1, 1) + cellule   # two rows, centred in the frame
	return Rect2(CONSTR_RES_CADRE.get_center() - grille * 0.5 + CONSTR_RES_STEP * Vector2(col, ligne), cellule)


## Resources in the grid: all but the smoked fish (the fish's cell already
## gives the fishing hut), and the alloys where they can be made
static func _constr_res_liste() -> Array[int]:
	var l: Array[int] = []
	for i in range(GameDB.resources.size()):
		if i != Peche.POISSON_FUME and (Alliages.actifs or not Alliages.hors_echange(i)) and l.size() < CONSTR_RES_COLS * 2:
			l.append(i)
	return l


## The resource under the mouse, -1: none
static func _constr_res_sous(lp: Vector2) -> int:
	var l: Array[int] = _constr_res_liste()
	for i in range(l.size()):
		if _constr_res_rect(i).has_point(lp):
			return l[i]
	return -1


## The building makes the resource, turns it into another one, or makes
## objects that cost it or help gather it. Its own build price does not
## count: wood is in nearly every price and would match everything
static func batiment_lie_a_ressource(bd: Dictionary, ri: int) -> bool:
	var cr: int = int(bd.get("crafted_resource", -1))
	if str(bd.get("id", "")) == Chasse.CABANE:
		return ri == Faune.VIANDE or ri == Faune.CUIR
	if cr == ri:
		return true
	if cr >= 0 and cr < GameDB.resources.size() and Alliages.matieres(cr).any(func(m: Array) -> bool: return m[0] == ri):
		return true
	for o in bd.get("crafted_objects", []):
		var oi: int = int(o)
		if oi < 0 or oi >= GameDB.objects.size() or GameDB.objects[oi] == null:
			continue
		var od: Dictionary = GameDB.objects[oi]
		if int((od.get("price_resources", {}) as Dictionary).get(ri, 0)) > 0:
			return true
		if int((od.get("bonus_resource_skills", {}) as Dictionary).get(ri, 0)) > 0:
			return true
	return false


## Lower case without accents, so "ble" finds "Blé"
static func _texte_cherche(t: String) -> String:
	var avec: String = "àâäáãåçéèêëíìîïñóòôöõúùûüýÿ"
	var sans: String = "aaaaaaceeeeiiiinooooouuuuyy"
	var out: String = t.to_lower()
	for i in range(avec.length()):
		out = out.replace(avec[i], sans[i])
	return out.replace("œ", "oe").replace("æ", "ae")


## The building's name, what it makes and the objects it crafts
static func batiment_correspond_recherche(bd: Dictionary, recherche: String) -> bool:
	var q: String = _texte_cherche(recherche.strip_edges())
	if q.is_empty():
		return true
	if _texte_cherche(str(bd.get("name", ""))).contains(q):
		return true
	var cr: int = int(bd.get("crafted_resource", -1))
	if cr >= 0 and cr < GameDB.resources.size() and _texte_cherche(str(GameDB.resources[cr].get("name", ""))).contains(q):
		return true
	for o in bd.get("crafted_objects", []):
		var oi: int = int(o)
		if oi >= 0 and oi < GameDB.objects.size() and GameDB.objects[oi] != null \
				and _texte_cherche(str(GameDB.objects[oi].get("name", ""))).contains(q):
			return true
	return false


## The search field has the keyboard (and its window is open)
func saisie_recherche_active() -> bool:
	if constr_recherche_active and not is_window_visible(8):
		constr_recherche_active = false
	return constr_recherche_active


## A key typed into the search field: Enter keeps the text, Escape clears it
func touche_recherche(kev: InputEventKey) -> void:
	match kev.keycode:
		KEY_ESCAPE:
			constr_recherche = ""
			constr_recherche_active = false
		KEY_ENTER, KEY_KP_ENTER:
			constr_recherche_active = false
		KEY_BACKSPACE:
			constr_recherche = "" if kev.ctrl_pressed else constr_recherche.left(-1)
		_:
			if kev.unicode >= 32 and kev.unicode != 127 and constr_recherche.length() < CONSTR_SEARCH_MAX:
				constr_recherche += char(kev.unicode)
	scroll_constructions = 0


func _constructions_list(p: VendettaCharacter) -> Array[int]:
	var out: Array[int] = []
	for bi in GameDB.buildings_sorted:
		if bi < 0 or bi >= GameDB.buildings.size():
			continue
		if (Peche.est_pecherie(bi) and not Peche.il_y_en_a(sim)) or (Alliages.a_part(bi) and not Alliages.actifs) or (Chasse.est_cabane(bi) and not Chasse.possible(sim)) or (Phares.est(bi) and not Phares.possible(sim, bi)):
			continue
		var bd: Dictionary = GameDB.buildings[bi]
		match constructions_filter:
			1:
				if ij == null or ij.etat_bouton_construire(bi) != 1:
					continue
			2:
				var is_fac: bool = bool(bd.get("is_factory", false)) or not (bd.get("crafted_objects", []) as Array).is_empty()
				var is_srv: bool = int(bd.get("service", 0)) > 0
				if is_fac or is_srv:
					continue
			3:
				var is_fac3: bool = bool(bd.get("is_factory", false)) or not (bd.get("crafted_objects", []) as Array).is_empty()
				var is_srv3: bool = int(bd.get("service", 0)) > 0
				if not (is_fac3 or is_srv3):
					continue
		if constructions_ressource >= 0 and not batiment_lie_a_ressource(bd, constructions_ressource):
			continue
		if not constr_recherche.is_empty() and not batiment_correspond_recherche(bd, constr_recherche):
			continue
		out.append(bi)
	return out


func format_build_tooltip(b_type: int, p: VendettaCharacter) -> String:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return ""
	var bd: Dictionary = GameDB.buildings[b_type]
	var lines: Array[String] = [str(bd.get("name", ""))]
	var desc: String = str(bd.get("description", "")).strip_edges()
	if not desc.is_empty():
		lines.append(desc)
	var f: Fief = sim.fiefs[p.fief_id] if sim != null and p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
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
		if req <= 0 or ri < 0 or ri >= GameDB.resources.size():
			continue
		var have: float = p.get_resource(ri)
		var pref: String = "&" if have < float(req) else ""
		lines.append("%s(%d %s)" % [pref, req, str(GameDB.resources[ri].get("name", "")).to_lower()])
	lines.append_array(VendettaHUD.lignes_fabrication(b_type, p, age_idx))
	return "\n".join(lines)


func _click_win_constructions(lp: Vector2, btn: int, ctrl: bool, p: VendettaCharacter) -> void:
	# a click anywhere but the field gives the keyboard back to the game
	constr_recherche_active = btn == MOUSE_BUTTON_LEFT and CONSTR_SEARCH_RECT.has_point(lp)
	if btn == MOUSE_BUTTON_LEFT:
		if CONSTR_SEARCH_RECT.has_point(lp):
			if not constr_recherche.is_empty() and CONSTR_SEARCH_CLEAR_RECT.has_point(lp):
				constr_recherche = ""
				scroll_constructions = 0
			return
		var res_clic: int = _constr_res_sous(lp)
		if res_clic >= 0:
			constructions_ressource = -1 if constructions_ressource == res_clic else res_clic
			scroll_constructions = 0
			sim.sfx_requested.emit(GameDB.get_click_sound())
			return
		for i in range(4):
			if _constr_filter_rect(i).has_point(lp):
				constructions_filter = i
				scroll_constructions = 0
				sim.sfx_requested.emit(GameDB.get_click_sound())
				return
		var blist: Array[int] = _constructions_list(p)
		var max_sc: int = maxi(0, blist.size() - CONSTR_ROWS)
		if max_sc > 0:
			if CONSTR_SCROLL_UP_RECT.has_point(lp):
				scroll_constructions = maxi(0, scroll_constructions - 1)
				return
			if CONSTR_SCROLL_DOWN_RECT.has_point(lp):
				scroll_constructions = mini(max_sc, scroll_constructions + 1)
				return
			if CONSTR_SCROLL_TRACK_RECT.has_point(lp):
				_dragging_scrollbar_win = 8
				scroll_constructions = _scroll_from_y(lp.y, CONSTR_SCROLL_TRACK_RECT, max_sc)
				return
		if CONSTR_DEMOLISH_RECT.has_point(lp):
			if ij != null and ij.etat_bouton_construire(-1) == 1:
				ij.bouton_construire(-1, true, false, ctrl)
				toggle_info_button(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS)
				sim.sfx_requested.emit(GameDB.get_click_sound())
			return
		scroll_constructions = clampi(scroll_constructions, 0, max_sc)
		for row in range(CONSTR_ROWS):
			var idx: int = row + scroll_constructions
			if idx >= blist.size():
				break
			var row_r := Rect2(14.0, CONSTR_LIST_Y + float(row) * CONSTR_ROW_H, 276.0, CONSTR_ROW_H - 2.0)
			if row_r.has_point(lp):
				var b_type: int = blist[idx]
				if ij != null and ij.bouton_construire(b_type, true, false, ctrl):
					toggle_info_button(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS)
					sim.sfx_requested.emit(GameDB.get_click_sound())
				return
		if lp.y < 38.0:
			_live_drag_win_idx = 8
			_live_drag_offset = lp
	elif btn == MOUSE_BUTTON_RIGHT:
		if _constr_res_sous(lp) >= 0 or CONSTR_SEARCH_RECT.has_point(lp):
			# right click on the grid or the field clears that filter
			if CONSTR_SEARCH_RECT.has_point(lp):
				constr_recherche = ""
			else:
				constructions_ressource = -1
			scroll_constructions = 0
			return
		var blist_r: Array[int] = _constructions_list(p)
		var max_sc_r: int = maxi(0, blist_r.size() - CONSTR_ROWS)
		scroll_constructions = clampi(scroll_constructions, 0, max_sc_r)
		for row in range(CONSTR_ROWS):
			var idx_r: int = row + scroll_constructions
			if idx_r >= blist_r.size():
				break
			var row_rr := Rect2(14.0, CONSTR_LIST_Y + float(row) * CONSTR_ROW_H, 276.0, CONSTR_ROW_H - 2.0)
			if row_rr.has_point(lp):
				if ij != null:
					ij.bouton_construire(blist_r[idx_r], false, true, ctrl)
					toggle_info_button(InterfaceJoueur.BOUTON_INFO_CONSTRUCTIONS)
					sim.sfx_requested.emit(GameDB.get_click_sound())
				return
		if lp.y < 38.0:
			win_pos[8] = _clamp_win_pos(8, DEFAULT_POS[8])


func _hover_win_constructions(lp: Vector2, p: VendettaCharacter) -> String:
	var en: bool = GameDB.lang_idx == 1
	if CONSTR_SEARCH_RECT.has_point(lp):
		if not constr_recherche.is_empty() and CONSTR_SEARCH_CLEAR_RECT.has_point(lp):
			_constr_hover_part = "search_clear"
			return "Clear the search" if en else "Effacer la recherche"
		_constr_hover_part = "search"
		return "Search by building, resource or object made" if en else "Chercher par bâtiment, ressource ou objet fabriqué"
	var res_sv: int = _constr_res_sous(lp)
	if res_sv >= 0:
		_constr_hover_part = "res"
		_constr_hover_col = res_sv
		var n_lies: int = 0
		for bi in GameDB.buildings_sorted:
			if bi >= 0 and bi < GameDB.buildings.size() and batiment_lie_a_ressource(GameDB.buildings[bi], res_sv):
				n_lies += 1
		var nom_r: String = str(GameDB.resources[res_sv].get("name", ""))
		if en:
			return "%s\n%d building%s make, use or need it for tools\n(click again or right click: all)" % [nom_r, n_lies, "" if n_lies == 1 else "s"]
		return "%s\n%d bâtiment%s la produi%s, la transforme%s ou en font des objets\n(reclic ou clic droit : tous)" % [nom_r, n_lies, "" if n_lies == 1 else "s", "t" if n_lies == 1 else "sent", "" if n_lies == 1 else "nt"]
	for i in range(4):
		if _constr_filter_rect(i).has_point(lp):
			_constr_hover_part = "filter"
			_constr_hover_col = i
			match i:
				0: return "All buildings" if en else "Tous les bâtiments"
				1: return "Buildings you can build now" if en else "Bâtiments constructibles maintenant"
				2: return "Resource & trade buildings" if en else "Bâtiments de production et commerce"
				_: return "Crafting & service buildings" if en else "Bâtiments d'artisanat et services"
	if CONSTR_DEMOLISH_RECT.has_point(lp):
		_constr_hover_part = "demolish"
		return GameDB.tr_iface("BoutonDemolirEtiquette", "Démolir maison (Suppr)")
	var blist: Array[int] = _constructions_list(p)
	var max_sc: int = maxi(0, blist.size() - CONSTR_ROWS)
	if max_sc > 0:
		if CONSTR_SCROLL_UP_RECT.has_point(lp):
			_constr_hover_part = "scroll_up"
			return ""
		if CONSTR_SCROLL_DOWN_RECT.has_point(lp):
			_constr_hover_part = "scroll_down"
			return ""
		if CONSTR_SCROLL_TRACK_RECT.has_point(lp):
			_constr_hover_part = "scroll_track"
			return ""
	scroll_constructions = clampi(scroll_constructions, 0, max_sc)
	for row in range(CONSTR_ROWS):
		var idx: int = row + scroll_constructions
		if idx >= blist.size():
			break
		var row_r := Rect2(14.0, CONSTR_LIST_Y + float(row) * CONSTR_ROW_H, 276.0, CONSTR_ROW_H - 2.0)
		if row_r.has_point(lp):
			_constr_hover_part = "row"
			_constr_hover_row = row
			return format_build_tooltip(blist[idx], p)
	if lp.y < 38.0:
		_constr_hover_part = "header"
	return ""


static func _draw_cropped_build_icon(canvas: CanvasItem, tex: Texture2D, dst: Rect2, mod: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tw: float = tex.get_width()
	var th: float = tex.get_height()
	var bord: float = tw * 3.0 / 28.0   # without its frame
	if th >= tw * 2.0:
		canvas.draw_texture_rect_region(tex, dst, Rect2(bord, tw + bord, tw - 2.0 * bord, tw - 2.0 * bord), mod)
	elif th >= tw:
		canvas.draw_texture_rect_region(tex, dst, Rect2(bord, bord, tw - 2.0 * bord, tw - 2.0 * bord), mod)
	else:
		canvas.draw_texture_rect(tex, dst, false, mod)


func _draw_win_constructions(canvas: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var en: bool = GameDB.lang_idx == 1
	var blist: Array[int] = _constructions_list(p)
	var max_sc: int = maxi(0, blist.size() - CONSTR_ROWS)
	scroll_constructions = clampi(scroll_constructions, 0, max_sc)
	var is_live_drag: bool = _live_drag_win_idx == 8

	var buildable_total: int = 0
	for bi in GameDB.buildings_sorted:
		if ij != null and ij.etat_bouton_construire(bi) == 1:
			buildable_total += 1

	# 1. Outer dark-slate & gold frame with soft drop shadow
	_boite(canvas, Rect2(wp + Vector2(2.0, 3.0), Vector2(WIN_W, CONSTR_WIN_H)), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	_boite(canvas, Rect2(wp, Vector2(WIN_W, CONSTR_WIN_H)), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if is_live_drag else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)

	# 2. Header band: title, count & close button (drag anywhere empty to move)
	var header_bg: Color = Color(0.10, 0.11, 0.17, 0.92) if (is_live_drag or _constr_hover_part == "header") else Color(0.06, 0.07, 0.11, 0.85)
	_boite(canvas, Rect2(wp + Vector2(1.0, 1.0), Vector2(WIN_W - 2.0, 37.0)), header_bg, Color.TRANSPARENT, 5)
	canvas.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	_texte_ombre(canvas, font, wp + Vector2(12.0, 24.0), "Constructions", HORIZONTAL_ALIGNMENT_LEFT, 206.0, 13, ThemeFactory.COL_GOLD)
	_texte_ombre(canvas, font, wp + Vector2(220.0, 23.0), "%d" % blist.size(), HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 10, ThemeFactory.COL_TEXT_DIM)
	_draw_modern_close_btn(canvas, Rect2(wp + _btn_close_pos(8), Vector2(24.0, 24.0)), _constr_hover_part == "close")

	# 3a. Search field (y = 43..65)
	var sr := Rect2(wp + CONSTR_SEARCH_RECT.position, CONSTR_SEARCH_RECT.size)
	var s_hov: bool = _constr_hover_part == "search" or _constr_hover_part == "search_clear"
	var s_bd: Color = ThemeFactory.COL_GOLD if constr_recherche_active else (Color(ThemeFactory.COL_GOLD_DIM, 0.85) if s_hov else Color(0.28, 0.30, 0.40, 0.78))
	_boite(canvas, sr, Color(0.04, 0.05, 0.08, 0.92) if constr_recherche_active else Color(0.06, 0.07, 0.11, 0.85), s_bd, 4)
	# magnifier
	var loupe := sr.position + Vector2(11.0, 10.0)
	var loupe_c: Color = Color(1.0, 0.94, 0.72) if constr_recherche_active else ThemeFactory.COL_TEXT_DIM
	canvas.draw_arc(loupe, 4.5, 0.0, TAU, 16, loupe_c, 1.5, true)
	canvas.draw_line(loupe + Vector2(3.2, 3.2), loupe + Vector2(7.0, 7.0), loupe_c, 2.0, true)
	var tx0: float = sr.position.x + 22.0
	if constr_recherche.is_empty() and not constr_recherche_active:
		_texte_ombre(canvas, font, Vector2(tx0, sr.position.y + 15.0), "Search a building…" if en else "Rechercher un bâtiment…", HORIZONTAL_ALIGNMENT_LEFT, 260.0, 10, Color(0.55, 0.57, 0.66, 0.85))
	else:
		_texte_ombre(canvas, font, Vector2(tx0, sr.position.y + 15.0), constr_recherche, HORIZONTAL_ALIGNMENT_LEFT, 250.0, 10, ThemeFactory.COL_TEXT)
		if constr_recherche_active and (Time.get_ticks_msec() / 530) % 2 == 0:
			var cx_car: float = tx0 + minf(250.0, font.get_string_size(constr_recherche, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 1.0
			canvas.draw_line(Vector2(cx_car, sr.position.y + 5.0), Vector2(cx_car, sr.position.y + 17.0), Color(1.0, 0.94, 0.72), 1.0)
	if not constr_recherche.is_empty():
		var cr_r := Rect2(wp + CONSTR_SEARCH_CLEAR_RECT.position, CONSTR_SEARCH_CLEAR_RECT.size)
		var cr_c: Color = Color(1.0, 0.94, 0.72) if _constr_hover_part == "search_clear" else ThemeFactory.COL_TEXT_DIM
		var cc: Vector2 = cr_r.get_center()
		canvas.draw_line(cc - Vector2(4.0, 4.0), cc + Vector2(4.0, 4.0), cr_c, 1.6, true)
		canvas.draw_line(cc + Vector2(-4.0, 4.0), cc + Vector2(4.0, -4.0), cr_c, 1.6, true)

	# 3b. Filter pill bar (y = 69..95)
	_boite(canvas, Rect2(wp + Vector2(10.0, 69.0), Vector2(300.0, 26.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	var f_lbls: Array[String] = [
		"All" if en else "Tous",
		"Ready" if en else "Dispo",
		"Prod.",
		"Gear" if en else "Objets",
	]
	for i in range(4):
		var fr_rel: Rect2 = _constr_filter_rect(i)
		var fr := Rect2(wp + fr_rel.position, fr_rel.size)
		var f_on: bool = constructions_filter == i
		var f_hov: bool = _constr_hover_part == "filter" and _constr_hover_col == i
		var f_bg: Color = (Color(0.26, 0.20, 0.10, 0.96) if f_on else Color(0.16, 0.18, 0.26, 0.95)) if f_hov else (Color(0.18, 0.14, 0.07, 0.94) if f_on else Color(0.08, 0.09, 0.14, 0.90))
		var f_bd: Color = ThemeFactory.COL_GOLD if (f_on or f_hov) else Color(0.28, 0.30, 0.40, 0.78)
		var f_fg: Color = Color(1.0, 0.94, 0.72) if (f_on or f_hov) else ThemeFactory.COL_TEXT_DIM
		_boite(canvas, fr, f_bg, f_bd, 3)
		_texte_ombre(canvas, font, fr.position + Vector2(0.0, 14.0), f_lbls[i], HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, 9, f_fg)

	# 3c. Resource grid (y = 99..149): a resource keeps the buildings that
	# make it, transform it or make objects from it
	_boite(canvas, Rect2(wp + CONSTR_RES_CADRE.position, CONSTR_RES_CADRE.size), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	var res_liste: Array[int] = _constr_res_liste()
	for ci in range(res_liste.size()):
		var ri: int = res_liste[ci]
		var rr_rel: Rect2 = _constr_res_rect(ci)
		var rr := Rect2(wp + rr_rel.position, rr_rel.size)
		var r_on: bool = constructions_ressource == ri
		var r_hov: bool = _constr_hover_part == "res" and _constr_hover_col == ri
		if r_on or r_hov:
			_boite(canvas, rr, Color(0.26, 0.20, 0.10, 0.96) if r_on else Color(0.16, 0.18, 0.26, 0.95), ThemeFactory.COL_GOLD if r_on else Color(ThemeFactory.COL_GOLD_DIM, 0.9), 3)
		if composer != null:
			var rtex_g: Texture2D = composer.get_resource_icon(ri)
			if rtex_g != null:
				var dim: bool = constructions_ressource >= 0 and not r_on and not r_hov
				canvas.draw_texture_rect(rtex_g, rr.grow((CONSTR_RES_ICONE - CONSTR_RES_CELL) * 0.5), false, Color(1, 1, 1, 0.45) if dim else Color.WHITE)

	# 4. Recessed building list well (y = 151..403)
	_boite(canvas, Rect2(wp + Vector2(10.0, 71.0 + CONSTR_DY), Vector2(300.0, 252.0)), Color(0.06, 0.07, 0.11, 0.72), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 5)
	if blist.is_empty():
		var cherche: bool = constructions_ressource >= 0 or not constr_recherche.is_empty()
		var vide_txt: String = ("No matching building" if en else "Aucun bâtiment ne correspond") if cherche else ("No buildable buildings" if en else "Aucun bâtiment constructible")
		_texte_ombre(canvas, font, wp + Vector2(18.0, 188.0 + CONSTR_DY), vide_txt, HORIZONTAL_ALIGNMENT_CENTER, 284.0, 10, ThemeFactory.COL_TEXT_DIM)
		if cherche:
			_texte_ombre(canvas, font, wp + Vector2(18.0, 206.0 + CONSTR_DY), "Clear the search or the resource" if en else "Effacez la recherche ou la ressource", HORIZONTAL_ALIGNMENT_CENTER, 284.0, 9, Color(0.62, 0.64, 0.72, 0.78))
		elif constructions_filter == 1:
			_texte_ombre(canvas, font, wp + Vector2(18.0, 206.0 + CONSTR_DY), "Gather resources or switch filter" if en else "Récoltez des ressources ou changez le filtre", HORIZONTAL_ALIGNMENT_CENTER, 284.0, 9, Color(0.62, 0.64, 0.72, 0.78))
	else:
		var f: Fief = sim.fiefs[p.fief_id] if sim != null and p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
		var age_idx: int = f.age if f != null else 0
		for row in range(CONSTR_ROWS):
			var idx: int = row + scroll_constructions
			if idx >= blist.size():
				break
			var b_type: int = blist[idx]
			var bd: Dictionary = GameDB.buildings[b_type]
			var etat: int = ij.etat_bouton_construire(b_type) if ij != null else 0
			var ry: float = CONSTR_LIST_Y + float(row) * CONSTR_ROW_H
			var row_r := Rect2(wp + Vector2(14.0, ry), Vector2(276.0, CONSTR_ROW_H - 2.0))
			var is_hov: bool = _constr_hover_part == "row" and _constr_hover_row == row

			if is_hov and etat == 1:
				_boite(canvas, row_r, Color(0.24, 0.19, 0.09, 0.90), ThemeFactory.COL_GOLD, 4)
			elif is_hov:
				_boite(canvas, row_r, Color(0.15, 0.17, 0.24, 0.85), Color(0.42, 0.44, 0.56, 0.75), 4)
			elif row % 2 == 1:
				_boite(canvas, row_r, Color(1.0, 1.0, 1.0, 0.025), Color.TRANSPARENT, 4)

			# Icon frame + cropped full-color building icon
			var icon_box := Rect2(wp + Vector2(18.0, ry + 3.5), Vector2(26.0, 26.0))
			var icon_bd: Color = ThemeFactory.COL_GOLD if (etat == 1 and is_hov) else (Color(ThemeFactory.COL_GOLD_DIM, 0.85) if etat == 1 else (Color(0.28, 0.30, 0.40, 0.75) if etat == 0 else Color(0.20, 0.20, 0.26, 0.65)))
			var icon_mod: Color = Color.WHITE if etat == 1 else (Color(0.75, 0.75, 0.80, 0.50) if etat == 0 else Color(0.55, 0.55, 0.62, 0.34))
			_boite(canvas, icon_box, Color(0.05, 0.06, 0.09, 0.92), icon_bd, 4)
			if composer != null:
				_draw_cropped_build_icon(canvas, composer.get_building_icon(b_type), Rect2(icon_box.position + Vector2(2.0, 2.0), Vector2(22.0, 22.0)), icon_mod)

			# Building name
			var nm_col: Color = (Color(1.0, 0.94, 0.72) if is_hov else ThemeFactory.COL_TEXT) if etat == 1 else (Color(0.68, 0.70, 0.78, 0.88) if etat == 0 else Color(0.50, 0.52, 0.60, 0.72))
			_texte_ombre(canvas, font, wp + Vector2(50.0, ry + 13.0), str(bd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 192.0, 11, nm_col)

			# Inline cost / status line
			var cy: float = ry + 27.0
			var req_age: int = int(bd.get("age", 1)) - 1
			if etat == 2 and req_age >= 0 and req_age < GameDB.fief_ages.size():
				_texte_ombre(canvas, font, wp + Vector2(50.0, cy), str(GameDB.fief_ages[req_age].get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 232.0, 9, Color(0.95, 0.48, 0.36))
			elif bool(bd.get("emperor_only", false)) and not p.emperor:
				_texte_ombre(canvas, font, wp + Vector2(50.0, cy), "Emperor required" if en else "Empereur requis", HORIZONTAL_ALIGNMENT_LEFT, 232.0, 9, Color(0.95, 0.62, 0.36))
			else:
				var cx: float = wp.x + 50.0
				var max_cx: float = wp.x + (236.0 if (is_hov and etat == 1) else 284.0)
				var any_cost: bool = false
				var pg: int = int(bd.get("price_gold", 0))
				if pg > 0:
					any_cost = true
					var g_ok: bool = p.gold >= float(pg)
					var g_txt: String = "%d" % pg
					if _tex_gold != null:
						canvas.draw_texture_rect(_tex_gold, Rect2(cx, wp.y + cy - 9.0, 11.0, 11.0), false, Color.WHITE if g_ok else Color(1.0, 0.72, 0.72, 0.85))
						cx += 13.0
					var g_col: Color = Color(0.96, 0.82, 0.36) if g_ok else Color(1.0, 0.45, 0.42)
					_texte_ombre(canvas, font, Vector2(cx, wp.y + cy), g_txt, HORIZONTAL_ALIGNMENT_LEFT, 60.0, 9, g_col)
					cx += font.get_string_size(g_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 8.0
				var pr: Dictionary = bd.get("price_resources", {})
				var r_keys: Array = pr.keys()
				r_keys.sort()
				for rk in r_keys:
					var ri: int = int(rk)
					var req: int = int(pr[rk])
					if req <= 0 or ri < 0 or ri >= GameDB.resources.size():
						continue
					any_cost = true
					var r_txt: String = "%d" % req
					var r_w: float = 13.0 + font.get_string_size(r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 7.0
					if cx + r_w > max_cx:
						_texte_ombre(canvas, font, Vector2(cx, wp.y + cy), "…", HORIZONTAL_ALIGNMENT_LEFT, 16.0, 9, ThemeFactory.COL_TEXT_DIM)
						break
					var r_ok: bool = p.get_resource(ri) >= float(req)
					if composer != null:
						var rtex: Texture2D = composer.get_resource_icon(ri)
						if rtex != null:
							canvas.draw_texture_rect(rtex, Rect2(cx, wp.y + cy - 9.0, 11.0, 11.0), false, Color.WHITE if r_ok else Color(1.0, 0.72, 0.72, 0.85))
							cx += 13.0
					var r_col: Color = Color(0.86, 0.88, 0.94) if r_ok else Color(1.0, 0.45, 0.42)
					_texte_ombre(canvas, font, Vector2(cx, wp.y + cy), r_txt, HORIZONTAL_ALIGNMENT_LEFT, 48.0, 9, r_col)
					cx += font.get_string_size(r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 7.0
				if not any_cost:
					_texte_ombre(canvas, font, Vector2(cx, wp.y + cy), "Free" if en else "Gratuit", HORIZONTAL_ALIGNMENT_LEFT, 120.0, 9, Color(0.46, 0.88, 0.56))

			# Right-edge action hint on hover when buildable
			if is_hov and etat == 1:
				var tag_r := Rect2(row_r.end.x - 46.0, row_r.position.y + 8.0, 40.0, 17.0)
				_boite(canvas, tag_r, Color(0.32, 0.24, 0.10, 0.95), ThemeFactory.COL_GOLD, 3)
				_texte_ombre(canvas, font, tag_r.position + Vector2(0.0, 12.0), "Build" if en else "Placer", HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 9, Color(1.0, 0.94, 0.72))

		_draw_modern_scrollbar(canvas, wp, scroll_constructions, blist.size(), CONSTR_ROWS, _dragging_scrollbar_win == 8,
			CONSTR_SCROLL_UP_RECT, CONSTR_SCROLL_TRACK_RECT, CONSTR_SCROLL_DOWN_RECT, _constr_hover_part)

	# 5. Bottom footer: Demolish button + ready counter
	var can_demolish: bool = ij != null and ij.etat_bouton_construire(-1) == 1
	var dem_r := Rect2(wp + CONSTR_DEMOLISH_RECT.position, CONSTR_DEMOLISH_RECT.size)
	var dem_hov: bool = _constr_hover_part == "demolish"
	var dem_bg: Color = (Color(0.34, 0.13, 0.13, 0.96) if dem_hov else Color(0.24, 0.10, 0.10, 0.92)) if can_demolish else Color(0.08, 0.09, 0.13, 0.75)
	var dem_bd: Color = (ThemeFactory.COL_GOLD if dem_hov else Color(0.86, 0.34, 0.30, 0.85)) if can_demolish else Color(0.24, 0.26, 0.34, 0.60)
	var dem_fg: Color = (Color(1.0, 0.92, 0.86) if dem_hov else Color(0.98, 0.76, 0.72)) if can_demolish else Color(0.46, 0.48, 0.56, 0.78)
	_boite(canvas, dem_r, dem_bg, dem_bd, 4)
	_draw_cropped_build_icon(canvas, _tex_demolir, Rect2(dem_r.position + Vector2(6.0, 4.0), Vector2(18.0, 18.0)), Color.WHITE if can_demolish else Color(0.55, 0.55, 0.62, 0.42))
	_texte_ombre(canvas, font, dem_r.position + Vector2(28.0, 17.0), "Demolish" if en else "Démolir maison", HORIZONTAL_ALIGNMENT_LEFT, dem_r.size.x - 32.0, 10, dem_fg)

	var ready_txt: String = ("%d / %d ready" if en else "%d / %d dispo") % [buildable_total, GameDB.buildings_sorted.size()]
	_texte_ombre(canvas, font, wp + Vector2(170.0, 347.0 + CONSTR_DY), ready_txt, HORIZONTAL_ALIGNMENT_RIGHT, 136.0, 10, ThemeFactory.COL_GOLD if buildable_total > 0 else ThemeFactory.COL_TEXT_DIM)


## Afficher_InfosObjectifs: line i at y = 96 + 24 * i; every line but the
## last is struck through (done)
func _draw_win_objectives(canvas: CanvasItem, font: Font, wp: Vector2) -> void:
	if _tex_defaut != null: canvas.draw_texture(_tex_defaut, wp)
	_draw_chrome(canvas, font, wp, GameDB.tr_iface("TitreFenetreObjectifs", "Objectifs"))
	var n: int = sim.objectives.size()
	for i in range(1, n + 1):
		var y: float = 96.0 + 24.0 * float(i)
		canvas.draw_string(font, wp + Vector2(32.0, y + 12.0), sim.objectives[i - 1], HORIZONTAL_ALIGNMENT_LEFT, 260, 11, COL_INK)
		if i < n:
			canvas.draw_line(wp + Vector2(32.0, y + 8.0), wp + Vector2(32.0 + 260.0, y + 8.0), Color.BLACK, 1.0)


## A button of Boutons/Construire (its states are squares, one under the other)
static func _draw_build_button(canvas: CanvasItem, tex: Texture2D, pos: Vector2, row: int) -> void:
	if tex == null:
		return
	var cote: float = tex.get_width()
	var r: int = clampi(row, 0, maxi(1, int(tex.get_height() / cote)) - 1)
	canvas.draw_texture_rect_region(tex, Rect2(pos, Vector2(28.0, 28.0)), Rect2(0.0, r * cote, cote, cote))


static func _draw_sprite(canvas: CanvasItem, tex: Texture2D, pos: Vector2, col: int, row: int, w: int, h: int, alpha: float = 1.0) -> void:
	if tex == null:
		return
	var max_c: int = maxi(1, int(tex.get_width()) / w)
	var max_r: int = maxi(1, int(tex.get_height()) / h)
	var c: int = clampi(col, 0, max_c - 1)
	var r: int = clampi(row, 0, max_r - 1)
	canvas.draw_texture_rect_region(tex, Rect2(pos, Vector2(float(w), float(h))), Rect2(float(c * w), float(r * h), float(w), float(h)), Color(1, 1, 1, alpha))
