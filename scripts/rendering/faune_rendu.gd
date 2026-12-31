class_name FauneRendu
extends RefCounted
## The wild animals (Faune), the tame wolf and the mule of the caravans.

const IMAGES: Array[String] = ["Lapins/Lapin", "Cerfs/Cerf", "Sangliers/Sanglier", "Loups/Loup", "Ours/Ours", "Convois/Caravane"]   # per species, then the mule and its waggon
const MULE: int = 5


## The body is the mule's, whatever it pulls: the picture is moved back by the
## waggon, for each direction (0, up, right, down, left)
const ATTELAGE: Array[Vector2] = [Vector2.ZERO, Vector2(0, 66), Vector2(-44, 0), Vector2.ZERO, Vector2(44, 0)]
const HAUT_CONVOI: Array[int] = [0, 104, 64, 88, 64]   # px drawn, from the bottom of the picture


## Where the caravan looks; standing still, it keeps behind its merchant
static func _sens(c: VendettaCharacter) -> int:
	if c.facing > 0 and c.facing < 5:
		return c.facing
	if c.id >= Caravanes.MULE and VB.sim != null:
		var v := Vector2(VB.sim.characters[c.id - Caravanes.MULE + Caravanes.MARCHAND].x - c.x, VB.sim.characters[c.id - Caravanes.MULE + Caravanes.MARCHAND].y - c.y)
		if v.length() > 6.0:
			return (2 if v.x > 0.0 else 4) if absf(v.x) >= absf(v.y) else (3 if v.y > 0.0 else 1)
	return 2


## What the mule and its waggon cover, the mule's body being at `pos`
static func cadre_convoi(c: VendettaCharacter, pos: Vector2) -> Rect2:
	var s: int = _sens(c)
	var l: float = 124.0 if s % 2 == 0 else 42.0
	var pied: Vector2 = pos + Vector2(c.width * 0.5, c.height) + ATTELAGE[s]
	return Rect2(pied.x - l * 0.5, pied.y - HAUT_CONVOI[s], l, HAUT_CONVOI[s])


## Its sheet, "": not an animal
static func image(S: GameSimulation, c: VendettaCharacter) -> String:
	var espece: int = -1
	if c.compagnon == Auberge.LOUP:
		espece = Faune.LOUP
	elif c.race_idx == int(Faune.races.get("mule", -1)):
		espece = MULE
	elif Faune.est(S, c):
		espece = S.fiefs[c.fief_id].animaux
	return "Persos/Monstres/" + IMAGES[espece] if espece >= 0 else ""


## False: not an animal
static func dessiner(ci: CanvasItem, composer: AppearanceComposer, S: GameSimulation, c: VendettaCharacter, pos: Vector2, alpha: float, eau: int, teinte: Color) -> bool:
	var feuille: String = image(S, c)
	if feuille == "":
		return false
	var convoi: bool = feuille.ends_with("Caravane")
	var sens: int = _sens(c) if convoi else 0
	composer.draw_character(ci, c, pos + (ATTELAGE[sens] if convoi else Vector2.ZERO), alpha, eau, teinte, not c.moving, feuille, sens)
	if c.alive and convoi:   # the life of the caravan, always in sight
		var r: Rect2 = cadre_convoi(c, pos)
		var b := Rect2(r.get_center().x - 24.0, r.position.y - 9.0, 48.0, 5.0)
		ci.draw_rect(b.grow(1.0), Color(0.05, 0.04, 0.03, 0.9 * alpha))
		ci.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(c.get_vie() / maxf(1.0, c.get_max_vie()), 0.0, 1.0), b.size.y)), Color(0.92, 0.70, 0.22, alpha))
	return true
