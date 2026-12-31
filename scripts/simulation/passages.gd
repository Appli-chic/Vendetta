class_name Passages
extends RefCounted
## Not in VB: the way round the ranges (Massifs), which nobody walks through.
## The VB search goes straight and only looks one step ahead; here the valleys
## to go through are found first, by blocks of 2 x 2 cells, then the VB search
## leads from each to the next. One per WorldMap, made from its ground alone.

const BLOC: int = Massifs.BLOC
const COUT: int = 60                   # steps of the tick's budget for a new way (GameSimulation.etapes_chemin_restantes)
const GARDES: int = 600                # ways remembered
const VOISINAGE: int = 4               # blocks: who starts from there takes the same way

var w: int
var h: int
var cote: float                        # px of a block
var fermes := PackedByteArray()        # 1: mountain
var pays := PackedInt32Array()         # the open ground in one piece it belongs to, 0: mountain
var vallees := PackedByteArray()       # 1: open ground between the water and the cliffs, full of life
var lieux := PackedInt32Array()        # its blocks
var _grille := AStarGrid2D.new()
var _connus: Dictionary = {}           # Vector4i -> the turns of the way, in blocks


static func creer(W: WorldMap) -> Passages:
	var p := Passages.new()
	p.w = ceili(float(W.width) / BLOC)
	p.h = ceili(float(W.height) / BLOC)
	p.cote = W.tile_w * BLOC
	p.fermes.resize(p.w * p.h)
	p._grille.region = Rect2i(0, 0, p.w, p.h)
	p._grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	p._grille.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	p._grille.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	p._grille.jumping_enabled = true
	p._grille.update()
	for y in range(W.height):
		for x in range(W.width):
			if W.terrain_type[y * W.width + x] == WorldMap.T_MONTAGNE:
				@warning_ignore("integer_division")
				p.fermes[(y / BLOC) * p.w + x / BLOC] = 1
	for i in range(p.fermes.size()):
		if p.fermes[i] == 1:
			@warning_ignore("integer_division")
			p._grille.set_point_solid(Vector2i(i % p.w, i / p.w))
	p._reperer()
	p._reperer_vallees(W)
	return p


const PRES_ROCHE: int = 6              # blocks
const PRES_EAU: int = 4

func _reperer_vallees(W: WorldMap) -> void:
	var eau := PackedByteArray()
	eau.resize(fermes.size())
	for y in range(W.height):
		for x in range(W.width):
			if W.terrain_type[y * W.width + x] == WorldMap.T_EAU:
				@warning_ignore("integer_division")
				eau[(y / BLOC) * w + x / BLOC] = 1
	var roche: PackedByteArray = _autour(fermes, PRES_ROCHE)
	eau = _autour(eau, PRES_EAU)
	vallees.resize(fermes.size())
	for i in range(fermes.size()):
		if fermes[i] == 0 and roche[i] == 1 and eau[i] == 1:
			vallees[i] = 1
			lieux.append(i)


## The square of `r` blocks round each marked one: along the rows, then the columns
func _autour(m: PackedByteArray, r: int) -> PackedByteArray:
	for sens in range(2):
		var out := PackedByteArray()
		out.resize(m.size())
		var pas: int = 1 if sens == 0 else w
		var n: int = w if sens == 0 else h
		for l in range(h if sens == 0 else w):
			var base: int = l * w if sens == 0 else l
			var reste: int = -1
			for k in range(-r, n):   # one is marked at most r further on, or r behind
				if k + r < n and m[base + (k + r) * pas] == 1:
					reste = 2 * r
				if k >= 0 and reste >= 0:
					out[base + k * pas] = 1
				reste -= 1
		m = out
	return m


func en_vallee(v: Vector2) -> bool:
	var b: Vector2i = bloc(v)
	return vallees[b.y * w + b.x] == 1

func _reperer() -> void:
	pays.resize(fermes.size())
	var numero: int = 0
	for depart in range(fermes.size()):
		if fermes[depart] == 1 or pays[depart] > 0:
			continue
		numero += 1
		pays[depart] = numero
		var pile := PackedInt32Array([depart])
		while not pile.is_empty():
			var i: int = pile[-1]
			pile.resize(pile.size() - 1)
			var x: int = i % w
			for v: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w if i + w < fermes.size() else -1]:
				if v >= 0 and fermes[v] == 0 and pays[v] == 0:
					pays[v] = numero
					pile.append(v)


## Where somebody stands, as WorldMap.terrain_index sees it: the middle of
## the cell read under their feet
static func pied(x: float, y: float, hauteur: int) -> Vector2:
	return Vector2(x + 8.0, y + hauteur - 8.0)


func bloc(v: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(v.x / cote), 0, w - 1), clampi(floori(v.y / cote), 0, h - 1))


func ferme(v: Vector2) -> bool:
	var b: Vector2i = bloc(v)
	return fermes[b.y * w + b.x] == 1


## Every few ticks: who was raised, pushed or thrown into a range gets out of it
func deloger(p: VendettaCharacter) -> void:
	if p.is_projectile or not p.alive or p.get_volant() or not ferme(pied(p.x, p.y, p.height)):
		return
	var v: Vector2 = milieu(ouvert(pied(p.x, p.y, p.height)))
	if not p.moving:
		p.dir_x = int(v.x) - 8
		p.dir_y = int(v.y) - p.height + 8
	p.x = int(v.x) - 8
	p.y = int(v.y) - p.height + 8
	p.path_dir_x = -1   # their way is to be searched again from there


## Can one go straight from a to b without meeting a mountain?
func libre(a: Vector2, b: Vector2) -> bool:
	var p: Vector2 = a / cote
	var q: Vector2 = b / cote
	var x: int = clampi(floori(p.x), 0, w - 1)
	var y: int = clampi(floori(p.y), 0, h - 1)
	var fx: int = clampi(floori(q.x), 0, w - 1)
	var fy: int = clampi(floori(q.y), 0, h - 1)
	if fermes[y * w + x] == 1 or fermes[fy * w + fx] == 1:
		return false
	var dx: float = q.x - p.x
	var dy: float = q.y - p.y
	var sx: int = 1 if dx > 0.0 else -1
	var sy: int = 1 if dy > 0.0 else -1
	var pas_x: float = absf(1.0 / dx) if dx != 0.0 else INF
	var pas_y: float = absf(1.0 / dy) if dy != 0.0 else INF
	var tx: float = ((x + 1 - p.x) if sx > 0 else (p.x - x)) * pas_x if dx != 0.0 else INF
	var ty: float = ((y + 1 - p.y) if sy > 0 else (p.y - y)) * pas_y if dy != 0.0 else INF
	for _k in range(absi(fx - x) + absi(fy - y)):
		if tx < ty:
			tx += pas_x
			x += sx
		else:
			ty += pas_y
			y += sy
		if x < 0 or y < 0 or x >= w or y >= h:
			return true
		if fermes[y * w + x] == 1:
			return false
	return true


## The open block nearest to v, in the same ground as `chez` (0: any)
func ouvert(v: Vector2, chez: int = 0) -> Vector2i:
	var b: Vector2i = bloc(v)
	for r in range(0, maxi(w, h)):
		var mieux := Vector2i(-1, -1)
		var d_min: float = INF
		for y in range(b.y - r, b.y + r + 1):
			for x in range(b.x - r, b.x + r + 1):
				if (absi(x - b.x) != r and absi(y - b.y) != r) or x < 0 or y < 0 or x >= w or y >= h:
					continue
				var n: int = pays[y * w + x]
				if n > 0 and (chez == 0 or n == chez):
					var d: float = ((Vector2(x, y) + Vector2(0.5, 0.5)) * cote).distance_squared_to(v)
					if d < d_min:
						d_min = d
						mieux = Vector2i(x, y)
		if mieux.x >= 0:
			return mieux
	return b


func milieu(b: Vector2i) -> Vector2:
	return (Vector2(b) + Vector2(0.5, 0.5)) * cote


func pays_de(v: Vector2) -> int:
	var b: Vector2i = bloc(v)
	return pays[b.y * w + b.x]


## The turns to take from a to b, both on open ground (px)
func chemin(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ba: Vector2i = bloc(a)
	var bb: Vector2i = bloc(b)
	@warning_ignore("integer_division")
	var cle := Vector4i(ba.x / VOISINAGE, ba.y / VOISINAGE, bb.x, bb.y)
	if _connus.has(cle):
		var su: PackedVector2Array = _connus[cle]
		if not su.is_empty() and libre(a, su[0]):
			return _raccourcir(a, su)
	if VB.sim != null:
		VB.sim.etapes_chemin_restantes -= COUT
	var tours := PackedVector2Array()
	var points: Array[Vector2i] = _grille.get_id_path(ba, bb)
	var ici: Vector2 = a
	for k in range(1, points.size()):   # as straight as the mountains allow
		if not libre(ici, milieu(points[k])):
			ici = milieu(points[k - 1])
			tours.append(ici)
	if not libre(ici, b):
		tours.append(milieu(bb))
	if _connus.size() >= GARDES:
		_connus.clear()
	_connus[cle] = tours
	return tours


func _raccourcir(a: Vector2, tours: PackedVector2Array) -> PackedVector2Array:
	var k: int = 0
	while k + 1 < tours.size() and libre(a, tours[k + 1]):
		k += 1
	return tours.slice(k)
