class_name FauneRendu
extends RefCounted
## Draws the wild animals (Faune): our own sheet, laid out like the characters of
## RPG Maker MZ. One species after the other, 3 steps each, a row per direction.

const IMAGE: String = "res://assets/images/Decors/Faune.png"
const COTE: float = 48.0
const TAILLES: Array[float] = [30.0, 42.0, 38.0, 38.0, 46.0, 44.0]   # world px of a frame, per species, then the mule
const MULE: int = 5
const RANGEES: Array[int] = [3, 2, 0, 1]   # up, right, down, left -> row

static var _tex: Texture2D = null


static func feuille() -> Texture2D:
	if _tex == null and ResourceLoader.exists(IMAGE):
		_tex = load(IMAGE)
	return _tex


## False: not an animal, or no sheet
static func dessiner(ci: CanvasItem, S: GameSimulation, c: VendettaCharacter, pos: Vector2, alpha: float, eau: int, teinte: Color) -> bool:
	var ami: bool = c.compagnon == Auberge.LOUP
	var mule: bool = c.race_idx == int(Faune.races.get("mule", -1))
	if not (ami or mule or Faune.est(S, c)) or feuille() == null:
		return false
	var espece: int = Faune.LOUP if ami else MULE if mule else S.fiefs[c.fief_id].animaux
	var t: float = TAILLES[espece]
	var pas: int = 1 if c.walk_step == 3 or not c.moving else clampi(c.walk_step, 0, 2)
	# standing still they keep looking somewhere, not all the same way
	var rang: int = RANGEES[c.facing - 1] if c.facing > 0 and c.facing < 5 else 1 + c.id % 2
	var haut: float = clampf(1.0 - eau / t, 0.0, 1.0)   # what is under the water is not drawn
	ci.draw_texture_rect_region(_tex, Rect2(pos.x + c.width * 0.5 - t * 0.5, pos.y + c.height + 2.0 - t, t, t * haut),
		Rect2((espece * 3 + pas) * COTE, rang * COTE, COTE, COTE * haut), Color(teinte.r, teinte.g, teinte.b, alpha))
	if mule and c.alive:   # the life of the caravan, always in sight
		var b := Rect2(pos.x + c.width * 0.5 - 24.0, pos.y + c.height - t - 7.0, 48.0, 5.0)
		ci.draw_rect(b.grow(1.0), Color(0.05, 0.04, 0.03, 0.9 * alpha))
		ci.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(c.get_vie() / maxf(1.0, c.get_max_vie()), 0.0, 1.0), b.size.y)), Color(0.92, 0.70, 0.22, alpha))
	return true
