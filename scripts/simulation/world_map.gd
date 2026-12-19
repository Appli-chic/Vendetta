class_name WorldMap
extends RefCounted
## Faithful port of ClsJeuMonde.cls (terrain grid, generation, roads, terrain
## queries) and the map part of ClsJeuCartes.cls.
## The terrain arrays have (Largeur+1)*(Hauteur+1)+1 entries with a row stride
## of Largeur, exactly like the VB arrays; TerrainIndice uses CLng rounding.

var width: int = 100                 # Largeur (tiles)
var height: int = 75                 # Hauteur (tiles)
var tile_w: int = 16                 # LargeurCase
var tile_h: int = 16                 # HauteurCase
var pixel_w: int = 1600
var pixel_h: int = 1200
var diagonal: float = 2000.0         # Diagonale (Long)
var world_preset_idx: int = 0        # TypeTerrain

var terrain_type: PackedInt32Array = PackedInt32Array()        # TerrainCategorie
var terrain_appearance: PackedInt32Array = PackedInt32Array()  # TerrainApparence


func init_size(w: int, h: int, preset_idx: int = 0) -> void:
	width = w
	height = h
	tile_w = GameDB.tile_w
	tile_h = GameDB.tile_h
	pixel_w = width * tile_w
	pixel_h = height * tile_h
	world_preset_idx = clampi(preset_idx, 0, maxi(0, GameDB.world_presets.size() - 1))
	var n: int = (width + 1) * (height + 1) + 1
	terrain_type.resize(n)
	terrain_type.fill(0)
	terrain_appearance.resize(n)
	terrain_appearance.fill(0)
	calculer_diagonale()


func calculer_diagonale() -> void:
	diagonal = float(VB.clng(sqrt(pow(width * tile_w, 2.0) + pow(height * tile_h, 2.0))))


func _ub() -> int:
	return terrain_type.size() - 1


## Definir_Terrain (private Get)
func _terrain(i: int) -> int:
	if i >= 0 and i <= terrain_appearance.size() - 1:
		return terrain_type[i]
	return 0


## Generer_Monde
func generate_procedural(preset_idx: int = 0) -> void:
	world_preset_idx = clampi(preset_idx, 0, maxi(0, GameDB.world_presets.size() - 1))
	var n: int = (width + 1) * (height + 1) + 1
	terrain_type.resize(n)
	terrain_type.fill(0)
	terrain_appearance.resize(n)
	terrain_appearance.fill(0)
	if GameDB.world_presets.is_empty():
		reformer_terrain()
		return
	var preset: Dictionary = GameDB.world_presets[world_preset_idx]
	var surfaces: Array = preset.get("surfaces", [])
	var nt: int = GameDB.terrains.size() - 1  # NombreTypesTerrains
	var relief: float = 1.0 - float(preset.get("relief", 0.0))
	var k: int = 0
	for _i in range(width + 1):
		for _j in range(height + 1):
			if VB.rnd() > relief:
				var t: int = VB.clng((nt - 1) * VB.rnd() + 1.0)
				if t > nt:
					t = 0
				elif int(VB.dget(surfaces, t, 0)) == 0:
					t = 0
				terrain_type[k] = t
			k += 1
	Chargement.etape(0.05)
	var total: int = 0
	for i in range(nt + 1):
		total += int(VB.dget(surfaces, i, 0)) + 1
	var fait: int = 0
	for i in range(nt + 1):
		var s: int = int(VB.dget(surfaces, i, 0))
		for _j in range(s + 1):
			_faire_pousser(i)
			fait += 1
			Chargement.dans(0.05, 0.68, float(fait) / float(total))
	reformer_terrain()
	if BIOMES_COHERENTS:
		regrouper_biomes()
		reformer_terrain()
	Chargement.etape(0.8)


# ---- Coherent biomes (not in the VB game) ----------------------------------
# Generer_Monde scatters every terrain as random seeds that grow into blobs,
# so a desert can sit in a lake and a mountain speck in the middle of a field.
# regrouper_biomes keeps how MUCH of each terrain the preset made, and moves
# it WHERE it belongs on two smooth noise maps: elevation and moisture.
const BIOMES_COHERENTS: bool = true
const T_PLAINE: int = 0
const T_HERBES: int = 1
const T_TERRE: int = 2
const T_DESERT: int = 3
const T_MONTAGNE: int = 4
const T_NEIGE: int = 10
const T_EAU: int = 11
const BINS: int = 1024

## Each biome claims, in this order, its count of the cells scoring highest
## for it among those still free. Scores are in [0, 1]; e = elevation,
## m = moisture. Types not listed keep the cells Generer_Monde gave them.
static func _score_biome(t: int, e: float, m: float) -> float:
	match t:
		T_EAU: return 1.0 - e                       # the lowest ground
		T_MONTAGNE: return e                        # the highest
		T_NEIGE: return e * 0.8 + (1.0 - m) * 0.2   # just below the peaks
		T_HERBES: return m * 0.7 + (1.0 - e) * 0.3  # wet lowland, by the water
		T_DESERT: return (1.0 - m) * 0.85 + (1.0 - e) * 0.15  # the driest flats
		T_TERRE: return e * 0.6 + (1.0 - m) * 0.4   # dry foothills
	return -1.0


const ORDRE_BIOMES: Array[int] = [T_EAU, T_MONTAGNE, T_NEIGE, T_HERBES, T_DESERT, T_TERRE]


func regrouper_biomes() -> void:
	var n: int = width * height
	var compte: Dictionary = {}
	for i in range(n):
		var t: int = terrain_type[i]
		if t != T_PLAINE and ORDRE_BIOMES.has(t):
			compte[t] = int(compte.get(t, 0)) + 1
	if compte.is_empty():
		return
	var elev: PackedFloat32Array = _carte_bruit(int(VB.rnd() * 1000000.0), 3.0)
	Chargement.etape(0.71)
	var humi: PackedFloat32Array = _carte_bruit(int(VB.rnd() * 1000000.0), 2.5)
	Chargement.etape(0.73)
	var libre := PackedByteArray()
	libre.resize(n)
	for i in range(n):
		var t: int = terrain_type[i]
		var garde: bool = t != T_PLAINE and not ORDRE_BIOMES.has(t)  # roads, walls...
		libre[i] = 0 if garde else 1
		if not garde:
			terrain_type[i] = T_PLAINE
	var scores := PackedFloat32Array()
	scores.resize(n)
	for t in ORDRE_BIOMES:
		var voulu: int = int(compte.get(t, 0))
		if voulu <= 0:
			continue
		# Histogram of the free cells' scores, then the cut-off that leaves
		# about `voulu` cells above it
		var histo := PackedInt32Array()
		histo.resize(BINS)
		for i in range(n):
			if libre[i] == 1:
				var s: float = clampf(_score_biome(t, elev[i], humi[i]), 0.0, 1.0)
				scores[i] = s
				histo[mini(int(s * BINS), BINS - 1)] += 1
		var seuil: int = BINS - 1
		var cumul: int = 0
		while seuil > 0 and cumul + histo[seuil] < voulu:
			cumul += histo[seuil]
			seuil -= 1
		var reste: int = voulu - cumul  # taken from the cut-off bin itself
		for i in range(n):
			if libre[i] == 0:
				continue
			var b: int = mini(int(scores[i] * BINS), BINS - 1)
			if b > seuil or (b == seuil and reste > 0):
				if b == seuil:
					reste -= 1
				terrain_type[i] = t
				libre[i] = 0
	Chargement.etape(0.76)
	_lisser_biomes(2)
	Chargement.etape(0.78)
	_retirer_bandes(3)


## A biome one cell wide (both left and right, or both up and down, are
## something else) looks like a stray line: it goes back to plain
func _retirer_bandes(passes: int) -> void:
	var w: int = width
	for _p in range(passes):
		var change: bool = false
		for y in range(height):
			for x in range(w):
				var i: int = y * w + x
				var t: int = terrain_type[i]
				if t == T_PLAINE or not ORDRE_BIOMES.has(t):
					continue
				var g: bool = x > 0 and terrain_type[i - 1] == t
				var d: bool = x < w - 1 and terrain_type[i + 1] == t
				var h: bool = y > 0 and terrain_type[i - w] == t
				var b: bool = y < height - 1 and terrain_type[i + w] == t
				if (not g and not d) or (not h and not b):
					terrain_type[i] = T_PLAINE
					change = true
		if not change:
			break


## Majority filter: a cell joins the type held by 5+ of its 8 neighbours, which
## rounds off the ragged edges the score cut-offs leave. Cells Generer_Monde
## kept (roads, walls) neither change nor spread.
func _lisser_biomes(passes: int) -> void:
	var w: int = width
	for _p in range(passes):
		var avant: PackedInt32Array = terrain_type.duplicate()
		for y in range(1, height - 1):
			for x in range(1, w - 1):
				var i: int = y * w + x
				if avant[i] != T_PLAINE and not ORDRE_BIOMES.has(avant[i]):
					continue
				var votes: Dictionary = {}
				for d in [-w - 1, -w, -w + 1, -1, 1, w - 1, w, w + 1]:
					var v: int = avant[i + d]
					if v == T_PLAINE or ORDRE_BIOMES.has(v):
						votes[v] = int(votes.get(v, 0)) + 1
				for v in votes:
					if int(votes[v]) >= 5 and v != avant[i]:
						terrain_type[i] = v
						break


## Fractal noise over the map in [0, 1], `taille` features across its long side
func _carte_bruit(graine: int, taille: float) -> PackedFloat32Array:
	var b := FastNoiseLite.new()
	b.seed = graine
	b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	b.frequency = taille / float(maxi(width, height))
	b.fractal_type = FastNoiseLite.FRACTAL_FBM
	b.fractal_octaves = 4
	b.domain_warp_enabled = true
	b.domain_warp_amplitude = 0.25 * float(maxi(width, height)) / taille
	var c := PackedFloat32Array()
	c.resize(width * height)
	var lo: float = INF
	var hi: float = -INF
	for y in range(height):
		for x in range(width):
			var v: float = b.get_noise_2d(x, y)
			c[y * width + x] = v
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var ecart: float = maxf(hi - lo, 0.0001)
	for i in range(c.size()):
		c[i] = (c[i] - lo) / ecart
	return c


## Faire_Pousser
func _faire_pousser(t_type: int) -> void:
	var w: int = width
	for j in range(terrain_appearance.size()):
		if terrain_appearance[j] == 0:
			var chance: int = 0
			if _terrain(j - w) == t_type: chance += 15
			if _terrain(j + w) == t_type: chance += 15
			if _terrain(j - 1) == t_type: chance += 15
			if _terrain(j + 1) == t_type: chance += 15
			if chance > 0:
				if _terrain(j - w - 1) == t_type: chance += 10
				if _terrain(j - w + 1) == t_type: chance += 10
				if _terrain(j + w - 1) == t_type: chance += 10
				if _terrain(j + w + 1) == t_type: chance += 10
			if VB.rnd() * 100.0 < chance:
				terrain_type[j] = t_type


## Contruire_Routes2 (roads follow a dummy character walking with Marcher2)
func build_roads_between_castles(castles: Array, _decors: Array = []) -> void:
	var road_t: int = 0
	if world_preset_idx >= 0 and world_preset_idx < GameDB.world_presets.size():
		road_t = int(GameDB.world_presets[world_preset_idx].get("road_terrain", 0))
	if road_t > 0 and castles.size() > 0:
		var d := VendettaCharacter.new()
		d.init(0)
		# Calculer_Longueur_Pas on the fresh dummy (position 0,0)
		var step: int = VB.vint(d.bonus_move * d.vitality)
		if not d.get_volant():
			step = VB.vint(step * coef_vitesse(d, 0, d.height - tile_h))
		if step < 1 and d.bonus_move != 0:
			step = 1
		elif step > d.max_step_len:
			step = d.max_step_len
		var tmp: int = d.acceleration
		if tmp > step:
			tmp = step
		d.step_len = tmp
		var hw: int = VB.clng(tile_w / 2.0)
		var hh: int = VB.clng(tile_h / 2.0)
		for i in range(castles.size()):
			var j: int = i + 1
			if j > castles.size() - 1:
				j = 0
			var c1 = castles[i]
			var c2 = castles[j]
			d.x = VB.clng(c1.x + c1.width / 2.0)
			d.y = VB.clng(c1.y + c1.height / 2.0)
			d.aller_a(VB.clng(c2.x + c2.width / 2.0), VB.clng(c2.y + c2.height / 2.0))
			var guard: int = 0
			while true:
				_set_cat(terrain_index(int(d.x), int(d.y)), road_t)
				_set_cat(terrain_index(int(d.x) + hw, int(d.y) + hh), road_t)
				_set_cat(terrain_index(int(d.x) + tile_w, int(d.y) + tile_h), road_t)
				if VB.rnd() > 0.8:
					if VB.rnd() > 0.5:
						if VB.rnd() > 0.5:
							d.x += hw
							if d.x > width * tile_w:
								d.x = width * tile_w
						else:
							d.x -= hw
							if d.x < 0:
								d.x = 0
					else:
						if VB.rnd() > 0.5:
							d.y += hh
							if d.y > height * tile_h:
								d.y = height * tile_h
						else:
							d.y -= hh
							if d.y < 0:
								d.y = 0
				guard += 1
				if not d.marcher2() or guard > 1000000:
					break
			var kx: int = c1.x - tile_w
			while kx <= c1.x + c1.width + tile_w:
				var ly: int = c1.y
				while ly <= c1.y + c1.height:
					_set_cat(terrain_index(kx, ly), road_t)
					ly += tile_h
				kx += tile_w
	reformer_terrain()


## On Error Resume Next: out-of-range writes are skipped.
func _set_cat(i: int, v: int) -> void:
	if i >= 0 and i < terrain_type.size():
		terrain_type[i] = v


## Not in VB: the coherent biomes make wide mountain ranges and lakes, so a
## castle dropped at random could stand on them. Unbuildable ground under
## each castle and MARGE_CHATEAU cells around it becomes plain.
const MARGE_CHATEAU: int = 2

func degager_chateaux(chateaux: Array) -> void:
	if not BIOMES_COHERENTS:
		return
	var change: bool = false
	for c in chateaux:
		var x0: int = maxi(0, int(floor(float(c.x) / tile_w)) - MARGE_CHATEAU)
		var y0: int = maxi(0, int(floor(float(c.y) / tile_h)) - MARGE_CHATEAU)
		var x1: int = mini(width - 1, int(floor(float(c.x + c.width) / tile_w)) + MARGE_CHATEAU)
		var y1: int = mini(height - 1, int(floor(float(c.y + c.height) / tile_h)) + MARGE_CHATEAU)
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var i: int = y * width + x
				if bool(_terr(i).get("unbuildable", false)):
					terrain_type[i] = T_PLAINE
					change = true
	if change:
		reformer_terrain()


## Reformer_Terrain
func reformer_terrain() -> void:
	var w: int = width
	for i in range(terrain_type.size()):
		if _terrain(i) > 0:
			var up: int = _terrain(i - w)
			var dn: int = _terrain(i + w)
			var lf: int = _terrain(i - 1)
			var rt: int = _terrain(i + 1)
			var app: int = -1
			if up > 0 and dn > 0 and lf > 0 and rt > 0: app = 1
			elif up == 0 and dn > 0 and lf == 0 and rt == 0: app = 2
			elif up > 0 and dn == 0 and lf == 0 and rt == 0: app = 3
			elif up == 0 and dn == 0 and lf == 0 and rt > 0: app = 4
			elif up == 0 and dn == 0 and lf > 0 and rt == 0: app = 5
			elif up > 0 and dn > 0 and lf == 0 and rt == 0: app = 6
			elif up == 0 and dn == 0 and lf > 0 and rt > 0: app = 7
			elif up == 0 and dn > 0 and lf > 0 and rt > 0: app = 8
			elif up > 0 and dn == 0 and lf > 0 and rt > 0: app = 9
			elif up > 0 and dn > 0 and lf == 0 and rt > 0: app = 10
			elif up > 0 and dn > 0 and lf > 0 and rt == 0: app = 11
			elif up == 0 and dn > 0 and lf == 0 and rt > 0: app = 12
			elif up == 0 and dn > 0 and lf > 0 and rt == 0: app = 13
			elif up > 0 and dn == 0 and lf == 0 and rt > 0: app = 14
			elif up > 0 and dn == 0 and lf > 0 and rt == 0: app = 15
			if app >= 0:
				terrain_appearance[i] = app
			else:
				terrain_type[i] = 0
	calculer_diagonale()


func recompute_autotiles() -> void:
	reformer_terrain()


## TerrainIndice
func terrain_index(px: int, py: int) -> int:
	return VB.clng(px / float(tile_w)) + VB.clng(py / float(tile_h)) * width


func _valid(t: int) -> bool:
	return t > 0 and t < _ub()


func _terr(t: int) -> Dictionary:
	var c: int = terrain_type[t]
	if c >= 0 and c < GameDB.terrains.size():
		return GameDB.terrains[c]
	return {}


## Constructible
func constructible(px: int, py: int, l: int = 0, h: int = 0) -> bool:
	if l == 0 and h == 0:
		var t: int = terrain_index(px, py)
		if _valid(t):
			return not bool(_terr(t).get("unbuildable", false))
		return false
	# Not VB: VB sampled points every cell from the corner, through
	# TerrainIndice which rounds (a cell then starts half a cell before where
	# it is drawn) and could miss the far edges. Every cell the rectangle
	# covers is tested, as drawn, so the placement matches the terrain seen.
	var x0: int = int(floor(float(px) / tile_w))
	var y0: int = int(floor(float(py) / tile_h))
	var x1: int = int(floor(float(px + maxi(l, 1) - 1) / tile_w))
	var y1: int = int(floor(float(py + maxi(h, 1) - 1) / tile_h))
	if x0 < 0 or y0 < 0 or x1 >= width or y1 >= height:
		return false
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if bool(_terr(y * width + x).get("unbuildable", false)):
				return false
	return true


## NombreCasesConstructibles
func nombre_cases_constructibles() -> int:
	var res: int = 0
	for i in range(terrain_appearance.size()):
		if not bool(_terr(i).get("unbuildable", false)):
			res += 1
	return res


func is_buildable(px: float, py: float, w: int, h: int) -> bool:
	return constructible(VB.clng(px), VB.clng(py), w, h)


## CoefVitesse (applies the terrain effect as a temporary effect)
func coef_vitesse(perso, px: int, py: int) -> float:
	var t: int = terrain_index(px, py)
	if _valid(t):
		var td: Dictionary = _terr(t)
		var coef: float = float(td.get("coef_speed", 0.0))
		var eff: int = int(td.get("effect", -1))
		if eff > -1 and perso != null:
			if perso.get_resistance(int(VB.of(eff, "attack_resistance", -1))) > GameDB.res_min:
				var dur: int = int(VB.of(eff, "duration", 0))
				perso.effet_temp_ajouter(eff, dur, dur)
		return coef
	return 1.0


## CoefVitesseSimple
func coef_vitesse_simple(px: int, py: int) -> float:
	var t: int = terrain_index(px, py)
	if _valid(t):
		return float(_terr(t).get("coef_speed", 0.0))
	return 1.0


func img_decalage_x(px: int, py: int) -> int:
	var t: int = terrain_index(px, py)
	if _valid(t):
		return int(_terr(t).get("offset_x", 0))
	return 0


func img_decalage_y(px: int, py: int) -> int:
	var t: int = terrain_index(px, py)
	if _valid(t):
		return int(_terr(t).get("offset_y", 0))
	return 0


func water_offset_at(px: float, py: float) -> Vector2i:
	return Vector2i(img_decalage_x(VB.clng(px), VB.clng(py)), img_decalage_y(VB.clng(px), VB.clng(py)))


func speed_coef_at(px: float, py: float) -> float:
	return coef_vitesse_simple(VB.clng(px), VB.clng(py))


## NombreCasesConstructibles
func count_buildable_tiles() -> int:
	var n: int = 0
	for i in range(terrain_appearance.size()):
		var c: int = terrain_type[i]
		if c >= 0 and c < GameDB.terrains.size() and not bool(GameDB.terrains[c].get("unbuildable", false)):
			n += 1
	return n


func get_tile(tx: int, ty: int) -> int:
	var i: int = ty * width + tx
	if i < 0 or i >= terrain_type.size():
		return 0
	return terrain_type[i]


func set_tile(tx: int, ty: int, t_val: int) -> void:
	var i: int = ty * width + tx
	if i >= 0 and i < terrain_type.size():
		terrain_type[i] = t_val


func terrain_at_px(px: float, py: float) -> int:
	var t: int = terrain_index(VB.clng(px), VB.clng(py))
	if t >= 0 and t < terrain_type.size():
		return terrain_type[t]
	return 0


# ---------------------------------------------------------------- ClsJeuCartes
func _exact_index(colors: Array, r8: int, g8: int, b8: int, key: String) -> int:
	for c in colors:
		if int(c["r"]) == r8 and int(c["g"]) == g8 and int(c["b"]) == b8:
			return int(c[key])
	return 0


## Charger_Monde + Charger_Chateaux + Charger_Ressources.
## Returns { castle_positions: Array[Vector2i] (already shuffled),
##           resource_spawns: Array[{x,y,terrain_res_idx}], has_resources_image, fixed_resource_count }
func load_premade_map(map_name: String) -> Dictionary:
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
	for yy in range(height):
		for xx in range(width):
			var c: Color = t_img.get_pixel(xx, yy)
			terrain_type[yy * width + xx] = _exact_index(t_colors, c.r8, c.g8, c.b8, "terrain_idx")
	reformer_terrain()
	# Charger_Chateaux
	var pts: Array[Vector2i] = []
	var info_path: String = dir_path + "Informations.ini"
	var nb: int = 0
	if FileAccess.file_exists(info_path):
		var ini := VendettaIni.load_file(info_path)
		nb = ini.get_int("Chateaux", "NombreChateaux", 0)
		for ci in range(1, nb + 1):
			if not ini.has_key("Chateaux", "Chateau(%d)_PositionX" % ci) or not ini.has_key("Chateaux", "Chateau(%d)_PositionY" % ci):
				nb = 0
				pts.clear()
				break
			pts.append(Vector2i(ini.get_int("Chateaux", "Chateau(%d)_PositionX" % ci, 0), ini.get_int("Chateaux", "Chateau(%d)_PositionY" % ci, 0)))
	if nb == 0:
		pts.clear()
		var c_img: Image = _load_png_image(dir_path + "Chateaux.png")
		if c_img != null:
			var cw: int = int(GameDB.peoples[0].get("castle_w", 0)) if not GameDB.peoples.is_empty() else 0
			var ch: int = int(GameDB.peoples[0].get("castle_h", 0)) if not GameDB.peoples.is_empty() else 0
			# BMP rows are read bottom-up starting with Y = Height
			for yy in range(c_img.get_height() - 1, -1, -1):
				for xx in range(c_img.get_width()):
					var c: Color = c_img.get_pixel(xx, yy)
					if c.r8 == 255 and c.g8 == 255 and c.b8 == 255:
						pts.append(Vector2i(VB.clng(xx * tile_w - cw / 2.0), VB.clng((yy + 1) * tile_h - ch / 2.0)))
	# Echanger_Emplacement_Chateaux
	var pool: Array[Vector2i] = pts.duplicate()
	var shuffled: Array[Vector2i] = []
	for _i in range(pts.size()):
		var j: int = VB.vint(VB.rnd() * pool.size())
		shuffled.append(pool[j])
		pool.remove_at(j)
	result["castle_positions"] = shuffled
	# Charger_Ressources
	var spawns: Array[Dictionary] = []
	var r_img: Image = _load_png_image(dir_path + "Ressources.png")
	result["has_resources_image"] = r_img != null
	result["fixed_resource_count"] = -1
	if r_img != null and FileAccess.file_exists(info_path):
		var ini_r := VendettaIni.load_file(info_path)
		if ini_r.get_str("Ressources", "NombreRessources", "") != "":
			result["fixed_resource_count"] = int(ini_r.get_str("Ressources", "NombreRessources", "0").to_float())
	if r_img != null:
		var r_colors: Array = GameDB.cartes_cfg.get("resource_colors", [])
		var nres: int = r_colors.size()
		var res_h: int = 32  # AffRessources.Hauteur
		for yy in range(r_img.get_height() - 1, -1, -1):
			for xx in range(r_img.get_width()):
				var c: Color = r_img.get_pixel(xx, yy)
				if c.r8 != 0 or c.g8 != 0 or c.b8 != 0:
					var ti: int = 0
					if c.r8 == 255 and c.g8 == 255 and c.b8 == 255:
						ti = VB.clng(VB.rnd() * nres)
						if ti >= nres:
							ti = 0
					else:
						ti = _exact_index(r_colors, c.r8, c.g8, c.b8, "terrain_res_idx")
					spawns.append({"x": xx * tile_w, "y": (yy + 1) * tile_h - res_h, "terrain_res_idx": ti})
	result["resource_spawns"] = spawns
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
		"terrain_type": Array(terrain_type),
		"terrain_appearance": Array(terrain_appearance),
	}


func from_dict(d: Dictionary) -> void:
	init_size(int(d.get("width", 100)), int(d.get("height", 75)), int(d.get("preset", 0)))
	var tt = d.get("terrain_type", [])
	var ta = d.get("terrain_appearance", [])
	if tt is Array and tt.size() == terrain_type.size():
		for i in range(tt.size()):
			terrain_type[i] = int(tt[i])
	if ta is Array and ta.size() == terrain_appearance.size():
		for i in range(ta.size()):
			terrain_appearance[i] = int(ta[i])
	else:
		reformer_terrain()
