class_name WorldMap
extends RefCounted
## Tile grid, procedural world generator, 16-state autotiler, road/bridge builder,
## and pre-made bitmap map loader (Cartes/).

var width: int = 100
var height: int = 75
var tile_w: int = 16
var tile_h: int = 16
var pixel_w: int = 1600
var pixel_h: int = 1200
var diagonal: float = 2000.0
var world_preset_idx: int = 0

var terrain_type: PackedByteArray = PackedByteArray()
var terrain_appearance: PackedByteArray = PackedByteArray()


func init_size(w: int, h: int, preset_idx: int = 0) -> void:
	width = maxi(32, w)
	height = maxi(32, h)
	tile_w = GameDB.tile_w
	tile_h = GameDB.tile_h
	pixel_w = width * tile_w
	pixel_h = height * tile_h
	diagonal = sqrt(float(pixel_w * pixel_w + pixel_h * pixel_h))
	world_preset_idx = clampi(preset_idx, 0, maxi(0, GameDB.world_presets.size() - 1))
	terrain_type.resize(width * height)
	terrain_type.fill(0)
	terrain_appearance.resize(width * height)
	terrain_appearance.fill(0)


func generate_procedural(preset_idx: int = 0) -> void:
	world_preset_idx = clampi(preset_idx, 0, maxi(0, GameDB.world_presets.size() - 1))
	terrain_type.fill(0)
	terrain_appearance.fill(0)
	if GameDB.world_presets.is_empty():
		recompute_autotiles()
		return

	var preset: Dictionary = GameDB.world_presets[world_preset_idx]
	var relief: float = 1.0 - float(preset.get("relief", 0.2))
	var surfaces: Array = preset.get("surfaces", [])
	var nt: int = maxi(1, GameDB.terrains.size() - 1)
	var tt: PackedByteArray = terrain_type
	var total: int = tt.size()

	for idx in range(total):
		if randf() > relief:
			var t: int = int(round(float(nt - 1) * randf() + 1.0))
			if t > nt or t >= surfaces.size() or int(surfaces[t]) == 0:
				t = 0
			tt[idx] = t
	terrain_type = tt

	# Exact ClsJeuMonde.cls Generer_Monde / Faire_Pousser:
	# i = 0 To NombreTypesTerrains, j = 0 To SurfaceTerrain(i)
	for t in range(0, mini(nt + 1, surfaces.size())):
		if t > 0 and int(surfaces[t]) == 0:
			continue
		var passes: int = int(surfaces[t]) + 1
		for _p in range(passes):
			_grow_terrain_step(t)

	recompute_autotiles()


func _grow_terrain_step(t_type: int) -> void:
	var tt: PackedByteArray = terrain_type
	var w: int = width
	var total: int = tt.size()
	for j in range(total):
		if tt[j] == t_type:
			continue
		var chance: int = 0
		if j >= w and tt[j - w] == t_type:
			chance += 15
		if j + w < total and tt[j + w] == t_type:
			chance += 15
		if j >= 1 and tt[j - 1] == t_type:
			chance += 15
		if j + 1 < total and tt[j + 1] == t_type:
			chance += 15
		if chance > 0:
			if j >= w + 1 and tt[j - w - 1] == t_type:
				chance += 10
			if j >= w - 1 and tt[j - w + 1] == t_type:
				chance += 10
			if j + w - 1 < total and tt[j + w - 1] == t_type:
				chance += 10
			if j + w + 1 < total and tt[j + w + 1] == t_type:
				chance += 10
			if randf() * 100.0 < float(chance):
				tt[j] = t_type
	terrain_type = tt


func recompute_autotiles() -> void:
	# Exact 16-state autotile logic from ClsJeuMonde.cls Reformer_Terrain()
	var tt: PackedByteArray = terrain_type
	var ta: PackedByteArray = terrain_appearance
	var w: int = width
	var total: int = tt.size()
	for idx in range(total):
		var cur: int = tt[idx]
		if cur <= 0:
			ta[idx] = 0
			continue
		var up: bool = idx >= w and tt[idx - w] > 0
		var dn: bool = idx + w < total and tt[idx + w] > 0
		var lf: bool = idx >= 1 and tt[idx - 1] > 0
		var rt: bool = idx + 1 < total and tt[idx + 1] > 0
		var app: int = 1
		if up and dn and lf and rt:
			app = 1
		elif (not up) and dn and (not lf) and (not rt):
			app = 2
		elif up and (not dn) and (not lf) and (not rt):
			app = 3
		elif (not up) and (not dn) and (not lf) and rt:
			app = 4
		elif (not up) and (not dn) and lf and (not rt):
			app = 5
		elif up and dn and (not lf) and (not rt):
			app = 6
		elif (not up) and (not dn) and lf and rt:
			app = 7
		elif (not up) and dn and lf and rt:
			app = 8
		elif up and (not dn) and lf and rt:
			app = 9
		elif up and dn and (not lf) and rt:
			app = 10
		elif up and dn and lf and (not rt):
			app = 11
		elif (not up) and dn and (not lf) and rt:
			app = 12
		elif (not up) and dn and lf and (not rt):
			app = 13
		elif up and (not dn) and (not lf) and rt:
			app = 14
		elif up and (not dn) and lf and (not rt):
			app = 15
		else:
			tt[idx] = 0
			app = 0
		ta[idx] = app
	terrain_type = tt
	terrain_appearance = ta


func build_roads_between_castles(castles: Array, _decors: Array) -> void:
	# Exact port of ClsJeuMonde.cls Contruire_Routes2()
	var road_t: int = 0
	if world_preset_idx >= 0 and world_preset_idx < GameDB.world_presets.size():
		road_t = int(GameDB.world_presets[world_preset_idx].get("road_terrain", 0))
	if road_t <= 0 or castles.size() < 2:
		return
	var step_len: float = 8.0
	var max_steps: int = (width + height) * 8
	for i in range(castles.size()):
		var c1 = castles[i]
		var c2 = castles[(i + 1) % castles.size()]
		var px: float = float(c1.x) + float(c1.width) * 0.5
		var py: float = float(c1.y) + float(c1.height) * 0.5
		var tx: float = float(c2.x) + float(c2.width) * 0.5
		var ty: float = float(c2.y) + float(c2.height) * 0.5
		for _s in range(max_steps):
			for off_m in [0.0, 0.5, 1.0]:
				var wx: int = clampi(int(round((px + float(tile_w) * off_m) / float(tile_w))), 0, width - 1)
				var wy: int = clampi(int(round((py + float(tile_h) * off_m) / float(tile_h))), 0, height - 1)
				set_tile(wx, wy, road_t)
			if randf() > 0.8:
				if randf() > 0.5:
					px += float(tile_w) * (0.5 if randf() > 0.5 else -0.5)
					px = clampf(px, 0.0, float(pixel_w - 1))
				else:
					py += float(tile_h) * (0.5 if randf() > 0.5 else -0.5)
					py = clampf(py, 0.0, float(pixel_h - 1))
			var dx: float = tx - px
			var dy: float = ty - py
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist >= step_len and dist > 0.0:
				px += step_len * dx / dist
				py += step_len * dy / dist
			else:
				break
		# Pave around castle c1
		for kx in range(c1.x - tile_w, c1.x + c1.width + tile_w + 1, tile_w):
			for ky in range(c1.y, c1.y + c1.height + 1, tile_h):
				var cx_i: int = clampi(kx / tile_w, 0, width - 1)
				var cy_i: int = clampi(ky / tile_h, 0, height - 1)
				set_tile(cx_i, cy_i, road_t)
	recompute_autotiles()


func count_buildable_tiles() -> int:
	var count: int = 0
	var n_t: int = GameDB.terrains.size()
	for idx in range(terrain_type.size()):
		var t: int = terrain_type[idx]
		if t < n_t and not bool(GameDB.terrains[t].get("unbuildable", false)):
			count += 1
	return count


func get_tile(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= width or ty >= height:
		return 0
	return terrain_type[ty * width + tx]


func set_tile(tx: int, ty: int, t_val: int) -> void:
	if tx < 0 or ty < 0 or tx >= width or ty >= height:
		return
	terrain_type[ty * width + tx] = t_val


func terrain_at_px(px: float, py: float) -> int:
	var tx: int = clampi(int(px) / tile_w, 0, width - 1)
	var ty: int = clampi(int(py) / tile_h, 0, height - 1)
	return terrain_type[ty * width + tx]


func speed_coef_at(px: float, py: float) -> float:
	var t: int = terrain_at_px(px, py)
	if t >= 0 and t < GameDB.terrains.size():
		return maxf(0.1, float(GameDB.terrains[t].get("coef_speed", 1.0)))
	return 1.0


func water_offset_at(px: float, py: float) -> Vector2i:
	var t: int = terrain_at_px(px, py)
	if t >= 0 and t < GameDB.terrains.size():
		return Vector2i(
			int(GameDB.terrains[t].get("offset_x", 0)),
			int(GameDB.terrains[t].get("offset_y", 0))
		)
	return Vector2i.ZERO


func is_buildable(px: float, py: float, w: int, h: int) -> bool:
	if px < 0 or py < 0 or px + w > pixel_w or py + h > pixel_h:
		return false
	var x0: int = clampi(int(px) / tile_w, 0, width - 1)
	var x1: int = clampi(int(px + w - 1) / tile_w, 0, width - 1)
	var y0: int = clampi(int(py) / tile_h, 0, height - 1)
	var y1: int = clampi(int(py + h - 1) / tile_h, 0, height - 1)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			var t: int = terrain_type[ty * width + tx]
			if t >= 0 and t < GameDB.terrains.size() and bool(GameDB.terrains[t].get("unbuildable", false)):
				return false
	return true


func load_premade_map(map_name: String) -> Dictionary:
	## Loads Terrain.png, Chateaux.png, Ressources.png from data/cartes/<map_name>/
	## Returns { "castle_positions": Array[Vector2i], "resource_spawns": Array[Dictionary], "has_resources_image": bool }
	var dir_path: String = GameDB.get_map_dir(map_name)
	var result: Dictionary = {"castle_positions": [], "resource_spawns": [], "has_resources_image": false}

	var t_img: Image = _load_png_image(dir_path + "Terrain.png")
	if t_img == null:
		push_error("WorldMap: cannot load " + dir_path + "Terrain.png")
		init_size(100, 75, 0)
		generate_procedural(0)
		return result

	init_size(t_img.get_width(), t_img.get_height(), 0)
	var t_colors: Array = GameDB.cartes_cfg.get("terrain_colors", [])
	for y in range(height):
		for x in range(width):
			var c: Color = t_img.get_pixel(x, y)
			var r8: int = int(round(c.r * 255.0))
			var g8: int = int(round(c.g * 255.0))
			var b8: int = int(round(c.b * 255.0))
			var best_t: int = 0
			var best_dist: int = 999999
			for tc in t_colors:
				var dr: int = r8 - int(tc["r"])
				var dg: int = g8 - int(tc["g"])
				var db: int = b8 - int(tc["b"])
				var dist: int = dr * dr + dg * dg + db * db
				if dist == 0:
					best_t = int(tc["terrain_idx"])
					best_dist = 0
					break
				elif dist < best_dist and dist < 900:
					best_dist = dist
					best_t = int(tc["terrain_idx"])
			terrain_type[y * width + x] = best_t

	recompute_autotiles()

	# Castles from Informations.ini first, fallback to Chateaux.png (white pixels)
	var castle_pts: Array[Vector2i] = []
	var info_path: String = dir_path + "Informations.ini"
	if FileAccess.file_exists(info_path):
		var info_ini := VendettaIni.load_file(info_path)
		var nc: int = info_ini.get_int("Chateaux", "NombreChateaux", 0)
		for ci in range(1, nc + 1):
			var cx: int = info_ini.get_int("Chateaux", "Chateau(%d)_PositionX" % ci, -1)
			var cy: int = info_ini.get_int("Chateaux", "Chateau(%d)_PositionY" % ci, -1)
			if cx >= 0 and cy >= 0:
				castle_pts.append(Vector2i(cx, cy))
	if castle_pts.is_empty():
		var c_img: Image = _load_png_image(dir_path + "Chateaux.png")
		if c_img != null:
			var def_cw: int = int(GameDB.peoples[0].get("castle_w", 128)) if not GameDB.peoples.is_empty() else 128
			var def_ch: int = int(GameDB.peoples[0].get("castle_h", 128)) if not GameDB.peoples.is_empty() else 128
			for y in range(mini(height, c_img.get_height())):
				for x in range(mini(width, c_img.get_width())):
					var c: Color = c_img.get_pixel(x, y)
					if c.r > 0.9 and c.g > 0.9 and c.b > 0.9:
						var px: int = clampi(x * tile_w - def_cw / 2, 0, maxi(0, pixel_w - def_cw))
						var py: int = clampi(y * tile_h - def_ch / 2, 0, maxi(0, pixel_h - def_ch))
						castle_pts.append(Vector2i(px, py))
	result["castle_positions"] = castle_pts

	# Resources from Ressources.png (non-black pixels; white = random resource type)
	var res_spawns: Array[Dictionary] = []
	var r_img: Image = _load_png_image(dir_path + "Ressources.png")
	result["has_resources_image"] = (r_img != null)
	var r_colors: Array = GameDB.cartes_cfg.get("resource_colors", [])
	if r_img != null:
		var n_tr: int = maxi(1, GameDB.terrain_resources.size())
		for y in range(mini(height, r_img.get_height())):
			for x in range(mini(width, r_img.get_width())):
				var c: Color = r_img.get_pixel(x, y)
				var r8: int = int(round(c.r * 255.0))
				var g8: int = int(round(c.g * 255.0))
				var b8: int = int(round(c.b * 255.0))
				if r8 == 0 and g8 == 0 and b8 == 0:
					continue
				var best_r: int = 0
				if r8 >= 250 and g8 >= 250 and b8 >= 250:
					best_r = randi() % n_tr
				else:
					var best_d: int = 999999
					for rc in r_colors:
						var dr: int = r8 - int(rc["r"])
						var dg: int = g8 - int(rc["g"])
						var db: int = b8 - int(rc["b"])
						var dist: int = dr * dr + dg * dg + db * db
						if dist == 0:
							best_r = int(rc["terrain_res_idx"])
							best_d = 0
							break
						elif dist < best_d and dist < 900:
							best_d = dist
							best_r = int(rc["terrain_res_idx"])
				var rx: int = clampi(x * tile_w, 0, maxi(0, pixel_w - 32))
				var ry: int = clampi((y + 1) * tile_h - 32, 0, maxi(0, pixel_h - 32))
				res_spawns.append({"x": rx, "y": ry, "terrain_res_idx": best_r})
	result["resource_spawns"] = res_spawns
	return result


static func _load_png_image(res_path: String) -> Image:
	if ResourceLoader.exists(res_path):
		var tex: Texture2D = load(res_path) as Texture2D
		if tex != null:
			return tex.get_image()
	var abs_p: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		return Image.load_from_file(abs_p)
	return null


func to_dict() -> Dictionary:
	return {
		"width": width,
		"height": height,
		"preset": world_preset_idx,
		"terrain_type": Marshalls.raw_to_base64(terrain_type),
		"terrain_appearance": Marshalls.raw_to_base64(terrain_appearance),
	}


func from_dict(d: Dictionary) -> void:
	init_size(int(d.get("width", 100)), int(d.get("height", 75)), int(d.get("preset", 0)))
	var tt_b64: String = str(d.get("terrain_type", ""))
	if not tt_b64.is_empty():
		var raw_t: PackedByteArray = Marshalls.base64_to_raw(tt_b64)
		if raw_t.size() == width * height:
			terrain_type = raw_t
	var ta_b64: String = str(d.get("terrain_appearance", ""))
	if not ta_b64.is_empty():
		var raw_a: PackedByteArray = Marshalls.base64_to_raw(ta_b64)
		if raw_a.size() == width * height:
			terrain_appearance = raw_a
	else:
		recompute_autotiles()
