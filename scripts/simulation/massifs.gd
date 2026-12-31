class_name Massifs
extends RefCounted
## Not in VB: the mountains of the generated worlds. They are ranges raised
## along the borders between the kingdoms, that nobody crosses on foot
## (Passages). The ways through are valleys carved by the water: a river, a
## lake, sometimes filled from one cliff to the other; the birds and the fairies
## need none. Decided by blocks of 2 x 2 cells, which are also the cells of the
## path search: what looks closed is closed.

const BLOC: int = 2                    # cells
const CASES_MIN: int = 14000           # of the map: no room for them on a smaller one
const DEMI_MIN: float = 3.7            # blocks: half the width of a range
const DEMI_MAX: float = 9.0
const PLIS: float = 13.0               # blocks: how far the borders wander
const ROYAUME: float = 15.0            # blocks round a castle always left to it
const COL_LONG: float = 95.0           # blocks of border for each more valley
const GORGE: float = 3.1               # blocks: half the width of a valley
const RIVIERE: float = 2.1             # cells: half the width of its river
const LAC: float = 5.0                 # blocks: the lake in the middle of it
const APPROCHE: int = 7                # blocks the river goes on beyond the range
const VERS_LAC: int = 42               # blocks: a lake it can join
const POCHE: int = 260                 # blocks: closed ground smaller than that is filled
const CIRQUE_TOUS: int = 230           # blocks of mountain for each lake at the foot of a cliff
const ECART_CIRQUES: float = 26.0      # blocks

var W: WorldMap
var w: int
var h: int
var mont := PackedByteArray()          # by block
var proche := PackedByteArray()        # the kingdom it belongs to
var second := PackedByteArray()        # and the next one
var bord := PackedFloat32Array()       # blocks to the border between them
var graines: Array[Vector2] = []       # the castles, in blocks
var rayons: Array[float] = []
var eaux: Array = []                   # [middle in cells, radius in cells] to fill with water
var _grain: FastNoiseLite


## part: how much of the map, in cells, the preset gives to its mountains
static func creer(monde: WorldMap, chateaux: Array, part: int) -> void:
	if part <= 0 or chateaux.is_empty() or monde.width * monde.height < CASES_MIN:
		return
	var m := Massifs.new()
	m.W = monde
	m.w = monde.width / BLOC
	m.h = monde.height / BLOC
	m._grain = _bruit(0.11)
	m._graines(chateaux)
	m._lever(part / (BLOC * BLOC))
	m._percer()
	m._nettoyer()
	m._cirques()
	m._relier()
	m._poser()
	monde.massifs = true
	monde.reformer_terrain()
	monde.oublier_eaux()


static func _bruit(frequence: float) -> FastNoiseLite:
	var b := FastNoiseLite.new()
	b.seed = int(VB.rnd() * 1000000.0)
	b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	b.frequency = frequence
	b.fractal_octaves = 3
	return b


func _graines(chateaux: Array) -> void:
	for c in chateaux:
		graines.append(Vector2(c.x + c.width * 0.5, c.y + c.height * 0.5) / (W.tile_w * BLOC))
	for i in range(graines.size()):
		var d: float = INF
		for j in range(graines.size()):
			if i != j:
				d = minf(d, graines[i].distance_to(graines[j]))
		rayons.append(minf(ROYAUME, d * 0.3))
	while graines.size() < 3:   # wild valleys: a kingdom alone, or two of them
		var v := Vector2(VB.rnd() * w, VB.rnd() * h)
		if graines.all(func(g: Vector2) -> bool: return g.distance_to(v) > minf(w, h) * 0.3) or VB.rnd() < 0.02:
			graines.append(v)
			rayons.append(4.0)


# ================================================================ the ranges
func _lever(voulu: int) -> void:
	var n: int = w * h
	mont.resize(n)
	proche.resize(n)
	second.resize(n)
	bord.resize(n)
	var plis_x: FastNoiseLite = _bruit(0.016)
	var plis_y: FastNoiseLite = _bruit(0.016)
	var large: FastNoiseLite = _bruit(0.03)
	var valeurs := PackedFloat32Array()   # the half width from which this block is taken
	valeurs.resize(n)
	var histo := PackedInt32Array()
	histo.resize(int(DEMI_MAX * 10.0) + 1)
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			var p := Vector2(x + plis_x.get_noise_2d(x, y) * PLIS * 2.0, y + plis_y.get_noise_2d(x, y) * PLIS * 2.0)
			var d1: float = INF
			var d2: float = INF
			var a: int = 0
			var b: int = 0
			for g in range(graines.size()):
				var d: float = p.distance_squared_to(graines[g])
				if d < d1:
					d2 = d1
					b = a
					d1 = d
					a = g
				elif d < d2:
					d2 = d
					b = g
			proche[i] = a
			second[i] = b
			bord[i] = (d2 - d1) / (2.0 * graines[a].distance_to(graines[b]))
			valeurs[i] = INF
			if _dans_royaume(Vector2(x, y), 0.0) or _bloc_eau(x, y):
				continue
			valeurs[i] = bord[i] / clampf(1.0 + large.get_noise_2d(x, y) * 1.5, 0.72, 1.9)
			if valeurs[i] < DEMI_MAX:
				histo[int(valeurs[i] * 10.0)] += 1
	var cumul: int = 0
	var k: int = 0
	while k < histo.size() - 1 and (cumul < voulu or k < int(DEMI_MIN * 10.0)):
		cumul += histo[k]
		k += 1
	for i in range(n):
		mont[i] = 1 if valeurs[i] < k * 0.1 else 0


func _dans_royaume(p: Vector2, marge: float) -> bool:
	for g in range(graines.size()):
		if p.distance_to(graines[g]) < rayons[g] + marge:
			return true
	return false


func _bloc_eau(x: int, y: int) -> bool:
	for dy in range(BLOC):
		for dx in range(BLOC):
			if W.terrain_type[(y * BLOC + dy) * W.width + x * BLOC + dx] == WorldMap.T_EAU:
				return true
	return false


# ================================================================ the valleys
func _percer() -> void:
	var paires: Dictionary = {}   # the two kingdoms -> [blocks of mountain on their border, open ones]
	for y in range(6, h - 6):
		for x in range(6, w - 6):
			var i: int = y * w + x
			if bord[i] < 0.75:
				var cle := Vector2i(mini(proche[i], second[i]), maxi(proche[i], second[i]))
				if not paires.has(cle):
					paires[cle] = [PackedInt32Array(), 0]
				if mont[i] == 1:
					paires[cle][0].append(i)
				else:
					paires[cle][1] += 1
	var rang: int = 0
	for cle: Vector2i in paires:
		var cases: PackedInt32Array = paires[cle][0]
		if cases.size() < 10:
			continue
		var combien: int = 1 + int(cases.size() / 1.5 / COL_LONG)
		if int(paires[cle][1]) > 6:
			combien -= 1   # a lake opens the range already
		var milieu: Vector2 = (graines[cle.x] + graines[cle.y]) * 0.5
		var pris: Array[Vector2] = []
		for _c in range(combien):
			var mieux: int = -1
			var note_max: float = -INF
			for _e in range(40):
				var i: int = cases[mini(int(VB.rnd() * cases.size()), cases.size() - 1)]
				var p := Vector2(i % w, i / w)
				var note: float = -p.distance_to(milieu) * 0.5 + VB.rnd() * 12.0 - _voisins(p, cle) * 40.0
				for q in pris:
					note += minf(0.0, p.distance_to(q) - COL_LONG * 0.6) * 2.0
				if note > note_max:
					note_max = note
					mieux = i
			pris.append(Vector2(mieux % w, mieux / w))
			# a road can follow the first ones; the next is all water, to swim or to row
			_vallee(pris[-1], cle, rang % 3 == 2 or _c > 0)
			rang += 1


## 1 when a third kingdom is near: no valley where three ranges meet
func _voisins(p: Vector2, cle: Vector2i) -> float:
	for k in range(8):
		var q := Vector2i(p + Vector2.from_angle(TAU * k / 8.0) * 12.0)
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
			return 1.0
		var i: int = q.y * w + q.x
		if (proche[i] != cle.x and proche[i] != cle.y) or (second[i] != cle.x and second[i] != cle.y):
			return 1.0
	return 0.0


## Blocks to the border, on one side of it or on the other
func _signe(p: Vector2, a: int) -> float:
	var i: int = clampi(int(p.y), 0, h - 1) * w + clampi(int(p.x), 0, w - 1)
	return bord[i] if proche[i] == a else -bord[i]


func _vallee(c: Vector2, cle: Vector2i, noyee: bool) -> void:
	var pente := Vector2(_signe(c + Vector2(4, 0), cle.x) - _signe(c - Vector2(4, 0), cle.x),
		_signe(c + Vector2(0, 4), cle.x) - _signe(c - Vector2(0, 4), cle.x)).normalized()
	if pente == Vector2.ZERO:
		pente = (graines[cle.x] - graines[cle.y]).normalized()
	# the lake lies against the northern cliff, whose falls feed it
	var nord: Vector2 = Vector2(-pente.y, pente.x) if pente.x < 0.0 else Vector2(pente.y, -pente.x)
	if noyee:
		_ouvrir(c, LAC)
		_eau(c, LAC * BLOC + 3.0)
	else:
		_ouvrir(c + nord * 2.0, LAC)
		_ouvrir(c - nord * 1.5, GORGE)
		_eau(c + nord * 2.6, LAC * BLOC * 0.8)
	for sens: float in [1.0, -1.0]:
		var p: Vector2 = c + (Vector2.ZERO if noyee else nord * 1.2)
		var cap: Vector2 = pente * sens
		var phase: float = VB.rnd() * TAU
		var dehors: int = 0
		for pas in range(70):
			p += cap.rotated(sin(pas * 0.33 + phase) * 0.55)
			if p.x < 3 or p.y < 3 or p.x > w - 4 or p.y > h - 4 or _dans_royaume(p, 1.0):
				break
			dehors = dehors + 1 if _loin(p) else 0
			if dehors == 0:
				_ouvrir(p, GORGE)
			_eau(p, RIVIERE + 0.7 * sin(pas * 0.21 + phase))
			if dehors >= APPROCHE:
				break
		_couler(p, cap)


## No mountain within a gorge's width
func _loin(p: Vector2) -> bool:
	for k in range(8):
		var q := Vector2i(p + Vector2.from_angle(TAU * k / 8.0) * (GORGE + 1.0))
		if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and mont[q.y * w + q.x] == 1:
			return false
	return true


## The river goes on to the nearest lake, or ends in a pond of its own
func _couler(p: Vector2, cap: Vector2) -> void:
	var but := Vector2(-1, -1)
	for r in range(6, VERS_LAC, 2):
		for k in range(24):
			var q: Vector2 = p + Vector2.from_angle(cap.angle() + (k - 12) / 12.0 * PI * 0.6) * r
			if q.x > 1 and q.y > 1 and q.x < w - 2 and q.y < h - 2 and _bloc_eau(int(q.x), int(q.y)):
				but = q
				break
		if but.x >= 0:
			break
	var phase: float = VB.rnd() * TAU
	var fin: int = int(8.0 + VB.rnd() * 12.0) if but.x < 0 else VERS_LAC * 2
	for pas in range(fin):
		var vers: Vector2 = cap if but.x < 0 else (but - p).normalized()
		cap = cap.lerp(vers, 0.25).normalized()
		var suite: Vector2 = p + cap.rotated(sin(pas * 0.4 + phase) * 0.6)
		if suite.x < 4 or suite.y < 4 or suite.x > w - 5 or suite.y > h - 5 or _dans_royaume(suite, 5.0) \
				or mont[int(suite.y) * w + int(suite.x)] == 1:
			break
		p = suite
		_eau(p, RIVIERE - 0.3)
		if but.x >= 0 and p.distance_to(but) < 1.5:
			return
	_eau(p, 4.5 + VB.rnd() * 3.0)


func _ouvrir(c: Vector2, r: float) -> void:
	for y in range(maxi(0, int(c.y - r - 1)), mini(h, int(c.y + r + 2))):
		for x in range(maxi(0, int(c.x - r - 1)), mini(w, int(c.x + r + 2))):
			if Vector2(x, y).distance_to(c) <= r + _grain.get_noise_2d(x * 2, y * 2) * 1.2:
				mont[y * w + x] = 0


func _eau(c: Vector2, r: float) -> void:
	eaux.append([(c + Vector2(0.5, 0.5)) * BLOC, r])


# ================================================================ tidying up
## Nothing thinner than two blocks, and no lost rock
func _nettoyer() -> void:
	var garde := PackedByteArray()
	garde.resize(mont.size())
	for y in range(h - 1):
		for x in range(w - 1):
			var i: int = y * w + x
			if mont[i] + mont[i + 1] + mont[i + w] + mont[i + w + 1] == 4:
				garde[i] = 1
				garde[i + 1] = 1
				garde[i + w] = 1
				garde[i + w + 1] = 1
	mont = garde
	for groupe: PackedInt32Array in _groupes(1):
		if groupe.size() < 14:
			for i in groupe:
				mont[i] = 0


## The blocks that touch by their sides, all of mountain (1) or all of open ground (0)
func _groupes(quoi: int) -> Array:
	var out: Array = []
	var vus := PackedByteArray()
	vus.resize(mont.size())
	for depart in range(mont.size()):
		if vus[depart] == 1 or mont[depart] != quoi:
			continue
		var g := PackedInt32Array([depart])
		vus[depart] = 1
		var k: int = 0
		while k < g.size():
			var i: int = g[k]
			k += 1
			var x: int = i % w
			for v: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w, i + w if i + w < mont.size() else -1]:
				if v >= 0 and vus[v] == 0 and mont[v] == quoi:
					vus[v] = 1
					g.append(v)
		out.append(g)
	return out


## All the open ground in one piece: the small pockets are filled, a way is cut
## to the others
func _relier() -> void:
	for _tour in range(8):
		var groupes: Array = _groupes(0)
		if groupes.size() < 2:
			return
		groupes.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() > b.size())
		var chez := PackedInt32Array()
		chez.resize(mont.size())
		chez.fill(-1)
		for k in range(groupes.size()):
			for i: int in groupes[k]:
				chez[i] = k
		var coupe: bool = false
		for k in range(1, groupes.size()):
			var habite: bool = false
			for g in graines:
				habite = habite or chez[int(g.y) * w + int(g.x)] == k
			if groupes[k].size() < POCHE and not habite:
				for i: int in groupes[k]:
					mont[i] = 1
				continue
			coupe = true
			var de := Vector2(graines[0])
			var a := Vector2.ZERO
			var d_min: float = INF
			for i: int in groupes[k]:   # its edge nearest to the main land
				if randi() % 4 != 0:
					continue
				var p := Vector2(i % w, i / w)
				for r in range(1, 30):
					if r >= d_min:
						break
					for s in range(8):
						var q := Vector2i(p + Vector2.from_angle(TAU * s / 8.0) * r)
						if q.x > 1 and q.y > 1 and q.x < w - 2 and q.y < h - 2 and chez[q.y * w + q.x] == 0:
							d_min = r
							de = p
							a = Vector2(q)
			if d_min == INF:
				a = graines[0]
				de = Vector2(groupes[k][0] % w, groupes[k][0] / w)
			var n: int = ceili(de.distance_to(a))
			for s in range(n + 1):
				var p: Vector2 = de.lerp(a, float(s) / maxf(1.0, n))
				_ouvrir(p, GORGE)
				_eau(p, RIVIERE)
		if not coupe:
			return


# ================================================================ lakes at the foot of the cliffs
func _cirques() -> void:
	var pieds := PackedInt32Array()
	for y in range(5, h - 9):
		for x in range(6, w - 6):
			var bon: bool = true
			for dx in [-3, 0, 3]:
				for dy in [0, -1, -3]:
					bon = bon and mont[(y + dy) * w + x + dx] == 1
				for dy in [1, 4]:
					bon = bon and mont[(y + dy) * w + x + dx] == 0
			if bon:
				pieds.append(y * w + x)
	if pieds.is_empty():
		return
	var poses: Array[Vector2] = []
	@warning_ignore("integer_division")
	var voulus: int = clampi(mont.count(1) / CIRQUE_TOUS, 2, 40)
	for _e in range(voulus * 12):
		if poses.size() >= voulus:
			return
		var i: int = pieds[mini(int(VB.rnd() * pieds.size()), pieds.size() - 1)]
		var p := Vector2(i % w, i / w)
		if _dans_royaume(p, 6.0) or poses.any(func(q: Vector2) -> bool: return q.distance_to(p) < ECART_CIRQUES):
			continue
		poses.append(p)
		var l: float = 2.0 + VB.rnd() * 2.0
		for k in range(-2, 3):   # wider than deep, up against the wall
			_eau(p + Vector2(k * l * 0.5, 1.6 + 0.25 * l), 3.6 + l * 0.6 - absf(k) * 0.5)
		if VB.rnd() < 0.75:
			_couler(p + Vector2(0, 3.0), Vector2.DOWN.rotated((VB.rnd() - 0.5) * 1.6))


# ================================================================ on the map
func _poser() -> void:
	var l: int = W.width
	var t: PackedInt32Array = W.terrain_type
	for y in range(W.height):
		for x in range(l):
			if mont[mini(y / BLOC, h - 1) * w + mini(x / BLOC, w - 1)] == 1:
				t[y * l + x] = WorldMap.T_MONTAGNE
	var neuves := PackedInt32Array()
	for e: Array in eaux:
		var c: Vector2 = e[0]
		var r: float = e[1]
		for y in range(maxi(1, int(c.y - r - 1)), mini(W.height - 1, int(c.y + r + 2))):
			for x in range(maxi(1, int(c.x - r - 1)), mini(l - 1, int(c.x + r + 2))):
				var i: int = y * l + x
				if t[i] == WorldMap.T_MONTAGNE or t[i] == WorldMap.T_EAU:
					continue
				if Vector2(x + 0.5, y + 0.5).distance_to(c) <= r + _grain.get_noise_2d(x, y) * minf(r * 0.35, 2.0):
					t[i] = WorldMap.T_EAU
					neuves.append(i)
	W.terrain_type = t
	_verdir(neuves)
	W._retirer_bandes(1)


## Green wherever the new waters run: tall grass, then the woods that grow on it
func _verdir(neuves: PackedInt32Array) -> void:
	var l: int = W.width
	var t: PackedInt32Array = W.terrain_type
	var d_eau := PackedByteArray()
	d_eau.resize(l * W.height)
	d_eau.fill(255)
	var front: PackedInt32Array = neuves
	for i in neuves:
		d_eau[i] = 0
	for pas in range(1, 8):
		var suivant := PackedInt32Array()
		for i in front:
			var x: int = i % l
			for v: int in [i - 1 if x > 0 else -1, i + 1 if x < l - 1 else -1, i - l, i + l if i + l < l * W.height else -1]:
				if v >= 0 and d_eau[v] > pas and t[v] != WorldMap.T_MONTAGNE:
					d_eau[v] = pas
					suivant.append(v)
		front = suivant
	for i in range(l * W.height):
		if t[i] == WorldMap.T_EAU or t[i] == WorldMap.T_MONTAGNE or t[i] == WorldMap.T_NEIGE:
			continue
		var g: float = _grain.get_noise_2d(i % l, i / l)
		if float(d_eau[i]) <= 4.5 + g * 5.0:
			if t[i] == WorldMap.T_DESERT:
				t[i] = WorldMap.T_PLAINE
			elif d_eau[i] > 1:
				t[i] = WorldMap.T_HERBES
	W.terrain_type = t
