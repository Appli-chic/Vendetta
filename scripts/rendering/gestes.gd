class_name Gestes
extends RefCounted
## (not in VB) What a blow looks like: who strikes lunges at the target and swings
## their weapon, who is hit gives way, a gun spits fire, and a spell cast from afar
## runs from the caster to the target. Read from what changes between two ticks
## (the attack that drops, the life that drops), so it is the same on a client.

const DUREE_RECUL: float = 0.2
const DUREE_JET: float = 0.45
const DUREE_BOUCHE: float = 0.32
const ARMEMENT: float = 0.86       # its attack is this full again: it raises its weapon, its arms, its head
const LEVER: float = 0.14          # s, to raise it
## The columns of an attack sheet: raised, coming down, down; breath in, cry, cry
enum { LEVE, ABAT, BAS, INSPIRE, CRI, CRI2 }
const LOIN: float = 44.0           # farther than that from the target, no blade
const MAGIE: float = 1.5           # so much magic gone at once: a spell
## The skill of a spell -> the row of Decors/Souffles that gathers in the hand
const ECOLES: Dictionary = {20: 0, 21: 3, 22: 6, 23: 6, 27: 4}
## The effect of an attack (as GameDB numbers them) -> what crosses the air: a row
## of Decors/Flux, or ECLAIR
const FEU: int = 0
const MORT: int = 1
const FEERIE: int = 2
const VIE: int = 3
const ECLAIR: int = 9
const JETS: Dictionary = {2: FEU, 5: FEU, 7: FEU, 12: MORT, 22: FEERIE, 28: ECLAIR}
const TIRS: Array[int] = [18, 29]  # a cannon, a gun
const TUILE := Vector2(32.0, 24.0)
const FINESSE: float = 3.0
const RAYON_CHAINE: float = 80.0

var _composer: AppearanceComposer
var _flux: Texture2D
var _bouche: Texture2D
var _attaques: Dictionary = {}     # instance id -> attack left at the last tick, of those who fight
var _coups: Dictionary = {}        # instance id -> [age, direction, name of the gesture (Choregraphie), of people?, which hand: 0, 1, 2 both, how long, what gathers in the hand or -1, an art?]
var _suites: Dictionary = {}       # instance id -> how many blows: no two alike in a row
var _leves: Dictionary = {}        # instance id -> [since when it is raised, for whoever draws]
var _magies: Dictionary = {}       # instance id -> magic left at the last tick
var _arts: Dictionary = {}         # author -> when the last art seen began
var _temps: float = 0.0
var _reculs: Dictionary = {}       # instance id -> [age, direction]
var _jets: Array = []              # {"genre", "de": character, "vers": character or building, "autres": [], "age"}
var _bouches: Array = []           # [age, where, angle]
var _touches: Array = []           # who lost life in the last tick
var _vue: Rect2
static var _tireurs: Dictionary = {}   # race of a projectile -> does it leave with a flame


func charger(composer: AppearanceComposer) -> void:
	_composer = composer
	_flux = composer.get_tex("Decors/Flux")
	_bouche = composer.get_tex("Decors/Bouche")


func vider() -> void:
	for d in [_attaques, _coups, _reculs, _suites, _leves, _magies, _arts]:
		d.clear()
	_jets.clear()
	_bouches.clear()


func debut_tick(vue: Rect2, sim: GameSimulation) -> void:
	_vue = vue.grow(160.0)
	_touches.clear()
	for z: Dictionary in sim.souffles:   # more than a blow has begun
		if sim.duree_partie - int(z["debut"]) > 2 or _arts.get(z["auteur"], -1) == z["debut"]:
			continue
		_arts[z["auteur"]] = z["debut"]
		var c: VendettaCharacter = Souffles.auteur(sim, z)
		if c != null and c.is_visible() and _vue.has_point(Vector2(c.x, c.y)):
			_art(c, z)
	if _arts.size() > 200:
		_arts.clear()


func _art(c: VendettaCharacter, z: Dictionary) -> void:
	var gens: bool = Panoplies.personne(c)
	var a: Array = Souffles.ARTS.get(z["art"], [])
	var nom: String = "cri"
	if a.is_empty():
		nom = "fracas" if int(Souffles.don(c)[1]) == Souffles.CHOC else "incante" if int(Souffles.don(c)[1]) == Souffles.CHAINE else "cri"
	else:
		nom = a[4]
	# Those built otherwise do it in their own way
	if gens and not Choregraphie.GESTES.has(nom):
		nom = {"griffes": "une_deux", "morsure": "agrippe", "bond": "percee", "charge": "percee", "fracas": "fendoir", "queue": "moulinet", "tourne": "tourbillon", "cri": "haleine"}.get(nom, "direct")
	elif not gens and not Choregraphie.CORPS.has(nom):
		nom = {"moulinet": "tourne", "tourbillon": "tourne", "rafale": "griffes", "fendoir": "fracas", "percee": "charge", "heurt": "poings", "tir": "lancer", "ralliement": "cri", "haleine": "cri", "tete": "corne", "estoc": "patte"}.get(nom, "patte")
	if nom == "incante" and gens:
		nom = ["incante", "incante_ciel", "incante_sol"][2 if int(a[1]) == Souffles.CHOC else 1 if int(a[1]) in [Souffles.SOIN, Souffles.CHAINE] else 0]
	var sens: Vector2 = _milieu(c).direction_to(Vector2(z["x"], z["y"] - 14.0))
	_commencer(c, sens, nom, gens, 2 if nom == "rafale" else 0, SoufflesRendu.RANGS.get(z["type"], -1) if nom.begins_with("incante") else -1, z["art"] if not a.is_empty() else "-")


func _commencer(c: VendettaCharacter, sens: Vector2, nom: String, gens: bool, main: int = 0, magie: int = -1, art: String = "") -> void:
	_coups[c.get_instance_id()] = [0.0, sens if sens != Vector2.ZERO else Vector2.DOWN, nom, gens, main, Choregraphie.duree(nom, gens), magie, art]
	_leves.erase(c.get_instance_id())


static func _milieu(o: Object) -> Vector2:
	return Vector2(o.x + o.width * 0.5, o.y + o.height * 0.5)


## Somebody as they are after the last tick; `blesse`: they have just lost life
func suivre(sim: GameSimulation, c: VendettaCharacter, blesse: bool) -> void:
	var id: int = c.get_instance_id()
	if blesse:
		_touches.append(c)
	if c.magic > 0.0 or _magies.has(id):
		var reste = _magies.get(id)
		_magies[id] = c.magic
		if reste != null and c.magic < float(reste) - MAGIE and c.alive and c.is_visible() and _vue.has_point(Vector2(c.x, c.y)):
			_incanter(c)
	if not c.is_in_combat():
		if not _attaques.is_empty():
			_attaques.erase(id)
		return
	var avant = _attaques.get(id)
	_attaques[id] = c.attack
	if avant == null or c.attack >= float(avant) - 0.01 or not _vue.has_point(Vector2(c.x, c.y)) or not c.is_visible():
		return
	var but: Object = Panoplies._cible(c)
	if but == null or but == c:
		return
	var sens: Vector2 = _milieu(c).direction_to(_milieu(but))
	var gens: bool = Panoplies.personne(c)
	var genre: int = 0                 # 0 a blow, 1 a spell, 2 a shot
	var effet: int = c.get_effet_attaque()
	if c.projectile_race >= 0 and not Panoplies.degaine(c):
		genre = 2
	elif Panoplies.ecart(c, but) > LOIN or JETS.get(effet, -1) in [FEU, MORT, FEERIE, ECLAIR] and c._eq_cat(0) == 1:
		genre = 1
		if JETS.has(effet):
			_jets.append({"genre": JETS[effet], "de": c, "vers": but, "autres": [], "age": 0.0, "large": c.bonus_aoe_radius > 0})
		elif effet in TIRS:
			genre = 2
			_bouches.append([0.0, _milieu(c) + sens * 12.0, sens.angle()])
	if but is VendettaCharacter and genre == 0:
		_reculs[but.get_instance_id()] = [0.0, sens]
	var en_cours = _coups.get(id)
	if en_cours != null and (en_cours[7] != "" or not gens and en_cours[0] < en_cours[5] * 0.6):   # an art, or quick blows: the gesture runs to its end
		return
	var n: int = _suites.get(id, 0) + 1
	_suites[id] = n
	var nom: String = Choregraphie.coup(c, n)
	var main: int = 0
	if gens:
		var g: Array = Panoplies.genres(c)
		if genre == 1 and g[0] in [Panoplies.POING, Panoplies.BATON, Panoplies.ORBE]:
			nom = "incante"
		elif genre == 2 and not g[0] in [Panoplies.ARC, Panoplies.ARBALETE, Panoplies.FUSIL, Panoplies.FRONDE]:
			nom = "lancer" if g[0] in [Panoplies.HACHE, Panoplies.DAGUE] else "incante"
		elif g[1] > Panoplies.POING and g[1] < Panoplies.ARC:   # one hand, the other, then both
			main = [0, 1, 0, 1, 2][(n + c.id) % 5]
		elif g[1] == Panoplies.BOUCLIER and (n + c.id) % 5 == 4:
			nom = "heurt"
	elif genre > 0:
		nom = "incante" if genre == 1 else "lancer"
	_commencer(c, sens, nom, gens, main, (SoufflesRendu.RANGS[{FEU: "feu", MORT: "ame", FEERIE: "lumiere", ECLAIR: "foudre"}[JETS[effet]]] if JETS.get(effet, -1) in [FEU, MORT, FEERIE, ECLAIR] else -1) if nom == "incante" else -1)


## A spell has been cast: the way they hold themselves says which kind
func _incanter(c: VendettaCharacter) -> void:
	var deja = _coups.get(c.get_instance_id())
	if deja != null and deja[7] != "":
		return
	var dernier: int = int(c.cooldowns.back().get("obj_idx", -1)) if not c.cooldowns.is_empty() else -1
	var od: Dictionary = GameDB.objects[dernier] if dernier >= 0 else {}
	var gens: bool = Panoplies.personne(c)
	var but: Object = Panoplies._cible(c) if c.is_in_combat() else null
	var sens: Vector2 = _milieu(c).direction_to(_milieu(but)) if but != null and but != c else [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][clampi(c.facing, 0, 4)]
	var ecole: int = int(od.get("skill_idx", 27))
	var nom: String = "incante"
	if gens:
		if ecole == 22 or int(od.get("summon_race", -1)) >= 0 and ecole != 23:
			nom = "incante_ciel"
		elif ecole == 23 or od.has("piege"):
			nom = "incante_sol"
	_commencer(c, sens, nom, gens, 0, ECOLES.get(ecole, 4), "-")


## A projectile that has just left
func depart(sim: GameSimulation, c: VendettaCharacter) -> void:
	if not _tireurs.has(c.race_idx):
		var chemin: String = str(GameDB.races[c.race_idx].get("appearance_path_m", "")).to_lower()
		_tireurs[c.race_idx] = "balles" in chemin or "boulets" in chemin
	if not _tireurs[c.race_idx] or not _vue.has_point(Vector2(c.x, c.y)):
		return
	var tireur: VendettaCharacter = sim.get_character(c.master_id)
	var sens := Vector2(c.dir_x - c.x, c.dir_y - c.y).normalized()
	_bouches.append([0.0, (_milieu(tireur) if tireur != null else _milieu(c)) + sens * 14.0, sens.angle()])


## The lightning goes on to those struck round its target
func fin_tick() -> void:
	for j: Dictionary in _jets:
		if j["age"] == 0.0 and j["large"] and j["genre"] == ECLAIR:
			for c: VendettaCharacter in _touches:
				if c != j["vers"] and c != j["de"] and c.team_id != j["de"].team_id and _milieu(c).distance_to(_milieu(j["vers"])) < RAYON_CHAINE:
					j["autres"].append(c)


func avancer(delta: float) -> void:
	_temps += delta
	for id in _coups.keys():
		_coups[id][0] += delta
		if _coups[id][0] >= _coups[id][5]:
			_coups.erase(id)
	for id in _reculs.keys():
		_reculs[id][0] += delta
		if _reculs[id][0] >= DUREE_RECUL:
			_reculs.erase(id)
	for i in range(_jets.size() - 1, -1, -1):
		_jets[i]["age"] += delta
		if _jets[i]["age"] >= DUREE_JET:
			_jets.remove_at(i)
	for i in range(_bouches.size() - 1, -1, -1):
		_bouches[i][0] += delta
		if _bouches[i][0] >= DUREE_BOUCHE:
			_bouches.remove_at(i)


## What somebody is doing, for whoever draws them (AppearanceComposer), null: they
## walk or stand as usual. [name, of people?, how far, direction, hand, art]
func geste(c: VendettaCharacter) -> Array:
	var id: int = c.get_instance_id()
	var coup = _coups.get(id)
	if coup != null:
		return [coup[2], coup[3], coup[0] / coup[5], coup[1], coup[4], coup[7]]
	if c.alive and c.is_in_combat() and c.attack >= c.bonus_max_attack * ARMEMENT and c.is_visible():
		var but: Object = Panoplies._cible(c)
		if but != null and but != c and Panoplies.ecart(c, but) < maxf(LOIN * 0.5, c.bonus_attack_range + 4.0):
			var gens: bool = Panoplies.personne(c)
			var nom: String = Choregraphie.coup(c, _suites.get(id, 0) + 1)
			if not _leves.has(id):
				_leves[id] = _temps
			return [nom, gens, minf(1.0, (_temps - _leves[id]) / LEVER) - 1.0, _milieu(c).direction_to(_milieu(but)), 0, ""]   # below 0: raising it
	if not _leves.is_empty():
		_leves.erase(id)
	return []


## The column of its attack sheet, -1: it walks or stands as usual
func pose(c: VendettaCharacter, g: Array) -> int:
	if g.is_empty() or g[1] or not _composer.a_attaque(c):
		return -1
	return LEVE if g[2] < 0.0 else Choregraphie.pose(g[0], g[2])


static func _vers(v: Vector2) -> int:
	if absf(v.x) >= absf(v.y) * 0.8:
		return 2 if v.x > 0.0 else 4
	return 3 if v.y > 0.0 else 1


## The way they are turned, as `regard` counts them; 0: as usual
static func sens_coup(g: Array) -> int:
	if g.is_empty() or g[2] < 0.0:
		return 0
	var s: int = _vers(g[3])
	var tour: int = 0
	if g[1]:
		tour = 1 if g[0] == "tourbillon" and g[2] < 0.82 else 0
	else:
		tour = Choregraphie.CORPS[g[0]][3]
	if tour == 1:
		return (s - 1 + int(g[2] * 9.0)) % 4 + 1
	if tour == 2 and g[2] > 0.18 and g[2] < 0.72:   # its side, its back, its side
		return (s - 1 + int((g[2] - 0.18) / 0.18) + 1) % 4 + 1
	return s


## The body: [how far from its place, how it leans]
func corps(c: VendettaCharacter, g: Array) -> Array:
	var v := Vector2.ZERO
	var penche: float = 0.0
	if not g.is_empty():
		var k: Array
		var part: float = 1.0
		if g[2] < 0.0:
			part = g[2] + 1.0
		if g[1]:
			k = Choregraphie.cles(Choregraphie.GESTES[g[0]][3], maxf(0.0, g[2])).slice(3)
		else:
			k = Choregraphie.cles(Choregraphie.CORPS[g[0]][1], maxf(0.0, g[2]))
		var large: float = clampf(c.width / 32.0, 0.8, 2.2) if not g[1] else 1.0
		var monte: bool = c.mount_obj_idx >= 0
		v = (g[3] * float(k[0]) * large - Vector2(0.0, float(k[1]) * (0.0 if monte else 1.0))) * part
		if absf(g[3].x) >= absf(g[3].y) * 0.8:
			penche = deg_to_rad(float(k[2])) * signf(g[3].x) * part
		else:   # seen from the front or the back it would only tilt sideways
			penche = deg_to_rad(float(k[2])) * 0.25 * part
		if monte:
			penche *= 0.3
	if not _reculs.is_empty():
		var recul = _reculs.get(c.get_instance_id())
		if recul != null:
			v += recul[1] * 3.0 * (1.0 - recul[0] / DUREE_RECUL)
	return [v.round(), penche]


## What gathers in the hand of a caster, once they are drawn; the trail of a blade
## is drawn with it (AppearanceComposer)
func magie(R: WorldRenderer, c: VendettaCharacter, ici: Vector2) -> void:
	var coup = _coups.get(c.get_instance_id())
	if coup == null or coup[6] < 0 or SoufflesRendu._souffles == null:
		return
	var k: float = coup[0] / coup[5]
	if k > 0.62:
		return
	var a: float = clampf(k / 0.12, 0.0, 1.0) * clampf((0.62 - k) / 0.16, 0.0, 1.0)
	for j in range(3):   # drawn in, round the hand
		var t: float = fposmod(k * 2.4 + j / 3.0, 1.0)
		SoufflesRendu._bouffee(R, coup[6], 0.25 + 0.3 * t, ici + Vector2.from_angle(j * TAU / 3.0 + k * 9.0) * 13.0 * (1.0 - t), 0.2 + 0.12 * t, a * t)
	SoufflesRendu._bouffee(R, coup[6], fposmod(k * 2.0, 0.7), ici, 0.22 + 0.35 * minf(1.0, k / 0.4), a)


# ---------------------------------------------------------------- over the people
func dessiner(R: WorldRenderer) -> void:
	for b: Array in _bouches:
		if _bouche == null or not R._en_vue(b[1].x, b[1].y):
			continue
		R.draw_set_transform(b[1], b[2])
		R.draw_texture_rect_region(_bouche, Rect2(-4.0, -16.0, 48.0, 32.0), Rect2(int(b[0] / DUREE_BOUCHE * 4.0) * 144.0, 0.0, 144.0, 96.0))
		R.draw_set_transform(Vector2.ZERO)
	for j: Dictionary in _jets:
		var de: Vector2 = _place(R, j["de"])
		var vers: Vector2 = _place(R, j["vers"])
		if not R._en_vue(de.x, de.y) and not R._en_vue(vers.x, vers.y):
			continue
		var a: float = clampf((DUREE_JET - j["age"]) / 0.15, 0.0, 1.0)
		if j["genre"] == ECLAIR:
			GrimoireRendu._eclair(R, [de.x, de.y, vers.x, vers.y], a)
			for c in j["autres"]:
				var la: Vector2 = _place(R, c)
				GrimoireRendu._eclair(R, [vers.x, vers.y, la.x, la.y], a)
		else:
			ruban(R, j["genre"], de + de.direction_to(vers) * 10.0, de.lerp(vers, minf(1.0, 0.3 + j["age"] / 0.12)), a)


static func _place(R: WorldRenderer, o: Object) -> Vector2:
	return (R.position_affichee(o) if o is VendettaCharacter else Vector2(o.x, o.y)) + Vector2(o.width, o.height) * 0.5


## A row of Decors/Flux laid from one point to the other, running that way
func ruban(R: WorldRenderer, rang: int, de: Vector2, vers: Vector2, a: float) -> void:
	var l: float = de.distance_to(vers)
	if _flux == null or l < 2.0:
		return
	var e: int = int(R._temps * 14.0) % 4
	R.draw_set_transform(de, (vers - de).angle())
	var x: float = 0.0
	while x < l:
		var t: float = minf(TUILE.x, l - x)
		R.draw_texture_rect_region(_flux, Rect2(x, -TUILE.y * 0.5, t, TUILE.y), Rect2(Vector2(e * TUILE.x, rang * TUILE.y) * FINESSE, Vector2(t, TUILE.y) * FINESSE), Color(1.0, 1.0, 1.0, a))
		x += TUILE.x
	R.draw_set_transform(Vector2.ZERO)
