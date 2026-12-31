class_name MassifsRendu
extends RefCounted
## The ranges of the generated worlds (Massifs) drawn as high ground: terraces
## one above the other, each with its cliff on the south side, from the RPG
## Maker MZ cliffs. Streams run on them and fall into the lakes below.
## All of it stands on the mountain cells and follows from them alone.

const T: int = TerrainMZ.T
const Q: int = TerrainMZ.Q
const PAROI: int = 3                   # cells: the height of a cliff
const ETAGES: int = 3
const RETRAIT: int = 1                 # cells from a terrace's rim to the next cliff
const PAYS_COTE: int = 6               # cells: the tops take their colour by squares of that size
# The ground of the tops: [sheet x of the cliff in Outside_A4, x and y of the stream in Outside_A1]
const HERBE: int = 0
const SABLE: int = 1
const ROC: int = 2
const NEIGE: int = 3
const SOLS: Array = [[384, Vector2i(0, 0)], [480, Vector2i(0, 288)], [576, Vector2i(0, 432)], [672, Vector2i(384, 0)]]
const HAUT_Y: int = 480
const MUR_Y: int = 624
const CHUTE := Vector2i(672, 0)        # Outside_A1: three frames, one under the other
const ETAGE_SOL: Array = [[ROC, HERBE, NEIGE], [ROC, SABLE, ROC], [ROC, ROC, NEIGE], [ROC, NEIGE, NEIGE]]   # by the ground around, then by terrace: bare rock first, seen from every side
const GRIS: float = 0.62               # MZ's golden rock pulled to grey
const CLARTE: float = 1.45             # and lighter: its cliffs are nearly black on our ground
const DUREE_CHUTE: float = 0.13
const ECART_CHUTES: int = 9            # cells between two falls
const ROCHERS: Array[Vector2i] = [Vector2i(15, 3), Vector2i(11, 5)]
const ROCHERS_NEIGE: Array[Vector2i] = [Vector2i(15, 11), Vector2i(11, 12)]
const FLEURS: Array[Vector2i] = [Vector2i(8, 3), Vector2i(9, 3), Vector2i(8, 4), Vector2i(9, 4)]

static var _tileset: TileSet
static var _materiau: ShaderMaterial
static var _formes := PackedInt32Array()

var w: int
var h: int
var monde: WorldMap
var niveau := PackedByteArray()        # by cell: how many terraces are under it (0: no mountain)
var paroi := PackedByteArray()         # 1: the cliff of that terrace, 0: its top
var chutes: Array[Rect2i] = []         # in cells: each fall, over one cliff
var bassins: Array[Rect2i] = []        # those whose foot is in a lake
var ruisseau: Dictionary = {}          # cells of the streams


# ================================================================ the tiles
## The same as the ground's, but no depth is read for the streams up there
static func materiau() -> ShaderMaterial:
	if _materiau == null:
		_materiau = ShaderMaterial.new()
		_materiau.shader = load("res://scripts/rendering/terrain_mz.gdshader")
	return _materiau


## One atlas: a row for the tops and cliffs of each ground, then three frames of
## its streams, then those of the falls
static func _construire(mz: TerrainMZ) -> void:
	if _tileset != null:
		return
	_formes = mz._formes
	var cles: Array[int] = []
	cles.resize(mz._nb_formes)
	for m in range(256):
		cles[_formes[m]] = TerrainMZ._cle(m)
	var feuilles: Dictionary = {}
	for f in ["Outside_A1", "Outside_A4"]:
		var img: Image = (load(TerrainMZ.DOSSIER + f + ".png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		feuilles[f] = img
	for s: Array in SOLS:   # once, before they are cut
		_roche(feuilles["Outside_A4"], Rect2i(s[0], HAUT_Y, 96, 240))
		_roche(feuilles["Outside_A1"], Rect2i(s[1], Vector2i(288, 144)))
	var n: int = mz._nb_formes
	var lignes: int = SOLS.size() * 4 + 3
	var atlas := Image.create((n + 16) * TerrainMZ.PAS, lignes * TerrainMZ.PAS, false, Image.FORMAT_RGBA8)
	for s in range(SOLS.size()):
		for col in range(n):
			mz._poser(atlas, mz._composer(feuilles["Outside_A4"], Vector2i(SOLS[s][0], HAUT_Y), cles[col], null), col, s * 4)
			for i in range(3):
				mz._poser(atlas, mz._composer(feuilles["Outside_A1"], SOLS[s][1] + Vector2i(i * 96, 0), cles[col], null), col, s * 4 + 1 + i)
		for m in range(16):
			mz._poser(atlas, _mur(feuilles["Outside_A4"], Vector2i(SOLS[s][0], MUR_Y), m), n + m, s * 4)
	for i in range(3):
		for m in range(4):
			var tuile := Image.create(T, T, false, Image.FORMAT_RGBA8)
			var o: Vector2i = CHUTE + Vector2i(0, i * T)
			tuile.blit_rect(feuilles["Outside_A1"], Rect2i(o + Vector2i(2 * Q if m & 1 else 0, 0), Vector2i(Q, T)), Vector2i.ZERO)
			tuile.blit_rect(feuilles["Outside_A1"], Rect2i(o + Vector2i(Q if m & 2 else 3 * Q, 0), Vector2i(Q, T)), Vector2i(Q, 0))
			mz._poser(atlas, tuile, m, SOLS.size() * 4 + i)
	atlas.generate_mipmaps()
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(atlas)
	src.margins = Vector2i(TerrainMZ.BORD, TerrainMZ.BORD)
	src.separation = Vector2i(2 * TerrainMZ.BORD, 2 * TerrainMZ.BORD)
	src.texture_region_size = Vector2i(T, T)
	src.use_texture_padding = false
	for s in range(SOLS.size()):
		for col in range(n + 16):
			src.create_tile(Vector2i(col, s * 4))
		for col in range(n):
			_animer(src, Vector2i(col, s * 4 + 1), TerrainMZ.DUREE_IMAGE)
	for m in range(4):
		_animer(src, Vector2i(m, SOLS.size() * 4), DUREE_CHUTE)
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(T, T)
	_tileset.add_source(src, 0)


static func _animer(src: TileSetAtlasSource, co: Vector2i, duree: float) -> void:
	src.create_tile(co)
	src.set_tile_animation_columns(co, 1)
	src.set_tile_animation_frames_count(co, 3)
	for i in range(3):
		src.set_tile_animation_frame_duration(co, i, duree)


## A cell of cliff. masque: 1 joined above, 2 below, 4 on the left, 8 on the right
static func _mur(feuille: Image, bloc: Vector2i, masque: int) -> Image:
	var tuile := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for c in range(4):
		var qx: int = (2 if masque & 4 else 0) if c % 2 == 0 else (1 if masque & 8 else 3)
		var qy: int = (2 if masque & 1 else 0) if c < 2 else (1 if masque & 2 else 3)
		@warning_ignore("integer_division")
		tuile.blit_rect(feuille, Rect2i(bloc + Vector2i(qx, qy) * Q, Vector2i(Q, Q)), Vector2i(c % 2, c / 2) * Q)
	return tuile


## The rock of MZ, less golden. Grass, snow and water keep their colours
static func _roche(img: Image, zone: Rect2i) -> void:
	for y in range(zone.position.y, zone.end.y):
		for x in range(zone.position.x, zone.end.x):
			var p: Color = img.get_pixel(x, y)
			if p.a <= 0.0 or p.g > p.r or p.b > p.r:
				continue
			var l: float = 0.3 * p.r + 0.59 * p.g + 0.11 * p.b
			img.set_pixel(x, y, _eclaircir(p.lerp(Color(l * 1.02, l * 0.99, l * 0.98, p.a), GRIS)))


## The dark parts more than the light ones
static func _eclaircir(p: Color) -> Color:
	var f: float = lerpf(CLARTE, 1.0, smoothstep(0.25, 0.75, p.get_luminance()))
	return Color(minf(p.r * f, 1.0), minf(p.g * f, 1.0), minf(p.b * f, 1.0), p.a)


# ================================================================ the relief
static func creer(W: WorldMap) -> MassifsRendu:
	var m := MassifsRendu.new()
	m.monde = W
	m.w = W.width
	m.h = W.height
	m._etager()
	m._trouver_chutes()
	return m


func _dans(r: PackedByteArray, x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= w or y >= h or r[y * w + x] == 1


func _etager() -> void:
	var n: int = w * h
	niveau.resize(n)
	paroi.resize(n)
	var bruit := FastNoiseLite.new()
	bruit.seed = w * 13 + h
	bruit.frequency = 0.09
	var region := PackedByteArray()
	region.resize(n)
	for i in range(n):
		region[i] = 1 if monde.terrain_type[i] == WorldMap.T_MONTAGNE else 0
	for etage in range(1, ETAGES + 1):
		var dessus := PackedByteArray()
		dessus.resize(n)
		for y in range(h):
			for x in range(w):
				var i: int = y * w + x
				if region[i] == 0:
					continue
				niveau[i] = etage
				paroi[i] = 0
				for k in range(1, PAROI + 1):
					if not _dans(region, x, y + k):
						paroi[i] = 1
						break
				dessus[i] = 1 - paroi[i]
		if etage == ETAGES:
			return
		var suite := PackedByteArray()
		suite.resize(n)
		for y in range(h):
			for x in range(w):
				if dessus[y * w + x] == 0:
					continue
				var r: int = RETRAIT + (1 if bruit.get_noise_2d(x, y) > 0.1 else 0)
				suite[y * w + x] = 1 if _dans(dessus, x - r, y) and _dans(dessus, x + r, y) and _dans(dessus, x, y - r) and _dans(dessus, x, y + r) \
					and _dans(dessus, x - 1, y - 1) and _dans(dessus, x + 1, y + 1) and _dans(dessus, x + 1, y - 1) and _dans(dessus, x - 1, y + 1) else 0
		region = _ouvrir(suite)


## What no block of 4 x 6 cells fits in is left out: a terrace has a cliff and a top
func _ouvrir(r: PackedByteArray) -> PackedByteArray:
	var l: int = 4
	var c: int = PAROI + 3
	var out := PackedByteArray()
	out.resize(r.size())
	var hauteurs := PackedInt32Array()   # cells in a row above this one, itself included
	hauteurs.resize(w)
	for y in range(h):
		var suite: int = 0
		for x in range(w):
			hauteurs[x] = hauteurs[x] + 1 if r[y * w + x] == 1 else 0
			suite = suite + 1 if hauteurs[x] >= c else 0
			if suite >= l:
				for dy in range(c):
					for dx in range(l):
						out[(y - dy) * w + x - dx] = 1
	return out


## Falls over the cliffs that stand in a lake: up the terraces, one after the other
func _trouver_chutes() -> void:
	var t: PackedInt32Array = monde.terrain_type
	var pieds: Array[Vector2i] = []
	for y in range(PAROI + 2, h - 3):
		var suite: int = 0
		for x in range(1, w - 1):
			var i: int = y * w + x
			var bon: bool = t[i] == WorldMap.T_MONTAGNE and t[i + w] == WorldMap.T_EAU and t[i + 2 * w] == WorldMap.T_EAU
			suite = suite + 1 if bon else 0
			if suite >= 4:
				pieds.append(Vector2i(x - 2, y))   # the second of four
	pieds.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hash(a) < hash(b))
	for p in pieds:
		if bassins.any(func(r: Rect2i) -> bool: return Vector2(r.position.x - p.x, r.end.y - p.y).length() < ECART_CHUTES):
			continue
		var large: int = 2 + (hash(p) >> 5) % 2
		if not _tombe(p.x, p.y, large, 1):
			large = 2
			if not _tombe(p.x, p.y, large, 1):
				continue
		bassins.append(Rect2i(p.x, p.y - PAROI + 1, large, PAROI))
		chutes.append(bassins[-1])
		var y: int = p.y - PAROI
		var etage: int = 1
		var course: int = 3 + (hash(p) >> 9) % 4
		while course > 0 and y > 1:
			if _tombe(p.x, y, large, etage + 1):
				etage += 1
				chutes.append(Rect2i(p.x, y - PAROI + 1, large, PAROI))
				y -= PAROI
				course = 3 + (hash(p) >> 12) % 3
				continue
			var libre: bool = true   # the stream needs both its banks
			for x in range(p.x - 1, p.x + large + 1):
				libre = libre and niveau[y * w + x] == etage and paroi[y * w + x] == 0
			if not libre:
				break
			for x in range(p.x, p.x + large):
				ruisseau[y * w + x] = 1
			y -= 1
			course -= 1


## The cliff of `etage` whose foot is at y, whole over that width?
func _tombe(x0: int, y: int, large: int, etage: int) -> bool:
	if x0 < 1 or x0 + large >= w or y - PAROI < 1:
		return false
	for x in range(x0, x0 + large):
		for k in range(PAROI):
			var i: int = (y - k) * w + x
			if niveau[i] != etage or paroi[i] == 0:
				return false
		var dessus: int = (y - PAROI) * w + x
		if niveau[dessus] != etage or paroi[dessus] == 1:
			return false
	return true


# ================================================================ the ground around
## By cell of mountain, the open ground nearest to it (water when it touches some);
## the others keep theirs. For what shows under the rounded corners
func sols_autour() -> PackedInt32Array:
	var sol: PackedInt32Array = monde.terrain_type.slice(0, w * h)
	var front := PackedInt32Array()
	for i in range(w * h):
		if sol[i] == WorldMap.T_MONTAGNE:
			sol[i] = -1
		elif sol[i] != WorldMap.T_EAU:
			front.append(i)
	while not front.is_empty():
		var suivant := PackedInt32Array()
		for i in front:
			var x: int = i % w
			for v: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w if i + w < w * h else -1]:
				if v >= 0 and sol[v] == -1:
					sol[v] = sol[i] if sol[i] in [WorldMap.T_PLAINE, WorldMap.T_HERBES, WorldMap.T_TERRE, WorldMap.T_DESERT, WorldMap.T_NEIGE] else WorldMap.T_PLAINE
					suivant.append(v)
		front = suivant
	for i in range(w * h):
		if sol[i] == -1:
			sol[i] = WorldMap.T_EAU
	return sol


func _touche_eau(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if x + dx >= 0 and y + dy >= 0 and x + dx < w and y + dy < h and monde.terrain_type[(y + dy) * w + x + dx] == WorldMap.T_EAU:
				return true
	return false


## What the ground layer shows under the mountains
func sous_les_massifs(vis: PackedInt32Array, sols: PackedInt32Array) -> void:
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			if niveau[i] > 0:
				vis[i] = WorldMap.T_EAU if _touche_eau(x, y) else sols[i]


# ================================================================ drawing
func _sol_de(sols: PackedInt32Array, x: int, y: int) -> int:
	@warning_ignore("integer_division")
	var i: int = mini(y / PAYS_COTE * PAYS_COTE + PAYS_COTE / 2, h - 1) * w + mini(x / PAYS_COTE * PAYS_COTE + PAYS_COTE / 2, w - 1)
	if niveau[i] == 0:
		i = y * w + x
	var pays: int = {WorldMap.T_NEIGE: NEIGE, WorldMap.T_DESERT: SABLE}.get(sols[i], HERBE)
	return ETAGE_SOL[pays][niveau[y * w + x] - 1]


func couches(mz: TerrainMZ, sols: PackedInt32Array) -> Array[Node2D]:
	_construire(mz)
	var n: int = mz._nb_formes
	var out: Array[Node2D] = []
	var ombre := _Ombre.new()
	ombre.cote = monde.tile_w
	for y in range(h):
		for x in range(1, w):
			if niveau[y * w + x] == 0 and niveau[y * w + x - 1] > 0:
				ombre.cases.append(Vector2i(x, y))
	out.append(ombre)
	var sol := PackedByteArray()
	sol.resize(w * h)
	for y in range(h):
		for x in range(w):
			if niveau[y * w + x] > 0:
				sol[y * w + x] = _sol_de(sols, x, y)
	for etage in range(1, ETAGES + 1):
		var c: TileMapLayer = mz._nouvelle_couche(monde, _tileset)
		c.material = materiau()
		# a terrace goes on under the next one, whose rounded corners show it
		for y in range(h):
			for x in range(w):
				var i: int = y * w + x
				if niveau[i] < etage or (niveau[i] > etage and not _au_bord(x, y, etage + 1)):
					continue
				if niveau[i] == etage and paroi[i] == 1:
					var m: int = 0
					for v: Array in [[0, -1, 1], [0, 1, 2], [-1, 0, 4], [1, 0, 8]]:
						if _mur_en(x + v[0], y + v[1], etage):
							m |= v[2]
					c.set_cell(Vector2i(x, y), 0, Vector2i(n + m, sol[i] * 4))
				else:
					var g: int = _sol_etage(sols, x, y, etage)
					c.set_cell(Vector2i(x, y), 0, Vector2i(_formes[_masque(x, y, etage)], g * 4))
		out.append(c)
	var eaux: TileMapLayer = mz._nouvelle_couche(monde, _tileset)
	eaux.material = materiau()
	for i: int in ruisseau:
		var m: int = 0
		for v: Array in [[0, -1, 1], [0, 1, 2], [-1, 0, 4], [1, 0, 8], [-1, -1, 16], [1, -1, 32], [-1, 1, 64], [1, 1, 128]]:
			var j: int = i + int(v[1]) * w + int(v[0])
			if ruisseau.has(j) or _en_chute(j):
				m |= v[2]
		eaux.set_cell(Vector2i(i % w, i / w), 0, Vector2i(_formes[m], sol[i] * 4 + 1))
	for r in chutes:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				eaux.set_cell(Vector2i(x, y), 0, Vector2i((1 if x > r.position.x else 0) | (2 if x < r.end.x - 1 else 0), SOLS.size() * 4))
	out.append(eaux)
	out.append_array(_decorer(mz, sol))
	if not bassins.is_empty():
		var e := _Ecume.new()
		e.bassins = bassins
		e.cote = monde.tile_w
		out.append(e)
	monde.sommets = _sommets(sol)
	return out


func _sol_etage(sols: PackedInt32Array, x: int, y: int, etage: int) -> int:
	var i: int = y * w + x
	var vrai: int = niveau[i]
	niveau[i] = etage
	var s: int = _sol_de(sols, x, y)
	niveau[i] = vrai
	return s


func _en_chute(i: int) -> bool:
	var v := Vector2i(i % w, i / w)
	return chutes.any(func(r: Rect2i) -> bool: return r.has_point(v))


func _mur_en(x: int, y: int, etage: int) -> bool:
	if x < 0 or y < 0 or x >= w or y >= h:
		return true
	return niveau[y * w + x] == etage and paroi[y * w + x] == 1


## A cell of the terrace `etage` just inside its edge
func _au_bord(x: int, y: int, etage: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var a: int = x + dx
			var b: int = y + dy
			if a >= 0 and b >= 0 and a < w and b < h and niveau[b * w + a] < etage:
				return true
	return false


func _masque(x: int, y: int, etage: int) -> int:
	var m: int = 0
	for v: Array in [[0, -1, 1], [0, 1, 2], [-1, 0, 4], [1, 0, 8], [-1, -1, 16], [1, -1, 32], [-1, 1, 64], [1, 1, 128]]:
		var a: int = x + int(v[0])
		var b: int = y + int(v[1])
		if a < 0 or b < 0 or a >= w or b >= h or niveau[b * w + a] > etage or (niveau[b * w + a] == etage and paroi[b * w + a] == 0):
			m |= v[2]
	return m


## Where trees may stand up there: 1 grass, 2 snow, 3 bare rock (a few), away from the rims and the streams
func _sommets(sol: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	for y in range(3, h - 1):
		for x in range(1, w - 1):
			var i: int = y * w + x
			if niveau[i] == 0 or paroi[i] == 1 or sol[i] == SABLE:
				continue
			var libre: bool = true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var j: int = i + dy * w + dx
					libre = libre and niveau[j] == niveau[i] and paroi[j] == 0 and not ruisseau.has(j)
			if libre:
				out[i] = 2 if sol[i] == NEIGE else 3 if sol[i] == ROC else 1
	return out


## Boulders and tufts on the tops, rocks at the foot of the falls
func _decorer(mz: TerrainMZ, sol: PackedByteArray) -> Array[Node2D]:
	var out: Array[Node2D] = []
	if mz._tex_decor == null:
		return out
	var noeuds: Dictionary = {}
	var poser := func(tuile: Vector2i, v: Vector2, cote: float) -> void:
		var k := Vector2i(v / float(TerrainMZ.CHUNK_DECOR * monde.tile_w))
		if not noeuds.has(k):
			var d := TerrainMZ._Decors.new()
			d.texture = mz._tex_decor
			d.material = materiau()
			d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			noeuds[k] = d
			out.append(d)
		noeuds[k].cibles.append(Rect2(v - Vector2(cote * 0.5, cote), Vector2(cote, cote)))
		noeuds[k].sources.append(mz._rect_decor[tuile])
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i: int = y * w + x
			if niveau[i] == 0 or paroi[i] == 1 or ruisseau.has(i) or _au_bord(x, y, niveau[i]):
				continue
			var de: int = hash(Vector2i(x * 71 + 3, y * 29 + 8)) & 0x7FFFFFFF
			if de % 100 >= (20 if sol[i] == ROC else 9):
				continue
			var l: Array[Vector2i] = ROCHERS_NEIGE if sol[i] == NEIGE else ROCHERS if sol[i] != HERBE or de / 100 % 3 == 0 else FLEURS
			poser.call(l[de / 1000 % l.size()], Vector2((x + 0.5) * monde.tile_w + de / 7 % 7 - 3, (y + 1) * monde.tile_h + de / 50 % 5 - 2), 18.0)
	for r in bassins:
		for cote: float in [-1.0, 1.0]:
			var x: float = (r.position.x if cote < 0.0 else r.end.x) * monde.tile_w + cote * 5.0
			poser.call(ROCHERS[0], Vector2(x, r.end.y * monde.tile_h + 7.0), 17.0)
	return out


## The shade of the cliffs on the ground to their right, as RPG Maker lays it
class _Ombre extends Node2D:
	var cases: Array[Vector2i] = []
	var cote: float = 16.0

	func _draw() -> void:
		for c in cases:
			draw_rect(Rect2(Vector2(c) * cote, Vector2(cote * 0.5, cote)), Color(0.0, 0.0, 0.05, 0.3))


# ================================================================ foam
## Where the falls hit the lake: flat specks on the tile's pixels, as the shore's foam
class _Ecume extends Node2D:
	const IMAGES: float = 9.0          # per second
	var bassins: Array[Rect2i] = []
	var cote: float = 16.0
	var _image: int = -1

	func _process(_delta: float) -> void:
		var i: int = int(Time.get_ticks_msec() / 1000.0 * IMAGES)
		if i != _image and is_visible_in_tree():
			_image = i
			queue_redraw()

	func _draw() -> void:
		var vue: Rect2 = (get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()).grow(80.0)
		for r in bassins:
			var g: float = r.position.x * cote
			var l: float = r.size.x * cote
			var y: float = r.end.y * cote
			if not vue.has_point(Vector2(g, y)):
				continue
			for k in range(int(l * 1.5)):
				var de: int = hash(Vector3i(k, r.position.x * 31 + r.position.y, 0)) & 0x7FFFFFFF
				var age: float = fposmod(_image / IMAGES * (0.9 + de % 50 / 100.0) + de % 97 / 97.0, 1.0)
				var ecart: float = (de / 97 % 200 / 100.0 - 1.0)
				var p := Vector2(g + l * 0.5 + ecart * (l * 0.42 + age * 9.0), y - 2.0 + age * (6.0 + de / 5000 % 8) - (3.0 if de % 5 == 0 else 0.0))
				p = (p * 1.5).floor() / 1.5
				var t: float = (3.4 if de % 3 == 0 else 2.0) * (1.0 - age * 0.45)
				draw_rect(Rect2(p, Vector2(t * 1.4, t)), Color(0.93, 0.98, 1.0, 0.85 * (1.0 - age)) if de % 2 == 0 else Color(0.62, 0.86, 0.96, 0.7 * (1.0 - age)))
