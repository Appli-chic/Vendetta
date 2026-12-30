class_name Raids
extends RefCounted
## The kingdoms' expeditions against the monster lairs (see Repaires), allies
## and enemies of the player alike. A kingdom compares its people with a lair
## and is wrong about it: overconfident it sends too few of them, who get
## killed; well judged, or lucky, it wins and brings the hoard home.
## The state is in Fief (raid_*), so saves and network play follow.

const RASSEMBLEMENT: int = 0     # raid_phase: meet out of the guards' sight
const ASSAUT: int = 1
const BUTIN: int = 2             # the lair fell: fetch the hoard

const INTERVALLE: float = 360.0          # s: a kingdom thinks of a raid every so often, on average
const DEBUT: float = 180.0               # s: none before
const ERREUR_JUGEMENT: float = 2.0       # it believes itself up to 2 times stronger, or weaker
const CONFIANCE: float = 1.1             # strength ratio it wants (as it sees it)
const PART_MAX: float = 0.5              # of its living people
const MEMBRES_MIN: int = 3
const PERTES_RETRAITE: float = 0.7       # part of the expedition lost: the others flee
const DISTANCE_RASSEMBLEMENT: float = 520.0
const DUREE_MARCHE: float = 240.0        # s
const DUREE_ASSAUT: float = 180.0
const DUREE_BUTIN: float = 60.0


# ================================================================ decision
## Every 10 ticks, with the lairs
static func actualiser(S: GameSimulation) -> void:
	var secondes: float = 10.0 / maxf(1.0, S.speed_hz)
	for f in S.fiefs:
		if f.repaire:
			continue
		# a human emperor decides for their own people
		if f.raid_cible < 0 and f.emperor_id >= 0 and S.characters[f.emperor_id].joueur > 0:
			continue
		if f.raid_cible >= 0:
			_suivre(S, f)
		elif S.duree_partie > DEBUT * S.speed_hz and not Strategie.en_guerre(f) and VB.rnd() < secondes / INTERVALLE:
			envisager(S, f, exp((VB.rnd() * 2.0 - 1.0) * log(ERREUR_JUGEMENT)))


## jugement: how many times stronger than it is the kingdom believes itself.
## True when an expedition leaves.
static func envisager(S: GameSimulation, f: Fief, jugement: float) -> bool:
	var cible: Fief = _repaire_proche(S, f)
	if cible == null:
		return false
	var dispo: Array[VendettaCharacter] = []
	for p in S.characters:
		if p.fief_id == f.id and _peut_partir(p) and not Strategie.membre(S, p):
			dispo.append(p)
	dispo.sort_custom(func(a: VendettaCharacter, b: VendettaCharacter) -> bool:
		var fa: float = force([a])
		var fb: float = force([b])
		return a.id < b.id if fa == fb else fa > fb)
	var adverse: float = force(Repaires._membres(S, cible))
	var groupe: Array[VendettaCharacter] = []
	for p in dispo:
		if groupe.size() >= maxi(MEMBRES_MIN, int(dispo.size() * PART_MAX)):
			break
		groupe.append(p)
		if groupe.size() >= MEMBRES_MIN and force(groupe) * jugement >= adverse * CONFIANCE:
			_partir(S, f, cible, groupe)
			return true
	return false   # not enough people, as it sees it


## Pacific people too: a kingdom of craftsmen sends its militia
static func _peut_partir(p: VendettaCharacter) -> bool:
	return p.is_ai and p.alive and p.joueur == 0 and not p.is_summon and not p.is_projectile and not p.emperor \
		and not p.immobile and not p.is_in_combat() and not Caravanes._engages.has(p.id) and not Eclaireurs.est(VB.sim, p)


## Fighting strength of a group: what it can take times what it deals
static func force(groupe: Array) -> float:
	var tient: float = 0.0
	var frappe: float = 0.0
	for p in groupe:
		if p.alive:
			tient += p.get_vie() + p.get_max_defense()
			frappe += p.get_max_attaque()
	return sqrt(tient * frappe)


## The nearest standing lair it knows of and nobody is attacking
static func _repaire_proche(S: GameSimulation, f: Fief) -> Fief:
	var c: VendettaBuilding = S.get_castle(f.id)
	if c == null or not c.is_visible():
		return null
	var res: Fief = null
	var distance: float = INF
	for r in S.fiefs:
		if not r.repaire or r.repaire_vaincu or Iles.sur(S.world, Repaires._centre(S.castles[r.id])) or not Brouillard.sait_batiment(S, f.id, S.castles[r.id]) or S.fiefs.any(func(x: Fief) -> bool: return x.raid_cible == r.id):
			continue
		var d: float = Repaires._centre(c).distance_to(Repaires._centre(S.castles[r.id]))
		if d < distance:
			distance = d
			res = r
	return res


static func _partir(S: GameSimulation, f: Fief, cible: Fief, groupe: Array[VendettaCharacter]) -> void:
	f.raid_cible = cible.id
	f.raid_membres.clear()
	for p in groupe:
		f.raid_membres.append(p.id)
	f.raid_effectif = groupe.size()
	_phase(S, f, RASSEMBLEMENT, DUREE_MARCHE)
	# on the way from its castle, where the ground can be walked
	var but: Vector2 = Repaires._centre(S.castles[cible.id])
	var angle: float = (Repaires._centre(S.castles[f.id]) - but).angle()
	f.raid_x = int(but.x)
	f.raid_y = int(but.y)
	for k in range(16):
		var a: float = angle + (0.2 * float((k + 1) / 2)) * (1.0 if k % 2 == 0 else -1.0)
		var v: Vector2 = but + Vector2.from_angle(a) * DISTANCE_RASSEMBLEMENT
		if S.world.constructible(int(v.x) - 48, int(v.y) - 48, 96, 96):
			f.raid_x = int(v.x)
			f.raid_y = int(v.y)
			break
	_annoncer(S, f, cible, "%s (%d) marchent sur le repaire : %s", "%s (%d) march on the lair: %s")


static func _phase(S: GameSimulation, f: Fief, phase: int, duree: float) -> void:
	f.raid_phase = phase
	f.raid_fin = S.duree_partie + int(duree * S.speed_hz)


# ================================================================ course of a raid
static func _suivre(S: GameSimulation, f: Fief) -> void:
	var cible: Fief = S.fiefs[f.raid_cible]
	# the dead leave the expedition: they come back to life at home
	for i in range(f.raid_membres.size() - 1, -1, -1):
		var p: VendettaCharacter = S.get_character(f.raid_membres[i])
		if p == null or not p.alive or not p.is_ai or p.fief_id != f.id:
			f.raid_membres.remove_at(i)
	var vivants: int = f.raid_membres.size()
	if f.raid_phase != BUTIN and cible.repaire_vaincu:
		if vivants > 0:
			_annoncer(S, f, cible, "%s (%d) ont vaincu le repaire : %s", "%s (%d) defeated the lair: %s")
		_phase(S, f, BUTIN, DUREE_BUTIN)
	if vivants == 0 or (f.raid_phase == ASSAUT and vivants <= roundi(f.raid_effectif * (1.0 - PERTES_RETRAITE))):
		if f.raid_phase != BUTIN:
			_annoncer(S, f, cible, "%s (%d survivants) ont échoué devant le repaire : %s", "%s (%d survivors) failed against the lair: %s")
		_finir(S, f)
	elif f.raid_phase == RASSEMBLEMENT:
		var la: int = 0
		for i in f.raid_membres:
			var p: VendettaCharacter = S.characters[i]
			if Vector2(p.x, p.y).distance_to(Vector2(f.raid_x, f.raid_y)) < 140.0:
				la += 1
		if la >= vivants * 0.85 or S.duree_partie >= f.raid_fin:
			_phase(S, f, ASSAUT, DUREE_ASSAUT)
	elif S.duree_partie >= f.raid_fin or (f.raid_phase == BUTIN and _butin(S, cible) < 0):
		_finir(S, f)


## Everyone goes back to their life
static func _finir(S: GameSimulation, f: Fief) -> void:
	var membres: Array[int] = f.raid_membres.duplicate()
	f.raid_cible = -1
	f.raid_membres.clear()
	for i in membres:
		if S.characters[i].alive:
			S.ai.ia_rentrer_chateau(i, false)


## The AI of a member, in place of its trade. False: not in an expedition.
static func ia_membre(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.fief_id < 0 or p.fief_id >= S.fiefs.size():
		return false
	var f: Fief = S.fiefs[p.fief_id]
	if f.raid_cible < 0 or not p.alive or not f.raid_membres.has(p.id):
		return false
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	p.recuperer_auto_moral()
	if p.is_in_combat():
		return true
	var cible: Fief = S.fiefs[f.raid_cible]
	match f.raid_phase:
		RASSEMBLEMENT:
			# each its place round the meeting point
			var v: Vector2 = Vector2(f.raid_x, f.raid_y) + Vector2.from_angle(p.id * 2.4) * float(20 + p.id % 4 * 16)
			if p.action != 1 or absi(p.dir_x - int(v.x)) > 2 or absi(p.dir_y - int(v.y)) > 2:
				if Vector2(p.x, p.y).distance_to(v) > 24.0:
					p.aller_a(int(v.x), int(v.y), true)
		ASSAUT:
			var ennemi: int = -1
			var distance: float = INF
			for q in Repaires._membres(S, cible):
				if q.is_attackable():
					var d: float = Vector2(p.x, p.y).distance_to(Vector2(q.x, q.y))
					if d < distance:
						distance = d
						ennemi = q.id
			if ennemi >= 0:
				p.attaquer_perso(ennemi)
			elif S.castles[cible.id].is_visible():
				p.attaquer_chateau(cible.id)
		BUTIN:
			var t: int = _butin(S, cible)
			if t >= 0 and p.id == f.raid_membres[0] and p.action != 204:
				S.ai.ia_aller_tresor(p.id, t)
	return true


## The hoard left by a fallen lair, -1 once taken
static func _butin(S: GameSimulation, cible: Fief) -> int:
	var centre: Vector2 = Repaires._centre(S.castles[cible.id])
	for i in range(S.treasures.size()):
		var d: float = centre.distance_to(Vector2(S.treasures[i].x, S.treasures[i].y))
		if d < 120.0 or (d < 700.0 and Epiques.dans(S.treasures[i])):
			return i
	return -1


## "Humains 2" when several kingdoms share a name, as in the list of nations
static func nom(S: GameSimulation, f: Fief) -> String:
	if S.fiefs.filter(func(x: Fief) -> bool: return x.name == f.name).size() > 1:
		return "%s %d" % [f.name, f.id + 1]
	return f.name


static func _annoncer(S: GameSimulation, f: Fief, cible: Fief, fr: String, en: String) -> void:
	S.emit_log((en if GameDB.lang_idx == 1 else fr) % [nom(S, f), f.raid_membres.size(), cible.name])
