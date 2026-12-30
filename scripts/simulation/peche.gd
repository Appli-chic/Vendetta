class_name Peche
extends RefCounted
## Fishing (not in the VB game). In the custom worlds, schools of fish swim near
## the shores, on top of the usual deposits. A character wades in to catch fish,
## eaten raw or smoked in a fishing hut, whose fishermen settle by the water.
## Smoked fish leaves whoever eats it well fed for a while. A player's hero
## sometimes pulls out a big fish, or a sunken treasure.
## Without a school (scenarios, maps with no water) nobody takes up the trade.

const POISSON: int = 26                # in GameDB.resources
const POISSON_FUME: int = 27
const BANC: int = 8                    # in GameDB.terrain_resources, after the VB ones
const PECHERIE: String = "PECHERIE"    # in GameDB.building_id_map
const IA_PECHEUR: String = "Pecheur.ia"
const VILLAGE_MIN: int = 5             # villagers with a trade, to spare one
const METIER_DE_SECOURS: int = 0       # wheat farm, for a fisherman without fish

# ---- Well fed (BienNourri of the resource: how long, a new meal starts it again)
const ENERGIE_BIEN_NOURRI: float = 0.25    # part of the full energy given back over DUREE_REF
const DUREE_REF: float = 90.0              # s
const RECHARGE_BIEN_NOURRI: float = 1.2    # x the speed attack and defense come back

# ---- Rare catches, chances per fish caught by a hero
const CHANCE_GROS: float = 1.0 / 40.0
const CHANCE_TRESOR: float = 1.0 / 200.0
const GROS_POISSON: float = 10.0           # fish in one
const TRESOR_OR: float = 150.0             # x (1 + age of the village) x 0.7..1.3

## [title, text] in French, then English; %s: the hero
const TEXTES: Dictionary = {
	"tresor_englouti": [["Un trésor englouti !", "Remonté dans ses filets par %s"], ["A sunken treasure!", "Pulled up by %s"]],
}

const RIVE_MAX: int = 7                # cells from the land to a school, at most
const MARGE_RIVE: int = 4              # and at least (3 cells of water between), when the lake is wide enough
const CASES_MIN: int = 6               # shore cells of the smallest pond with fish
const CASES_PAR_BANC: int = 220        # shore cells for each school of a lake
const BANCS_PAR_LAC: int = 3           # at most
const ECART: float = 260.0             # px between two schools
const PORTEE: float = 1100.0           # px from the castle: further, not worth the walk


static func est_pecherie(type_batiment: int) -> bool:
	return type_batiment >= 0 and type_batiment == int(GameDB.building_id_map.get(PECHERIE, -1))


static func est_poisson(ressource: int) -> bool:
	return ressource == POISSON or ressource == POISSON_FUME


static func il_y_en_a(S: GameSimulation) -> bool:
	return S != null and S.resources.any(func(r: ResourceNode) -> bool: return r.appearance == BANC)


## How well the fish bite: 1 is the ordinary catch
static func rendement(pluie: float, _saison: int) -> float:
	# TODO(you): winter spares the fish while the crops sleep; should it stay so?
	return 1.0 + 0.3 * pluie


static func coef_recolte(S: GameSimulation, ressource: int) -> float:
	return rendement(Saisons.pluie(S), Saisons.saison(S)) if ressource == POISSON and Saisons.actives(S) else 1.0


# ================================================================ well fed
static func nourrir(S: GameSimulation, p: VendettaCharacter, ressource: int) -> void:
	var duree: float = float(VB.res(ressource).get("well_fed", 0.0))
	if duree > 0.0 and S != null:
		p.nourri_fin = S.duree_partie + int(duree * S.speed_hz)


## Seconds left, 0: no
static func bien_nourri(S: GameSimulation, p: VendettaCharacter) -> float:
	return maxf(0.0, float(p.nourri_fin - S.duree_partie) / maxf(1.0, S.speed_hz)) if S != null else 0.0


## Energy given back in `ticks`
static func energie(S: GameSimulation, p: VendettaCharacter, ticks: int) -> float:
	if bien_nourri(S, p) <= 0.0:
		return 0.0
	return ENERGIE_BIEN_NOURRI * p.get_max_energie() * ticks / (DUREE_REF * maxf(1.0, S.speed_hz))


static func coef_recharge(S: GameSimulation, p: VendettaCharacter) -> float:
	return RECHARGE_BIEN_NOURRI if bien_nourri(S, p) > 0.0 else 1.0


# ================================================================ rare catches
## A hero has just caught `gain` fish (much less than one at a time)
static func prise(S: GameSimulation, p: VendettaCharacter, gain: float) -> void:
	if p.joueur <= 0 or p.is_summon or not Saisons.actives(S):
		return
	var de: float = VB.rnd()
	if de < CHANCE_TRESOR * gain:
		pecher_tresor(S, p)
	elif de < (CHANCE_TRESOR + CHANCE_GROS) * gain:
		pecher_gros(p)


static func pecher_gros(p: VendettaCharacter) -> void:
	p.set_ressource(POISSON, p.get_ressource(POISSON) + GROS_POISSON)
	_dire(p, "A big one! +%d fish" if GameDB.lang_idx == 1 else "Une belle prise ! +%d poissons", int(GROS_POISSON))


static func pecher_tresor(S: GameSimulation, p: VendettaCharacter) -> void:
	var montant: int = int(TRESOR_OR * (1 + S.fiefs[p.fief_id].age) * (0.7 + 0.6 * VB.rnd()))
	p.set_argent(p.get_argent() + montant)
	_dire(p, "A treasure! +%d gold" if GameDB.lang_idx == 1 else "Un trésor ! +%d or", montant)
	S.evenement_annonce.emit({"cle": "tresor_englouti", "nom": p.name})
	S.sfx_requested.emit("055-Right01.wav")


static func _dire(p: VendettaCharacter, texte: String, n: int) -> void:
	p.set_commentaires("")   # whatever was being said
	p.set_commentaires(texte % n)


# ================================================================ schools
## Adds the schools at the end of the list of resources
static func placer(S: GameSimulation) -> void:
	if BANC >= GameDB.terrain_resources.size():
		return
	var W: WorldMap = S.world
	var terres: Array = range(WorldMap.T_EAU)
	var d_terre: PackedByteArray = W.distance_terrain(terres, RIVE_MAX)
	@warning_ignore("integer_division")
	var lc: int = ceili(float(S.AFF_RES_W) / W.tile_w)
	var hc: int = ceili(float(S.AFF_RES_H) / W.tile_h)
	var cases: Array[Vector2i] = _cases(W, d_terre, lc, hc)
	var poses: Array[Vector2] = []
	for lac: Array in _lacs(cases):
		if lac.size() < CASES_MIN:
			continue
		var large: Array = lac.map(func(c: Vector2i) -> int: return _au_large(d_terre, W, c.x, c.y, lc, hc))
		var marge: int = mini(MARGE_RIVE, large.max())   # the middle of a small pond
		var voulus: int = clampi(roundi(float(lac.size()) / CASES_PAR_BANC), 1, BANCS_PAR_LAC)
		lac = range(lac.size()).filter(func(k: int) -> bool: return large[k] >= marge).map(func(k: int) -> Vector2i: return lac[k])
		# nobody fishes under the eyes of a lair's guards
		lac = lac.filter(func(c: Vector2i) -> bool: return Repaires.distance_repaire(S, c.x * W.tile_w, c.y * W.tile_h) >= Repaires.DISTANCE_RESSOURCES \
			and not Iles.sur(W, Vector2(c.x * W.tile_w, c.y * W.tile_h), RIVE_MAX * W.tile_w))   # nor builds a hut on an island
		if lac.is_empty():
			continue
		for _e in range(voulus * 12):
			if voulus <= 0:
				break
			var c: Vector2i = lac[mini(VB.vint(VB.rnd() * lac.size()), lac.size() - 1)]
			var v := Vector2(c.x * W.tile_w, c.y * W.tile_h)
			if poses.any(func(q: Vector2) -> bool: return q.distance_to(v) < ECART):
				continue
			poses.append(v)
			voulus -= 1
			var r := ResourceNode.new()
			r.init_node(S.resources.size(), BANC, int(v.x), int(v.y))
			S.resources.append(r)


## Where a school fits: water all over, not too far from the land
static func _cases(W: WorldMap, d_terre: PackedByteArray, lc: int, hc: int) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	for cy in range(W.height - hc + 1):
		for cx in range(W.width - lc + 1):
			if _au_large(d_terre, W, cx, cy, lc, hc) <= RIVE_MAX and _dans_eau(W, cx, cy, lc, hc):
				cases.append(Vector2i(cx, cy))
	return cases


## `cases` (the water near the shores) split into lakes: cells that touch
static func _lacs(cases: Array[Vector2i]) -> Array:
	var restantes: Dictionary = {}
	for c in cases:
		restantes[c] = true
	var lacs: Array = []
	for c in cases:
		if not restantes.erase(c):
			continue
		var lac: Array[Vector2i] = [c]
		var k: int = 0
		while k < lac.size():
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if restantes.erase(lac[k] + d):
					lac.append(lac[k] + d)
			k += 1
		lacs.append(lac)
	return lacs


## Cells from the land (1: right against it) to the nearest side of a school
static func _au_large(d_terre: PackedByteArray, W: WorldMap, cx: int, cy: int, lc: int, hc: int) -> int:
	# the edge of the map counts as a shore
	var d: int = mini(mini(cx, cy), mini(W.width - lc - cx, W.height - hc - cy)) + 1
	for y in range(cy, cy + hc):
		for x in range(cx, cx + lc):
			d = mini(d, d_terre[y * W.width + x])
	return d


static func _dans_eau(W: WorldMap, cx: int, cy: int, lc: int, hc: int) -> bool:
	for y in range(cy, cy + hc):
		for x in range(cx, cx + lc):
			if W.terrain_type[y * W.width + x] != WorldMap.T_EAU:
				return false
	return true


# ================================================================ fishermen
static func _banc_du_fief(S: GameSimulation, fief: int) -> ResourceNode:
	if fief < 0 or fief >= S.castles.size():
		return null
	var c: VendettaBuilding = S.castles[fief]
	var centre := Vector2(c.x + c.width / 2.0, c.y + c.height / 2.0)
	var proche: ResourceNode = null
	var d_min: float = PORTEE
	for r in S.resources:
		if r.appearance == BANC:
			var d: float = centre.distance_to(Vector2(r.x, r.y))
			if d < d_min:
				d_min = d
				proche = r
	return proche


static func a_portee(S: GameSimulation, fief: int) -> bool:
	return _banc_du_fief(S, fief) != null


## The house an IA script asks for: a fisherman without fish grows wheat
static func maison_voulue(S: GameSimulation, fief: int, type_batiment: int) -> int:
	return METIER_DE_SECOURS if est_pecherie(type_batiment) and not a_portee(S, fief) else type_batiment


## Every village near fish has a fisherman: one script among fifty, chance
## alone would leave most of them without
static func recruter(S: GameSimulation) -> void:
	if not il_y_en_a(S):
		return
	for f in range(S.fiefs.size()):
		if not a_portee(S, f):
			continue
		var gens: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
			return p.fief_id == f and p.joueur == 0 and not S.nopersos.has(p.id) and p.choose_ai)
		if gens.size() >= VILLAGE_MIN and not gens.any(func(p: VendettaCharacter) -> bool: return p.ai_file == IA_PECHEUR):
			gens[0].ai_file = IA_PECHEUR


## By the school nearest to the castle -> [found, x, y]
static func emplacement(S: GameSimulation, perso: int, largeur: int, hauteur: int) -> Array:
	var r: ResourceNode = _banc_du_fief(S, S.characters[perso].fief_id)
	if r == null:
		return [false, 0, 0]
	for k in range(60):
		var rayon: float = 70.0 + 5.0 * k
		var v: Vector2 = Vector2(r.x, r.y) + Vector2.from_angle(VB.rnd() * TAU) * rayon * (0.6 + 0.4 * VB.rnd())
		var x: int = int(v.x) - largeur / 2
		var y: int = int(v.y) - hauteur / 2
		if S.ai.obstacle(perso, x, y, largeur, hauteur) == 0:
			return [true, x, y]
	return [false, 0, 0]
