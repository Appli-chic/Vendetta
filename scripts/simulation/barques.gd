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

var lacs: PackedInt32Array         # per cell: which water it belongs to (cells that touch), 0 on the land
var _monde: WeakRef                # the map owns this object
var _rives: Dictionary = {}        # house id -> [position of the hut, its lake]


static func creer(world: WorldMap) -> Barques:
	var b := Barques.new()
	b._monde = weakref(world)
	var w: int = world.width
	var n: int = w * world.height
	b.lacs.resize(n)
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
	return b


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


## On the water, in its boat (display)
func en_barque(S: GameSimulation, c: VendettaCharacter) -> bool:
	if not c.alive or not c.is_visible():
		return false
	var lac: int = lac_de(S, c)
	var W: WorldMap = S.world
	return lac > 0 and _lac(int((c.x + c.width * 0.5) / W.tile_w), int((c.y + c.height - 6.0) / W.tile_h)) == lac


func lac_de_hutte(h: VendettaBuilding) -> int:
	var ou := Vector2i(h.x, h.y)
	if not _rives.has(h.id) or _rives[h.id][0] != ou:
		_rives[h.id] = [ou, int(rive(h)["lac"])]
	return _rives[h.id][1]


# ================================================================ jetties
## The shore cell nearest to the hut from which a jetty can go straight out,
## with room for a boat on one side: {"x", "y", "dir", "lac"}. No such place:
## "dir" is zero, and "lac" the nearest water (0: none).
## prises: cells of other jetties to keep away from; dans: only this lake (0: any)
func rive(h: VendettaBuilding, prises: Array = [], dans: int = 0) -> Dictionary:
	var W: WorldMap = _monde.get_ref()
	var cx: int = int((h.x + h.width * 0.5) / W.tile_w)
	var cy: int = int((h.y + h.height * 0.5) / W.tile_h)
	var mieux: Dictionary = {"x": 0, "y": 0, "dir": Vector2i.ZERO, "lac": 0}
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
				var c: Vector2i = cote(d)
				var lac: int = _lac(x + d.x, y + d.y)
				var libre: bool = lac > 0 and (dans == 0 or lac == dans)
				for k in range(2, LONGUEUR_PONTON + 2):   # one more cell: a boat lying sideways goes past the end
					libre = libre and _lac(x + d.x * k, y + d.y * k) > 0 and _lac(x + d.x * k + c.x, y + d.y * k + c.y) > 0
					if d.x != 0:   # and its hull hangs lower
						libre = libre and _lac(x + d.x * k, y + 2) > 0
				if libre:
					d_min = ecart
					mieux = {"x": x, "y": y, "dir": d, "lac": lac}
					break
	return mieux


## Which side of the jetty the boat is tied to
static func cote(dir: Vector2i) -> Vector2i:
	return Vector2i.DOWN if dir.x != 0 else Vector2i.RIGHT
