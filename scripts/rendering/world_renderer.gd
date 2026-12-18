class_name WorldRenderer
extends Node2D
## High-performance chunked terrain renderer, Y-sorted 2D world renderer,
## Camera2D controller, and mouse/keyboard world interaction handler.

signal right_clicked_world(screen_pos: Vector2, bouton_radial: int)

const CHUNK_TILES: int = 32  # 32 * 16 = 512px chunks

var sim: GameSimulation
var composer: AppearanceComposer = AppearanceComposer.new()
var camera: Camera2D

var follow_player: bool = true
var zoom_level: float = 1.0
var ij: InterfaceJoueur  # player input state (army selection, building placement)
const DEMI_CURSEUR: float = 12.0  # AffSouris.Largeur / 2 (24 px cursor)
const RECT_SELECTION_MIN: float = 16.0  # RectangleSelectionMinX / Y

var _terrain_chunks: Array[Dictionary] = []  # { "pos": Vector2, "tex": ImageTexture }
var _plaine_tex: Texture2D
var _res_tex: Texture2D
var _treasures_tex: Texture2D

var _water_anim_frame: int = 0
var _water_anim_dir: int = 1
var _water_anim_timer: float = 0.0

var _bouton_terrain: int = -1  # button pressed on the terrain
var _press_screen: Vector2 = Vector2.ZERO  # SourisTemp
var _selection_armee: bool = false  # SelectionArmee
var _box_start_world: Vector2 = Vector2.ZERO
var _box_cur_world: Vector2 = Vector2.ZERO
var _mouse_world: Vector2 = Vector2.ZERO


func _ready() -> void:
	camera = Camera2D.new()
	camera.enabled = true
	camera.zoom = Vector2(zoom_level, zoom_level)
	add_child(camera)
	_plaine_tex = composer.get_tex("Terrains/Plaine")
	_res_tex = composer.get_tex("Decors/Ressources")
	_treasures_tex = composer.get_tex("Decors/Tresors")


func bind_simulation(p_sim: GameSimulation) -> void:
	sim = p_sim
	_bouton_terrain = -1
	_bake_terrain_chunks()
	if camera != null and sim != null and sim.world.pixel_w > 0 and sim.world.pixel_h > 0:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = sim.world.pixel_w
		camera.limit_bottom = sim.world.pixel_h
		camera.limit_smoothed = false
	set_zoom_level(zoom_level)
	center_on_player()
	queue_redraw()


func get_min_zoom() -> float:
	if sim == null or sim.world.pixel_w <= 0 or sim.world.pixel_h <= 0:
		return 0.5
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	return maxf(0.5, maxf(vp_sz.x / float(sim.world.pixel_w), vp_sz.y / float(sim.world.pixel_h)))


func set_zoom_level(new_zoom: float) -> void:
	var min_z: float = get_min_zoom()
	zoom_level = clampf(new_zoom, min_z, maxf(3.0, min_z))
	if camera != null:
		camera.zoom = Vector2(zoom_level, zoom_level)
		camera.position = _clamp_cam_pos(camera.position)


func center_on_player() -> void:
	if sim == null or camera == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		camera.position = _clamp_cam_pos(Vector2(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5))


func pan_camera_to(world_pos: Vector2) -> void:
	follow_player = false
	if ij != null:
		ij.scrolling_auto = false
	camera.position = _clamp_cam_pos(world_pos)


func screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz == Vector2.ZERO:
		vp_sz = Vector2(1024.0, 768.0)
	return camera.position + (screen_pos - vp_sz * 0.5) / maxf(0.1, zoom_level)


func get_view_world_rect() -> Rect2:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	var world_sz: Vector2 = vp_sz / maxf(0.1, zoom_level)
	var cam_pos: Vector2 = camera.position if camera != null else Vector2.ZERO
	return Rect2(cam_pos - world_sz * 0.5, world_sz)


func _clamp_cam_pos(pos: Vector2) -> Vector2:
	if sim == null:
		return pos
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	var z: float = maxf(0.1, zoom_level)
	var half_w: float = (vp_sz.x * 0.5) / z
	var half_h: float = (vp_sz.y * 0.5) / z
	var pw: float = float(sim.world.pixel_w)
	var ph: float = float(sim.world.pixel_h)
	var cx: float = pw * 0.5 if pw <= half_w * 2.0 else clampf(pos.x, half_w, pw - half_w)
	var cy: float = ph * 0.5 if ph <= half_h * 2.0 else clampf(pos.y, half_h, ph - half_h)
	return Vector2(cx, cy)


func _bake_terrain_chunks() -> void:
	_terrain_chunks.clear()
	if sim == null:
		return
	var base_tex: Texture2D = composer.get_tex("Terrains/Plaine_opaque")
	var over_tex: Texture2D = composer.get_tex("Terrains/Plaine")
	if base_tex == null or over_tex == null:
		return
	var base_img: Image = base_tex.get_image()
	var over_img: Image = over_tex.get_image()
	if base_img == null or over_img == null:
		return
	if base_img.get_format() != Image.FORMAT_RGBA8:
		base_img.convert(Image.FORMAT_RGBA8)
	if over_img.get_format() != Image.FORMAT_RGBA8:
		over_img.convert(Image.FORMAT_RGBA8)

	var tw: int = sim.world.tile_w
	var th: int = sim.world.tile_h
	var w: int = sim.world.width
	var h: int = sim.world.height
	var max_row: int = maxi(0, base_img.get_height() / th - 1)
	var base_src := Rect2i(0, 0, tw, th)
	var n_anim_steps: int = clampi(GameDB.terrain_anim_steps, 1, 3)

	for cy in range(0, h, CHUNK_TILES):
		var ch_tiles_y: int = mini(CHUNK_TILES, h - cy)
		for cx in range(0, w, CHUNK_TILES):
			var ch_tiles_x: int = mini(CHUNK_TILES, w - cx)
			var has_anim: bool = false
			for ty in range(ch_tiles_y):
				var wy: int = cy + ty
				for tx in range(ch_tiles_x):
					var t_type: int = sim.world.terrain_type[wy * w + (cx + tx)]
					if t_type > 0 and t_type < GameDB.terrains.size() and bool(GameDB.terrains[t_type].get("animated", false)):
						has_anim = true
						break
				if has_anim:
					break

			var frame_count: int = n_anim_steps if has_anim else 1
			var frames: Array[ImageTexture] = []
			for af in range(frame_count):
				var c_img := Image.create(ch_tiles_x * tw, ch_tiles_y * th, false, Image.FORMAT_RGBA8)
				for ty in range(ch_tiles_y):
					var wy: int = cy + ty
					for tx in range(ch_tiles_x):
						var wx: int = cx + tx
						var idx: int = wy * w + wx
						var t_type: int = sim.world.terrain_type[idx]
						var t_app: int = sim.world.terrain_appearance[idx]
						var dst := Vector2i(tx * tw, ty * th)
						if t_type == 0:
							c_img.blit_rect(base_img, base_src, dst)
						elif t_type == 6:
							c_img.blit_rect(base_img, base_src, dst)
							var col_i: int = clampi(t_app, 0, 15)
							c_img.blend_rect(over_img, Rect2i(col_i * tw, 6 * th, tw, th), dst)
						else:
							var is_anim_t: bool = t_type < GameDB.terrains.size() and bool(GameDB.terrains[t_type].get("animated", false))
							var row_i: int = mini(t_type + (af if is_anim_t else 0), max_row)
							var col_i: int = clampi(t_app, 0, 15)
							c_img.blit_rect(base_img, Rect2i(col_i * tw, row_i * th, tw, th), dst)
				frames.append(ImageTexture.create_from_image(c_img))
			_terrain_chunks.append({
				"pos": Vector2(float(cx * tw), float(cy * th)),
				"size": Vector2(float(ch_tiles_x * tw), float(ch_tiles_y * th)),
				"frames": frames,
			})


func _process(delta: float) -> void:
	if sim == null:
		return
	# Water animation
	_water_anim_timer += delta
	if _water_anim_timer >= 0.35:
		_water_anim_timer = 0.0
		_water_anim_frame += _water_anim_dir
		if _water_anim_frame >= 2:
			_water_anim_dir = -1
		elif _water_anim_frame <= 0:
			_water_anim_dir = 1

	var min_z: float = get_min_zoom()
	if zoom_level < min_z:
		set_zoom_level(min_z)
	if ij != null:
		follow_player = ij.scrolling_auto
	if follow_player:
		var p: VendettaCharacter = sim.get_player()
		if p != null:
			var target: Vector2 = _clamp_cam_pos(Vector2(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5))
			camera.position = _clamp_cam_pos(camera.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0)))
	else:
		camera.position = _clamp_cam_pos(camera.position)

	queue_redraw()


## Terrain mouse handling of FrmMoteur2D.MoteurJeu. A press starts on the
## terrain (CliqueSurTerrain); with soldiers, moving 16 px while held turns it
## into a selection box (SelectionArmee, RectangleSelectionMinX/Y of
## Interface1024.ini); otherwise the release gives the order.
func handle_world_input(event: InputEvent) -> void:
	if sim == null or ij == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		_mouse_world = screen_to_world(mb.position)
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return
		if mb.pressed:
			_bouton_terrain = mb.button_index
			_press_screen = mb.position
			_box_start_world = _mouse_world
			_box_cur_world = _mouse_world
			_selection_armee = false
		elif _bouton_terrain == mb.button_index:
			_bouton_terrain = -1
			_relacher(mb.button_index == MOUSE_BUTTON_LEFT, mb.position,
				mb.ctrl_pressed, mb.shift_pressed, mb.alt_pressed)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_world = screen_to_world(mm.position)
		if _bouton_terrain >= 0:
			_box_cur_world = _mouse_world
			var p: VendettaCharacter = sim.get_player()
			_selection_armee = p.alive and p.soldiers_count > 0 and \
				(absf(mm.position.x - _press_screen.x) >= RECT_SELECTION_MIN or absf(mm.position.y - _press_screen.y) >= RECT_SELECTION_MIN)


func is_terrain_pressed() -> bool:
	return _bouton_terrain >= 0


func selection_en_cours() -> bool:
	return _selection_armee


func annuler_pression() -> void:
	_bouton_terrain = -1
	_selection_armee = false


func demi_curseur_monde() -> float:
	return DEMI_CURSEUR / maxf(0.1, zoom_level)


func _relacher(gauche: bool, pos: Vector2, ctrl: bool, shift: bool, alt: bool) -> void:
	var p: VendettaCharacter = sim.get_player()
	var w: Vector2 = screen_to_world(pos)
	if _selection_armee and p.alive and p.soldiers_count > 0:
		_selection_armee = false
		ij.selectionner_soldats(Rect2(_box_start_world, w - _box_start_world).abs(), shift, ctrl, gauche, not gauche, true)
		return
	_selection_armee = false
	var tc: Array = ij.calculer_curseur(w, demi_curseur_monde(), ctrl)
	var t: int = int(tc[0])
	var point := Rect2(w, Vector2.ZERO)
	if ij.armee_selectionnee and (t == 0 or (t > 3 and t < 12) or t == 16 or t == 17):
		if gauche:
			ij.clic_gauche_armee(w.x, w.y, ctrl)
		else:
			ij.clic_droit_armee(point, ctrl, shift)
		return
	if gauche:
		if t == 2:
			ij.placer_batiment(w, demi_curseur_monde(), ctrl, shift)
		elif t != 3:
			sim.cmd_interact_at(w.x, w.y, ctrl)
		return
	if p.alive:
		ij.selectionner_soldats(point, shift, ctrl, false, true, false)
	if ij.armee_selectionnee:
		return
	if p.has_selection():
		sim.cmd_perso_objet_deselectionne(p.id)
		if p.action == 206 or p.action == 207:
			sim.cmd_perso_arreter(p.id)
		return
	match t:
		0: right_clicked_world.emit(pos, 4)
		1: right_clicked_world.emit(pos, 1)
		2, 3: ij.no_batiment = -1
		4, 5, 6, 7, 8, 12: right_clicked_world.emit(pos, 0)
		9, 10, 11: sim.cmd_perso_ordonner_chargez(p.id, t - 9, int(tc[1]), ctrl, shift, alt)


## Cursor (TypeCurseur) and terrain tooltip for the mouse over the terrain
func compute_cursor_target(wpos: Vector2, ctrl_held: bool, _army_selected: bool = false) -> Dictionary:
	var out: Dictionary = {"cursor": 0, "target_id": -1, "tooltip": ""}
	if sim == null or ij == null:
		return out
	var tc: Array = ij.calculer_curseur(wpos, demi_curseur_monde(), ctrl_held)
	out["cursor"] = int(tc[0])
	out["target_id"] = int(tc[1])
	if bool(InterfaceJoueur.afficher_info_bulle_terrain):
		out["tooltip"] = ij.info_bulle_terrain(int(tc[0]), int(tc[1]))
	return out


var _police_degats_cache: Font


## FrmChargement.LblFontDegats / LblFontCritique: Arial, Weight 700
func _police_degats() -> Font:
	if _police_degats_cache == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Arial", "Liberation Sans", "Arimo", "Helvetica", "sans-serif"])
		sf.font_weight = 700
		_police_degats_cache = sf
	return _police_degats_cache


func _get_viewport_world_rect() -> Rect2:
	var vr: Rect2 = get_view_world_rect()
	return Rect2(vr.position - Vector2(128.0, 128.0), vr.size + Vector2(256.0, 256.0))


func _draw() -> void:
	if sim == null:
		return
	var view_rect: Rect2 = _get_viewport_world_rect()

	# 1. Baked terrain chunks
	for ch in _terrain_chunks:
		var cr := Rect2(ch["pos"], ch["size"])
		if view_rect.intersects(cr):
			var frames: Array = ch["frames"]
			draw_texture(frames[mini(_water_anim_frame, frames.size() - 1)], ch["pos"])

	# 2. Animated water tiles (when frame > 0)
	if _water_anim_frame > 0 and _plaine_tex != null:
		var tw: int = sim.world.tile_w
		var th: int = sim.world.tile_h
		var x0: int = clampi(int(view_rect.position.x) / tw, 0, sim.world.width - 1)
		var x1: int = clampi(int(view_rect.end.x) / tw, 0, sim.world.width - 1)
		var y0: int = clampi(int(view_rect.position.y) / th, 0, sim.world.height - 1)
		var y1: int = clampi(int(view_rect.end.y) / th, 0, sim.world.height - 1)
		var w_row: int = 11 + _water_anim_frame
		for ty in range(y0, y1 + 1):
			var row_off: int = ty * sim.world.width
			for tx in range(x0, x1 + 1):
				var idx: int = row_off + tx
				if sim.world.terrain_type[idx] == 11:
					var app: int = sim.world.terrain_appearance[idx]
					draw_texture_rect_region(_plaine_tex, Rect2(float(tx * tw), float(ty * th), float(tw), float(th)), Rect2(float(app * tw), float(w_row * th), float(tw), float(th)))

	# 3. Decors
	for dec in sim.decors:
		if not dec.active:
			continue
		var dd: Dictionary = GameDB.decors[dec.decor_type] if dec.decor_type >= 0 and dec.decor_type < GameDB.decors.size() else {}
		var dw: int = int(dd.get("width", 32))
		var dh: int = int(dd.get("height", 32))
		if not view_rect.intersects(Rect2(float(dec.x), float(dec.y), float(dw), float(dh))):
			continue
		var d_tex: Texture2D = composer.get_decor_tex(dec.decor_type)
		if d_tex != null:
			draw_texture_rect_region(d_tex, Rect2(float(dec.x), float(dec.y), float(dw), float(dh)), Rect2(float(dec.anim_frame * dw), 0.0, float(dw), float(dh)))

	# 4. Resource Nodes
	if _res_tex != null:
		for rn in sim.resources:
			if rn.qty <= 0.0:
				continue
			if not view_rect.intersects(Rect2(float(rn.x), float(rn.y), 32.0, 32.0)):
				continue
			draw_texture_rect_region(_res_tex, Rect2(float(rn.x), float(rn.y), 32.0, 32.0), Rect2(float(rn.appearance * 32), 0.0, 32.0, 32.0))

	# 5. Treasures
	if _treasures_tex != null:
		for tr in sim.treasures:
			if not tr.active or tr.is_empty():
				continue
			if not view_rect.intersects(Rect2(tr.x, tr.y, 26.0, 26.0)):
				continue
			var tier: int = tr.get_visual_tier()
			draw_texture_rect_region(_treasures_tex, Rect2(tr.x, tr.y, 26.0, 26.0), Rect2(float(tier * 26), 0.0, 26.0, 26.0))

	# 6. Collect visible Castles, Houses, Characters & Projectiles for Y-sorting
	var draw_list: Array[Dictionary] = []
	for cs in sim.castles:
		if cs.is_visible() and view_rect.intersects(Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height))):
			draw_list.append({"sort_y": float(cs.y + cs.height), "kind": 0, "obj": cs})
	for h in sim.houses:
		if h.is_visible() and view_rect.intersects(Rect2(float(h.x), float(h.y), float(h.width), float(h.height))):
			draw_list.append({"sort_y": float(h.y + h.height), "kind": 1, "obj": h})
	# Afficher_Persos: the dead are drawn (as ghosts) only for the local
	# player with AfficherFantomes, or for its fief with AfficherFantomesPNJ
	var fief_joueur: int = sim.characters[sim.no_perso].fief_id if sim.no_perso >= 0 and sim.no_perso < sim.characters.size() else -1
	for c in sim.characters:
		if c.is_projectile:
			continue
		var visible_or_ghost: bool = c.is_visible() \
			and (c.alive or (sim.nopersos.has(c.id) and GameSimulation.cfg_afficher_fantomes) \
				or (GameSimulation.cfg_afficher_fantomes_pnj and c.fief_id == fief_joueur)) \
			and (not c.is_summon or c.alive)
		if visible_or_ghost and view_rect.intersects(Rect2(c.x - 16.0, c.y - 16.0, float(c.width + 32), float(c.height + 32))):
			draw_list.append({"sort_y": c.y + float(c.height), "kind": 2, "obj": c})
	for pr in sim.projectiles:
		if pr.alive and view_rect.intersects(Rect2(pr.x, pr.y, float(pr.width), float(pr.height))):
			draw_list.append({"sort_y": pr.y + float(pr.height), "kind": 2, "obj": pr})

	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["sort_y"]) < float(b["sort_y"])
	)

	# 6b. Selection Box around Player's Occupied Building (Afficher_CadreSelection)
	var p: VendettaCharacter = sim.get_player()
	if p != null and not p.is_visible() and p.alive:
		var sel_col := Color(1.0, 1.0, 1.0, 0.9)
		if p.is_in_combat():
			sel_col = Color(1.0, 0.1, 0.1, 0.95)
		elif not p.is_idle():
			sel_col = Color(0.0, 0.15, 0.85, 0.95)
		if p.in_own_house or p.in_other_house:
			var hid: int = p.id if p.in_own_house else p.target_house_id
			var oh: VendettaBuilding = sim.get_house(hid)
			if oh != null and oh.is_visible():
				draw_rect(Rect2(float(oh.x), float(oh.y), float(oh.width), float(oh.height)), sel_col, false, 1.5)
		elif p.in_own_castle or p.in_other_castle:
			var cid: int = p.fief_id if p.in_own_castle else p.target_castle_id
			var ocs: VendettaBuilding = sim.get_castle(cid)
			if ocs != null and ocs.is_visible():
				draw_rect(Rect2(float(ocs.x), float(ocs.y), float(ocs.width), float(ocs.height)), sel_col, false, 1.5)

	var font: Font = ThemeDB.fallback_font

	for item in draw_list:
		var kind: int = int(item["kind"])
		if kind == 0:
			_draw_castle(item["obj"], font)
		elif kind == 1:
			_draw_house(item["obj"], font)
		else:
			_draw_character_entity(item["obj"], p, font)

	# 6c. Afficher_Etat_Travail (white progress bar above active player or occupied building)
	if p != null:
		_draw_player_work_bar(p)

	# 7. Visual Effects
	for ve in sim.effects:
		if not ve.active:
			continue
		var etex: Texture2D = composer.get_effect_tex(ve.effect_idx)
		if etex != null:
			var ed: Dictionary = GameDB.effects[ve.effect_idx]
			var ew: int = int(ed.get("width", 48))
			var eh: int = int(ed.get("height", 48))
			draw_texture_rect_region(etex, Rect2(ve.x, ve.y, float(ew), float(eh)), Rect2(float(ve.step * ew), 0.0, float(ew), float(eh)))

	# 8. Floating Combat/Gold Text
	# AffDegat.Afficher_Degats: Arial bold at TailleNormale / TailleCritique
	# points, drawn from the top-left (X already holds the centring); a text
	# whose origin is not strictly inside the view is skipped
	if bool(GameSimulation.cfg_degats.get("afficher", true)):  # AffDegat.AfficherDegats
		var ecran: Rect2 = get_view_world_rect()
		var couleurs: Array = GameSimulation.cfg_degats.get("couleurs", [Color.RED, Color.BLUE, Color.YELLOW])
		var police: Font = _police_degats()
		for ft in sim.floating_texts:
			var x: float = float(ft["x"])
			var y: float = float(ft["y"])
			if not (x > ecran.position.x and x < ecran.end.x and y > ecran.position.y and y < ecran.end.y):
				continue
			var pt: int = int(GameSimulation.cfg_degats.get("taille_critique" if bool(ft.get("critical", false)) else "taille_normale", 8))
			var px: int = roundi(float(pt) * 96.0 / 72.0)
			draw_string(police, Vector2(x, y + police.get_ascent(px)), str(ft["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px,
				couleurs[clampi(int(ft.get("color_type", 0)), 0, couleurs.size() - 1)])

	# 9. Build placement (Afficher_Surface_A_Batir)
	if ij != null and ij.no_batiment >= 0 and p != null and p.alive:
		var bt: int = ij.no_batiment
		var bd: Dictionary = GameDB.buildings[bt]
		var bw: int = int(bd.get("width", 64))
		var bh: int = int(bd.get("height", 64))
		var bpos: Vector2i = ij.position_batiment(_mouse_world, demi_curseur_monde())
		var valid: bool = ij.emplacement_valide(_mouse_world, demi_curseur_monde())
		var btex: Texture2D = composer.get_building_tex(bt)
		var tint := Color(0.3, 1.0, 0.3, 0.65) if valid else Color(1.0, 0.25, 0.25, 0.65)
		if btex != null:
			var stages: int = int(bd.get("build_stages", 5))
			draw_texture_rect_region(btex, Rect2(float(bpos.x), float(bpos.y), float(bw), float(bh)), Rect2(0.0, float(stages * bh), float(bw), float(bh)), tint)
		draw_rect(Rect2(float(bpos.x), float(bpos.y), float(bw), float(bh)), tint, false, 2.0)

	# 10. Selection box (Afficher_CadreSelection_Soldats: white = left, red = right)
	if _bouton_terrain >= 0 and p != null and p.alive and p.soldiers_count > 0:
		var box := Rect2(_box_start_world, _box_cur_world - _box_start_world).abs()
		draw_rect(box, Color.WHITE if _bouton_terrain == MOUSE_BUTTON_LEFT else Color.RED, false, 1.0)

	# 11. AffTemps.Afficher: the period's image tiled over the world
	if bool(GameSimulation.cfg_temps.get("afficher", false)):
		dessiner_temps(self, sim.temp_en_cours, view_rect)

	# 12. Afficher_Commentaires (after the time overlay): white text at the
	# character + (DecalageX, DecalageY), living characters with the anchor
	# strictly inside the screen
	if GameSimulation.cfg_commentaires_afficher:
		for c in sim.characters:
			if c.speech_text != "" and c.alive:
				var ancre := Vector2(c.x, c.y) + GameSimulation.cfg_commentaires_decalage
				if ancre.x > view_rect.position.x and ancre.x < view_rect.end.x and ancre.y > view_rect.position.y and ancre.y < view_rect.end.y:
					VendettaMessages.afficher_texte(self, font, ancre, c.speech_text, GameSimulation.cfg_commentaires_couleur)


func _draw_castle(cs: VendettaBuilding, font: Font) -> void:
	var ctex: Texture2D = composer.get_castle_tex(cs.building_type)
	var fief: Fief = sim.fiefs[cs.fief_id]
	var state: int = fief.age if cs.building_type == 0 else 0
	if ctex != null:
		var max_rows: int = maxi(1, int(ctex.get_height()) / maxi(1, cs.height))
		state = clampi(state, 0, max_rows - 1)
		draw_texture_rect_region(ctex, Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)), Rect2(0.0, float(state * cs.height), float(cs.width), float(cs.height)))
	if cs.hp < float(cs.max_hp):
		_draw_hp_bar(float(cs.x), float(cs.y + cs.height + 2), float(cs.width), 5.0, cs.hp, float(cs.max_hp))
	if fief.changing_age and fief.age_timer_max > 0.0:
		var prog: float = 1.0 - (fief.age_timer / fief.age_timer_max)
		draw_rect(Rect2(float(cs.x + cs.width + 2), float(cs.y), 5.0, float(cs.height)), Color(0.1, 0.1, 0.1, 0.8), true)
		draw_rect(Rect2(float(cs.x + cs.width + 2), float(cs.y) + float(cs.height) * (1.0 - prog), 5.0, float(cs.height) * prog), Color(0.95, 0.85, 0.25), true)
	draw_string(font, Vector2(float(cs.x), float(cs.y - 4)), fief.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.65))


func _draw_house(h: VendettaBuilding, _font: Font) -> void:
	var btex: Texture2D = composer.get_building_tex(h.building_type)
	if btex != null:
		var state: int = h.get_visual_state()
		var max_rows: int = maxi(1, int(btex.get_height()) / maxi(1, h.height))
		state = clampi(state, 0, max_rows - 1)
		draw_texture_rect_region(btex, Rect2(float(h.x), float(h.y), float(h.width), float(h.height)), Rect2(float(h.anim_frame * h.width), float(state * h.height), float(h.width), float(h.height)))
	if h.effective_hp() < float(h.max_hp):
		_draw_hp_bar(float(h.x), float(h.y + h.height + 1), float(h.width), 4.0, h.effective_hp(), float(h.max_hp))


func _draw_character_entity(c: VendettaCharacter, player: VendettaCharacter, font: Font) -> void:
	var feet := Vector2(c.x + float(c.width) * 0.5, c.y + float(c.height) - 3.0)
	if c.is_player:
		var pcol := Color(1.0, 1.0, 1.0, 0.9)  # Idle = White
		if c.is_in_combat():
			pcol = Color(1.0, 0.1, 0.1, 0.95)  # Combat = Red
		elif not c.is_idle():
			pcol = Color(0.0, 0.15, 0.85, 0.95)  # Moving/Working = Blue
		draw_arc(feet, 11.0, 0.0, TAU, 20, pcol, 1.5)
	elif ij != null and ij.armee_selectionnee and ij.soldats_selectionnes.has(c.id):
		draw_arc(feet, 10.0, 0.0, TAU, 20, Color(0.2, 0.9, 1.0, 0.9), 1.5)
	elif player != null and player.action == VendettaCharacter.ACTION_ATTACK_CHAR and player.target_char_id == c.id:
		draw_arc(feet, 11.0, 0.0, TAU, 20, Color(1.0, 0.2, 0.2, 0.9), 1.5)

	var water_clip: int = 0
	if not c.effective_flying() and c.alive:
		var w_off: Vector2i = sim.world.water_offset_at(c.x + float(c.width) * 0.5, c.y + float(c.height) - 6.0)
		water_clip = w_off.y

	var alpha: float = 1.0 if c.alive else 0.45
	composer.draw_character(self, c, Vector2(c.x, c.y), alpha, water_clip)

	# 3 compact bars BELOW character when < max (HP green/red, Attack red, Defense blue)
	if c.alive and not c.is_projectile:
		var by_off: float = c.y + float(c.height) + 1.0
		if c.hp < float(c.bonus_max_hp):
			_draw_hp_bar(c.x, by_off, float(c.width), 3.0, c.hp, float(c.bonus_max_hp))
			by_off += 4.0
		if c.attack < float(c.bonus_max_attack):
			_draw_hp_bar(c.x, by_off, float(c.width), 3.0, c.attack, float(c.bonus_max_attack), Color(0.95, 0.1, 0.1))
			by_off += 4.0
		if c.defense < float(c.bonus_max_defense):
			_draw_hp_bar(c.x, by_off, float(c.width), 3.0, c.defense, float(c.bonus_max_defense), Color(0.15, 0.45, 1.0))
	elif not c.alive and c.action == VendettaCharacter.ACTION_RESURRECT:
		_draw_hp_bar(c.x, c.y - 6.0, float(c.width), 3.0, 100.0 - c.resurrection_timer, 100.0, Color(0.95, 0.95, 1.0))



func _draw_hp_bar(bx: float, by: float, bw: float, bh: float, cur: float, max_v: float, fill_col: Color = Color.TRANSPARENT) -> void:
	var ratio: float = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
	var col: Color = fill_col
	if fill_col == Color.TRANSPARENT:
		if ratio > 0.5: col = Color(0.2, 0.85, 0.25)
		elif ratio > 0.25: col = Color(0.95, 0.6, 0.1)
		elif ratio > 0.1: col = Color(0.95, 0.2, 0.2)
		else: col = Color(0.55, 0.05, 0.05)
	draw_rect(Rect2(bx, by, bw, bh), Color(0.08, 0.08, 0.08, 0.85), true)
	draw_rect(Rect2(bx, by, bw * ratio, bh), col, true)


func _draw_vertical_bar(bx: float, by: float, bw: float, bh: float, cur: float, max_v: float, fill_col: Color) -> void:
	var ratio: float = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
	draw_rect(Rect2(bx, by, bw, bh), Color(0.08, 0.08, 0.08, 0.85), true)
	var fill_h: float = bh * ratio
	draw_rect(Rect2(bx, by + bh - fill_h, bw, fill_h), fill_col, true)


func _draw_player_work_bar(p: VendettaCharacter) -> void:
	if p.in_own_castle and not p.alive:
		if p.resurrection_lives != 0:
			var cs: VendettaBuilding = sim.get_castle(p.fief_id)
			if cs != null and cs.is_visible():
				_draw_hp_bar(float(cs.x), float(cs.y) - 5.0, float(cs.width), 5.0, 100.0 - p.resurrection_timer, 100.0, Color(1.0, 1.0, 1.0))
		return

	var h: VendettaBuilding = sim.houses[p.id]
	if p.current_resource >= 0:
		var r: int = p.current_resource
		match p.action:
			2:
				_draw_hp_bar(p.x, p.y - 5.0, float(p.width), 5.0, p.get_ressource(r), p.get_max_ressources(r), Color.WHITE)
			102:
				_draw_hp_bar(float(h.x), float(h.y) - 5.0, float(h.width), 5.0, p.get_ressource(r), p.get_max_ressources(r), Color.WHITE)
				var mp: int = int(VB.res(r).get("raw_material", -1))
				if mp >= 0:
					_draw_vertical_bar(float(h.x) - 5.0, float(h.y), 5.0, float(h.height), p.get_ressource(mp), p.get_max_ressources(mp), Color.WHITE)
	elif p.action == 500:
		var co: Array = VB.bat(h.building_type).get("crafted_objects", [])
		var oi: int = int(co[p.craft_idx]) if p.craft_idx >= 0 and p.craft_idx < co.size() else -1
		_draw_hp_bar(float(h.x), float(h.y) - 5.0, float(h.width), 5.0, p.craft_progress, float(VB.of(oi, "craft_duration", 1)), Color.WHITE)
	if p.in_own_house and h.max_stock > 0.0:
		_draw_vertical_bar(float(h.x + h.width), float(h.y), 5.0, float(h.height), h.get_stock(), h.max_stock, Color.WHITE)


## AffTemps.Afficher: tiles of Largeur x Hauteur anchored to the world, so
## the pattern scrolls with the terrain; nothing when the period has no image
func dessiner_temps(canvas: CanvasItem, indice: int, zone: Rect2) -> void:
	var liste: Array = GameSimulation.cfg_temps.get("temps", [])
	if indice < 0 or indice >= liste.size() or not bool(liste[indice]["afficher"]):
		return
	var tex: Texture2D = composer.get_tex("Temps/" + str(liste[indice]["image"]))
	if tex == null:
		return
	var l: float = float(GameSimulation.cfg_temps.get("largeur", 512))
	var h: float = float(GameSimulation.cfg_temps.get("hauteur", 512))
	var x: float = floorf(zone.position.x / l) * l
	while x < zone.end.x:
		var y: float = floorf(zone.position.y / h) * h
		while y < zone.end.y:
			canvas.draw_texture_rect(tex, Rect2(x, y, l, h), false)
			y += h
		x += l
