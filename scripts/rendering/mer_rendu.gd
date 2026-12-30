class_name MerRendu
extends RefCounted
## Draws the kraken (Mer), in the manner of the large RPG Maker MZ monsters: a few
## frames of plain pixels, at their scale. It is cut at the waterline: it comes
## up and dives by being cut higher or lower.

const IMAGE: String = "res://assets/images/Decors/Kraken.png"   # our own drawing: ETAPES frames, then its lone arm below
const L: float = 184.0
const H: float = 128.0
const EAU := Vector2(92.0, 100.0)      # in a frame: the middle of the body, at the waterline
const EAU_BRAS := Vector2(108.0, 113.0)
const ETAPES: int = 4
const CADENCE: float = 4.5             # frames per second
const ECHELLE: float = 0.66            # world px per pixel
const MONTEE: float = 1.6              # s to come up, or to dive
const PORTEE_BRAS: float = 95.0        # px: the lone arm comes up beside a prey that near

static var _tex: Texture2D = null


## pied: where it stands
static func dessiner_kraken(ci: CanvasItem, S: GameSimulation, c: VendettaCharacter, pied: Vector2, t: float, teinte: Color) -> void:
	if _tex == null and ResourceLoader.exists(IMAGE):
		_tex = load(IMAGE)
	if _tex == null:
		return
	var s: float = maxf(1.0, S.speed_hz) * MONTEE
	var k: float = clampf(minf((S.duree_partie - int(S.evenement.get("debut", 0))) / s, (int(S.evenement.get("fin", 0)) - S.duree_partie) / s), 0.0, 1.0)
	var etape: int = int(t * CADENCE) % ETAPES
	_image(ci, etape, 0, pied, EAU, H * k, teinte)
	var q: VendettaCharacter = S.get_character(c.target_char_id) if c.action == 300 else null
	if k >= 1.0 and q != null and q.alive:
		var v := Vector2(q.x + q.width * 0.5, q.y + q.height)
		if v.distance_to(pied) < PORTEE_BRAS:
			var droite: bool = v.x >= pied.x   # on the far side of its prey, bent over it
			_image(ci, int(t * CADENCE * 1.6) % ETAPES, 1, v + Vector2(20.0 if droite else -20.0, 3.0), EAU_BRAS, H, teinte, not droite)


## `haut` px of a frame, from its top; what is left out is under the water
static func _image(ci: CanvasItem, etape: int, rang: int, pied: Vector2, eau: Vector2, haut: float, teinte: Color, miroir: bool = false) -> void:
	haut = roundf(haut)
	if haut < 1.0:
		return
	var x: float = (L - eau.x if miroir else eau.x) * ECHELLE
	var r := Rect2(pied.x - x, pied.y + (H - haut - eau.y) * ECHELLE, L * ECHELLE, haut * ECHELLE)
	if miroir:
		r.size.x = -r.size.x   # flipped in place
	ci.draw_texture_rect_region(_tex, r, Rect2(etape * L, rang * H, L, haut), teinte)
