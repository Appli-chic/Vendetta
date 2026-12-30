class_name Tactique
extends RefCounted
## How the people of the kingdoms fight (not in the VB game), in the worlds
## with events. Once a second, over the scripts of their trades:
##   they compare the forces around them, and run home when all is lost;
##   they strike the same enemy together, the wounded or the dangerous first;
##   those who shoot keep out of reach;
##   the neighbours come and help whoever, or whatever, is attacked.
## What it remembers (S.tactique) lasts a few seconds: nothing is saved.

const CASE: float = 320.0              # px: a square of the grid
const VUE: float = 320.0               # px: the fight they take into account
const SPECTATEUR: float = 0.35         # x the strength of those near who are not fighting

# ---- Running away
const PERDU: float = 0.4               # ours / theirs: hopeless
const MAL_ENGAGE: float = 0.8          # ... and already hurt
const BLESSE: float = 0.55             # part of the life
const MOURANT: float = 0.25
const DUREE_FUITE: float = 14.0        # s at most
const GUERI: float = 0.7               # may go out again

# ---- Whom to strike
const PORTEE_CIBLE: float = 260.0      # px
const TROP_SUR_UN: int = 5
const GAIN_CHANGER: float = 1.35       # another target must be that much better

# ---- Shooters
const TROP_PRES: float = 90.0          # px
const RECUL: float = 130.0
const TIREUR: float = 120.0            # range from which one is a shooter
const PAUSE_RECUL: float = 4.0         # s between two steps back

# ---- Helping
const AIDE: float = 560.0              # px
const AIDE_CHATEAU: float = 1200.0
const RENFORTS: Array[float] = [0.0, 1.3, 1.7]   # x the strength of the attackers, per level
const ARMEE: int = 4                   # so many attackers: the defenders gather first
const RALLIEMENT: float = 330.0        # px from the attackers, towards the castle
const RAYON_RALLIEMENT: float = 170.0
const ATTENTE: float = 14.0            # s at most before they charge
const DESESPERE: float = 0.45          # everybody together would not do it


# ================================================================ who
## A person of a kingdom led by the computer, heroes in auto mode included.
## 0: as in the VB game
static func niveau(S: GameSimulation, p: VendettaCharacter) -> int:
	if S.evenement.is_empty() or not p.is_ai or p.is_summon or p.is_projectile or p.fief_id < 0 or p.fief_id >= S.fiefs.size() or p.immobile:
		return 0
	return Strategie.niveau(S, S.fiefs[p.fief_id])


static func fuit(S: GameSimulation, p: VendettaCharacter) -> bool:
	return S.tactique.get("fuite", {}).has(p.id)


static func _pied(p: VendettaCharacter) -> Vector2:
	return Vector2(p.x + p.width * 0.5, p.y + p.height)


## Led by somebody else: caravans, raids and expeditions have their own rules for giving up
static func _en_mission(S: GameSimulation, p: VendettaCharacter) -> bool:
	return Caravanes._engages.has(p.id) or S.fiefs[p.fief_id].raid_membres.has(p.id) or Strategie.membre(S, p)


# ================================================================ the state of the fights
## The people outside, by squares; how many strike each one; who attacks which kingdom
static func _observer(S: GameSimulation) -> void:
	var grille: Dictionary = {}
	var frappes: Dictionary = {}
	var assauts: Dictionary = {}   # fief -> the aggressors
	for p in S.characters:
		if not p.is_attackable():
			continue
		var c := Vector2i((Vector2(p.x, p.y) / CASE).floor())
		if grille.has(c):
			grille[c].append(p)
		else:
			grille[c] = [p]
		var qui: int = -1
		match p.action:
			300:
				frappes[p.target_char_id] = int(frappes.get(p.target_char_id, 0)) + 1
				var t: VendettaCharacter = S.get_character(p.target_char_id)
				if t != null and t.team_id != p.team_id:
					qui = t.fief_id
			301:
				var t: VendettaCharacter = S.get_character(p.target_house_id)
				if t != null and t.team_id != p.team_id:
					qui = t.fief_id
			302:
				if p.target_castle_id >= 0 and p.target_castle_id < S.fiefs.size() and S.fiefs[p.target_castle_id].team_id != p.team_id:
					qui = p.target_castle_id
		if qui >= 0 and not S.fiefs[qui].repaire and p.fief_id != qui:
			if assauts.has(qui):
				assauts[qui].append(p)
			else:
				assauts[qui] = [p]
	S.tactique["grille"] = grille
	S.tactique["frappes"] = frappes
	S.tactique["assauts"] = assauts


static func _autour(S: GameSimulation, v: Vector2, rayon: float) -> Array[VendettaCharacter]:
	var out: Array[VendettaCharacter] = []
	var grille: Dictionary = S.tactique.get("grille", {})
	var a := Vector2i(((v - Vector2(rayon, rayon)) / CASE).floor())
	var b := Vector2i(((v + Vector2(rayon, rayon)) / CASE).floor())
	for cy in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			for p: VendettaCharacter in grille.get(Vector2i(cx, cy), []):
				if p.is_attackable() and v.distance_squared_to(Vector2(p.x, p.y)) < rayon * rayon:
					out.append(p)
	return out


## Ours against theirs around a place, 1: even. Those who do not fight count for less;
## animals which mind their own business and people under a truce, for nothing
static func rapport(S: GameSimulation, p: VendettaCharacter, v: Vector2) -> float:
	var tient := Vector2.ZERO    # x: ours, y: theirs
	var frappe := Vector2.ZERO
	var moi: bool = false
	for q in _autour(S, v, VUE):
		var part: float = 1.0 if q.is_in_combat() else SPECTATEUR
		var tq: float = (q.get_vie() + q.get_max_defense()) * part
		var fq: float = q.get_max_attaque() * part
		if q.team_id == p.team_id:
			if q == p:
				moi = true
				tq /= part
				fq /= part
			tient.x += tq
			frappe.x += fq
		elif q.is_in_combat() or not (S.fiefs[q.fief_id].animaux >= 0 or Strategie.treve(S, p.fief_id, q.fief_id)):
			tient.y += tq
			frappe.y += fq
	if not moi:
		tient.x += p.get_vie() + p.get_max_defense()
		frappe.x += p.get_max_attaque()
	var eux: float = sqrt(tient.y * frappe.y)
	return 99.0 if eux <= 0.0 else sqrt(tient.x * frappe.x) / eux


## Would p attack somebody, or something, there of its own will?
static func ose(S: GameSimulation, p: VendettaCharacter, v: Vector2) -> bool:
	return niveau(S, p) == 0 or not S.tactique.has("grille") or (not fuit(S, p) and p.get_vie() > p.get_max_vie() * BLESSE and rapport(S, p, v) >= 1.0)


# ================================================================ once a second
static func actualiser(S: GameSimulation) -> void:
	if S.evenement.is_empty():
		return
	_observer(S)
	var fuite: Dictionary = S.tactique.get_or_add("fuite", {})
	var recul: Dictionary = S.tactique.get_or_add("recul", {})
	var frappes: Dictionary = S.tactique["frappes"]
	for i: int in fuite.keys():
		var p: VendettaCharacter = S.get_character(i)
		if p == null or not p.alive or niveau(S, p) == 0 or S.duree_partie >= int(fuite[i]) or (not p.is_visible() and p.get_vie() >= p.get_max_vie() * GUERI):
			fuite.erase(i)
	for i: int in recul.keys():
		if S.duree_partie >= int(recul[i]):
			recul.erase(i)
	for p in S.characters:
		if not p.alive or fuite.has(p.id) or not (p.is_in_combat() or frappes.has(p.id)) or not p.is_attackable() or niveau(S, p) == 0:
			continue
		if _en_mission(S, p):
			continue
		if _doit_fuir(S, p):
			_fuir(S, p)
		elif p.action == 300:
			_combattre(S, p)
	var assauts: Dictionary = S.tactique["assauts"]
	var rallies: Dictionary = S.tactique.get_or_add("rallies", {})   # fief -> since when its people gather
	for f: int in rallies.keys():
		if not assauts.has(f):
			rallies.erase(f)
	for f: int in assauts:
		if Strategie.niveau(S, S.fiefs[f]) > 0:
			_secourir(S, S.fiefs[f], assauts[f])


## The AI of a character on the run, in place of its trade. False: nothing special.
static func ia(S: GameSimulation, p: VendettaCharacter) -> bool:
	if not fuit(S, p):
		return false
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	if p.is_visible() and not p.action in [101, 202]:
		_abri(S, p)
	return true


static func _doit_fuir(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.ai_reckless or p.kamikaze:
		return false
	var vie: float = p.get_vie() / maxf(1.0, p.get_max_vie())
	if vie > 0.9:
		return false   # nobody has laid a hand on it yet
	var t: VendettaCharacter = S.get_character(p.target_char_id) if p.action == 300 else null
	if t != null and t.is_attackable() and t.get_vie() + t.get_defense() < p.get_attaque() * 0.6:
		return false   # one more blow
	var r: float = rapport(S, p, Vector2(p.x, p.y))
	return r < PERDU or (vie < BLESSE and r < MAL_ENGAGE) or (vie < MOURANT and r < 2.0)


static func _fuir(S: GameSimulation, p: VendettaCharacter) -> void:
	S.tactique["fuite"][p.id] = S.duree_partie + int(DUREE_FUITE * S.speed_hz)
	_abri(S, p)


## The nearest of its house and its castle; without any, away from the enemies
static func _abri(S: GameSimulation, p: VendettaCharacter) -> void:
	var ici := Vector2(p.x, p.y)
	var h: VendettaBuilding = S.houses[p.id] if p.id < S.houses.size() else null
	var c: VendettaBuilding = S.get_castle(p.fief_id)
	var dh: float = ici.distance_to(Vector2(h.x, h.y)) if h != null and h.built and h.is_visible() else INF
	var dc: float = ici.distance_to(Vector2(c.x, c.y)) if c != null and c.is_visible() else INF
	if dh == INF and dc == INF:
		var loin := Vector2.ZERO
		for q in _autour(S, ici, VUE):
			if q.team_id != p.team_id:
				loin += (ici - Vector2(q.x, q.y)).normalized()
		var v: Vector2 = ici + (loin.normalized() if loin != Vector2.ZERO else Vector2.RIGHT) * VUE
		p.aller_a(int(v.x), int(v.y), true)
	elif dh < dc:
		p.rentrer_maison(h)
	else:
		p.rentrer_chateau(c)


# ================================================================ whom to strike, from where
## What is worth striking first: near, nearly dead, already struck by others, dangerous
static func note(S: GameSimulation, p: VendettaCharacter, q: VendettaCharacter) -> float:
	var n: int = int(S.tactique["frappes"].get(q.id, 0)) - (1 if p.target_char_id == q.id and p.action == 300 else 0)
	var v: float = (q.get_max_attaque() + 10.0) / (q.get_vie() + q.get_defense() + 15.0)
	v *= 0.4 if n >= TROP_SUR_UN else 1.0 + 0.25 * n
	return v / (1.0 + _pied(p).distance_to(_pied(q)) / 160.0)


static func _combattre(S: GameSimulation, p: VendettaCharacter) -> void:
	var t: VendettaCharacter = S.get_character(p.target_char_id)
	if t == null or not t.is_attackable() or t.team_id == p.team_id or Faune.est(S, t) or Caravanes.est(S, t):
		return   # hunting; the caravans have their own fights
	var pres: Array[VendettaCharacter] = _autour(S, Vector2(p.x, p.y), PORTEE_CIBLE)
	if p.get_portee_attaque() >= TIREUR:
		_reculer(S, p, pres)
		if p.action != 300:
			return
	var mieux: VendettaCharacter = t
	var max_: float = note(S, p, t) * GAIN_CHANGER
	for q in pres:
		if q.team_id != p.team_id and q != t and q.is_in_combat() and not Repaires.ignore(S, p, q.fief_id):
			var n: float = note(S, p, q)
			if n > max_:
				max_ = n
				mieux = q
	if mieux != t:
		p.attaquer_perso(mieux.id)
		var frappes: Dictionary = S.tactique["frappes"]
		frappes[t.id] = int(frappes.get(t.id, 1)) - 1
		frappes[mieux.id] = int(frappes.get(mieux.id, 0)) + 1


## A shooter with somebody on its heels steps back, if there is somebody to hold the enemy
static func _reculer(S: GameSimulation, p: VendettaCharacter, pres: Array[VendettaCharacter]) -> void:
	if S.tactique["recul"].has(p.id):
		return
	var ici: Vector2 = _pied(p)
	var loin := Vector2.ZERO
	var amis: int = 0
	for q in pres:
		if q.team_id == p.team_id:
			amis += 1 if q != p and q.is_in_combat() and q.get_portee_attaque() < TIREUR else 0
		elif q.is_in_combat() and ici.distance_to(_pied(q)) < TROP_PRES:
			loin += (ici - _pied(q)).normalized()
	if loin == Vector2.ZERO or amis == 0:
		return
	var v: Vector2 = Vector2(p.x, p.y) + loin.normalized() * RECUL
	if S.world.constructible(int(v.x), int(v.y), p.width, p.height):
		S.tactique["recul"][p.id] = S.duree_partie + int(PAUSE_RECUL * S.speed_hz)
		p.aller_a(int(v.x), int(v.y), true)


# ================================================================ help
## Those near enough go, the nearest first, until they are strong enough
static func _secourir(S: GameSimulation, f: Fief, agresseurs: Array) -> void:
	var mur: bool = agresseurs.any(func(q: VendettaCharacter) -> bool: return q.action == 302)
	var hommes: Array = agresseurs.filter(func(q: VendettaCharacter) -> bool: return not Caravanes.est(S, q) and not Caravanes._engages.has(q.id))
	if hommes.is_empty():
		return
	var armee: bool = hommes.size() >= ARMEE
	var portee: float = AIDE_CHATEAU if mur or armee else AIDE
	var libres: Array = []         # [distance, character, target]
	var engages: Array = []
	for p in S.characters:
		if p.fief_id != f.id or not p.alive or p.unattackable or niveau(S, p) == 0:
			continue
		if p.action == 300 and hommes.any(func(q: VendettaCharacter) -> bool: return q.id == p.target_char_id):
			engages.append(p)
			continue
		if p.is_in_combat() or p.action in [102, 500, 600] or fuit(S, p) or p.get_vie() < p.get_max_vie() * BLESSE or _en_mission(S, p):
			continue
		var distance: float = portee
		var cible: VendettaCharacter = null
		for q: VendettaCharacter in hommes:
			var d: float = Vector2(p.x, p.y).distance_to(Vector2(q.x, q.y))
			if d < distance:
				distance = d
				cible = q
		if cible != null:
			libres.append([distance, p, cible])
	if libres.is_empty():
		return
	var voulue: float = Raids.force(hommes) * RENFORTS[clampi(Strategie.niveau(S, f), 0, 2)]
	if Raids.force(engages + libres.map(func(l: Array) -> VendettaCharacter: return l[1])) < voulue * DESESPERE:
		return   # they would only die one after the other
	libres.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1].id < b[1].id))
	var partants: Array = []
	var prets: Array = engages.duplicate()
	var rallie := Vector2.ZERO
	if armee:
		var c: VendettaBuilding = S.get_castle(f.id)
		for q: VendettaCharacter in hommes:
			rallie += Vector2(q.x, q.y) / hommes.size()
		if c != null and c.is_visible():
			var vers: Vector2 = Repaires._centre(c) - rallie
			rallie += vers.normalized() * minf(RALLIEMENT, vers.length())
	for l: Array in libres:
		if Raids.force(engages + partants) >= voulue:
			break
		partants.append(l[1])
		if armee and (Vector2(l[1].x, l[1].y).distance_to(rallie) < RAYON_RALLIEMENT or l[0] < 120.0):
			prets.append(l[1])
	if armee:
		var depuis: int = S.tactique["rallies"].get_or_add(f.id, S.duree_partie)
		if Raids.force(prets) < 0.75 * Raids.force(engages + partants) and S.duree_partie - depuis < int(ATTENTE * S.speed_hz):
			for p: VendettaCharacter in partants:
				var v: Vector2 = rallie + Vector2.from_angle(p.id * 2.4) * (20.0 + p.id % 4 * 22.0)
				if p.action != 1 or Vector2(p.dir_x, p.dir_y).distance_to(v) > 130.0:
					p.aller_a(int(v.x), int(v.y), true)
			return
	for l: Array in libres:
		if partants.has(l[1]):
			l[1].attaquer_perso(l[2].id)
