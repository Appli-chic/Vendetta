class_name Barques
extends RefCounted
## The fishermen's boats (not in the VB game). One rule, for the heroes as for
## the villagers: whoever owns a fishing hut goes by boat in the lake the hut
## stands by, faster than swimming and dry. In any other water they swim, as do
## all those without a hut.
## One per WorldMap (WorldMap.barques()): it only holds what follows from the map
## and the huts, so there is nothing to save or to send.

const COEF: float = 1.0            # speed in a boat, x that on the plain (swimming: 0.5, Terrain.ini)
const PORTEE: int = 14             # cells from the hut to its shore, at most
const LONGUEUR_PONTON: int = 3     # cells over the water
const COTES: Dictionary = {        # way of the jetty -> sides where a boat can be tied
	Vector2i.UP: [Vector2i.RIGHT, Vector2i.LEFT], Vector2i.DOWN: [Vector2i.RIGHT, Vector2i.LEFT],
	Vector2i.LEFT: [Vector2i.DOWN], Vector2i.RIGHT: [Vector2i.DOWN],
}

var lacs: PackedInt32Array         # per cell: which water it belongs to (cells that touch), 0 on the land
var tailles: PackedInt32Array      # per water: its number of cells
var au_large: PackedByteArray      # per cell: how many cells from the land or the edge of the map, up to LARGE_MAX
const LARGE_MAX: int = 20
var _monde: WeakRef                # the map owns this object
var _rives: Dictionary = {}        # house id -> [position of the hut, its lake]


static func creer(world: WorldMap) -> Barques:
	var b := Barques.new()
	b._monde = weakref(world)
	var w: int = world.width
	var n: int = w * world.height
	b.lacs.resize(n)
	b.tailles = PackedInt32Array([0])
	var numero: int = 0
	for depart in range(n):
		if b.lacs[depart] > 0 or world.terrain_type[depart] != WorldMap.T_EAU:
			continue
		numero += 1
		b.lacs[depart] = numero
		var cases := PackedInt32Array([depart])
		var k: int = 0
		while k < cases.size():
			var i: int = cases[k]
			k += 1
			for v: Array in [[i % w > 0, i - 1], [i % w < w - 1, i + 1], [i >= w, i - w], [i < n - w, i + w]]:
				if v[0] and b.lacs[v[1]] == 0 and world.terrain_type[v[1]] == WorldMap.T_EAU:
					b.lacs[v[1]] = numero
					cases.append(v[1])
		b.tailles.append(cases.size())
	b._mesurer_large(w, world.height)
	return b


## Two sweeps over the map: each cell from its neighbours already measured
func _mesurer_large(w: int, h: int) -> void:
	au_large.resize(w * h)
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			au_large[i] = 0 if lacs[i] == 0 else mini(LARGE_MAX, 1 + mini(au_large[i - 1] if x > 0 else 0, au_large[i - w] if y > 0 else 0))
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i: int = y * w + x
			au_large[i] = mini(au_large[i], 1 + mini(au_large[i + 1] if x < w - 1 else 0, au_large[i + w] if y < h - 1 else 0))


func _lac(x: int, y: int) -> int:
	var W: WorldMap = _monde.get_ref()
	return lacs[y * W.width + x] if x >= 0 and y >= 0 and x < W.width and y < W.height else 0


## The water under a point, by the same rounding as the speed on the terrains
func lac_ici(px: int, py: int) -> int:
	var t: int = (_monde.get_ref() as WorldMap).terrain_index(px, py)
	return lacs[t] if t >= 0 and t < lacs.size() else 0


# ================================================================ who
## The lake where this character has a boat, 0: none
func lac_de(S: GameSimulation, c: VendettaCharacter) -> int:
	if c.id < 0 or c.id >= S.houses.size() or c.is_summon or c.is_projectile:
		return 0
	var h: VendettaBuilding = S.houses[c.id]
	if not Peche.est_pecherie(h.building_type) or not h.built or not h.is_visible() or c.get_volant():
		return 0
	return lac_de_hutte(h)


## On the water, in its boat (display). Near the bank there is no room for one:
## the whole hull has to be on the water. pied: where the feet are drawn
func en_barque(S: GameSimulation, c: VendettaCharacter, pied: Vector2 = Vector2.INF) -> bool:
	if not c.alive or not c.is_visible():
		return false
	var lac: int = lac_de(S, c)
	if lac == 0:
		return false
	if pied == Vector2.INF:
		pied = Vector2(c.x + c.width * 0.5, c.y + c.height - 3.0)
	return dans_lac(pied, lac) and _place(pied)


func dans_lac(p: Vector2, lac: int) -> bool:
	return lac > 0 and lac_en(p) == lac


## The water at a point of the picture, 0: land
func lac_en(p: Vector2) -> int:
	var W: WorldMap = _monde.get_ref()
	return _lac(floori(p.x / W.tile_w), floori(p.y / W.tile_h))


func large_en(p: Vector2) -> int:
	var W: WorldMap = _monde.get_ref()
	return au_large[floori(p.y / W.tile_h) * W.width + floori(p.x / W.tile_w)] if lac_en(p) > 0 else 0


const COQUE := Rect2(-21.0, -15.0, 42.0, 28.0)   # px round the feet: the hull, whichever way it points, and the bank

func _place(p: Vector2) -> bool:
	var W: WorldMap = _monde.get_ref()
	var r := Rect2(p + COQUE.position, COQUE.size)
	for y in range(maxi(0, floori(r.position.y / W.tile_h)), mini(W.height - 1, floori(r.end.y / W.tile_h)) + 1):
		for x in range(maxi(0, floori(r.position.x / W.tile_w)), mini(W.width - 1, floori(r.end.x / W.tile_w)) + 1):
			if _lac(x, y) == 0:
				return false
	return true


const BERGE: float = 5.0           # px: the bank drawn on the edge of the water cells
const PENTE: float = 13.0          # px from there to where one is in up to the neck

## How deep somebody stands there, for the display: 0 on the land and at the very
## edge, 1 away from it. demi: half the width of the body, which must not sink in the grass
func immersion(p: Vector2, demi: float) -> float:
	var W: WorldMap = _monde.get_ref()
	var cx: int = floori(p.x / W.tile_w)
	var cy: int = floori(p.y / W.tile_h)
	if _lac(cx, cy) == 0:
		return 0.0
	var d: float = BERGE + PENTE
	for y in range(maxi(0, cy - 2), mini(W.height - 1, cy + 2) + 1):
		for x in range(maxi(0, cx - 2), mini(W.width - 1, cx + 2) + 1):
			if _lac(x, y) == 0:
				var ex: float = maxf(x * W.tile_w - p.x, p.x - (x + 1) * W.tile_w) - demi
				var ey: float = maxf(y * W.tile_h - p.y, p.y - (y + 1) * W.tile_h)
				d = minf(d, Vector2(maxf(ex, 0.0), maxf(ey, 0.0)).length())
	return clampf((d - BERGE) / PENTE, 0.0, 1.0)


func lac_de_hutte(h: VendettaBuilding) -> int:
	var ou := Vector2i(h.x, h.y)
	if not _rives.has(h.id) or _rives[h.id][0] != ou:
		_rives[h.id] = [ou, int(rive(h)["lac"])]
	return _rives[h.id][1]


# ================================================================ jetties
## The shore cell nearest to the hut from which a jetty can go straight out,
## with room for a boat on one side: {"x", "y", "dir", "cote" (the
## side of the boat), "lac"}. No such place:
## "dir" is zero, and "lac" the nearest water (0: none).
## prises: cells of other jetties to keep away from; dans: only this lake (0: any)
func rive(h: VendettaBuilding, prises: Array = [], dans: int = 0) -> Dictionary:
	var W: WorldMap = _monde.get_ref()
	var cx: int = int((h.x + h.width * 0.5) / W.tile_w)
	var cy: int = int((h.y + h.height * 0.5) / W.tile_h)
	var mieux: Dictionary = {"x": 0, "y": 0, "dir": Vector2i.ZERO, "cote": Vector2i.ZERO, "lac": 0}
	var d_min: float = INF
	var d_eau: float = INF
	for y in range(maxi(0, cy - PORTEE), mini(W.height, cy + PORTEE + 1)):
		for x in range(maxi(0, cx - PORTEE), mini(W.width, cx + PORTEE + 1)):
			var ecart: float = Vector2(x - cx, y - cy).length()
			if _lac(x, y) > 0:
				if ecart < d_eau and mieux["dir"] == Vector2i.ZERO:
					d_eau = ecart
					mieux["lac"] = _lac(x, y)
				continue
			if ecart >= d_min or prises.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(x, y)) < 4.0):
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var lac: int = _lac(x + d.x, y + d.y)
				if lac == 0 or (dans > 0 and lac != dans):
					continue
				for c: Vector2i in COTES[d]:
					var libre: bool = true
					for k in range(1, LONGUEUR_PONTON + 2):   # one more cell: a boat lying sideways goes past the end
						libre = libre and _lac(x + d.x * k, y + d.y * k) > 0
						for l in [1, 2]:   # the hull takes more than a cell
							if k > 1 or d.x == 0:
								libre = libre and _lac(x + d.x * k + c.x * l, y + d.y * k + c.y * l) > 0
					if libre:
						d_min = ecart
						mieux = {"x": x, "y": y, "dir": d, "cote": c, "lac": lac}
						break
				if d_min == ecart:
					break
	return mieux
