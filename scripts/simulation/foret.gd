class_name Foret
extends RefCounted
## Not in VB: the forests. They stand on the tall grass, in groves on the
## plains and as firs in the snow. Known from the ground alone: nothing to save
## nor to send, the same for every player. Nobody is stopped nor slowed by a
## tree, and whoever builds clears the place (ForetRendu). Wood is gathered in
## the clearings, never from any tree; the apple trees keep out of the woods.

const SEUILS: Dictionary = {WorldMap.T_HERBES: -0.10, WorldMap.T_PLAINE: 0.27, WorldMap.T_NEIGE: 0.05}   # of the noise, from which trees grow
const FREQUENCE: float = 0.028         # by cell: woods some 600 px wide
const LISIERE: int = 1                 # cells kept free along water, roads, mountains, sand
const NUS: Array[int] = [WorldMap.T_PLAINE, WorldMap.T_HERBES, WorldMap.T_NEIGE, WorldMap.T_TERRE]   # what a wood may touch
const PETIT: int = 10                  # cells: no wood smaller
const PRES: int = 2                    # cells: "by the wood"


## Only in the worlds with events: the campaigns keep the maps they were made with
static func actives(S: GameSimulation) -> bool:
	return not S.evenement.is_empty()


static func _bruit(W: WorldMap) -> FastNoiseLite:
	var b := FastNoiseLite.new()
	b.seed = W.width * 7919 + W.height * 131 + W.world_preset_idx
	b.frequency = FREQUENCE
	b.fractal_octaves = 3
	return b


## For each cell, 0: no wood, else 1 (its edge) to 255 (its heart)
static func creer(W: WorldMap) -> PackedByteArray:
	var w: int = W.width
	var h: int = W.height
	var m := PackedByteArray()
	m.resize(w * h)
	var b: FastNoiseLite = _bruit(W)
	for y in range(h):
		for x in range(w):
			var s: float = float(SEUILS.get(W.terrain_type[y * w + x], INF))
			if s == INF:
				continue
			var v: float = b.get_noise_2d(x, y) - s
			if v > 0.0 and _degage(W, x, y):
				m[y * w + x] = clampi(1 + int(v * 1000.0), 1, 255)
	for ile in W.iles:   # their guards and their treasure stay in sight
		var r: int = int(ile["r"]) + 1
		for y in range(maxi(0, int(ile["y"]) - r), mini(h, int(ile["y"]) + r + 1)):
			for x in range(maxi(0, int(ile["x"]) - r), mini(w, int(ile["x"]) + r + 1)):
				m[y * w + x] = 0
	_retirer_bosquets(m, w, h)
	return m


static func _degage(W: WorldMap, x: int, y: int) -> bool:
	if x < 1 or y < 3 or x >= W.width - 1 or y >= W.height - 1:
		return false
	for dy in range(-LISIERE, LISIERE + 1):
		for dx in range(-LISIERE, LISIERE + 1):
			if not NUS.has(W.terrain_type[(y + dy) * W.width + x + dx]):
				return false
	return true


## Two or three lost trees are no wood
static func _retirer_bosquets(m: PackedByteArray, w: int, h: int) -> void:
	var vus := PackedByteArray()
	vus.resize(m.size())
	for i in range(m.size()):
		if m[i] == 0 or vus[i] == 1:
			continue
		var groupe := PackedInt32Array([i])
		vus[i] = 1
		var k: int = 0
		while k < groupe.size():
			var c: int = groupe[k]
			k += 1
			var x: int = c % w
			for v: int in [c - 1 if x > 0 else -1, c + 1 if x < w - 1 else -1, c - w, c + w]:
				if v >= 0 and v < w * h and vus[v] == 0 and m[v] > 0:
					vus[v] = 1
					groupe.append(v)
		if groupe.size() < PETIT:
			for c in groupe:
				m[c] = 0


static func en(W: WorldMap, v: Vector2) -> bool:
	var x: int = floori(v.x / W.tile_w)
	var y: int = floori(v.y / W.tile_h)
	return x >= 0 and y >= 0 and x < W.width and y < W.height and W.forets()[y * W.width + x] > 0


## A wood within `cases` cells
static func pres(W: WorldMap, v: Vector2, cases: int = PRES) -> bool:
	var m: PackedByteArray = W.forets()
	var x: int = floori(v.x / W.tile_w)
	var y: int = floori(v.y / W.tile_h)
	for j in range(maxi(0, y - cases), mini(W.height, y + cases + 1)):
		for i in range(maxi(0, x - cases), mini(W.width, x + cases + 1)):
			if m[j * W.width + i] > 0:
				return true
	return false


static func existent(W: WorldMap) -> bool:
	return W.forets().count(0) < W.forets().size()
