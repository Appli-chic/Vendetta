class_name Repaires
extends RefCounted
## Monster lairs (not in the VB game): neutral camps scattered over a custom
## world. A lair is a fief of its own (castle, team, characters) whose `repaire`
## flag keeps it out of the victory check, the list of nations and the targets
## the kingdoms' AI looks for. Its guards stay around it, its boss is the
## strongest of them. It grows with time; it falls when its boss dies (or its
## building is razed) and leaves its hoard on the ground. Some minutes later it
## comes back somewhere else, with other monsters, at the level of the moment.
## Everything it must remember is in Fief: saves and network play follow.

const EQUIPE_BASE: int = 1000           # teams of the lairs: never a kingdom's (1..16)
const NIVEAU_MAX: int = 10
const GARDES: int = 5                   # besides the boss
const REPAIRES_MAX: int = 32
## Lairs on a 256 x 256 map, per choice of the setup screen
const QUANTITES: Array[int] = [0, 2, 4, 7]

const RAYON_GARDE: float = 320.0        # px from the lair: intruders are attacked
const RAYON_LAISSE: float = 560.0       # px: a guard gives up the chase
const RAYON_RONDE: float = 140.0
const CHANCE_RONDE: float = 0.15
const DISTANCE_ROYAUME: float = 700.0   # px: smallest distance to a kingdom's castle (less on small maps)
const ESSAIS_PLACEMENT: int = 300
const RETOUR: float = 300.0            # s between the fall of a lair and a new one
const RETOUR_ESSAI: float = 20.0       # s before trying again when there is no room
const DISTANCE_HEROS: float = 1000.0   # px: a new lair never appears before a player's eyes
const DISTANCE_RESSOURCES: float = 400.0  # px: deposits stay out of the guards' sight (RAYON_GARDE), with a margin
const DISTANCE_GENS: float = 480.0     # px: nor on top of anyone else, or of a house
const DISTANCE_MARCHE: float = 380.0   # px: a market (Caravanes) keeps out of the guards' sight
const CANDIDATS: int = 12              # free spots compared: the most isolated wins

## people (index in GameDB.peoples), guards and boss (index in its monsters),
## from what remoteness (0 near a kingdom .. 1 far from all of them)
const TYPES: Array[Dictionary] = [
	{"peuple": 2, "gardes": [0, 1, 2], "chef": 4, "min": 0.0, "max": 0.5},    # wild beasts
	{"peuple": 8, "gardes": [1, 2, 3], "chef": 5, "min": 0.0, "max": 0.7},    # raiders
	{"peuple": 3, "gardes": [1, 2, 3], "chef": 5, "min": 0.0, "max": 1.0},    # undead
	{"peuple": 5, "gardes": [1, 2, 3], "chef": 4, "min": 0.2, "max": 1.0},    # beastmen
	{"peuple": 4, "gardes": [0, 1, 2], "chef": 4, "min": 0.3, "max": 1.0},    # sorcerers
	{"peuple": 10, "gardes": [0, 1], "chef": 3, "min": 0.5, "max": 1.0},      # demons
	{"peuple": 12, "gardes": [0, 1, 2], "chef": 4, "min": 0.5, "max": 1.0},   # dragons
]


## The level a lair should have.
## minutes: length of the game so far; eloignement: 0 (beside a kingdom) .. 1
## (as far as can be). The result is kept within 1..NIVEAU_MAX, and a lair
## never loses a level.
static func niveau_vise(minutes: float, eloignement: float) -> int:
	# TODO(you): shape the difficulty here
	return 1 + int(eloignement * 3.0) + int(minutes / 10.0)


# ================================================================ creation
static func nombre(quantite: int, largeur: int, hauteur: int) -> int:
	var q: int = QUANTITES[clampi(quantite, 0, QUANTITES.size() - 1)]
	if q == 0:
		return 0
	return clampi(roundi(q * largeur * hauteur / 65536.0), 1, REPAIRES_MAX)


## Before the resources are placed: they then leave the lairs free
static func creer(S: GameSimulation, quantite: int) -> void:
	var utilises: Array[int] = []
	for k in range(nombre(quantite, S.world.width, S.world.height)):
		var ile: Vector2i = Iles.place_repaire(S) if k == 0 else Vector2i(-1, -1)
		var pos: Vector2i = ile if ile.x >= 0 else _emplacement(S)
		if pos.x < 0:
			return   # no room left on this map
		var type: Dictionary = _choisir_type(_eloignement_de(S, Vector2(pos)), utilises)
		utilises.append(int(type["peuple"]))
		_creer_un(S, pos, type)


static func _creer_un(S: GameSimulation, pos: Vector2i, type: Dictionary) -> void:
	var nf: int = S.fiefs.size()
	var f := Fief.new()
	S.fiefs.append(f)
	f.init(nf)
	f.set_type_peuple(int(type["peuple"]))
	f.repaire = true
	f.repaire_niveau = 1
	f.team_id = EQUIPE_BASE + nf
	f.citizen_count = GARDES + 1
	var c := VendettaBuilding.new()
	S.castles.append(c)
	c.init_as_castle(nf, f.people_idx, f.team_id, pos.x, pos.y, 0)
	for k in range(GARDES + 1):
		var i: int = S.characters.size()
		var p: VendettaCharacter = S._nouveau_perso(i)
		p.fief_id = nf
		p.init(i)
		p.team_id = f.team_id
		_tirer_race(S, f, i, type, k)
		if k == 0:
			f.repaire_chef = i
	_nommer(f)


## k: 0 the boss, then the guards
static func _tirer_race(S: GameSimulation, f: Fief, i: int, type: Dictionary, k: int) -> void:
	var gardes: Array = type["gardes"]
	S.tirer_monstre_aleatoire(i, f.people_idx, int(type["chef"]) if k == 0 else int(gardes[(k - 1) % gardes.size()]))


## The best of several free spots: far from the kingdoms and the other lairs.
## en_jeu: during the game, also away from the people, houses and resources
static func _emplacement(S: GameSimulation, en_jeu: bool = false) -> Vector2i:
	var W: WorldMap = S.world
	var ppl: Dictionary = GameDB.peoples[0]
	var l: int = int(ppl.get("castle_w", 128))
	var h: int = 141   # the tallest one (the Sylvans' tree)
	var marge: int = W.tile_w * 2
	var proche: float = _distance_royaume(S)
	var meilleur := Vector2i(-1, -1)
	var meilleur_ecart: float = -1.0
	var candidats: int = 0
	for _e in range(ESSAIS_PLACEMENT):
		var x: int = VB.clng(marge + VB.rnd() * (W.width * W.tile_w - l - 2 * marge))
		var y: int = VB.clng(marge + VB.rnd() * (W.height * W.tile_h - h - 2 * marge))
		if not W.constructible(x - marge, y - marge, l + 2 * marge, h + 2 * marge) or _sur_route(W, x - marge, y - marge, l + 2 * marge, h + 2 * marge) \
				or not Lieux.autour(W, Vector2(x + l * 0.5, y + h * 0.5), RAYON_RONDE + 100.0).is_empty():
			continue
		var libre: bool = true
		var ecart: float = INF   # to the nearest other lair
		for i in range(S.castles.size()):
			var c: VendettaBuilding = S.castles[i]
			if not c.is_visible():
				continue   # razed
			var repaire: bool = S.fiefs[i].repaire
			var d: float = Vector2(x, y).distance_to(Vector2(c.x, c.y))
			if d < (proche * 0.8 if repaire else proche):
				libre = false
				break
			if repaire:
				ecart = minf(ecart, d)
		if not libre or (en_jeu and _gene(S, Rect2(x, y, l, h))):
			continue
		# a school of fish cannot be moved away: rather another place
		@warning_ignore("integer_division")
		if en_jeu and _e < ESSAIS_PLACEMENT * 2 / 3 and S.resources.any(func(n: ResourceNode) -> bool:
				return n.appearance == Peche.BANC and Vector2(n.x, n.y).distance_to(Vector2(x + l / 2.0, y + h / 2.0)) < DISTANCE_RESSOURCES):
			continue
		candidats += 1
		if ecart > meilleur_ecart:
			meilleur_ecart = ecart
			meilleur = Vector2i(x, y)
		if candidats >= CANDIDATS or ecart == INF:
			break
	return meilleur


## Somebody or something is where a lair would appear
static func _gene(S: GameSimulation, r: Rect2) -> bool:
	var centre: Vector2 = r.get_center()
	for p in S.characters:
		if p.alive and not p.is_projectile and centre.distance_to(Vector2(p.x, p.y)) < (DISTANCE_HEROS if p.joueur > 0 else DISTANCE_MARCHE if p.unattackable else DISTANCE_GENS):
			return true
	for m in S.houses:
		if m.is_visible() and centre.distance_to(_centre(m)) < DISTANCE_GENS:
			return true
	for n in S.resources:
		if r.grow(32.0).has_point(Vector2(n.x, n.y)):
			return true
	return false


static func _sur_route(W: WorldMap, px: int, py: int, l: int, h: int) -> bool:
	var routes: Array[int] = []
	for m in GameDB.world_presets:
		if int(m.get("road_terrain", 0)) > 0:
			routes.append(int(m["road_terrain"]))
	for y in range(py / W.tile_h, (py + h) / W.tile_h + 1):
		for x in range(px / W.tile_w, (px + l) / W.tile_w + 1):
			if x < W.width and y < W.height and routes.has(int(W.terrain_type[y * W.width + x])):
				return true
	return false


static func _choisir_type(eloignement: float, utilises: Array[int]) -> Dictionary:
	var choix: Array[Dictionary] = []
	var neufs: Array[Dictionary] = []
	for t in TYPES:
		if eloignement >= float(t["min"]) and eloignement <= float(t["max"]):
			choix.append(t)
			if not utilises.has(int(t["peuple"])):
				neufs.append(t)
	var l: Array[Dictionary] = neufs if not neufs.is_empty() else choix
	return l[mini(int(VB.rnd() * l.size()), l.size() - 1)]


static func _distance_royaume(S: GameSimulation) -> float:
	return minf(DISTANCE_ROYAUME, S.world.diagonal * 0.2)


## 0: as near a kingdom as a lair can be; 1: a quarter of the map's diagonal away
static func _eloignement_de(S: GameSimulation, pos: Vector2) -> float:
	var d: float = INF
	for i in range(S.fiefs.size()):
		if not S.fiefs[i].repaire and i < S.castles.size():
			d = minf(d, pos.distance_to(Vector2(S.castles[i].x, S.castles[i].y)))
	var proche: float = _distance_royaume(S)
	var loin: float = maxf(S.world.diagonal * 0.25, proche + 400.0)
	return clampf((d - proche) / (loin - proche), 0.0, 1.0)


## Once every character is finished (AI files, bonuses, difficulty)
static func preparer(S: GameSimulation) -> void:
	for f in S.fiefs:
		if not f.repaire:
			continue
		for p in _membres(S, f):
			_preparer_membre(S, f, p)
		f.repaire_niveau = _niveau(S, f)
		_renforcer(S, f)


static func _preparer_membre(S: GameSimulation, f: Fief, p: VendettaCharacter) -> void:
	p.choose_ai = false
	p.ai_file = ""
	p.berserk = 0
	p.resurrection_lives = 0   # reinforcements come when the lair grows
	_sortir(S, f, p)
	if p.id == f.repaire_chef:
		p.name = "%s (%s)" % [GameDB.get_random_name(p.female), RepairesMZ.nom(f, p)]
	else:
		p.name = RepairesMZ.nom(f, p)


# ================================================================ life
## Every 10 ticks, with the other slow actions
static func actualiser(S: GameSimulation) -> void:
	for f in S.fiefs:
		if not f.repaire or f.horde or f.ile >= 0 or f.animaux >= 0 or not f.convoi.is_empty():
			continue
		if f.repaire_vaincu:
			if S.duree_partie >= f.repaire_retour and not _revenir(S, f):
				f.repaire_retour = S.duree_partie + int(RETOUR_ESSAI * S.speed_hz)
			continue
		var c: VendettaBuilding = S.get_castle(f.id)
		var chef: VendettaCharacter = S.get_character(f.repaire_chef)
		if c == null or not c.is_visible() or chef == null or not chef.alive:
			_tomber(S, f, c)
			continue
		var n: int = _niveau(S, f)
		if n > f.repaire_niveau:
			f.repaire_niveau = n
			for p in _membres(S, f):
				if not p.alive:
					p.set_vivant(true)
					_sortir(S, f, p)
			_renforcer(S, f)


## A fallen lair starts again elsewhere: the same fief and characters (nothing
## grows without end, and the network play sees ordinary changes), other
## monsters. False when it cannot now.
static func _revenir(S: GameSimulation, f: Fief) -> bool:
	var membres: Array[VendettaCharacter] = _membres(S, f)
	if membres.any(func(p: VendettaCharacter) -> bool: return p.alive and p.is_in_combat()) \
			or S.fiefs.any(func(x: Fief) -> bool: return x.raid_cible == f.id):
		return false   # its last guards still fight, or raiders gather its hoard
	var pos: Vector2i = Iles.place_repaire(S) if VB.rnd() < Iles.PARI_REPAIRE else Vector2i(-1, -1)
	if pos.x < 0 or _gene(S, Rect2(pos, Vector2(128, 141))):
		pos = _emplacement(S, true)
	if pos.x < 0:
		return false
	var utilises: Array[int] = []
	for r in S.fiefs:
		if r.repaire and not r.repaire_vaincu:
			utilises.append(r.people_idx)
	var type: Dictionary = _choisir_type(_eloignement_de(S, Vector2(pos)), utilises)
	f.set_type_peuple(int(type["peuple"]))
	f.repaire_niveau = 1
	f.repaire_vaincu = false
	S.castles[f.id].init_as_castle(f.id, f.people_idx, f.team_id, pos.x, pos.y, 0)
	S.ecarter_ressources()
	for p in membres:
		p.init(p.id)
		p.is_ai = true
		_tirer_race(S, f, p.id, type, p.id - f.repaire_chef)
		p.randomize_appearance()
		p.changer_race_personnage_equipement()
		p.actualiser_bonus()
		_preparer_membre(S, f, p)
	f.dead_count = 0
	f.repaire_niveau = _niveau(S, f)
	_renforcer(S, f)
	S.emit_log(("A new lair has appeared: %s" if GameDB.lang_idx == 1 else "Un nouveau repaire est apparu : %s") % f.name)
	return true


static func _niveau(S: GameSimulation, f: Fief) -> int:
	var c: VendettaBuilding = S.castles[f.id]
	var minutes: float = float(S.duree_partie) / maxf(1.0, S.speed_hz) / 60.0
	return clampi(maxi(f.repaire_niveau, niveau_vise(minutes, _eloignement_de(S, Vector2(c.x, c.y)))), 1, NIVEAU_MAX)


static func _membres(S: GameSimulation, f: Fief) -> Array[VendettaCharacter]:
	var l: Array[VendettaCharacter] = []
	for p in S.characters:
		if p.fief_id == f.id and not p.is_summon:
			l.append(p)
	return l


## From the middle of a deposit to the nearest standing lair, INF without one
static func distance_repaire(S: GameSimulation, x: float, y: float) -> float:
	var d: float = INF
	var v := Vector2(x + S.AFF_RES_W / 2.0, y + S.AFF_RES_H / 2.0)
	for i in range(mini(S.fiefs.size(), S.castles.size())):
		if S.fiefs[i].repaire and S.castles[i].is_visible():
			d = minf(d, v.distance_to(_centre(S.castles[i])))
	return d


static func _centre(c: VendettaBuilding) -> Vector2:
	return Vector2(c.x + c.width / 2.0, c.y + c.height / 2.0)


## On the ground around the building, not inside it
static func _sortir(S: GameSimulation, f: Fief, p: VendettaCharacter) -> void:
	var v: Vector2i = _point_ronde(S, S.castles[f.id], p)
	p.x = v.x
	p.y = v.y
	p.dir_x = v.x
	p.dir_y = v.y
	p.set_visible(true)


static func _point_ronde(S: GameSimulation, c: VendettaBuilding, p: VendettaCharacter) -> Vector2i:
	var v := Vector2.ZERO
	var rayon: float = Iles.rayon_ronde(S, S.fiefs[c.fief_id]) if S.fiefs[c.fief_id].ile >= 0 else RAYON_RONDE
	for _e in range(8):   # a lair by the water, or on an island: they stay on the land
		v = _centre(c) + Vector2.from_angle(VB.rnd() * TAU) * rayon * (0.6 + 0.4 * VB.rnd())
		if S.world.barques().lac_en(v + Vector2(0.0, p.height * 0.5)) == 0:
			break
	return Vector2i(clampi(int(v.x) - p.width / 2, 0, S.world.width * S.world.tile_w - p.width),
		clampi(int(v.y) - p.height / 2, 0, S.world.height * S.world.tile_h - p.height))


static func _nommer(f: Fief) -> void:
	f.name = "%s (%s %d)" % [str(GameDB.peoples[f.people_idx].get("castle_name", f.name)),
		GameDB.tr_ui("EtiquetteNiveau", "Niveau").to_lower(), f.repaire_niveau]


## Guards and boss get the characteristics of the lair's level
static func _renforcer(S: GameSimulation, f: Fief) -> void:
	for p in _membres(S, f):
		# characteristic levels gained; level n needs 10 n (n + 1) (difficulties of Partie.ini)
		var n: int = f.repaire_niveau * 5 if p.id == f.repaire_chef else (f.repaire_niveau - 1) * 3
		var xp: float = 10.0 * n * (n + 1)
		var gagne: bool = p.gain_experience
		p.gain_experience = true   # most monsters never learn
		p.xp_hp = maxf(p.xp_hp, xp)
		p.xp_energy = maxf(p.xp_energy, xp)
		p.xp_magic = maxf(p.xp_magic, xp)
		p.xp_morale = maxf(p.xp_morale, xp)
		p.xp_attack = maxf(p.xp_attack, xp * 20.0)
		p.xp_defense = maxf(p.xp_defense, xp * 20.0)
		p.gestion_tous_niveaux()
		p.actualiser_bonus()
		p.gain_experience = gagne
		if p.alive and not p.is_in_combat():
			p.set_vie(p.get_max_vie())
	_nommer(f)


# ================================================================ guards
## The AI of a guard: it attacks who comes near its lair, does not run after
## them across the map, and walks around the building otherwise
static func ia_garde(S: GameSimulation, p: VendettaCharacter) -> void:
	if not p.alive:
		return
	var c: VendettaBuilding = S.castles[p.fief_id]
	var centre: Vector2 = _centre(c)
	var ile: bool = S.fiefs[p.fief_id].ile >= 0
	var loin: bool = centre.distance_to(Vector2(p.x, p.y)) > (Iles.rayon_laisse(S, S.fiefs[p.fief_id]) if ile else RAYON_LAISSE)
	if loin:
		if p.action != 1:
			_ronde(S, c, p)
		return
	if p.is_in_combat():
		return
	var cible: int = -1
	var distance: float = Nuit.vue(S, p, RAYON_GARDE)
	for q in S.characters:
		if q.team_id == p.team_id:
			continue
		var d: float = centre.distance_to(Vector2(q.x, q.y))
		if d < distance and q.is_attackable() and not _monstre(S, q) and (not ile or Iles.intrus(S, S.fiefs[p.fief_id], q)):
			distance = d
			cible = q.id
	if cible >= 0:
		p.attaquer_perso(cible)
	elif p.is_inactif() and VB.rnd() < CHANCE_RONDE:
		_ronde(S, c, p)


## Lairs, islands and world events leave each other alone
static func _monstre(S: GameSimulation, q: VendettaCharacter) -> bool:
	return q.fief_id >= 0 and q.fief_id < S.fiefs.size() and S.fiefs[q.fief_id].repaire


static func _ronde(S: GameSimulation, c: VendettaBuilding, p: VendettaCharacter) -> void:
	var v: Vector2i = _point_ronde(S, c, p)
	p.aller_a(v.x, v.y, true)


## True when the AI of `p` must not go looking for this lair's people: the
## kingdoms fight each other. A guard who attacks them is still fought back;
## the player and every soldier under orders choose their targets freely.
## The attackers of a world event are everybody's enemies, but nobody swims to a kraken.
static func ignore(S: GameSimulation, p: VendettaCharacter, fief_cible: int) -> bool:
	if p.is_ai and p.is_summon and fief_cible >= 0 and fief_cible < S.fiefs.size() and (S.fiefs[fief_cible].ile >= 0 or S.fiefs[fief_cible].animaux >= 0):
		return not Iles.combattant(S, p)   # a computer mage's creatures neither
	if p.is_ai and fief_cible >= 0 and Strategie.treve(S, p.fief_id, fief_cible):
		return true
	return p.is_ai and not p.is_summon and fief_cible >= 0 and fief_cible < S.fiefs.size() \
		and S.fiefs[fief_cible].repaire and (not S.fiefs[fief_cible].horde or EvenementsMonde.en_cours(S) == EvenementsMonde.KRAKEN)


# ================================================================ fall
static func _tomber(S: GameSimulation, f: Fief, c: VendettaBuilding) -> void:
	f.repaire_vaincu = true
	f.repaire_retour = S.duree_partie + int(RETOUR * S.speed_hz)
	if c == null:
		return
	if c.is_visible():
		S.activer_effet(int(GameDB.global_effects.get("castle_destroy", -1)), c.x, c.y, c.width, c.height)
		c.set_vie(0.0)
	var centre: Vector2 = _centre(c)
	Primes.repaire_tombe(S, centre)
	var it: int = S.tresor_creer(int(centre.x) - S.AFF_TRESOR_W / 2, int(centre.y) - S.AFF_TRESOR_H / 2)
	_remplir_tresor(S.treasures[it], f.repaire_niveau)
	# the boss's epic object lies where it died, in the hoard if it still lives
	var epiques: Array[int] = []
	for _i in range(nombre_epiques(f.repaire_niveau, VB.rnd())):
		var e: int = Epiques.au_hasard(epiques)
		if e >= 0:
			epiques.append(e)
	var chef: VendettaCharacter = S.get_character(f.repaire_chef)
	if not epiques.is_empty() and chef != null and not chef.alive:
		it = S.tresor_creer(int(chef.x + chef.width / 2.0) - S.AFF_TRESOR_W / 2, int(chef.y + chef.height) - S.AFF_TRESOR_H)
	if not epiques.is_empty():
		for e in epiques:
			S.treasures[it].ajouter_objet(e)
		S.tresors_verifier(it)
		S.emit_log(("Epic loot: %s" if GameDB.lang_idx == 1 else "Butin épique : %s") % ", ".join(epiques.map(func(e: int) -> String: return str(VB.of(e, "name", "")))))
	S.emit_log(("The lair has fallen: %s" if GameDB.lang_idx == 1 else "Le repaire est tombé : %s") % f.name)


## How many epic objects a boss drops: 1, and from level 6 (20 minutes at the
## very least) maybe 2, from level 8 always 2 and maybe 3. hasard: 0..1
static func nombre_epiques(niveau: int, hasard: float) -> int:
	if niveau >= 8:
		return 3 if hasard < 0.5 else 2
	if niveau >= 6:
		return 2 if hasard < 0.5 else 1
	return 1


## The hoard: gold, and objects whose price follows the level
static func _remplir_tresor(t: Treasure, niveau: int) -> void:
	t.set_argent(niveau * 250.0 + VB.rnd() * niveau * 150.0)
	for _i in range(1 + niveau / 2):
		var o: int = objet_de_butin(niveau)
		if o >= 0:
			t.ajouter_objet(o)


## An object whose price follows the level, -1: none
static func objet_de_butin(niveau: int) -> int:
	var choix: Array[int] = []
	for k in range(GameDB.objects.size()):
		var prix: float = float(VB.of(k, "sell_price", 0))
		if prix >= niveau * 40.0 and prix <= 150.0 + niveau * 250.0 and not bool(VB.of(k, "secret", false)) \
				and not bool(VB.of(k, "unique", false)) and not bool(VB.of(k, "inseparable", false)):
			choix.append(k)
	return -1 if choix.is_empty() else choix[mini(int(VB.rnd() * choix.size()), choix.size() - 1)]


## Creatures are drawn much larger than the box they fight with: pointing at the
## image must find them too
static func touche_image(S: GameSimulation, q: VendettaCharacter, x: int, y: int, l: int, h: int) -> bool:
	if l > 1 or h > 1 or q.is_projectile:   # a house looking for its place
		return false
	var f: Fief = RepairesMZ.fief_de(S, q)
	var image: String = RepairesMZ.image(f, q) if f != null else ""
	if image == "":
		image = GrimoireRendu.image(q)
	if image == "":
		image = FauneRendu.image(S, q)
		if image.ends_with("Caravane"):
			return FauneRendu.cadre_convoi(q, Vector2(q.x, q.y)).has_point(Vector2(x, y))
	if image == "":
		var r: Dictionary = VB.race(q.race_idx)
		if int(r.get("appearance_categories", 0)) > 0 or q.race_sprite_file == "":
			return false
		image = "Persos/%s/%s" % [str(r.get("appearance_path_f" if q.female else "appearance_path_m", "")).replace("\\", "/"), q.race_sprite_file]
	var t: Vector2 = AppearanceComposer.taille_image(image) * Vector2(0.7, 0.85)   # without the empty edges
	return Rect2(q.x + q.width * 0.5 - t.x * 0.5, q.y + q.height - t.y, t.x, t.y).intersects(Rect2(x, y, maxi(l, 1), maxi(h, 1)))
