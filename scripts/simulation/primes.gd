class_name Primes
extends RefCounted
## The bounty board (not in the VB game), in the castles of the players' kingdoms
## in custom worlds: three small jobs for gold, always the same three until one is
## paid. Hunts and lairs count for any player of the kingdom; goods are taken
## from whoever cashes the bounty. The board is Fief.primes (saves and network
## play follow), one dictionary for each place:
##   g  the job, a key of GENRES, "": none until duree_partie reaches t
##   c  what it is about: species (Faune) or resource
##   n, f  how many, and how many done
##   or the reward

const OURS: String = "ours"
const LOUPS: String = "loups"
const SANGLIERS: String = "sangliers"
const CERFS: String = "cerfs"
const REPAIRE: String = "repaire"
const LIVRER: String = "livrer"
## Animals to hunt: [species, how many, gold in the first age]
const CHASSES: Dictionary = {
	OURS: [Faune.OURS, 1, 260.0],
	LOUPS: [Faune.LOUP, 3, 200.0],
	SANGLIERS: [Faune.SANGLIER, 3, 170.0],
	CERFS: [Faune.CERF, 3, 90.0],
}
const PLACES: Array[Array] = [[CERFS, SANGLIERS, LOUPS], [REPAIRE, OURS, LOUPS], [LIVRER]]   # the jobs of each place
const OR_REPAIRE: float = 550.0
const PAR_AGE: float = 0.35            # more gold for each age, hunts and lairs

## Goods to bring: [resource, how many]
const LIVRAISONS: Array[Array] = [[Faune.VIANDE, 10], [Faune.CUIR, 6], [8, 10], [10, 8], [0, 15], [Peche.POISSON, 15]]
const COEF_LIVRAISON: float = 1.7      # x what the castle pays; it asks for 2: nothing to gain by buying there

const PAUSE: float = 2.0               # minutes before a new bounty takes the place of a paid one
const PRES_REPAIRE: float = 900.0      # px: near enough to have taken part in the fall of a lair

const TEXTES: Dictionary = {
	"prime": [["Prime gagnée !", "%s : l'or vous attend au château"], ["Bounty earned!", "%s: the gold awaits you at the castle"]],
}


# ================================================================ the board
## Every 10 ticks, in the worlds with events
static func actualiser(S: GameSimulation) -> void:
	for p in S.characters:
		if p.joueur <= 0:
			continue
		var f: Fief = S.fiefs[p.fief_id]
		if f.repaire:
			continue
		while f.primes.size() < PLACES.size():
			f.primes.append({"g": "", "c": -1, "n": 0, "f": 0, "or": 0, "t": 0})
		for k in range(PLACES.size()):
			var b: Dictionary = f.primes[k]
			var perdu: bool = b["g"] == REPAIRE and b["f"] < b["n"] and not _un_repaire(S)
			if perdu or (b["g"] == "" and S.duree_partie >= int(b["t"])):
				f.primes[k] = _tirer(S, f, k)


static func _un_repaire(S: GameSimulation) -> bool:
	return S.fiefs.any(func(f: Fief) -> bool:
		return f.repaire and not f.repaire_vaincu and not f.horde and f.ile < 0 and f.animaux < 0 and f.convoi.is_empty())


static func _tirer(S: GameSimulation, f: Fief, place: int) -> Dictionary:
	var pris: Array = f.primes.map(func(b: Dictionary) -> String: return b["g"])
	var choix: Array = PLACES[place].filter(func(g: String) -> bool:
		if g == REPAIRE:
			return _un_repaire(S)
		if CHASSES.has(g):
			return not pris.has(g) and S.fiefs.any(func(x: Fief) -> bool: return x.animaux == CHASSES[g][0])
		return true)
	var g: String = LIVRER if choix.is_empty() else str(choix[mini(VB.vint(VB.rnd() * choix.size()), choix.size() - 1)])
	var age: float = 1.0 + PAR_AGE * f.age
	if g == REPAIRE:
		return {"g": g, "c": -1, "n": 1, "f": 0, "or": _rond(OR_REPAIRE * age), "t": 0}
	if CHASSES.has(g):
		var h: Array = CHASSES[g]
		return {"g": g, "c": h[0], "n": h[1], "f": 0, "or": _rond(h[2] * age), "t": 0}
	var deja: Array = f.primes.map(func(b: Dictionary) -> int: return b["c"] if b["g"] == LIVRER else -1)
	var biens: Array = LIVRAISONS.filter(func(l: Array) -> bool:
		return not deja.has(l[0]) and (l[0] != Peche.POISSON or Peche.il_y_en_a(S)))
	var l: Array = biens[mini(VB.vint(VB.rnd() * biens.size()), biens.size() - 1)]
	return {"g": g, "c": l[0], "n": l[1], "f": 0, "or": _rond(l[1] * float(VB.res(l[0])["sell_price"]) * COEF_LIVRAISON), "t": 0}


static func _rond(v: float) -> int:
	return maxi(5, roundi(v / 5.0) * 5)


static func texte(b: Dictionary) -> String:
	var en: bool = GameDB.lang_idx == 1
	match str(b["g"]):
		OURS: return "Kill a bear" if en else "Tuer un ours"
		LOUPS: return "Kill %d wolves" % b["n"] if en else "Tuer %d loups" % b["n"]
		SANGLIERS: return "Hunt %d wild boars" % b["n"] if en else "Chasser %d sangliers" % b["n"]
		CERFS: return "Hunt %d deer" % b["n"] if en else "Chasser %d cerfs" % b["n"]
		REPAIRE: return "Clear a monster lair" if en else "Vider un repaire de monstres"
		LIVRER: return ("Bring %d: %s" if en else "Rapporter %d : %s") % [b["n"], str(VB.res(b["c"]).get("name", ""))]
	return ""


## How much of it is done, for the player who looks at the board
static func fait(p: VendettaCharacter, b: Dictionary) -> int:
	return mini(b["n"], int(p.get_ressource(b["c"]))) if b["g"] == LIVRER else int(b["f"])


static func gagnee(p: VendettaCharacter, b: Dictionary) -> bool:
	return b["g"] != "" and fait(p, b) >= int(b["n"])


static func encaisser(S: GameSimulation, p: VendettaCharacter, place: int) -> void:
	var f: Fief = S.fiefs[p.fief_id]
	if not p.alive or not p.in_own_castle or place < 0 or place >= f.primes.size() or not gagnee(p, f.primes[place]):
		return
	var b: Dictionary = f.primes[place]
	if b["g"] == LIVRER:
		p.set_ressource(b["c"], p.get_ressource(b["c"]) - b["n"])
		f.set_ressource(b["c"], f.get_ressource(b["c"]) + b["n"])
	p.set_argent(p.get_argent() + b["or"])
	f.primes[place] = {"g": "", "c": -1, "n": 0, "f": 0, "or": 0, "t": S.duree_partie + EvenementsMonde._ticks(S, PAUSE)}
	S.son_pour(p, "055-Right01.wav")


# ================================================================ the jobs
## `def` has just been killed by `att` or one of their soldiers
static func tuer(S: GameSimulation, att: VendettaCharacter, def: VendettaCharacter) -> void:
	if att.joueur <= 0 and att.is_summon:
		att = S.get_character(att.master_id)
	if att == null or att.joueur <= 0 or not Faune.est(S, def):
		return
	var espece: int = S.fiefs[def.fief_id].animaux
	for b: Dictionary in S.fiefs[att.fief_id].primes:
		if CHASSES.has(b["g"]) and int(b["c"]) == espece:
			_avancer(S, b, att.fief_id)


## A lair has fallen: bounty of the kingdoms with a player nearby
static func repaire_tombe(S: GameSimulation, centre: Vector2) -> void:
	var fiefs: Array[int] = []
	for p in S.characters:
		if p.joueur > 0 and not fiefs.has(p.fief_id) and Vector2(p.x, p.y).distance_to(centre) < PRES_REPAIRE:
			fiefs.append(p.fief_id)
			for b: Dictionary in S.fiefs[p.fief_id].primes:
				if b["g"] == REPAIRE:
					_avancer(S, b, p.fief_id)


static func _avancer(S: GameSimulation, b: Dictionary, fief: int) -> void:
	if int(b["f"]) >= int(b["n"]):
		return
	b["f"] = int(b["f"]) + 1
	if b["f"] >= int(b["n"]):
		S.evenement_annonce.emit({"cle": "prime", "nom": texte(b), "fief": fief})


## From a save: JSON made every number a float
static func lire(l: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in l:
		if b is Dictionary:
			out.append({"g": str(b.get("g", "")), "c": int(b.get("c", -1)), "n": int(b.get("n", 0)), "f": int(b.get("f", 0)),
				"or": int(b.get("or", 0)), "t": int(b.get("t", 0))})
	return out
