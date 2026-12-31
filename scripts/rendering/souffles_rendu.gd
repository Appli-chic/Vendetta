class_name SoufflesRendu
extends RefCounted
## Draws what the monsters breathe, cast and tear out of the ground (Souffles).
## All of it follows from the time since it began: a client sees the same.

const RANGS: Dictionary = {"feu": 0, "gel": 1, "venin": 2, "ame": 3, "foudre": 4, "vague": 5, "lumiere": 6, "sang": 7}
const POUSSIERE: int = 8
const POINTES: Dictionary = {"pierre": 0, "cristal": 1, "or": 2, "fer": 3, "astral": 4, "racine": 5}
const LUEURS: Dictionary = {"feu": Color(1.0, 0.5, 0.12, 0.55), "gel": Color(0.4, 0.8, 1.0, 0.45), "venin": Color(0.4, 0.9, 0.2, 0.3),
	"ame": Color(0.2, 1.0, 0.65, 0.45), "foudre": Color(0.5, 0.75, 1.0, 0.7), "lumiere": Color(1.0, 0.9, 0.5, 0.6),
	"fleche_feu": Color(1.0, 0.5, 0.12, 0.4), "sang": Color(1.0, 0.2, 0.2, 0.3), "cristal": Color(0.3, 0.9, 1.0, 0.35), "astral": Color(0.5, 0.4, 1.0, 0.45)}
const TUILE: float = 40.0          # a puff
const POINTE := Vector2(32.0, 48.0)
const FINESSE: float = 3.0
const PLAT: float = 0.6
const BOUFFEES: int = 26           # in one breath
const VIE: float = 0.5             # s, of a puff
const CHUTE: float = 0.3           # s, before its fists reach the ground
const DEBUT: float = 0.14          # it draws breath first
const JET: float = 0.52            # ... then blows that long

static var _souffles: Texture2D = null
static var _pointes: Texture2D = null


static func charger(composer: AppearanceComposer) -> void:
	_souffles = composer.get_tex("Decors/Souffles")
	_pointes = composer.get_tex("Decors/Pointes")


## Who does it, null: gone or not seen
static func _auteur(R: WorldRenderer, z: Dictionary) -> VendettaCharacter:
	var c: VendettaCharacter = Souffles.auteur(R.sim, z)
	if c == null or not c.is_visible() or not R.voit_perso(c) and not R._en_vue(z["x"], z["y"]):
		return null
	return c


static func _milieu_x(R: WorldRenderer, c: VendettaCharacter) -> float:
	return R.position_affichee(c).x + c.width * 0.5


static func _hasard(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## Its mouth, as it is turned
static func _bouche(R: WorldRenderer, c: VendettaCharacter, z: Dictionary) -> Vector2:
	var b: Vector2 = Souffles.quoi(c, z)[3]
	var pied: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height)
	var v: Vector2 = Vector2(z["x"], z["y"]) - pied
	if absf(v.x) >= absf(v.y) * 0.8:
		return pied + Vector2(b.x * signf(v.x), -b.y)
	return pied + Vector2(0.0, -b.y * (0.8 if v.y > 0.0 else 1.0))


static func _bouffee(R: WorldRenderer, rang: int, age: float, ici: Vector2, taille: float, a: float = 1.0) -> void:
	var t: float = TUILE * taille
	R.draw_texture_rect_region(_souffles, Rect2((ici - Vector2(t, t) * 0.5).round(), Vector2(t, t)), Rect2(Vector2(clampi(int(age * 6.0), 0, 5), rang) * TUILE * FINESSE, Vector2(TUILE, TUILE) * FINESSE), Color(1.0, 1.0, 1.0, a))


## A warrior does not shake the ground like a giant
static func _ampleur(z: Dictionary) -> float:
	return 0.6 if z["art"] == "fendoir" else 1.0


# ---------------------------------------------------------------- on the ground
static func sol(R: WorldRenderer) -> void:
	for z: Dictionary in R.sim.souffles:
		var c: VendettaCharacter = _auteur(R, z)
		if c != null and z["type"] in ["cri", "ralliement"]:   # a voice that carries
			var pied: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height)
			for j in range(3):
				var k: float = (GrimoireRendu._age(R, z) - 0.12 - 0.13 * j) / 0.55
				if k > 0.0 and k < 1.0:
					GrimoireRendu._anneau(R, pied, 110.0 * k, Color(1.0, 0.85, 0.4, 0.75 * (1.0 - k)) if z["type"] == "ralliement" else Color(0.95, 0.4, 0.3, 0.65 * (1.0 - k)), 3.5 * (1.0 - k) + 1.0)
			continue
		if c == null or not POINTES.has(z["type"]):
			continue
		var t: float = GrimoireRendu._age(R, z) - CHUTE
		if t <= 0.0:
			continue
		var a: float = clampf(GrimoireRendu._reste(R, z) / 0.3, 0.0, 1.0)
		var ici := Vector2(z["x"], z["y"])
		var rayon: float = Souffles.RAYON_CHOC * _ampleur(z)
		GrimoireRendu._halo(R, ici, rayon * 1.15 * minf(1.0, t * 5.0), Color(0.10, 0.06, 0.03, 0.5 * a))
		if t < 0.45:   # the shock runs outwards
			var k: float = t / 0.45
			GrimoireRendu._anneau(R, ici, rayon * 1.25 * k, Color(0.95, 0.88, 0.72, 0.7 * (1.0 - k)), 5.0 * (1.0 - k) + 1.0)


# ---------------------------------------------------------------- among the people
## [the height of its foot, how to draw it]
static func debout(R: WorldRenderer) -> Array:
	var l: Array = []
	if _pointes == null:
		return l
	for z: Dictionary in R.sim.souffles:
		if not POINTES.has(z["type"]) or _auteur(R, z) == null:
			continue
		var t: float = GrimoireRendu._age(R, z)
		var reste: float = GrimoireRendu._reste(R, z)
		var ici := Vector2(z["x"], z["y"])
		for k in range(8 if z["art"] != "fendoir" else 4):   # from the middle outwards
			var r: float = Souffles.RAYON_CHOC * _ampleur(z) * sqrt((k + 0.4) / 8.0)
			var pied: Vector2 = (ici + Vector2.from_angle(k * 2.4 + float(int(z["debut"]) % 6)) * Vector2(1.0, PLAT) * r).round()
			var ne: float = t - CHUTE - r * 0.0035
			var fin: float = reste - 0.03 * (k % 4)
			if ne > 0.0 and fin > 0.0:
				var etape: int = 3 if fin < 0.12 else 0 if ne < 0.05 else 1 if ne < 0.1 else 2
				l.append([pied.y, _pointe.bind(R, POINTES[z["type"]], etape, pied, (1.0 - 0.3 * r / Souffles.RAYON_CHOC) * (1.0 if z["art"] != "fendoir" else 0.55))])
	return l


static func _pointe(R: WorldRenderer, sorte: int, etape: int, pied: Vector2, taille: float) -> void:
	var t: Vector2 = POINTE * taille
	R.draw_texture_rect_region(_pointes, Rect2((pied - Vector2(t.x * 0.5, t.y * 0.92)).round(), t), Rect2(Vector2(etape, sorte) * POINTE * FINESSE, POINTE * FINESSE))


# ---------------------------------------------------------------- over the people
static func dessus(R: WorldRenderer) -> void:
	if _souffles == null:
		return
	for z: Dictionary in R.sim.souffles:
		var c: VendettaCharacter = _auteur(R, z)
		var d: Array = Souffles.quoi(c, z) if c != null else []
		if d.is_empty():
			continue
		var t: float = GrimoireRendu._age(R, z)
		var la := Vector2(z["x"], z["y"])
		match int(d[1]):
			Souffles.COUP:
				_marquer(R, c, z, t, la)
			Souffles.TOUR:
				_balayer(R, c, z, d, t)
			Souffles.LIGNE:
				_elan(R, c, z, d, t, la)
			Souffles.JET:
				_jeter(R, c, z, t, la)
			Souffles.SOIN:
				for k in range(7):   # it rises round the wounded
					var age: float = (t - 0.3 - 0.05 * k) / 0.7
					if age > 0.0 and age < 1.0:
						_bouffee(R, RANGS["lumiere"], age, la + Vector2(sin(k * 2.4) * 13.0, -4.0 - 30.0 * age), 0.35, 0.85)
			Souffles.GARDE:
				var a: float = clampf(t / 0.12, 0.0, 1.0) * clampf(GrimoireRendu._reste(R, z) / 0.2, 0.0, 1.0)
				var ici: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height - 14.0)
				var angle: float = (la - Vector2(0.0, 14.0) - ici).angle()
				R.draw_arc(ici, 17.0, angle - 0.85, angle + 0.85, 14, Color(0.7, 0.85, 1.0, 0.75 * a), 2.0, true)
				R.draw_arc(ici, 20.0, angle - 0.6, angle + 0.6, 12, Color(1.0, 0.95, 0.75, 0.45 * a), 1.0, true)
			Souffles.CONE:
				_souffler(R, c, z, d, t)
			Souffles.CHAINE:
				_foudroyer(R, c, z, t)
			Souffles.CHOC:
				for k in range(9 if z["art"] != "fendoir" else 5):   # dust thrown up
					var age: float = (t - CHUTE - 0.02 * (k % 3)) / 0.55
					if age > 0.0 and age < 1.0:
						_bouffee(R, POUSSIERE, age, la + Vector2.from_angle(k * TAU / (9.0 if z["art"] != "fendoir" else 5.0)) * Vector2(1.0, PLAT) * Souffles.RAYON_CHOC * _ampleur(z) * (0.35 + 0.85 * age) - Vector2(0.0, 10.0 * age), 0.85 if z["art"] != "fendoir" else 0.55, 0.9)


## Puffs leave its mouth one after the other, spread and slow down as they grow
static func _souffler(R: WorldRenderer, c: VendettaCharacter, z: Dictionary, d: Array, t: float) -> void:
	var de: Vector2 = _bouche(R, c, z)
	var la := Vector2(z["x"], z["y"] - 12.0)
	# Its mouth may be right over who it breathes on, or past them: it breathes before it all the same
	var avant: float = float(d[2]) * 0.22
	if absf(de.x - _milieu_x(R, c)) > 1.0:
		var cote: float = signf(de.x - _milieu_x(R, c))
		la.x = de.x + cote * maxf(avant, (la.x - de.x) * cote)
	else:
		var vers: float = 1.0 if z["y"] >= c.y + c.height else -1.0
		la.y = de.y + vers * maxf(avant, (la.y - de.y) * vers)
	var sens: float = (la - de).angle()
	var loin: float = clampf(de.distance_to(la) * 1.35, float(d[2]) * 0.45, float(d[2]))
	var rang: int = RANGS.get(z["type"], POUSSIERE)
	var gros: float = clampf(float(d[2]) / 130.0, 0.6, 1.25)
	for k in range(BOUFFEES):
		var age: float = (t - DEBUT - JET * k / BOUFFEES) / VIE
		if age <= 0.0 or age >= 1.0:
			continue
		var h: int = int(z["debut"]) * 31 + k * 7
		var angle: float = sens + (_hasard(h) - 0.5) * 2.0 * Souffles.OUVERTURE * 0.75
		var course: float = 1.0 - (1.0 - age) * (1.0 - age)
		var ici: Vector2 = de + Vector2.from_angle(angle) * loin * course * (0.8 + 0.3 * _hasard(h + 3))
		if rang == 0 or rang == 3:   # flames and souls rise at the end
			ici.y -= 12.0 * age * age
		_bouffee(R, rang, age, ici, gros * (0.75 + 0.5 * age), 0.96)


const VOL: float = 0.35            # s, to reach its target (Souffles.DELAI)

## What is thrown: [sheet, column, row, the middle of the thing from the middle of
## the bottom of its frame, turns a second (0: it points where it goes), the angle
## it is drawn at]
const LANCES: Dictionary = {
	"dague": ["Apparences/Objets/Armes/Dague", 1, 1, Vector2(4, -10), 3.5, 0.0], "hache": ["Apparences/Objets/Armes/Hache", 1, 2, Vector2(9, -12), 3.0, 0.0],
	"javelot": ["Apparences/Objets/Armes/Pique", 1, 2, Vector2(7, -13), 0.0, -PI / 2.0], "fleches": ["Persos/Projectiles/Fleches/Fleche", 1, 1, Vector2.ZERO, 0.0, 0.0],
	"fleche_feu": ["Persos/Projectiles/Fleches/Fleche", 1, 1, Vector2.ZERO, 0.0, 0.0], "carreau": ["Persos/Projectiles/Fleches/Fleche", 1, 1, Vector2.ZERO, 0.0, 0.0],
	"rocher": ["Persos/Projectiles/Pierres/Pierre", 1, 1, Vector2.ZERO, 1.2, 0.0], "caillou": ["Persos/Projectiles/Pierres/Pierre", 1, 1, Vector2.ZERO, 2.0, 0.0],
	"balle": ["Persos/Projectiles/Balles/Balles", 1, 1, Vector2.ZERO, 0.0, 0.0],
}
const BOUTS: Array = [Vector2(-5, 0), Vector2(5, 0)]


static func _jeter(R: WorldRenderer, c: VendettaCharacter, z: Dictionary, t: float, la: Vector2) -> void:
	var type: String = z["type"]
	var depart: float = 0.0 if type in ["fleches", "fleche_feu", "carreau", "balle"] else 0.12
	var de: Vector2 = _bouche(R, c, z)
	var but: VendettaCharacter = R.sim.get_character(int(z["cible"])) if int(z["cible"]) >= 0 else null
	var cibles: Array = [(R.position_affichee(but) + Vector2(but.width, but.height) * 0.5) if but != null and but.is_visible() else la - Vector2(0.0, 14.0)]
	if type == "fleches":
		for p: VendettaCharacter in Souffles.touches(R.sim, c, z):
			cibles.append(R.position_affichee(p) + Vector2(p.width, p.height) * 0.5)
		while cibles.size() < 3:
			cibles.append(cibles[0] + Vector2(-14.0 + 24.0 * (cibles.size() % 2), 9.0 - 14.0 * (cibles.size() % 2)))
	for j in range(cibles.size()):
		var vers: Vector2 = cibles[j]
		var k: float = (t - depart - 0.07 * j) / (VOL - depart)
		if k <= 0.0:
			continue
		if k < 1.0:
			var courbe: float = {"rocher": 46.0, "caillou": 22.0, "javelot": 16.0, "os": 26.0, "hache": 14.0, "fleches": 20.0}.get(type, 0.0) if j == 0 or type == "fleches" else 0.0
			if type == "venin":
				courbe = 24.0
			var ici: Vector2 = de.lerp(vers, k) - Vector2(0.0, courbe * 4.0 * k * (1.0 - k))
			var sens: float = (vers - de - Vector2(0.0, courbe * 4.0 * (1.0 - 2.0 * k))).angle()
			if LANCES.has(type):
				if type == "fleche_feu":
					for q in range(4):
						_bouffee(R, RANGS["feu"], 0.1 + 0.18 * q, ici - Vector2.from_angle(sens) * (6.0 + 7.0 * q), 0.42 - 0.06 * q, 0.9)
				_projectile(R, type, ici, sens, t)
			elif type == "os":
				R.draw_set_transform(ici, t * 16.0)
				for passe in [[3.5, Color(0.13, 0.10, 0.09)], [1.8, Color(0.93, 0.90, 0.80)]]:
					R.draw_line(BOUTS[0], BOUTS[1], passe[1], passe[0])
					for bout: Vector2 in BOUTS:
						for cote in [-1.7, 1.7]:
							R.draw_circle(bout + Vector2(0.0, cote), passe[0] * 0.5 + 0.7, passe[1])
				R.draw_set_transform(Vector2.ZERO)
			else:   # a ball of what it is made of, and what it leaves behind
				for q in range(5):
					_bouffee(R, RANGS.get(type, POUSSIERE), 0.08 + 0.15 * q, ici - Vector2.from_angle(sens) * 8.0 * q, 0.62 - 0.09 * q, 0.95 - 0.12 * q)
		elif k < 2.2:   # it bursts
			var age: float = (k - 1.0) / 1.2
			if RANGS.has(type) or type == "fleche_feu":
				for q in range(5):
					_bouffee(R, RANGS.get(type, 0), age, vers + Vector2.from_angle(q * TAU / 5.0 + 0.4) * 15.0 * age, 0.55, 0.9)
			elif type == "rocher":
				for q in range(6):
					_bouffee(R, POUSSIERE, age, vers + Vector2.from_angle(q * TAU / 6.0) * Vector2(20.0, 11.0) * age + Vector2(0.0, 8.0), 0.6, 0.9)
			elif type != "os":
				_etincelles(R, vers, age, 5, 9.0, Color(1.0, 0.92, 0.7))


static func _projectile(R: WorldRenderer, type: String, ici: Vector2, sens: float, t: float) -> void:
	var l: Array = LANCES[type]
	var tex: Texture2D = R.composer.get_tex(l[0])
	if tex == null:
		return
	var f: Vector2 = AppearanceComposer.cadre(tex)
	var milieu: Vector2 = Vector2(f.x * 0.5, f.y) + l[3] if l[3] != Vector2.ZERO else f * 0.5
	var gros: float = 1.7 if type == "rocher" else 1.0
	R.draw_set_transform(ici, t * TAU * float(l[4]) * (1.0 if absf(sens) < PI / 2.0 else -1.0) if l[4] > 0.0 else sens - float(l[5]), Vector2(gros, gros))
	R.draw_texture_rect_region(tex, Rect2(-milieu, f), Rect2(Vector2(l[1], l[2]) * f * AppearanceComposer.FINESSE, f * AppearanceComposer.FINESSE))
	R.draw_set_transform(Vector2.ZERO)


static func _etincelles(R: WorldRenderer, ici: Vector2, age: float, n: int, r: float, c: Color) -> void:
	for q in range(n):
		var v := Vector2.from_angle(q * TAU / n + 0.5)
		R.draw_line(ici + v * r * (0.3 + age), ici + v * r * (0.7 + 1.1 * age), Color(c, 1.0 - age), 2.0 * (1.0 - age) + 0.5)


## A cut in the air: a crescent, thick in the middle, running from one end to the other
static func _entaille(R: WorldRenderer, ici: Vector2, angle: float, l: float, k: float, c: Color) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	var avant: float = clampf(k / 0.35, 0.0, 1.0)
	var arriere: float = clampf((k - 0.3) / 0.7, 0.0, 1.0)
	var u := Vector2.from_angle(angle)
	var n: Vector2 = u.orthogonal()
	for q in range(6):
		var a: float = lerpf(arriere, avant, q / 6.0)
		var b: float = lerpf(arriere, avant, (q + 1) / 6.0)
		var pa: Vector2 = ici + u * l * (a - 0.5) + n * l * 0.22 * (1.0 - pow(2.0 * a - 1.0, 2.0))
		var pb: Vector2 = ici + u * l * (b - 0.5) + n * l * 0.22 * (1.0 - pow(2.0 * b - 1.0, 2.0))
		var large: float = l * 0.13 * sin(PI * (a + b) * 0.5)
		R.draw_line(pa, pb, Color(0.12, 0.05, 0.06, 0.55 * c.a), large + 1.8)
		R.draw_line(pa, pb, c, maxf(0.8, large))


## The marks on its target of a bite, of claws, of a blow
static func _marquer(R: WorldRenderer, c: VendettaCharacter, z: Dictionary, t: float, la: Vector2) -> void:
	var but: VendettaCharacter = R.sim.get_character(int(z["cible"])) if int(z["cible"]) >= 0 else null
	var ici: Vector2 = (R.position_affichee(but) + Vector2(but.width, but.height) * 0.5) if but != null and but.is_visible() else la - Vector2(0.0, 14.0)
	var gros: float = clampf(c.width / 30.0, 0.85, 2.2)
	var k: float = (t - 0.14) / 0.42
	match str(z["type"]):
		"griffes":
			for passe in range(2 if z["art"] == "griffes" else 1):
				for j in range(3):
					_entaille(R, ici + Vector2((j - 1) * 6.0 * gros, 0.0), (1.1 if passe == 0 else PI - 1.1), 24.0 * gros, k - 0.45 * passe - 0.06 * j, Color(1.0, 0.93, 0.88, 0.95))
		"entailles":
			var n: int = 4 if z["art"] == "rafale" else 1
			for j in range(n):
				_entaille(R, ici + Vector2(0.0, -2.0), [0.7, 2.4, -0.1, 1.6][j] if n > 1 else (ici - R.position_affichee(c) - Vector2(c.width, c.height) * 0.5).angle(), 25.0, k - 0.3 * j, Color(0.95, 0.98, 1.0, 0.95))
		"crocs":   # two rows of teeth that close
			var serre: float = clampf((t - 0.05) / 0.14, 0.0, 1.0)
			var a: float = clampf(t / 0.06, 0.0, 1.0) * clampf((0.5 - t) / 0.15, 0.0, 1.0)
			if a > 0.0:
				for cote in [-1.0, 1.0]:
					var y: float = cote * lerpf(15.0, 1.5, serre * serre) * gros
					for j in range(5):
						var x: float = (j - 2) * 4.6 * gros
						var h: float = (7.5 - absf(j - 2) * 1.0) * gros
						var base: float = y + cote * (h + absf(j - 2) * -1.2)
						R.draw_primitive([ici + Vector2(x - 2.9 * gros, base + cote), ici + Vector2(x + 2.9 * gros, base + cote), ici + Vector2(x, y - cote * 1.4)], [Color(0.14, 0.06, 0.07, a), Color(0.14, 0.06, 0.07, a), Color(0.14, 0.06, 0.07, a)], PackedVector2Array())
						R.draw_primitive([ici + Vector2(x - 1.9 * gros, base), ici + Vector2(x + 1.9 * gros, base), ici + Vector2(x, y)], [Color(0.93, 0.88, 0.76, a), Color(0.93, 0.88, 0.76, a), Color(1.0, 1.0, 0.97, a)], PackedVector2Array())
			if serre >= 1.0:
				_etincelles(R, ici, clampf((t - 0.19) / 0.25, 0.0, 1.0), 6, 9.0 * gros, Color(0.85, 0.12, 0.12))
		"heurt":
			if k > 0.0 and k < 1.0:
				_etincelles(R, ici, k, 8, 13.0, Color(1.0, 0.9, 0.5))
				R.draw_arc(ici, 5.0 + 13.0 * k, 0.0, TAU, 20, Color(1.0, 1.0, 0.9, 0.8 * (1.0 - k)), 3.0 * (1.0 - k) + 0.5, true)
			elif k >= 1.0 and but != null and but.entrave_fin > R.sim.duree_partie:   # it sees stars
				for j in range(3):
					var ou: Vector2 = ici + Vector2(cos(t * 7.0 + j * TAU / 3.0) * 9.0, -20.0 + sin(t * 7.0 + j * TAU / 3.0) * 3.0)
					_etincelles(R, ou, 0.1, 4, 3.2, Color(1.0, 0.9, 0.35))


## All round itself: blades, a tail, a body that spins
static func _balayer(R: WorldRenderer, c: VendettaCharacter, z: Dictionary, d: Array, t: float) -> void:
	var k: float = (t - 0.06) / 0.62
	if k <= 0.0 or k >= 1.15:
		return
	var pied: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height - minf(12.0, c.height * 0.25))
	var r: float = c.width * 0.5 + float(d[2]) * 0.85
	var tours: float = 1.0 if z["type"] == "queue" else 1.6
	var debut: float = (Vector2(z["x"], z["y"]) - pied).angle()
	var a: float = clampf((1.15 - k) / 0.3, 0.0, 1.0)
	var bout: float = debut + minf(k, 1.0) * TAU * tours
	R.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, PLAT), 0.0, pied))
	for j in range(16):
		var a0: float = bout - 0.13 * j
		if a0 < debut:
			break
		var u0 := Vector2.from_angle(a0)
		var u1 := Vector2.from_angle(a0 - 0.13)
		var f0: float = a * (1.0 - j / 16.0)
		var f1: float = a * (1.0 - (j + 1) / 16.0)
		var teinte: Color = Color(0.85, 0.75, 0.55) if z["type"] == "queue" else Color(0.92, 0.96, 1.0)
		R.draw_primitive([u0 * r * 0.72, u0 * r, u1 * r, u1 * r * 0.72], [Color(teinte, 0.0), Color(teinte, 0.8 * f0), Color(teinte, 0.8 * f1), Color(teinte, 0.0)], PackedVector2Array())
	R.draw_set_transform(Vector2.ZERO)
	for j in range(6):   # and the dust it lifts
		var age: float = (k - j / 6.0) / 0.5
		if age > 0.0 and age < 1.0:
			_bouffee(R, POUSSIERE, age, pied + Vector2.from_angle(debut + j / 6.0 * TAU * tours) * Vector2(1.0, PLAT) * r * (0.85 + 0.2 * age) - Vector2(0.0, 6.0 * age), 0.55 if c.width <= 40 else 0.9, 0.7)


## Straight through
static func _elan(R: WorldRenderer, c: VendettaCharacter, _z: Dictionary, d: Array, t: float, la: Vector2) -> void:
	var k: float = (t - 0.2) / 0.5
	if k <= 0.0 or k >= 1.0:
		return
	var pied: Vector2 = R.position_affichee(c) + Vector2(c.width * 0.5, c.height)
	var u: Vector2 = pied.direction_to(la)
	var n: Vector2 = u.orthogonal()
	var gros: float = clampf(c.width / 32.0, 0.8, 1.8)
	for j in range(4):
		_bouffee(R, POUSSIERE, clampf(k + 0.05 * j, 0.0, 0.95), pied - u * (4.0 + 9.0 * j) - Vector2(0.0, 8.0 * k), 0.6 * gros, 0.8 * (1.0 - k))
	var tete: Vector2 = pied - Vector2(0.0, 14.0) + u * float(d[2]) * minf(1.0, k * 2.2)
	for j in range(5):
		var ecart: Vector2 = n * (j - 2) * 4.0 * gros
		var bout: Vector2 = tete + ecart - u * absf(j - 2) * 7.0
		R.draw_line(bout - u * (30.0 - absf(j - 2) * 5.0) * (1.0 - k), bout, Color(1.0, 1.0, 0.95, 0.75 * (1.0 - k)), 2.2 if j == 2 else 1.3)


static func _foudroyer(R: WorldRenderer, c: VendettaCharacter, z: Dictionary, t: float) -> void:
	var de: Vector2 = _bouche(R, c, z)
	if t < 0.32:   # it gathers in its hands
		_bouffee(R, RANGS["foudre"], fposmod(t * 6.0, 0.66), de, 0.5 + t * 1.6)
	if t < DEBUT or t > 0.8:
		return
	var a: float = clampf((0.8 - t) / 0.25, 0.0, 1.0)
	var la := Vector2(z["x"], z["y"] - 14.0)
	GrimoireRendu._eclair(R, [de.x, de.y, la.x, la.y], a)
	_bouffee(R, RANGS["foudre"], fposmod(t * 4.0, 0.8), la, 1.0, a)
	if t > Souffles.DELAI * 0.8:
		for p: VendettaCharacter in Souffles.touches(R.sim, c, z):
			var ou: Vector2 = R.position_affichee(p) + Vector2(p.width, p.height) * 0.5
			GrimoireRendu._eclair(R, [la.x, la.y, ou.x, ou.y], a)


# ---------------------------------------------------------------- light
static func eclairer(R: WorldRenderer, couche: CanvasItem) -> void:
	for z: Dictionary in R.sim.souffles:
		var c: VendettaCharacter = _auteur(R, z)
		if c == null or not LUEURS.has(z["type"]):
			continue
		var t: float = GrimoireRendu._age(R, z)
		var a: float = clampf((t - 0.08) / 0.15, 0.0, 1.0) * clampf(GrimoireRendu._reste(R, z) / 0.4, 0.0, 1.0)
		var l: Color = LUEURS[z["type"]]
		var la := Vector2(z["x"], z["y"] - 10.0)
		var lieux: Array = [la] if POINTES.has(z["type"]) or z["art"] == "soin" else [_bouche(R, c, z), la]
		for ici: Vector2 in lieux:
			couche.draw_mesh(R._maillage_halo, null, Transform2D(0.0, Vector2(74.0, 74.0 * PLAT), 0.0, ici), Color(l.r, l.g, l.b, l.a * a * (0.88 + 0.12 * sin(R._temps * 23.0))))
