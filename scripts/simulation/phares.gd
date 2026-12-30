class_name Phares
extends RefCounted
## The towers which show the land (not in the VB game), secondary buildings as
## the defence tower: whoever builds one keeps their own trade.
## - the torch tower, from the first age: a fire seen from afar, no defence
## - the arcane beacon, from the fourth: a magic flame which shows the farthest,
##   and a mage who throws spheres of lightning from it, each round a rune
## How far they see: Brouillard. Their flames: PharesRendu.

const TORCHE: String = "TORCHE"        # in GameDB.building_id_map
const PHARE: String = "PHARE"
const DEFENSE: String = "TOURDEFENSE"
const MODELE: int = 96                 # GameDB.races: the guard of the defence tower
const VEILLEUR: Dictionary = {
	"name_m": ["Veilleur", "Watchman"], "name_f": ["Veilleuse", "Watchwoman"],
	"name_m_plural": ["Veilleurs", "Watchmen"], "name_f_plural": ["Veilleuses", "Watchwomen"],
	"description": ["Entretient le feu de sa tour.", "Keeps the fire of the tower burning."],
}

const APPARENCE: int = 31              # the archmage, whose looks the mage takes
const ORBE: int = 89                   # the frost orb, model of the sphere
const MAGE: Dictionary = {
	"name_m": ["Mage runique", "Rune mage"], "name_f": ["Mage runique", "Rune mage"],
	"name_m_plural": ["Mages runiques", "Rune mages"], "name_f_plural": ["Mages runiques", "Rune mages"],
	"description": ["Veille sur la flamme du phare et foudroie les ennemis.", "Watches over the flame of the beacon and strikes the enemies with lightning."],
}
const SPHERE: Dictionary = {
	"name_m": ["Sphère de foudre", "Lightning sphere"], "name_f": ["Sphère de foudre", "Lightning sphere"],
	"name_m_plural": ["Sphères de foudre", "Lightning spheres"], "name_f_plural": ["Sphères de foudre", "Lightning spheres"],
}
## About the guard's strength, bow, gloves and mail included; no arrows to fetch
const FORCE_MAGE: Dictionary = {"attack": 32, "attack_range": 165, "attack_effect": 24, "attack_resistance": 7, "coef_hp": 2.0,
	"equipment": [], "equip_level": 0, "start_resources": {}, "playable": false}
## Full speed from the first tick: at 1 more pixel a tick, as arrows do, it took over a second
const FORCE_SPHERE: Dictionary = {"width": 22, "height": 22, "speed": 13, "acceleration": 13, "aoe_radius": 44, "attack_effect": 28, "attack_resistance": 7, "attack_cause_effect": -1, "playable": false}

static var race_veilleur: int = -1
static var race_mage: int = -1
static var race_sphere: int = -1


## After every other race: a saved character keeps the number of its own
static func creer() -> void:
	race_veilleur = _race(MODELE, VEILLEUR, {"equipment": [], "playable": false})   # keeps a fire, does not fight
	race_sphere = _race(ORBE, SPHERE, FORCE_SPHERE)
	race_mage = _race(MODELE, MAGE, FORCE_MAGE)
	var mage: Dictionary = GameDB.races[race_mage]
	mage["projectile_race"] = race_sphere
	for c: String in GameDB.races[APPARENCE]:
		if c.contains("appearance"):
			mage[c] = GameDB.races[APPARENCE][c]
	mage["appearance_path_m"] = "Monstres\\MagesRuniques"   # in purple
	mage["appearance_path_f"] = mage["appearance_path_m"]
	for cle: String in [TORCHE, PHARE]:
		if type_de(cle) >= 0:
			GameDB.buildings[type_de(cle)]["create_owner"] = race_veilleur if cle == TORCHE else race_mage


static func _race(modele: int, textes: Dictionary, reste: Dictionary) -> int:
	var r: Dictionary = GameDB.races[modele].duplicate(true)
	for c in textes:
		r[c] = textes[c][1 if GameDB.lang_idx == 1 else 0]
	r.merge(reste.duplicate(true), true)
	r["id"] = GameDB.races.size()
	GameDB.races.append(r)
	return r["id"]


static func type_de(cle: String) -> int:
	return int(GameDB.building_id_map.get(cle, -1))


static func est(type_batiment: int) -> bool:
	return type_batiment >= 0 and (type_batiment == type_de(TORCHE) or type_batiment == type_de(PHARE))


## The scenarios keep the buildings of the original game; without fog a torch shows nothing
static func possible(S: GameSimulation, type_batiment: int) -> bool:
	if S == null or S.evenement.is_empty():
		return false
	return type_batiment != type_de(TORCHE) or Brouillard.actif(S)
