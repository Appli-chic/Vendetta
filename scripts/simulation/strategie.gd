class_name Strategie
extends RefCounted
## What a nation led by the computer wants (not in the VB game), in the worlds
## with events. The scripts of the trades (data/ias) still say how each one
## works; the nation, over them, looks at its people, its castle and its
## neighbours every so often, chooses an aim, moves a few villagers to the
## trades it lacks, sends its expeditions, and remembers who wronged it.
## It never gets anything for free: no gold, no goods, no strength.
## With a human emperor, it only proposes: they decide in the castle.
##
## Everything is in Fief.cerveau (saves and network play follow):
##   car, but     its character, its aim of the moment
##   ran          fief -> how much it resents them
##   tr           fief -> end of the truce (duree_partie)
##   cible        the fief its expedition marches on, -1: none
##   g            PILLER or CONQUERIR
##   ph, mem, eff, i, route, fin, pris, mai   course of that expedition
##   dep          soldier -> gold left in its house
##   cd, cdt, cdm    not before: another war, another truce asked, another change of trade
##   prop, pg, pfin  expedition proposed to a human emperor
##   dem, dfin       a nation asks a human emperor for a truce
##   rap, app, ecl, ev, er, ei, en, efin, ecd   what it knows of the others: see Eclaireurs
##   niv          its own level, -1: that of the world (evenement["ia"])

const NIVEAUX: int = 3                 # as in VB, normal, formidable
const PENSEE: Array[int] = [0, 20, 12] # s between two thoughts

# ---- Aims
const DEVELOPPER: String = "developper"
const ARMER: String = "armer"
const DEFENDRE: String = "defendre"
const ATTAQUER: String = "attaquer"
const COMMERCER: String = "commercer"

# ---- Characters: war (how often), pil (x to plunder rather than conquer),
# conf (strength it wants before going), com (trade), paix (a truce is welcome)
const CARACTERES: Dictionary = {
	"conquerante": {"war": 1.5, "pil": 0.7, "conf": 1.0, "com": 0.5, "paix": 0.35},
	"pillarde": {"war": 1.4, "pil": 1.6, "conf": 0.9, "com": 0.6, "paix": 0.4},
	"prudente": {"war": 0.6, "pil": 1.0, "conf": 1.4, "com": 1.0, "paix": 0.8},
	"marchande": {"war": 0.5, "pil": 0.8, "conf": 1.3, "com": 2.0, "paix": 0.9},
	"batisseuse": {"war": 0.7, "pil": 0.7, "conf": 1.2, "com": 1.2, "paix": 0.7},
}
## Index in GameDB.peoples -> the character it often has (one time in two)
const PENCHANTS: Dictionary = {1: "prudente", 2: "pillarde", 3: "conquerante", 4: "prudente", 5: "pillarde",
	6: "batisseuse", 7: "marchande", 8: "pillarde", 9: "conquerante", 10: "conquerante", 11: "batisseuse", 12: "conquerante"}

# ---- War
const PILLER: int = 0
const CONQUERIR: int = 1
const DEBUT_GUERRE: float = 10.0       # minutes: peace before
const PAUSE_GUERRE_MIN: float = 7.0    # minutes between two expeditions of a nation
const PAUSE_GUERRE_MAX: float = 12.0
const REPIT: float = 4.0               # minutes: nobody marches again on a nation just attacked
const ENVIE: float = 0.5              # chance at each thought, x the character
const VILLAGES_PAR_GUERRE: int = 3     # at the same time: one expedition for each so many villages
const PART: Array[float] = [0.35, 0.6] # of the people who can leave, to plunder, to conquer
const MEMBRES_MIN: int = 5
const VALIDES: float = 0.75            # part of the nation alive and at home before a war
const COUP_D_OEIL: float = 1.3         # it is wrong by that much, at most, about the strength of others
const FORCE_PILLAGE: float = 0.4       # expedition / the whole nation attacked
const FORCE_CONQUETE: float = 1.0
const PERTES: float = 0.4              # they go home
const POCHE: float = 40.0              # gold a soldier takes along: the rest stays in its house
const MAISONS_PILLAGE: int = 3         # enough
const DUREE_REUNION: float = 40.0      # s
const DUREE_MARCHE: float = 300.0
const DUREE_PILLAGE: float = 75.0
const DUREE_SIEGE: float = 240.0
const DUREE_RETOUR: float = 90.0
const PROCHE_BUT: float = 620.0        # px: where the assault begins
const PAS_ROUTE: int = 3               # points of the road at a time
const PILLE_CHATEAU: float = 0.5       # of the goods and gold of a castle they bring down

# ---- Memory
const OUBLI: float = 0.985             # x at each thought
const RANCUNE_MAX: float = 5.0
const DUREE_TREVE: float = 8.0         # minutes
const PAUSE_TREVE: float = 10.0
const DEBUT_TREVES: float = 14.0       # minutes
const TRAHISON: float = 0.01           # chance at each thought, for the two characters who like war
const DELAI_EMPEREUR: float = 1.5      # minutes to answer a proposal

# ---- Trades
const PAUSE_METIERS: float = 1.5       # minutes
const FAIM: float = 0.6                # food in the castle, for each person
const SOLDATS: Array[String] = ["Milicien.ia", "Mercenaire.ia", "Chevalier offensif.ia", "Arbaletrier offensif.ia"]
const ARMURIERS: Array[String] = ["Forgeron.ia", "Armurier.ia", "Archer.ia"]
const NOURRICIERS: Array[String] = ["Boulanger.ia", "Fermier de ble.ia", "Boucher.ia", "Eleveur.ia", "Tavernier.ia", "Fermier d'orge.ia"]

const TEXTES: Dictionary = {
	"guerre": [["Une attaque se prépare !", "Une armée marche sur votre village : %s"], ["An attack is coming!", "An army is marching on your village: %s"]],
	"guerre_partie": [["Votre nation part en expédition", "Cible : %s"], ["Your nation sets out to war", "Target: %s"]],
	"guerre_gagnee": [["Expédition victorieuse", "Vos soldats ont pillé : %s"], ["A victorious expedition", "Your soldiers plundered: %s"]],
	"guerre_perdue": [["Expédition repoussée", "Vos soldats rentrent de chez : %s"], ["Expedition beaten off", "Your soldiers come back from: %s"]],
	"guerre_repoussee": [["L'ennemi se retire", "Votre village a tenu contre : %s"], ["The enemy withdraws", "Your village held against: %s"]],
	"village_appris": [["Des nouvelles du marché", "Vos marchands savent où se trouve : %s"], ["News from the market", "Your merchants know where to find: %s"]],
	"chateau_pris": [["Un château est tombé", "Vainqueur : %s"], ["A castle has fallen", "Winner: %s"]],
	"conseil": [["Votre conseil propose une expédition", "Contre : %s. Décidez au château"], ["Your council suggests an expedition", "Against: %s. Decide in the castle"]],
	"treve": [["Une trêve est conclue", "Votre nation ne se bat plus contre : %s"], ["A truce is made", "Your nation no longer fights: %s"]],
	"treve_demandee": [["On vous demande une trêve", "De la part de : %s. Répondez au château"], ["A truce is offered", "By: %s. Answer in the castle"]],
	"treve_rompue": [["La trêve est rompue", "Vous êtes de nouveau en guerre avec : %s"], ["The truce is broken", "You are at war again with: %s"]],
}


# ================================================================ state
static func preparer(S: GameSimulation, f: Fief) -> void:
	f.cerveau = lire({"car": _tirer_caractere(f.people_idx), "but": DEVELOPPER,
		"cd": _ticks(S, DEBUT_GUERRE + VB.rnd() * (PAUSE_GUERRE_MAX - PAUSE_GUERRE_MIN))}.merged(f.cerveau, true))


static func _tirer_caractere(peuple: int) -> String:
	if PENCHANTS.has(peuple) and VB.rnd() < 0.5:
		return PENCHANTS[peuple]
	return Caravanes._au_hasard(CARACTERES.keys())


## From a save, or half-made: JSON made every number a float
static func lire(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var out: Dictionary = {"car": str(d.get("car", "")), "but": str(d.get("but", DEVELOPPER))}
	for k: String in ["niv", "cible", "g", "ph", "eff", "i", "fin", "pris", "mai", "cd", "cdt", "cdm", "prop", "pg", "pfin", "dem", "dfin", "att", "ecl", "ev", "ei", "en", "efin", "ecd"]:
		out[k] = int(d.get(k, -1 if k in ["niv", "cible", "mai", "prop", "dem", "ecl", "ev"] else 0))
	for k: String in ["mem", "route", "er", "app"]:
		out[k] = d.get(k, []).map(func(v: Variant) -> int: return int(v))
	out["rap"] = {}
	for k in d.get("rap", {}):
		out["rap"][str(k)] = [float(d["rap"][k][0]), float(d["rap"][k][1]), int(d["rap"][k][2])]
	out["ran"] = {}
	for k in d.get("ran", {}):
		out["ran"][str(k)] = float(d["ran"][k])
	out["dep"] = {}
	for k in d.get("dep", {}):
		out["dep"][str(k)] = float(d["dep"][k])
	out["tr"] = {}
	for k in d.get("tr", {}):
		out["tr"][str(k)] = int(d["tr"][k])
	return out


static func niveau(S: GameSimulation, f: Fief) -> int:
	if S.evenement.is_empty() or f.repaire:
		return 0
	var n: int = int(f.cerveau.get("niv", -1))
	return n if n >= 0 else int(S.evenement.get("ia", 1))


static func _ticks(S: GameSimulation, minutes: float) -> int:
	return int(minutes * 60.0 * S.speed_hz)


static func _car(f: Fief) -> Dictionary:
	return CARACTERES.get(str(f.cerveau.get("car", "")), CARACTERES["batisseuse"])


static func empereur_humain(S: GameSimulation, f: Fief) -> bool:
	return f.emperor_id >= 0 and f.emperor_id < S.characters.size() and S.characters[f.emperor_id].joueur > 0


static func en_guerre(f: Fief) -> bool:
	return int(f.cerveau.get("cible", -1)) >= 0


static func membre(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.is_summon or p.fief_id < 0 or p.fief_id >= S.fiefs.size():
		return false
	var c: Dictionary = S.fiefs[p.fief_id].cerveau
	return int(c.get("cible", -1)) >= 0 and c["mem"].has(p.id)


static func _dire(S: GameSimulation, cle: String, nation: Fief, autre: Fief) -> void:
	S.evenement_annonce.emit({"cle": cle, "nom": Raids.nom(S, autre), "fief": nation.id})


static func _journal(S: GameSimulation, a: Fief, b: Fief, fr: String, en: String) -> void:
	S.emit_log((en if GameDB.lang_idx == 1 else fr) % [Raids.nom(S, a), Raids.nom(S, b)])


# ================================================================ truces and grudges
static func treve(S: GameSimulation, a: int, b: int) -> bool:
	if a < 0 or b < 0 or a == b or a >= S.fiefs.size() or b >= S.fiefs.size():
		return false
	return int(S.fiefs[a].cerveau.get("tr", {}).get(str(b), 0)) > S.duree_partie


static func rancune(f: Fief, contre: int) -> float:
	return float(f.cerveau.get("ran", {}).get(str(contre), 0.0))


## f was wronged by another nation
static func en_vouloir(S: GameSimulation, f: Fief, contre: int, combien: float) -> void:
	if contre < 0 or contre >= S.fiefs.size() or contre == f.id or f.repaire or S.fiefs[contre].repaire or S.fiefs[contre].team_id == f.team_id or f.cerveau.is_empty():
		return
	f.cerveau["ran"][str(contre)] = minf(RANCUNE_MAX, rancune(f, contre) + combien)


static func conclure(S: GameSimulation, a: Fief, b: Fief) -> void:
	for l: Array in [[a, b], [b, a]]:
		var c: Dictionary = l[0].cerveau
		c["tr"][str(l[1].id)] = S.duree_partie + _ticks(S, DUREE_TREVE)
		c["ran"][str(l[1].id)] = rancune(l[0], l[1].id) * 0.5
		c["cdt"] = S.duree_partie + _ticks(S, PAUSE_TREVE + DUREE_TREVE)
		if int(c["cible"]) == l[1].id:
			_rentrer(S, l[0])
		_dire(S, "treve", l[0], l[1])
	# the fights going on between them stop
	for p in S.characters:
		if p.is_ai and p.is_in_combat() and (p.fief_id == a.id or p.fief_id == b.id):
			var t: VendettaCharacter = S.get_character(p.target_char_id if p.action == 300 else p.target_house_id if p.action == 301 else -1)
			if t != null and t.fief_id != p.fief_id and (t.fief_id == a.id or t.fief_id == b.id):
				p.arreter()
	_journal(S, a, b, "%s et %s concluent une trêve", "%s and %s make a truce")


## f was attacked by, or turns on, the other
static func rompre(S: GameSimulation, f: Fief, traitre: Fief) -> void:
	f.cerveau["tr"].erase(str(traitre.id))
	traitre.cerveau["tr"].erase(str(f.id))
	en_vouloir(S, f, traitre.id, 2.0)
	_dire(S, "treve_rompue", f, traitre)
	_dire(S, "treve_rompue", traitre, f)
	_journal(S, traitre, f, "%s rompt la trêve avec %s", "%s breaks the truce with %s")


# ================================================================ course
## Once a second, after Tactique has looked at the fights
static func actualiser(S: GameSimulation) -> void:
	if S.evenement.is_empty():
		return
	@warning_ignore("integer_division")
	var seconde: int = S.duree_partie / maxi(1, S.speed_hz)
	for f in S.fiefs:
		if f.repaire:
			continue
		if not f.cerveau.has("ran"):
			preparer(S, f)
		_griefs(S, f, S.tactique.get("assauts", {}).get(f.id, []))
		var n: int = niveau(S, f)
		if en_guerre(f):
			_suivre(S, f)
		if n > 0 and (seconde + f.id * 7) % PENSEE[mini(n, 2)] == 0:
			penser(S, f)


static func _griefs(S: GameSimulation, f: Fief, agresseurs: Array) -> void:
	for q: VendettaCharacter in agresseurs:
		if q.fief_id < 0 or S.fiefs[q.fief_id].repaire or q.is_projectile:
			continue
		if treve(S, f.id, q.fief_id):
			if q.joueur > 0 and not q.is_ai:
				rompre(S, f, S.fiefs[q.fief_id])
			elif q.is_ai:
				q.arreter()   # it struck back, before it was told
			continue
		en_vouloir(S, f, q.fief_id, 0.01)
		f.cerveau["att"] = S.duree_partie


static func _gens(S: GameSimulation, f: Fief) -> Array:
	return S.characters.filter(func(p: VendettaCharacter) -> bool: return p.fief_id == f.id and not p.is_summon and not p.is_projectile)


## Those who would defend it
static func chez_eux(S: GameSimulation, x: Fief) -> Array:
	return _gens(S, x).filter(func(p: VendettaCharacter) -> bool:
		return p.alive and not x.raid_membres.has(p.id) and not membre(S, p))


## Its strength at home as f believes it to be; in the fog, from what was last
## seen of it, the older the less sure. Never seen: thought to be as strong as f
static func _estimer(S: GameSimulation, f: Fief, x: Fief) -> float:
	var erreur: float = COUP_D_OEIL
	var force: float
	if Brouillard.actif(S):
		var r: Array = Eclaireurs.rapport(f, x)
		if not r.is_empty():
			erreur *= pow(2.0, Eclaireurs._age(S, r) / Eclaireurs.OUBLI)
		force = Raids.force(chez_eux(S, f)) if r.is_empty() else float(r[0])
	else:
		force = Raids.force(chez_eux(S, x))
	return force * exp((VB.rnd() * 2.0 - 1.0) * log(erreur))


static func penser(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	for k in c["ran"].keys():
		c["ran"][k] *= OUBLI
		if c["ran"][k] < 0.05:
			c["ran"].erase(k)
	if S.duree_partie >= int(c["pfin"]):
		c["prop"] = -1
	if S.duree_partie >= int(c["dfin"]):
		c["dem"] = -1
	if not EvenementsMonde._debout(S, f.id):
		c["but"] = DEFENDRE
		return
	var gens: Array = _gens(S, f)
	var vivants: Array = gens.filter(func(p: VendettaCharacter) -> bool: return p.alive)
	var agresseurs: Array = S.tactique.get("assauts", {}).get(f.id, []).filter(func(q: VendettaCharacter) -> bool: return not S.fiefs[q.fief_id].repaire or S.fiefs[q.fief_id].horde)
	if agresseurs.size() >= 3:
		c["but"] = DEFENDRE
		# the soldiers on the way come back when the home needs them
		if en_guerre(f) and int(c["ph"]) <= 1 and Raids.force(agresseurs) > 0.5 * Raids.force(vivants.filter(func(p: VendettaCharacter) -> bool: return not c["mem"].has(p.id))):
			_rentrer(S, f)
		return
	if en_guerre(f):
		c["but"] = ATTAQUER
		return
	_diplomatie(S, f, vivants)
	c["but"] = _choisir_but(S, f, vivants)
	if vivants.size() >= gens.size() * VALIDES:
		_songer_guerre(S, f, vivants)
	_repartir_metiers(S, f)


static func _choisir_but(S: GameSimulation, f: Fief, vivants: Array) -> String:
	var autres: Array = EvenementsMonde._villages(S).filter(func(x: Fief) -> bool: return x.team_id != f.team_id)
	if autres.is_empty():
		return DEVELOPPER
	var moyenne: float = 0.0
	var colere: float = 0.0
	var vus: Array = autres.filter(func(x: Fief) -> bool: return not Brouillard.actif(S) or not Eclaireurs.rapport(f, x).is_empty())
	for x: Fief in autres:
		if vus.has(x):
			moyenne += (float(Eclaireurs.rapport(f, x)[0]) if Brouillard.actif(S) else Raids.force(_gens(S, x).filter(func(p: VendettaCharacter) -> bool: return p.alive))) / vus.size()
		colere = maxf(colere, rancune(f, x.id))
	if Raids.force(vivants) < moyenne * 0.9 or colere > 1.5:
		return ARMER
	var biens: Array = Caravanes.cargaison(f)
	if not biens.is_empty() and biens[1] * float(VB.res(biens[0])["sell_price"]) * float(_car(f)["com"]) > 250.0:
		return COMMERCER
	return DEVELOPPER


# ================================================================ diplomacy
static func _diplomatie(S: GameSimulation, f: Fief, vivants: Array) -> void:
	var c: Dictionary = f.cerveau
	var car: Dictionary = _car(f)
	if float(car["war"]) > 1.0 and not empereur_humain(S, f) and VB.rnd() < TRAHISON:
		for k in c["tr"].keys():
			if treve(S, f.id, int(k)):
				rompre(S, S.fiefs[int(k)], f)
				return
	if S.duree_partie < int(c["cdt"]) or empereur_humain(S, f) or EvenementsMonde.minutes(S) < DEBUT_TREVES:
		return
	# whom it is losing against, or somebody who hates the same nation
	var pire: Fief = null
	var note: float = 0.0
	var ma_force: float = Raids.force(vivants)
	var ennemi: int = _pire_ennemi(S, f)
	for x in EvenementsMonde._villages(S):
		if x.team_id == f.team_id or treve(S, f.id, x.id) or x.id == ennemi and _estimer(S, f, x) < ma_force:
			continue
		var v: float = minf(rancune(f, x.id), 2.0) * maxf(0.0, _estimer(S, f, x) / maxf(1.0, ma_force) - 0.8)
		if ennemi >= 0 and x.id != ennemi and _pire_ennemi(S, x) == ennemi and Eclaireurs.renseigne(S, f, x):
			v += 0.2
		if v > note:
			note = v
			pire = x
	if pire == null or VB.rnd() > note * float(car["paix"]):
		return
	c["cdt"] = S.duree_partie + _ticks(S, PAUSE_TREVE)
	if empereur_humain(S, pire):
		pire.cerveau["dem"] = f.id
		pire.cerveau["dfin"] = S.duree_partie + _ticks(S, DELAI_EMPEREUR)
		_dire(S, "treve_demandee", pire, f)
	elif VB.rnd() < float(_car(pire)["paix"]) * (1.0 - rancune(pire, f.id) / RANCUNE_MAX):
		conclure(S, f, pire)


static func _pire_ennemi(S: GameSimulation, f: Fief) -> int:
	var pire: int = -1
	var max_: float = 0.5
	for k in f.cerveau.get("ran", {}):
		if float(f.cerveau["ran"][k]) > max_ and EvenementsMonde._debout(S, int(k)):
			max_ = float(f.cerveau["ran"][k])
			pire = int(k)
	return pire


# ================================================================ war: the decision
static func _songer_guerre(S: GameSimulation, f: Fief, vivants: Array) -> void:
	var c: Dictionary = f.cerveau
	if S.duree_partie < int(c["cd"]) or EvenementsMonde.minutes(S) < DEBUT_GUERRE or f.raid_cible >= 0 or int(c["prop"]) >= 0:
		return
	if S.heures < Caravanes.DEPART_MIN or S.heures > Caravanes.DEPART_MAX:
		return
	var villages: Array[Fief] = EvenementsMonde._villages(S)
	if S.fiefs.filter(en_guerre).size() >= maxi(1, ceili(villages.size() / float(VILLAGES_PAR_GUERRE))) or VB.rnd() > ENVIE * float(_car(f)["war"]):
		return
	var choix: Array = choisir_cible(S, f, vivants)
	if choix.is_empty():
		return
	if empereur_humain(S, f):
		c["prop"] = choix[0]
		c["pg"] = choix[1]
		c["pfin"] = S.duree_partie + _ticks(S, DELAI_EMPEREUR)
		c["cd"] = S.duree_partie + _ticks(S, PAUSE_GUERRE_MIN)
		_dire(S, "conseil", f, S.fiefs[choix[0]])
	else:
		partir(S, f, S.fiefs[choix[0]], choix[1])


## Who can march, the strongest first
static func _soldats(S: GameSimulation, f: Fief, genre: int) -> Array:
	var l: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
		return p.fief_id == f.id and Raids._peut_partir(p) and not Tactique.fuit(S, p) and p.get_vie() > p.get_max_vie() * 0.7 and not f.raid_membres.has(p.id))
	var forces: Dictionary = {}
	for p: VendettaCharacter in l:
		forces[p.id] = Raids.force([p])
	l.sort_custom(func(a: VendettaCharacter, b: VendettaCharacter) -> bool: return forces[a.id] > forces[b.id] or (forces[a.id] == forces[b.id] and a.id < b.id))
	return l.slice(0, roundi(l.size() * PART[genre]))


## [fief, PILLER or CONQUERIR], []: nobody it dares attack
static func choisir_cible(S: GameSimulation, f: Fief, _vivants: Array = []) -> Array:
	var car: Dictionary = _car(f)
	var forces: Array[float] = [Raids.force(_soldats(S, f, PILLER)), Raids.force(_soldats(S, f, CONQUERIR))]
	if _soldats(S, f, PILLER).size() < MEMBRES_MIN:
		return []
	var ici: Vector2 = Repaires._centre(S.castles[f.id])
	var out: Array = []
	var max_: float = 0.0
	for x in EvenementsMonde._villages(S):
		if x.team_id == f.team_id or treve(S, f.id, x.id) or x.cerveau.is_empty() or not Eclaireurs.renseigne(S, f, x) or S.fiefs.any(func(y: Fief) -> bool: return int(y.cerveau.get("cible", -1)) == x.id):
			continue
		var colere: float = rancune(f, x.id)
		if colere < 2.0 and int(x.cerveau["att"]) > 0 and S.duree_partie - int(x.cerveau["att"]) < _ticks(S, REPIT):
			continue
		var eux: float = maxf(1.0, _estimer(S, f, x))
		for genre in [PILLER, CONQUERIR]:
			var r: float = forces[genre] / eux / ([FORCE_PILLAGE, FORCE_CONQUETE][genre] * float(car["conf"]))
			if r < 1.0:
				continue
			var v: float = (1.0 + colere) * sqrt(r) * (float(car["pil"]) if genre == PILLER else 1.5)
			v *= sqrt((float(Eclaireurs.rapport(f, x)[1]) if Brouillard.actif(S) else EvenementsMonde.richesse(S, x)) + 1000.0) / (1.0 + 3.0 * ici.distance_to(Repaires._centre(S.castles[x.id])) / S.world.diagonal)
			if v > max_:
				max_ = v
				out = [x.id, genre]
	return out


## False: no road, or nobody
static func partir(S: GameSimulation, f: Fief, x: Fief, genre: int) -> bool:
	var c: Dictionary = f.cerveau
	var gens: Array = _soldats(S, f, genre)
	var route: Array[int] = Caravanes.chemin(S.world, Repaires._centre(S.castles[f.id]), Repaires._centre(S.castles[x.id]))
	c["cd"] = S.duree_partie + _ticks(S, PAUSE_GUERRE_MIN + VB.rnd() * (PAUSE_GUERRE_MAX - PAUSE_GUERRE_MIN))
	if gens.size() < MEMBRES_MIN or route.size() < 4:
		return false
	c["cible"] = x.id
	c["g"] = genre
	c["mem"] = gens.map(func(p: VendettaCharacter) -> int: return p.id)
	c["eff"] = gens.size()
	for p: VendettaCharacter in gens:
		var h: VendettaBuilding = S.houses[p.id]
		if h.is_visible() and h.built and p.get_argent() > POCHE:
			c["dep"][str(p.id)] = p.get_argent() - POCHE
			h.gold += p.get_argent() - POCHE
			p.set_argent(POCHE)
	c["route"] = route
	@warning_ignore("integer_division")
	c["i"] = mini(PAS_ROUTE, route.size() / 2 - 1)
	c["pris"] = 0
	c["mai"] = -1
	c["but"] = ATTAQUER
	c["prop"] = -1
	_phase(S, c, 0, DUREE_REUNION)
	_dire(S, "guerre_partie", f, x)
	_journal(S, f, x, "%s part en expédition contre %s", "%s sends an expedition against %s")
	return true


static func _phase(S: GameSimulation, c: Dictionary, ph: int, duree: float) -> void:
	c["ph"] = ph
	c["fin"] = S.duree_partie + int(duree * S.speed_hz)


# ================================================================ war: the course
static func _point(c: Dictionary) -> Vector2:
	return Vector2(c["route"][int(c["i"]) * 2], c["route"][int(c["i"]) * 2 + 1])


static func _suivre(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	var x: Fief = S.fiefs[int(c["cible"])]
	c["mem"] = c["mem"].filter(func(i: int) -> bool: return S.characters[i].alive and S.characters[i].is_ai and S.characters[i].fief_id == f.id)
	var n: int = c["mem"].size()
	if n == 0:
		if int(c["ph"]) < 3:
			_bilan(S, f, x)
		_finir(S, f)
		return
	if int(c["ph"]) == 3:
		if S.duree_partie >= int(c["fin"]) or c["mem"].all(func(i: int) -> bool: return not S.characters[i].is_visible()):
			_finir(S, f)
		return
	var tombe: bool = not S.castles[x.id].is_visible()
	if n <= int(c["eff"]) * (1.0 - PERTES) or (tombe and int(c["ph"]) < 2):
		_rentrer(S, f)
		return
	match int(c["ph"]):
		0, 1:
			var v: Vector2 = _point(c)
			var la: int = 0
			for i: int in c["mem"]:
				if Vector2(S.characters[i].x, S.characters[i].y).distance_to(v) < 170.0:
					la += 1
			var fini: bool = S.duree_partie >= int(c["fin"])
			if la < n * 0.7 and not fini:
				return
			if fini and int(c["ph"]) == 1:
				_rentrer(S, f)   # lost on the way
				return
			if int(c["ph"]) == 0:
				_phase(S, c, 1, DUREE_MARCHE)
				_dire(S, "guerre", x, f)
			@warning_ignore("integer_division")
			var dernier: int = c["route"].size() / 2 - 1
			if v.distance_to(Repaires._centre(S.castles[x.id])) < PROCHE_BUT or int(c["i"]) >= dernier:
				_phase(S, c, 2, DUREE_PILLAGE if int(c["g"]) == PILLER else DUREE_SIEGE)
			else:
				c["i"] = mini(int(c["i"]) + PAS_ROUTE, dernier)
		2:
			if int(c["mai"]) >= 0 and not S.houses[int(c["mai"])].is_visible():
				c["pris"] = int(c["pris"]) + 1
				en_vouloir(S, x, f.id, 0.5)
				c["mai"] = -1
			if int(c["mai"]) < 0:
				c["mai"] = _maison(S, f, x)
			if tombe:
				_prendre(S, f, x)
				_rentrer(S, f)
			elif S.duree_partie >= int(c["fin"]) or (int(c["g"]) == PILLER and int(c["pris"]) >= MAISONS_PILLAGE):
				_rentrer(S, f)


## The house to plunder: near them, far from the castle and its people
static func _maison(S: GameSimulation, f: Fief, x: Fief) -> int:
	var c: Dictionary = f.cerveau
	var ici := Vector2.ZERO
	for i: int in c["mem"]:
		ici += Vector2(S.characters[i].x, S.characters[i].y) / c["mem"].size()
	var chateau: Vector2 = Repaires._centre(S.castles[x.id])
	var choix: int = -1
	var min_: float = 1600.0
	for p in S.characters:
		if p.fief_id == x.id and not p.is_summon and p.id < S.houses.size() and S.houses[p.id].is_visible() and Brouillard.sait_batiment(S, f.id, S.houses[p.id]):
			var h := Vector2(S.houses[p.id].x, S.houses[p.id].y)
			var v: float = ici.distance_to(h) - 0.5 * minf(600.0, chateau.distance_to(h))
			if v < min_:
				min_ = v
				choix = p.id
	return choix


## A castle brought down: half of what it held goes to theirs
static func _prendre(S: GameSimulation, f: Fief, x: Fief) -> void:
	f.cerveau["pris"] = int(f.cerveau["pris"]) + 1
	f.gold += x.gold * PILLE_CHATEAU
	x.gold *= 1.0 - PILLE_CHATEAU
	for r in range(x.resources.size()):
		var q: float = floorf(x.get_ressource(r) * PILLE_CHATEAU)
		f.add_resource(r, q)
		x.add_resource(r, -q)
	S.evenement_annonce.emit({"cle": "chateau_pris", "nom": Raids.nom(S, f)})
	_journal(S, f, x, "%s a pris le château de %s", "%s took the castle of %s")


static func _bilan(S: GameSimulation, f: Fief, x: Fief) -> void:
	var c: Dictionary = f.cerveau
	if int(c["ph"]) < 2:
		return
	var gagnee: bool = int(c["pris"]) > 0
	_dire(S, "guerre_gagnee" if gagnee else "guerre_perdue", f, x)
	if not gagnee:
		_dire(S, "guerre_repoussee", x, f)
	_journal(S, f, x, "%s a pillé %s" if gagnee else "%s a échoué contre %s", "%s plundered %s" if gagnee else "%s failed against %s")


## The survivors go home
static func _rentrer(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	_bilan(S, f, S.fiefs[int(c["cible"])])
	_phase(S, c, 3, DUREE_RETOUR)
	for i: int in c["mem"]:
		if S.characters[i].alive:
			S.ai.ia_rentrer_chateau(i, false)


static func _finir(S: GameSimulation, f: Fief) -> void:
	for k in f.cerveau["dep"]:   # what is still there, dead or alive
		var h: VendettaBuilding = S.houses[int(k)]
		var q: float = minf(h.gold, float(f.cerveau["dep"][k])) if h.is_visible() else 0.0
		h.gold -= q
		S.characters[int(k)].set_argent(S.characters[int(k)].get_argent() + q)
	f.cerveau["dep"] = {}
	f.cerveau["cible"] = -1
	f.cerveau["mem"] = []
	f.cerveau["route"] = []
	f.cerveau["mai"] = -1


## The AI of a member, in place of its trade
static func ia_membre(S: GameSimulation, p: VendettaCharacter) -> bool:
	if not membre(S, p):
		return false
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	p.recuperer_auto_moral()
	return true


## Once a second: the orders to those of an expedition
static func mener(S: GameSimulation) -> void:
	for f in S.fiefs:
		if f.repaire or not en_guerre(f):
			continue
		var c: Dictionary = f.cerveau
		var x: int = int(c["cible"])
		for i: int in c["mem"]:
			var p: VendettaCharacter = S.characters[i]
			if not p.alive or p.envol_fin > S.duree_partie:
				continue
			match int(c["ph"]):
				0, 1:
					if p.is_in_combat():
						continue
					var v: Vector2 = _point(c) + Vector2.from_angle(i * 2.4) * (24.0 + i % 4 * 18.0)
					if Vector2(p.x, p.y).distance_to(v) > 40.0 and (p.action != 1 or absi(p.dir_x - int(v.x)) > 2 or absi(p.dir_y - int(v.y)) > 2):
						p.aller_a(int(v.x), int(v.y), true)
				2:
					_assaillir(S, f, p, x)
				3:
					if p.is_visible() and p.action != 202 and not p.is_in_combat():
						S.ai.ia_rentrer_chateau(i, false)


static func _assaillir(S: GameSimulation, f: Fief, p: VendettaCharacter, x: int) -> void:
	if p.action == 204:
		return
	if p.action == 300:
		Tactique._combattre(S, p)
		return
	var ici := Vector2(p.x, p.y)
	# whoever defends the place comes first
	var cible: VendettaCharacter = null
	var max_: float = 0.0
	for q in Tactique._autour(S, ici, Tactique.VUE):
		if q.fief_id == x and (q.is_in_combat() or int(f.cerveau["g"]) == CONQUERIR) and Brouillard.sait_perso(S, f.id, q):
			var v: float = Tactique.note(S, p, q)
			if v > max_:
				max_ = v
				cible = q
	if cible != null:
		p.attaquer_perso(cible.id)
		return
	if p.is_in_combat():
		return
	# what the houses held
	if p.id == int(f.cerveau["mem"][0]):
		for k in range(S.treasures.size()):
			if ici.distance_to(Vector2(S.treasures[k].x, S.treasures[k].y)) < 260.0:
				S.ai.ia_aller_tresor(p.id, k)
				return
	if int(f.cerveau["g"]) == CONQUERIR and S.castles[x].is_visible():
		p.attaquer_chateau(x)
	elif int(f.cerveau["mai"]) >= 0:
		p.attaquer_maison(int(f.cerveau["mai"]))


# ================================================================ the human emperor
## Their answer, from the castle, to a proposed expedition or an offered truce
static func repondre(S: GameSimulation, p: VendettaCharacter, oui: bool) -> bool:
	if p.fief_id < 0 or S.fiefs[p.fief_id].emperor_id != p.id or not p.in_own_castle:
		return false
	var f: Fief = S.fiefs[p.fief_id]
	var c: Dictionary = f.cerveau
	if int(c.get("dem", -1)) >= 0:
		var x: Fief = S.fiefs[int(c["dem"])]
		c["dem"] = -1
		if oui:
			conclure(S, x, f)
		return true
	if int(c.get("prop", -1)) >= 0:
		var x: Fief = S.fiefs[int(c["prop"])]
		c["prop"] = -1
		return not oui or partir(S, f, x, int(c["pg"]))
	return false


# ================================================================ trades
## trade -> for each age, what its house makes: [resource or -1, raw material or -1]
static var _metiers: Dictionary = {}

static func _lire_metiers() -> void:
	for fichier: String in GameDB.ai_player_list:
		var scr: AIScript = AIScript.load_script(fichier)
		if scr == null:
			continue
		var l: Array = []
		for a in range(scr.ages.size()):
			var fait: int = -1
			var brut: int = -1
			for e: Dictionary in scr.ages[a]:
				if int(e["type"]) == AIScript.StepType.BUILDING:
					var b: Dictionary = VB.bat(int(e["value"]))
					fait = int(b.get("crafted_resource", -1))
					brut = int(VB.res(fait).get("raw_material", -1)) if fait >= 0 and not bool(b.get("is_factory", false)) else -1
			l.append([fait, brut])
		_metiers[fichier] = l


## A villager or two leaves a trade there are too many of for one the nation lacks
static func _repartir_metiers(S: GameSimulation, f: Fief) -> void:
	var c: Dictionary = f.cerveau
	if S.duree_partie < int(c["cdm"]):
		return
	if _metiers.is_empty():
		_lire_metiers()
	var voulu: String = _metier_voulu(S, f)
	if voulu == "":
		return
	var p: VendettaCharacter = _reconvertible(S, f, voulu)
	if p == null:
		return
	c["cdm"] = S.duree_partie + _ticks(S, PAUSE_METIERS)
	p.ai_file = voulu
	p.ai_number = S.ai.charger_ia(voulu)
	S.ai.batiment_a_construire[p.id] = -1
	S.ai.ressource_a_fabriquer[p.id] = -1
	S.ai.objet_a_fabriquer[p.id] = -1


static func _des_villageois(S: GameSimulation, f: Fief) -> Array:
	var dernier: int = S.characters.size() - 1   # VB never prepares the AI of the last character
	return S.characters.filter(func(p: VendettaCharacter) -> bool:
		return p.fief_id == f.id and p.is_ai and p.joueur == 0 and p.choose_ai and not p.is_summon and not p.emperor and p.id != dernier and not S.nopersos.has(p.id))


static func _metier_voulu(S: GameSimulation, f: Fief) -> String:
	var gens: Array = _des_villageois(S, f)
	var par_metier: Dictionary = {}
	for p: VendettaCharacter in gens:
		par_metier[p.ai_file] = int(par_metier.get(p.ai_file, 0)) + 1
	var compte: Callable = func(l: Array) -> int: return l.reduce(func(t: int, m: String) -> int: return t + int(par_metier.get(m, 0)), 0)
	# hunger first
	var vivres: float = 0.0
	for r in range(f.resources.size()):
		if bool(VB.res(r).get("edible", false)):
			vivres += f.resources[r]
	if vivres < FAIM * gens.size() and compte.call(NOURRICIERS) < gens.size() * 0.3:
		return _le_moins_fait(NOURRICIERS, par_metier)
	if str(f.cerveau["but"]) in [ARMER, DEFENDRE]:
		if f.age > 0 and compte.call(ARMURIERS) < maxi(1, roundi(gens.size() * 0.08)):
			return _le_moins_fait(ARMURIERS, par_metier)
		if compte.call(SOLDATS) < gens.size() * 0.15:
			return _le_moins_fait(SOLDATS, par_metier)
	# a material the others work with, and nobody makes
	var demande: Dictionary = {}
	var offre: Dictionary = {}
	for p: VendettaCharacter in gens:
		var m: Array = _fait(p.ai_file, f.age)
		offre[m[0]] = int(offre.get(m[0], 0)) + 1
		demande[m[1]] = int(demande.get(m[1], 0)) + 1
	var pire: int = -1
	var manque: float = 1.0
	for r: int in demande:
		if r < 0 or bool(VB.res(r).get("harvestable", false)):
			continue
		var v: float = demande[r] / (1.0 + int(offre.get(r, 0)) * 1.5 + f.get_ressource(r) / 8.0)
		if v > manque:
			manque = v
			pire = r
	if pire < 0:
		return ""
	for m: String in _metiers:
		if _fait(m, f.age)[0] == pire and not _special(m):
			return m
	return ""


static func _special(metier: String) -> bool:
	return metier in [Alliages.IA_MAITRE, Peche.IA_PECHEUR, Chasse.IA_CHASSEUR, Auberge.IA_AUBERGISTE, Grimoire.IA_COPISTE, Grimoire.IA_ENCHANTEUR, Techniques.IA_INSTRUCTEUR]


static func _fait(metier: String, age: int) -> Array:
	var l: Array = _metiers.get(metier, [])
	return l[clampi(age, 0, l.size() - 1)] if not l.is_empty() else [-1, -1]


static func _le_moins_fait(l: Array[String], par_metier: Dictionary) -> String:
	var choix: String = l[0]
	for m in l:
		if int(par_metier.get(m, 0)) < int(par_metier.get(choix, 0)):
			choix = m
	return choix


## Somebody without a house, else somebody whose goods pile up in the castle
static func _reconvertible(S: GameSimulation, f: Fief, voulu: String) -> VendettaCharacter:
	var choix: VendettaCharacter = null
	var max_: float = 0.0
	var gens: Array = _des_villageois(S, f)
	var par_metier: Dictionary = {}
	for p: VendettaCharacter in gens:
		par_metier[p.ai_file] = int(par_metier.get(p.ai_file, 0)) + 1
	for p: VendettaCharacter in gens:
		if _special(p.ai_file) or p.ai_file == voulu or not p.alive or p.is_in_combat() or membre(S, p) or f.raid_membres.has(p.id) or Caravanes._engages.has(p.id):
			continue
		var v: float = 0.0
		if not S.houses[p.id].is_visible():
			v = 3.0
		else:
			var r: int = _fait(p.ai_file, f.age)[0]
			var en_trop: bool = r >= 0 and f.get_ressource(r) > 25.0
			if int(par_metier[p.ai_file]) >= 2 and (en_trop or int(par_metier[p.ai_file]) >= 4):
				v = 1.0 + 0.1 * int(par_metier[p.ai_file])
		if p.ai_file in SOLDATS and str(f.cerveau["but"]) != DEVELOPPER:
			v = 0.0
		if v > max_:
			max_ = v
			choix = p
	return choix
