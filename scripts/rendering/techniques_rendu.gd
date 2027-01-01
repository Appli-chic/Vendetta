class_name TechniquesRendu
extends RefCounted
## Draws what warriors, rogues and engineers do (Techniques): thrown blades and
## cannonballs, turrets, barricades, smoke, veils. Called by GrimoireRendu, which
## goes through S.sorts for everybody.

const TOURELLES: String = "Persos/Monstres/Tourelles/"
const JETS: Dictionary = {"couteau": 0, "shuriken": 1, "chakram": 2, "boulet": 3, "obus": 4, "flamme": 5}   # columns of Decors/Jets, 24 px each
const CASE: float = 24.0
const VEILLE: float = 0.38                 # how much of oneself is seen under the veil

## How each is done: a gesture of Choregraphie, for people
const GESTES: Dictionary = {"charge": "percee", "cri": "ralliement", "tourbillon": "tourbillon", "fracas": "fendoir", "rage": "ralliement", "souffle": "parade",
	"voile": "incante_sol", "venin": "parade", "ombre": "estoc", "fumee": "lancer", "shurikens": "tourbillon", "grace": "percee", "barricade": "incante_sol", "tourelle": "incante_sol"}
const LUEURS: Dictionary = {"rage": Color(1.0, 0.3, 0.12, 0.3), "souffle": Color(1.0, 0.8, 0.4, 0.35), "charge": Color(1.0, 0.75, 0.3, 0.25)}

static var _jets: Texture2D = null
static var _bouffee: Texture2D = null     # a puff of smoke


static func charger(composer) -> void:
	_jets = composer.get_tex("Decors/Jets")
	if _bouffee == null:
		_bouffee = _dessiner_bouffee()


## 26 px, lit from above on the left, four flat tones with a dark edge
static func _dessiner_bouffee() -> Texture2D:
	var im := Image.create_empty(26, 26, false, Image.FORMAT_RGBA8)
	var bosses: Array = [[Vector2(13, 14), 9.0], [Vector2(7, 15), 6.0], [Vector2(19, 15), 6.0], [Vector2(10, 8), 6.0], [Vector2(17, 9), 5.5]]
	for y in range(26):
		for x in range(26):
			var v := Vector2(x + 0.5, y + 0.5)
			var bord: float = -99.0
			var clair: float = 0.0
			for b: Array in bosses:
				var d: float = b[1] - v.distance_to(b[0])
				if d > bord:
					bord = d
					clair = -(v - b[0]).dot(Vector2(0.5, 0.86)) / b[1]
			if bord > 0.0:
				im.set_pixel(x, y, Color("5c5a68") if bord < 1.1 else Color("b9b6c0") if clair > 0.45 else Color("918e9c") if clair > -0.1 else Color("6c6a7a"))
	return ImageTexture.create_from_image(im)


## Its sheet, "": not a turret
static func image(c: VendettaCharacter) -> String:
	if not c.is_summon:
		return ""
	for cle: String in Techniques.races:
		if c.race_idx == int(Techniques.races[cle]):
			return TOURELLES + cle
	return ""


## False: somebody else's projectile
static func projectile(R: WorldRenderer, c: VendettaCharacter, centre: Vector2) -> bool:
	if _jets == null or Techniques.jets.is_empty():
		return false
	var cle = Techniques.jets.find_key(c.race_idx)
	if cle == null:
		return false
	var a: float = Vector2(c.dir_x - c.x, c.dir_y - c.y).angle()
	var col: int = JETS[cle]
	match str(cle):
		"shuriken", "chakram":
			a = R._temps * (26.0 if c.dir_x >= c.x else -26.0)
		"boulet", "obus":   # the smoke it leaves
			for k in range(4):
				R.draw_circle(centre - Vector2.from_angle(a) * (7.0 + k * 6.0), 4.2 - k * 0.8, Color(0.75, 0.73, 0.7, 0.38 - k * 0.08))
			a = 0.0
		"flamme":
			col += int(R._temps * 12.0) % 2
	R.draw_set_transform(centre, a)
	R.draw_texture_rect_region(_jets, Rect2(-CASE * 0.5, -CASE * 0.5, CASE, CASE), Rect2(col * CASE * R.FINESSE, 0.0, CASE * R.FINESSE, CASE * R.FINESSE))
	R.draw_set_transform(Vector2.ZERO)
	return true


# ---------------------------------------------------------------- on the ground
static func sol(R: WorldRenderer, z: Dictionary, ici: Vector2, a: float, age: float) -> void:
	match str(z["genre"]):
		"cri":
			for k in range(3):
				var v: float = clampf(age * 1.6 - k * 0.22, 0.0, 1.0)
				if v > 0.0:
					GrimoireRendu._anneau(R, ici, GrimoireRendu._rayon(z) * v, Color(1.0, 0.72, 0.28, 0.75 * (1.0 - v)), 4.0 - k)
		"fracas":
			var r: float = GrimoireRendu._rayon(z)
			if GrimoireRendu._faille != null:
				var e: int = 0 if age < 0.05 else 1 if age < 0.12 else 2 if age < 0.4 else 3
				var t: Vector2 = GrimoireRendu.FAILLE * (r / 190.0)
				R.draw_texture_rect_region(GrimoireRendu._faille, Rect2(ici - t * 0.5, t), Rect2(Vector2(e % 2, e / 2) * GrimoireRendu.FAILLE * GrimoireRendu.FINESSE, GrimoireRendu.FAILLE * GrimoireRendu.FINESSE), Color(1.0, 1.0, 1.0, a))
			var v: float = clampf(age * 2.4, 0.0, 1.0)
			GrimoireRendu._anneau(R, ici, r * v, Color(0.93, 0.85, 0.7, 0.8 * (1.0 - v)), 6.0 * (1.0 - v) + 1.0)
		"fumee":
			GrimoireRendu._halo(R, ici, GrimoireRendu._rayon(z) * 1.25, Color(0.16, 0.16, 0.2, a * 0.5))
		"tourelle":
			var q: Vector2 = GrimoireRendu._porteur(R, z)
			if q != Vector2.INF and GameDB.objects[int(z["objet"])]["magie"].has("rayon"):
				GrimoireRendu._anneau(R, ici, GrimoireRendu._rayon(z), Color(0.45, 0.85, 1.0, a * (0.34 + 0.12 * sin(R._temps * 2.5))), 2.0)
				GrimoireRendu._disque(R, 1, ici, 26.0, a * 0.6, Color(0.6, 1.2, 1.3), R._temps * 0.6)


# ---------------------------------------------------------------- among the people
const PIEU: Color = Color(0.45, 0.29, 0.16)
const PIEU_CLAIR: Color = Color(0.64, 0.44, 0.25)
const PIEU_SOMBRE: Color = Color(0.13, 0.08, 0.05)

static func debout(R: WorldRenderer, z: Dictionary, ici: Vector2, a: float, l: Array) -> void:
	if z["genre"] != "barricade":
		return
	var fin := Vector2(z["x2"], z["y2"])
	var n: int = maxi(3, roundi(ici.distance_to(fin) / 9.0))
	for k in range(n + 1):
		var pied: Vector2 = ici.lerp(fin, float(k) / n).round()
		var suite: Vector2 = ici.lerp(fin, float(mini(k + 1, n)) / n).round()
		l.append([pied.y, _pieu.bind(R, pied, suite, roundf((23.0 + float((k * 5) % 7)) * a), 1.0 if k % 2 == 0 else -1.0)])


## A stake in whole pixels, tied to the next one
static func _pieu(R: WorldRenderer, pied: Vector2, suite: Vector2, h: float, penche: float) -> void:
	if h < 6.0:
		return
	for y in range(int(h) + 1):
		var x: float = pied.x + roundf(penche * 3.0 * y / h)
		var large: float = 1.0 if y > h - 2.0 else 2.0 if y > h - 5.0 else 3.0
		R.draw_rect(Rect2(x - large - 1.0, pied.y - y, large * 2.0 + 1.0, 1.0), PIEU_SOMBRE)
		if y > 0 and y < h:
			R.draw_rect(Rect2(x - large, pied.y - y, large * 2.0 - 1.0, 1.0), PIEU if y < h - 5.0 else PIEU_CLAIR)
			R.draw_rect(Rect2(x - large, pied.y - y, 1.0, 1.0), PIEU_CLAIR)
	if suite != pied:
		for d: Array in [[0.0, PIEU_SOMBRE, 4.0], [0.0, PIEU_CLAIR, 2.0]]:
			R.draw_line(pied - Vector2(0.0, 11.0), suite - Vector2(0.0, 11.0), d[1], d[2])


# ---------------------------------------------------------------- over the people
static func dessus(R: WorldRenderer, z: Dictionary, ici: Vector2, a: float, age: float) -> void:
	var t: float = R._temps
	var genre: String = z["genre"]
	var q: Vector2 = ici
	if z.has("cible") and genre != "charge":
		q = GrimoireRendu._porteur(R, z)
		if q == Vector2.INF:
			return
	match genre:
		"charge":   # dust behind whoever runs
			var c: VendettaCharacter = R.sim.get_character(int(z["auteur"]))
			if c != null and c.is_visible() and R.voit_perso(c):
				var la: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height - 2.0)
				var sens: Vector2 = (la - ici).normalized()
				for k in range(9):
					var v: float = fposmod(t * 2.2 + k * 0.29, 1.0)
					var p: Vector2 = la - sens * v * 40.0 + sens.orthogonal() * (float(k % 3) - 1.0) * 7.0
					var t2: float = roundf(6.0 + v * 9.0)
					R.draw_texture_rect(_bouffee, Rect2((p - Vector2(t2 * 0.5, t2 * 0.5 + v * 7.0)).round(), Vector2(t2, t2)), false, Color(1.15, 1.0, 0.78, 0.8 * (1.0 - v)))
				for k in range(3):
					var de: Vector2 = la - Vector2(0.0, 8.0 + k * 7.0) - sens * 14.0
					R.draw_line(de, de - sens * (18.0 + k * 5.0), Color(1.0, 0.95, 0.8, 0.55), 1.5)
		"tourbillon":
			q = GrimoireRendu._porteur(R, z)
			if q == Vector2.INF:
				return
			var r: float = GrimoireRendu._rayon(z) * 0.82
			R.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, GrimoireRendu.PLAT), 0.0, q + Vector2(0.0, 3.0)))
			for k in range(3):
				var w: float = t * 15.0 + k * TAU / 3.0
				for j in range(7):   # blades with a tail that thins out
					R.draw_arc(Vector2.ZERO, r - k * 5.0, w - j * 0.21, w - j * 0.21 + 0.23, 6, Color(0.93, 0.97, 1.0, a * (0.95 - j * 0.13)), 6.5 - j * 0.85, true)
			R.draw_set_transform(Vector2.ZERO)
		"rage":
			for k in range(8):
				var v: float = fposmod(age * 1.1 + k * 0.37, 1.0)
				var p: Vector2 = q + Vector2(sin(k * 2.4) * 12.0, 14.0 - v * 34.0)
				R.draw_rect(Rect2(p.round(), Vector2(2.0, 3.0)), Color(1.0, 0.35 + 0.5 * v, 0.12, a * (1.0 - v)))
		"souffle":
			for k in range(10):
				var v: float = fposmod(age * 0.9 + k * 0.31, 1.0)
				GrimoireRendu._piece(R, 6, 2, q + Vector2(sin(k * 2.4) * 15.0, 18.0 - v * 32.0), 18.0, a * sin(PI * v))
		"venin":   # it drips from the blades
			for k in range(6):
				var v: float = fposmod(age * 0.9 + k * 0.17, 1.0)
				var p: Vector2 = (q + Vector2(-13.0 + k * 5.0, 1.0 + v * 16.0)).round()
				R.draw_rect(Rect2(p - Vector2(1.0, 1.0), Vector2(4.0, 6.0)), Color(0.08, 0.2, 0.04, a * (1.0 - v * v)))
				R.draw_rect(Rect2(p, Vector2(2.0, 4.0)), Color(0.5, 0.86, 0.2, a * (1.0 - v * v)))
				R.draw_rect(Rect2(p, Vector2(1.0, 2.0)), Color(0.85, 1.0, 0.6, a * (1.0 - v * v)))
		"fumee":
			var r: float = GrimoireRendu._rayon(z)
			for k in range(22):
				var w: float = k * 2.4 + t * 0.25 * (1.0 if k % 2 == 0 else -1.0)
				var d: float = r * sqrt((k + 0.5) / 22.0) * minf(1.0, 0.35 + age * 1.8)
				var p: Vector2 = ici + Vector2(cos(w) * d, sin(w) * d * GrimoireRendu.PLAT - 8.0 - 4.0 * sin(t + k))
				var c: float = 26.0 * (1.0 if k % 3 == 0 else 1.5) * minf(1.0, 0.4 + age * 2.0)
				R.draw_texture_rect(_bouffee, Rect2((p - Vector2(c, c) * 0.5).round(), Vector2(c, c)), false, Color(1.0, 1.0, 1.0, a * 0.62))
		"ombre":
			for bout: Vector2 in [ici, Vector2(z["x2"], z["y2"])]:
				for k in range(11):
					var v: float = clampf(age * 1.7, 0.0, 1.0)
					var p: Vector2 = bout - Vector2(0.0, 14.0) + Vector2.from_angle(k * 2.4) * (6.0 + 17.0 * v)
					R.draw_circle(p, 5.0 * (1.0 - v) + 1.0, Color(0.14, 0.08, 0.24, 0.85 * (1.0 - v)))
			R.draw_line(ici - Vector2(0.0, 14.0), Vector2(z["x2"], z["y2"] - 14.0), Color(0.5, 0.3, 0.8, 0.5 * a), 2.0)
		"shurikens":
			var pts: Array = z["points"]
			for k in range(0, pts.size(), 2):
				var la := Vector2(pts[k], pts[k + 1])
				var v: float = clampf(age / 0.26, 0.0, 1.0)
				var p: Vector2 = ici.lerp(la, v)
				if v < 1.0:
					R.draw_line(ici.lerp(la, maxf(0.0, v - 0.3)), p, Color(0.9, 0.95, 1.0, 0.6), 1.5)
					R.draw_set_transform(p, t * 30.0)
					R.draw_texture_rect_region(_jets, Rect2(-12.0, -12.0, 24.0, 24.0), Rect2(CASE * R.FINESSE, 0.0, CASE * R.FINESSE, CASE * R.FINESSE))
					R.draw_set_transform(Vector2.ZERO)
		"grace":
			var v: float = clampf(age / 0.45, 0.0, 1.0)
			var c := ici - Vector2(0.0, 13.0)
			for s: float in [-1.0, 1.0]:
				var u := Vector2(17.0 * s, 15.0)
				R.draw_line(c - u, c - u + u * 2.0 * minf(1.0, v * 2.0), Color(0.75, 0.04, 0.08, 1.0 - v), 5.0 * (1.0 - v) + 1.0, true)
				R.draw_line(c - u, c - u + u * 2.0 * minf(1.0, v * 2.0), Color(1.0, 0.92, 0.88, 1.0 - v), 1.5, true)


## How well somebody is seen: 0 for the enemies of whoever wears the veil
static func voile(S: GameSimulation, c: VendettaCharacter) -> float:
	if c.voile_fin <= S.duree_partie:
		return 1.0
	var p: VendettaCharacter = S.get_player()
	return VEILLE if p != null and p.team_id == c.team_id else 0.0
