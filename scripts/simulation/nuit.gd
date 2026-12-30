class_name Nuit
extends RefCounted
## What the night changes (not in the VB game), in the custom worlds, those with
## world events: the undead hit harder, everybody else sees less far, and the
## villagers stop working. They spend the evening in a tavern when they can pay,
## then sleep at home. The fighters (IA scripts in ChangerMode_2) keep watch.
## Nothing to save: all of it follows from the hour.

const RACES_MORTES: Array[int] = [10, 22, 23, 24, 25, 26]   # shadow, skeleton, zombie, ghost, spectre, vampire
const COEF_ATTAQUE: float = 1.25       # the undead's attack
const COEF_VUE: float = 0.6
const VUE_HEROS: float = 640.0         # px, by day; the night draws the dark beyond
const CHANCE_BOIRE: float = 0.25       # a beer, each time the AI thinks (every 5 s or so)
const PRIX_SOIREE: int = 150           # gold: a few beers; with less, they stay at home


static func active(S: GameSimulation) -> bool:
	return not S.evenement.is_empty() and EvenementsMonde.est_nuit(S)


static func est_mort_vivant(p: VendettaCharacter) -> bool:
	return RACES_MORTES.has(p.race_idx)


static func coef_attaque(S: GameSimulation, p: VendettaCharacter) -> float:
	return COEF_ATTAQUE if est_mort_vivant(p) and active(S) else 1.0


## How far p sees, for a distance by day
static func vue(S: GameSimulation, p: VendettaCharacter, distance: float) -> float:
	return distance * COEF_VUE if active(S) and not est_mort_vivant(p) else distance


## 0 by day, 1 in the night, in between for half an hour around dusk and dawn (display)
static func obscurite(S: GameSimulation) -> float:
	if S.evenement.is_empty():
		return 0.0
	var h: float = S.heures + S.minutes / 60.0
	if h < 12.0:
		h += 24.0
	return clampf(minf(h - (EvenementsMonde.NUIT_DEBUT - 0.5), EvenementsMonde.NUIT_FIN + 24.5 - h), 0.0, 1.0)


## Who spends the evening out. soir: number of evenings since the start.
static func sort_ce_soir(p: VendettaCharacter, soir: int, pauvre: bool) -> bool:
	# TODO(you): what makes a villager go to the tavern (money, morale, habits...)
	if pauvre:
		return false
	return p.get_moral() < p.get_max_moral() * 0.6 or (p.id + soir) % 2 == 0


# ================================================================ villagers
## True when the night decides for this villager, false: its usual AI
static func ia(S: GameSimulation, p: VendettaCharacter) -> bool:
	if not active(S) or not p.ai_pacific or p.is_summon or p.emperor or S.nopersos.has(p.id) or p.is_in_combat():
		return false
	var h: VendettaBuilding = S.houses[p.id]
	if not h.built or h.hp < h.max_hp:
		return false   # a home to build or repair first
	p.recuperer_auto_vie()
	p.recuperer_auto_energie()
	p.recuperer_auto_magie()
	p.recuperer_auto_moral()
	if p.action in [102, 500, 600]:
		return true    # finishes what is on the workbench
	if S.heures >= EvenementsMonde.NUIT_DEBUT:
		if p.in_other_house and est_taverne(S, p.target_house_id):
			if VB.rnd() < CHANCE_BOIRE and p.get_argent() >= PRIX_SOIREE / 2.0:
				_boire(p, S.houses[p.target_house_id])
			return true
		if p.action == 201 and est_taverne(S, p.target_house_id):
			return true
		if sort_ce_soir(p, _soir(S), p.get_argent() < PRIX_SOIREE):
			var t: int = taverne(S, p)
			if t >= 0:
				S.ai.ia_aller_maison(p.id, t)
				return true
	if not p.in_own_house and p.action != 101:
		S.ai.ia_rentrer_maison(p.id)
	return true


static func _soir(S: GameSimulation) -> int:
	return int(S.duree_partie * float(GameSimulation.cfg_temps.get("vitesse", 0.08)) / 1440.0)


## A shop whose goods raise the morale
static func est_taverne(S: GameSimulation, i: int) -> bool:
	if i < 0 or i >= S.houses.size():
		return false
	var h: VendettaBuilding = S.houses[i]
	return h.built and h.is_visible() and h.is_shop and float(VB.res(h._res_fab()).get("gain_morale", 0.0)) > 0.0


## The nearest tavern of p's kingdom, -1: none; without beer there is still company. Its owner stays at home.
static func taverne(S: GameSimulation, p: VendettaCharacter) -> int:
	var choix: int = -1
	var distance: float = INF
	if est_taverne(S, p.id):
		return -1
	for i in range(S.houses.size()):
		if S.characters[i].fief_id == p.fief_id and est_taverne(S, i):
			var d: float = Vector2(p.x, p.y).distance_to(Vector2(S.houses[i].x, S.houses[i].y))
			if d < distance:
				distance = d
				choix = i
	return choix


static func _boire(p: VendettaCharacter, h: VendettaBuilding) -> void:
	var avant: float = h.get_stock()
	h.acheter(1.0, p)
	if h.get_stock() < avant:
		p.manger_ressources(h._res_fab())


## House index -> how many people are inside (display: the lit windows)
static func occupants(S: GameSimulation) -> Dictionary:
	var n: Dictionary = {}
	for p in S.characters:
		if p.alive and not p.is_summon and not p.is_projectile and (p.in_own_house or p.in_other_house):
			var i: int = p.id if p.in_own_house else p.target_house_id
			n[i] = int(n.get(i, 0)) + 1
	return n
