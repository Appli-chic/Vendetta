class_name EvenementsMonde
extends RefCounted
## World events (not in the VB game), in custom worlds: now and then something
## happens to everybody, announced on screen. Threats: the undead attack a
## village at night, a dragon attacks the richest one. Opportunities: a
## merchant at the player's castle, a good harvest.
## On the water, a kraken: Mer.
## They must stay rare: one at a time, and a long quiet time in between.
##
## The state is GameSimulation.evenement (saves and network play follow), {}
## where there are no events:
##   type      the event going on, "" in the quiet times
##   prochain  duree_partie of the next one
##   debut, fin
##   precedent the last type, never drawn twice in a row
##   fief      the village concerned, -1: none
##   x, y      where it happens (shown on the map), -1: everywhere
##   vivants   the village's living people when it was attacked; a kraken's victims
##   kraken    when it last rose, 0: never
##   graine    draws the weather (Saisons)
##   ia        how clever the nations are (Strategie)
##   convoi    when the next caravan leaves (Caravanes)
##   iles      when the treasures of the islands come back (Iles)
## The attackers and the merchant are the characters of one hidden fief (`horde`),
## made at the first need and used again by the next events.

const MORTS_VIVANTS: String = "morts_vivants"
const DRAGON: String = "dragon"
const MARCHAND: String = "marchand"
const RECOLTE: String = "recolte"
const KRAKEN: String = "kraken"
const TYPES: Array[String] = [MORTS_VIVANTS, DRAGON, MARCHAND, RECOLTE, KRAKEN]
const MENACES: Array[String] = [MORTS_VIVANTS, DRAGON, KRAKEN]

# ---- How often (minutes of play)
const DEBUT: float = 10.0              # nothing before
const PAUSE_MIN: float = 10.0          # quiet time after an event
const PAUSE_MAX: float = 18.0
## Chance alone would hide it for hours: it takes the place of the next event when
## it has not been seen for that long, or never yet
const KRAKEN_DEBUT: float = 15.0
const KRAKEN_ATTENTE: float = 60.0
const NOUVEL_ESSAI: float = 1.0        # when the drawn event could not start
## How long each one lasts at most
const DUREES: Dictionary = {MORTS_VIVANTS: 4.0, DRAGON: 3.0, MARCHAND: 4.0, RECOLTE: 4.0, KRAKEN: 8.0}

const NUIT_DEBUT: int = 21
const NUIT_FIN: int = 4

# ---- Attackers
const TAILLE_HORDE: int = 9            # characters of the hidden fief: the leader, then the others
const PERTES_VILLAGE: float = 0.5      # part of its living people lost: the attackers have had enough
const VIE_DRAGON: float = 3.0          # x the life of a lair's boss: it faces a whole village alone
const DISTANCE_MIN: float = 800.0      # px from the castle attacked: where they appear
const DISTANCE_MAX: float = 1300.0
const DISTANCE_GENS: float = 420.0     # px: never on top of anybody...
const DISTANCE_HEROS: float = 700.0    # ... nor before a player's eyes
const RAYON_ATTAQUE: float = 260.0     # px: they turn on whoever is that near
const RAYON_POURSUITE: float = 520.0   # px: and give up the chase further

# ---- Opportunities
## Buying costs twice the price in the VB game: selling must stay below buying,
## or carrying goods in and out of the castle would make money from nothing
const MARCHAND_VENTE: float = 1.5      # x what the castle pays
const MARCHAND_ACHAT: float = 0.8      # x what it asks
const COEF_RECOLTE: float = 2.0
const CULTURES: Array[int] = [0, 1, 7, 9]   # what grows: herbs, apples, wheat, barley

## [title, text] in French, then English; %s: the village
const TEXTES: Dictionary = {
	"morts_vivants": [["Les morts se lèvent", "Des morts-vivants marchent sur le village : %s"], ["The dead are rising", "The undead are marching on the village: %s"]],
	"morts_vivants_vaincu": [["Les morts sont vaincus", "Leur chef a laissé un butin"], ["The dead are defeated", "Their leader left some loot"]],
	"morts_vivants_fin": [["Les morts se retirent", "Le village a tenu : %s"], ["The dead withdraw", "The village has held: %s"]],
	"morts_vivants_pille": [["Village dévasté", "Les morts-vivants se retirent, repus : %s"], ["Village ravaged", "The undead withdraw, sated: %s"]],
	"dragon": [["Un dragon attaque !", "Il vient piller le village le plus riche : %s"], ["A dragon attacks!", "It comes to plunder the richest village: %s"]],
	"dragon_vaincu": [["Le dragon est mort", "Son trésor est à qui le prendra"], ["The dragon is dead", "Its treasure is there for the taking"]],
	"dragon_fin": [["Le dragon s'envole", "Il quitte le village : %s"], ["The dragon flies away", "It leaves the village: %s"]],
	"dragon_pille": [["Village dévasté", "Le dragon s'envole, repu : %s"], ["Village ravaged", "The dragon flies away, sated: %s"]],
	"marchand": [["Un marchand ambulant", "Meilleurs prix, à la vente et à l'achat, au château : %s"], ["A travelling merchant", "Better prices, selling and buying, at the castle: %s"]],
	"marchand_fin": [["Le marchand repart", "Les prix redeviennent normaux"], ["The merchant leaves", "Prices are back to normal"]],
	"recolte": [["Bonne récolte", "Herbes, pommes, blé et orge rapportent le double"], ["A good harvest", "Herbs, apples, wheat and barley yield twice as much"]],
	"recolte_fin": [["La bonne récolte est finie", "Les champs redeviennent ordinaires"], ["The good harvest is over", "The fields are back to normal"]],
	"kraken": [["Le kraken est remonté !", "Il attaque nageurs et barques : son lac est marqué sur la carte"], ["The kraken has risen!", "It attacks swimmers and boats: its lake is marked on the map"]],
	"kraken_vaincu": [["Le kraken est mort", "Son trésor s'est échoué sur la rive la plus proche"], ["The kraken is dead", "Its treasure was washed up on the nearest shore"]],
	"kraken_fin": [["Le kraken replonge", "Les eaux sont de nouveau sûres"], ["The kraken dives", "The waters are safe again"]],
	"kraken_pille": [["Le kraken replonge", "Il s'est assez nourri"], ["The kraken dives", "It has fed enough"]],
}
const SONS: Dictionary = {MORTS_VIVANTS: "139-Darkness02.wav", DRAGON: "079-Monster01.wav", MARCHAND: "055-Right01.wav",
	RECOLTE: "114-Remedy02.wav", KRAKEN: "079-Monster01.wav"}


## The chances of each event against the others, 0: impossible now.
## duree: length of the game so far, in minutes.
static func poids(type: String, nuit: bool, duree: float) -> float:
	# TODO(you): the mood of the game is decided here, threats against opportunities
	match type:
		MORTS_VIVANTS:
			return 4.0 if nuit else 0.0       # only a quarter of the day is night
		DRAGON:
			return 1.0 if duree >= 20.0 else 0.0
		KRAKEN:
			return 0.7 if duree >= KRAKEN_DEBUT else 0.0
	return 1.0


# ================================================================ course
static func preparer(S: GameSimulation) -> void:
	S.evenement = {"type": "", "prochain": _ticks(S, DEBUT + VB.rnd() * (PAUSE_MAX - PAUSE_MIN)), "debut": 0, "fin": 0,
		"precedent": "", "fief": -1, "x": -1, "y": -1, "vivants": 0, "peche": 0, "iles": 0, "kraken": 0, "ia": 1, "brouillard": 0, "convoi": _ticks(S, Caravanes.DEBUT), "graine": VB.vint(VB.rnd() * 1000000.0)}
	Alliages.synchroniser(S)


## From a save: JSON made every number a float
static func charger(S: GameSimulation, d: Dictionary) -> void:
	S.evenement = {}
	if d.is_empty():
		Alliages.synchroniser(S)
		return
	preparer(S)
	for k in S.evenement:
		if d.has(k):
			S.evenement[k] = str(d[k]) if S.evenement[k] is String else int(d[k])
	if not d.has("brouillard"):   # a world begun before the fog of war
		S.evenement["brouillard"] = 1
	if d.has("butins"):   # Caravanes: the goods being carried home
		S.evenement["butins"] = d["butins"].duplicate(true)
	if en_cours(S) != "" and not TYPES.has(en_cours(S)):
		_oublier_or(S, int(d.get("noeuds", 0)))


## There used to be a gold rush: a world saved during one loses its deposits,
## the last `nombre` of the list
static func _oublier_or(S: GameSimulation, nombre: int) -> void:
	var reste: int = maxi(0, S.resources.size() - nombre)
	S.resources.resize(reste)
	for p in S.characters:
		if p.target_resource_id >= reste:
			p.target_resource_id = 0
			if p.action == VendettaCharacter.ACTION_GATHER or p.action == VendettaCharacter.ACTION_GO_GATHER:
				p.action = 0
				p.current_resource = -1
	S.evenement["type"] = ""
	S.evenement["precedent"] = ""
	S.evenement["x"] = -1
	S.evenement["y"] = -1
	S.evenement["prochain"] = S.duree_partie + _ticks(S, PAUSE_MIN)


static func _ticks(S: GameSimulation, minutes: float) -> int:
	return int(minutes * 60.0 * S.speed_hz)


static func minutes(S: GameSimulation) -> float:
	return float(S.duree_partie) / _ticks(S, 1.0)


static func en_cours(S: GameSimulation) -> String:
	return str(S.evenement.get("type", ""))


static func est_nuit(S: GameSimulation) -> bool:
	return S.heures >= NUIT_DEBUT or S.heures < NUIT_FIN


## Every 10 ticks, with the lairs
static func actualiser(S: GameSimulation) -> void:
	if S.evenement.is_empty():
		return
	Iles.actualiser(S)
	Faune.actualiser(S)
	Chasse.actualiser(S)
	Primes.actualiser(S)
	Caravanes.actualiser(S)
	var type: String = en_cours(S)
	if type == "":
		if S.duree_partie >= int(S.evenement["prochain"]) and not (_kraken_attendu(S) and declencher(S, KRAKEN)) and not declencher(S, _tirer(S)):
			S.evenement["prochain"] = S.duree_partie + _ticks(S, NOUVEL_ESSAI)
		return
	var fini: bool = S.duree_partie >= int(S.evenement["fin"])
	if type in MENACES:
		var horde: Fief = _horde(S)
		var chef: VendettaCharacter = S.characters[horde.repaire_chef]
		if not _membres(S, horde).any(func(p: VendettaCharacter) -> bool: return p.alive):
			_recompenser(S, horde, chef)
			_finir(S, "vaincu")
			return
		if type == KRAKEN:
			if Mer.suivre_kraken(S, chef):
				_finir(S, "pille")
			elif fini:
				_finir(S, "fin")
			return
		var village: Fief = S.fiefs[int(S.evenement["fief"])]
		if village.citizen_count - village.dead_count <= int(S.evenement["vivants"]) * (1.0 - PERTES_VILLAGE):
			_finir(S, "pille")
			return
		for p in _membres(S, horde):
			if p.alive:
				S.evenement["x"] = int(p.x)
				S.evenement["y"] = int(p.y)
				break
		fini = fini or (type == MORTS_VIVANTS and not est_nuit(S)) or not _debout(S, int(S.evenement["fief"]))
	elif type == MARCHAND:
		fini = fini or not _debout(S, int(S.evenement["fief"]))
	if fini:
		_finir(S, "fin")


static func _kraken_attendu(S: GameSimulation) -> bool:
	var vu: int = int(S.evenement["kraken"])
	return minutes(S) >= KRAKEN_DEBUT and (vu == 0 or S.duree_partie - vu >= _ticks(S, KRAKEN_ATTENTE))


static func _tirer(S: GameSimulation) -> String:
	var total: float = 0.0
	var l: Array = []
	for t in TYPES:
		var v: float = 0.0 if t == str(S.evenement["precedent"]) else maxf(0.0, poids(t, est_nuit(S), minutes(S)))
		total += v
		l.append(v)
	var r: float = VB.rnd() * total
	for i in range(TYPES.size()):
		if l[i] > 0.0:
			r -= l[i]
			if r < 0.0:
				return TYPES[i]
	return ""


## False when it cannot happen now (no room, nobody to attack)
static func declencher(S: GameSimulation, type: String) -> bool:
	var e: Dictionary = S.evenement
	if e.is_empty() or en_cours(S) != "" or not TYPES.has(type):
		return false
	e["fief"] = -1
	e["x"] = -1
	e["y"] = -1
	var ok: bool = true
	match type:
		MORTS_VIVANTS:
			var l: Array[Fief] = _villages(S)
			ok = not l.is_empty() and _attaquer(S, l[mini(int(VB.rnd() * l.size()), l.size() - 1)], 3, false)
		DRAGON:
			var f: Fief = plus_riche(S)
			ok = f != null and _attaquer(S, f, 12, true)
		MARCHAND:
			ok = _accueillir_marchand(S)
		KRAKEN:
			ok = Mer.lever_kraken(S)
	if not ok:
		return false
	e["type"] = type
	e["debut"] = S.duree_partie
	e["fin"] = S.duree_partie + _ticks(S, DUREES[type])
	_annoncer(S, type)
	S.sfx_requested.emit(SONS[type])
	return true


## issue: "fin", "vaincu" (the attackers are dead) or "pille" (the village lost too many)
static func _finir(S: GameSimulation, issue: String) -> void:
	var e: Dictionary = S.evenement
	var type: String = en_cours(S)
	_annoncer(S, type + "_" + issue)
	e["type"] = ""
	e["precedent"] = type
	e["prochain"] = S.duree_partie + _ticks(S, PAUSE_MIN + VB.rnd() * (PAUSE_MAX - PAUSE_MIN))
	if type in MENACES or type == MARCHAND:
		_renvoyer(S, _horde(S))
	e["fief"] = -1
	e["x"] = -1
	e["y"] = -1


# ================================================================ announcement
## Every player reads it in their own language: only keys are sent
static func _annoncer(S: GameSimulation, cle: String) -> void:
	var i: int = int(S.evenement["fief"])
	S.evenement_annonce.emit({"cle": cle, "nom": Raids.nom(S, S.fiefs[i]) if i >= 0 else ""})


## [title, text] of an announcement
static func textes(annonce: Dictionary) -> Array[String]:
	var t: Array = TEXTES.get(str(annonce.get("cle", "")), Saisons.TEXTES.get(str(annonce.get("cle", "")), Peche.TEXTES.get(str(annonce.get("cle", "")), Primes.TEXTES.get(str(annonce.get("cle", "")), Caravanes.TEXTES.get(str(annonce.get("cle", "")), Strategie.TEXTES.get(str(annonce.get("cle", "")), [["", ""], ["", ""]]))))))[1 if GameDB.lang_idx == 1 else 0]
	var texte: String = t[1]
	return [str(t[0]), texte % str(annonce.get("nom", "")) if texte.contains("%s") else texte]


# ================================================================ villages
static func _debout(S: GameSimulation, i: int) -> bool:
	var c: VendettaBuilding = S.get_castle(i)
	return c != null and c.is_visible()


static func _villages(S: GameSimulation) -> Array[Fief]:
	var l: Array[Fief] = []
	for f in S.fiefs:
		if not f.repaire and _debout(S, f.id) and f.dead_count < f.citizen_count:
			l.append(f)
	return l


## The gold of the castle and of its people, and what their houses cost
static func richesse(S: GameSimulation, f: Fief) -> float:
	var r: float = f.gold
	for p in S.characters:
		if p.fief_id == f.id and not p.is_summon and not p.is_projectile:
			r += p.get_argent()
			var h: VendettaBuilding = S.get_house(p.id)
			if h != null and h.is_visible() and h.built:
				r += float(VB.bat(h.building_type).get("price_gold", 0))
	return r


static func plus_riche(S: GameSimulation) -> Fief:
	var res: Fief = null
	var maxi_r: float = -1.0
	for f in _villages(S):
		var r: float = richesse(S, f)
		if r > maxi_r:
			maxi_r = r
			res = f
	return res


# ================================================================ the hidden fief
static func _horde(S: GameSimulation) -> Fief:
	for f in S.fiefs:
		if f.horde:
			return f
	var f: Fief = S.fiefs[S.capacities.fief_ajouter_nouveau()]
	f.horde = true
	f.repaire = true          # no kingdom: victory, nations, look...
	f.repaire_vaincu = true   # and no lair either: no camp, no raid on it
	f.team_id = Repaires.EQUIPE_BASE + f.id
	for k in range(TAILLE_HORDE):
		var i: int = S.capacities.perso_ajouter_nouveau()
		var p: VendettaCharacter = S.characters[i]
		p.fief_id = f.id
		p.team_id = f.team_id
		p.hp = 0.0
		p.set_visible(false)
		if k == 0:
			f.repaire_chef = i
	return f


static func _membres(S: GameSimulation, f: Fief) -> Array[VendettaCharacter]:
	return Repaires._membres(S, f)


## The first `nombre` characters come to life around (x, y)
static func _lever(S: GameSimulation, f: Fief, peuple: int, nombre: int, pos: Vector2i) -> void:
	f.set_type_peuple(peuple)
	f.citizen_count = nombre
	f.dead_count = 0
	f.repaire_niveau = 1
	var c: VendettaBuilding = S.castles[f.id]   # never visible: only a place
	c.x = pos.x
	c.y = pos.y
	c.width = 0
	c.height = 0
	var type: Dictionary = {}
	for t in Repaires.TYPES:
		if int(t["peuple"]) == peuple:
			type = t
	for p in _membres(S, f):
		var k: int = p.id - f.repaire_chef
		p.init(p.id)
		if k >= nombre:
			p.hp = 0.0
			p.set_visible(false)
			continue
		p.is_ai = true
		if type.is_empty():
			p.changer_race_personnage(0)
		else:
			Repaires._tirer_race(S, f, p.id, type, k)
		p.randomize_appearance()
		p.changer_race_personnage_equipement()
		p.actualiser_bonus()
		Repaires._preparer_membre(S, f, p)


## They vanish: nobody killed them
static func _renvoyer(S: GameSimulation, f: Fief) -> void:
	for p in S.characters:
		if p.fief_id == f.id and p.alive:
			p.is_ai = false   # stopping would ask its AI what to do next
			S.activer_effet(int(GameDB.global_effects.get("castle_destroy", -1)) if p.id == f.repaire_chef and f.people_idx == 12 else -1, p.x, p.y, p.width, p.height)
			if p.is_summon:
				p.set_vivant(false)
			else:
				p.arreter()
				p.hp = 0.0
				p.set_visible(false)


# ================================================================ threats
static func _attaquer(S: GameSimulation, village: Fief, peuple: int, seul: bool) -> bool:
	var pos: Vector2i = _approche(S, Repaires._centre(S.castles[village.id]))
	if pos.x < 0:
		return false
	var niveau: int = clampi(Repaires.niveau_vise(minutes(S), 0.0), 1, Repaires.NIVEAU_MAX)
	var f: Fief = _horde(S)
	_lever(S, f, peuple, 1 if seul else mini(TAILLE_HORDE, 3 + niveau / 2), pos)
	f.repaire_niveau = niveau
	Repaires._renforcer(S, f)
	if seul:
		var p: VendettaCharacter = S.characters[f.repaire_chef]
		p.max_hp = int(p.max_hp * VIE_DRAGON)   # a saved field, unlike the bonuses made from it
		p.actualiser_bonus()
		p.set_vie(p.get_max_vie())
	S.evenement["fief"] = village.id
	S.evenement["vivants"] = village.citizen_count - village.dead_count
	S.evenement["x"] = pos.x
	S.evenement["y"] = pos.y
	return true


## Free ground around a castle, out of everybody's sight; x < 0: none
static func _approche(S: GameSimulation, centre: Vector2) -> Vector2i:
	for e in range(400):
		var serre: bool = e >= 200   # a crowded or broken country: closer to people, on less ground
		var v: Vector2 = centre + Vector2.from_angle(VB.rnd() * TAU) * lerpf(DISTANCE_MIN, DISTANCE_MAX, VB.rnd())
		if not _libre(S, v, 64 if serre else 160, not serre):
			continue
		if S.characters.any(func(p: VendettaCharacter) -> bool:
				return p.alive and not p.is_projectile and v.distance_to(Vector2(p.x, p.y)) < (DISTANCE_HEROS if p.joueur > 0 else (DISTANCE_GENS * 0.5 if serre else DISTANCE_GENS))):
			continue
		return Vector2i(v)
	return Vector2i(-1, -1)


## A square of side 2 x `rayon` that is inside the map and can be walked
## hors_lieux: and away from the guarded places (Lieux)
static func _libre(S: GameSimulation, v: Vector2, rayon: int, hors_lieux: bool = true) -> bool:
	var W: WorldMap = S.world
	return v.x > rayon and v.y > rayon and v.x < W.width * W.tile_w - rayon and v.y < W.height * W.tile_h - rayon \
		and W.constructible(int(v.x) - rayon, int(v.y) - rayon, rayon * 2, rayon * 2) and (not hors_lieux or Lieux.autour(W, v, rayon).is_empty())


static func _recompenser(S: GameSimulation, horde: Fief, chef: VendettaCharacter) -> void:
	var ou := Vector2i(int(chef.x), int(chef.y))
	if en_cours(S) == KRAKEN:
		ou = Mer.rive_proche(S, Mer._pied(chef)) - Vector2i(S.AFF_TRESOR_W, S.AFF_TRESOR_H) / 2
	var it: int = S.tresor_creer(ou.x, ou.y)
	Repaires._remplir_tresor(S.treasures[it], horde.repaire_niveau)
	if en_cours(S) in [DRAGON, KRAKEN]:
		var o: int = Epiques.au_hasard()
		if o >= 0:
			S.treasures[it].ajouter_objet(o)
	S.tresors_verifier(it)


## The AI of the hidden fief's people
static func ia(S: GameSimulation, p: VendettaCharacter) -> void:
	var village: int = int(S.evenement.get("fief", -1))
	if not p.alive or village < 0:
		return
	var centre: Vector2 = Repaires._centre(S.castles[village])
	var moi := Vector2(p.x, p.y)
	if en_cours(S) == MARCHAND:
		if p.action != 1 and moi.distance_to(centre) > 150.0:
			p.aller_a(int(S.evenement["x"]), int(S.evenement["y"]), true)
		return
	if p.action == 300:
		var t: VendettaCharacter = S.get_character(p.target_char_id)
		if t != null and t.is_attackable() and moi.distance_to(Vector2(t.x, t.y)) < RAYON_POURSUITE:
			return
	# whoever is near, else the houses of the village, else its castle's surroundings.
	# The castle itself is left alone: an event never ends a kingdom.
	var cible: int = -1
	var distance: float = RAYON_ATTAQUE
	for q in S.characters:
		if q.team_id != p.team_id and q.is_attackable():
			var d: float = moi.distance_to(Vector2(q.x, q.y))
			if d < distance:
				distance = d
				cible = q.id
	if cible >= 0:
		p.attaquer_perso(cible)
		return
	if p.action == 301 and S.houses[p.target_house_id].is_visible():
		return
	distance = INF
	for h in S.houses:
		if h.is_visible() and S.characters[h.id].fief_id == village:
			var d: float = moi.distance_to(Repaires._centre(h))
			if d < distance:
				distance = d
				cible = h.id
	if cible >= 0:
		p.attaquer_maison(cible)
	elif p.action != 1:
		var v: Vector2 = centre + Vector2.from_angle(VB.rnd() * TAU) * 180.0
		p.aller_a(int(v.x), int(v.y), true)


# ================================================================ opportunities
## At the castle of a player who lives there: elsewhere it would help nobody
static func _accueillir_marchand(S: GameSimulation) -> bool:
	var l: Array[Fief] = []
	for f in _villages(S):
		if S.characters.any(func(p: VendettaCharacter) -> bool: return p.joueur > 0 and p.fief_id == f.id):
			l.append(f)
	if l.is_empty():
		return false
	var village: Fief = l[mini(int(VB.rnd() * l.size()), l.size() - 1)]
	var c: VendettaBuilding = S.castles[village.id]
	var arret := Vector2i(c.x + c.width / 2 + 40, c.y + c.height + 24)
	for k in range(16):   # below the castle if he can, on dry ground anyway
		var v: Vector2 = Repaires._centre(c) + Vector2.from_angle(PI * 0.4 + TAU * k / 16.0) * (maxf(c.width, c.height) * 0.5 + 45.0)
		if _libre(S, v, 24):
			arret = Vector2i(v)
			break
	var f: Fief = _horde(S)
	_lever(S, f, 0, 1, arret)
	var p: VendettaCharacter = S.characters[f.repaire_chef]
	p.unattackable = true
	p.set_attaque(p.get_max_attaque())   # no bars under him
	p.set_defense(p.get_max_defense())
	p.x = arret.x
	p.y = arret.y
	p.dir_x = arret.x
	p.dir_y = arret.y
	p.name = "Travelling merchant" if GameDB.lang_idx == 1 else "Marchand ambulant"
	S.evenement["fief"] = village.id
	S.evenement["x"] = arret.x
	S.evenement["y"] = arret.y
	return true


## What the castle of this fief pays and asks, against its ordinary prices
static func coef_vente(S: GameSimulation, fief: int) -> float:
	return MARCHAND_VENTE if en_cours(S) == MARCHAND and int(S.evenement["fief"]) == fief else 1.0


static func coef_achat(S: GameSimulation, fief: int) -> float:
	return MARCHAND_ACHAT if en_cours(S) == MARCHAND and int(S.evenement["fief"]) == fief else 1.0


## How much more is gathered of a resource
static func coef_recolte(S: GameSimulation, ressource: int) -> float:
	return COEF_RECOLTE if en_cours(S) == RECOLTE and CULTURES.has(ressource) else 1.0
