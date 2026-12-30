class_name Iles
extends RefCounted
## Islands (not in the VB game), raised in the widest lakes of the generated
## worlds: one with a monster lair, the others with a treasure that comes back
## long after it was taken. A reason to swim, or to build a fishing hut and row.
## WorldMap.iles keeps them: [{"x", "y": middle, in cells, "r": radius, "repaire"}]

const RAYON_REPAIRE: int = 8           # cells: the camp and a walk round it
const RAYON_TRESOR: int = 4
const RAYON_ILOT: int = 3              # on small maps, whose lakes are narrow
const ANNEAU: int = 4                  # cells of water all around, at least (one less round an islet)
const ECART: int = 12                  # between two islands
const CASES_PAR_TRESOR: int = 32768    # of the map, for each treasure island
const TRESORS_MAX: int = 4
const ESSAIS: int = 200

const RETOUR_TRESOR: float = 20.0      # minutes between the last theft and a new treasure
const DISTANCE_HEROS: float = 700.0    # px: never before a player's eyes
const PARI_REPAIRE: float = 0.5        # chance that a lair coming back takes the free island


static func creer(W: WorldMap, avec_repaire: bool) -> void:
	var au_large: PackedByteArray = W.barques().au_large
	@warning_ignore("integer_division")
	var tresors: int = clampi(W.width * W.height / CASES_PAR_TRESOR, 1, TRESORS_MAX)
	if avec_repaire:
		_lever(W, au_large, RAYON_REPAIRE, true)
	for _i in range(tresors):
		if not _lever(W, au_large, RAYON_TRESOR, false):
			_lever(W, au_large, RAYON_ILOT, false)
	if not W.iles.is_empty():
		W.reformer_terrain()
		W.oublier_eaux()


static func _lever(W: WorldMap, au_large: PackedByteArray, r: int, repaire: bool) -> bool:
	var anneau: int = ANNEAU if r > RAYON_ILOT else ANNEAU - 1
	var choix := PackedInt32Array()
	for i in range(au_large.size()):
		if au_large[i] <= r + anneau:
			continue
		var v := Vector2(i % W.width, i / W.width)
		if W.iles.all(func(ile: Dictionary) -> bool: return v.distance_to(Vector2(ile["x"], ile["y"])) >= r + int(ile["r"]) + ECART):
			choix.append(i)
	var c: int = -1
	for _e in range(ESSAIS if not choix.is_empty() else 0):
		c = choix[mini(int(VB.rnd() * choix.size()), choix.size() - 1)]
		if _entouree(W, Vector2i(c % W.width, c / W.width), r + anneau):
			break
		c = -1
	if c < 0:
		return false   # no lake wide enough
	var centre := Vector2i(c % W.width, c / W.width)
	var neige: bool = _pays(W, centre) == WorldMap.T_NEIGE
	var phase: float = VB.rnd() * TAU
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var a: float = Vector2(x, y).angle()
			var bord: float = r * (0.88 + 0.07 * sin(a * 2.0 + phase) + 0.05 * sin(a * 3.0 - phase * 1.7))
			var d: float = Vector2(x, y).length()
			if d <= bord:
				var t: int = WorldMap.T_NEIGE if neige else (WorldMap.T_DESERT if d > bord - 1.6 else WorldMap.T_PLAINE)
				W.terrain_type[(centre.y + y) * W.width + centre.x + x] = t
	W.iles.append({"x": centre.x, "y": centre.y, "r": r, "repaire": repaire})
	return true


## Water on the whole circle (au_large counts cells along the axes: a bank can be
## nearer across)
static func _entouree(W: WorldMap, c: Vector2i, rayon: int) -> bool:
	for r in [rayon, rayon - 2]:
		for k in range(32):
			var v := Vector2i((Vector2(c) + Vector2.from_angle(TAU * k / 32.0) * r).round())
			if W.barques().lacs[v.y * W.width + v.x] == 0:
				return false
	return true


## The land nearest to a point of the water
static func _pays(W: WorldMap, c: Vector2i) -> int:
	for d in range(1, maxi(W.width, W.height)):
		for k in range(16):
			var v: Vector2i = c + Vector2i(Vector2.from_angle(TAU * k / 16.0) * d)
			if v.x >= 0 and v.y >= 0 and v.x < W.width and v.y < W.height and W.terrain_type[v.y * W.width + v.x] != WorldMap.T_EAU:
				return W.terrain_type[v.y * W.width + v.x]
	return WorldMap.T_PLAINE


## px
static func centre(W: WorldMap, ile: Dictionary) -> Vector2:
	return Vector2((int(ile["x"]) + 0.5) * W.tile_w, (int(ile["y"]) + 0.5) * W.tile_h)


## Is this point on an island, or within `marge` px of one?
static func sur(W: WorldMap, v: Vector2, marge: float = 0.0) -> bool:
	for ile in W.iles:
		if v.distance_to(centre(W, ile)) <= (int(ile["r"]) + 1) * W.tile_w + marge:
			return true
	return false


# ================================================================ lair
## Where the camp of a lair goes on the island made for it; x < 0: no such
## island, or it is taken, or too near a kingdom
static func place_repaire(S: GameSimulation) -> Vector2i:
	var ppl: Dictionary = GameDB.peoples[0]
	for ile in S.world.iles:
		if not ile["repaire"]:
			continue
		var c: Vector2 = centre(S.world, ile)
		var libre: bool = true
		for i in range(S.castles.size()):
			if S.castles[i].is_visible() and c.distance_to(Repaires._centre(S.castles[i])) < Repaires._distance_royaume(S) * 0.7:
				libre = false
		if libre:
			return Vector2i(c) - Vector2i(int(ppl.get("castle_w", 128)), 141) / 2
	return Vector2i(-1, -1)


# ================================================================ treasures
## All the islands without one get theirs, out of the players' sight
static func deposer_tresors(S: GameSimulation) -> void:
	for ile in S.world.iles:
		if ile["repaire"]:
			continue
		var c: Vector2 = centre(S.world, ile)
		if _tresor(S, c) or S.characters.any(func(p: VendettaCharacter) -> bool: return p.joueur > 0 and c.distance_to(Vector2(p.x, p.y)) < DISTANCE_HEROS):
			continue
		var t: Treasure = S.treasures[S.tresor_creer(int(c.x) - S.AFF_TRESOR_W / 2, int(c.y) - S.AFF_TRESOR_H / 2)]
		t.ile = true
		Repaires._remplir_tresor(t, clampi(3 + Repaires.niveau_vise(EvenementsMonde.minutes(S), 0.0), 1, Repaires.NIVEAU_MAX))


static func _tresor(S: GameSimulation, c: Vector2) -> bool:
	return S.treasures.any(func(t: Treasure) -> bool: return t.ile and c.distance_to(Vector2(t.x, t.y)) < 60.0)


## Every 10 ticks. evenement["iles"]: when the taken ones come back, 0: none is
static func actualiser(S: GameSimulation) -> void:
	if S.world.iles.all(func(ile: Dictionary) -> bool: return ile["repaire"] or _tresor(S, centre(S.world, ile))):
		S.evenement["iles"] = 0
	elif int(S.evenement["iles"]) == 0:
		S.evenement["iles"] = S.duree_partie + EvenementsMonde._ticks(S, RETOUR_TRESOR)
	elif S.duree_partie >= int(S.evenement["iles"]):
		deposer_tresors(S)
