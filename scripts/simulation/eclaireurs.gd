class_name Eclaireurs
extends RefCounted
## What the computer's nations know of the others when there is a fog of war.
## The same rule as for a player: each nation has its own Brouillard. It strikes
## only whom its people, or its allies', see; it marches only on a village it
## has found, judged by what was last seen of it. To find them it sends a
## scout, who dies like anybody else.
##
## In Fief.cerveau (saves and network play follow):
##   rap      fief -> [strength, wealth, duree_partie] when its castle was last seen
##   ecl      the scout, -1: none
##   ev       the village they go and look at, -1: they explore
##   er, ei   their road (x, y, x, y...) and the point they walk to
##   en, efin when the scout comes home; when the current leg is given up
##   ecd      no other scout before
##   app      villages heard of: the merchants talk at the markets

const DEBUT: float = 2.0               # minutes
const PAUSE: float = 0.7               # minutes between two scouts
const TOURNEE: float = 5.0             # minutes away from home
const DUREE_ETAPE: float = 100.0       # s
const MATIN: int = 5                   # at night one sees too little
const SOIR: int = 21
const PAS_RAPPORT: int = 5             # s between two looks at the villages in sight
const PAS_ENVOI: int = 10
const VIEUX: float = 7.0               # minutes: they go and see again
const PERIME: float = 20.0             # minutes: no war on so old a report
const OUBLI: float = 10.0              # minutes to be wrong twice as much about a strength
const TIRAGES: int = 40                # places drawn, the best of which is explored
const ESSAIS: int = 4                  # roads looked for
const ALENTOURS: float = 300.0         # px
const NOIR_MIN: int = 5                # of 9 places there: not for a corner nobody has seen
const PAS_ROUTE: int = 3
const ARRIVEE: float = 90.0


# ================================================================ what a nation knows
static func connait_village(S: GameSimulation, f: Fief, x: Fief) -> bool:
	return Brouillard.sait_batiment(S, f.id, S.castles[x.id])


## [strength, wealth, when], []: never seen
static func rapport(f: Fief, x: Fief) -> Array:
	return f.cerveau.get("rap", {}).get(str(x.id), [])


static func _age(S: GameSimulation, r: Array) -> float:
	return float(S.duree_partie - int(r[2])) / Strategie._ticks(S, 1.0)


## Enough to march on it
static func renseigne(S: GameSimulation, f: Fief, x: Fief) -> bool:
	if not Brouillard.actif(S):
		return true
	var r: Array = rapport(f, x)
	return not r.is_empty() and _age(S, r) < PERIME and connait_village(S, f, x)


static func est(S: GameSimulation, p: VendettaCharacter) -> bool:
	return p.fief_id >= 0 and p.fief_id < S.fiefs.size() and int(S.fiefs[p.fief_id].cerveau.get("ecl", -1)) == p.id


## The AI of the scout, in place of its trade
static func ia_membre(S: GameSimulation, p: VendettaCharacter) -> bool:
	if not est(S, p):
		return false
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	p.recuperer_auto_moral()
	return true


# ================================================================ once a second
static func actualiser(S: GameSimulation) -> void:
	if not Brouillard.actif(S):
		return
	_perdre_de_vue(S)
	@warning_ignore("integer_division")
	var seconde: int = S.duree_partie / maxi(1, S.speed_hz)
	for f in S.fiefs:
		if f.repaire or not f.cerveau.has("ecl"):
			continue
		if (seconde + f.id) % PAS_RAPPORT == 0:
			_observer(S, f)
		if int(f.cerveau["ecl"]) >= 0:
			_mener(S, f)
		elif (seconde + f.id) % PAS_ENVOI == 0:
			_envoyer(S, f)


## Those who chase somebody nobody sees any more go where they were last seen,
## less than a second ago, and look for something else once there
static func _perdre_de_vue(S: GameSimulation) -> void:
	for p in S.characters:
		if p.action != 300 or not p.is_ai or not p.alive or p.is_projectile or not p.is_visible() or Caravanes._engages.has(p.id):
			continue
		var q: VendettaCharacter = S.get_character(p.target_char_id)
		if q == null or q.team_id == p.team_id or q.fief_id < 0 or S.fiefs[q.fief_id].repaire or not q.is_attackable():
			continue   # beasts, monsters and caravans have their own rules
		if not Brouillard.sait_perso(S, p.fief_id, q):
			p.aller_a(int(q.x), int(q.y), true)


static func _observer(S: GameSimulation, f: Fief) -> void:
	var b: Brouillard = Brouillard.pour(S, f.id)
	for x in EvenementsMonde._villages(S):
		if x.team_id == f.team_id:
			continue
		var v: Vector2 = Repaires._centre(S.castles[x.id])
		if b.voit(v.x, v.y):
			f.cerveau["rap"][str(x.id)] = [Raids.force(Strategie.chez_eux(S, x)), EvenementsMonde.richesse(S, x), S.duree_partie]


## A caravan of f has reached a market: its people hear of a village they did not
## know, the nearest to that market. For a player's kingdom too
static func au_marche(S: GameSimulation, f: Fief, marche: Vector2) -> void:
	if not Brouillard.actif(S) or not f.cerveau.has("app"):
		return
	var choix: Fief = null
	for x: Fief in _ennemis(S, f):
		if not connait_village(S, f, x) and (choix == null or marche.distance_to(Repaires._centre(S.castles[x.id])) < marche.distance_to(Repaires._centre(S.castles[choix.id]))):
			choix = x
	if choix == null:
		return
	f.cerveau["app"].append(choix.id)
	S.evenement_annonce.emit({"cle": "village_appris", "nom": Raids.nom(S, choix), "fief": f.id})


# ================================================================ the scout
static func _envoyer(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	if S.duree_partie < int(c["ecd"]) or EvenementsMonde.minutes(S) < DEBUT or S.heures < MATIN or S.heures >= SOIR - 2:
		return
	# a human emperor explores, or sends, whom they like
	if not EvenementsMonde._debout(S, f.id) or Strategie.en_guerre(f) or Strategie.empereur_humain(S, f) or str(c["but"]) == Strategie.DEFENDRE:
		return
	if not _a_voir(S, f):
		return
	var choix: VendettaCharacter = null
	var max_: float = 0.0
	for p in S.characters:
		if p.fief_id != f.id or not Raids._peut_partir(p) or Strategie.membre(S, p) or f.raid_membres.has(p.id) or Tactique.fuit(S, p) or p.get_vie() < p.get_max_vie() * 0.8:
			continue
		var v: float = p.bonus_move + (2.0 if p.ai_file in Strategie.SOLDATS else 0.0)
		if v > max_:
			max_ = v
			choix = p
	if choix == null:
		return
	c["ecl"] = choix.id
	c["en"] = S.duree_partie + Strategie._ticks(S, TOURNEE)
	_etape(S, f, choix)


static func _ennemis(S: GameSimulation, f: Fief) -> Array:
	return EvenementsMonde._villages(S).filter(func(x: Fief) -> bool: return x.team_id != f.team_id)


static func _a_voir(S: GameSimulation, f: Fief) -> bool:
	return _ennemis(S, f).any(func(x: Fief) -> bool: return rapport(f, x).is_empty() or _age(S, rapport(f, x)) > VIEUX or not connait_village(S, f, x))


## Where to now: a village seen long ago, else, or as well, what nobody has seen
static func _etape(S: GameSimulation, f: Fief, p: VendettaCharacter) -> void:
	var c: Dictionary = f.cerveau
	var ici := Vector2(p.x, p.y)
	var vieux: Fief = null
	var age: float = VIEUX
	var inconnus: bool = false
	for x: Fief in _ennemis(S, f):
		if not connait_village(S, f, x):
			inconnus = true
			continue
		var r: Array = rapport(f, x)
		var a: float = INF if r.is_empty() else _age(S, r)
		if a > age:
			age = a
			vieux = x
	var route: Array[int] = []
	c["ev"] = -1
	if vieux != null and (not inconnus or VB.rnd() < 0.5):
		route = Caravanes.chemin(S.world, ici, Repaires._centre(S.castles[vieux.id]))
		c["ev"] = vieux.id
	elif inconnus:
		route = _explorer(S, f, ici)
	if route.size() < 2:
		_finir(S, f)
		return
	c["er"] = route
	@warning_ignore("integer_division")
	c["ei"] = mini(PAS_ROUTE, route.size() / 2 - 1)
	c["efin"] = S.duree_partie + int(DUREE_ETAPE * S.speed_hz)


## The road to a place not far whose surroundings are mostly unknown
static func _explorer(S: GameSimulation, f: Fief, ici: Vector2) -> Array[int]:
	var b: Brouillard = Brouillard.pour(S, f.id)
	var W: WorldMap = S.world
	var places: Array = []
	for _i in range(TIRAGES):
		var v := Vector2(VB.rnd() * W.pixel_w, VB.rnd() * W.pixel_h)
		if b.connait(v.x, v.y) or not W.constructible(int(v.x), int(v.y), 32, 32) or Iles.sur(W, v):
			continue
		var noir: int = 1
		for k in range(8):
			var q: Vector2 = v + Vector2.from_angle(k * TAU / 8.0) * ALENTOURS
			if q.x > 0.0 and q.y > 0.0 and q.x < W.pixel_w and q.y < W.pixel_h and not b.connait(q.x, q.y):
				noir += 1
		if noir >= NOIR_MIN:
			places.append([noir / (0.3 + ici.distance_to(v) / W.diagonal), v])
	places.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for l: Array in places.slice(0, ESSAIS):
		var route: Array[int] = Caravanes.chemin(W, ici, l[1])
		if route.size() >= 2:
			return route
	return []


static func _mener(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	var p: VendettaCharacter = S.get_character(int(c["ecl"]))
	if p == null or not p.alive or not p.is_ai or p.fief_id != f.id:
		_finir(S, f)
		return
	if p.envol_fin > S.duree_partie or Tactique.fuit(S, p) or p.is_in_combat():
		return
	if S.heures >= SOIR or S.heures < MATIN or not EvenementsMonde._debout(S, f.id):
		_finir(S, f)
		return
	var v := Vector2(c["er"][int(c["ei"]) * 2], c["er"][int(c["ei"]) * 2 + 1])
	@warning_ignore("integer_division")
	var dernier: int = c["er"].size() / 2 - 1
	var vu: bool = false
	if int(c["ev"]) >= 0:   # no need to knock at the door
		var r: Array = rapport(f, S.fiefs[int(c["ev"])])
		vu = not r.is_empty() and _age(S, r) < 0.5
	var la: bool = Vector2(p.x, p.y).distance_to(v) < ARRIVEE
	if vu or S.duree_partie >= int(c["efin"]) or (la and int(c["ei"]) >= dernier):
		if S.duree_partie >= int(c["en"]) or not _a_voir(S, f):
			_finir(S, f)
			return
		_etape(S, f, p)
		if int(c["ecl"]) < 0:
			return
		v = Vector2(c["er"][int(c["ei"]) * 2], c["er"][int(c["ei"]) * 2 + 1])
	elif la:
		c["ei"] = mini(int(c["ei"]) + PAS_ROUTE, dernier)
		v = Vector2(c["er"][int(c["ei"]) * 2], c["er"][int(c["ei"]) * 2 + 1])
	if p.action != 1 or absi(p.dir_x - int(v.x)) > 2 or absi(p.dir_y - int(v.y)) > 2:
		p.aller_a(int(v.x), int(v.y), true)


static func _finir(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	var p: VendettaCharacter = S.get_character(int(c["ecl"]))
	c["ecl"] = -1
	c["er"] = []
	c["ev"] = -1
	c["ecd"] = S.duree_partie + Strategie._ticks(S, PAUSE)
	if p != null and p.alive and p.is_ai and p.fief_id == f.id:
		S.ai.ia_rentrer_chateau(p.id, false)
