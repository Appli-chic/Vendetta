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
	{"base": 13, "fr": "Epée runique", "en": "Runic sword", "image": "Epee runique", "bat": "21", "age": 3, "prix": {14: 6, 30: 6}, "pour": [13, 38],
		"plus": {"bonus_attack": 18}},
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
			"attack_effect": 49, "unique": false, "indestructible": false, "inseparable": false, "treasure_points": 0}},
	# what the spells of Sorts leave on somebody: never made, never sold
	{"base": 160, "fr": "Givré", "en": "Frozen", "image": "Boule de givre", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": -2.0, "duration": 6, "givre": true}},
	{"base": 160, "fr": "Emporté", "en": "Swept up", "image": "Tornade", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 3, "envol": true, "attack_resistance": -1}},
	# spells: cast from the bag or a shortcut as often as the magic allows, whatever the weapon in hand
	{"base": 85, "fr": "Éclat de givre", "en": "Ice shard", "image": "Eclat de givre", "bat": "11", "age": 2, "prix": {17: 3, 29: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : lance sur votre adversaire un éclat de glace qui le blesse et le ralentit pendant 6 secondes.",
		"desc_en": "Reusable spell: throws at your opponent a shard of ice that wounds and slows them for 6 seconds.",
		"plus": {"craft_duration": 500, "cost_magic": 3.0, "cooldown": 5, "sort": {"projectile": "givre", "force": 40, "portee": 128}}},
	{"base": 85, "fr": "Boule de givre", "en": "Frost ball", "image": "Boule de givre", "bat": "32", "age": 3, "prix": {17: 4, 20: 6, 30: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : une boule de froid éclate sur votre adversaire. Les ennemis proches sont blessés et ralentis pendant 6 secondes.",
		"desc_en": "Reusable spell: a ball of cold bursts on your opponent. The enemies near them are wounded and slowed for 6 seconds.",
		"plus": {"craft_duration": 1200, "cost_magic": 6.0, "cooldown": 10, "sort": {"projectile": "grand_givre", "force": 48, "portee": 160}}},
	{"base": 85, "fr": "Tornade", "en": "Tornado", "image": "Tornade", "bat": "29", "age": 3, "prix": {17: 3, 20: 8, 30: 6}, "pour": [],
		"desc_fr": "Sort réutilisable : envoie une tornade qui soulève les ennemis. Pendant 3 secondes, ils tournent en l'air sans pouvoir bouger ni frapper. Les géants et les chefs de repaire sont trop lourds.",
		"desc_en": "Reusable spell: sends a tornado that lifts enemies. For 3 seconds they spin in the air and can neither move nor strike. Giants and the chiefs of lairs are too heavy.",
		"plus": {"craft_duration": 1200, "cost_magic": 8.0, "cooldown": 15, "attack_resistance": -1, "sort": {"projectile": "tornade", "force": 10, "portee": 160}}},
	# traps
	{"base": 147, "fr": "Piège à pieux", "en": "Stake trap", "image": "Piege a pieux", "bat": "11", "age": 1, "prix": {2: 3, 28: 2}, "pour": [],
		"desc_fr": "Une fosse de pieux cachée sous des branches. Invisible pour l'ennemi, elle blesse et retient 2 secondes le premier qui marche dessus.",
		"desc_en": "A pit of stakes hidden under branches. The enemy cannot see it: it wounds the first one to step on it and holds them for 2 seconds.",
		"plus": {"craft_duration": 500, "piege": {"image": 0, "force": 44, "retient": 2.0}}},
	{"base": 147, "fr": "Piège à mâchoires", "en": "Jaw trap", "image": "Piege a machoires", "bat": "21", "age": 2, "prix": {14: 3, 29: 2}, "pour": [],
		"desc_fr": "Des mâchoires de métal cachées au sol. Elles blessent gravement le premier ennemi qui marche dessus et le retiennent 4 secondes.",
		"desc_en": "Metal jaws hidden on the ground. They badly wound the first enemy to step on them and hold them for 4 seconds.",
		"plus": {"craft_duration": 500, "piege": {"image": 1, "force": 58, "retient": 4.0}}},
	{"base": 147, "fr": "Piège runique", "en": "Runic trap", "image": "Piege runique", "bat": "29", "age": 3, "prix": {17: 3, 30: 2}, "pour": [],
		"desc_fr": "Un cercle de runes qui explose en glace au passage d'un ennemi : tous ceux qui sont proches sont blessés et gelés.",
		"desc_en": "A circle of runes that bursts into ice when an enemy walks by: all those near it are wounded and frozen.",
		"plus": {"craft_duration": 500, "piege": {"image": 2, "force": 52, "retient": 1.5, "rayon": 56, "givre": true}}},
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
			"sort": {"force": 42, "portee": 208, "pluie": {"coups": 12, "rayon": 88, "souffle": 36, "attente": 0.9, "intervalle": 0.4, "effet": 54, "astre": 1}}}},
	{"base": 43, "fr": "Gardien astral", "en": "Astral guardian", "image": "Gardien astral", "bat": "38", "age": 5, "prix": {12: 15, 24: 6, 32: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : appelle un colosse qui combat à vos côtés. On ne peut en avoir qu'un à la fois.",
		"desc_en": "Reusable spell: calls a colossus that fights by your side. Only one at a time.",
		"plus": {"craft_duration": 2000, "cost_magic": 20.0, "cooldown": 60, "gardien": true, "single_use": false, "ia": "gardien"}},
	{"base": 147, "fr": "Piège des vents", "en": "Wind trap", "image": "Piege des vents", "bat": "37", "age": 5, "prix": {17: 5, 32: 2}, "pour": [],
		"desc_fr": "Un tourbillon enfermé sous une dalle. Il blesse et projette en l'air pendant 3 secondes tous les ennemis proches.",
		"desc_en": "A whirlwind locked under a slab. It wounds every enemy near it and throws them into the air for 3 seconds.",
		"plus": {"craft_duration": 600, "piege": {"image": 4, "force": 36, "retient": 0.0, "rayon": 60, "envol": true, "effet": 13}}},
	# the schools (Grimoire): what their spells leave on somebody...
	{"base": 160, "fr": "Galvanisé", "en": "Galvanized", "image": "Etendard de guerre", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 4, "marque": "galvanise", "bonus_attack": 8, "bonus_defense": 4}},
	{"base": 160, "fr": "Maudit", "en": "Cursed", "image": "Malediction", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 4, "marque": "maudit", "bonus_attack": -10, "attack_resistance": -1}},
	{"base": 160, "fr": "Ébranlé", "en": "Shaken", "image": "Seisme", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": -2.0, "duration": 4, "marque": "ebranle", "attack_resistance": -1}},
	# ...and the spells
	{"base": 85, "fr": "Cercle de guérison", "en": "Healing circle", "image": "Cercle de guerison", "bat": "SANCTUAIRE", "age": 2, "prix": {34: 4, 0: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : un cercle de lumière soigne chaque seconde les alliés qui s'y tiennent, pendant 10 secondes.",
		"desc_en": "Reusable spell: a circle of light heals every second the allies who stand in it, for 10 seconds.",
		"plus": {"skill_idx": 22, "craft_duration": 600, "cost_magic": 7.0, "cooldown": 20, "attack_resistance": -1, "ia": "soin",
			"magie": {"genre": "cercle", "soin": 2, "rayon": 72, "duree": 10}}},
	{"base": 85, "fr": "Purification", "en": "Purification", "image": "Purification", "bat": "SANCTUAIRE", "age": 2, "prix": {34: 3, 0: 6}, "pour": [],
		"desc_fr": "Sort réutilisable : libère les alliés proches des poisons, du givre, des malédictions et des entraves.",
		"desc_en": "Reusable spell: frees the allies nearby from poisons, frost, curses and traps.",
		"plus": {"skill_idx": 22, "craft_duration": 500, "cost_magic": 4.0, "cooldown": 12, "attack_resistance": -1, "ia": "soin",
			"magie": {"genre": "purification", "soin": 3, "rayon": 110}}},
	{"base": 85, "fr": "Étendard de guerre", "en": "War banner", "image": "Etendard de guerre", "bat": "SANCTUAIRE", "age": 2, "prix": {34: 4, 4: 8, 29: 2}, "pour": [],
		"desc_fr": "Sort réutilisable : plante une bannière. Pendant 20 secondes, les alliés proches gagnent 8 en attaque et 4 en défense, et reprennent courage.",
		"desc_en": "Reusable spell: plants a banner. For 20 seconds the allies nearby gain 8 attack and 4 defence, and take heart.",
		"plus": {"skill_idx": 22, "craft_duration": 600, "cost_magic": 8.0, "cooldown": 40, "attack_resistance": -1, "ia": "soin",
			"magie": {"genre": "etendard", "rayon": 130, "duree": 20}}},
	{"base": 85, "fr": "Lien de vie", "en": "Life bond", "image": "Lien de vie", "bat": "SANCTUAIRE", "age": 3, "prix": {34: 5, 18: 3, 30: 2}, "pour": [],
		"desc_fr": "Sort réutilisable : vous lie 15 secondes à l'allié le plus proche. Chacun prend la moitié des dégâts de l'autre.",
		"desc_en": "Reusable spell: bonds you to the nearest ally for 15 seconds. Each takes half of the other's damage.",
		"plus": {"skill_idx": 22, "craft_duration": 1000, "cost_magic": 7.0, "cooldown": 30, "attack_resistance": -1, "ia": "soin",
			"magie": {"genre": "lien", "portee": 160, "duree": 15}}},
	{"base": 85, "fr": "Bouclier runique", "en": "Rune shield", "image": "Bouclier runique", "bat": "SANCTUAIRE", "age": 3, "prix": {34: 5, 30: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : des runes tournent autour de vous et absorbent les dégâts à votre place.",
		"desc_en": "Reusable spell: runes turn round you and take the damage in your place.",
		"plus": {"skill_idx": 22, "craft_duration": 1000, "cost_magic": 7.0, "cooldown": 30, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "bouclier", "absorbe": 25, "duree": 20}}},
	{"base": 85, "fr": "Miroir", "en": "Mirror", "image": "Miroir", "bat": "SANCTUAIRE", "age": 4, "prix": {34: 8, 17: 10, 31: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : renvoie à son auteur le prochain projectile ou le prochain sort qui vous vise.",
		"desc_en": "Reusable spell: sends the next shot or spell aimed at you back to its author.",
		"plus": {"skill_idx": 22, "craft_duration": 1300, "cost_magic": 9.0, "cooldown": 30, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "miroir", "duree": 15}}},
	{"base": 85, "fr": "Racines", "en": "Roots", "image": "Racines", "bat": "ACADEMIE", "age": 2, "prix": {34: 4, 2: 8, 0: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : des racines jaillissent du sol, blessent votre adversaire et ceux qui l'entourent et les retiennent 3 secondes.",
		"desc_en": "Reusable spell: roots burst out of the ground, wound your opponent and those around and hold them for 3 seconds.",
		"plus": {"skill_idx": 27, "craft_duration": 600, "cost_magic": 6.0, "cooldown": 16, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "racines", "force": 28, "retient": 3, "portee": 150, "rayon": 56}}},
	{"base": 85, "fr": "Foudre bondissante", "en": "Leaping lightning", "image": "Foudre bondissante", "bat": "ACADEMIE", "age": 3, "prix": {34: 6, 19: 6, 30: 3}, "pour": [],
		"desc_fr": "Sort réutilisable : la foudre frappe votre adversaire puis bondit sur trois autres ennemis. Elle saute deux fois plus loin depuis l'eau.",
		"desc_en": "Reusable spell: lightning strikes your opponent, then leaps to three more enemies. It leaps twice as far from the water.",
		"plus": {"skill_idx": 27, "craft_duration": 1200, "cost_magic": 8.0, "cooldown": 12, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "eclair", "force": 46, "sauts": 4, "saut": 90, "portee": 170, "resistance": 7}}},
	{"base": 85, "fr": "Mur de flammes", "en": "Wall of flames", "image": "Mur de flammes", "bat": "ACADEMIE", "age": 3, "prix": {34: 6, 25: 10}, "pour": [],
		"desc_fr": "Sort réutilisable : dresse 8 secondes une barrière de feu qui brûle les ennemis qui la traversent.",
		"desc_en": "Reusable spell: raises for 8 seconds a barrier of fire that burns the enemies who cross it.",
		"plus": {"skill_idx": 20, "craft_duration": 1200, "cost_magic": 8.0, "cooldown": 20, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "mur_feu", "force": 18, "portee": 170, "devant": 80, "longueur": 130, "duree": 8, "resistance": 2}}},
	{"base": 85, "fr": "Mur de glace", "en": "Wall of ice", "image": "Mur de glace", "bat": "ACADEMIE", "age": 3, "prix": {34: 6, 17: 10}, "pour": [],
		"desc_fr": "Sort réutilisable : dresse 10 secondes un mur que personne ne traverse. Il faut le contourner ou voler.",
		"desc_en": "Reusable spell: raises for 10 seconds a wall nobody walks through. One must go round it or fly.",
		"plus": {"skill_idx": 27, "craft_duration": 1200, "cost_magic": 9.0, "cooldown": 25, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "mur_glace", "portee": 170, "devant": 60, "longueur": 140, "duree": 10}}},
	{"base": 85, "fr": "Séisme", "en": "Earthquake", "image": "Seisme", "bat": "ACADEMIE", "age": 4, "prix": {34: 8, 12: 15, 31: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : la terre tremble autour de vous. Les ennemis sont blessés et ralentis, leurs bâtiments frappés huit fois.",
		"desc_en": "Reusable spell: the earth shakes around you. Enemies are wounded and slowed, their buildings struck eight times.",
		"plus": {"skill_idx": 23, "craft_duration": 1500, "cost_magic": 14.0, "cooldown": 35, "attack_resistance": -1, "ia": "tecto",
			"magie": {"genre": "seisme", "force": 56, "coups": 8, "rayon": 150, "duree": 4}}},
	{"base": 85, "fr": "Blizzard", "en": "Blizzard", "image": "Blizzard", "bat": "ACADEMIE", "age": 4, "prix": {34: 8, 17: 12, 31: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : une tempête de neige blesse et ralentit les ennemis pendant 7 secondes, puis gèle sur place ceux qui y restent.",
		"desc_en": "Reusable spell: a snowstorm wounds and slows the enemies for 7 seconds, then freezes those who stay in it.",
		"plus": {"skill_idx": 27, "craft_duration": 1500, "cost_magic": 13.0, "cooldown": 35, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "blizzard", "force": 22, "givre": true, "gele": 1.5, "portee": 200, "rayon": 92, "duree": 7, "resistance": 3}}},
	{"base": 85, "fr": "Trou noir", "en": "Black hole", "image": "Trou noir", "bat": "ACADEMIE", "age": 5, "prix": {34: 10, 19: 12, 32: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : aspire 3 secondes les ennemis vers son centre, puis explose. Les géants résistent.",
		"desc_en": "Reusable spell: draws the enemies to its centre for 3 seconds, then bursts. Giants hold out.",
		"plus": {"skill_idx": 27, "craft_duration": 2000, "cost_magic": 18.0, "cooldown": 45, "attack_resistance": -1, "ia": "mage",
			"magie": {"genre": "trou_noir", "force": 64, "aspire": 46, "portee": 210, "rayon": 120, "duree": 3}}},
	{"base": 85, "fr": "Drain de vie", "en": "Life drain", "image": "Drain de vie", "bat": "OSSUAIRE", "age": 2, "prix": {34: 4, 25: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : arrache la vie de votre adversaire et vous rend tout ce qu'il perd.",
		"desc_en": "Reusable spell: tears the life out of your opponent and gives you all that they lose.",
		"plus": {"skill_idx": 21, "craft_duration": 600, "cost_magic": 5.0, "cooldown": 8, "attack_resistance": -1, "ia": "necro",
			"magie": {"genre": "drain", "force": 50, "rend": 1.0, "portee": 140}}},
	{"base": 85, "fr": "Malédiction", "en": "Curse", "image": "Malediction", "bat": "OSSUAIRE", "age": 3, "prix": {34: 5, 25: 6}, "pour": [],
		"desc_fr": "Sort réutilisable : pendant 10 secondes, votre adversaire perd 10 en attaque et rien ne peut le soigner.",
		"desc_en": "Reusable spell: for 10 seconds your opponent loses 10 attack and nothing can heal them.",
		"plus": {"skill_idx": 21, "craft_duration": 1000, "cost_magic": 7.0, "cooldown": 20, "attack_resistance": -1, "ia": "necro",
			"magie": {"genre": "malediction", "portee": 170, "duree": 10}}},
	{"base": 85, "fr": "Relever les tombés", "en": "Raise the fallen", "image": "Relever les tombes", "bat": "OSSUAIRE", "age": 3, "prix": {34: 6, 19: 4, 30: 2}, "pour": [],
		"desc_fr": "Sort réutilisable : relève à vos côtés, pendant une minute, jusqu'à trois personnes tombées près d'ici il y a moins d'une minute.",
		"desc_en": "Reusable spell: raises by your side, for a minute, up to three people who fell near here less than a minute ago.",
		"plus": {"skill_idx": 21, "craft_duration": 1200, "cost_magic": 10.0, "cooldown": 45, "attack_resistance": -1, "ia": "necro",
			"magie": {"genre": "releve", "race": "leve", "nombre": 3, "rayon": 180, "duree": 60}}},
	{"base": 85, "fr": "Explosion de cadavre", "en": "Corpse explosion", "image": "Explosion de cadavre", "bat": "OSSUAIRE", "age": 4, "prix": {34: 8, 25: 12, 31: 3}, "pour": [],
		"desc_fr": "Sort réutilisable : fait exploser un mort récent au milieu des ennemis.",
		"desc_en": "Reusable spell: blows up a recent body in the midst of the enemies.",
		"plus": {"skill_idx": 21, "craft_duration": 1300, "cost_magic": 9.0, "cooldown": 10, "attack_resistance": -1, "ia": "necro",
			"magie": {"genre": "cadavre", "force": 56, "portee": 220, "rayon": 74}}},
	{"base": 85, "fr": "Meute spectrale", "en": "Spectral pack", "image": "Meute spectrale", "bat": "INVOCATEURS", "age": 3, "prix": {34: 6, 11: 6, 19: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : appelle trois loups fantômes, rapides, qui chassent avec vous. Une seule meute à la fois.",
		"desc_en": "Reusable spell: calls three swift ghost wolves that hunt with you. Only one pack at a time.",
		"plus": {"skill_idx": 23, "craft_duration": 1200, "cost_magic": 10.0, "cooldown": 45, "attack_resistance": -1, "ia": "invocateur",
			"magie": {"genre": "invocation", "race": "loup_spectral", "nombre": 3}}},
	{"base": 85, "fr": "Tréant", "en": "Treant", "image": "Treant", "bat": "INVOCATEURS", "age": 4, "prix": {34: 8, 28: 4, 31: 4}, "pour": [],
		"desc_fr": "Sort réutilisable : éveille un arbre géant, lent et solide, qui craint le feu. Il faut être près d'un arbre.",
		"desc_en": "Reusable spell: awakens a giant tree, slow and sturdy, that fears fire. You must be near a tree.",
		"plus": {"skill_idx": 23, "craft_duration": 1500, "cost_magic": 14.0, "cooldown": 60, "attack_resistance": -1, "ia": "invocateur",
			"magie": {"genre": "invocation", "race": "treant", "foret": true}}},
	{"base": 85, "fr": "Phénix", "en": "Phoenix", "image": "Phenix", "bat": "INVOCATEURS", "age": 5, "prix": {34: 10, 25: 12, 32: 8}, "pour": [],
		"desc_fr": "Sort réutilisable : appelle un oiseau de feu qui brûle ce qu'il survole et renaît une fois de ses cendres.",
		"desc_en": "Reusable spell: calls a bird of fire that burns what it flies over and rises once from its ashes.",
		"plus": {"skill_idx": 23, "craft_duration": 2000, "cost_magic": 18.0, "cooldown": 60, "attack_resistance": -1, "ia": "invocateur",
			"magie": {"genre": "invocation", "race": "phenix", "force": 22, "rayon": 40, "resistance": 2}}},
	# daggers and thrown blades
	{"base": 12, "fr": "Stylet", "en": "Stiletto", "image": "Stylet", "bat": "11", "age": 1, "prix": {2: 2, 28: 2}, "pour": [7],
		"desc_fr": "Une pointe fine et légère. On peut en tenir un dans chaque main.",
		"desc_en": "A fine, light point. One can be held in each hand.",
		"plus": {"propre": true, "bonus_attack": 3, "craft_duration": 200, "sell_price": 60}},
	{"base": 12, "fr": "Kriss d'écailles", "en": "Scale kris", "image": "Kriss d ecailles", "bat": "21", "age": 2, "prix": {14: 2, 29: 3}, "pour": [12, 59],
		"desc_fr": "Une lame ondulée dont les blessures suintent.",
		"desc_en": "A wavy blade whose wounds keep bleeding.",
		"plus": {"propre": true, "bonus_attack": 10, "craft_duration": 400}},
	{"base": 200, "fr": "Dague de l'ombre", "en": "Shadow dagger", "image": "Dague de l ombre", "bat": "21", "age": 4, "prix": {14: 5, 31: 4}, "pour": [200, 163],
		"desc_fr": "Elle affaiblit et empoisonne. Les coups critiques y sont fréquents.",
		"desc_en": "It weakens and poisons. Critical hits come often.",
		"plus": {"propre": true, "bonus_attack": 15, "craft_duration": 900}},
	{"base": 12, "fr": "Crocs astraux", "en": "Astral fangs", "image": "Crocs astraux", "bat": "21", "age": 5, "prix": {16: 3, 32: 4}, "pour": [200, 60],
		"desc_fr": "Deux crocs forgés dans une étoile, taillés pour frapper où l'armure s'arrête.",
		"desc_en": "Two fangs forged from a star, cut to strike where armour ends.",
		"plus": {"propre": true, "bonus_attack": 19, "bonus_special_skills": {2: 30}, "craft_duration": 1500}},
	{"base": 16, "fr": "Couteaux de lancer", "en": "Throwing knives", "image": "Couteaux de lancer", "bat": "21", "age": 2, "prix": {14: 3, 29: 2}, "pour": [18],
		"desc_fr": "Une ceinture de lames courtes, à lancer de près. Aucune munition à acheter.",
		"desc_en": "A belt of short blades thrown at close range. No ammunition to buy.",
		"plus": {"propre": true, "jet": "couteau", "category": 1, "skill_idx": 6, "cost_res_idx": 0, "cost_res_qty": 0.0, "attack_effect": 1, "attack_cooldown": 0, "bonus_attack": 11, "bonus_range": 72, "craft_duration": 450}},
	{"base": 16, "fr": "Shuriken", "en": "Shuriken", "image": "Shuriken", "bat": "22", "age": 3, "prix": {14: 4, 30: 2}, "pour": [48],
		"desc_fr": "Des étoiles d'acier lancées par deux. Aucune munition à acheter.",
		"desc_en": "Steel stars thrown two at a time. No ammunition to buy.",
		"plus": {"propre": true, "jet": "shuriken", "category": 1, "skill_idx": 6, "cost_res_idx": 0, "cost_res_qty": 0.0, "attack_effect": 1, "attack_cooldown": 0, "bonus_attack": 14, "bonus_range": 96, "craft_duration": 700, "extra_projectiles": 1.0}},
	{"base": 16, "fr": "Chakram", "en": "Chakram", "image": "Chakram", "bat": "22", "age": 4, "prix": {16: 3, 31: 3}, "pour": [48, 207],
		"desc_fr": "Un anneau tranchant qui blesse aussi les ennemis à côté de votre cible.",
		"desc_en": "A sharp ring that also wounds the enemies next to your target.",
		"plus": {"propre": true, "jet": "chakram", "category": 1, "skill_idx": 6, "cost_res_idx": 0, "cost_res_qty": 0.0, "attack_effect": 1, "attack_cooldown": 4, "bonus_attack": 24, "bonus_range": 104, "craft_duration": 1100}},
	# cannons
	{"base": 97, "fr": "Canon à main", "en": "Hand cannon", "image": "Canon a main", "bat": "37", "age": 4, "prix": {15: 5, 31: 3}, "pour": [87],
		"desc_fr": "Un petit canon porté à bout de bras. Le boulet éclate et blesse autour de lui. Consomme du soufre.",
		"desc_en": "A small cannon held at arm's length. The ball bursts and wounds around. Uses sulphur.",
		"plus": {"propre": true, "jet": "boulet", "appearance_file_m": "", "appearance_file_f": "", "attack_cooldown": 24, "bonus_attack": 42, "bonus_range": 120, "cost_res_qty": 1.0, "craft_duration": 1400, "bonus_special_skills": {}}},
	{"base": 97, "fr": "Couleuvrine", "en": "Culverin", "image": "Couleuvrine", "bat": "37", "age": 4, "prix": {15: 6, 31: 5}, "pour": [93],
		"desc_fr": "Un long canon de siège que l'on épaule. Il porte loin et enfonce les murs. Consomme du soufre.",
		"desc_en": "A long siege gun fired from the shoulder. It reaches far and breaks walls. Uses sulphur.",
		"plus": {"propre": true, "jet": "boulet", "appearance_file_m": "", "appearance_file_f": "", "attack_cooldown": 36, "bonus_attack": 60, "bonus_range": 190, "cost_res_qty": 2.0, "craft_duration": 2000, "bonus_special_skills": {}}},
	{"base": 97, "fr": "Mortier astral", "en": "Astral mortar", "image": "Mortier astral", "bat": "37", "age": 5, "prix": {16: 10, 32: 8}, "pour": [97],
		"desc_fr": "Un mortier dont l'obus souffle tout un groupe. Lent à recharger. Consomme du soufre.",
		"desc_en": "A mortar whose shell blows a whole group away. Slow to reload. Uses sulphur.",
		"plus": {"propre": true, "jet": "obus", "appearance_file_m": "", "appearance_file_f": "", "attack_cooldown": 50, "bonus_attack": 84, "bonus_range": 205, "cost_res_qty": 4.0, "craft_duration": 2800, "bonus_special_skills": {}}},
	# other blades
	{"base": 13, "fr": "Rapière", "en": "Rapier", "image": "Rapiere", "bat": "21", "age": 3, "prix": {14: 5, 30: 3}, "pour": [13],
		"desc_fr": "Une lame d'escrimeur : fine, précise, et prompte à parer.",
		"desc_en": "A fencer's blade: slender, precise and quick to parry.",
		"plus": {"propre": true, "bonus_attack": 15, "bonus_defense": 5, "bonus_special_skills": {2: 15}, "craft_duration": 900}},
	{"base": 14, "fr": "Faux de guerre", "en": "War scythe", "image": "Faux de guerre", "bat": "21", "age": 3, "prix": {2: 6, 30: 5}, "pour": [14],
		"desc_fr": "Une faux redressée pour la bataille, qui fauche tous ceux qui se tiennent devant vous.",
		"desc_en": "A scythe straightened for battle, which mows down all who stand before you.",
		"plus": {"propre": true, "bonus_attack": 25, "aoe_radius": 30, "attack_cooldown": 4, "attack_effect": 15, "craft_duration": 1100}},
	{"base": 39, "fr": "Katana", "en": "Katana", "image": "Katana", "bat": "21", "age": 4, "prix": {16: 5, 31: 5}, "pour": [105],
		"desc_fr": "Un sabre à deux mains plié cent fois. Ses coups critiques sont redoutables.",
		"desc_en": "A two-handed blade folded a hundred times. Its critical hits are fearsome.",
		"plus": {"propre": true, "category": 1, "skill_idx": 7, "attack_effect": 1, "attack_cooldown": 0, "bonus_attack": 28, "bonus_defense": 4, "bonus_special_skills": {2: 40}, "craft_duration": 1800}},
	# Techniques: what they leave on somebody...
	{"base": 160, "fr": "Campé", "en": "Braced", "image": "Cri de guerre", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 4, "attack_resistance": -1, "marque": "campe", "bonus_defense": 12, "bonus_armor": 4}},
	{"base": 160, "fr": "Enragé", "en": "Enraged", "image": "Rage", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "duration": 4, "attack_resistance": -1, "marque": "enrage", "bonus_attack": 16, "bonus_defense": -8, "bonus_speed": 1.0}},
	{"base": 160, "fr": "Lame empoisonnée", "en": "Envenomed", "image": "Lames empoisonnees", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 4, "attack_resistance": -1, "marque": "venin", "attack_cause_effect": 201}},
	{"base": 160, "fr": "Aveuglé", "en": "Blinded", "image": "Bombe fumigene", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "duration": 4, "attack_resistance": -1, "marque": "aveugle", "bonus_attack": -14, "bonus_speed": -1.0}},
	{"base": 160, "fr": "Abrité", "en": "Sheltered", "image": "Pylone protecteur", "bat": "", "age": -1, "prix": {}, "pour": [],
		"plus": {"secret": true, "bonus_speed": 0.0, "duration": 4, "attack_resistance": -1, "marque": "abrite", "bonus_defense": 10, "bonus_armor": 5}},
	# ...what warriors do
	{"base": 85, "fr": "Charge", "en": "Charge", "image": "Charge", "bat": "SALLE", "age": 2, "prix": {11: 4, 29: 2}, "pour": [],
		"desc_fr": "Technique : fonce sur votre adversaire, le heurte et le cloue sur place une seconde. Coûte de l'énergie.",
		"desc_en": "Technique: rush at your opponent, slam into them and pin them for a second. Costs energy.",
		"plus": {"skill_idx": 7, "craft_duration": 500, "cost_magic": 0.0, "cost_energy": 1.5, "cooldown": 12, "attack_resistance": -1, "ia": "guerrier",
			"magie": {"genre": "charge", "force": 36, "retient": 1.0, "portee": 190}}},
	{"base": 85, "fr": "Cri de guerre", "en": "War cry", "image": "Cri de guerre", "bat": "SALLE", "age": 2, "prix": {11: 4, 29: 2}, "pour": [],
		"desc_fr": "Technique : les ennemis proches se tournent vers vous. Vous gagnez 12 en défense pendant 8 secondes.",
		"desc_en": "Technique: enemies nearby turn to you. You gain 12 defence for 8 seconds.",
		"plus": {"skill_idx": 18, "craft_duration": 500, "cost_magic": 0.0, "cost_energy": 1.5, "cooldown": 20, "attack_resistance": -1, "ia": "garde",
			"magie": {"genre": "cri", "marque": "campe", "rayon": 130, "duree": 8}}},
	{"base": 85, "fr": "Tourbillon de lames", "en": "Blade whirl", "image": "Tourbillon de lames", "bat": "SALLE", "age": 3, "prix": {14: 6, 30: 3}, "pour": [],
		"desc_fr": "Technique : vous tournez 3 secondes sur vous-même et frappez tout ce qui vous entoure.",
		"desc_en": "Technique: you spin for 3 seconds and strike everything around you.",
		"plus": {"skill_idx": 7, "craft_duration": 900, "cost_magic": 0.0, "cost_energy": 2.5, "cooldown": 16, "attack_resistance": -1, "ia": "guerrier",
			"magie": {"genre": "tourbillon", "force": 30, "tours": 6, "rayon": 58, "duree": 3}}},
	{"base": 85, "fr": "Second souffle", "en": "Second wind", "image": "Second souffle", "bat": "SALLE", "age": 3, "prix": {11: 6, 30: 2}, "pour": [],
		"desc_fr": "Technique : quand vous êtes blessé, vous rend la moitié de la vie perdue et tout votre courage.",
		"desc_en": "Technique: when wounded, gives back half the life you lost and all your courage.",
		"plus": {"skill_idx": 18, "craft_duration": 900, "cost_magic": 0.0, "cost_energy": 3.0, "cooldown": 45, "attack_resistance": -1, "ia": "guerrier",
			"magie": {"genre": "souffle", "part": 0.5}}},
	{"base": 85, "fr": "Rage", "en": "Rage", "image": "Rage", "bat": "SALLE", "age": 4, "prix": {11: 8, 31: 3}, "pour": [],
		"desc_fr": "Technique : pendant 10 secondes, 16 en attaque et plus de vitesse, mais 8 de défense en moins.",
		"desc_en": "Technique: for 10 seconds, 16 more attack and more speed, but 8 less defence.",
		"plus": {"skill_idx": 10, "craft_duration": 1300, "cost_magic": 0.0, "cost_energy": 2.0, "cooldown": 30, "attack_resistance": -1, "ia": "guerrier",
			"magie": {"genre": "rage", "marque": "enrage", "duree": 10}}},
	{"base": 85, "fr": "Fracas", "en": "Shatter", "image": "Fracas", "bat": "SALLE", "age": 4, "prix": {14: 8, 31: 4}, "pour": [],
		"desc_fr": "Technique : frappe le sol. Les ennemis proches sont blessés et renversés deux secondes.",
		"desc_en": "Technique: strike the ground. Enemies nearby are wounded and knocked down for two seconds.",
		"plus": {"skill_idx": 8, "craft_duration": 1300, "cost_magic": 0.0, "cost_energy": 3.0, "cooldown": 22, "attack_resistance": -1, "ia": "guerrier",
			"magie": {"genre": "fracas", "force": 50, "retient": 2.0, "rayon": 84}}},
	# ...rogues and assassins
	{"base": 85, "fr": "Bombe fumigène", "en": "Smoke bomb", "image": "Bombe fumigene", "bat": "OMBRES", "age": 2, "prix": {25: 3, 29: 1}, "pour": [],
		"desc_fr": "Technique : un nuage de fumée où les ennemis perdent 14 en attaque et vous perdent de vue. Dure 6 secondes.",
		"desc_en": "Technique: a cloud of smoke where enemies lose 14 attack and lose sight of you. Lasts 6 seconds.",
		"plus": {"skill_idx": 6, "craft_duration": 500, "cost_magic": 0.0, "cost_energy": 1.5, "cooldown": 20, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "fumee", "marque": "aveugle", "rayon": 74, "duree": 6}}},
	{"base": 85, "fr": "Lames empoisonnées", "en": "Poisoned blades", "image": "Lames empoisonnees", "bat": "OMBRES", "age": 2, "prix": {0: 6, 29: 2}, "pour": [],
		"desc_fr": "Technique : enduit vos armes de poison pendant 12 secondes. Chaque blessure empoisonne.",
		"desc_en": "Technique: coats your weapons with poison for 12 seconds. Every wound poisons.",
		"plus": {"skill_idx": 6, "craft_duration": 500, "cost_magic": 0.0, "cost_energy": 1.5, "cooldown": 30, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "venin", "marque": "venin", "duree": 12}}},
	{"base": 85, "fr": "Pas de l'ombre", "en": "Shadow step", "image": "Pas de l ombre", "bat": "OMBRES", "age": 3, "prix": {11: 6, 30: 3}, "pour": [],
		"desc_fr": "Technique : vous disparaissez et resurgissez dans le dos de votre adversaire pour le frapper.",
		"desc_en": "Technique: you vanish and appear behind your opponent's back to strike.",
		"plus": {"skill_idx": 6, "craft_duration": 900, "cost_magic": 0.0, "cost_energy": 2.0, "cooldown": 12, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "ombre", "force": 46, "portee": 190}}},
	{"base": 85, "fr": "Voile d'ombre", "en": "Shadow veil", "image": "Voile d ombre", "bat": "OMBRES", "age": 3, "prix": {4: 8, 30: 3}, "pour": [],
		"desc_fr": "Technique : vous rend invisible 8 secondes. Le premier coup que vous portez est deux fois plus fort et vous révèle.",
		"desc_en": "Technique: makes you invisible for 8 seconds. Your first blow is twice as strong and reveals you.",
		"plus": {"skill_idx": 6, "craft_duration": 900, "cost_magic": 0.0, "cost_energy": 2.0, "cooldown": 35, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "voile", "duree": 8}}},
	{"base": 85, "fr": "Pluie de shurikens", "en": "Shuriken storm", "image": "Pluie de shurikens", "bat": "OMBRES", "age": 4, "prix": {14: 6, 31: 3}, "pour": [],
		"desc_fr": "Technique : lance une étoile d'acier sur chacun des six ennemis les plus proches.",
		"desc_en": "Technique: throws a steel star at each of the six nearest enemies.",
		"plus": {"skill_idx": 6, "craft_duration": 1300, "cost_magic": 0.0, "cost_energy": 2.5, "cooldown": 14, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "shurikens", "force": 44, "cibles": 6, "rayon": 150}}},
	{"base": 85, "fr": "Exécution", "en": "Execution", "image": "Execution", "bat": "OMBRES", "age": 5, "prix": {11: 8, 32: 4}, "pour": [],
		"desc_fr": "Technique : un coup précis, plus de deux fois plus fort si l'adversaire a perdu les deux tiers de sa vie.",
		"desc_en": "Technique: a precise blow, more than twice as strong if the opponent has lost two thirds of their life.",
		"plus": {"skill_idx": 6, "craft_duration": 1800, "cost_magic": 0.0, "cost_energy": 3.0, "cooldown": 18, "attack_resistance": -1, "ia": "ombre",
			"magie": {"genre": "grace", "force": 62, "seuil": 0.34, "fatal": 2.2, "portee": 70}}},
	# ...and engineers
	{"base": 85, "fr": "Barricade", "en": "Barricade", "image": "Barricade", "bat": "INGENIEUR", "age": 2, "prix": {2: 6, 28: 3}, "pour": [],
		"desc_fr": "Plan réutilisable : dresse pour 25 secondes des pieux que vos ennemis doivent contourner. Vos alliés passent.",
		"desc_en": "Reusable plan: raises stakes for 25 seconds that your enemies must walk round. Your allies pass.",
		"plus": {"skill_idx": 14, "craft_duration": 500, "cost_magic": 0.0, "cost_energy": 1.5, "cooldown": 25, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "barricade", "devant": 52, "longueur": 150, "duree": 25}}},
	{"base": 85, "fr": "Tourelle à arbalète", "en": "Crossbow turret", "image": "Tourelle a arbalete", "bat": "INGENIEUR", "age": 2, "prix": {2: 8, 29: 3}, "pour": [],
		"desc_fr": "Plan réutilisable : monte pour 60 secondes une tourelle qui tire sur les ennemis à portée. Trois tourelles par personne.",
		"desc_en": "Reusable plan: sets up for 60 seconds a turret that shoots enemies within range. Three turrets each.",
		"plus": {"skill_idx": 14, "craft_duration": 700, "cost_magic": 0.0, "cost_energy": 2.0, "cooldown": 25, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "tourelle", "tourelle": "arbalete", "duree": 60}}},
	{"base": 85, "fr": "Tourelle lance-flammes", "en": "Flame turret", "image": "Tourelle lance flammes", "bat": "INGENIEUR", "age": 3, "prix": {15: 4, 25: 4, 30: 2}, "pour": [],
		"desc_fr": "Plan réutilisable : monte pour 60 secondes une tourelle de courte portée qui brûle les ennemis groupés. Trois tourelles par personne.",
		"desc_en": "Reusable plan: sets up for 60 seconds a short-range turret that burns grouped enemies. Three turrets each.",
		"plus": {"skill_idx": 14, "craft_duration": 1100, "cost_magic": 0.0, "cost_energy": 2.5, "cooldown": 30, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "tourelle", "tourelle": "feu", "duree": 60}}},
	{"base": 85, "fr": "Pylône protecteur", "en": "Guardian pylon", "image": "Pylone protecteur", "bat": "INGENIEUR", "age": 3, "prix": {14: 6, 30: 4}, "pour": [],
		"desc_fr": "Plan réutilisable : dresse pour 45 secondes un pylône. Les alliés proches gagnent 10 en défense et 5 en armure. Trois tourelles par personne.",
		"desc_en": "Reusable plan: raises a pylon for 45 seconds. Allies nearby gain 10 defence and 5 armour. Three turrets each.",
		"plus": {"skill_idx": 14, "craft_duration": 1100, "cost_magic": 0.0, "cost_energy": 2.5, "cooldown": 35, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "tourelle", "tourelle": "pylone", "duree": 45, "marque": "abrite", "rayon": 110}}},
	{"base": 85, "fr": "Tourelle-canon", "en": "Cannon turret", "image": "Tourelle canon", "bat": "INGENIEUR", "age": 4, "prix": {15: 6, 31: 4}, "pour": [],
		"desc_fr": "Plan réutilisable : monte pour 60 secondes un canon dont les boulets éclatent au milieu des ennemis. Trois tourelles par personne.",
		"desc_en": "Reusable plan: sets up for 60 seconds a cannon whose balls burst among the enemies. Three turrets each.",
		"plus": {"skill_idx": 14, "craft_duration": 1500, "cost_magic": 0.0, "cost_energy": 3.0, "cooldown": 40, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "tourelle", "tourelle": "canon", "duree": 60}}},
	{"base": 85, "fr": "Bobine de foudre", "en": "Lightning coil", "image": "Bobine de foudre", "bat": "INGENIEUR", "age": 5, "prix": {15: 6, 32: 5}, "pour": [],
		"desc_fr": "Plan réutilisable : dresse pour 60 secondes une bobine qui foudroie de loin. Trois tourelles par personne.",
		"desc_en": "Reusable plan: raises for 60 seconds a coil that strikes from afar. Three turrets each.",
		"plus": {"skill_idx": 14, "craft_duration": 2000, "cost_magic": 0.0, "cost_energy": 3.5, "cooldown": 45, "attack_resistance": -1, "ia": "ingenieur",
			"magie": {"genre": "tourelle", "tourelle": "foudre", "duree": 60}}},
	{"base": 147, "fr": "Filet", "en": "Net trap", "image": "Filet", "bat": "INGENIEUR", "age": 2, "prix": {11: 2, 28: 1}, "pour": [],
		"desc_fr": "Un filet caché qui se referme sur tous les ennemis proches et les retient 5 secondes. Il blesse à peine.",
		"desc_en": "A hidden net that closes on every enemy nearby and holds them for 5 seconds. It hardly wounds.",
		"plus": {"craft_duration": 450, "piege": {"image": 5, "force": 12, "retient": 5.0, "rayon": 48}}},
	{"base": 147, "fr": "Catapulte à ressort", "en": "Spring trap", "image": "Piege a ressort", "bat": "INGENIEUR", "age": 3, "prix": {14: 3, 30: 1}, "pour": [],
		"desc_fr": "Une dalle sur ressort qui envoie l'ennemi en l'air.",
		"desc_en": "A slab on a spring that throws the enemy into the air.",
		"plus": {"craft_duration": 500, "piege": {"image": 6, "force": 40, "retient": 0.0, "envol": true, "effet": 13}}},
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
	Grimoire.creer()
	Techniques.creer()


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
	if o.has("magie"):   # nothing of the spell it is copied from
		o.merge({"create_obj": -1, "create_obj_ally": -1, "create_obj_enemy": -1, "duration": 0, "qty": 0.0, "aoe_radius": 0}, true)
	if o.has("sort") or o.has("magie"):   # cast, not held: the bonuses of the weapon it is copied from go
		o.merge({"usable": true, "single_use": false, "xp": 2.0, "bonus_attack": 0, "bonus_range": 0, "use_range": 0,
			"projectile_race": -1, "projectile_raw": "", "attack_cause_effect": -1, "attack_effect": -1}, true)


## The best alloy of a recipe: it gives the object its colour
static func _alliage(l: Dictionary) -> int:
	return int((l["prix"] as Dictionary).keys().max()) if not (l["prix"] as Dictionary).is_empty() else -1


static func est(objet: int) -> bool:
	return objet >= premier and objet < premier + LISTE.size() and premier > 0


static func est_materiau(ressource: int) -> bool:
	return (ressource >= BOIS_RENFORCE and ressource <= QUINTESSENCE) or ressource == Grimoire.VELIN


## The castle neither starts with it nor swaps for it, nobody eats it by chance
static func hors_echange(ressource: int) -> bool:
	return est_materiau(ressource) or ressource == Auberge.REPAS


## A shop that works several materials together, the inn too
static func est_atelier(type_batiment: int) -> bool:
	return Auberge.est_auberge(type_batiment) or Grimoire.est_scriptorium(type_batiment) or type_batiment >= 0 and ATELIERS.any(func(id: String) -> bool: return int(GameDB.building_id_map.get(id, -1)) == type_batiment)


## The buildings of the custom worlds only, which nobody takes up by chance
static func a_part(type_batiment: int) -> bool:
	return est_atelier(type_batiment) or Grimoire.est_ecole(type_batiment)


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
	Equilibre.appliquer(voulu)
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
	if Auberge.est_auberge(type_batiment) or Grimoire.est_scriptorium(type_batiment):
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
	if (S.duree_partie / 600 + p.id) % 3 != 0 and not Grimoire.est_ecole(type_batiment):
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
	if tex == null or bool(GameDB.objects[objet].get("propre", false)):   # drawn in its own colours
		return tex
	var alliage: int = int(GameDB.objects[objet]["alliage"])
	var cle: Array = [tex, alliage]
	if not _images.has(cle):
		var t: Array = TEINTES[alliage]
		var img: Image = Epiques.image_nette(tex, AppearanceComposer.FINESSE)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.0:
					var l: float = sqrt(c.get_luminance())
					var v: Color = (t[0] as Color).lerp(t[1], l * 2.0) if l < 0.5 else (t[1] as Color).lerp(t[2], l * 2.0 - 1.0)
					img.set_pixel(x, y, Color(c.lerp(v, 0.8), c.a))
		img.resize(img.get_width() * AppearanceComposer.FINESSE, img.get_height() * AppearanceComposer.FINESSE, Image.INTERPOLATE_NEAREST)
		_images[cle] = ImageTexture.create_from_image(img)
	return _images[cle]
