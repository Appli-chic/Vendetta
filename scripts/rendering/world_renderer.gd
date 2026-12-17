class_name WorldRenderer
extends Node2D
## High-performance chunked terrain renderer, Y-sorted 2D world renderer,
## Camera2D controller, and mouse/keyboard world interaction handler.

signal selection_changed(selected_ids: Array[int])
signal build_placed(b_type: int, wx: int, wy: int)
signal build_cancelled()
signal hover_info_changed(info_text: String)
signal right_clicked_world(screen_pos: Vector2, world_pos: Vector2)

const CHUNK_TILES: int = 32  # 32 * 16 = 512px chunks

var sim: GameSimulation
var composer: AppearanceComposer = AppearanceComposer.new()
var camera: Camera2D

var follow_player: bool = true
var zoom_level: float = 1.0
var selected_soldier_ids: Array[int] = []
var pending_build_type: int = -1

var _terrain_chunks: Array[Dictionary] = []  # { "pos": Vector2, "tex": ImageTexture }
var _plaine_tex: Texture2D
var _res_tex: Texture2D
var _treasures_tex: Texture2D

var _water_anim_frame: int = 0
var _water_anim_dir: int = 1
var _water_anim_timer: float = 0.0

var _is_dragging_cam: bool = false
var _rmb_down_pos: Vector2 = Vector2.ZERO
var _is_box_selecting: bool = false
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
	selected_soldier_ids.clear()
	pending_build_type = -1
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

	# Keyboard camera / player movement
	var move_vec := Vector2.ZERO
	if Input.is_action_pressed("move_up"): move_vec.y -= 1.0
	if Input.is_action_pressed("move_down"): move_vec.y += 1.0
	if Input.is_action_pressed("move_left"): move_vec.x -= 1.0
	if Input.is_action_pressed("move_right"): move_vec.x += 1.0
	if move_vec != Vector2.ZERO:
		var p: VendettaCharacter = sim.get_player()
		if p != null and pending_build_type < 0:
			var target_p := Vector2(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5) + move_vec.normalized() * 40.0
			p.is_ai = false
			p.go_to(clampf(target_p.x - float(p.width) * 0.5, 0.0, float(sim.world.pixel_w - p.width)), clampf(target_p.y - float(p.height) * 0.5, 0.0, float(sim.world.pixel_h - p.height)))

	var min_z: float = get_min_zoom()
	if zoom_level < min_z:
		set_zoom_level(min_z)
	if follow_player:
		var p: VendettaCharacter = sim.get_player()
		if p != null:
			var target: Vector2 = _clamp_cam_pos(Vector2(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5))
			camera.position = _clamp_cam_pos(camera.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0)))
	else:
		camera.position = _clamp_cam_pos(camera.position)

	queue_redraw()


func handle_world_input(event: InputEvent) -> void:
	if sim == null:
		return
	var vp_mouse: Vector2 = screen_to_world((event as InputEventMouse).position) if event is InputEventMouse else get_local_mouse_position()
	_mouse_world = vp_mouse

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom_level(zoom_level * 1.15)
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom_level(zoom_level / 1.15)
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if pending_build_type >= 0:
					var bd: Dictionary = GameDB.buildings[pending_build_type]
					var bw: int = int(bd.get("width", 64))
					var bh: int = int(bd.get("height", 64))
					var bx: int = int(_mouse_world.x - float(bw) * 0.5)
					var by: int = int(_mouse_world.y - float(bh) * 0.5)
					if sim.can_place_building(bx, by, bw, bh):
						var bt: int = pending_build_type
						if not (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT)):
							pending_build_type = -1
						build_placed.emit(bt, bx, by)
					return
				_is_box_selecting = true
				_box_start_world = _mouse_world
				_box_cur_world = _mouse_world
			else:
				if _is_box_selecting:
					_is_box_selecting = false
					var rect := Rect2(_box_start_world, _box_cur_world - _box_start_world).abs()
					if rect.size.x >= 14.0 and rect.size.y >= 14.0:
						_select_soldiers_in_rect(rect, Input.is_key_pressed(KEY_SHIFT))
					else:
						_on_left_click_world(_mouse_world)

		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if pending_build_type >= 0:
					pending_build_type = -1
					build_cancelled.emit()
					return
				_rmb_down_pos = mb.position
				_is_dragging_cam = true
			else:
				_is_dragging_cam = false
				if mb.position.distance_to(_rmb_down_pos) < 6.0:
					_on_right_click_world(_mouse_world)

		elif mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed:
			var p: VendettaCharacter = sim.get_player()
			if p != null and p.projectile_race >= 0:
				p.target_ground_x = _mouse_world.x
				p.target_ground_y = _mouse_world.y
				p.action = VendettaCharacter.ACTION_ATTACK_GROUND

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _is_dragging_cam and mm.position.distance_to(_rmb_down_pos) >= 6.0:
			follow_player = false
			camera.position = _clamp_cam_pos(camera.position - mm.relative / zoom_level)
		elif _is_box_selecting:
			_box_cur_world = _mouse_world
		_update_hover_info(_mouse_world)


func _on_left_click_world(wpos: Vector2) -> void:
	if not selected_soldier_ids.is_empty():
		var limit: int = 0
		if Input.is_key_pressed(KEY_CTRL) and Input.is_key_pressed(KEY_SHIFT):
			limit = 10
		elif Input.is_key_pressed(KEY_SHIFT):
			limit = 5
		elif Input.is_key_pressed(KEY_CTRL):
			limit = 1
		var p: VendettaCharacter = sim.get_player()
		var p_team: int = p.team_id if p != null else 1
		for c in sim.characters:
			if c.is_attackable() and Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(wpos):
				if c.team_id != p_team:
					sim.cmd_army_order(selected_soldier_ids, 1, c.id, wpos.x, wpos.y, limit)
				else:
					sim.cmd_army_order(selected_soldier_ids, 4, c.id, wpos.x, wpos.y, limit)
				return
		for cs in sim.castles:
			if cs.is_visible() and cs.team_id != p_team and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(wpos):
				sim.cmd_army_order(selected_soldier_ids, 3, cs.fief_id, wpos.x, wpos.y, limit)
				return
		for h in sim.houses:
			if h.is_visible() and h.team_id != p_team and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(wpos):
				sim.cmd_army_order(selected_soldier_ids, 2, h.id, wpos.x, wpos.y, limit)
				return
		sim.cmd_army_order(selected_soldier_ids, 0, -1, wpos.x, wpos.y, limit)
		return

	sim.cmd_interact_at(wpos.x, wpos.y, Input.is_key_pressed(KEY_CTRL))


func _on_right_click_world(wpos: Vector2) -> void:
	# Right-click handles army toggle/clear OR emits right_clicked_world for charge/radial/deselect
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return
	for c in sim.characters:
		if c.is_summon and c.master_id == p.id and c.alive and Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(wpos):
			if selected_soldier_ids.has(c.id):
				selected_soldier_ids.erase(c.id)
			else:
				selected_soldier_ids.append(c.id)
			selection_changed.emit(selected_soldier_ids)
			return
	if not selected_soldier_ids.is_empty():
		selected_soldier_ids.clear()
		selection_changed.emit(selected_soldier_ids)
		return
	right_clicked_world.emit(_rmb_down_pos, wpos)


func _select_soldiers_in_rect(rect: Rect2, additive: bool) -> void:
	var p: VendettaCharacter = sim.get_player()
	var mid: int = p.id if p != null else 0
	if not additive:
		selected_soldier_ids.clear()
	for c in sim.characters:
		if c.is_summon and c.master_id == mid and c.alive:
			if rect.intersects(Rect2(c.x, c.y, float(c.width), float(c.height))):
				if not selected_soldier_ids.has(c.id):
					selected_soldier_ids.append(c.id)
	selection_changed.emit(selected_soldier_ids)


func select_all_soldiers() -> void:
	var p: VendettaCharacter = sim.get_player()
	var mid: int = p.id if p != null else 0
	selected_soldier_ids.clear()
	for c in sim.characters:
		if c.is_summon and c.master_id == mid and c.alive:
			selected_soldier_ids.append(c.id)
	selection_changed.emit(selected_soldier_ids)


func invert_soldier_selection() -> void:
	var p: VendettaCharacter = sim.get_player()
	var mid: int = p.id if p != null else 0
	var new_sel: Array[int] = []
	for c in sim.characters:
		if c.is_summon and c.master_id == mid and c.alive and not selected_soldier_ids.has(c.id):
			new_sel.append(c.id)
	selected_soldier_ids = new_sel
	selection_changed.emit(selected_soldier_ids)


func compute_cursor_target(wpos: Vector2, ctrl_held: bool, army_selected: bool) -> Dictionary:
	## Exact port of ModIA.Obstacle / ObstacleAmi / ObstacleMort + FrmMoteur2D tooltip formatting.
	var out: Dictionary = {"cursor": 0, "target_id": -1, "tooltip": ""}
	if sim == null:
		return out
	var p: VendettaCharacter = sim.get_player()
	if p == null:
		return out

	if pending_build_type >= 0 and pending_build_type < GameDB.buildings.size():
		var bd: Dictionary = GameDB.buildings[pending_build_type]
		var bw: int = int(bd.get("width", 64))
		var bh: int = int(bd.get("height", 64))
		var bx: int = int(wpos.x - float(bw) * 0.5)
		var by: int = int(wpos.y - float(bh) * 0.5)
		out["cursor"] = 2 if sim.can_place_building(bx, by, bw, bh) else 3
		return out

	if not p.alive:
		for cs in sim.castles:
			if cs.is_visible() and cs.fief_id == p.fief_id and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(wpos):
				var f: Fief = sim.fiefs[cs.fief_id]
				out["cursor"] = 6
				out["target_id"] = cs.fief_id
				out["tooltip"] = str(GameDB.peoples[f.people_idx].get("castle_name", f.name))
				return out
		for h in sim.houses:
			if h.is_visible() and h.built and h.team_id == p.team_id and h.service_type == 1 and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(wpos):
				out["cursor"] = 5 if h.owner_id == p.id else 12
				out["target_id"] = h.id
				out["tooltip"] = str(GameDB.buildings[h.building_type].get("name", ""))
				return out
		for dec in sim.decors:
			if dec.active and not dec.name.is_empty():
				var dd: Dictionary = GameDB.decors[dec.decor_type] if dec.decor_type >= 0 and dec.decor_type < GameDB.decors.size() else {}
				var dw: float = float(dd.get("width", 32))
				var dh: float = float(dd.get("height", 32))
				if Rect2(float(dec.x), float(dec.y), dw, dh).has_point(wpos):
					out["cursor"] = 16
					out["tooltip"] = dec.name
					return out
		return out

	# Carrying cursor selection (ObjetSelectionne / Gold / Resources) -> ObstacleAmi
	if p.has_selection():
		for c in sim.characters:
			if c.id != p.id and c.is_attackable() and c.team_id == p.team_id and Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(wpos):
				var can_give: bool = (not p.selected_resources.is_empty()) or p.selected_gold > 0.0 or (p.selected_obj_idx >= 0 and not bool(GameDB.objects[p.selected_obj_idx].get("inseparable", false)))
				if can_give:
					out["cursor"] = 14
					out["target_id"] = c.id
					out["tooltip"] = c.name
					return out
		for h in sim.houses:
			if h.is_visible() and h.owner_id != p.id and h.team_id == p.team_id and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(wpos):
				if h.is_market and h.built:
					out["cursor"] = 6
					out["target_id"] = h.id
					out["tooltip"] = GameDB.tr_ui("EtiquetteObjetVente", "Vendre")
					return out
				out["cursor"] = 14
				out["target_id"] = h.id
				out["tooltip"] = str(GameDB.buildings[h.building_type].get("name", ""))
				return out
		for cs in sim.castles:
			if cs.is_visible() and cs.team_id == p.team_id and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(wpos):
				out["cursor"] = 6 if cs.fief_id == p.fief_id else 8
				out["target_id"] = cs.fief_id
				out["tooltip"] = GameDB.tr_ui("EtiquetteObjetVente", "Vendre")
				return out
		return out

	# Standard Obstacle scan: Enemy Char (9) -> Treasure (13) -> Castle (6/8/11) -> House (4/5/7/10/12) -> Resource (1) -> Army Guard (17)
	for c in sim.characters:
		if c.id != p.id and c.is_attackable() and Rect2(c.x - 4, c.y - 4, float(c.width + 8), float(c.height + 8)).has_point(wpos):
			if c.team_id != p.team_id:
				var tip: String = "&%s" % c.name
				for te in c.temp_effects:
					var oi: int = int(te["obj_idx"])
					if oi >= 0 and oi < GameDB.objects.size():
						var enm: String = str(GameDB.objects[oi]["effect_name_f"] if c.female else GameDB.objects[oi]["effect_name_m"])
						tip += "\n&(%s)" % enm
				out["cursor"] = 9
				out["target_id"] = c.id
				out["tooltip"] = tip
				return out
			elif army_selected:
				out["cursor"] = 17
				out["target_id"] = c.id
				out["tooltip"] = c.name
				return out

	for tr in sim.treasures:
		if tr.active and not tr.is_empty() and Rect2(tr.x - 4, tr.y - 4, float(tr.width + 8), float(tr.height + 8)).has_point(wpos):
			out["cursor"] = 13
			out["target_id"] = tr.id
			out["tooltip"] = GameDB.tr_ui("EtiquetteTresor", "Trésor")
			return out

	for cs in sim.castles:
		if cs.is_visible() and Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)).has_point(wpos):
			var f: Fief = sim.fiefs[cs.fief_id]
			var cname: String = str(GameDB.peoples[f.people_idx].get("castle_name", f.name))
			if cs.team_id == p.team_id:
				out["cursor"] = 6 if cs.fief_id == p.fief_id else 8
				out["tooltip"] = cname
			else:
				out["cursor"] = 11
				out["tooltip"] = "&" + cname
			out["target_id"] = cs.fief_id
			return out

	for h in sim.houses:
		if h.is_visible() and Rect2(float(h.x), float(h.y), float(h.width), float(h.height)).has_point(wpos):
			var bd: Dictionary = GameDB.buildings[h.building_type]
			var bname: String = str(bd.get("name", ""))
			var owner_c: VendettaCharacter = sim.get_character(h.owner_id)
			var oname: String = owner_c.name if owner_c != null else ""
			if h.team_id == p.team_id:
				if h.owner_id == p.id:
					out["cursor"] = 5 if (h.built and (h.hp >= float(h.max_hp) or ctrl_held)) else 4
				elif h.hp < float(h.max_hp) and ctrl_held:
					out["cursor"] = 4
				elif h.service_type == 1:
					out["cursor"] = 12
				else:
					out["cursor"] = 7
				out["tooltip"] = "%s (%s)" % [bname, oname] if not oname.is_empty() else bname
			else:
				out["cursor"] = 10
				var abandoned: String = ""
				if owner_c != null and not owner_c.alive:
					abandoned = "\n&" + GameDB.tr_ui("EtiquetteAbandonneF" if bool(bd.get("female", false)) else "EtiquetteAbandonneM", "(Abandonné)")
				out["tooltip"] = "&%s%s" % [bname, abandoned]
			out["target_id"] = h.id
			return out

	for rn in sim.resources:
		if rn.qty > 0.0 and Rect2(float(rn.x), float(rn.y), float(rn.width), float(rn.height)).has_point(wpos):
			out["cursor"] = 1
			out["target_id"] = rn.id
			out["tooltip"] = "%s (%d)" % [rn.name, int(ceil(rn.qty))]
			return out

	return out


func _update_hover_info(wpos: Vector2) -> void:
	var res: Dictionary = compute_cursor_target(wpos, Input.is_key_pressed(KEY_CTRL), not selected_soldier_ids.is_empty())
	hover_info_changed.emit(str(res.get("tooltip", "")))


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
	for c in sim.characters:
		var visible_or_ghost: bool = c.is_visible() or (not c.alive and c.is_player) or (not c.alive and not c.in_own_castle)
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
	if bool(SaveManager.settings.get("show_damage_numbers", true)):
		for ft in sim.floating_texts:
			var col := Color(1.0, 0.25, 0.25)
			match int(ft.get("color_type", 0)):
				1: col = Color(0.3, 0.85, 1.0)
				2: col = Color(1.0, 0.9, 0.2)
				3: col = Color(0.95, 0.95, 0.95)
			var sz: int = 13 if bool(ft.get("critical", false)) else 11
			draw_string(font, Vector2(float(ft["x"]) - 10.0, float(ft["y"])), str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, sz, col)

	# 9. Build Placement Ghost
	if pending_build_type >= 0 and pending_build_type < GameDB.buildings.size():
		var bd: Dictionary = GameDB.buildings[pending_build_type]
		var bw: int = int(bd.get("width", 64))
		var bh: int = int(bd.get("height", 64))
		var bx: int = int(_mouse_world.x - float(bw) * 0.5)
		var by: int = int(_mouse_world.y - float(bh) * 0.5)
		var valid: bool = sim.can_place_building(bx, by, bw, bh)
		var btex: Texture2D = composer.get_building_tex(pending_build_type)
		var tint := Color(0.3, 1.0, 0.3, 0.65) if valid else Color(1.0, 0.25, 0.25, 0.65)
		if btex != null:
			var stages: int = int(bd.get("build_stages", 5))
			draw_texture_rect_region(btex, Rect2(float(bx), float(by), float(bw), float(bh)), Rect2(0.0, float(stages * bh), float(bw), float(bh)), tint)
		draw_rect(Rect2(float(bx), float(by), float(bw), float(bh)), tint, false, 2.0)

	# 10. Drag selection box
	if _is_box_selecting:
		var box := Rect2(_box_start_world, _box_cur_world - _box_start_world).abs()
		if box.size.x >= 4.0 and box.size.y >= 4.0:
			draw_rect(box, Color(0.2, 0.9, 1.0, 0.15), true)
			draw_rect(box, Color(0.2, 0.9, 1.0, 0.9), false, 1.5)

	# 11. Day/Night ambient overlay
	if sim.day_night_enabled:
		var night_alpha: float = _compute_day_night_alpha(sim.day_hour)
		if night_alpha > 0.01:
			draw_rect(view_rect, Color(0.04, 0.06, 0.18, night_alpha), true)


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
	elif selected_soldier_ids.has(c.id):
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

	if not c.speech_text.is_empty():
		var lines: PackedStringArray = c.speech_text.split("\n")
		var bx: float = c.x - 30.0
		var by: float = c.y - 16.0 - float(lines.size() * 13)
		var max_len: int = 0
		for ln in lines: max_len = maxi(max_len, ln.length())
		var bw: float = maxf(60.0, float(max_len) * 6.5 + 12.0)
		var bh: float = float(lines.size() * 13 + 8)
		draw_rect(Rect2(bx, by, bw, bh), Color(0.08, 0.09, 0.14, 0.88), true)
		draw_rect(Rect2(bx, by, bw, bh), Color(0.85, 0.72, 0.35, 0.9), false, 1.0)
		for li in range(lines.size()):
			draw_string(font, Vector2(bx + 6.0, by + 13.0 + float(li * 13)), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.98, 0.9))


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

	var h: VendettaBuilding = sim.get_house(p.id) if p.in_own_house else null
	if p.action == VendettaCharacter.ACTION_GATHER and not p.moving and p.current_resource_gathering >= 0:
		var ratio_g: float = clampf(p.get_resource(p.current_resource_gathering) / maxf(1.0, p.max_resources()), 0.0, 1.0)
		_draw_hp_bar(p.x, p.y - 5.0, float(p.width), 5.0, ratio_g, 1.0, Color(1.0, 1.0, 1.0))
	elif p.action == VendettaCharacter.ACTION_WORK and p.in_own_house and p.current_resource_gathering >= 0 and h != null and h.is_visible():
		var r_idx: int = p.current_resource_gathering
		var ratio_w: float = clampf(p.get_resource(r_idx) / maxf(1.0, p.max_resources()), 0.0, 1.0)
		_draw_hp_bar(float(h.x), float(h.y) - 5.0, float(h.width), 5.0, ratio_w, 1.0, Color(1.0, 1.0, 1.0))
		if r_idx < GameDB.resources.size():
			var raw_idx: int = int(GameDB.resources[r_idx].get("raw_material", -1))
			if raw_idx >= 0:
				_draw_vertical_bar(float(h.x) - 5.0, float(h.y), 5.0, float(h.height), p.get_resource(raw_idx), maxf(1.0, p.max_resources()), Color(1.0, 1.0, 1.0))
	elif p.action == VendettaCharacter.ACTION_CRAFT and p.in_own_house and h != null and h.is_visible() and not h.craft_queue.is_empty():
		var r_slot: int = int(h.craft_queue[0])
		var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
		if r_slot >= 0 and r_slot < co.size():
			var dur: float = maxf(1.0, float(GameDB.objects[int(co[r_slot])].get("craft_duration", 100)))
			_draw_hp_bar(float(h.x), float(h.y) - 5.0, float(h.width), 5.0, clampf(p.craft_progress / dur, 0.0, 1.0), 1.0, Color(1.0, 1.0, 1.0))

	if p.in_own_house and h != null and h.is_visible() and h.max_stock > 0.0:
		_draw_vertical_bar(float(h.x + h.width), float(h.y), 5.0, float(h.height), h.stock, h.max_stock, Color(1.0, 1.0, 1.0))


func _compute_day_night_alpha(hour: float) -> float:
	if hour >= 7.0 and hour < 17.0:
		return 0.0
	if hour >= 17.0 and hour < 21.0:
		return ((hour - 17.0) / 4.0) * 0.48
	if hour >= 3.0 and hour < 7.0:
		return ((7.0 - hour) / 4.0) * 0.48
	return 0.48
