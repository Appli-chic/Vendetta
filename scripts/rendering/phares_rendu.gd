class_name PharesRendu
extends RefCounted
## The flames of the towers which show the land (Phares): a wood fire on the
## torch tower, burning on a few dark logs; a magic flame on the arcane beacon,
## over a circle of light on its floor, with runes going round it.
## With RPG Maker MZ's flames when they are there, else with our own.

const IMAGE: String = "res://assets/images/Decors/Flammes.png"   # 48x48, 3 frames, a row for each
const FOYERS: String = "res://assets/images/Decors/Foyers.png"    # 96x64: the logs, the floor under the magic flame, its circle of light
const RUNES: String = "res://assets/images/Decors/Runes.png"      # 16x16, six of them
const FOUDRE: String = "res://assets/images/Decors/Foudre.png"    # 40x40, 6 frames: the sphere, its wake, the runes
const CASE: float = 40.0
const FEUILLE: String = "Flame"        # MZ: the two flames side by side in its lower half
const COTE: float = 48.0
## Where the flame stands in the building's rect (on the classic sheets: PIED_CLASSIQUE),
## and its size (world px)
const PIED_CLASSIQUE := Vector2(0.5, 0.38)
const FEUX: Dictionary = {
	Phares.TORCHE: {"pied": Vector2(0.5, 0.47), "taille": 28.0, "foyer": 26.0, "rang": 0, "couleur": Color(1.0, 0.55, 0.18)},
	Phares.PHARE: {"pied": Vector2(0.5, 0.17), "taille": 32.0, "foyer": 28.0, "rang": 1, "couleur": Color(0.55, 0.45, 1.0)},
}

static var _tex: Texture2D = null
static var _foyers: Texture2D = null
static var _runes: Texture2D = null
static var _foudre: Texture2D = null


static func _feu(h: VendettaBuilding) -> Dictionary:
	if not h.built or h.hp <= 0.0 or not Phares.est(h.building_type):
		return {}
	return FEUX[Phares.PHARE if h.building_type == Phares.type_de(Phares.PHARE) else Phares.TORCHE]


static func _pied(h: VendettaBuilding, d: Dictionary) -> Vector2:
	return Vector2(h.x, h.y) + Vector2(h.width, h.height) * (d["pied"] as Vector2 if RepairesMZ._feuille("Outside_C") != null else PIED_CLASSIQUE)


static func dessiner(ci: CanvasItem, h: VendettaBuilding, temps: float) -> void:
	var d: Dictionary = _feu(h)
	if d.is_empty():
		return
	var pied: Vector2 = _pied(h, d)
	var rang: int = d["rang"]
	var l: float = d["taille"]
	var t: float = temps + float(h.id) * 0.37
	var e: int = [0, 1, 2, 1][int(t * 7.0) % 4]
	var mz: Texture2D = RepairesMZ._feuille(FEUILLE)
	var source := Rect2(e * COTE, rang * COTE, COTE, COTE)
	if mz != null:
		source = Rect2(rang * 144.0 + e * COTE, 192.0, COTE, COTE)
	elif _tex == null and ResourceLoader.exists(IMAGE):
		_tex = load(IMAGE)
	_charger()
	# what burns: its top is where the flame stands
	var lf: float = d["foyer"]
	var rf := Rect2(pied - Vector2(lf * 0.5, lf * 0.29), Vector2(lf, lf * 2.0 / 3.0))
	ci.draw_texture_rect_region(_foyers, rf, Rect2(0.0, rang * 64.0, 96.0, 64.0))
	if rang == 1:
		ci.draw_texture_rect_region(_foyers, rf, Rect2(0.0, 128.0, 96.0, 64.0), Color(1.0, 1.0, 1.0, 0.72 + 0.28 * sin(t * 2.4)))
	var tex: Texture2D = mz if mz != null else _tex
	if tex != null:
		ci.draw_texture_rect_region(tex, Rect2(pied - Vector2(l * 0.5, l * 0.88), Vector2(l, l)), source)
	var c: Color = d["couleur"]
	if rang == 0:   # embers carried up by the heat
		for k in range(5):
			var m: float = fposmod(t * 0.55 + k * 0.2, 1.0)
			var p := pied + Vector2(sin(t * 2.0 + k * 2.4) * (3.0 + 7.0 * m), -l * 0.45 - m * 34.0)
			ci.draw_rect(Rect2(p, Vector2(1.5, 1.5)), Color(1.0, 0.75 - 0.4 * m, 0.25, 1.0 - m))
	else:           # runes going round the flame
		for k in range(6):
			var a: float = t * 0.9 + TAU * k / 6.0
			var p := pied + Vector2(cos(a) * l * 0.72, sin(a) * l * 0.2 - l * 0.42 + sin(t * 2.0 + k) * 1.5)
			var cote: float = 9.0 + 1.5 * sin(a)   # nearer, larger
			ci.draw_texture_rect_region(_runes, Rect2(p - Vector2(cote, cote) * 0.5, Vector2(cote, cote)), Rect2(k * 16.0, 0.0, 16.0, 16.0),
				Color(0.80, 0.90, 1.0, 0.75 + 0.25 * sin(a)))


## The mage's sphere: a whirl of light with a rune at its heart, bolts leaping
## from it, puffs of magic behind. Never turned nor scaled: its pixels are those
## of the characters.
static func dessiner_sphere(ci: CanvasItem, halo: Mesh, c: VendettaCharacter, centre: Vector2, temps: float) -> void:
	_charger()
	var sens := Vector2(c.dir_x - c.x, c.dir_y - c.y).normalized()
	var e: int = int(temps * 14.0)
	var coin := Vector2(CASE, CASE) * 0.5
	for k in range(5, -1, -1):
		var q: Vector2 = centre - sens * (8.0 + 5.0 * k) + sens.orthogonal() * (sin(temps * 16.0 - k * 1.3) * 0.5 * k)
		ci.draw_texture_rect_region(_foudre, Rect2((q - coin).round(), coin * 2.0), Rect2(k * CASE, CASE, CASE, CASE))
	ci.draw_mesh(halo, null, Transform2D(0.0, Vector2(20.0, 20.0), 0.0, centre), Color(0.55, 0.40, 1.0, 0.45))
	var r := Rect2((centre - coin).round(), coin * 2.0)
	ci.draw_texture_rect_region(_foudre, r, Rect2(posmod(e, 6) * CASE, 0.0, CASE, CASE))
	ci.draw_texture_rect_region(_foudre, r, Rect2(posmod(c.spawn_gen, 6) * CASE, 2.0 * CASE, CASE, CASE))


static func _charger() -> void:
	if _foyers == null:
		_foyers = load(FOYERS)
		_runes = load(RUNES)
		_foudre = load(FOUDRE)


## Additive: the fire's light, and at night the ground it shows
static func eclairer(couche: CanvasItem, halo: Mesh, h: VendettaBuilding, temps: float, nuit: float) -> void:
	var d: Dictionary = _feu(h)
	if d.is_empty():
		return
	var pied: Vector2 = _pied(h, d)
	var c: Color = d["couleur"]
	var vacille: float = 0.92 + 0.05 * sin(temps * 9.0 + h.x) + 0.03 * sin(temps * 23.0 + h.y)
	var r: float = float(d["taille"]) * 1.7
	couche.draw_mesh(halo, null, Transform2D(0.0, Vector2(r, r), 0.0, pied - Vector2(0.0, float(d["taille"]) * 0.4)), Color(c, (0.30 + 0.15 * nuit) * vacille))
	if nuit > 0.0:
		couche.draw_mesh(halo, null, Transform2D(0.0, Vector2(r, r * 0.7) * 5.0, 0.0, Vector2(pied.x, float(h.y + h.height))), Color(c, 0.24 * nuit * vacille))
