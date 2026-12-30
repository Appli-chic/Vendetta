class_name Mer
extends RefCounted
## The kraken (not in the VB game), a world event (EvenementsMonde) of the custom
## worlds: it haunts a lake for some minutes and never leaves it. It hunts
## swimmers and boats, slower than these but faster than those. The villagers row
## home, only heroes and armies fight it. Its hoard is washed up on the shore.

const CASES_LAC: int = 200             # cells of the smallest lake it takes
const LARGE_KRAKEN: int = 6            # where it rises...
const LARGE_ARRET: int = 4             # ... and how near the land it comes

const DISTANCE_HEROS: float = 500.0    # px: it never rises before a player's eyes

const VIE_KRAKEN: float = 2.0          # x the life of a lair's boss
const PORTEE: int = 26                 # px: its tentacles reach a bit further than its body
const VUE: float = 460.0               # px
const VITESSE: float = 0.8             # x the speed on the plain: a boat goes 1, a swimmer 0.5
const PAS: int = 4                     # speed of an ordinary villager
const FUITE: float = 330.0             # px: the villagers on the water that near row home
const REPU: int = 4                    # victims: it has had enough
const PEUPLE_KRAKEN: int = 2


# ================================================================ lakes
## The largest water with room for it to rise, 0: none is large enough
static func plus_grand_lac(b: Barques) -> int:
	var lac: int = 0
	for i in range(b.au_large.size()):
		var l: int = b.lacs[i]
		if b.au_large[i] >= LARGE_KRAKEN and l != lac and b.tailles[l] >= CASES_LAC and (lac == 0 or b.tailles[l] > b.tailles[lac]):
			lac = l
	return lac


## A free spot of open water in a lake, far from the players' eyes; x < 0: none
static func _au_large(S: GameSimulation, large: int, lac: int) -> Vector2:
	var W: WorldMap = S.world
	var b: Barques = W.barques()
	var choix := PackedInt32Array()
	for i in range(b.au_large.size()):
		if b.au_large[i] >= large and b.lacs[i] == lac:
			choix.append(i)
	for _e in range(40 if not choix.is_empty() else 0):
		var i: int = choix[mini(int(VB.rnd() * choix.size()), choix.size() - 1)]
		var v := Vector2((i % W.width + 0.5) * W.tile_w, (i / W.width + 0.5) * W.tile_h)
		if not S.characters.any(func(p: VendettaCharacter) -> bool: return p.joueur > 0 and v.distance_to(Vector2(p.x, p.y)) < DISTANCE_HEROS):
			return v
	return Vector2(-1, -1)


## Water all the way from one point to the other
static func _voie_libre(b: Barques, de: Vector2, a: Vector2, lac: int) -> bool:
	var n: int = ceili(de.distance_to(a) / 12.0)
	for k in range(1, n + 1):
		if not b.dans_lac(de.lerp(a, float(k) / n), lac):
			return false
	return true


static func _pied(p: VendettaCharacter) -> Vector2:
	return Vector2(p.x + p.width * 0.5, p.y + p.height - 3.0)


## The land nearest to a point of the water, px
static func rive_proche(S: GameSimulation, v: Vector2) -> Vector2i:
	for d in range(16, 1600, 8):
		for k in range(32):
			var q: Vector2 = v + Vector2.from_angle(TAU * k / 32.0) * d
			if S.world.constructible(int(q.x) - 16, int(q.y) - 16, 32, 32):
				return Vector2i(q)
	return Vector2i(v)


# ================================================================ kraken
static func est_kraken(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.fief_id < 0 or p.fief_id >= S.fiefs.size() or not S.fiefs[p.fief_id].horde:
		return false
	return EvenementsMonde.en_cours(S) == EvenementsMonde.KRAKEN and S.fiefs[p.fief_id].repaire_chef == p.id


## Only one at a time, in the largest water of the map
static func lever_kraken(S: GameSimulation) -> bool:
	var lac: int = plus_grand_lac(S.world.barques())
	if lac == 0:
		return false
	var v: Vector2 = _au_large(S, LARGE_KRAKEN, lac)
	if v.x < 0.0:
		return false
	var f: Fief = EvenementsMonde._horde(S)
	EvenementsMonde._lever(S, f, PEUPLE_KRAKEN, 1, Vector2i(v))
	f.repaire_niveau = clampi(Repaires.niveau_vise(EvenementsMonde.minutes(S), 0.0), 1, Repaires.NIVEAU_MAX)
	Repaires._renforcer(S, f)
	var p: VendettaCharacter = S.characters[f.repaire_chef]
	p.name = "Kraken"
	p.flying = false
	p.base_step = PAS
	p.immobile = false
	p.attack_range = PORTEE
	p.max_hp = int(p.max_hp * VIE_KRAKEN)
	p.actualiser_bonus()
	p.set_vie(p.get_max_vie())
	_poser(p, v)
	S.evenement["vivants"] = 0
	S.evenement["kraken"] = S.duree_partie
	S.evenement["x"] = int(v.x)
	S.evenement["y"] = int(v.y)
	return true


static func _poser(p: VendettaCharacter, pied: Vector2) -> void:
	p.x = int(pied.x - p.width * 0.5)
	p.y = int(pied.y - p.height + 3.0)
	p.dir_x = int(p.x)
	p.dir_y = int(p.y)
	p.moving = false


## After each of its steps: the shallows stop it, close to the bank one is safe
static func retenir(S: GameSimulation, p: VendettaCharacter, x: float, y: float) -> void:
	var b: Barques = S.world.barques()
	var lac: int = b.lac_en(Vector2(x + p.width * 0.5, y + p.height - 3.0))
	if lac > 0 and (b.lac_en(_pied(p)) != lac or b.large_en(_pied(p)) < LARGE_ARRET):
		p.x = x
		p.y = y
		if p.action != 300:   # it was only wandering: it will go elsewhere
			p.action = 0
			p.moving = false


## Every 10 ticks while it is there: what it does, and who flees.
## True once it has had enough.
static func suivre_kraken(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.attack_range != PORTEE or p.flying:   # its race, after a loading
		p.attack_range = PORTEE
		p.flying = false
		p.actualiser_bonus()
	var b: Barques = S.world.barques()
	var lac: int = b.lac_en(_pied(p))
	if lac == 0:   # carried onto the land, by a tornado
		_poser(p, Vector2(S.evenement["x"], S.evenement["y"]))
		lac = b.lac_en(_pied(p))
	var moi: Vector2 = _pied(p)
	S.evenement["x"] = int(moi.x)
	S.evenement["y"] = int(moi.y)
	if p.action == 300:
		var t: VendettaCharacter = S.get_character(p.target_char_id)
		if t != null and not t.alive:
			S.evenement["vivants"] = int(S.evenement["vivants"]) + 1
			if int(S.evenement["vivants"]) >= REPU:
				return true
	var cible: int = -1
	var distance: float = VUE
	for q in S.characters:
		if q.team_id == p.team_id or q.is_projectile or not q.is_attackable() or q.get_volant():
			continue
		var v: Vector2 = _pied(q)
		var d: float = moi.distance_to(v)
		if d > VUE or b.lac_en(v) != lac:
			continue
		if d < FUITE and q.is_ai and q.joueur == 0 and q.choose_ai and not q.is_summon:
			_fuir(S, q)
		if d < distance and _voie_libre(b, moi, v, lac):
			distance = d
			cible = q.id
	if cible >= 0:
		if p.action != 300 or p.target_char_id != cible:
			p.attaquer_perso(cible)
	elif p.action == 300 or not p.moving:
		p.action = 0
		p.moving = false
		for _e in range(12):
			var v: Vector2 = moi + Vector2.from_angle(VB.rnd() * TAU) * (60.0 + 200.0 * VB.rnd())
			if b.lac_en(v) == lac and b.large_en(v) >= LARGE_ARRET and _voie_libre(b, moi, v, lac):
				p.aller_a(int(v.x - p.width * 0.5), int(v.y - p.height + 3.0), true)
				break
	return false


static func _fuir(S: GameSimulation, q: VendettaCharacter) -> void:
	if S.houses[q.id].is_visible():
		if q.action != 101:
			S.ai.ia_rentrer_maison(q.id)
	elif q.action != 202 and S.castles[q.fief_id].is_visible():
		q.rentrer_chateau(S.castles[q.fief_id])
