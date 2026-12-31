class_name Lieux
extends RefCounted
## Not in VB: the guarded treasures away from the water. Each biome has places of
## its own, so that two of them hardly look alike: a hidden clearing, a ruined
## temple, a marsh, an oasis, a boneyard, a ring of ice, a hollow in the rock.
## They live in WorldMap.iles beside the islands ("genre"; "ile" for those), and
## Iles does the rest: treasure, guards, return. Their look is LieuxRendu.

const ILE: String = "ile"
const CLAIRIERE: String = "clairiere"
const RUINES: String = "ruines"
const MARAIS: String = "marais"
const OASIS: String = "oasis"
const OSSUAIRE: String = "ossuaire"
const GLACE: String = "glace"
const CIRQUE: String = "cirque"

const P: int = WorldMap.T_PLAINE
const H: int = WorldMap.T_HERBES
const T: int = WorldMap.T_TERRE
const D: int = WorldMap.T_DESERT
const N: int = WorldMap.T_NEIGE
## sols: the ground it is made on; r: where the guards walk, emprise: all of it
## (cells); peuples: who guards it (GameDB.peoples)
const GENRES: Dictionary = {
	CLAIRIERE: {"sols": [P, H], "r": 5, "emprise": 11, "peuples": [2, 5], "nom": ["Trésor de la clairière", "Clearing treasure"]},
	RUINES: {"sols": [P, H, T], "r": 6, "emprise": 8, "peuples": [3, 4], "nom": ["Trésor du temple", "Temple treasure"]},
	MARAIS: {"sols": [P, H], "r": 5, "emprise": 10, "peuples": [4, 5], "nom": ["Trésor du marais", "Marsh treasure"]},
	OASIS: {"sols": [D], "r": 6, "emprise": 8, "peuples": [8], "nom": ["Trésor de l'oasis", "Oasis treasure"]},
	OSSUAIRE: {"sols": [D, T], "r": 6, "emprise": 7, "peuples": [3], "nom": ["Trésor de l'ossuaire", "Boneyard treasure"]},
	GLACE: {"sols": [N], "r": 6, "emprise": 7, "peuples": [2, 3], "nom": ["Trésor des glaces", "Ice treasure"]},
	CIRQUE: {"sols": [P, H, T, D, N], "r": 5, "emprise": 14, "peuples": [8, 5], "nom": ["Trésor du cirque rocheux", "Rocky hollow treasure"]},
}
const CASES_PAR_LIEU: int = 28000      # of the map, for each treasure, islands included
const LIEUX_MAX: int = 9
const ESSAIS: int = 160
const PART_SOL: float = 0.7            # of the place that must be of its own ground
const ECART: float = 34.0              # cells between two places
const LOIN_CHATEAU: float = 42.0       # cells, less on the small maps
const PASSAGE: float = 0.34            # rad: half of each way into a clearing


## One of each kind in turn, in any order: two alike only once all have served
static func creer(W: WorldMap, chateaux: Array, lever_ile: Callable) -> void:
	@warning_ignore("integer_division")
	var voulus: int = clampi(W.width * W.height / CASES_PAR_LIEU, 1, LIEUX_MAX)
	var genres: Array = GENRES.keys()
	genres.append(ILE)
	for i in range(genres.size() - 1, 0, -1):
		var j: int = mini(int(VB.rnd() * (i + 1)), i)
		var g: Variant = genres[i]
		genres[i] = genres[j]
		genres[j] = g
	while voulus > 0:
		var poses: int = 0
		for g: String in genres:
			if voulus == 0:
				return
			if lever_ile.call() if g == ILE else _poser(W, chateaux, g):
				voulus -= 1
				poses += 1
		if poses == 0:
			return


static func genre(lieu: Dictionary) -> String:
	return str(lieu.get("genre", ""))


static func est_ile(lieu: Dictionary) -> bool:
	return not GENRES.has(genre(lieu))


## The place, not an island, around this point (px); {}: none
static func autour(W: WorldMap, v: Vector2, marge: float = 0.0) -> Dictionary:
	for l in W.iles:
		if not est_ile(l) and v.distance_to(Iles.centre(W, l)) <= int(GENRES[genre(l)]["emprise"]) * W.tile_w + marge:
			return l
	return {}


static func nom_tresor(W: WorldMap, v: Vector2) -> String:
	var l: Dictionary = autour(W, v)
	if l.is_empty():
		return "Island treasure" if GameDB.lang_idx == 1 else "Trésor de l'île"
	return GENRES[genre(l)]["nom"][1 if GameDB.lang_idx == 1 else 0]


## The same draw for every player, from its place alone
static func de(lieu: Dictionary, sel: int = 0) -> int:
	return hash(Vector3i(int(lieu["x"]), int(lieu["y"]), sel)) & 0x7FFFFFFF


# ================================================================ where
static func _poser(W: WorldMap, chateaux: Array, g: String) -> bool:
	if g == CIRQUE and not W.massifs:
		return false   # in the older mountains anybody would walk through its walls
	var f: Dictionary = GENRES[g]
	var e: int = int(f["emprise"])
	var loin: float = minf(LOIN_CHATEAU, Vector2(W.width, W.height).length() * 0.16)
	if W.width < e * 2 + 12 or W.height < e * 2 + 12:
		return false
	for _e in range(ESSAIS):
		# on whole blocks of the path search (Passages)
		var c := Vector2i(e + 3 + int(VB.rnd() * (W.width - 2 * e - 6)), e + 3 + int(VB.rnd() * (W.height - 2 * e - 6))) / 2 * 2
		if not f["sols"].has(W.terrain_type[c.y * W.width + c.x]):
			continue
		if g == CLAIRIERE and _e < ESSAIS / 2 and W.terrain_type[c.y * W.width + c.x] != H:
			continue   # rather in the woods, which like the tall grass
		var libre: bool = true
		for b in chateaux:
			libre = libre and Vector2(c).distance_to(Vector2(b.x + b.width * 0.5, b.y + b.height * 0.5) / W.tile_w) >= loin + e
		for l in W.iles:
			libre = libre and Vector2(c).distance_to(Vector2(l["x"], l["y"])) >= ECART
		if not libre or not _convient(W, c, e, f["sols"]):
			continue
		var lieu: Dictionary = {"x": c.x, "y": c.y, "r": int(f["r"]), "repaire": false, "genre": g}
		_faconner(W, lieu)
		W.iles.append(lieu)
		return true
	return false


## Neither water, mountain nor road, and mostly its own ground
static func _convient(W: WorldMap, c: Vector2i, e: int, sols: Array) -> bool:
	var bons: int = 0
	var tous: int = 0
	for y in range(-e - 2, e + 3):
		for x in range(-e - 2, e + 3):
			var t: int = W.terrain_type[(c.y + y) * W.width + c.x + x]
			if not t in [P, H, T, D, N]:
				return false
			tous += 1
			bons += 1 if sols.has(t) else 0
	return bons >= tous * PART_SOL


# ================================================================ the ground
static func _faconner(W: WorldMap, lieu: Dictionary) -> void:
	var c := Vector2i(int(lieu["x"]), int(lieu["y"]))
	var g: String = genre(lieu)
	var e: int = int(GENRES[g]["emprise"])
	var phase: float = de(lieu, 1) % 628 / 100.0
	var sens: float = 1.0 if de(lieu, 2) % 2 == 0 else -1.0
	var ici: int = W.terrain_type[c.y * W.width + c.x]
	for y in range(-e, e + 1):
		for x in range(-e, e + 1):
			var v := Vector2(x, y)
			var a: float = v.angle()
			var d: float = v.length() / (0.9 + 0.07 * sin(a * 2.0 + phase) + 0.05 * sin(a * 3.0 - phase * 1.7))
			var t: int = -1
			match g:
				CLAIRIERE:
					t = P if d <= 4.5 or (d <= e and dans_passage(lieu, a)) else H if d <= e else -1
				RUINES:
					# the floor of the temple, its corners fallen in
					if absi(x) <= 6 and absi(y) <= 4 and absi(x) + absi(y) <= 8 + int(phase * 3.0 + a) % 2:
						t = T if ici != T else P
				MARAIS:
					if d <= e:
						t = H if d > 3.2 else P
					for k in range(5):
						var m: Vector2 = Vector2.from_angle(phase + TAU * k / 5.0) * (6.4 if k % 2 == 0 else 7.0)
						if ((v - m) * Vector2(0.85, 1.1)).length() <= 1.9 + (de(lieu, 10 + k) % 10) * 0.07:
							t = W.T_EAU
				OASIS:
					t = P if d <= 6.8 else -1
					if ((v - Vector2(1.5 * sens, -3.6)) / Vector2(4.0, 1.9)).length() <= 1.0:
						t = W.T_EAU
				OSSUAIRE:
					t = (T if ici == D else D) if d <= 5.4 else -1
				GLACE:
					t = N if d <= e else -1
			if t >= 0:
				W.terrain_type[(c.y + y) * W.width + c.x + x] = t
	if g == CIRQUE:
		_murer(W, lieu)


## A ring of rock with a single way in, by blocks of 2 x 2 cells
static func _murer(W: WorldMap, lieu: Dictionary) -> void:
	var entree := Vector2.from_angle(angle_entree(lieu))
	var phase: float = de(lieu, 1) % 628 / 100.0
	for y in range(-7, 7):
		for x in range(-7, 7):
			var v := Vector2(x + 0.5, y + 0.5)
			var d: float = v.length()
			if d < 3.0 or d > 6.6 + 0.5 * sin(v.angle() * 3.0 + phase):
				continue
			if v.dot(entree) > 0.0 and absf(v.dot(entree.orthogonal())) < 1.6:
				continue
			for dy in range(2):
				for dx in range(2):
					W.terrain_type[(int(lieu["y"]) + y * 2 + dy) * W.width + int(lieu["x"]) + x * 2 + dx] = W.T_MONTAGNE


## Never from the north: its cliff faces the player
static func angle_entree(lieu: Dictionary) -> float:
	return [0.0, PI * 0.5, PI, PI * 0.5][de(lieu, 3) % 4]


## The two ways through the trees round a clearing
static func dans_passage(lieu: Dictionary, angle: float) -> bool:
	var a: float = de(lieu, 4) % 628 / 100.0
	return absf(angle_difference(angle, a)) < PASSAGE or absf(angle_difference(angle, a + 2.6)) < PASSAGE * 0.8


## Foret: the wood which hides a clearing; no tree in the other places
static func boiser(W: WorldMap, m: PackedByteArray) -> PackedByteArray:
	for l in W.iles:
		var cachee: bool = genre(l) == CLAIRIERE
		var r: int = int(GENRES[CLAIRIERE]["emprise"]) if cachee else int(l["r"]) + 1
		for y in range(maxi(0, int(l["y"]) - r), mini(W.height, int(l["y"]) + r + 1)):
			for x in range(maxi(0, int(l["x"]) - r), mini(W.width, int(l["x"]) + r + 1)):
				var v := Vector2(x - int(l["x"]), y - int(l["y"]))
				if not cachee:
					m[y * W.width + x] = 0
				elif v.length() <= r:
					m[y * W.width + x] = 255 if v.length() > 5.6 and not dans_passage(l, v.angle()) and Foret._degage(W, x, y) else 0
	return m
