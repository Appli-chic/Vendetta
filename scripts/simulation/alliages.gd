class_name Alliages
extends RefCounted
## Alloys (not in the VB game): resources made of two or three others, in
## workshops of their own that cost more and take longer to build. The usual
## trades turn them into stronger objects and spells.
## Only in custom worlds: `synchroniser` adds the objects to the trades' lists
## or takes them away, so the scenarios keep those of VB.
##
## Saves keep object numbers, and the stock of a house by its place in the list
## of its trade: only ever ADD lines at the end of LISTE.
## Their icons (Objets/<image>, 96x96) are drawn for them; worn, they are the
## ordinary object in the colours of its alloy.

const BOIS_RENFORCE: int = 28          # in GameDB.resources
const ECAILLES: int = 29
const ACIER_RUNIQUE: int = 30
const ORICHALQUE: int = 31
const QUINTESSENCE: int = 32
const ATELIERS: Array[String] = ["RENFORT", "ECAILLES", "RUNES", "ORICHALQUE", "ASTRAL"]   # in GameDB.building_id_map
const IA_MAITRE: String = "Maitre artisan.ia"
const VILLAGES: Array[int] = [8, 20, 35]   # AI villagers for one master craftsman, two, three
const METIER_DE_SECOURS: int = 9       # workshop, where there are no alloys

const FORCE: float = 1.25              # bonuses, against the ordinary object
const DUREE: float = 2.0               # x the time to make it
const LOT: int = 6                     # bought at a time by the AI
const PART_VILLAGE: float = 2.0        # recipes a village provides to a master without gold
const MARGE: float = 0.9               # sale price, against what the materials cost to buy; the
                                       # customer pays twice that, so the maker still gains

## base: object copied (index in GameDB.objects); pour: those the AI wears it
## instead of; bat: trade; prix: resources; plus: characteristics of its own
const LISTE: Array[Dictionary] = [
	# wood age
	{"base": 7, "fr": "Gourdin clouté", "en": "Studded club", "image": "Gourdin cloute", "bat": "11", "age": 1, "prix": {2: 4, 28: 4}, "pour": [7]},
	{"base": 16, "fr": "Arc renforcé", "en": "Reinforced bow", "image": "Arc renforce", "bat": "11", "age": 1, "prix": {2: 6, 28: 5}, "pour": [16]},
	{"base": 11, "fr": "Bouclier renforcé", "en": "Reinforced shield", "image": "Bouclier renforce", "bat": "11", "age": 1, "prix": {2: 4, 28: 4}, "pour": [11]},
	# iron age
	{"base": 19, "fr": "Armure d'écailles", "en": "Scale armour", "image": "Armure d ecailles", "bat": "23", "age": 2, "prix": {15: 6, 29: 8}, "pour": [19]},
	{"base": 39, "fr": "Marteau de guerre", "en": "War hammer", "image": "Marteau de guerre", "bat": "21", "age": 2, "prix": {14: 8, 29: 7}, "pour": [39]},
	{"base": 76, "fr": "Gants d'écailles", "en": "Scale gloves", "image": "Gants d ecailles", "bat": "14", "age": 2, "prix": {11: 4, 29: 5}, "pour": [73, 75, 76]},
	# age of ether
	{"base": 13, "fr": "Epée runique", "en": "Runic sword", "image": "Epee runique", "bat": "21", "age": 3, "prix": {14: 6, 30: 6}, "pour": [13, 38]},
	{"base": 20, "fr": "Armure runique", "en": "Runic plate", "image": "Armure runique", "bat": "23", "age": 3, "prix": {16: 6, 30: 9}, "pour": [19, 20]},
	{"base": 52, "fr": "Bâton runique", "en": "Runic staff", "image": "Baton runique", "bat": "30", "age": 3, "prix": {2: 6, 30: 6}, "pour": [52],
		"plus": {"bonus_magic": 12}},
	{"base": 84, "fr": "Chaîne d'éclairs", "en": "Chain lightning", "image": "Chaine d eclairs", "bat": "30", "age": 3, "prix": {20: 8, 30: 6}, "pour": [29, 30],
		"desc_fr": "Sortilège à distance qui frappe tous les ennemis proches de la cible.",
		"desc_en": "Ranged spell that strikes every enemy near the target.",
		"plus": {"bonus_attack": 18, "aoe_radius": 48, "cost_magic": 8.0}},
	{"base": 148, "fr": "Peau de granit", "en": "Granite skin", "image": "Peau de granit", "bat": "32", "age": 3, "prix": {20: 6, 29: 5, 30: 4}, "pour": [],
		"desc_fr": "Sort qui durcit votre peau pendant 30 secondes.",
		"desc_en": "Spell that hardens your skin for 30 seconds.",
		"plus": {"bonus_speed": 0.0, "bonus_armor": 5, "bonus_defense": 10, "cost_magic": 9.0, "duration": 30, "cooldown": 45,
			"attack_effect": 17, "unique": false, "indestructible": false, "inseparable": false, "treasure_points": 0}},
	# what the spells of Sorts leave on somebody: never made, never sold
	{"base": 160, "fr": "Givré", "en": "Frozen", "image": "Boule de givre", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": -2.0, "duration": 6, "givre": true}},
	{"base": 160, "fr": "Emporté", "en": "Swept up", "image": "Tornade", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 3, "envol": true, "attack_resistance": -1}},
	# spells: cast from the bag or a shortcut as often as the magic allows, whatever the weapon in hand
	{"base": 85, "fr": "Éclat de givre", "en": "Ice shard", "image": "Eclat de givre", "bat": "11", "age": 2, "prix": {17: 3, 29: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : lance sur votre adversaire un éclat de glace qui le blesse et le ralentit pendant 6 secondes.",
		"desc_en": "Reusable spell: throws at your opponent a shard of ice that wounds and slows them for 6 seconds.",
		"plus": {"craft_duration": 500, "cost_magic": 3.0, "cooldown": 5, "sort": {"projectile": "givre", "force": 26, "portee": 128}}},
	{"base": 85, "fr": "Boule de givre", "en": "Frost ball", "image": "Boule de givre", "bat": "32", "age": 3, "prix": {17: 4, 20: 6, 30: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : une boule de froid éclate sur votre adversaire. Les ennemis proches sont blessés et ralentis pendant 6 secondes.",
		"desc_en": "Reusable spell: a ball of cold bursts on your opponent. The enemies near them are wounded and slowed for 6 seconds.",
		"plus": {"craft_duration": 1200, "cost_magic": 6.0, "cooldown": 10, "sort": {"projectile": "grand_givre", "force": 34, "portee": 160}}},
	{"base": 85, "fr": "Tornade", "en": "Tornado", "image": "Tornade", "bat": "29", "age": 3, "prix": {17: 3, 20: 8, 30: 6}, "pour": [],
		"desc_fr": "Sort réutilisable : envoie une tornade qui soulève les ennemis. Pendant 3 secondes, ils tournent en l'air sans pouvoir bouger ni frapper. Les géants et les chefs de repaire sont trop lourds.",
		"desc_en": "Reusable spell: sends a tornado that lifts enemies. For 3 seconds they spin in the air and can neither move nor strike. Giants and the chiefs of lairs are too heavy.",
		"plus": {"craft_duration": 1200, "cost_magic": 8.0, "cooldown": 15, "attack_resistance": -1, "sort": {"projectile": "tornade", "force": 10, "portee": 160}}},
	# traps
	{"base": 147, "fr": "Piège à pieux", "en": "Stake trap", "image": "Piege a pieux", "bat": "11", "age": 1, "prix": {2: 3, 28: 2}, "pour": [],
		"desc_fr": "Une fosse de pieux cachée sous des branches. Invisible pour l'ennemi, elle blesse et retient 2 secondes le premier qui marche dessus.",
		"desc_en": "A pit of stakes hidden under branches. The enemy cannot see it: it wounds the first one to step on it and holds them for 2 seconds.",
		"plus": {"craft_duration": 500, "piege": {"image": 0, "force": 30, "retient": 2.0}}},
	{"base": 147, "fr": "Piège à mâchoires", "en": "Jaw trap", "image": "Piege a machoires", "bat": "21", "age": 2, "prix": {14: 3, 29: 2}, "pour": [],
		"desc_fr": "Des mâchoires de métal cachées au sol. Elles blessent gravement le premier ennemi qui marche dessus et le retiennent 4 secondes.",
		"desc_en": "Metal jaws hidden on the ground. They badly wound the first enemy to step on them and hold them for 4 seconds.",
		"plus": {"craft_duration": 500, "piege": {"image": 1, "force": 42, "retient": 4.0}}},
	{"base": 147, "fr": "Piège runique", "en": "Runic trap", "image": "Piege runique", "bat": "29", "age": 3, "prix": {17: 3, 30: 2}, "pour": [],
		"desc_fr": "Un cercle de runes qui explose en glace au passage d'un ennemi : tous ceux qui sont proches sont blessés et gelés.",
		"desc_en": "A circle of runes that bursts into ice when an enemy walks by: all those near it are wounded and frozen.",
		"plus": {"craft_duration": 500, "piege": {"image": 2, "force": 38, "retient": 1.5, "rayon": 56, "givre": true}}},
	# golden age
	{"base": 14, "fr": "Hallebarde d'orichalque", "en": "Orichalcum halberd", "image": "Hallebarde d orichalque", "bat": "21", "age": 4, "prix": {2: 8, 14: 8, 31: 8}, "pour": [14, 221],
		"plus": {"bonus_attack": 30, "bonus_defense": 10}},
	{"base": 24, "fr": "Heaume d'orichalque", "en": "Orichalcum helm", "image": "Heaume d orichalque", "bat": "23", "age": 4, "prix": {16: 3, 31: 6}, "pour": [21, 24],
		"plus": {"bonus_hp": 18, "bonus_defense": 4}},
	{"base": 99, "fr": "Anneau d'orichalque", "en": "Orichalcum ring", "image": "Anneau d orichalque", "bat": "36", "age": 4, "prix": {24: 5, 31: 6}, "pour": [68, 69, 70, 71, 99],
		"plus": {"bonus_hp": 12, "bonus_magic": 12}},
	{"base": 85, "fr": "Météore", "en": "Meteor", "image": "Meteore", "bat": "30", "age": 4, "prix": {21: 8, 25: 8, 31: 6}, "pour": [],
		"desc_fr": "Sort réutilisable : un rocher en feu tombe du ciel sur votre adversaire et brûle tous les ennemis autour.",
		"desc_en": "Reusable spell: a burning rock falls from the sky on your opponent and burns every enemy around.",
		"plus": {"skill_idx": 20, "craft_duration": 1500, "cost_magic": 12.0, "cooldown": 20, "attack_resistance": -1,
			"sort": {"force": 60, "portee": 192, "pluie": {"coups": 1, "rayon": 0, "souffle": 60, "attente": 1.0, "effet": 26, "astre": 0}}}},
	{"base": 41, "fr": "Grande guérison", "en": "Great healing", "image": "Grande guerison", "bat": "32", "age": 4, "prix": {0: 10, 21: 8, 31: 5}, "pour": [],
		"desc_fr": "Sort réutilisable qui soigne vos blessures et celles des six alliés les plus proches.",
		"desc_en": "Reusable spell that heals your wounds and those of the six nearest allies.",
		"plus": {"craft_duration": 1500, "cost_magic": 14.0, "cooldown": 20, "qty": 6.0, "gain_hp": 18.0, "soin": true, "single_use": false, "ia": "soin"}},
	{"base": 147, "fr": "Piège explosif", "en": "Explosive trap", "image": "Piege explosif", "bat": "37", "age": 4, "prix": {15: 1, 25: 5, 31: 2}, "pour": [],
		"desc_fr": "Une charge cachée sous une plaque. Elle explose sous le premier ennemi qui marche dessus et blesse gravement tous ceux qui l'entourent.",
		"desc_en": "A charge hidden under a plate. It blows up under the first enemy to step on it and badly wounds all those around.",
		"plus": {"craft_duration": 600, "piege": {"image": 3, "force": 58, "retient": 0.0, "rayon": 64, "effet": 26}}},
	# imperial era
	{"base": 103, "fr": "Lame astrale", "en": "Astral blade", "image": "Lame astrale", "bat": "21", "age": 5, "prix": {16: 8, 32: 8}, "pour": [13, 103, 204],
		"plus": {"bonus_attack": 22, "bonus_magic": 12}},
	{"base": 20, "fr": "Armure astrale", "en": "Astral armour", "image": "Armure astrale", "bat": "23", "age": 5, "prix": {16: 10, 32: 10}, "pour": [19, 20, 57, 83, 101, 107],
		"plus": {"bonus_armor": 9, "bonus_hp": 65}},
	{"base": 27, "fr": "Robe d'archimage", "en": "Archmage's robe", "image": "Robe d archimage", "bat": "29", "age": 5, "prix": {4: 18, 32: 8}, "pour": [26, 27, 88],
		"plus": {"bonus_magic": 32, "bonus_defense": 8}},
	{"base": 85, "fr": "Tempête astrale", "en": "Astral storm", "image": "Tempete astrale", "bat": "29", "age": 5, "prix": {17: 8, 21: 12, 32: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : douze étoiles tombent pendant 5 secondes tout autour de votre adversaire.",
		"desc_en": "Reusable spell: twelve stars fall for 5 seconds all around your opponent.",
		"plus": {"craft_duration": 2000, "cost_magic": 18.0, "cooldown": 40, "attack_resistance": -1,
			"sort": {"force": 42, "portee": 208, "pluie": {"coups": 12, "rayon": 88, "souffle": 36, "attente": 0.9, "intervalle": 0.4, "effet": 24, "astre": 1}}}},
	{"base": 43, "fr": "Gardien astral", "en": "Astral guardian", "image": "Gardien astral", "bat": "38", "age": 5, "prix": {12: 15, 24: 6, 32: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : appelle un colosse qui combat à vos côtés. On ne peut en avoir qu'un à la fois.",
		"desc_en": "Reusable spell: calls a colossus that fights by your side. Only one at a time.",
		"plus": {"craft_duration": 2000, "cost_magic": 20.0, "cooldown": 60, "gardien": true, "single_use": false, "ia": "gardien"}},
	{"base": 147, "fr": "Piège des vents", "en": "Wind trap", "image": "Piege des vents", "bat": "37", "age": 5, "prix": {17: 5, 32: 2}, "pour": [],
		"desc_fr": "Un tourbillon enfermé sous une dalle. Il blesse et projette en l'air pendant 3 secondes tous les ennemis proches.",
		"desc_en": "A whirlwind locked under a slab. It wounds every enemy near it and throws them into the air for 3 seconds.",
		"plus": {"craft_duration": 600, "piege": {"image": 4, "force": 36, "retient": 0.0, "rayon": 60, "envol": true, "effet": 13}}},
]

## Dark, middle and light colours of the objects worn, per alloy
const TEINTES: Dictionary = {
	BOIS_RENFORCE: [Color(0.16, 0.07, 0.03), Color(0.66, 0.34, 0.13), Color(1.0, 0.86, 0.55)],
	ECAILLES: [Color(0.03, 0.12, 0.11), Color(0.20, 0.55, 0.47), Color(0.85, 1.0, 0.88)],
	ACIER_RUNIQUE: [Color(0.03, 0.07, 0.20), Color(0.16, 0.50, 0.86), Color(0.86, 1.0, 1.0)],
	ORICHALQUE: [Color(0.20, 0.05, 0.02), Color(0.88, 0.42, 0.14), Color(1.0, 0.93, 0.66)],
	QUINTESSENCE: [Color(0.09, 0.04, 0.24), Color(0.50, 0.34, 0.90), Color(0.96, 0.92, 1.0)],
}

static var actifs: bool = false
static var premier: int = 0            # number of the first object of LISTE
static var _images: Dictionary = {}    # [Texture2D, alloy] -> Texture2D


# ================================================================ data
## At the end of the loading of GameDB, after the epic objects
static func creer() -> void:
	actifs = false
	premier = GameDB.objects.size()
	for l in LISTE:
		var o: Dictionary = GameDB.objects[l["base"]].duplicate(true)
		_ameliorer(o, l)
		o["id"] = GameDB.objects.size()
		if int(o["create_obj"]) == int(l["base"]):
			o["create_obj"] = o["id"]   # an effect that lasts is the object itself
		GameDB.objects.append(o)
	Sorts.creer()
	Faune.creer()
	Phares.creer()


static func _ameliorer(o: Dictionary, l: Dictionary) -> void:
	var en: bool = GameDB.lang_idx == 1
	o["alliage"] = _alliage(l)
	o["image"] = l["image"]
	o["name"] = l["en"] if en else l["fr"]
	o["name_plural"] = o["name"]
	o["effect_name_m"] = o["name"]
	o["effect_name_f"] = o["name"]
	if l.has("desc_fr"):
		o["description"] = l["desc_en"] if en else l["desc_fr"]
	o["secret"] = false
	o["age"] = l["age"]
	o["price_resources"] = (l["prix"] as Dictionary).duplicate()
	o["craft_duration"] = int(o["craft_duration"] * DUREE)
	var cout: float = 0.0
	for r in l["prix"]:
		cout += float(l["prix"][r]) * float(GameDB.resources[r]["sell_price"]) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
	o["sell_price"] = int(cout * MARGE / 5.0) * 5
	for c in Epiques.ENTIERS:
		if int(o[c]) > 0:
			o[c] = ceili(int(o[c]) * FORCE)
	for c in l.get("plus", {}):
		o[c] = l["plus"][c]
	if o.has("piege"):
		o["summon_race"] = -1
		o["summon_raw"] = ""
		o["attack_effect"] = -1
	if o.has("sort"):   # cast, not held: the bonuses of the weapon it is copied from go
		o.merge({"usable": true, "single_use": false, "xp": 2.0, "bonus_attack": 0, "bonus_range": 0, "use_range": 0,
			"projectile_race": -1, "projectile_raw": "", "attack_cause_effect": -1, "attack_effect": -1}, true)


## The best alloy of a recipe: it gives the object its colour
static func _alliage(l: Dictionary) -> int:
	return int((l["prix"] as Dictionary).keys().max()) if not (l["prix"] as Dictionary).is_empty() else -1


static func est(objet: int) -> bool:
	return objet >= premier and objet < premier + LISTE.size() and premier > 0


static func est_materiau(ressource: int) -> bool:
	return ressource >= BOIS_RENFORCE and ressource <= QUINTESSENCE


## The castle neither starts with it nor swaps for it, nobody eats it by chance
static func hors_echange(ressource: int) -> bool:
	return est_materiau(ressource) or ressource == Auberge.REPAS


## A shop that works several materials together, the inn too
static func est_atelier(type_batiment: int) -> bool:
	return Auberge.est_auberge(type_batiment) or type_batiment >= 0 and ATELIERS.any(func(id: String) -> bool: return int(GameDB.building_id_map.get(id, -1)) == type_batiment)


## What a resource is made of: [[resource, quantity], ...], one at most in VB
static func matieres(ressource: int) -> Array:
	var r: Dictionary = VB.res(ressource)
	var l: Array = r.get("raw_materials", [])
	if l.is_empty() and int(r.get("raw_material", -1)) >= 0:
		return [[int(r["raw_material"]), float(r.get("raw_qty", 1.0))]]
	return l


## Takes the materials of `quantite`, all of them or none
static func consommer(p: VendettaCharacter, mats: Array, quantite: float) -> bool:
	for m: Array in mats:
		if p.get_ressource(m[0]) < quantite * m[1]:
			return false
	for m: Array in mats:
		p.set_ressource(m[0], p.get_ressource(m[0]) - quantite * m[1])
	return true


## The trades' lists follow the world being played
static func synchroniser(S: GameSimulation) -> void:
	var voulu: bool = S != null and not S.evenement.is_empty()
	if voulu == actifs or GameDB.objects.size() < premier + LISTE.size():
		return
	actifs = voulu
	for k in range(LISTE.size()):
		if LISTE[k]["bat"] == "":
			continue
		var objets: Array = GameDB.buildings[int(GameDB.building_id_map[LISTE[k]["bat"]])]["crafted_objects"]
		if voulu:
			objets.append(premier + k)
		else:
			objets.erase(premier + k)


# ================================================================ the villagers' AI
## Big villages have master craftsmen: chance alone would rarely give one
static func recruter(S: GameSimulation) -> void:
	for f in range(S.fiefs.size()):
		if S.fiefs[f].repaire:
			continue
		var gens: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
			return p.fief_id == f and p.joueur == 0 and not S.nopersos.has(p.id) and p.choose_ai)
		var maitres: int = gens.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == IA_MAITRE).size()
		var voulus: int = VILLAGES.filter(func(n: int) -> bool: return gens.size() >= n).size()
		for p: VendettaCharacter in gens:   # not from the end: VB never prepares the AI of the last character
			if maitres >= voulus:
				break
			if p.ai_file != IA_MAITRE and p.ai_file != Peche.IA_PECHEUR:
				p.ai_file = IA_MAITRE
				maitres += 1


## The workshop a master's script asks for. One in two keeps to the alloy of
## the age before, or nobody would make it any more.
static func maison_voulue(S: GameSimulation, p: VendettaCharacter, type_batiment: int) -> int:
	if not est_atelier(type_batiment):
		return type_batiment
	if not actifs:
		return METIER_DE_SECOURS
	if Auberge.est_auberge(type_batiment):
		return type_batiment
	var k: int = ATELIERS.find(str(GameDB.buildings[type_batiment]["id"]))
	if k > 0 and p.joueur <= 0 and _rang(S, p) % 2 == 1:
		return int(GameDB.building_id_map[ATELIERS[k - 1]])
	return type_batiment


## 0 for the first master of the village, 1 for the second...
static func _rang(S: GameSimulation, p: VendettaCharacter) -> int:
	var n: int = 0
	for q in S.characters:
		if q.id >= p.id:
			break
		if q.fief_id == p.fief_id and q.ai_file == IA_MAITRE:
			n += 1
	return n


## What somebody of this trade should fetch, -1: as in VB.
## A master: the material they lack the most. Another trade: sometimes an
## alloy, when there is some to buy and gold to pay it.
static func matiere_voulue(S: GameSimulation, p: VendettaCharacter, type_batiment: int) -> int:
	if est_atelier(type_batiment):
		var manque: int = -1
		var mini_part: float = INF
		for m: Array in matieres(int(VB.bat(type_batiment)["crafted_resource"])):
			var part: float = p.get_ressource(m[0]) / m[1]
			if part < mini_part:
				mini_part = part
				manque = m[0]
		return manque
	if (S.duree_partie / 600 + p.id) % 3 != 0:
		return -1
	var o: int = objet_vise(S, p, type_batiment)
	if o >= 0:
		for r: int in _alliages_manquants(p, o):
			if p.get_argent() > float(VB.res(r)["sell_price"]) and _disponible(S, p, r):
				return r
	return -1


## The alloy object a craftsman saves for, one at a time: the one whose alloys
## they already have most of, among those they have none left of and can find
## the alloys for. -1: none
static func objet_vise(S: GameSimulation, p: VendettaCharacter, type_batiment: int) -> int:
	if not bool(VB.bat(type_batiment).get("is_factory", false)):
		return -1
	var objets: Array = VB.bat(type_batiment).get("crafted_objects", [])
	var h: VendettaBuilding = S.houses[p.id]
	var mieux_part: float = -1.0
	var out: int = -1
	for k in range(objets.size()):
		var o: int = objets[k]
		if not est(o) or int(GameDB.objects[o]["age"]) - 1 > S.fiefs[p.fief_id].age or h.get_stock_objets(k) >= 1.0:
			continue
		var prix: Dictionary = GameDB.objects[o]["price_resources"]
		var part: float = 0.0
		var possible: bool = true
		for r: int in prix:
			if est_materiau(r):
				part += minf(1.0, p.get_ressource(r) / prix[r])
				possible = possible and (p.get_ressource(r) >= prix[r] or _disponible(S, p, r))
		if not possible:
			continue
		part += 0.1 * ((o + p.id) % 3)   # so that they do not all make the same one
		if part > mieux_part:
			mieux_part = part
			out = o
	return out


static func _alliages_manquants(p: VendettaCharacter, objet: int) -> Array[int]:
	var l: Array[int] = []
	var prix: Dictionary = GameDB.objects[objet]["price_resources"]
	for r: int in prix:
		if est_materiau(r) and p.get_ressource(r) < prix[r]:
			l.append(r)
	return l


static func _disponible(S: GameSimulation, p: VendettaCharacter, ressource: int) -> bool:
	if S.fiefs[p.fief_id].get_ressource(ressource) >= 2.0:
		return true
	for h in S.houses:
		if h.is_visible() and h.built and h.is_shop and h.get_stock() >= 1.0 and S.characters[h.id].fief_id == p.fief_id \
				and int(VB.bat(h.building_type).get("crafted_resource", -1)) == ressource:
			return true
	return false


## How many times the recipe of their workshop a master can fill up to with
## their purse, LOT at most: buying one material without looking at the others
## leaves them with a full bag, no gold and nothing to do
static func _parts(p: VendettaCharacter, type_batiment: int) -> float:
	var parts: float = LOT
	while parts > 0.0:
		var cout: float = 0.0
		for m: Array in matieres(int(VB.bat(type_batiment)["crafted_resource"])):
			cout += ceilf(maxf(0.0, parts * m[1] - p.get_ressource(m[0]))) * float(VB.res(m[0])["sell_price"]) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
		if cout <= p.get_argent():
			break
		parts -= 0.5
	return parts


## A master of the computer without the gold for one alloy: the village
## provides (PART_VILLAGE)
static func a_sec(p: VendettaCharacter, type_batiment: int) -> bool:
	return p.joueur <= 0 and est_atelier(type_batiment) and _parts(p, type_batiment) < 1.0


## What a master buys of a material in a shop
static func quantite_boutique(p: VendettaCharacter, type_batiment: int, ressource: int) -> float:
	for m: Array in matieres(int(VB.bat(type_batiment).get("crafted_resource", -1))):
		if m[0] == ressource and est_atelier(type_batiment):
			return maxf(1.0, ceilf(_parts(p, type_batiment) * m[1] - p.get_ressource(ressource)))
	return LOT


## At the castle: small amounts of everything the alloys ask for. True when
## the ordinary purchases of the trade have nothing more to do.
static func acheter_au_chateau(f: Fief, p: VendettaCharacter, type_batiment: int) -> bool:
	if est_atelier(type_batiment):
		var parts: float = _parts(p, type_batiment)
		for m: Array in matieres(int(VB.bat(type_batiment)["crafted_resource"])):
			if a_sec(p, type_batiment) or (Auberge.est_auberge(type_batiment) and p.joueur <= 0):
				_acheter_au_prix_coutant(f, p, m[0], ceilf(PART_VILLAGE * m[1] - p.get_ressource(m[0])))
			else:
				f.acheter(m[0], ceilf(maxf(0.0, parts * m[1] - p.get_ressource(m[0]))), p)
		return true
	var o: int = objet_vise(VB.sim, p, type_batiment)
	if o >= 0:
		for r in _alliages_manquants(p, o):
			_acheter_au_prix_coutant(f, p, r, ceilf(GameDB.objects[o]["price_resources"][r] - p.get_ressource(r)))
	return false


## A village supplies its own craftsmen without the castle's margin. Those the
## computer plays give at most half their purse: they could never afford a first
## set of alloys otherwise. Players pay the full cost, in auto mode too.
static func _acheter_au_prix_coutant(f: Fief, p: VendettaCharacter, ressource: int, quantite: float) -> void:
	var prix: float = float(VB.res(ressource)["sell_price"])
	quantite = minf(quantite, f.get_ressource(ressource))
	if p.joueur > 0:
		quantite = minf(quantite, p.get_argent() / prix)
	quantite = floorf(quantite)
	if quantite >= 1.0:
		var cout: float = quantite * prix
		if p.joueur <= 0:
			cout = minf(cout, floorf(p.get_argent() / 2.0))
		p.set_ressource(ressource, p.get_ressource(ressource) + quantite)
		f.set_ressource(ressource, f.get_ressource(ressource) - quantite)
		p.set_argent(p.get_argent() - cout)


## The place in the trade's list of an alloy object the AI can make and has
## none left of, else `sinon`
static func a_fabriquer(p: VendettaCharacter, h: VendettaBuilding, age: int, sinon: int) -> int:
	var objets: Array = VB.bat(h.building_type).get("crafted_objects", [])
	for k in range(objets.size() - 1, -1, -1):
		if est(objets[k]) and int(GameDB.objects[objets[k]]["age"]) - 1 <= age and h.get_stock_objets(k) == 0.0 and p.peut_construire_objet(k, h):
			return k
	return sinon


## A house of their side has one ready
static func en_vente(S: GameSimulation, p: VendettaCharacter, objet: int) -> bool:
	for h in S.houses:
		if h.is_visible() and h.is_factory and S.characters[h.id].team_id == p.team_id:
			var k: int = (VB.bat(h.building_type).get("crafted_objects", []) as Array).find(objet)
			if k >= 0 and h.get_stock_objets(k) >= 1.0:
				return true
	return false


## The object an IA script asks for, or a stronger one made of an alloy when
## they have it, or can buy it now: the latest age first, and not everybody
## takes the same one of an age
static func mieux(S: GameSimulation, p: VendettaCharacter, objet: int) -> int:
	for age in range(5, 0, -1):
		var choix: Array = range(LISTE.size()).filter(func(k: int) -> bool: return LISTE[k]["age"] == age and (LISTE[k]["pour"] as Array).has(objet))
		for k: int in choix:
			if p.objet_nombre_type(premier + k) > 0:
				return premier + k
		for j in range(choix.size()):
			var o: int = premier + int(choix[(j + p.id) % choix.size()])
			if peut_payer(p, o) and en_vente(S, p, o):
				return o
	return objet


static func peut_payer(p: VendettaCharacter, objet: int, fois: float = 1.0) -> bool:
	return p.get_argent() >= fois * p.prix_marchandee(float(GameDB.objects[objet]["sell_price"]) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0)))


# ================================================================ images
## The ordinary object in the colours of its alloy: light and shade are kept
static func teindre(tex: Texture2D, objet: int) -> Texture2D:
	if tex == null:
		return null
	var alliage: int = int(GameDB.objects[objet]["alliage"])
	var cle: Array = [tex, alliage]
	if not _images.has(cle):
		var t: Array = TEINTES[alliage]
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.0:
					var l: float = sqrt(c.get_luminance())
					var v: Color = (t[0] as Color).lerp(t[1], l * 2.0) if l < 0.5 else (t[1] as Color).lerp(t[2], l * 2.0 - 1.0)
					img.set_pixel(x, y, Color(c.lerp(v, 0.8), c.a))
		_images[cle] = ImageTexture.create_from_image(img)
	return _images[cle]
