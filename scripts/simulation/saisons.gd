class_name Saisons
extends RefCounted
## Seasons and weather (not in the VB game), in the custom worlds, those with
## world events. Winter: crops hardly grow (fish does not mind) and the ground turns white. Rain (snow
## in winter) puts out the fires of the damaged houses, which otherwise lose life.
## Both follow from the length of the game and EvenementsMonde's "graine", drawn
## once per world: every player and every save finds the same weather.

const PRINTEMPS: int = 0
const ETE: int = 1
const AUTOMNE: int = 2
const HIVER: int = 3

const DUREE_SAISON: float = 600.0      # s of play; the game starts in spring
const DUREE_METEO: float = 90.0        # s: the weather is drawn again that often
const FONDU: float = 8.0               # s for the rain to come or go
const CHANCE_PLUIE: Array[float] = [0.35, 0.15, 0.45, 0.45]   # by season; snow in winter
const ENNEIGEMENT: float = 75.0        # s for the snow to cover the ground, or to melt

# ---- Fires (houses under half their life, as in the VB game, where they were harmless)
const SEUIL_FEU: float = 0.5
const RESTE_FEU: float = 0.1           # a fire alone never destroys a house
const DUREE_FEU: float = 240.0         # s to burn from SEUIL_FEU to RESTE_FEU

## [title, text] in French, then English
const TEXTES: Dictionary = {
	"saison_0": [["Le printemps", "La neige fond, les cultures repartent"], ["Spring", "The snow melts, the crops grow again"]],
	"saison_1": [["L'été", "Peu de pluie : gare aux incendies"], ["Summer", "Little rain: beware of fires"]],
	"saison_2": [["L'automne", "La pluie revient, faites vos réserves avant l'hiver"], ["Autumn", "The rain is back, stock up before winter"]],
	"saison_3": [["L'hiver", "Plus rien ne pousse ou presque : la pêche nourrit les villages"], ["Winter", "Hardly anything grows: fishing feeds the villages"]],
}
const NOMS: Array = [["Printemps", "Spring"], ["Eté", "Summer"], ["Automne", "Autumn"], ["Hiver", "Winter"]]


## How fast the crops (EvenementsMonde.CULTURES) grow
static func rendement(saison: int) -> float:
	# TODO(you): the farmers' year; a rich autumn would make up for a hard winter
	return 0.15 if saison == HIVER else 1.0


# ================================================================ calendar
static func actives(S: GameSimulation) -> bool:
	return not S.evenement.is_empty()


static func _secondes(S: GameSimulation) -> float:
	return float(S.duree_partie) / maxf(1.0, S.speed_hz)


static func _saison_a(secondes: float) -> int:
	return int(secondes / DUREE_SAISON) % 4


static func saison(S: GameSimulation) -> int:
	return _saison_a(_secondes(S))


static func coef_recolte(S: GameSimulation, ressource: int) -> float:
	return rendement(saison(S)) if actives(S) and EvenementsMonde.CULTURES.has(ressource) else 1.0


## Part of the ground under the snow, 0 to 1
static func neige(S: GameSimulation) -> float:
	if not actives(S):
		return 0.0
	var t: float = _secondes(S)
	var dans: float = fmod(t, DUREE_SAISON)
	if _saison_a(t) == HIVER:
		return clampf(dans / ENNEIGEMENT, 0.0, 1.0)
	if _saison_a(t) == PRINTEMPS and t >= DUREE_SAISON:   # not in the first spring
		return clampf(1.0 - dans / ENNEIGEMENT, 0.0, 1.0)
	return 0.0


# ================================================================ weather
static func _pleut(S: GameSimulation, periode: int) -> bool:
	if periode < 1:
		return false   # a dry start
	var de: float = float(hash([int(S.evenement.get("graine", 0)), periode]) % 10000) / 10000.0
	return de < CHANCE_PLUIE[_saison_a(periode * DUREE_METEO)]


## Strength of the rain (or of the snowfall in winter), 0 to 1
static func pluie(S: GameSimulation) -> float:
	if not actives(S):
		return 0.0
	var t: float = _secondes(S)
	var periode: int = int(t / DUREE_METEO)
	if not _pleut(S, periode):
		return 0.0
	var f: float = 1.0
	var dans: float = t - periode * DUREE_METEO
	if not _pleut(S, periode - 1):
		f = minf(f, dans / FONDU)
	if not _pleut(S, periode + 1):
		f = minf(f, (DUREE_METEO - dans) / FONDU)
	return clampf(f, 0.0, 1.0)


## "Winter, snow"
static func nom(S: GameSimulation) -> String:
	var a: int = 1 if GameDB.lang_idx == 1 else 0
	var n: String = NOMS[saison(S)][a]
	if pluie(S) > 0.0:
		n += " - " + ((["neige", "snow"] if saison(S) == HIVER else ["pluie", "rain"])[a] as String)
	return n


# ================================================================ fires
static func brule(h: VendettaBuilding) -> bool:
	return h.built and not h.eteinte and h.get_vie() > 0.0 and h.get_vie() < h.max_hp * SEUIL_FEU


## Every 10 ticks, with the world events
static func actualiser(S: GameSimulation) -> void:
	if not actives(S):
		return
	var pas: float = 10.0 / maxf(1.0, S.speed_hz)
	var s: int = saison(S)
	if S.duree_partie > 10 and s != _saison_a(_secondes(S) - pas):
		S.evenement_annonce.emit({"cle": "saison_%d" % s, "nom": ""})
	var averse: bool = pluie(S) >= 0.5
	for h in S.houses:
		if h.eteinte and h.get_vie() >= h.max_hp * SEUIL_FEU:
			h.eteinte = false   # repaired: it may burn again one day
		if not brule(h):
			continue
		if averse:
			h.eteinte = true
		elif h.hp > h.max_hp * RESTE_FEU:
			h.hp = maxf(h.max_hp * RESTE_FEU, h.hp - h.max_hp * (SEUIL_FEU - RESTE_FEU) * pas / DUREE_FEU)


## A new blow lights the fire again, unless it rains
static func rallumer(S: GameSimulation, h: VendettaBuilding) -> void:
	if h.eteinte and pluie(S) < 0.5:
		h.eteinte = false
