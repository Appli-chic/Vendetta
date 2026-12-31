class_name TextesFlottants
extends RefCounted
## Not in VB: the figures and words that rise above the fighters (AffDegat), in
## the lettering of the game: sharp at any zoom, one look for each kind, never
## one over another. Only the drawing: the simulation keeps its own list.

const POLICE: String = "res://assets/polices/Jersey10.ttf"
const COUPE: Color = Color(1.0, 0.42, 0.33)
const CRITIQUE: Color = Color(1.0, 0.74, 0.2)
const SOIN: Color = Color(0.5, 0.96, 0.42)
const VENTE: Color = Color(1.0, 0.88, 0.36)
const ETAT: Color = Color(0.88, 0.76, 1.0)
const CONTOUR: Color = Color(0.07, 0.04, 0.08)
const TAILLE: float = 2.0              # px for each point of Combat.ini: the letters of this font are small in their box
const BOND: float = 2.5                # ticks, to settle after it appears
const FONDU: float = 4.0               # ticks, to vanish

static var _police: Font


static func police() -> Font:
	if _police == null:
		_police = load(POLICE)
	return _police


## [what is written, its colour, its size in world px]
static func aspect(ft: Dictionary) -> Array:
	var t: String = str(ft["text"])
	var critique: bool = bool(ft.get("critical", false))
	var px: float = TAILLE * float(GameSimulation.cfg_degats.get("taille_critique" if critique else "taille_normale", 8))
	if not t.is_valid_int():
		return [t, SOIN if t.begins_with("+") else ETAT, px * 0.88]
	match int(ft.get("color_type", 0)):
		1:
			return ["+" + t if int(t) > 0 else t, SOIN, px]
		2:
			return [t, VENTE, px]
	return [t, CRITIQUE if critique else COUPE, px * 1.15 if critique else px]


## Their centre: the simulation starts them from the left, for letters as wide as their size
static func centre(ft: Dictionary) -> float:
	var pt: float = float(GameSimulation.cfg_degats.get("taille_critique" if bool(ft.get("critical", false)) else "taille_normale", 8))
	return float(ft["x"]) + str(ft["text"]).length() * pt * 0.5


## Text whose glyphs are made at the size they have on the screen
static func ecrire(ci: CanvasItem, f: Font, milieu: Vector2, t: String, px: float, couleur: Color, contour: float, densite: float, echelle: float = 1.0) -> void:
	var corps: int = maxi(1, roundi(px * densite))
	var k: float = px / corps * echelle
	var o := Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps).x * 0.5, 0.0)
	ci.draw_set_transform(milieu, 0.0, Vector2(k, k))
	if contour > 0.0:
		var bord: int = maxi(2, roundi(contour * densite))
		var noir := Color(CONTOUR, couleur.a)
		ci.draw_string_outline(f, o + Vector2(0.0, bord * 0.3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, bord, noir)
	ci.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, corps, couleur)
	ci.draw_set_transform(Vector2.ZERO)


## How far up it is written, so that it covers none of those already there. They
## all rise together: found once, it stays right
static func _place(l: Array, ft: Dictionary, x: float, large: float, haut: float) -> float:
	var y: float = float(ft["y"])
	var monte: float = 0.0
	for _i in range(6):
		var libre: bool = true
		for autre: Dictionary in l:
			if is_same(autre, ft):
				break
			var r = autre.get("vu")
			if r != null and absf(r[0] - x) < (r[1] + large) * 0.5 and absf(float(autre["y"]) - r[3] - y + monte) < (r[2] + haut) * 0.5:
				monte = y - float(autre["y"]) + r[3] + (r[2] + haut) * 0.5
				libre = false
		if libre:
			break
	return monte


static func dessiner(R: WorldRenderer) -> void:
	var l: Array = R.sim.floating_texts
	if l.is_empty():
		return
	var ecran: Rect2 = R.get_view_world_rect()
	var f: Font = police()
	var densite: float = R._densite_ecran()
	var duree: float = float(GameSimulation.cfg_degats.get("duree_max", 15)) + 1.0
	var pas: float = float(GameSimulation.cfg_degats.get("deplacement_y", -1))
	for ft: Dictionary in l:
		var x: float = float(ft["x"])
		var y: float = float(ft["y"])
		if not (x > ecran.position.x and x < ecran.end.x and y > ecran.position.y and y < ecran.end.y) or not R._en_vue(x, y):
			continue
		var a: Array = aspect(ft)
		if not ft.has("vu"):
			var large: float = f.get_string_size(a[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * a[2] / 32.0 + 2.0
			var cx: float = centre(ft)
			ft["vu"] = [cx, large, a[2] * 0.72, _place(l, ft, cx, large, a[2] * 0.72)]
		var age: float = float(ft["life"]) + R.interp_alpha
		var couleur: Color = a[1]
		couleur.a = clampf((duree - age) / FONDU, 0.0, 1.0)
		var saut: float = clampf(1.0 - age / BOND, 0.0, 1.0)
		var ici := Vector2(ft["vu"][0], y - pas * (1.0 - R.interp_alpha) - ft["vu"][3] + 11.0)
		ecrire(R, f, ici, a[0], a[2], couleur, 3.2, densite, 1.0 + saut * saut * (0.9 if bool(ft.get("critical", false)) else 0.45))
