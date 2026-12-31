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
const IMAGES_CHUTE: int = 8            # frames in which the falling water goes down one cell
const ETAGE_SOL: Array = [[ROC, HERBE, NEIGE], [ROC, SABLE, ROC], [ROC, ROC, NEIGE], [ROC, NEIGE, NEIGE]]   # by the ground around, then by terrace: bare rock first, seen from every side
const GRIS: float = 0.62               # MZ's golden rock pulled to grey
const CLARTE: float = 1.45             # and lighter: its cliffs are nearly black on our ground
const DUREE_CHUTE: float = 0.075
# The lakes the falls come from, on the terraces: the largest that fits [width, height]
const LACS: Array[Vector2i] = [Vector2i(10, 5), Vector2i(8, 5), Vector2i(8, 4), Vector2i(7, 4), Vector2i(6, 3), Vector2i(5, 3)]
const COURS_MAX: int = 5               # cells of stream at most between a lake and its fall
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
var ruisseau: Dictionary = {}          # cells of the streams and of their lakes
var lacs: Array[Rect2i] = []           # where each of the falls comes from
var _reserve := PackedByteArray()      # 1: no terrace above the first, a lake needs the room
var _creuses: bool = false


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
	_accorder(feuilles["Outside_A1"])
	var n: int = mz._nb_formes
	var chute0: int = SOLS.size() * 4
	var lignes: int = chute0 + IMAGES_CHUTE
	var atlas := Image.create((n + 16) * TerrainMZ.PAS, lignes * TerrainMZ.PAS, false, Image.FORMAT_RGBA8)
	for s in range(SOLS.size()):
		for col in range(n):
			mz._poser(atlas, mz._composer(feuilles["Outside_A4"], Vector2i(SOLS[s][0], HAUT_Y), cles[col], null), col, s * 4)
			for i in range(3):
				mz._poser(atlas, mz._composer(feuilles["Outside_A1"], SOLS[s][1] + Vector2i(i * 96, 0), cles[col], null), col, s * 4 + 1 + i)
		for m in range(16):
			mz._poser(atlas, _mur(feuilles["Outside_A4"], Vector2i(SOLS[s][0], MUR_Y), m), n + m, s * 4)
	# the falls: a column by ground, row of the cliff and side (_colonne_chute)
	for g in range(SOLS.size()):
		var bords: Array[Image] = []
		for m in range(4):   # the stream that runs down, by its banks
			bords.append(mz._composer(feuilles["Outside_A1"], SOLS[g][1], cles[_formes[_voisins_droits(m)]], null))
		for rang in range(PAROI):
			for m in range(4):
				for i in range(IMAGES_CHUTE):
					mz._poser(atlas, _chute(bords[m], bords[3], rang, m, i), _colonne_chute(g, rang, m), chute0 + i)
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
	for col in range(SOLS.size() * PAROI * 4):
		_animer(src, Vector2i(col, chute0), DUREE_CHUTE, IMAGES_CHUTE)
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(T, T)
	_tileset.add_source(src, 0)


static func _animer(src: TileSetAtlasSource, co: Vector2i, duree: float, images: int = 3) -> void:
	src.create_tile(co)
	src.set_tile_animation_columns(co, 1)
	src.set_tile_animation_frames_count(co, images)
	for i in range(images):
		src.set_tile_animation_frame_duration(co, i, duree)


## rang: 0 at the lip, PAROI - 1 at the foot. cotes: 1 water on the left, 2 on the right
static func _colonne_chute(sol: int, rang: int, cotes: int) -> int:
	return (sol * PAROI + rang) * 4 + cotes


## The neighbours (as in _masque) of a stream cell that runs down
static func _voisins_droits(cotes: int) -> int:
	return 3 | (4 | 16 | 64 if cotes & 1 else 0) | (8 | 32 | 128 if cotes & 2 else 0)


static func _est_eau(p: Color) -> bool:
	return p.a > 0.5 and p.b - p.r > 0.18 and p.g <= p.b + 0.05


## A cell of falling water: the stream's own water, between the stream's own
## banks, drawn out in threads that go down. Nothing beside it: the cliff shows
static func _chute(cours: Image, plein: Image, rang: int, cotes: int, image: int) -> Image:
	var tuile := Image.create(T, T, false, Image.FORMAT_RGBA8)
	var gauche: int = 0
	var droite: int = T - 1
	if not cotes & 1:
		gauche = _berge(cours, 0, 1)
	if not cotes & 2:
		droite = _berge(cours, T - 1, -1)
	var eau := Color(0, 0, 0)
	for k in range(T):
		eau += plein.get_pixel(k, (k * 7) % T) / T
	eau.a = 1.0
	var ecume: Color = eau.lerp(Color(0.80, 0.96, 1.0), 0.72)
	var glisse: int = image * T / IMAGES_CHUTE
	for x in range(gauche, droite + 1):
		var fil: int = hash(Vector2i(x / 2, 77)) & 0xFFFF      # threads two pixels wide
		var bord: int = mini(x - gauche if not cotes & 1 else T, droite - x if not cotes & 2 else T)
		for y in range(T):
			var v: int = posmod(y - glisse + fil % T, T)       # goes round in a cell: no seam
			var p: Color = eau.darkened(0.10 if fil % 3 == 0 else 0.0)
			var long: int = 10 + fil / 48 % 16
			if v < long:
				p = eau.lerp(ecume, 0.38 if fil % 5 < 3 else 0.62)
			elif v < long + 5:
				p = eau.lerp(ecume, 0.18)
			elif v > T - 7 and fil % 4 == 1:
				p = eau.darkened(0.2)
			if bord < 2:
				p = eau.darkened(0.32)                         # the shade against the rock
			elif bord < 4 and v < 30:
				p = eau.lerp(ecume, 0.6)                       # as along the banks of the stream
			if rang == 0:   # still the stream at the lip, then it bends
				var lame: int = 5 + fil % 3
				if y < lame:
					p = plein.get_pixel(x, y)
				elif y < lame + 3:
					p = eau.lerp(ecume, 0.8)
			if rang == PAROI - 1 and y > T - 5 - fil % 9:
				p = p.lerp(ecume, 0.75)
			p.a = 1.0
			tuile.set_pixel(x, y, p)
	return tuile


## Where the water begins, from one side of the tile: the middle of what its rows say
static func _berge(cours: Image, depart: int, sens: int) -> int:
	var l: Array[int] = []
	for y in range(T):
		var x: int = depart
		while x > 0 - (1 if sens > 0 else 0) and x < T - (1 if sens > 0 else 0) and not _est_eau(cours.get_pixel(x, y)):
			x += sens
		l.append(x)
	l.sort()
	return l[T / 2]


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


## The stream of the bare rock in the blue of the others: they run into each other
static func _accorder(img: Image) -> void:
	var moyenne := func(o: Vector2i) -> Color:
		var m := Color(0, 0, 0)
		for k in range(T):
			m += img.get_pixel(o.x + T - Q + k, o.y + 2 * T + (k * 7) % Q) / T
		return m
	var de: Color = moyenne.call(SOLS[ROC][1])
	var vers: Color = moyenne.call(SOLS[HERBE][1])
	var zone := Rect2i(SOLS[ROC][1], Vector2i(288, 144))
	for y in range(zone.position.y, zone.end.y):
		for x in range(zone.position.x, zone.end.x):
			var p: Color = img.get_pixel(x, y)
			var part: float = smoothstep(0.0, 0.25, p.b - p.r)
			if part > 0.0:
				img.set_pixel(x, y, p.lerp(Color(clampf(p.r + vers.r - de.r, 0.0, 1.0), clampf(p.g + vers.g - de.g, 0.0, 1.0), clampf(p.b + vers.b - de.b, 0.0, 1.0), p.a), part))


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
	m._reserve.resize(m.w * m.h)
	m._etager()
	m._trouver_chutes()
	if m._creuses:   # some lakes asked for room: the terraces again, without what was in their way
		m.niveau.fill(0)
		m.paroi.fill(0)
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
				if dessus[y * w + x] == 0 or _reserve[y * w + x] == 1:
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


## Falls over the cliffs that stand in a lake. Each comes from another lake, on
## a terrace above: where there is no room for one, there is no fall
func _trouver_chutes() -> void:
	chutes.clear()
	bassins.clear()
	lacs.clear()
	ruisseau.clear()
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
	var demandes: Array[Vector2i] = []
	for p in pieds:
		var pris := func(q: Vector2i) -> bool: return Vector2(q - p).length() < ECART_CHUTES
		if bassins.any(func(r: Rect2i) -> bool: return pris.call(Vector2i(r.position.x, r.end.y - 1))) or demandes.any(pris):
			continue
		var large: int = 2 + (hash(p) >> 5) % 2
		if _remonter(p, large) or (large == 3 and _remonter(p, 2)):
			continue
		if not _creuses and _tombe(p.x, p.y, 2, 1):
			var lac: Rect2i = _lac(p.x, p.y - PAROI, 2, 1, true)
			if lac.size.x > 0:
				demandes.append(p)
				var zone: Rect2i = lac.grow(1).merge(Rect2i(p.x - 1, p.y - PAROI, 4, 1))
				for y in range(zone.position.y, zone.end.y):
					for x in range(zone.position.x, zone.end.x):
						_reserve[y * w + x] = 1
	_creuses = not demandes.is_empty()


## From the foot of a cliff up to the best lake: over one cliff or several
func _remonter(p: Vector2i, large: int) -> bool:
	var sauts: Array[Rect2i] = []
	var cours: Array[Vector2i] = []
	var mieux: int = -1
	var lac := Rect2i()
	var nb_sauts: int = 0
	var nb_cours: int = 0
	var y: int = p.y
	for etage in range(1, ETAGES + 1):
		if not _tombe(p.x, y, large, etage):
			break
		sauts.append(Rect2i(p.x, y - PAROI + 1, large, PAROI))
		y -= PAROI
		var essai: Rect2i = _lac(p.x, y, large, etage, false)
		if essai.size.x > 0:
			var note: int = essai.get_area() + 14 * etage
			if note > mieux:
				mieux = note
				lac = essai
				nb_sauts = sauts.size()
				nb_cours = cours.size()
		# on to the next cliff
		var pas: int = 0
		while pas < COURS_MAX + 2 and _rive_libre(p.x, y, large, etage):
			cours.append(Vector2i(p.x, y))
			y -= 1
			pas += 1
	if mieux < 0:
		return false
	chutes.append_array(sauts.slice(0, nb_sauts))
	bassins.append(sauts[0])
	lacs.append(lac)
	for v: Vector2i in cours.slice(0, nb_cours):
		_mouiller(v, large)
	for b in range(lac.end.y, sauts[nb_sauts - 1].position.y):
		_mouiller(Vector2i(p.x, b), large)
	# the lake: its corners rounded, each in its own way
	for b in range(lac.size.y):
		var coin: int = 1 if b == 0 or (b == lac.size.y - 1 and lac.size.y > 3) else 0
		var de: int = hash(lac.position + Vector2i(b, 5)) >> 4
		var g: int = coin + (de % 2 if coin and lac.size.x > 6 else 0)
		var d: int = coin + (de / 2 % 2 if coin and lac.size.x > 6 else 0)
		for a in range(g, lac.size.x - d):
			ruisseau[(lac.position.y + b) * w + lac.position.x + a] = 1
	return true


func _mouiller(v: Vector2i, large: int) -> void:
	for x in range(v.x, v.x + large):
		ruisseau[v.y * w + x] = 1


## A row of stream with both its banks on that terrace?
func _rive_libre(x0: int, y: int, large: int, etage: int) -> bool:
	return y > 1 and _plat(Rect2i(x0 - 1, y, large + 2, 1), etage, false)


## Flat and dry. creuser: or could be, without the terraces above the first
func _plat(r: Rect2i, etage: int, creuser: bool) -> bool:
	if r.position.x < 1 or r.position.y < 1 or r.end.x >= w or r.end.y >= h:
		return false
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i: int = y * w + x
			if ruisseau.has(i) or (niveau[i] == etage and paroi[i] == 1) or (niveau[i] != etage and not (creuser and niveau[i] > etage)):
				return false
	return true


## The largest lake whose stream reaches the lip (x0, y) of a fall; empty if none
func _lac(x0: int, y: int, large: int, etage: int, creuser: bool) -> Rect2i:
	for taille in LACS:
		for cours in range(1, COURS_MAX + 1):
			if not _plat(Rect2i(x0 - 1, y - cours + 1, large + 2, cours), etage, creuser):
				break
			var marge: int = taille.x - large - 4   # the stream leaves it between its corners
			for k in range(maxi(marge, 0) + 1):
				var glisse: int = (k + (hash(Vector2i(x0, y)) >> 3) % (marge + 1)) % (marge + 1) if marge > 0 else 0
				var r := Rect2i(x0 - (2 if marge >= 0 else 1) - glisse, y - cours - taille.y + 1, taille.x, taille.y)
				if _plat(r.grow(1), etage, creuser):
					return r
	return Rect2i()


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
	out.append(eaux)
	var tombees: TileMapLayer = mz._nouvelle_couche(monde, _tileset)   # no ripples on them: no material
	tombees.material = null
	for r in chutes:
		var g: int = sol[(r.position.y - 1) * w + r.position.x]   # as wide as the stream that comes to it
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var cotes: int = (1 if x > r.position.x else 0) | (2 if x < r.end.x - 1 else 0)
				tombees.set_cell(Vector2i(x, y), 0, Vector2i(_colonne_chute(g, y - r.position.y, cotes), SOLS.size() * 4))
	out.append(tombees)
	out.append_array(_decorer(mz, sol))
	if not chutes.is_empty():
		var e := _Ecume.new()
		e.pieds = chutes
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
			for dy in range(-4, -1):   # nor a tree that would hide them
				for dx in range(-1, 2):
					libre = libre and (y + dy < 0 or not ruisseau.has(i + dy * w + dx))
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
			var x: float = (r.position.x if cote < 0.0 else r.end.x) * monde.tile_w + cote * 2.0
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
	const IMAGES: float = 8.0          # per second
	const PX: float = 1.0 / 3.0        # a pixel of the tiles
	const BERGE: float = 5.0           # px: the banks on each side
	var pieds: Array[Rect2i] = []
	var cote: float = 16.0
	var _image: int = -1

	func _process(_delta: float) -> void:
		var i: int = int(Time.get_ticks_msec() / 1000.0 * IMAGES)
		if i != _image and is_visible_in_tree():
			_image = i
			queue_redraw()

	func _draw() -> void:
		var vue: Rect2 = (get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()).grow(80.0)
		for r in pieds:
			var g: float = r.position.x * cote + BERGE
			var l: float = r.size.x * cote - 2.0 * BERGE
			var y: float = r.end.y * cote
			if not vue.has_point(Vector2(g, y)):
				continue
			# a boiling line at the foot, then short ripples that go off and fade
			for k in range(int(l / 2.0)):
				var de: int = hash(Vector3i(k, r.position.x, r.position.y + _image / 2 * 7)) & 0x7FFFFFFF
				_trait(Vector2(g + k * 2.0, y - 2.0 + de % 3), Vector2(2.0, 1.0 + de / 7 % 3), 0.75 if de % 3 else 0.5)
			for k in range(4):
				var age: float = fposmod(_image / IMAGES * 0.55 + k / 4.0, 1.0)
				var demi: float = l * 0.5 - 1.0 + age * 2.0
				for n in range(5):
					var de: int = hash(Vector3i(k * 5 + n, r.position.x, r.position.y)) & 0x7FFFFFFF
					var a: float = (n - 2) / 2.0
					_trait(Vector2(g + l * 0.5 + a * demi - 2.0 + de % 3, y + 2.0 + age * 9.0 - absf(a) * 2.5), Vector2(2.0 + de / 3 % 4, 0.7), 0.6 * (1.0 - age))

	func _trait(p: Vector2, t: Vector2, force: float) -> void:
		draw_rect(Rect2((p / PX).round() * PX, (t / PX).round() * PX), Color(0.62, 0.90, 0.98, force))
