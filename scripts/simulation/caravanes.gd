class_name Caravanes
extends RefCounted
## Trade (not in the VB game), in the worlds with events. Neutral markets stand
## between the kingdoms. Now and then a merchant leaves a castle with a loaded
## mule and guards, and follows the roads to the nearest market; some of the
## villagers walk with them. The goods are real: out of the castle's stock,
## which gets their price when they arrive.
## A nation living near the road may send people to lie in wait for it; or
## bandits do. A player of the kingdom who walks with the caravan is paid when
## it arrives; the others may plunder it.
##
## A caravan is a hidden fief like the herds of Faune, in the team of the village
## it comes from: the usual rules tell friend from foe. So are the bandits and
## the markets, in teams of their own. Fief.convoi (saves and network play
## follow), {} for others:
##   g        MARCHANDS, BRIGANDS or MARCHE, "" when it is over: used again by the next one
##   de, vers the village, the market; r, n: the goods (n 0: plundered); or: the merchant's purse
##   i        next point of Fief.convoi_route (x, y, x, y...)
##   t, e     seconds on the way, and of each player beside it (id -> seconds)
##   esc      villagers who walk with it
##   pf, pil  the nation lying in wait (-1: none) and its people
##   pn, pi   how many they were, and the point of the route where they wait
##   vu       1 once they have attacked
##   emb      point of the route where bandits come, -1: none (any more)
##   b        fief of the bandits (of the caravan, for bandits), -1: none
##   fin      duree_partie at which it gives up, whatever happens
##   x, y     where the goods were lost

const MARCHANDS: String = "marchands"
const BRIGANDS: String = "brigands"
const MARCHE: String = "marche"

# ---- The markets
const VILLAGES_PAR_MARCHE: float = 3.0
const MARCHES_MAX: int = 5
const LOIN_CHATEAU: float = 900.0      # px, less on small maps
const RAYON_MARCHE: int = 72           # px of free ground
const ARRIVEE: float = 70.0
const CANDIDATS: int = 400

# ---- Villagers with the caravan, and those of the nation lying in wait
const PART_ESCORTEURS: float = 0.05    # of those who can leave their work
const ESCORTEURS_MAX: int = 3
const CHANCE_PILLAGE: float = 0.55
const PART_PILLARDS: float = 0.25      # at most
const AUDACE_MIN: float = 0.8          # x the strength of the caravan: how many come
const AUDACE_MAX: float = 1.3
const PILLARDS_MIN: int = 2
const PILLARDS_MAX: int = 7
const PILLAGE_DE: float = 0.35         # of the way: where they may wait
const PILLAGE_A: float = 0.85
const DETOURS: float = 1.25            # x the straight line, for people who walk
const PORTEE_NATION: float = 0.33      # x the diagonal: how far from home it plunders
const VUE_PILLARDS: float = 380.0
const PERTES_PILLARDS: float = 0.7     # they run away
const DEPART_ATTENTE: int = 14         # s the merchant waits for the villagers
const DUREE_BUTIN: float = 0.5         # minutes to pick the goods up
const PORTEURS: int = 2
const CHARGE_PLEINE: float = 10.0      # of the goods: enough to go home with
const DUREE_RETOUR: float = 4.0        # minutes to bring them home

# ---- How often (minutes of play). Rare enough to stay a small event
const DEBUT: float = 4.0
const PAUSE_MIN: float = 4.0
const PAUSE_MAX: float = 6.5
const NOUVEL_ESSAI: float = 0.5
const VILLAGES_PAR_CARAVANE: int = 2   # on the way at the same time: one for each so many villages
const PART_JOUEUR: float = 0.6         # chance that it leaves a player's village
const DEPART_MIN: int = 5              # hours: they travel by day
const DEPART_MAX: int = 19
const DUREE_MAX: float = 14.0

# ---- The goods
const STOCK_MIN: float = 14.0          # a castle keeps what it is short of
const PART_STOCK: float = 0.5
const CHARGE_MAX: int = 40
const MARGE: float = 1.25              # x the price of the castles, paid by the market
const BOURSE: float = 0.4              # x the value of the goods: gold on the merchant

# ---- The people
const MEMBRES: int = 5                 # merchant, mule, guards
const MARCHAND: int = 0
const MULE: int = 1
const GARDES: int = 2                  # one more from the third age
const PAS_MARCHAND: int = 3            # px each tick; people walk at 4
const PAS_SUITE: int = 4
const ECART: float = 34.0              # px between them
const RAYON_DANGER: float = 260.0
const RAYON_POURSUITE: float = 420.0

# ---- Bandits
const CHANCE_EMBUSCADE: float = 0.4    # when no nation lies in wait
const EMBUSCADE_DEBUT: float = 8.0     # minutes: none before
const PEUPLE_BRIGANDS: int = 8         # in GameDB.peoples: drawn like those of the lairs
const BRIGANDS_MIN: int = 2
const BRIGANDS_MAX: int = MEMBRES
const DISTANCE_EMBUSCADE: float = 720.0   # px: they come from out of sight
const OR_BRIGAND: float = 40.0         # on each, and as much for each level

# ---- The escort
const RAYON_ESCORTE: float = 420.0
const PART_ESCORTE: float = 0.5        # of the way, to be paid
const PRIME: float = 160.0
const PRIME_PAR_AGE: float = 0.35
const PRIME_COMBAT: float = 1.6        # x, when bandits were beaten off

## Banners for the players concerned only ("fief" or "perso" of the announcement)
const TEXTES: Dictionary = {
	"embuscade": [["Embuscade !", "On attaque la caravane : %s"], ["Ambush!", "The caravan is under attack: %s"]],
	"pillage": [["Vos villageois tendent une embuscade", "Une caravane à piller : %s"], ["Your villagers lie in wait", "A caravan to plunder: %s"]],
	"escorte": [["Escorte réussie", "La caravane est arrivée : +%s or"], ["Escort completed", "The caravan has arrived: +%s gold"]],
	"caravane_perdue": [["Caravane pillée", "Sa cargaison est restée sur la route : %s"], ["Caravan plundered", "Its goods were left on the road: %s"]],
}


# ================================================================ who
static func convoi(S: GameSimulation, p: VendettaCharacter) -> Fief:
	if p == null or p.is_summon or p.fief_id < 0 or p.fief_id >= S.fiefs.size() or S.fiefs[p.fief_id].convoi.is_empty():
		return null
	return S.fiefs[p.fief_id]


## One of the people of a caravan (not a bandit)
static func est(S: GameSimulation, p: VendettaCharacter) -> bool:
	var f: Fief = convoi(S, p)
	return f != null and f.convoi["g"] == MARCHANDS


## The caravans on the way
static func en_route(S: GameSimulation) -> Array[Fief]:
	var l: Array[Fief] = []
	for f in S.fiefs:
		if not f.convoi.is_empty() and f.convoi["g"] == MARCHANDS:
			l.append(f)
	return l


## The merchant first
static func membre(S: GameSimulation, f: Fief, rang: int) -> VendettaCharacter:
	return S.get_character(f.repaire_chef + rang)


static func trajet(S: GameSimulation, f: Fief) -> String:
	return "%s → %s" % [Raids.nom(S, S.fiefs[f.convoi["de"]]), S.fiefs[f.convoi["vers"]].name]


## 0 .. 1
static func avancement(f: Fief) -> float:
	@warning_ignore("integer_division")
	return clampf(float(f.convoi["i"]) / maxf(1.0, f.convoi_route.size() / 2), 0.0, 1.0)


static func concerne(f: Fief, p: VendettaCharacter) -> bool:
	return p.fief_id == int(f.convoi["de"])


## The marked places of trade
static func marches(S: GameSimulation) -> Array[Fief]:
	var l: Array[Fief] = []
	for f in S.fiefs:
		if not f.convoi.is_empty() and f.convoi["g"] == MARCHE:
			l.append(f)
	return l


static func lieu(S: GameSimulation, marche: Fief) -> Vector2:
	return Vector2(S.castles[marche.id].x, S.castles[marche.id].y)


## Part of the way this player has walked with it
static func part_escorte(f: Fief, p: VendettaCharacter) -> float:
	return clampf(float(f.convoi["e"].get(str(p.id), 0)) / maxf(1.0, float(f.convoi["t"])), 0.0, 1.0)


static func prime(S: GameSimulation, f: Fief) -> int:
	var v: float = PRIME * (1.0 + PRIME_PAR_AGE * S.fiefs[f.convoi["de"]].age)
	return Primes._rond(v * (PRIME_COMBAT if int(f.convoi["b"]) >= 0 or int(f.convoi["vu"]) == 1 else 1.0))


## Under the name of its people, in the tooltips
static func description(S: GameSimulation, p: VendettaCharacter) -> String:
	var f: Fief = convoi(S, p)
	if f == null or f.convoi["g"] != MARCHANDS:
		return ""
	return "%s\n%d %s" % [trajet(S, f), int(f.convoi["n"]), str(VB.res(f.convoi["r"]).get("name", ""))]


# ================================================================ course
## Every 10 ticks, in the worlds with events
static func actualiser(S: GameSimulation) -> void:
	if marches(S).is_empty() and S.duree_partie % EvenementsMonde._ticks(S, 1.0) < 20:
		preparer(S)   # the game starts, or a save from before the markets
	for f in S.fiefs:
		if f.convoi.is_empty() or f.convoi["g"] == "":
			continue
		if f.convoi["g"] == MARCHANDS:
			_mener(S, f)
		elif f.convoi["g"] == BRIGANDS:
			_mener_brigands(S, f)
	_engages.clear()
	_rapporter(S)
	for f in en_route(S):
		for i: int in f.convoi["esc"] + f.convoi["pil"]:
			_engages[i] = true
	if S.duree_partie < int(S.evenement["convoi"]):
		return
	var parti: bool = S.heures >= DEPART_MIN and S.heures <= DEPART_MAX and en_route(S).size() < maxi(1, ceili(EvenementsMonde._villages(S).size() / float(VILLAGES_PAR_CARAVANE))) and _tirer_depart(S)
	S.evenement["convoi"] = S.duree_partie + EvenementsMonde._ticks(S, PAUSE_MIN + VB.rnd() * (PAUSE_MAX - PAUSE_MIN) if parti else NOUVEL_ESSAI)


static func _au_hasard(l: Array) -> Variant:
	return null if l.is_empty() else l[mini(int(VB.rnd() * l.size()), l.size() - 1)]


static func _tirer_depart(S: GameSimulation) -> bool:
	var villages: Array[Fief] = EvenementsMonde._villages(S)
	var libres: Array = villages.filter(func(f: Fief) -> bool:
		return not en_route(S).any(func(c: Fief) -> bool: return int(c.convoi["de"]) == f.id))
	var des_joueurs: Array = libres.filter(func(f: Fief) -> bool:
		return S.characters.any(func(p: VendettaCharacter) -> bool: return p.joueur > 0 and p.fief_id == f.id))
	var de: Fief = _au_hasard(des_joueurs if not des_joueurs.is_empty() and VB.rnd() < PART_JOUEUR else libres)
	if de == null:
		return false
	return partir(S, de)


## What a village has most of -> [resource, how many], []: nothing to spare
static func cargaison(de: Fief) -> Array:
	var choix: int = -1
	var mieux: float = 0.0
	for r in range(GameDB.resources.size()):
		if Alliages.hors_echange(r) or de.get_ressource(r) < STOCK_MIN:
			continue
		var note: float = de.get_ressource(r) * sqrt(float(VB.res(r).get("sell_price", 0.0)))
		if note > mieux:
			mieux = note
			choix = r
	return [] if choix < 0 else [choix, mini(CHARGE_MAX, int(de.get_ressource(choix) * PART_STOCK))]


## False when there is nothing to sell, or no market by land
static func partir(S: GameSimulation, de: Fief) -> bool:
	var biens: Array = cargaison(de)
	if biens.is_empty():
		return false
	var ici: Vector2 = Repaires._centre(S.castles[de.id])
	var l: Array[Fief] = marches(S)
	l.sort_custom(func(a: Fief, b: Fief) -> bool: return ici.distance_squared_to(lieu(S, a)) < ici.distance_squared_to(lieu(S, b)))
	var route: Array[int] = []
	var vers: Fief = null
	for m in l:
		route = chemin(S.world, ici, lieu(S, m))
		if not route.is_empty():
			vers = m
			break
	if vers == null:
		return false
	var f: Fief = _fief_libre(S, MARCHANDS)
	var valeur: float = biens[1] * float(VB.res(biens[0])["sell_price"])
	de.add_resource(biens[0], -biens[1])
	f.team_id = de.team_id
	f.age = de.age
	f.set_type_peuple(de.people_idx)
	f.convoi = lire({"g": MARCHANDS, "de": de.id, "vers": vers.id, "r": biens[0], "n": biens[1], "or": Primes._rond(valeur * BOURSE),
		"fin": S.duree_partie + EvenementsMonde._ticks(S, DUREE_MAX)})
	f.convoi_route = route
	f.convoi["esc"] = _volontaires(S, de, PART_ESCORTEURS, 1, ESCORTEURS_MAX)
	_lever(S, f, de)
	@warning_ignore("integer_division")
	var points: int = route.size() / 2
	if EvenementsMonde.minutes(S) >= EMBUSCADE_DEBUT:
		if VB.rnd() < CHANCE_PILLAGE:
			_poster_pillards(S, f)
		if int(f.convoi["pf"]) < 0 and VB.rnd() < CHANCE_EMBUSCADE:
			f.convoi["emb"] = int(points * (0.35 + 0.3 * VB.rnd()))
	S.emit_log(("A caravan sets off: %s (%d %s)" if GameDB.lang_idx == 1 else "Une caravane se met en route : %s (%d %s)") %
		[trajet(S, f), biens[1], str(VB.res(biens[0]).get("name", ""))])
	return true


# ================================================================ the markets
## Neutral places between the kingdoms, at the first moment of the game
static func preparer(S: GameSimulation) -> void:
	var villages: Array[Fief] = EvenementsMonde._villages(S)
	if S.evenement.is_empty() or villages.size() < 2:
		return
	for _k in range(clampi(roundi(villages.size() / VILLAGES_PAR_MARCHE), 1, MARCHES_MAX) - marches(S).size()):
		var v: Vector2 = _place_marche(S, villages)
		if v.x < 0.0:
			break
		_installer(S, v)


## As far from the two or three nearest castles, near a road; x < 0: none
static func _place_marche(S: GameSimulation, villages: Array[Fief]) -> Vector2:
	var W: WorldMap = S.world
	var loin: float = minf(LOIN_CHATEAU, W.diagonal * 0.16)
	var deja: Array[Fief] = marches(S)
	var essais: Array = []   # [note, place, nearest castles]
	for _e in range(CANDIDATS):
		var v := Vector2(160.0 + VB.rnd() * (W.width * W.tile_w - 320.0), 160.0 + VB.rnd() * (W.height * W.tile_h - 320.0))
		if not EvenementsMonde._libre(S, v, RAYON_MARCHE) or Iles.sur(W, v, 64.0) or Repaires.distance_repaire(S, v.x, v.y) < loin * 0.7:
			continue
		if deja.any(func(m: Fief) -> bool: return lieu(S, m).distance_to(v) < W.diagonal * 0.25):
			continue
		var d: Array = villages.map(func(f: Fief) -> Array: return [v.distance_to(Repaires._centre(S.castles[f.id])), f.id])
		d.sort()
		if d[0][0] < loin or S.houses.any(func(h: VendettaBuilding) -> bool: return h.is_visible() and Repaires._centre(h).distance_to(v) < 200.0) \
				or S.resources.any(func(n: ResourceNode) -> bool: return Vector2(n.x + 16.0, n.y + 16.0).distance_to(v) < RAYON_MARCHE + 24.0):
			continue
		d = d.slice(0, 3)
		essais.append([d[-1][0] * 2.0 - d[0][0] + (0.0 if _route_pres(W, v) else W.diagonal * 0.1), v, d])
	essais.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in essais.slice(0, 6):
		if e[2].all(func(x: Array) -> bool: return not chemin(W, Repaires._centre(S.castles[x[1]]), e[1]).is_empty()):
			return e[1]
	return Vector2(-1, -1)


static func _route_pres(W: WorldMap, v: Vector2) -> bool:
	return Repaires._sur_route(W, maxi(0, int(v.x) - 200), maxi(0, int(v.y) - 200), 400, 400)


static func _installer(S: GameSimulation, v: Vector2) -> void:
	var f: Fief = _fief_libre(S, MARCHE)
	f.convoi = lire({"g": MARCHE})
	f.team_id = Repaires.EQUIPE_BASE + f.id
	S.castles[f.id].x = int(v.x)
	S.castles[f.id].y = int(v.y)
	f.name = _nom_marche(S, v)
	for k in range(2):   # two traders, whom nobody troubles
		var p: VendettaCharacter = membre(S, f, k)
		p.init(p.id)
		p.team_id = f.team_id
		p.is_ai = true
		p.choose_ai = false
		p.changer_race_personnage(0)
		p.randomize_appearance()
		p.changer_race_personnage_equipement()
		p.unattackable = true
		Auberge._en_forme(p)
		p.x = int(v.x) - p.width / 2 + (-34 if k == 0 else 38)
		p.y = int(v.y) + 14 - p.height / 2 + k * 18
		p.dir_x = int(p.x)
		p.dir_y = int(p.y)
		p.name = "Market trader" if GameDB.lang_idx == 1 else "Marchand du marché"
		p.set_visible(true)


## By the part of the map it stands in
static func _nom_marche(S: GameSimulation, v: Vector2) -> String:
	var en: bool = GameDB.lang_idx == 1
	var c := Vector2(S.world.width * S.world.tile_w, S.world.height * S.world.tile_h) * 0.5
	var d: Vector2 = (v - c) / c
	var noms: Array = ["Central market", "North market", "South market", "West market", "East market"] if en \
		else ["Marché central", "Marché du Nord", "Marché du Sud", "Marché de l'Ouest", "Marché de l'Est"]
	var k: int = 0
	if d.length() > 0.22:
		k = (1 if d.y < 0.0 else 2) if absf(d.y) > absf(d.x) else (3 if d.x < 0.0 else 4)
	var n: int = marches(S).filter(func(f: Fief) -> bool: return f.name.begins_with(noms[k])).size()
	return noms[k] if n == 0 else "%s %d" % [noms[k], n + 1]


# ================================================================ the villagers
static var _engages: Dictionary = {}   # character -> true: walks with a caravan or waits for one

## In place of their trade: _mener leads them
static func ia_membre(S: GameSimulation, p: VendettaCharacter) -> bool:
	if S.evenement.is_empty() or p.is_summon or not _engages.has(p.id):
		return false
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	p.recuperer_auto_moral()
	return true


## The strongest of those who can leave their work
static func _volontaires(S: GameSimulation, f: Fief, part: float, mini_gens: int, maxi_gens: int) -> Array:
	var l: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
		return p.fief_id == f.id and Raids._peut_partir(p) and p.get_vie() > p.get_max_vie() * 0.7 and not f.raid_membres.has(p.id) and not _engages.has(p.id))
	if l.size() < 4:
		return []
	var forces: Dictionary = {}
	for p: VendettaCharacter in l:
		forces[p.id] = Raids.force([p])
	l.sort_custom(func(a: VendettaCharacter, b: VendettaCharacter) -> bool: return forces[a.id] > forces[b.id] or (forces[a.id] == forces[b.id] and a.id < b.id))
	return l.slice(0, clampi(roundi(l.size() * part), mini_gens, maxi_gens)).map(func(p: VendettaCharacter) -> int: return p.id)


## The nation, not led by a player, that can best reach the road before the caravan
static func _poster_pillards(S: GameSimulation, f: Fief) -> void:
	var choix: Fief = null
	var point: int = 0
	var marge: float = 0.0
	@warning_ignore("integer_division")
	var points: int = f.convoi_route.size() / 2
	for x in EvenementsMonde._villages(S):
		if x.team_id == f.team_id or x.raid_cible >= 0 or (x.emperor_id >= 0 and S.characters[x.emperor_id].joueur > 0):
			continue
		var centre: Vector2 = Repaires._centre(S.castles[x.id])
		var avant := Vector2(f.convoi_route[0], f.convoi_route[1])
		var chemin_fait: float = 0.0
		for i in range(1, points):
			var v := Vector2(f.convoi_route[i * 2], f.convoi_route[i * 2 + 1])
			chemin_fait += avant.distance_to(v)
			avant = v
			if i < points * PILLAGE_DE or i > points * PILLAGE_A:
				continue
			var m: float = chemin_fait * 4.0 / PAS_MARCHAND - v.distance_to(centre) * DETOURS
			if m > marge and v.distance_to(centre) < S.world.diagonal * PORTEE_NATION:
				marge = m
				choix = x
				point = i
	if choix == null:
		return
	# as many as it takes against those who guard it, or nobody
	var gardes: float = Raids.force(S.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == f.id and p.alive) + f.convoi["esc"].map(func(i: int) -> VendettaCharacter: return S.characters[i]))
	var voulue: float = gardes * (AUDACE_MIN + (AUDACE_MAX - AUDACE_MIN) * VB.rnd())
	var gens: Array = _volontaires(S, choix, PART_PILLARDS, PILLARDS_MIN, PILLARDS_MAX)
	var force: Callable = func(n: int) -> float: return Raids.force(gens.slice(0, n).map(func(i: int) -> VendettaCharacter: return S.characters[i]))
	if gens.size() < PILLARDS_MIN or force.call(gens.size()) < gardes * AUDACE_MIN:
		return
	var nombre: int = PILLARDS_MIN
	while nombre < gens.size() and force.call(nombre) < voulue:
		nombre += 1
	gens = gens.slice(0, nombre)
	f.convoi["pf"] = choix.id
	f.convoi["pil"] = gens
	f.convoi["pn"] = gens.size()
	f.convoi["pi"] = point
	S.evenement_annonce.emit({"cle": "pillage", "nom": trajet(S, f), "fief": choix.id})


## They wait by the road, fall on the caravan, and carry the goods home
static func _mener_pillards(S: GameSimulation, f: Fief, ici: Vector2) -> void:
	var c: Dictionary = f.convoi
	c["pil"] = c["pil"].filter(func(i: int) -> bool: return S.characters[i].alive and S.characters[i].is_ai)
	if c["pil"].is_empty():
		return
	var perdue: bool = int(c["n"]) == 0
	if not perdue and (c["pil"].size() <= int(c["pn"]) * (1.0 - PERTES_PILLARDS) or int(c["i"]) > int(c["pi"]) + 6 and int(c["vu"]) == 0):
		_renvoyer_chez_eux(S, c, "pil")   # beaten, or it went by
		return
	var place := Vector2(f.convoi_route[int(c["pi"]) * 2], f.convoi_route[int(c["pi"]) * 2 + 1])
	var butin: int = _butin(S, c) if perdue else -1
	# nobody can carry it all: two at a time, while the others hold the guards off
	var porteurs: Array = c["pil"].filter(func(i: int) -> bool: return S.characters[i].get_ressource(c["r"]) < CHARGE_PLEINE).slice(0, PORTEURS) if perdue else []
	for i: int in c["pil"]:
		var p: VendettaCharacter = S.characters[i]
		if p.action == 300:
			var t: VendettaCharacter = S.get_character(p.target_char_id)
			if t != null and t.is_attackable() and _pied(p).distance_to(_pied(t)) < RAYON_POURSUITE:
				continue
		var cible: VendettaCharacter = null
		var distance: float = VUE_PILLARDS
		for q in S.characters:
			if q.is_attackable() and (q.fief_id == f.id or c["esc"].has(q.id)):
				var d: float = _pied(p).distance_to(_pied(q))
				if d < distance:
					distance = d
					cible = q
		if cible != null and not porteurs.has(i):
			if int(c["vu"]) == 0:
				c["vu"] = 1
				S.evenement_annonce.emit({"cle": "embuscade", "nom": trajet(S, f), "fief": c["de"]})
			p.attaquer_perso(cible.id)
		elif perdue:
			if butin >= 0 and porteurs.has(i) and p.action != 204:
				S.ai.ia_aller_tresor(i, butin)
		else:
			var but: Vector2 = ici if int(c["vu"]) == 1 else place + Vector2.from_angle(i * 2.4) * (46.0 + i % 3 * 18.0)
			if _pied(p).distance_to(but) > 26.0:
				_suivre(p, but)


## The goods on the ground, -1: taken
static func _butin(S: GameSimulation, c: Dictionary) -> int:
	for k in range(S.treasures.size()):
		if Vector2(S.treasures[k].x, S.treasures[k].y).distance_to(Vector2(c["x"], c["y"])) < 60.0:
			return k
	return -1


## Those who plundered carry the goods to their castle: evenement["butins"]
## holds [character, resource, until when]
static func _rapporter(S: GameSimulation) -> void:
	var reste: Array = []
	for b: Array in S.evenement.get("butins", []):
		var p: VendettaCharacter = S.characters[int(b[0])]
		var c: VendettaBuilding = S.castles[p.fief_id]
		if not p.alive or not p.is_ai or not c.is_visible() or S.duree_partie >= int(b[2]) or p.get_ressource(int(b[1])) < 1.0:
			continue
		if _pied(p).distance_to(Repaires._centre(c)) < maxf(c.width, c.height) * 0.5 + 60.0:
			S.fiefs[p.fief_id].add_resource(int(b[1]), p.get_ressource(int(b[1])))
			p.set_ressource(int(b[1]), 0.0)
			continue
		if not p.is_in_combat():
			_engages[p.id] = true
			if p.action == 0:
				S.ai.ia_rentrer_chateau(p.id, false)
		reste.append(b)
	if S.evenement.has("butins"):
		S.evenement["butins"] = reste


## Back to their own life
static func _renvoyer_chez_eux(S: GameSimulation, c: Dictionary, qui: String) -> void:
	var l: Array = c[qui]
	c[qui] = []
	for i: int in l:
		_engages.erase(i)
		if qui == "pil" and int(c["n"]) == 0 and S.characters[i].alive and S.characters[i].get_ressource(c["r"]) >= 1.0:
			var butins: Array = S.evenement.get("butins", [])
			butins.append([i, int(c["r"]), S.duree_partie + EvenementsMonde._ticks(S, DUREE_RETOUR)])
			S.evenement["butins"] = butins
		if S.characters[i].alive and S.characters[i].is_ai:
			S.ai.ia_rentrer_chateau(i, false)


## Along the roads from one castle to another: x, y, x, y... Empty: only over water or mountains
static func chemin(W: WorldMap, a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
	var route: int = _terrain_route(W)
	var g: AStarGrid2D = _grille_de(W, route)
	var pas := Vector2(W.tile_w * 2.0, W.tile_h * 2.0)
	var dernier: Vector2i = g.region.size - Vector2i.ONE
	var pa: Vector2i = Vector2i(a / pas).clamp(Vector2i.ZERO, dernier)
	var pb: Vector2i = Vector2i(b / pas).clamp(Vector2i.ZERO, dernier)
	var fermes: Array = [pa, pb].filter(func(q: Vector2i) -> bool: return g.is_point_solid(q))
	for q: Vector2i in fermes:
		g.set_point_solid(q, false)
	var points: Array[Vector2i] = g.get_id_path(pa, pb)
	for q: Vector2i in fermes:
		g.set_point_solid(q, true)
	for k in range(2, points.size() - 1, 2):
		var case_: Vector2i = points[k] * 2   # of its four cells: one of the road, else a dry one
		for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i.ZERO]:
			var i: int = (points[k].y * 2 + q.y) * W.width + points[k].x * 2 + q.x
			if (route > 0 and W.terrain_type[i] == route) or (case_ == points[k] * 2 and not bool(W._terr(i).get("unbuildable", false))):
				case_ = points[k] * 2 + q
				if W.terrain_type[i] == route:
					break
		out.append(int((case_.x + 0.5) * W.tile_w))
		out.append(int((case_.y + 0.5) * W.tile_h))
	return out


static func _terrain_route(W: WorldMap) -> int:
	return int(GameDB.world_presets[W.world_preset_idx].get("road_terrain", 0)) if W.world_preset_idx < GameDB.world_presets.size() else 0


static var _grille: AStarGrid2D = null
static var _grille_monde: WeakRef = null

## Kept from one caravan to the next: long to fill, and the ground does not change
static func _grille_de(W: WorldMap, route: int) -> AStarGrid2D:
	if _grille != null and _grille_monde.get_ref() == W and _grille.region.size == Vector2i(W.width, W.height) / 2:
		return _grille
	var g := AStarGrid2D.new()   # a point for 2 x 2 cells
	@warning_ignore("integer_division")
	g.region = Rect2i(0, 0, W.width / 2, W.height / 2)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for y in range(g.region.size.y):
		for x in range(g.region.size.x):
			var sur_route: bool = false
			var ferme: bool = false
			for i: int in [y * 2 * W.width + x * 2, y * 2 * W.width + x * 2 + 1, (y * 2 + 1) * W.width + x * 2, (y * 2 + 1) * W.width + x * 2 + 1]:
				var t: int = W.terrain_type[i]
				if route > 0 and t == route:
					sur_route = true
				elif bool(W._terr(i).get("unbuildable", false)):
					ferme = true
			if ferme and not sur_route:
				g.set_point_solid(Vector2i(x, y))
			else:
				g.set_point_weight_scale(Vector2i(x, y), 1.0 if sur_route else 4.0)
	_grille = g
	_grille_monde = weakref(W)
	return g


static func _fief_libre(S: GameSimulation, genre: String) -> Fief:
	for f in S.fiefs:   # as many people in both kinds
		if not f.convoi.is_empty() and f.convoi["g"] == "":
			f.convoi["g"] = genre
			return f
	var f: Fief = S.fiefs[S.capacities.fief_ajouter_nouveau()]
	f.repaire = true          # no kingdom: victory, nations...
	f.repaire_vaincu = true   # and no lair either
	f.convoi = lire({"g": genre})
	S.castles[f.id].width = 0
	S.castles[f.id].height = 0
	for k in range(MEMBRES):
		var p: VendettaCharacter = S.characters[S.capacities.perso_ajouter_nouveau()]
		p.fief_id = f.id
		p.hp = 0.0
		p.set_visible(false)
		if k == 0:
			f.repaire_chef = p.id
	return f


## The caravan in front of its castle
static func _lever(S: GameSimulation, f: Fief, de: Fief) -> void:
	var en: bool = GameDB.lang_idx == 1
	var nombre: int = 2 + GARDES + (1 if de.age >= 2 else 0)
	var c: VendettaBuilding = S.castles[de.id]
	var porte := Vector2(c.x + c.width / 2.0, c.y + c.height + 30.0)
	if not Faune._libre(S, porte):
		porte = Faune._pres_de(S, porte, 120.0)
	var gens: Array = S.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == de.id and p.joueur == 0 and not p.is_summon)
	f.citizen_count = nombre
	f.dead_count = 0
	f.repaire_niveau = clampi(1 + int(EvenementsMonde.minutes(S) / 15.0), 1, 6)
	for k in range(MEMBRES):
		var p: VendettaCharacter = membre(S, f, k)
		p.init(p.id)
		p.team_id = f.team_id
		if k >= nombre:
			p.hp = 0.0
			p.set_visible(false)
			continue
		p.is_ai = true
		p.choose_ai = false
		p.ai_file = ""
		var modele: VendettaCharacter = _au_hasard(gens)
		p.changer_race_personnage(int(Faune.races["mule"]) if k == MULE else (modele.race_idx if modele != null else 0))
		p.randomize_appearance()
		p.changer_race_personnage_equipement()
		p.resurrection_lives = 0
		p.berserk = 0
		if k >= 2:
			for o: int in Auberge.TENUES[clampi(de.age, 0, Auberge.TENUES.size() - 1)]:
				p.objet_equiper(o, false)
		p.base_step = PAS_MARCHAND if k == MARCHAND else PAS_SUITE
		p.actualiser_bonus()
		p.x = int(porte.x) - p.width / 2 + (k % 3 - 1) * 14
		p.y = int(porte.y) - p.height + k * 4
		p.dir_x = int(p.x)
		p.dir_y = int(p.y)
		p.set_visible(true)
	Repaires._renforcer(S, f)
	f.name = "Caravan" if en else "Caravane"
	for k in range(nombre):
		var p: VendettaCharacter = membre(S, f, k)
		Auberge._en_forme(p)
		p.name = ("Mule" if k == MULE else (("Merchant (%s)" if en else "Marchand (%s)") if k == MARCHAND else ("Caravan guard (%s)" if en else "Garde de caravane (%s)")) % Raids.nom(S, de))


# ================================================================ on the way
static func _pied(p: VendettaCharacter) -> Vector2:
	return Faune._pied(p)


static func _mener(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.convoi
	var chef: VendettaCharacter = membre(S, f, MARCHAND)
	var mule: VendettaCharacter = membre(S, f, MULE)
	var ici: Vector2 = _pied(chef)
	if S.duree_partie >= int(c["fin"]):
		_dissoudre(S, f)   # lost its way, or plundered a while ago
		return
	var perdue: bool = int(c["n"]) == 0
	if not perdue and S.duree_partie % maxi(1, S.speed_hz) < 10:   # each second or so
		c["t"] = int(c["t"]) + 1
		for p in S.characters:
			if p.joueur > 0 and p.alive and concerne(f, p) and _pied(p).distance_to(ici) < RAYON_ESCORTE:
				c["e"][str(p.id)] = int(c["e"].get(str(p.id), 0)) + 1
	c["esc"] = c["esc"].filter(func(i: int) -> bool: return S.characters[i].alive and S.characters[i].is_ai)
	_mener_pillards(S, f, ici)
	var ennemis: Array[VendettaCharacter] = _ennemis(S, f, ici)
	for k in range(GARDES, MEMBRES):
		var g: VendettaCharacter = membre(S, f, k)
		if g.alive:
			_garder(g, ennemis, mule if k % 2 == 1 else chef, ici, ECART)
	for i: int in c["esc"]:
		_garder(S.characters[i], ennemis, mule, ici, ECART * (1.2 + 0.5 * (i % 3)))
	if perdue and (_butin(S, c) < 0 or (ennemis.is_empty() and c["pil"].is_empty())):
		_dissoudre(S, f)
		return
	if perdue or not ennemis.is_empty():
		for p: VendettaCharacter in [chef, mule]:
			if p.alive and p.action != 0:
				p.arreter()
		return
	if _pied(mule).distance_to(ici) > ECART:
		_suivre(mule, ici)
	var attendus: bool = int(c["t"]) < DEPART_ATTENTE and c["esc"].any(func(i: int) -> bool: return _pied(S.characters[i]).distance_to(ici) > 120.0)
	if attendus or _pied(mule).distance_to(ici) > ECART * 4.0:
		if chef.action != 0:
			chef.arreter()
		return
	@warning_ignore("integer_division")
	var points: int = f.convoi_route.size() / 2
	var i: int = c["i"]
	var marche: Vector2 = lieu(S, S.fiefs[c["vers"]])
	if ici.distance_to(marche) < ARRIVEE:
		_arriver(S, f)
		return
	while i < points and ici.distance_to(Vector2(f.convoi_route[i * 2], f.convoi_route[i * 2 + 1])) < 50.0:
		i += 1
	c["i"] = i
	var but: Vector2 = Vector2(f.convoi_route[i * 2], f.convoi_route[i * 2 + 1]) if i < points else marche + Vector2(0.0, 40.0)
	if int(c["emb"]) >= 0 and i >= int(c["emb"]):
		c["emb"] = -1
		_tendre_embuscade(S, f, ici)
	_suivre(chef, but)


## Only when it changes something: each order searches a new path
static func _suivre(p: VendettaCharacter, v: Vector2) -> void:
	if p.action != 1 or absf(p.dir_x + p.width * 0.5 - v.x) > 6.0 or absf(p.dir_y + p.height - v.y) > 6.0:
		Faune._aller(p, v)


## Who threatens the caravan: its bandits, and anybody who strikes one of its people
static func _ennemis(S: GameSimulation, f: Fief, ici: Vector2) -> Array[VendettaCharacter]:
	var l: Array[VendettaCharacter] = []
	for q in S.characters:
		if q.team_id == f.team_id or not q.is_attackable() or q.is_projectile or _pied(q).distance_to(ici) > RAYON_DANGER:
			continue
		var cible: VendettaCharacter = S.get_character(q.target_char_id) if q.action == 300 else null
		if q.fief_id == int(f.convoi["b"]) or f.convoi["pil"].has(q.id) or (cible != null and cible.fief_id == f.id):
			l.append(q)
	return l


static func _garder(g: VendettaCharacter, ennemis: Array[VendettaCharacter], suivi: VendettaCharacter, ici: Vector2, ecart: float) -> void:
	var cible: VendettaCharacter = null
	for q in ennemis:
		if cible == null or _pied(g).distance_to(_pied(q)) < _pied(g).distance_to(_pied(cible)):
			cible = q
	if cible != null:
		if g.action != 300 or not ennemis.any(func(q: VendettaCharacter) -> bool: return q.id == g.target_char_id):
			g.attaquer_perso(cible.id)
	elif _pied(g).distance_to(_pied(suivi)) > ecart or g.action == 300:
		_suivre(g, _pied(suivi) if suivi.alive else ici)


static func _arriver(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.convoi
	var de: Fief = S.fiefs[c["de"]]
	de.gold += c["n"] * float(VB.res(c["r"])["sell_price"]) * MARGE
	for p in S.characters:
		if p.joueur > 0 and p.alive and concerne(f, p) and part_escorte(f, p) >= PART_ESCORTE:
			var or_: int = prime(S, f)
			p.set_argent(p.get_argent() + or_)
			S.evenement_annonce.emit({"cle": "escorte", "nom": str(or_), "perso": p.id})
	S.emit_log(("The caravan has arrived: %s" if GameDB.lang_idx == 1 else "La caravane est arrivée : %s") % trajet(S, f))
	_dissoudre(S, f)


static func _dissoudre(S: GameSimulation, f: Fief) -> void:
	if f.convoi["g"] == MARCHANDS:
		_renvoyer_chez_eux(S, f.convoi, "esc")
		_renvoyer_chez_eux(S, f.convoi, "pil")
	EvenementsMonde._renvoyer(S, f)
	f.convoi["g"] = ""
	f.convoi_route.clear()


## Before the usual spoils of `def`. The merchant or the mule is dead: the goods
## and the purse lie on the ground, for whoever takes them
static func tuer(S: GameSimulation, def: VendettaCharacter) -> void:
	if not est(S, def):
		return
	var f: Fief = S.fiefs[def.fief_id]
	if def.id - f.repaire_chef >= GARDES or int(f.convoi["n"]) == 0:
		return
	var it: int = S.tresor_creer(int(def.x + def.width / 2.0) - S.AFF_TRESOR_W / 2, int(def.y + def.height) - S.AFF_TRESOR_H)
	S.treasures[it].set_ressource(f.convoi["r"], float(f.convoi["n"]))
	S.treasures[it].set_argent(float(f.convoi["or"]))
	S.tresors_verifier(it)
	S.evenement_annonce.emit({"cle": "caravane_perdue", "nom": trajet(S, f), "fief": f.convoi["de"]})
	S.emit_log(("The caravan was plundered: %s" if GameDB.lang_idx == 1 else "La caravane a été pillée : %s") % trajet(S, f))
	f.convoi["n"] = 0   # lost: the guards fight on, then all of them go
	f.convoi["or"] = 0
	f.convoi["x"] = S.treasures[it].x if it < S.treasures.size() else int(def.x)
	f.convoi["y"] = S.treasures[it].y if it < S.treasures.size() else int(def.y)
	f.convoi["fin"] = S.duree_partie + EvenementsMonde._ticks(S, DUREE_BUTIN)


# ================================================================ bandits
static func _tendre_embuscade(S: GameSimulation, f: Fief, ici: Vector2) -> void:
	var lieu := Vector2(-1, -1)
	for e in range(60):
		var v: Vector2 = ici + Vector2.from_angle(VB.rnd() * TAU) * DISTANCE_EMBUSCADE * (0.8 + 0.3 * VB.rnd())
		if EvenementsMonde._libre(S, v, 48) and not Iles.sur(S.world, v, 32.0) and (e > 40 or not Faune._vu(S, v)):
			lieu = v
			break
	if lieu.x < 0.0:
		return
	var niveau: int = clampi(Repaires.niveau_vise(EvenementsMonde.minutes(S), 0.0) - 1 + S.fiefs[f.convoi["de"]].age, 1, Repaires.NIVEAU_MAX)   # the guards' equipment follows the age
	var b: Fief = _fief_libre(S, BRIGANDS)
	b.team_id = Repaires.EQUIPE_BASE + b.id
	EvenementsMonde._lever(S, b, PEUPLE_BRIGANDS, clampi(BRIGANDS_MIN + int(niveau * 0.6), BRIGANDS_MIN, BRIGANDS_MAX), Vector2i(lieu))
	b.repaire_niveau = niveau
	var chef: int = b.repaire_chef
	b.repaire_chef = -1   # bandits, without the strength of a lair's boss
	Repaires._renforcer(S, b)
	b.repaire_chef = chef
	b.name = "Bandits" if GameDB.lang_idx == 1 else "Brigands"
	for p in Repaires._membres(S, b):
		p.team_id = b.team_id
		p.set_argent(OR_BRIGAND * (1 + niveau) if p.alive else 0.0)
	b.convoi = lire({"g": BRIGANDS, "de": f.convoi["de"], "vers": f.convoi["vers"], "b": f.id, "fin": S.duree_partie + EvenementsMonde._ticks(S, 3.0)})
	f.convoi["b"] = b.id
	S.evenement_annonce.emit({"cle": "embuscade", "nom": trajet(S, f), "fief": f.convoi["de"]})


## They fall on the caravan, then on whoever is near, and leave when it is over
static func _mener_brigands(S: GameSimulation, b: Fief) -> void:
	var c: Dictionary = b.convoi
	var membres: Array = Repaires._membres(S, b).filter(func(p: VendettaCharacter) -> bool: return p.alive)
	var proie: Fief = S.fiefs[c["b"]]
	var fini: bool = proie.convoi["g"] != MARCHANDS or int(proie.convoi["b"]) != b.id
	if fini:
		c["fin"] = mini(int(c["fin"]), S.duree_partie + EvenementsMonde._ticks(S, 0.4))
	if membres.is_empty() or S.duree_partie >= int(c["fin"]):
		_dissoudre(S, b)
		return
	for p: VendettaCharacter in membres:
		var t: VendettaCharacter = S.get_character(p.target_char_id) if p.action == 300 else null
		if t != null and t.is_attackable() and _pied(p).distance_to(_pied(t)) < RAYON_POURSUITE:
			continue
		var cible: VendettaCharacter = null
		var distance: float = INF if not fini else RAYON_DANGER
		for q in S.characters:
			if q.team_id == b.team_id or not q.is_attackable() or q.is_projectile:
				continue
			var d: float = _pied(p).distance_to(_pied(q))
			var a_elle: bool = not fini and (q.fief_id == proie.id or proie.convoi["esc"].has(q.id))
			if d < distance and (a_elle or (d < RAYON_DANGER * 0.6 and not Repaires._monstre(S, q))):
				distance = d
				cible = q
		if cible != null:
			p.attaquer_perso(cible.id)


## From a save: JSON made every number a float
static func lire(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var out: Dictionary = {"g": str(d.get("g", "")), "e": {}}
	for k: String in ["de", "vers", "r", "n", "or", "i", "t", "emb", "b", "fin", "pf", "pn", "pi", "vu", "x", "y"]:
		out[k] = int(d.get(k, -1 if k in ["emb", "b", "pf"] else 0))
	for k: String in ["esc", "pil"]:
		out[k] = d.get(k, []).map(func(v: Variant) -> int: return int(v))
	for k in d.get("e", {}):
		out["e"][str(k)] = int(d["e"][k])
	return out
