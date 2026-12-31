class_name MassifsRendu
extends RefCounted
## The ranges of the generated worlds (Massifs) drawn as high ground: terraces
## one above the other, each with its cliff on the south side, peaks on the
## widest ones. Streams run on them and fall into the lakes below. All of it
## stands on the mountain cells and follows from them alone.
## Our own drawings: Decors/Massifs_sols (rock face, tops, waters, noises: tiles
## of 256 px without seams) and Decors/Massifs (peaks, boulders, plants; summer
## then snow). The outlines are not made of tiles: massifs.gdshader reads the
## relief, smoothed, from two small textures (_champs).

const PAROI: int = 3                   # cells: the height of a cliff
const ETAGES: int = 3
const RETRAIT: int = 1                 # cells from a terrace's rim to the next cliff
const PAYS_COTE: int = 6               # cells: the tops take their colour by squares of that size
const HERBE: int = 0
const SABLE: int = 1
const ROC: int = 2
const NEIGE: int = 3
const ETAGE_SOL: Array = [[ROC, HERBE, NEIGE], [ROC, SABLE, ROC], [ROC, ROC, NEIGE], [ROC, NEIGE, NEIGE]]   # by the ground around, then by terrace: bare rock first, seen from every side
# The lakes the falls come from, on the terraces: the largest that fits [width, height]
const LACS: Array[Vector2i] = [Vector2i(10, 5), Vector2i(8, 5), Vector2i(8, 4), Vector2i(7, 4), Vector2i(6, 3), Vector2i(5, 3)]
const COURS_MAX: int = 5               # cells of stream at most between a lake and its fall
const ECART_CHUTES: int = 9            # cells between two falls
const DOSSIER: String = "res://assets/images/Decors/"
const COUCHE: int = 256                # px of a side of the seamless tiles
const COUCHES: int = 8                 # rock face, bare top, grass, snow, sand, fall, water, noises
const CHUNK: int = 32                  # cells per side of a node (culled alone)
const BLOC: int = 8                    # cells: what is painted at once
const CASE := Vector2(144.0, 128.0)      # of the sheet Massifs
const PIED := Vector2(72.0, 123.0)      # the foot in it
const FINESSE: float = 3.0
# The peaks: drawing, flat cells it wants, rows behind it that must be mountain, cells around without another
const PICS: Array = [[0, 9, 7, 10.0], [1, 8, 6, 9.0], [2, 6, 6, 8.0], [3, 7, 5, 8.0], [4, 5, 4, 7.0], [5, 5, 3, 6.0]]
const ECART_PICS: float = 10.0         # the largest of them
const BLOCS: Array[int] = [6, 7, 8, 9, 9]
const PLANTES: Array[int] = [10, 11, 12, 13]
const EBOULIS: Array[int] = [14, 15, 16]

static var _materiau: ShaderMaterial
static var _tex: Texture2D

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
var pics: Array = []                    # [foot in px, drawing, cell]


# ================================================================ the drawings
static func materiau() -> ShaderMaterial:
	if _materiau == null:
		_materiau = ShaderMaterial.new()
		_materiau.shader = load("res://scripts/rendering/massifs.gdshader")
		var img: Image = (load(DOSSIER + "Massifs_sols.png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var l: Array[Image] = []
		for k in range(COUCHES):
			var c: Image = img.get_region(Rect2i(k * COUCHE, 0, COUCHE, COUCHE))
			c.generate_mipmaps()
			l.append(c)
		var a := Texture2DArray.new()
		a.create_from_images(l)
		_materiau.set_shader_parameter("sols", a)
	return _materiau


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


## More water than open ground around the cell
func _plutot_eau(x: int, y: int) -> bool:
	var eau: int = 0
	var terre: int = 0
	for b in range(maxi(y - 1, 0), mini(y + 2, h)):
		for a in range(maxi(x - 1, 0), mini(x + 2, w)):
			var t: int = monde.terrain_type[b * w + a]
			if t == WorldMap.T_EAU:
				eau += 1
			elif t != WorldMap.T_MONTAGNE:
				terre += 1
	return eau > terre


## What the ground layer shows under the mountains
func sous_les_massifs(vis: PackedInt32Array, sols: PackedInt32Array) -> void:
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			if niveau[i] > 0:
				vis[i] = WorldMap.T_EAU if _plutot_eau(x, y) else sols[i]


# ================================================================ drawing
## The ground around, the same for a whole square of PAYS_COTE cells
func _pays(sols: PackedInt32Array, x: int, y: int) -> int:
	@warning_ignore("integer_division")
	var i: int = mini(y / PAYS_COTE * PAYS_COTE + PAYS_COTE / 2, h - 1) * w + mini(x / PAYS_COTE * PAYS_COTE + PAYS_COTE / 2, w - 1)
	return sols[i] if niveau[i] > 0 else sols[y * w + x]


func _sol_de(sols: PackedInt32Array, x: int, y: int) -> int:
	var pays: int = {WorldMap.T_NEIGE: NEIGE, WorldMap.T_DESERT: SABLE}.get(_pays(sols, x, y), HERBE)
	return ETAGE_SOL[pays][niveau[y * w + x] - 1]


func couches(sols: PackedInt32Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var sol := PackedByteArray()
	sol.resize(w * h)
	for y in range(h):
		for x in range(w):
			if niveau[y * w + x] > 0:
				sol[y * w + x] = _sol_de(sols, x, y)
	_champs(sols)
	out.append_array(_surfaces())
	if not chutes.is_empty():
		var e := _Ecume.new()
		e.pieds = chutes
		e.cote = monde.tile_w
		out.append(e)
	monde.sommets = _sommets(sol)
	_dresser_pics(sol)
	out.append_array(_decorer(sol))
	return out


## The relief as the shader reads it: by cell, 8 values of one byte in one
## integer (cliff and top of each terrace, water, climate), smoothed all at once
## by the weights 1 4 1 in both directions. A whole cell is worth 36 x 3
func _champs(sols: PackedInt32Array) -> void:
	var n: int = w * h
	var brut := PackedInt64Array()
	brut.resize(n)
	var utile := PackedByteArray()   # the mountains and one cell around
	utile.resize(n)
	for i in range(n):
		var e: int = niveau[i]
		var pays: int = _pays(sols, i % w, i / w) if e > 0 else sols[i]
		var v: int = (2 if pays == WorldMap.T_NEIGE else 0 if pays == WorldMap.T_DESERT else 1) << 56
		if e > 0:
			for k in range(e):
				v |= (1 << (16 * k)) | ((1 << (16 * k + 8)) if k < e - 1 or paroi[i] == 0 else 0)
			var x: int = i % w
			for j: int in [i - w - 1, i - w, i - w + 1, i - 1, i, i + 1, i + w - 1, i + w, i + w + 1]:
				if j >= 0 and j < n and absi(j % w - x) < 2:
					utile[j] = 1
		brut[i] = v
	for i: int in ruisseau:
		brut[i] |= 1 << 48
	for r in chutes:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				brut[y * w + x] |= 1 << 48
	var a := PackedByteArray()
	a.resize(n * 4)
	var b := PackedByteArray()
	b.resize(n * 4)
	for i in range(n):
		if utile[i] == 0:
			continue
		var x: int = i % w
		var g: int = -1 if x > 0 else 0
		var d: int = 1 if x < w - 1 else 0
		var haut: int = i - w if i >= w else i
		var bas: int = i + w if i + w < n else i
		var v: int = 3 * (brut[haut + g] + 4 * brut[haut] + brut[haut + d] + 4 * (brut[i + g] + 4 * brut[i] + brut[i + d]) + brut[bas + g] + 4 * brut[bas] + brut[bas + d])
		a.encode_u32(i * 4, v & 0xFFFFFFFF)
		b.encode_u32(i * 4, (v >> 32) & 0xFFFFFFFF)
	var m: ShaderMaterial = materiau()
	for k in range(2):
		var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, a if k == 0 else b)
		if n < 700 * 700:   # rounder curves
			img.resize(w * 2, h * 2, Image.INTERPOLATE_CUBIC)
		m.set_shader_parameter("champ_a" if k == 0 else "champ_b", ImageTexture.create_from_image(img))
	m.set_shader_parameter("monde", Vector2(w * monde.tile_w, h * monde.tile_h))


func _surfaces() -> Array[Node2D]:
	var out: Array[Node2D] = []
	var pris: Dictionary = {}   # the blocks with mountain, or in the shade of some
	for i in range(w * h):
		if niveau[i] > 0:
			var x: int = i % w
			var y: int = i / w
			pris[Vector2i(x / BLOC, y / BLOC)] = true
			pris[Vector2i(mini(x + 1, w - 1) / BLOC, mini(y + 1, h - 1) / BLOC)] = true
	var noeuds: Dictionary = {}
	for b: Vector2i in pris:
		var k: Vector2i = b * BLOC / CHUNK
		if not noeuds.has(k):
			var s := _Surface.new()
			s.material = materiau()
			noeuds[k] = s
			out.append(s)
		noeuds[k].cases.append(Rect2(Vector2(b * BLOC * monde.tile_w), Vector2(BLOC, BLOC) * monde.tile_w))
	return out


class _Surface extends Node2D:
	var cases: Array[Rect2] = []

	func _draw() -> void:
		for r in cases:
			draw_rect(r, Color.WHITE)


func _en_chute(i: int) -> bool:
	var v := Vector2i(i % w, i / w)
	return chutes.any(func(r: Rect2i) -> bool: return r.has_point(v))


## A cell of the terrace `etage` just inside its edge
func _au_bord(x: int, y: int, etage: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var a: int = x + dx
			var b: int = y + dy
			if a >= 0 and b >= 0 and a < w and b < h and niveau[b * w + a] < etage:
				return true
	return false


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


## The peaks: the largest first, where the ground is flat under them, and with
## mountain behind: nobody walks there, who would be drawn over them
func _dresser_pics(sol: PackedByteArray) -> void:
	var pris: Dictionary = {}   # by squares of ECART_PICS cells
	var crete := FastNoiseLite.new()   # they stand in groups, with open ground between
	crete.seed = 12
	crete.frequency = 0.035
	for p: Array in PICS:
		var demi: int = int(p[1]) / 2
		for y in range(int(p[2]) + 1, h - 2):
			for x in range(demi + 1, w - demi - 1):
				var i: int = y * w + x
				if niveau[i] == 0 or paroi[i] == 1 or sol[i] == SABLE:
					continue
				var de: int = hash(Vector2i(x * 13 + 1, y * 41 + 6)) & 0x7FFFFFFF
				if de % 100 >= (30 if niveau[i] > 1 else 10) or crete.get_noise_2d(x, y) < -0.08 or not _porte(i, demi, int(p[2])):
					continue
				var v := Vector2(x, y)
				var k := Vector2i(v / ECART_PICS)
				var libre: bool = true
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						for q: Vector2 in pris.get(k + Vector2i(dx, dy), []):
							libre = libre and q.distance_to(v) >= float(p[3])
				if not libre:
					continue
				if not pris.has(k):
					pris[k] = []
				pris[k].append(v)
				pics.append([Vector2((x + 0.5) * monde.tile_w + de / 100 % 7 - 3, (y + 1) * monde.tile_h - 3), int(p[0]), i])
				for dy in range(-int(p[2]) - 1, 3):   # no tree over it
					for dx in range(-demi - 1, demi + 2):
						var j: int = i + dy * w + dx
						if j >= 0 and j < w * h:
							monde.sommets[j] = 0


func _porte(i: int, demi: int, derriere: int) -> bool:
	for dy in range(-1, 1):
		for dx in range(-demi, demi + 1):
			var j: int = i + dy * w + dx
			if niveau[j] != niveau[i] or paroi[j] == 1 or ruisseau.has(j):
				return false
	for dy in range(2, derriere + 1):
		for dx in range(-demi + 1, demi):
			var j: int = i - dy * w + dx
			if niveau[j] == 0 or ruisseau.has(j) or (niveau[j] > niveau[i] and paroi[j] == 0):
				return false
	return true


## The peaks, then boulders and tufts on the tops, scree under the cliffs and
## rocks at the foot of the falls. The far ones first
func _decorer(sol: PackedByteArray) -> Array[Node2D]:
	var objets: Array = []   # [foot, drawing, snow all the year]
	var occupes: Dictionary = {}
	for p: Array in pics:
		objets.append([p[0], p[1], sol[p[2]] == NEIGE])
		for dy in range(-2, 1):
			for dx in range(-4, 5):
				occupes[int(p[2]) + dy * w + dx] = true
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i: int = y * w + x
			if niveau[i] == 0 or ruisseau.has(i) or ruisseau.has(i + w) or ruisseau.has(i - w) or ruisseau.has(i - 1) or ruisseau.has(i + 1) or occupes.has(i) or _au_bord(x, y, niveau[i]):
				continue
			var de: int = hash(Vector2i(x * 71 + 3, y * 29 + 8)) & 0x7FFFFFFF
			var pied := Vector2((x + 0.5) * monde.tile_w + de / 7 % 9 - 4, (y + 1) * monde.tile_h + de / 50 % 5 - 3)
			if paroi[i] == 1:
				continue
			if de % 100 >= (15 if sol[i] == ROC else 13 if sol[i] == HERBE else 5):
				continue
			var plante: bool = sol[i] == HERBE and de / 100 % 5 > 0 or sol[i] == ROC and de / 100 % 5 == 0
			objets.append([pied, PLANTES[de / 1000 % PLANTES.size()] if plante else BLOCS[de / 1000 % BLOCS.size()], sol[i] == NEIGE])
	for y in range(1, h - 1):   # at the foot of the upper cliffs
		for x in range(2, w - 2):
			var i: int = y * w + x
			var de: int = hash(Vector2i(x * 17 + 9, y * 83 + 2)) & 0x7FFFFFFF
			if de % 100 < 8 and paroi[i] == 1 and niveau[i] > 1 and niveau[i + w] == niveau[i] - 1 and paroi[i + w] == 0 and niveau[i - 1 + w] == niveau[i + w] and niveau[i + 1 + w] == niveau[i + w] \
					and not ruisseau.has(i + w) and not ruisseau.has(i + w - 1) and not ruisseau.has(i + w + 1):
				objets.append([Vector2((x + 0.5) * monde.tile_w, (y + 1) * monde.tile_h + 7), EBOULIS[de / 100 % 3], sol[i + w] == NEIGE])
	for r in bassins:
		for cote: float in [-1.0, 1.0]:
			objets.append([Vector2((r.position.x if cote < 0.0 else r.end.x) * monde.tile_w + cote * 5.0, r.end.y * monde.tile_h + 3.0), BLOCS[1 if cote < 0.0 else 2], false])
	objets.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	if _tex == null:
		_tex = load(DOSSIER + "Massifs.png")
	var out: Array[Node2D] = []
	var noeuds: Dictionary = {}
	for o: Array in objets:
		var k := Vector2i(o[0] / float(CHUNK * monde.tile_w))
		if not noeuds.has(k):
			var n := _Objets.new()
			n.texture = _tex
			n.material = ForetRendu.materiau()
			n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			noeuds[k] = n
			out.append(n)
		noeuds[k].objets.append(o)
	return out


class _Objets extends Node2D:
	var texture: Texture2D
	var objets: Array = []

	func _draw() -> void:
		for o: Array in objets:
			draw_texture_rect_region(texture, Rect2((o[0] as Vector2).round() - PIED, CASE), Rect2(Vector2(int(o[1]) * CASE.x, 0.0) * FINESSE, CASE * FINESSE), Color(0.0 if o[2] else 1.0, 1.0, 1.0))


# ================================================================ foam
## Where the falls hit the lake: flat specks on the tile's pixels, as the shore's foam
class _Ecume extends Node2D:
	const IMAGES: float = 8.0          # per second
	const PX: float = 1.0              # a pixel of our drawings
	const BERGE: float = 3.0           # px: the banks on each side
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
			var y: float = r.end.y * cote - 4.0   # the cliff ends a little before its cell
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
					_trait(Vector2(g + l * 0.5 + a * demi - 2.0 + de % 3, y + 2.0 + age * 9.0 - absf(a) * 2.5), Vector2(2.0 + de / 3 % 4, 1.0), 0.6 * (1.0 - age))

	func _trait(p: Vector2, t: Vector2, force: float) -> void:
		draw_rect(Rect2((p / PX).round() * PX, (t / PX).round() * PX), Color(0.62, 0.90, 0.98, force))
