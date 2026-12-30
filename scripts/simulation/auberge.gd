class_name Auberge
extends RefCounted
## The inn (not in the VB game), in the custom worlds. It cooks meals out of
## meat, bread and beer: whoever eats one is well fed (Peche) and fights better
## for a few minutes. Players also hire mercenaries there, who follow them like
## any soldier until they fall.
## For the AI it is one more workshop with several materials (Alliages).

const AUBERGE: String = "AUBERGE"      # in GameDB.building_id_map
const REPAS: int = 33                  # in GameDB.resources
const IA_AUBERGISTE: String = "Aubergiste.ia"
const VILLAGE_MIN: int = 8             # villagers with a trade, to spare one

const GARDE_MANGER: float = 10.0        # meals an innkeeper of the computer keeps for the guests
const DUREE_REPAS: float = 240.0       # s
const FORCE_REPAS: float = 1.15        # x the blows given, / the blows taken

const MERCENAIRE: int = 1              # VendettaCharacter.compagnon
const LOUP: int = 2
const MERCENAIRES_MAX: int = 2         # for each player
const PRIX: float = 200.0
const PRIX_PAR_AGE: float = 150.0
const VALEUR: float = 0.9              # x the abilities of who hires them, without equipment

## Equipment of a mercenary, per age (in GameDB.objects)
const TENUES: Array[Array] = [
	[13, 11, 10],         # sword, small shield, leather jacket
	[13, 21, 19, 23],     # sword, shield, chain mail, helmet
	[15, 19, 37],         # two-handed sword, chain mail, open helmet
	[104, 107, 23],       # battle axe, hauberk, helmet
	[104, 107, 23, 47],   # ... and steel boots
]


static func est_auberge(type_batiment: int) -> bool:
	return type_batiment >= 0 and type_batiment == int(GameDB.building_id_map.get(AUBERGE, -1))


static func recruter(S: GameSimulation) -> void:
	Chasse.engager_villageois(S, IA_AUBERGISTE, VILLAGE_MIN)


static func dedans(p: VendettaCharacter, h: VendettaBuilding) -> bool:
	return (p.in_own_house and h.id == p.id) or (p.in_other_house and p.target_house_id == h.id)


# ================================================================ meals
## A meal has just been eaten, here or anywhere else
static func rassasier(S: GameSimulation, p: VendettaCharacter) -> void:
	if S != null:
		p.repas_fin = S.duree_partie + int(DUREE_REPAS * S.speed_hz)


## Seconds left, 0: no
static func repas(S: GameSimulation, p: VendettaCharacter) -> float:
	return maxf(0.0, float(p.repas_fin - S.duree_partie) / maxf(1.0, S.speed_hz)) if S != null else 0.0


static func coef(S: GameSimulation, p: VendettaCharacter) -> float:
	return FORCE_REPAS if p != null and p.repas_fin > S.duree_partie else 1.0


static func prix_repas(p: VendettaCharacter, h: VendettaBuilding) -> int:
	return 0 if h.id == p.id else p.prix_marchandee(float(VB.res(REPAS).get("sell_price", 0.0)) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0)))


## An innkeeper of the computer has just cooked: the table before the castle
static func garnir(p: VendettaCharacter, h: VendettaBuilding) -> void:
	if p.joueur > 0 or not p.is_ai or not est_auberge(h.building_type) or h.stock >= GARDE_MANGER:
		return
	h.stock += p.get_ressource(REPAS)
	p.set_ressource(REPAS, 0.0)


## One meal at the table
static func manger(S: GameSimulation, p: VendettaCharacter, h: VendettaBuilding) -> void:
	if not p.alive or not est_auberge(h.building_type) or not h.built or not dedans(p, h) or h.get_stock() < 1.0:
		return
	var prix: int = prix_repas(p, h)
	if p.get_argent() < prix:
		return
	h.stock -= 1.0
	if prix > 0:
		p.set_argent(p.get_argent() - prix)
		h.gold += prix
		S.ajouter_degat(h.x + h.width / 2.0, h.y, prix, 2)
	p.set_ressource(REPAS, p.get_ressource(REPAS) + 1.0)
	p.manger_ressources(REPAS)


# ================================================================ mercenaries
static func compagnons(S: GameSimulation, p: VendettaCharacter, genre: int) -> int:
	return S.characters.reduce(func(n: int, q: VendettaCharacter) -> int:
		return n + int(q.compagnon == genre and q.master_id == p.id and q.alive), 0)


static func prix_mercenaire(S: GameSimulation, p: VendettaCharacter) -> int:
	return p.prix_marchandee(PRIX + PRIX_PAR_AGE * S.fiefs[p.fief_id].age)


## Why nobody can be hired now, "": somebody can
static func refus(S: GameSimulation, p: VendettaCharacter) -> String:
	var en: bool = GameDB.lang_idx == 1
	if compagnons(S, p, MERCENAIRE) >= MERCENAIRES_MAX:
		return "%d mercenaries at most" % MERCENAIRES_MAX if en else "%d mercenaires au plus" % MERCENAIRES_MAX
	if p.get_argent() < prix_mercenaire(S, p):
		return "Not enough gold" if en else "Pas assez d'or"
	return ""


static func engager(S: GameSimulation, p: VendettaCharacter, h: VendettaBuilding) -> void:
	if not p.alive or p.is_summon or not est_auberge(h.building_type) or not h.built or not dedans(p, h) or refus(S, p) != "":
		return
	var prix: int = prix_mercenaire(S, p)
	p.set_argent(p.get_argent() - prix)
	if h.id != p.id:
		h.gold += prix
	var m: VendettaCharacter = compagnon(S, p, p.race_idx, MERCENAIRE, VALEUR, VALEUR)
	for o: int in TENUES[clampi(S.fiefs[p.fief_id].age, 0, TENUES.size() - 1)]:
		m.objet_equiper(o, false)
	m.name = GameDB.get_random_name(m.female)
	_en_forme(m)
	S.sfx_requested.emit("055-Right01.wav")


## Somebody who follows `chef` until death. force, vie: x the abilities of the chief
static func compagnon(S: GameSimulation, chef: VendettaCharacter, race: int, genre: int, force: float, vie: float) -> VendettaCharacter:
	var q: VendettaCharacter = S.characters[S.capacities.creer_invocation(race, 1.0, chef.id, -1)]
	q.compagnon = genre
	q.max_hp = maxi(1, int(chef.max_hp * vie))
	q.max_energy = maxi(1, int(chef.max_energy * vie))
	q.max_morale = maxi(1, int(chef.max_morale * vie))
	q.max_attack = maxi(1, int(chef.max_attack * force))
	q.max_defense = maxi(1, int(chef.max_defense * force))
	_en_forme(q)
	return q


static func _en_forme(q: VendettaCharacter) -> void:
	q.actualiser_bonus()
	q.hp = q.get_max_vie()
	q.energy = q.get_max_energie()
	q.magic = q.get_max_magie()
	q.morale = q.get_max_moral()
	q.set_attaque(q.get_max_attaque())
	q.set_defense(q.get_max_defense())
