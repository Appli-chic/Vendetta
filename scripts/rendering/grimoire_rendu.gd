class_name GrimoireRendu
extends RefCounted
## Draws the spells of the schools (Grimoire): what lies on the ground, what
## stands on it among the people, what turns round them or flies over them, their
## light, and the creatures called. As for the lairs, the RPG Maker MZ sheets give
## what they have (flames, ice, vines, magic circles, banner, treant), our own
## drawings, in pixels of the same size, the rest, or all of it without them.

const COULEURS: Dictionary = {   # the light of each, a = strength
	"cercle": Color(0.5, 1.0, 0.5, 0.35), "purification": Color(0.6, 0.9, 1.0, 0.5), "lien": Color(1.0, 0.4, 0.4, 0.3),
	"bouclier": Color(0.3, 0.7, 1.0, 0.35), "miroir": Color(0.8, 0.95, 1.0, 0.25), "malediction": Color(0.7, 0.3, 1.0, 0.35),
	"mur_glace": Color(0.4, 0.75, 1.0, 0.3), "seisme": Color(1.0, 0.5, 0.15, 0.4), "trou_noir": Color(0.6, 0.35, 1.0, 0.5),
	"implosion": Color(0.8, 0.6, 1.0, 0.9), "releve": Color(0.5, 1.0, 0.5, 0.0), "cadavre": Color(1.0, 0.35, 0.2, 0.9),
	"phenix": Color(1.0, 0.55, 0.15, 0.5), "cendres": Color(1.0, 0.45, 0.1, 0.6), "etendard": Color(1.0, 0.75, 0.3, 0.2)}
const CELL: float = 48.0
const DISQUE: float = 192.0
# [sheet, regions] of RPG Maker MZ
const MZ_FEU := ["Flame", [Rect2(0, 192, 48, 48), Rect2(48, 192, 48, 48), Rect2(96, 192, 48, 48), Rect2(48, 336, 48, 48)]]
const MZ_GLACE := ["Dungeon_B", [Rect2(144, 288, 48, 96), Rect2(144, 240, 48, 48)]]
const MZ_LIANES := ["Dungeon_B", [Rect2(384, 336, 48, 96), Rect2(432, 336, 48, 96)]]
const MZ_BANNIERE := ["Dungeon_C", [Rect2(672, 576, 48, 96)]]
const MZ_CERCLE := ["Dungeon_C", [Rect2(0, 480, 144, 144)]]
const FEUILLES: Dictionary = {"loup_spectral": "Persos/Monstres/LoupsSpectraux/Loup spectral", "phenix": "Persos/Monstres/Phenix/Phenix", "leve": "Persos/Monstres/Zombies/Zombie", "treant": "Persos/Monstres/Treants/Treant"}
const GARDIEN: String = "Persos/Monstres/GardiensAstraux/Gardien astral"
const VOL: Array[int] = [0, 3, 2, 3]   # the wings: up, level, down
const ROCHER := Vector2(32.0, 48.0)
const FAILLE := Vector2(336.0, 208.0)   # drawn for a spell 160 units wide each way
const FINESSE: float = 3.0
const PLAT: float = 0.6   # the ground is seen from above, at a slant: a circle is an ellipse

static var _tex: Texture2D = null       # 8x3 cells of 48: flames, ice / roots, banner / single pieces
static var _cercles: Texture2D = null   # 4 discs of 192: healing, magic, black hole, cracks
static var _roches: Texture2D = null    # 3 rocks, a row each: coming out, out, going down
static var _faille: Texture2D = null    # the ground that splits, 4 frames, two by two
static var _coeur: Texture2D = null     # 4 frames of 32x32


static func charger(composer) -> void:
	_tex = composer.get_tex("Decors/Grimoire")
	_cercles = composer.get_tex("Decors/Cercles")
	_roches = composer.get_tex("Decors/Roches")
	_faille = composer.get_tex("Decors/Seisme")
	_coeur = composer.get_tex("Decors/Coeur")
	TechniquesRendu.charger(composer)


## Seconds since it was cast, seconds left
static func _age(R: WorldRenderer, z: Dictionary) -> float:
	return maxf(0.0, (R.sim.duree_partie - int(z["debut"]) - 1.0 + R.interp_alpha) / maxf(1.0, R.sim.speed_hz))


static func _reste(R: WorldRenderer, z: Dictionary) -> float:
	return maxf(0.0, (int(z["fin"]) - R.sim.duree_partie + 1.0 - R.interp_alpha) / maxf(1.0, R.sim.speed_hz))


## Appears and fades away
static func _voile(R: WorldRenderer, z: Dictionary, entree: float = 0.35, sortie: float = 0.5) -> float:
	return clampf(_age(R, z) / entree, 0.0, 1.0) * clampf(_reste(R, z) / sortie, 0.0, 1.0)


static func _rayon(z: Dictionary) -> float:
	return float(GameDB.objects[int(z["objet"])]["magie"].get("rayon", 40))


static func _a_l_ecran(R: WorldRenderer, vue: Rect2, z: Dictionary) -> bool:
	var ici := Vector2(z["x"], z["y"])
	return vue.grow(220.0).has_point(ici) and R._en_vue(ici.x, ici.y)


## The middle of whom it holds to, INF: not seen
static func _porteur(R: WorldRenderer, z: Dictionary, qui: String = "cible") -> Vector2:
	var p: VendettaCharacter = R.sim.get_character(int(z.get(qui, -1)))
	if p == null or not p.is_alive() or not p.is_visible() or not R.voit_perso(p):
		return Vector2.INF
	return R.position_affichee(p) + Vector2(p.width, p.height) * 0.5


static func _mz(quoi: Array) -> Texture2D:
	return RepairesMZ._feuille(quoi[0])


static func _disque(R: WorldRenderer, n: int, ici: Vector2, r: float, a: float, teinte: Color = Color.WHITE, tourne: float = 0.0) -> void:
	R.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, PLAT), 0.0, ici) * Transform2D(tourne, Vector2.ZERO))
	if n < 2 and _mz(MZ_CERCLE) != null:   # the white circle, in the colour of the spell
		var c: Color = teinte * (Color(0.62, 1.0, 0.6) if n == 0 else Color(0.78, 0.5, 1.0))
		R.draw_texture_rect_region(_mz(MZ_CERCLE), Rect2(-r, -r, r * 2.0, r * 2.0), MZ_CERCLE[1][0], Color(c.r, c.g, c.b, a))
	else:
		R.draw_texture_rect_region(_cercles, Rect2(-r, -r, r * 2.0, r * 2.0), Rect2(n * DISQUE, 0.0, DISQUE, DISQUE), Color(teinte.r, teinte.g, teinte.b, a))
	R.draw_set_transform(Vector2.ZERO)


static func _halo(R: WorldRenderer, ici: Vector2, r: float, c: Color) -> void:
	R.draw_mesh(R._maillage_halo, null, Transform2D(0.0, Vector2(r, r * PLAT), 0.0, ici), c)


## A piece of the sheet standing on `pied`, `l` wide
static func _piece(R: WorldRenderer, col: int, rang: int, pied: Vector2, l: float, a: float = 1.0, h: float = -1.0) -> void:
	var haut: float = l if h < 0.0 else h
	R.draw_texture_rect_region(_tex, Rect2(pied.x - l * 0.5, pied.y - haut * 0.94, l, haut), Rect2(col * CELL, rang * CELL, CELL, CELL), Color(1.0, 1.0, 1.0, a))


static func _flamme(R: WorldRenderer, k: int, pied: Vector2, l: float) -> void:
	var tex: Texture2D = _mz(MZ_FEU)
	if tex == null:
		_piece(R, k % 4, 0, pied, l, 0.95, l * 1.15)
	else:
		R.draw_texture_rect_region(tex, Rect2(pied.x - l * 0.6, pied.y - l * 1.15, l * 1.2, l * 1.2), MZ_FEU[1][k % 4])


static func _bloc_glace(R: WorldRenderer, k: int, pied: Vector2, l: float) -> void:
	var tex: Texture2D = _mz(MZ_GLACE)
	if tex == null:
		_piece(R, 4 + (k * 5) % 4, 0, pied, l, 0.95, l * 1.3)
	else:
		var src: Rect2 = MZ_GLACE[1][k % 2]
		var t: Vector2 = src.size / 48.0 * l * 0.82
		R.draw_texture_rect_region(tex, Rect2(pied - Vector2(t.x * 0.5, t.y * 0.95), t), src)


static func _liane(R: WorldRenderer, k: int, pied: Vector2, l: float, a: float) -> void:
	var tex: Texture2D = _mz(MZ_LIANES)
	if tex == null:
		_piece(R, k % 4, 1, pied, l, minf(1.0, a * 2.0), l * a)
	else:   # out of the ground: the top first
		var src: Rect2 = MZ_LIANES[1][k % 2]
		var h: float = l * 1.5 * a
		R.draw_texture_rect_region(tex, Rect2(pied.x - l * 0.42, pied.y - h, l * 0.84, h), Rect2(src.position, Vector2(48.0, 96.0 * a)))


static func _etendard(R: WorldRenderer, pied: Vector2, haut: float, a: float) -> void:
	var tex: Texture2D = _mz(MZ_BANNIERE)
	if tex == null:
		_piece(R, 4 + int(R._temps * 4.5) % 4, 1, pied + Vector2(4.0, 2.0), haut, a)
		return
	var bois := Color(0.36, 0.22, 0.12, a)
	var ombre := Color(0.13, 0.07, 0.04, a)
	R.draw_rect(Rect2(pied.x - 2.0, pied.y - haut, 4.0, haut), ombre)
	R.draw_rect(Rect2(pied.x - 1.0, pied.y - haut, 2.0, haut), bois)
	R.draw_rect(Rect2(pied.x - 15.0, pied.y - haut + 2.0, 30.0, 4.0), ombre)
	R.draw_rect(Rect2(pied.x - 14.0, pied.y - haut + 3.0, 28.0, 2.0), bois)
	R.draw_circle(Vector2(pied.x, pied.y - haut - 1.0), 3.0, ombre)
	R.draw_circle(Vector2(pied.x, pied.y - haut - 1.0), 2.0, Color(0.95, 0.75, 0.25, a))
	for k in range(12):   # the cloth in strips, that the wind moves
		var dx: float = sin(R._temps * 4.0 - k * 0.45) * k * 0.16
		R.draw_texture_rect_region(tex, Rect2(pied.x - 15.0 + dx, pied.y - haut + 3.0 + k * 4.0, 30.0, 4.0),
			Rect2(MZ_BANNIERE[1][0].position + Vector2(0.0, k * 6.5), Vector2(48.0, 6.5)), Color(1.0, 1.0, 1.0, a))


static func _rocher(R: WorldRenderer, sorte: int, etape: int, pied: Vector2) -> void:
	if _roches != null:
		R.draw_texture_rect_region(_roches, Rect2(pied - Vector2(ROCHER.x * 0.5, 43.0), ROCHER), Rect2(Vector2(etape, sorte) * ROCHER * FINESSE, ROCHER * FINESSE))


## A thread drawn like the rest: a dark line, the colour, a clear heart
static func _fil(R: WorldRenderer, trace: PackedVector2Array, sombre: Color, vif: Color, clair: Color, gros: float = 1.0) -> void:
	R.draw_polyline(trace, sombre, 5.0 * gros)
	R.draw_polyline(trace, vif, 3.0 * gros)
	R.draw_polyline(trace, clair, 1.0)


static func _anneau(R: WorldRenderer, ici: Vector2, r: float, c: Color, l: float) -> void:
	R.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, PLAT), 0.0, ici))
	R.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, c, l, true)
	R.draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- on the ground
static func sol(R: WorldRenderer, vue: Rect2) -> void:
	if _tex == null or _cercles == null:
		return
	var t: float = R._temps
	for z: Dictionary in R.sim.sorts:
		if not _a_l_ecran(R, vue, z):
			continue
		var ici := Vector2(z["x"], z["y"])
		var a: float = _voile(R, z)
		var age: float = _age(R, z)
		if z["genre"] in Techniques.GENRES:
			TechniquesRendu.sol(R, z, ici, a, age)
			continue
		match str(z["genre"]):
			"cercle":
				_disque(R, 0, ici, _rayon(z) * minf(1.0, 0.6 + age), a * (0.75 + 0.12 * sin(t * 3.0)), Color.WHITE, t * 0.25)
			"purification":
				_disque(R, 0, ici, _rayon(z) * minf(1.0, age * 1.6), a * 0.6, Color(0.7, 0.95, 1.4))
				_anneau(R, ici, _rayon(z) * minf(1.0, age * 1.6), Color(0.85, 0.97, 1.0, a), 3.0)
			"etendard":
				_anneau(R, ici, _rayon(z), Color(1.0, 0.78, 0.3, a * 0.55), 2.0)
				_anneau(R, ici, _rayon(z) * fposmod(age * 0.5, 1.0), Color(1.0, 0.78, 0.3, a * 0.4 * (1.0 - fposmod(age * 0.5, 1.0))), 3.0)
			"racines":
				_halo(R, ici, _rayon(z) * 1.2, Color(0.25, 0.14, 0.05, a * 0.6))
			"mur_feu", "mur_glace":
				var fin := Vector2(z["x2"], z["y2"])
				for k in range(7):
					_halo(R, ici.lerp(fin, k / 6.0), 24.0, Color(0.12, 0.05, 0.02, a * 0.55) if z["genre"] == "mur_feu" else Color(0.75, 0.92, 1.0, a * 0.7))
			"seisme":
				if _faille != null:   # it splits, embers show, then it goes cold
					var e: int = 0 if age < 0.08 else 1 if age < 0.18 else 2 if age < 0.9 else 3
					var t_: Vector2 = FAILLE * (_rayon(z) / 160.0)
					var tremble := Vector2(sin(t * 61.0), cos(t * 53.0)) * 1.5 * clampf(1.0 - age, 0.0, 1.0)
					R.draw_texture_rect_region(_faille, Rect2(ici - t_ * 0.5 + tremble, t_), Rect2(Vector2(e % 2, e / 2) * FAILLE * FINESSE, FAILLE * FINESSE), Color(1.0, 1.0, 1.0, clampf(_reste(R, z) / 0.4, 0.0, 1.0)))
			"blizzard":
				_halo(R, ici, _rayon(z) * 1.25, Color(0.88, 0.95, 1.0, a * 0.85))
			"trou_noir":
				_halo(R, ici, _rayon(z) * 1.2, Color(0.05, 0.0, 0.15, a * 0.8))
				_disque(R, 2, ici, _rayon(z) * 0.72 * minf(1.0, age * 2.0), a, Color.WHITE, -t * 4.0)
			"releve":
				_disque(R, 1, ici, _rayon(z) * 0.45, clampf(2.2 - age, 0.0, 1.0) * minf(1.0, age * 3.0), Color(0.7, 1.3, 0.8), t * 0.5)
			"malediction":
				var q: Vector2 = _porteur(R, z)
				if q != Vector2.INF:
					_disque(R, 1, q + Vector2(0.0, 15.0), 24.0, a * 0.85, Color.WHITE, -t)
			"implosion", "cadavre":
				_halo(R, ici, _rayon(z) * 1.1, Color(0.1, 0.03, 0.03, a * 0.6))


# ---------------------------------------------------------------- among the people
## [what is at the feet's height y, how to draw it] to be put among the people
static func debout(R: WorldRenderer, vue: Rect2) -> Array:
	var l: Array = []
	if _tex == null:
		return l
	var i: int = int(R._temps * 9.0)
	for z: Dictionary in R.sim.sorts:
		if not _a_l_ecran(R, vue, z):
			continue
		var ici := Vector2(z["x"], z["y"])
		var a: float = _voile(R, z, 0.25, 0.5)
		if z["genre"] in Techniques.GENRES:
			TechniquesRendu.debout(R, z, ici, a, l)
			continue
		match str(z["genre"]):
			"mur_feu", "mur_glace":
				var fin := Vector2(z["x2"], z["y2"])
				var feu: bool = z["genre"] == "mur_feu"
				var n: int = maxi(2, roundi(ici.distance_to(fin) / (13.0 if feu else 15.0)))
				for k in range(n + 1):
					var pied: Vector2 = ici.lerp(fin, float(k) / n)
					var t: float = (30.0 + 5.0 * float((k * 7) % 3)) * (0.4 + 0.6 * a)   # they grow out of the ground
					l.append([pied.y, (_flamme if feu else _bloc_glace).bind(R, i + k * 3 if feu else k, pied + Vector2(0.0, 3.0), t)])
			"etendard":
				l.append([ici.y, _etendard.bind(R, ici, 62.0 * (0.5 + 0.5 * minf(1.0, _age(R, z) * 4.0)), a)])
			"racines":
				for k in range(9):
					var p: Vector2 = ici + Vector2.from_angle(k * 2.4) * Vector2(1.0, PLAT) * _rayon(z) * sqrt(k / 9.0) * 0.9
					l.append([p.y, _liane.bind(R, k, p + Vector2(0.0, 5.0), 32.0, a)])
			"seisme":
				for k in range(11):   # teeth of rock, from the middle outwards, then back into the ground
					var p: Vector2 = (ici + Vector2.from_angle(k * 2.4 + 0.5) * Vector2(1.0, PLAT) * _rayon(z) * sqrt((k + 0.6) / 11.0) * 0.95).round()
					var ne: float = _age(R, z) - k * 0.035
					var mort: float = _reste(R, z) - (11 - k) * 0.012
					if ne > 0.0:
						l.append([p.y, _rocher.bind(R, k % 3, 0 if ne < 0.06 or mort < 0.1 else 1 if ne < 0.12 or mort < 0.2 else 2 if ne < 0.35 else 3, p)])
			"cendres":
				l.append([ici.y, _piece.bind(R, 3, 2, ici + Vector2(0.0, 3.0), 38.0, a)])
	return l


# ---------------------------------------------------------------- over the people
static func dessus(R: WorldRenderer, vue: Rect2) -> void:
	if _tex == null:
		return
	var t: float = R._temps
	for z: Dictionary in R.sim.sorts:
		var genre: String = z["genre"]
		if genre in Techniques.GENRES:
			if z.has("cible") or _a_l_ecran(R, vue, z):
				TechniquesRendu.dessus(R, z, Vector2(z["x"], z["y"]), _voile(R, z), _age(R, z))
			continue
		var suit: bool = genre in ["lien", "bouclier", "miroir", "malediction"]
		if not suit and not _a_l_ecran(R, vue, z):
			continue
		var ici := Vector2(z["x"], z["y"])
		var a: float = _voile(R, z)
		var age: float = _age(R, z)
		var q: Vector2 = _porteur(R, z) if suit else ici
		if q == Vector2.INF:
			continue
		match genre:
			"cercle", "purification":
				for k in range(12):   # sparks that rise
					var v: float = fposmod(age * 0.6 + k * 0.37, 1.0)
					_piece(R, 6, 2, ici + Vector2.from_angle(k * 2.4) * Vector2(1.0, PLAT) * _rayon(z) * sqrt((k + 1) / 13.0) - Vector2(0.0, v * 34.0 - 10.0), 22.0, a * sin(PI * v))
			"lien":
				var b: Vector2 = _porteur(R, z, "ami")
				if b != Vector2.INF:
					R._gestes.ruban(R, Gestes.VIE, q, b, a)   # two strands braided, light running from one to the other
					if _coeur != null:
						var e: int = int(t * 7.0) % 4
						for w: Vector2 in [q, b]:
							R.draw_texture_rect_region(_coeur, Rect2((w - Vector2(16.0, 46.0 + 1.5 * sin(t * 4.0))).round(), Vector2(32.0, 32.0)), Rect2(e * 96.0, 0.0, 96.0, 96.0), Color(1.0, 1.0, 1.0, a))
			"bouclier":
				var plein: float = clampf(float(int(z["reste"])) / 25.0, 0.25, 1.0)
				R.draw_circle(q, 21.0, Color(0.3, 0.65, 1.0, a * 0.2 * plein))
				R.draw_arc(q, 21.0, 0.0, TAU, 32, Color(0.7, 0.92, 1.0, a * plein), 1.6, true)
				for k in range(5):
					var w: float = t * 2.2 + k * TAU / 5.0
					_rune(R, q + Vector2(cos(w) * 23.0, sin(w) * 9.0 + 3.0), k, a)
			"miroir":
				var w: float = t * 1.8
				_piece(R, 2, 2, q + Vector2(cos(w) * 20.0, sin(w) * 7.0 + 11.0), 25.0, a, 27.0)
			"malediction":
				_piece(R, 0, 2, q - Vector2(0.0, 15.0 + 2.0 * sin(t * 4.0)), 20.0, a * 0.95)
			"eclair":
				_eclair(R, z["points"], clampf(_reste(R, z) / 0.5, 0.0, 1.0))
			"drain":
				var de := Vector2(z["x2"], z["y2"])
				for k in range(3):
					var trace := PackedVector2Array()
					for j in range(13):
						var u: float = j / 12.0
						trace.append(de.lerp(ici, u) + (ici - de).normalized().orthogonal() * sin(u * 8.0 + t * 14.0 + k * 2.1) * 7.0 * sin(PI * u))
					_fil(R, trace, Color(0.2, 0.0, 0.05, a), Color(0.78, 0.1, 0.16, a), Color(1.0, 0.62, 0.55, a), 0.8)
				for k in range(6):
					var u: float = fposmod(age * 1.8 + k / 6.0, 1.0)
					R.draw_circle(de.lerp(ici, u), 2.6, Color(1.0, 0.75, 0.7, a))
			"blizzard":
				var r: float = _rayon(z)
				for k in range(46):   # flakes going round
					var w: float = t * (2.6 + (k % 5) * 0.35) + k * 2.4
					var d: float = r * sqrt((k + 1) / 47.0)
					var p: Vector2 = ici + Vector2(cos(w) * d, sin(w) * d * PLAT + 6.0 - fposmod(k * 17.0 - t * 40.0, 34.0))
					_piece(R, 4, 2, p, 8.0 + (k % 3) * 4.0, a * 0.9)
				for k in range(5):
					var w: float = t * 3.4 + k * TAU / 5.0
					R.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, PLAT), 0.0, ici - Vector2(0.0, 10.0)))
					R.draw_arc(Vector2.ZERO, r * (0.45 + 0.13 * k), w, w + 1.5, 16, Color(1.0, 1.0, 1.0, a * 0.55), 2.5, true)
				R.draw_set_transform(Vector2.ZERO)
			"trou_noir":
				for k in range(22):   # what it swallows
					var v: float = fposmod(age * 0.9 + k * 0.37, 1.0)
					var p: Vector2 = ici + Vector2.from_angle(k * 2.4 + v * 3.0) * Vector2(1.0, PLAT) * _rayon(z) * (1.0 - v)
					R.draw_circle(p, 1.2 + 1.6 * (1.0 - v), Color(0.88, 0.75, 1.0, a * v))
			"implosion", "cadavre":
				var v: float = clampf(age / 0.7, 0.0, 1.0)
				var c := Color(0.85, 0.7, 1.0) if genre == "implosion" else Color(1.0, 0.5, 0.25)
				_anneau(R, ici, _rayon(z) * sqrt(v), Color(c, 1.0 - v), 9.0 * (1.0 - v) + 1.0)
				if genre == "cadavre":
					for k in range(9):   # bones
						var p: Vector2 = ici + Vector2.from_angle(k * 0.7) * Vector2(1.0, PLAT) * _rayon(z) * v - Vector2(0.0, sin(PI * v) * 26.0)
						if k % 4 == 0:
							_piece(R, 0, 2, p, 15.0, 1.0 - v)
						else:
							R.draw_line(p - Vector2.from_angle(v * 9.0 + k) * 5.0, p + Vector2.from_angle(v * 9.0 + k) * 5.0, Color(0.95, 0.9, 0.78, 1.0 - v), 2.6, true)


const RUNES: Array = [[[0, -5, 0, 5], [0, -5, 4, -2], [4, -2, 0, 1]], [[-3, -5, -3, 5], [3, -5, 3, 5], [-3, -2, 3, 2]], [[0, -5, 0, 5], [-3, -2, 0, -5], [0, -5, 3, -2]],
	[[-3, -5, 3, 0], [3, 0, -3, 5]], [[-3, -5, 3, 5], [3, -5, -3, 5]]]

static func _rune(R: WorldRenderer, ici: Vector2, n: int, a: float) -> void:
	for passe in range(2):
		for s: Array in RUNES[n % RUNES.size()]:
			R.draw_line(ici + Vector2(s[0], s[1]) * 0.9, ici + Vector2(s[2], s[3]) * 0.9, Color(0.1, 0.5, 1.0, a * 0.6) if passe == 0 else Color(0.92, 1.0, 1.0, a), 3.4 if passe == 0 else 1.3, true)


static func _eclair(R: WorldRenderer, points: Array, a: float) -> void:
	var graine: int = int(R._temps * 18.0)
	for k in range(0, points.size() - 3, 2):
		var de := Vector2(points[k], points[k + 1])
		var vers := Vector2(points[k + 2], points[k + 3])
		var n: int = maxi(3, int(de.distance_to(vers) / 13.0))
		var cote: Vector2 = (vers - de).normalized().orthogonal()
		for brin in range(2):
			var trace := PackedVector2Array()
			for j in range(n + 1):
				var ecart: float = (fposmod(sin(float(j * 37 + graine * 91 + k * 13 + brin * 53)) * 4375.85, 1.0) - 0.5) * 24.0 if j > 0 and j < n else 0.0
				trace.append(de.lerp(vers, float(j) / n) + cote * ecart)
			_fil(R, trace, Color(0.05, 0.16, 0.42, a), Color(0.42, 0.74, 1.0, a), Color(1.0, 1.0, 1.0, a), 1.0 if brin == 0 else 0.6)
		R.draw_circle(vers, 8.0 * a, Color(0.6, 0.9, 1.0, a * 0.6))


# ---------------------------------------------------------------- light
static func eclairer(R: WorldRenderer, couche: CanvasItem, vue: Rect2) -> void:
	for z: Dictionary in R.sim.sorts:
		var genre: String = z["genre"]
		var ici := Vector2(z["x"], z["y"])
		if int(z.get("cible", -1)) >= 0:
			ici = _porteur(R, z)
			if ici == Vector2.INF:
				continue
		elif not _a_l_ecran(R, vue, z):
			continue
		var a: float = _voile(R, z)
		var vacille: float = 0.88 + 0.12 * sin(R._temps * 21.0 + int(z["debut"]))
		var lieux: Array = [ici]
		var r: float = 46.0
		var c: Color = COULEURS.get(genre, TechniquesRendu.LUEURS.get(genre, Color(1, 1, 1, 0)))
		if c.a <= 0.0 and not genre in ["mur_feu", "eclair"]:
			continue
		match genre:
			"mur_feu", "mur_glace":
				var fin := Vector2(z["x2"], z["y2"])
				lieux = [ici, ici.lerp(fin, 0.5), fin]
				if genre == "mur_feu":
					c = Color(1.0, 0.5, 0.12, 0.45)
			"eclair":
				lieux = []
				for k in range(2, z["points"].size(), 2):
					lieux.append(Vector2(z["points"][k], z["points"][k + 1]))
				c = Color(0.4, 0.75, 1.0, 0.8)
				r = 60.0
			"cercle", "purification", "trou_noir", "implosion", "cadavre", "seisme":
				r = _rayon(z) * 1.25
			"phenix", "cendres":
				r = 70.0
		for l: Vector2 in lieux:
			couche.draw_mesh(R._maillage_halo, null, Transform2D(0.0, Vector2(r, r * PLAT), 0.0, l), Color(c.r, c.g, c.b, c.a * a * vacille))


# ---------------------------------------------------------------- the creatures
## The tint of one drawn with the usual sheets
static func teinte(c: VendettaCharacter) -> Color:
	if not c.is_summon or Grimoire.races.is_empty():
		return Color.WHITE
	if c.race_idx == int(Grimoire.races["loup_spectral"]):
		return Color(1.0, 1.0, 1.0, 0.85)
	if c.race_idx == int(Grimoire.races["leve"]):
		return Color(0.82, 1.05, 0.9, 0.95)
	return Color.WHITE


## Its sheet, "": it keeps its race's
static func image(c: VendettaCharacter) -> String:
	if not c.is_summon:
		return ""
	if c.race_idx == int(Sorts.races.get("gardien", -1)):
		return GARDIEN
	var tour: String = TechniquesRendu.image(c)
	if tour != "":
		return tour
	if Grimoire.races.is_empty():
		return ""
	for cle: String in FEUILLES:
		if c.race_idx == int(Grimoire.races[cle]):
			return FEUILLES[cle]
	return ""


static func phenix(c: VendettaCharacter) -> bool:
	return c.is_summon and not Grimoire.races.is_empty() and c.race_idx == int(Grimoire.races["phenix"])


## False: one of the usual sheets
static func dessiner(R: WorldRenderer, c: VendettaCharacter, pos: Vector2, alpha: float, eau: int, couleur: Color) -> bool:
	var feuille: String = image(c)
	if feuille == "":
		return false
	if phenix(c):   # it beats its wings, even when it stays in the same place
		var avant: Array = [c.walk_step, c.moving]
		c.walk_step = VOL[(int(R._temps * 8.0) + c.id) % 4]
		c.moving = avant[1] or c.get_volant()
		R.composer.draw_character(R, c, pos + Vector2(0.0, 6.0 + roundf(3.0 * sin(R._temps * 4.0))), alpha, eau, couleur, not c.get_volant() and not avant[1], feuille)
		c.walk_step = avant[0]
		c.moving = avant[1]
		return true
	R.composer.draw_character(R, c, pos, alpha, eau, couleur, false, feuille)
	return true
