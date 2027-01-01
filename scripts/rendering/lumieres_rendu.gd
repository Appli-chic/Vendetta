class_name LumieresRendu
extends RefCounted
## At night the light comes from things one can see (not in the VB game): torches
## and lanterns on the fronts, braziers of the forges, candles of the churches,
## crystals of the mages, green flames of the dead, camp fires... They hang there
## by day too, out; at dusk they are lit one house after the other. The windows
## shine when somebody is in.
## Only drawn, never seen by the simulation: everything follows from the building,
## the hour and the renderer's clock.

const IMAGE: String = "res://assets/images/Decors/Lumieres.png"   # our own: 32x48, out then 4 flames, a row for each
const CELLULE := Vector2(32.0, 48.0)
const PAR_PIXEL: float = 3.0           # its pixels for one of the world, as those of BatimentsMZ
const BATTEMENT: float = 8.0           # flames per second

## kind -> its row, its light, how high above its feet it burns (world px), how
## far it reaches on the ground and how strong
const SORTES: Dictionary = {
	"torche": {"rang": 0, "couleur": Color(1.0, 0.56, 0.20), "haut": 11.0, "portee": 40.0, "force": 1.0},
	"lanterne": {"rang": 1, "couleur": Color(1.0, 0.68, 0.32), "haut": 9.0, "portee": 36.0, "force": 0.9},
	"poteau": {"rang": 2, "couleur": Color(1.0, 0.68, 0.32), "haut": 12.0, "portee": 42.0, "force": 0.9},
	"brasero": {"rang": 3, "couleur": Color(1.0, 0.50, 0.16), "haut": 9.0, "portee": 50.0, "force": 1.15},
	"bougies": {"rang": 4, "couleur": Color(1.0, 0.74, 0.40), "haut": 6.0, "portee": 28.0, "force": 0.75},
	"cristal": {"rang": 5, "couleur": Color(0.35, 0.62, 1.0), "haut": 7.0, "portee": 40.0, "force": 1.0},
	"verte": {"rang": 6, "couleur": Color(0.36, 1.0, 0.46), "haut": 11.0, "portee": 40.0, "force": 0.85},
	"feu": {"rang": 7, "couleur": Color(1.0, 0.52, 0.17), "haut": 6.0, "portee": 56.0, "force": 1.2},
	"violette": {"rang": 8, "couleur": Color(0.72, 0.42, 1.0), "haut": 9.0, "portee": 38.0, "force": 0.95},
	# what already shines in the drawing itself
	"lampe": {"rang": -1, "couleur": Color(1.0, 0.86, 0.55), "haut": 0.0, "portee": 46.0, "force": 0.9},
	"lave": {"rang": -1, "couleur": Color(1.0, 0.36, 0.10), "haut": 0.0, "portee": 44.0, "force": 1.0},
	"magie": {"rang": -1, "couleur": Color(0.35, 0.62, 1.0), "haut": 0.0, "portee": 40.0, "force": 0.9},
}

## What hangs on the front of the shops (BatimentsMZ._boutique): "lanterne" for
## those which are not named
const FACADES: Dictionary = {
	"Forge": "torche", "Forge d ecailles": "torche", "Forge imperiale": "torche", "Forge runique": "cristal",
	"Fonderie": "torche", "Grande fonderie": "torche", "Armurerie": "torche", "Armurerie imperiale": "torche",
	"Arsenal": "torche", "Archerie": "torche", "Atelier de renfort": "torche", "Atelier tectonique": "torche",
	"Baraquement": "torche", "Caserne": "torche", "Guilde de l'ordre": "torche", "Eglise": "torche", "Sanctuaire": "torche",
	"Laboratoire astral": "cristal", "Laboratoire d'ether": "cristal", "Guilde de magie": "cristal", "Academie elementaire": "cristal", "Ecole aquavitae": "cristal",
	"Guilde du chaos": "violette", "Cercle des invocateurs": "violette", "Laboratoire d'elixirs": "violette", "Laboratoire": "violette",
	"Ossuaire": "verte", "Necropole": "verte", "Salle d armes": "torche", "Repaire des ombres": "violette", "Atelier d ingenieur": "torche",
}
## What stands on the ground before the front, on the side of the yard
const DEVANT: Dictionary = {
	"Forge": "brasero", "Forge d ecailles": "brasero", "Forge imperiale": "brasero", "Forge runique": "brasero", "Fonderie": "brasero", "Grande fonderie": "brasero",
	"Eglise": "bougies", "Sanctuaire": "bougies", "Guilde de l'ordre": "bougies",
}
## The other buildings, and the fronts which leave no room at the usual height:
## [kind, feet in pixels of their drawing]
const PLACES: Dictionary = {
	"Caserne": [["torche", Vector2(26, 198)], ["torche", Vector2(118, 198)]],
	"Scierie": [["lanterne", Vector2(112, 176)]],
	"Ferme de ble": [["lanterne", Vector2(162, 192)], ["poteau", Vector2(134, 236)]],
	"Ferme d'orge": [["lanterne", Vector2(162, 192)], ["poteau", Vector2(134, 236)]],
	"Elevage": [["lanterne", Vector2(182, 168)]],
	"Bergerie": [["lanterne", Vector2(18, 210)], ["lanterne", Vector2(78, 210)]],
	"Ecurie": [["lanterne", Vector2(84, 160)]],
	"Carriere de pierre": [["feu", Vector2(80, 190)], ["torche", Vector2(162, 168)]],
	"Tour de defense": [["torche", Vector2(36, 200)], ["torche", Vector2(108, 200)]],
	"Phare arcanique": [["cristal", Vector2(72, 150)]],
	"Marche": [["poteau", Vector2(142, 140)], ["poteau", Vector2(12, 282)], ["feu", Vector2(200, 278)]],
	"Quartier general": [["brasero", Vector2(100, 150)], ["brasero", Vector2(188, 150)]],
	"Nid de dragons": [["brasero", Vector2(20, 100)], ["brasero", Vector2(124, 100)]],
	"Palais": [["lampe", Vector2(100, 345)], ["lampe", Vector2(128, 345)], ["lampe", Vector2(352, 345)], ["lampe", Vector2(380, 345)], ["torche", Vector2(210, 264)], ["torche", Vector2(270, 264)]],
}
## The classic sheets (no MZ design), and every building when the MZ sheets are
## not there: shares of the footprint
const CLASSIQUES: Dictionary = {
	"Acierie": [["brasero", Vector2(0.14, 1.0)], ["torche", Vector2(0.86, 0.86)]],
	"Ecole de pyromagie": [["lave", Vector2(0.417, 0.60)], ["lave", Vector2(0.632, 0.60)], ["brasero", Vector2(0.12, 1.0)], ["brasero", Vector2(0.88, 1.0)]],   # its two flames
	"Orfevrerie": [["lanterne", Vector2(0.385, 0.84)], ["lanterne", Vector2(0.615, 0.84)]],
	"": [["poteau", Vector2(0.08, 1.0)], ["poteau", Vector2(0.92, 1.0)]],
}
## The castles by people and age (their drawing measures the footprint): the
## things there are as small as their towers
const TAILLE_CHATEAU: float = 0.62
const CHATEAUX: Dictionary = {
	"Humains": [
		[["torche", Vector2(52, 118)], ["torche", Vector2(76, 118)], ["feu", Vector2(64, 72)]],
		[["torche", Vector2(44, 118)], ["torche", Vector2(62, 118)]],
		[["lanterne", Vector2(54, 88)], ["lanterne", Vector2(76, 88)], ["poteau", Vector2(50, 116)], ["poteau", Vector2(78, 116)]],
		[["torche", Vector2(54, 118)], ["torche", Vector2(74, 118)], ["torche", Vector2(24, 116)], ["torche", Vector2(104, 116)]],
		[["torche", Vector2(52, 116)], ["torche", Vector2(74, 116)], ["torche", Vector2(16, 112)], ["torche", Vector2(110, 112)], ["torche", Vector2(63, 84)]],
	],
	"Animaux": [[["feu", Vector2(70, 58)], ["feu", Vector2(78, 108)], ["poteau", Vector2(38, 58)]]],
	"BetesSauvages": [[["torche", Vector2(44, 122)], ["torche", Vector2(86, 122)]]],
	"MortsVivants": [[["verte", Vector2(52, 118)], ["verte", Vector2(72, 118)], ["verte", Vector2(24, 116)]]],
	"Sorciers": [[["cristal", Vector2(54, 118)], ["cristal", Vector2(74, 118)], ["magie", Vector2(64, 44)]]],
	"HommesBetes": [[["feu", Vector2(66, 90)], ["torche", Vector2(42, 112)], ["torche", Vector2(90, 112)]]],
	"Technologistes": [[["cristal", Vector2(44, 118)], ["cristal", Vector2(66, 118)]]],
	"Sylvestres": [[["poteau", Vector2(64, 92)], ["lanterne", Vector2(36, 98)], ["lanterne", Vector2(98, 98)]]],
	"Pillards": [[["feu", Vector2(40, 124)], ["torche", Vector2(76, 116)]]],
	"Imperiaux": [[["torche", Vector2(54, 118)], ["torche", Vector2(74, 118)], ["torche", Vector2(24, 116)], ["torche", Vector2(104, 116)]]],
	"Demons": [[["violette", Vector2(48, 112)], ["violette", Vector2(80, 112)], ["brasero", Vector2(54, 126)], ["brasero", Vector2(74, 126)]]],
	"Elementaux": [[["magie", Vector2(63, 114)], ["cristal", Vector2(44, 56)], ["cristal", Vector2(84, 56)]]],
	"Dragons": [[["lave", Vector2(66, 48)]]],
}
## The lairs (RepairesMZ.camp), by people: pixels of a footprint of 128
const REPAIRES: Dictionary = {
	2: [["torche", Vector2(42, 88)], ["torche", Vector2(90, 88)], ["feu", Vector2(66, 122)]],
	3: [["verte", Vector2(36, 78)], ["verte", Vector2(94, 78)], ["bougies", Vector2(66, 124)]],
	4: [["magie", Vector2(16, 66)], ["magie", Vector2(110, 66)], ["magie", Vector2(64, 104)], ["magie", Vector2(64, 24)]],
	5: [["feu", Vector2(38, 82)], ["torche", Vector2(86, 72)]],
	8: [["feu", Vector2(64, 122)], ["torche", Vector2(42, 60)], ["torche", Vector2(86, 60)]],
	10: [["lave", Vector2(20, 26)], ["lave", Vector2(108, 26)], ["lave", Vector2(64, 108)]],
	12: [["brasero", Vector2(20, 84)], ["brasero", Vector2(64, 126)]],
}
## The neutral markets, from their place
const MARCHES: Array = [["poteau", Vector2(-24, 2)], ["poteau", Vector2(32, 0)], ["feu", Vector2(-20, 40)], ["poteau", Vector2(78, 32)]]

static var _tex: Texture2D = null
static var _points: Dictionary = {}    # building type and stage -> [[kind, feet from the corner, world px], ...]
static var _vitres: Dictionary = {}    # the same -> texture of the panes, or null


# ================================================================ places
static func _cle(h: VendettaBuilding) -> Vector2i:
	return Vector2i(h.building_type, h.get_visual_state())


static func _releve(h: VendettaBuilding) -> Dictionary:
	var bd: Dictionary = GameDB.buildings[h.building_type]
	if int(bd.get("anim_frames", 1)) > 1:   # a classic animated sheet, as in AppearanceComposer
		return {}
	return BatimentsMZ.releve(str(bd.get("image", "")), int(bd.get("width", 64)), int(bd.get("height", 64)), int(bd.get("build_stages", 5)) + 1, h.get_visual_state())


## The lights of a finished building: [kind, feet from its corner in world px]
static func points(h: VendettaBuilding) -> Array:
	var cle: Vector2i = _cle(h)
	if not _points.has(cle):
		var bd: Dictionary = GameDB.buildings[h.building_type]
		_points[cle] = _placer(str(bd.get("image", "")), _releve(h), Vector2(h.width, h.height))
	return _points[cle]


static func _placer(nom: String, releve: Dictionary, emprise: Vector2) -> Array:
	var out: Array = []
	if releve.is_empty():
		if nom != "Tour a torche" and nom != "Phare arcanique":   # they have their own flame
			for p in CLASSIQUES.get(nom, CLASSIQUES[""]):
				out.append([p[0], (p[1] as Vector2) * emprise])
		return out
	var k: Vector2 = emprise / Vector2(releve["taille"])
	var places: Array = PLACES[nom] if PLACES.has(nom) else _sur_facade(nom, releve["facade"]) if not (releve["facade"] as Dictionary).is_empty() else []
	for p in places:
		out.append([p[0], (p[1] as Vector2) * k])
	return out


## On a front: one each side of the door, between it and the windows when the
## wall is wide enough there, else on its corner posts
static func _sur_facade(nom: String, f: Dictionary) -> Array:
	var sorte: String = FACADES.get(nom, "lanterne")
	var porte: Vector2i = f["porte"]
	var g: int = f["gauche"]
	var d: int = f["droite"]
	for b: Vector2i in f["baies"]:
		if b.y < porte.x:
			g = maxi(g, b.y)
		elif b.x > porte.y:
			d = mini(d, b.x)
	var xg: float = (g + porte.x) * 0.5 if porte.x - g >= 18 else f["gauche"] + 11.0
	var xd: float = (d + porte.y) * 0.5 if d - porte.y >= 18 else f["droite"] - 11.0
	var pied: float = minf(float(f["mur"]) + 62.0, float(f["bas"]) - 26.0)
	var out: Array = [[sorte, Vector2(xg, pied)], [sorte, Vector2(xd, pied)]]
	if DEVANT.has(nom):
		out.append([DEVANT[nom], Vector2(f["gauche"] + 22.0 if int(f["cour"]) > 0 else f["droite"] - 22.0, float(f["bas"]) - 1.0)])
	return out


static func chateau(cs: VendettaBuilding, fief: Fief) -> Array:
	if fief.repaire and RepairesMZ.camp(fief.people_idx, cs.width, cs.height) != null:
		return REPAIRES.get(fief.people_idx, [])
	var ages: Array = CHATEAUX.get(str(GameDB.peoples[fief.people_idx].get("image", "")), [])
	return ages[clampi(fief.age, 0, ages.size() - 1)] if not ages.is_empty() else []


# ================================================================ drawing
## How lit the lights of a building are, 0 to 1: at dusk each has its own moment
static func allume(id: int, nuit: float) -> float:
	var seuil: float = 0.08 + 0.32 * float(hash(id * 31 + 7) & 255) / 255.0
	return clampf((nuit - seuil) / 0.08, 0.0, 1.0)


static func eclaire(h: VendettaBuilding) -> bool:
	return h.built and h.hp > 0.0 and h.is_visible() and not Saisons.brule(h)


static func _source(rang: int, colonne: int) -> Rect2:
	return Rect2(Vector2(colonne, rang) * CELLULE, CELLULE)


static func _flamme(temps: float, graine: float) -> int:
	return 1 + posmod(int(temps * BATTEMENT + graine * 1.7), 4)


## The things themselves, with their flame. In the world, under the night.
static func dessiner(ci: CanvasItem, coin: Vector2, places: Array, temps: float, feu: float, taille: float = 1.0) -> void:
	if _tex == null:
		if not ResourceLoader.exists(IMAGE):
			return
		_tex = load(IMAGE)
	var t: Vector2 = CELLULE / PAR_PIXEL * taille
	for p in places:
		var rang: int = SORTES[p[0]]["rang"]
		if rang < 0:
			continue
		var r := Rect2(coin + p[1] - Vector2(t.x * 0.5, t.y), t)
		ci.draw_texture_rect_region(_tex, r, _source(rang, 0))
		if feu > 0.0:
			ci.draw_texture_rect_region(_tex, r, _source(rang, _flamme(temps, r.position.x)), Color(1.0, 1.0, 1.0, feu))


## Additive, over the night: each flame bright, its glow round it, and the ground
## it shows below, `sol` being where the wall meets it
static func eclairer(couche: CanvasItem, halo: Mesh, coin: Vector2, places: Array, temps: float, feu: float, sol: float, taille: float = 1.0) -> void:
	if feu <= 0.0:
		return
	var t: Vector2 = CELLULE / PAR_PIXEL * taille
	for p in places:
		var s: Dictionary = SORTES[p[0]]
		var pied: Vector2 = coin + p[1]
		var c: Color = s["couleur"]
		var f: float = float(s["force"]) * feu * (0.92 + 0.05 * sin(temps * 9.0 + pied.x) + 0.03 * sin(temps * 23.0 + pied.y))
		var foyer: Vector2 = pied - Vector2(0.0, float(s["haut"]) * taille)
		var l: float = float(s["portee"]) * lerpf(1.0, taille, 0.7)
		couche.draw_mesh(halo, null, Transform2D(0.0, Vector2(l, l * 0.62), 0.0, Vector2(pied.x, maxf(pied.y, sol))), Color(c, 0.30 * f))
		couche.draw_mesh(halo, null, Transform2D(0.0, Vector2(l, l) * 0.42, 0.0, foyer), Color(c, 0.50 * f))
		if int(s["rang"]) >= 0 and _tex != null:
			couche.draw_texture_rect_region(_tex, Rect2(pied - Vector2(t.x * 0.5, t.y), t), _source(s["rang"], _flamme(temps, pied.x - t.x * 0.5)), Color(1.0, 1.0, 1.0, 0.75 * feu))


## Additive: the panes of a house with somebody in; `fete`, 0 to 1: a tavern and
## its drinkers, whose windows light the street
static func fenetres(couche: CanvasItem, halo: Mesh, h: VendettaBuilding, nuit: float, temps: float, fete: float) -> void:
	var cle: Vector2i = _cle(h)
	if not _vitres.has(cle):
		var img: Image = _releve(h).get("vitres")
		var u: Rect2i = img.get_used_rect() if img != null else Rect2i()
		_vitres[cle] = [ImageTexture.create_from_image(img.get_region(u)), Rect2(Vector2(u.position) / Vector2(img.get_size()), Vector2(u.size) / Vector2(img.get_size()))] if u.has_area() else null
	if _vitres[cle] == null:
		return
	var part: Rect2 = _vitres[cle][1]
	var emprise := Vector2(h.width, h.height)
	var r := Rect2(Vector2(h.x, h.y) + part.position * emprise, part.size * emprise)
	var vacille: float = 0.94 + 0.06 * sin(temps * 5.0 + float(h.x) * 0.37)
	couche.draw_texture_rect(_vitres[cle][0], r, false, Color(1.0, 1.0, 1.0, nuit * vacille * (0.75 + 0.25 * fete)))
	var l := Vector2(r.size.x * 0.5 + 16.0 + 14.0 * fete, r.size.y * 0.5 + 12.0 + 10.0 * fete)
	couche.draw_mesh(halo, null, Transform2D(0.0, l, 0.0, r.get_center() + Vector2(0.0, 6.0 * fete)), Color(1.0, 0.66, 0.30, nuit * vacille * (0.16 + 0.34 * fete)))
