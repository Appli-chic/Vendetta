class_name Equilibre
extends RefCounted
## Corrections to objects and creatures of the VB game which measured too weak
## for their age and price (1 against 1, same people, same armour). Only in
## custom worlds: the scenarios keep the figures of VB.
## Alloys, spells and what they call are written with their own figures.

## object (index in GameDB.objects) -> its characteristics
const OBJETS: Dictionary = {
	12: {"bonus_attack": 7},             # dagger
	59: {"bonus_attack": 10},            # weakening dagger
	163: {"bonus_attack": 12},           # crystal dagger
	200: {"bonus_attack": 16, "sell_price": 420},           # deadly dagger
	48: {"bonus_attack": 14},            # composite bow
	49: {"bonus_attack": 18},            # heavy crossbow
	207: {"bonus_attack": 17},           # three-string bow
	208: {"bonus_attack": 21},           # repeating crossbow
	85: {"bonus_attack": 20},            # frost orb
	87: {"bonus_attack": 20},            # arquebus
	31: {"bonus_attack": 24},            # blaze
	84: {"bonus_attack": 15},            # lightning
	102: {"bonus_attack": 14},           # war flail
	209: {"bonus_attack": 20},           # fire mace
	210: {"bonus_attack": 54, "bonus_defense": -10, "attack_cooldown": 14},   # crusher
	211: {"bonus_attack": 34},           # razorback
	221: {"bonus_attack": 30, "bonus_defense": 6},   # glaive
}
## race -> its characteristics
const RACES: Dictionary = {
	30: {"attack": 36, "coef_hp": 5.0},   # stone golem
	70: {"attack": 44, "coef_hp": 6.5},   # crystal golem
	79: {"attack": 66, "coef_hp": 28.0},  # gold golem, dearer than the steel one
}

static var _avant: Array = []          # [dictionary, characteristic, value of VB]


static func appliquer(oui: bool) -> void:
	for a: Array in _avant:
		a[0][a[1]] = a[2]
	_avant = []
	if not oui:
		return
	for paire: Array in [[OBJETS, GameDB.objects], [RACES, GameDB.races]]:
		for n: int in paire[0]:
			var d: Dictionary = paire[1][n]
			for c: String in paire[0][n]:
				_avant.append([d, c, d.get(c, 0)])
				d[c] = paire[0][n][c]
