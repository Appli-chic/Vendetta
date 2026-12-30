class_name MarcheNeutre
extends RefCounted
## What a neutral market (Caravanes) is for, besides the caravans. A player who
## stands there sells dear what this market looks for, buys cheap what it has
## too much of (each market wants other things: goods may be carried from one to
## the next), and finds an epic object or two for a lot of gold. Everybody gets
## their breath back there.
## The nation whose caravan came last is in favour: better prices for its people.
## Everything is in Fief.convoi of the market:
##   dem, off   resources wanted, resources on sale
##   obj        epic objects, -1: sold
##   chg        duree_partie of the next change
##   fav        fief in favour, -1: none

const RAYON: float = 130.0             # px around the stalls
const NOMBRE: int = 3                  # resources wanted, and on sale
const OBJETS: int = 2
const RENOUVEAU: float = 8.0           # minutes
const DEMANDE: float = 2.0             # x what the castles pay
const OFFRE: float = 1.25              # x the same price; the castles ask 2
const FAVEUR: float = 0.15
const PRIX_OBJET: float = 2.0          # x the value of an epic object
const REPOS: float = 0.012             # of the maximum, every 10 ticks


## The market where `p` stands, null: none, or they are inside a building
static func ici(S: GameSimulation, p: VendettaCharacter) -> Fief:
	if p == null or not p.alive or p.in_own_house or p.in_other_house or p.in_own_castle or p.in_other_castle:
		return null
	for m in Caravanes.marches(S):
		if Caravanes._pied(p).distance_to(Caravanes.lieu(S, m)) < RAYON:
			return m
	return null


static func en_faveur(m: Fief, p: VendettaCharacter) -> bool:
	return int(m.convoi["fav"]) == p.fief_id


## Of one unit sold to the market, 0: it does not want any
static func prix_vente(m: Fief, r: int, p: VendettaCharacter) -> float:
	return float(VB.res(r).get("sell_price", 0.0)) * DEMANDE * (1.0 + FAVEUR if en_faveur(m, p) else 1.0) if m.convoi["dem"].has(r) else 0.0


static func prix_achat(m: Fief, r: int, p: VendettaCharacter) -> float:
	return float(VB.res(r).get("sell_price", 0.0)) * OFFRE * (1.0 - FAVEUR if en_faveur(m, p) else 1.0)


static func prix_objet(m: Fief, objet: int, p: VendettaCharacter) -> int:
	return VB.clng(float(VB.of(objet, "sell_price", 0)) * PRIX_OBJET * (1.0 - FAVEUR if en_faveur(m, p) else 1.0))


## How many can be bought now, `n` at most
static func achetable(m: Fief, r: int, n: float, p: VendettaCharacter) -> float:
	var pu: float = prix_achat(m, r, p)
	return maxf(0.0, floorf(minf(minf(n, p.get_max_ressources(r) - p.get_ressource(r)), p.get_argent() / pu if pu > 0.0 else 0.0)))


static func vendre(S: GameSimulation, p: VendettaCharacter, r: int) -> void:
	var m: Fief = ici(S, p)
	if m == null or prix_vente(m, r, p) <= 0.0:
		return
	var n: float = floorf(p.get_ressource(r))
	if n < 1.0:
		return
	var total: int = VB.clng(n * prix_vente(m, r, p))
	p.set_ressource(r, p.get_ressource(r) - n)
	_payer(S, p, total)


static func acheter(S: GameSimulation, p: VendettaCharacter, r: int, n: float) -> void:
	var m: Fief = ici(S, p)
	if m == null or not m.convoi["off"].has(r):
		return
	n = achetable(m, r, n, p)
	if n < 1.0:
		return
	p.set_ressource(r, p.get_ressource(r) + n)
	_payer(S, p, -mini(VB.clng(n * prix_achat(m, r, p)), int(p.get_argent())))


## Why the object cannot be bought, "": it can
static func refus_objet(m: Fief, place: int, p: VendettaCharacter) -> String:
	var en: bool = GameDB.lang_idx == 1
	if place < 0 or place >= m.convoi["obj"].size() or int(m.convoi["obj"][place]) < 0:
		return "Sold" if en else "Vendu"
	if p.inventaire_plein():
		return "The bag is full" if en else "Le sac est plein"
	if p.get_argent() < prix_objet(m, m.convoi["obj"][place], p):
		return "Not enough gold" if en else "Pas assez d'or"
	return ""


static func acheter_objet(S: GameSimulation, p: VendettaCharacter, place: int) -> void:
	var m: Fief = ici(S, p)
	if m == null or refus_objet(m, place, p) != "":
		return
	var o: int = m.convoi["obj"][place]
	_payer(S, p, -prix_objet(m, o, p))
	p.objet_ajouter_inventaire(o)
	m.convoi["obj"][place] = -1


static func _payer(S: GameSimulation, p: VendettaCharacter, or_: int) -> void:
	p.set_argent(p.get_argent() + or_)
	S.ajouter_degat(p.x + p.width / 2.0, p.y, absi(or_), 2)
	S.sfx_requested.emit("055-Right01.wav")


# ================================================================ course
## Every 10 ticks
static func actualiser(S: GameSimulation) -> void:
	for m in Caravanes.marches(S):
		if S.duree_partie >= int(m.convoi["chg"]) or m.convoi["dem"].is_empty():
			_renouveler(S, m)
		var v: Vector2 = Caravanes.lieu(S, m)
		for p in S.characters:
			if p.alive and not p.is_projectile and not p.unattackable and absf(p.x - v.x) < RAYON and absf(p.y - v.y) < RAYON and not p.is_in_combat() \
					and p.fief_id >= 0 and not S.fiefs[p.fief_id].repaire:
				p.hp = maxf(p.hp, minf(p.get_max_vie(), p.hp + p.get_max_vie() * REPOS))
				p.energy = maxf(p.energy, minf(p.get_max_energie(), p.energy + p.get_max_energie() * REPOS))


static func _renouveler(S: GameSimulation, m: Fief) -> void:
	var l: Array = range(GameDB.resources.size()).filter(func(r: int) -> bool:
		return not Alliages.hors_echange(r) and float(VB.res(r).get("sell_price", 0.0)) > 0.0)
	var tirage: Array = []
	while tirage.size() < NOMBRE * 2 and not l.is_empty():
		tirage.append(l.pop_at(mini(int(VB.rnd() * l.size()), l.size() - 1)))
	m.convoi["dem"] = tirage.slice(0, NOMBRE)
	m.convoi["off"] = tirage.slice(NOMBRE)
	var objets: Array[int] = []
	for _k in range(OBJETS):
		objets.append(Epiques.au_hasard(objets))
	m.convoi["obj"] = Array(objets)
	m.convoi["chg"] = S.duree_partie + EvenementsMonde._ticks(S, RENOUVEAU * (0.8 + 0.4 * VB.rnd()))
