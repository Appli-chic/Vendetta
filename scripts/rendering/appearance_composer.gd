class_name AppearanceComposer
extends RefCounted
## Loads, caches, and draws Vendetta textures: terrain tiles, layered character sprites,
## mounts, buildings, castles, decors, resources, treasures, effects, icons, and portraits.

var _tex_cache: Dictionary = {}  # lower_key -> Texture2D


func get_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	var k: String = rel_path.replace("\\", "/").to_lower()
	if _tex_cache.has(k):
		return _tex_cache[k]
	var res_p: String = GameDB.resolve_image(rel_path)
	if res_p.is_empty() or not ResourceLoader.exists(res_p):
		_tex_cache[k] = null
		return null
	var tex: Texture2D = load(res_p) as Texture2D
	if tex != null and (k.begins_with("persos/") or k.begins_with("apparences/") or tex.get_width() == 96 and k.begins_with("objets/") or k.begins_with("ressources/") or k.begins_with("boutons/ui/") or k.begins_with("boutons/construire/") or k == "decors/ressources" or k in ["decors/poissons", "decors/givre", "decors/pieges", "decors/tornade", "decors/astres", "decors/souffles", "decors/pointes"]):
		var ct := CanvasTexture.new()
		ct.diffuse_texture = tex
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tex = ct
	_tex_cache[k] = tex
	return tex


func get_item_icon(obj_idx: int) -> Texture2D:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size() or GameDB.objects[obj_idx].is_empty():
		return null
	var img_name: String = str(GameDB.objects[obj_idx].get("image", ""))
	if img_name.is_empty():
		return null
	var icone: Texture2D = get_tex("Objets/" + img_name)
	return Epiques.icone(icone) if Epiques.est(obj_idx) else icone


func get_resource_icon(res_idx: int) -> Texture2D:
	if res_idx < 0 or res_idx >= GameDB.resources.size() or GameDB.resources[res_idx].is_empty():
		return null
	var img_name: String = str(GameDB.resources[res_idx].get("image", ""))
	if img_name.is_empty():
		return null
	return get_tex("Ressources/" + img_name)


func get_building_icon(b_type: int) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	var img_btn: String = str(GameDB.buildings[b_type].get("image_btn", ""))
	if not img_btn.is_empty():
		var tex: Texture2D = get_tex("Boutons/Construire/" + img_btn)
		if tex != null:
			return tex
	var img_name: String = str(GameDB.buildings[b_type].get("image", ""))
	var tex2: Texture2D = get_tex("Boutons/Construire/" + img_name)
	if tex2 != null:
		return tex2
	return get_tex("Batiments/" + img_name)


func get_demolish_icon() -> Texture2D:
	return get_tex("Boutons/Construire/_Demolir")


func get_building_icon_atlas(b_type: int, state_row: int = 1) -> AtlasTexture:
	var tex: Texture2D = get_building_icon(b_type)
	if tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var cote: int = tex.get_width()   # squares, one under the other
	var row: int = clampi(state_row, 0, maxi(0, int(tex.get_height()) / cote - 1))
	atlas.region = Rect2(0, row * cote, cote, mini(cote, int(tex.get_height())))
	return atlas


func get_portrait(race_idx: int) -> Texture2D:
	if race_idx < 0 or race_idx >= GameDB.races.size() or GameDB.races[race_idx].is_empty():
		return null
	var p: String = str(GameDB.races[race_idx].get("portrait", ""))
	if p.is_empty():
		return null
	return get_tex(p)


func get_building_tex(b_type: int) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	return get_tex("Batiments/" + str(GameDB.buildings[b_type].get("image", "")))


## The RPG Maker MZ image of a building's stage (a row of its classic sheet:
## VB's visual state), drawn over its whole footprint; null when it has no MZ
## design, is animated, or the MZ sheets are missing (then use the sheet).
## `densite`: screen pixels per world pixel where it is drawn.
func get_building_stage_tex(b_type: int, stage: int, densite: float, neige: bool = false) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	var bd: Dictionary = GameDB.buildings[b_type]
	if int(bd.get("anim_frames", 1)) > 1:
		return null
	return BatimentsMZ.etape(str(bd.get("image", "")), int(bd.get("width", 64)), int(bd.get("height", 64)), int(bd.get("build_stages", 5)) + 1, stage, densite, neige)


func get_castle_tex(people_idx: int) -> Texture2D:
	if people_idx < 0 or people_idx >= GameDB.peoples.size():
		return null
	var pd: Dictionary = GameDB.peoples[people_idx]
	# the RPG Maker MZ castle when its sheet is on this computer
	var mz: Texture2D = ChateauxMZ.texture(str(pd.get("image", "")), int(pd.get("castle_w", 128)), int(pd.get("castle_h", 128)))
	if mz != null:
		return mz
	return get_tex("Batiments/Chateaux/" + str(pd.get("image", "")))


func get_effect_tex(eff_idx: int) -> Texture2D:
	if eff_idx < 0 or eff_idx >= GameDB.effects.size():
		return null
	return get_tex("Effets/" + str(GameDB.effects[eff_idx].get("file", "")))


func get_decor_tex(decor_type: int) -> Texture2D:
	if decor_type < 0 or decor_type >= GameDB.decors.size():
		return null
	return get_tex("Decors/" + str(GameDB.decors[decor_type].get("image", "")))


## The sheets of characters: 3 steps by 4 directions (up, right, down, left), the
## standing pose in the middle, FINESSE sheet pixels for one of the drawing. One
## pixel of the drawing is one of the world for all of them, so a dwarf is small and
## a dragon huge whatever the box they fight in (VendettaCharacter.width, height):
## the frame stands on the middle of the bottom of that box.
const FINESSE: int = 3
const CADRE := Vector2(32.0, 40.0)     # the frame of people

static func cadre(tex: Texture2D) -> Vector2:
	return Vector2(tex.get_width() / (3.0 * FINESSE), tex.get_height() / (4.0 * FINESSE))


## One layer, the middle of its feet at `pied`. Cut at the waterline: above it as
## is, below it faint and blue. `haut`, `bas`: rows of the frame left out (the hair
## under a helmet, the legs on a horse).
static func _dessiner_couche(canvas: CanvasItem, tex: Texture2D, pied: Vector2, col: int, row: int, mod: Color, ligne_eau: float, haut: float = 0.0, bas: float = 0.0) -> void:
	var c: Vector2 = cadre(tex)
	var pos := Vector2(roundf(pied.x - c.x * 0.5), pied.y - c.y)
	var fin: float = c.y - bas
	if row > 0:   # always empty; from far away the shadow of the row above would bleed into it
		haut = maxf(haut, 1.0)
	var eau: float = clampf(ligne_eau - pos.y, haut, fin)
	if eau > haut:
		canvas.draw_texture_rect_region(tex, Rect2(pos.x, pos.y + haut, c.x, eau - haut), Rect2(col * c.x * FINESSE, (row * c.y + haut) * FINESSE, c.x * FINESSE, (eau - haut) * FINESSE), mod)
	if fin > eau:
		canvas.draw_texture_rect_region(tex, Rect2(pos.x, pos.y + eau, c.x, fin - eau), Rect2(col * c.x * FINESSE, (row * c.y + eau) * FINESSE, c.x * FINESSE, (fin - eau) * FINESSE),
			Color(mod.r * 0.45, mod.g * 0.65, mod.b * 0.95, mod.a * 0.3))


## Where the hands of those who are not built like a human are, from a human's:
## towards their own side (front and back), down, forwards (in profile)
const MAINS: Dictionary = {"nainsm": Vector3(1, 3, 3), "nainsf": Vector3(1, 3, 3), "colossesm": Vector3(2, -2, 0), "colossesf": Vector3(2, -2, 0),
	"fees": Vector3(0, -3, 2), "centauresm": Vector3(0, -22, 9), "centauresf": Vector3(0, -22, 9), "porcotaures": Vector3(9, -8, 9)}
## Creatures with their weapon already in their hands, or none
const SANS_ARME: Array[String] = ["cavaliers", "familiers", "mannequins", "automates"]
const TETIERE: float = 20.0            # the hair above that row goes under a helmet
const JAMBES: float = 6.0              # and the feet of a rider are hidden

## Races with layers that are not built like a human ("Gabarit" in their settings):
## how much lower their head is, whose hands they have, whether helmets fit them.
## Their hair, eyes and helmets are those of the humans, moved; no worn clothes
const GABARITS: Dictionary = {
	"nain": {"tete": 5.0, "mains": "nainsm", "casque": true},
	"colosse": {"tete": -4.0, "mains": "colossesm", "casque": true},
	"fee": {"tete": 0.0, "mains": "fees", "casque": false},
}

var _couches: Dictionary = {}          # [folder, file] -> Texture2D or null
var _armes: Dictionary = {}            # object -> its sheet, held in the hand
var _fixes: Dictionary = {}            # [race, female, file] -> [sheet, name of its folder, what it holds]
var montrer_armes: bool = false        # a ready-made look with its weapon, for whoever is drawn (the menus)


## The sheet of a weapon or shield held in the hand, null: not one
func feuille_arme(objet: int) -> Texture2D:
	if objet < 0:
		return null
	if not _armes.has(objet):
		var o: Dictionary = GameDB.objects[objet]
		var tex: Texture2D = null
		if int(o.get("category", -1)) in [0, 1]:
			tex = get_tex("Apparences/Objets/Armes/" + str(o.get("image", "")))
			if tex == null and str(o.get("appearance_file_m", "")) != "":   # the Bombarde: its icon is called Canon
				tex = get_tex("Apparences/Objets/Armes/" + str(o["appearance_file_m"]).get_basename())
		_armes[objet] = _teinter(tex, objet)
	return _armes[objet]


## A weapon to strike with, held in one hand: not a shield
static func est_lame(objet: int) -> bool:
	var o: Dictionary = GameDB.objects[objet]
	return int(o.get("category", -1)) == 0 and float(o.get("bonus_attack", 0)) > 0.0


const MAIN_GAUCHE := Vector2(6.0, -2.0)   # in profile, from the near hand: forwards, up

## The weapon of the second hand: the other side of the body, seen from the front
## or from behind; in profile the far hand, darker, in front of the near one
func _dessiner_main_gauche(canvas: CanvasItem, tex: Texture2D, pied: Vector2, decal: Vector2, col: int, row: int, mod: Color, ligne_eau: float, genre: int) -> void:
	var frappe: bool = _en_geste(true)
	if row == 0 or row == 2:
		var ancre := Vector2(pied.x - decal.x, pied.y + decal.y)
		if frappe:
			_tourner(canvas, ancre, genre, row, true, mod, tex)
			ligne_eau = INF
		var c: Vector2 = cadre(tex)
		var x: float = roundf(ancre.x - c.x * 0.5)
		var haut: float = ancre.y - c.y
		var sec: float = clampf(ligne_eau - haut, 0.0, c.y)
		if sec > 0.0:   # a negative width turns the picture over
			canvas.draw_texture_rect_region(tex, Rect2(x, haut, -c.x, sec), Rect2(col * c.x * FINESSE, row * c.y * FINESSE, c.x * FINESSE, sec * FINESSE), mod)
	else:
		var ancre: Vector2 = pied + decal + Vector2(MAIN_GAUCHE.x if row == 1 else -MAIN_GAUCHE.x, MAIN_GAUCHE.y)
		if frappe:
			_tourner(canvas, ancre, genre, row, true, mod, tex)
			ligne_eau = INF
		_dessiner_couche(canvas, tex, ancre, col, row, Color(mod.r * 0.78, mod.g * 0.78, mod.b * 0.84, mod.a), ligne_eau)
	if frappe:
		canvas.draw_set_transform_matrix(penche)


static func _teinter(tex: Texture2D, objet: int) -> Texture2D:
	if tex != null and Epiques.est(objet):
		return lisser(Epiques.teindre(tex))
	if tex != null and Alliages.est(objet):
		return lisser(Alliages.teindre(tex, objet))
	return tex


static var _lisses: Dictionary = {}

## A sheet made at run time (the colours of an alloy), as sharp as the others
static func lisser(tex: Texture2D) -> Texture2D:
	if not _lisses.has(tex):
		var img: Image = tex.get_image()
		img.generate_mipmaps()
		var ct := CanvasTexture.new()
		ct.diffuse_texture = ImageTexture.create_from_image(img)
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_lisses[tex] = ct
	return _lisses[tex]


var geste: Array = []            # what who is drawn next is doing (Gestes.geste), []: nothing
var penche := Transform2D.IDENTITY   # ... and how they lean, already set on the canvas
var pointe := Vector2.ZERO       # where the end of their weapon, or their hand, was drawn

## How a weapon is carried: its angle (degrees, turned to the right), where it is
## held in profile and from the front (from the feet), and its length from there
const PORT: Array = [   # by kind (Panoplies)
	[-90, Vector2(6, -12), Vector2(7, -11), 4], [-45, Vector2(3, -7), Vector2(5, -7), 14], [-45, Vector2(3, -8), Vector2(5, -8), 9],
	[-62, Vector2(2, -12), Vector2(4, -8), 18], [-90, Vector2(2, -12), Vector2(6, -8), 14], [-90, Vector2(2, -12), Vector2(6, -8), 13],
	[-90, Vector2(2, -12), Vector2(8, -11), 16], [-90, Vector2(2, -12), Vector2(6, -9), 14], [-90, Vector2(2, -12), Vector2(8, -11), 15],
	[0, Vector2(4, -12), Vector2(6, -12), 6], [0, Vector2(3, -12), Vector2(3, -12), 8], [0, Vector2(0, -11), Vector2(5, -10), 14],
	[-90, Vector2(1, -9), Vector2(8, -9), 8], [-90, Vector2(8, -10), Vector2(7, -10), 4], [-90, Vector2(5, -10), Vector2(-7, -10), 4],
]
const TRAINE: int = 5            # pieces of the trail of a blade


## The angle a weapon is carried at, seen this way (radians)
static func _port(genre: int, row: int, gauche: bool) -> float:
	var a: float = float(PORT[genre][0])
	if genre == Panoplies.FUSIL and row % 2 == 0:   # upright, from the front
		a = -90.0
	if (row == 0 or row == 3) != (gauche and row % 2 == 0):
		a = 180.0 - a
	return deg_to_rad(a)


static func _prise(genre: int, row: int, gauche: bool) -> Vector2:
	var p: Vector2 = PORT[genre][1 if row % 2 == 1 else 2]
	return Vector2(-p.x, p.y) if (row == 0 or row == 3) != (gauche and row % 2 == 0) else p


## The angle of the weapon at this moment of the gesture, and its keys
func _angle(k: float, genre: int, row: int, gauche: bool) -> Array:
	var v: Array = Choregraphie.cles(Choregraphie.GESTES[geste[0]][3], maxf(k, 0.0))
	var repos: float = _port(genre, row, gauche)
	var vers: float = geste[3].angle()
	var s: float = -1.0 if (row == 3) != (gauche and row % 2 == 0) else 1.0
	var a: float
	if v[0] is Array:
		var de: float = repos if v[0][0] == Choregraphie.REPOS else vers + s * deg_to_rad(v[0][0])
		var la: float = repos if v[0][1] == Choregraphie.REPOS else vers + s * deg_to_rad(v[0][1])
		a = lerp_angle(de, la, v[0][2])
	else:
		a = vers + s * deg_to_rad(v[0])
	if k < 0.0:   # being raised
		a = lerp_angle(repos, a, k + 1.0)
		v[1] *= k + 1.0
		v[2] *= k + 1.0
	return [a, v]


## Does this hand take part in the gesture?
func _en_geste(gauche: bool) -> bool:
	return not geste.is_empty() and geste[1] and (geste[4] == 2 or (geste[4] == 1) == gauche)


## Turns the canvas for a weapon held by somebody who strikes; the trail of its
## blade is drawn first. Whoever calls puts the canvas back
func _tourner(canvas: CanvasItem, pied: Vector2, genre: int, row: int, gauche: bool, mod: Color, tex: Texture2D) -> void:
	var k: float = geste[2]
	var e: Array = _angle(k, genre, row, gauche)
	var prise: Vector2 = pied + _prise(genre, row, gauche)
	var ici: Vector2 = prise + geste[3] * float(e[1][1]) - Vector2(0.0, float(e[1][2]))
	var long: float = float(PORT[genre][3]) + 6.0
	pointe = ici + Vector2.from_angle(e[0]) * long
	var g: Array = Choregraphie.GESTES[geste[0]]
	if g[2] > 0.0 and k > g[1] and k < g[2] + 0.12 and genre > Panoplies.POING and genre < Panoplies.ARC:
		var c: Color = _lueur(tex)
		var a: float = 0.62 * mod.a * clampf((g[2] + 0.12 - k) / 0.12, 0.0, 1.0)
		var a0: float = e[0]
		for j in range(TRAINE):
			var kj: float = k - 0.030 * (j + 1) * (0.4 / g[0])
			if kj < g[1]:
				break
			var a1: float = _angle(kj, genre, row, gauche)[0]
			if absf(a1 - a0) > 1.6:
				break
			var u0 := Vector2.from_angle(a0)
			var u1 := Vector2.from_angle(a1)
			var c0 := Color(c, a * (1.0 - float(j) / TRAINE))
			var c1 := Color(c, a * (1.0 - float(j + 1) / TRAINE))
			canvas.draw_primitive([ici + u0 * long * 0.45, ici + u0 * long, ici + u1 * long * (1.0 - 0.02 * j), ici + u1 * long * (0.45 + 0.08 * j)], [Color(c, 0.0), c0, c1, Color(c, 0.0)], PackedVector2Array())
			a0 = a1
	canvas.draw_set_transform_matrix(penche * Transform2D(0.0, ici) * Transform2D(e[0] - _port(genre, row, gauche), Vector2.ZERO) * Transform2D(0.0, -prise))


## The colour a blade leaves in the air
static func _lueur(tex: Texture2D) -> Color:
	var c = _lueurs.get(tex)
	if c == null:
		c = _chercher_lueur(tex)
		_lueurs[tex] = c
	return c


static var _lueurs: Dictionary = {}    # sheet of a weapon -> the colour of its trail

static func _chercher_lueur(tex: Texture2D) -> Color:
	var f: String = tex.resource_path if not tex is CanvasTexture else (tex as CanvasTexture).diffuse_texture.resource_path if (tex as CanvasTexture).diffuse_texture != null else ""
	f = f.get_file().to_lower()
	for cle: String in LUEURS:
		if f.contains(cle):
			return LUEURS[cle]
	return Color(0.95, 0.97, 1.0)


const LUEURS: Dictionary = {"feu": Color(1.0, 0.6, 0.2), "flamberge": Color(1.0, 0.6, 0.2), "glace": Color(0.5, 0.88, 1.0), "cristal": Color(0.5, 0.9, 1.0),
	"runique": Color(0.78, 0.55, 1.0), "astrale": Color(0.7, 0.65, 1.0), "mortel": Color(0.8, 0.45, 0.95), "affaiblissant": Color(0.7, 0.95, 0.4),
	"blanc": Color(1.0, 0.95, 0.7), "nacree": Color(1.0, 0.9, 1.0), "faux": Color(0.75, 0.9, 0.95), "broyeuse": Color(1.0, 0.5, 0.45),
	"sorcier": Color(0.5, 1.0, 0.6), "mage": Color(0.5, 0.75, 1.0), "eventail": Color(1.0, 0.65, 0.8)}


## The weapon in the hand
func _dessiner_arme(canvas: CanvasItem, tex: Texture2D, pied: Vector2, col: int, row: int, mod: Color, ligne_eau: float, genre: int) -> void:
	if not _en_geste(false):
		_dessiner_couche(canvas, tex, pied, col, row, mod, ligne_eau)
		return
	_tourner(canvas, pied, genre, row, false, mod, tex)
	_dessiner_couche(canvas, tex, pied, col, row, mod, INF)
	canvas.draw_set_transform_matrix(penche)


## The shield goes forward when it strikes, or when they hide behind it
func _avance_bouclier() -> Vector2:
	if geste.is_empty() or not geste[1] or geste[2] < 0.0:
		return Vector2.ZERO
	var k: float = geste[2]
	match geste[0]:
		"heurt":
			return geste[3] * 8.0 * clampf(k / 0.25, 0.0, 1.0) * clampf((1.0 - k) / 0.4, 0.0, 1.0)
		"parade":
			return (geste[3] * 5.0 - Vector2(0.0, 3.0)) * clampf(k / 0.1, 0.0, 1.0) * clampf((1.0 - k) / 0.15, 0.0, 1.0)
	return Vector2.ZERO


## The race's fixed sheet, its folder and [weapon or null, second blade or null, shield or null]
## The attack sheets (Persos/Attaques, same name as the sheet): 6 poses (Gestes) by
## 3 directions, up, right, down; the left is the right turned over. SOUS rows more
## than the walking sheet under the feet: a fist, a head go lower. Large, so read
## when first needed, and only the last ones are kept.
const SOUS: float = 20.0
const ATTAQUES_MAX: int = 10
var pose: int = -1               # of who is drawn next, -1: as usual
var pose_sens: int = 0
var _attaques: Dictionary = {}   # sheet -> [path of its attack sheet or "", texture or null, asked for, last use in ms]


func a_attaque(c: VendettaCharacter) -> bool:
	var corps: Texture2D = null
	var feuille: String = GrimoireRendu.image(c)
	if feuille == "" and VB.sim != null:
		feuille = FauneRendu.image(VB.sim, c)
	if feuille != "":
		corps = get_tex(feuille)
	elif utilise_apparence_fixe(c):
		corps = _feuille_fixe(c, GameDB.races[c.race_idx])[0]
	return corps != null and _attaque(corps)[0] != ""


## Its entry, asked for in the background
func _attaque(corps: Texture2D) -> Array:
	var e = _attaques.get(corps)
	if e == null:
		var source: Texture2D = (corps as CanvasTexture).diffuse_texture if corps is CanvasTexture else corps
		var nom: String = source.resource_path
		e = [GameDB.resolve_image("Persos/Attaques/" + nom.get_file()) if "/monstres/" in nom.to_lower() else "", null, false, 0]
		_attaques[corps] = e
	if e[0] == "":
		return e
	e[3] = Time.get_ticks_msec()
	if e[1] == null:
		if not e[2]:
			e[2] = ResourceLoader.load_threaded_request(e[0]) == OK
		elif ResourceLoader.load_threaded_get_status(e[0]) == ResourceLoader.THREAD_LOAD_LOADED:
			var ct := CanvasTexture.new()
			ct.diffuse_texture = ResourceLoader.load_threaded_get(e[0])
			ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			e[1] = ct
			_oublier_attaques()
	return e


func _oublier_attaques() -> void:
	var l: Array = _attaques.values().filter(func(e: Array) -> bool: return e[1] != null)
	if l.size() > ATTAQUES_MAX:
		l.sort_custom(func(x: Array, y: Array) -> bool: return x[3] < y[3])
		l[0][1] = null
		l[0][2] = false


static func _dessiner_attaque(canvas: CanvasItem, tex: Texture2D, pied: Vector2, col: int, row: int, mod: Color, ligne_eau: float) -> void:
	var c := Vector2(tex.get_width() / (6.0 * FINESSE), tex.get_height() / (3.0 * FINESSE))
	var pos := Vector2(roundf(pied.x - c.x * 0.5), pied.y + SOUS - c.y)
	var haut: float = clampf(ligne_eau - pos.y, 0.0, c.y)   # nothing of a blow is seen under the water
	var l: float = -c.x if row == 3 else c.x
	canvas.draw_texture_rect_region(tex, Rect2(pos.x, pos.y, l, haut), Rect2(col * c.x * FINESSE, (1 if row == 3 else row) * c.y * FINESSE, c.x * FINESSE, haut * FINESSE), mod)


func _feuille_fixe(c: VendettaCharacter, r: Dictionary) -> Array:
	var cle: Array = [c.race_idx, c.female, c.race_sprite_file]
	if not _fixes.has(cle):
		var norm: String = str(r.get("appearance_path_f", "") if c.female else r.get("appearance_path_m", "")).replace("\\", "/")
		var tex: Texture2D = null
		if not norm.is_empty():
			if not c.race_sprite_file.is_empty():
				tex = get_tex((norm if norm.to_lower().begins_with("persos/") or norm.to_lower().begins_with("apparences/") else "Persos/" + norm) + "/" + c.race_sprite_file)
			if tex == null:
				if not norm.to_lower().begins_with("persos/"):
					norm = "Persos/" + norm
				var files: Array[String] = GameDB.list_appearance_files(norm)
				if not files.is_empty():
					tex = get_tex(norm + "/" + Tenues.moderne(c.race_sprite_file, files) if c.race_sprite_file != "" else norm + "/" + files[0])
		var tenus: Array = [null, null, null]
		var dossier: String = norm.trim_suffix("/").get_file().to_lower()
		if tex != null:
			for f: String in Tenues.armes(dossier, Tenues.moderne(c.race_sprite_file, GameDB.list_appearance_files(norm if norm.to_lower().begins_with("persos/") else "Persos/" + norm))):
				tenus[2 if Tenues.est_bouclier(f) else 0 if tenus[0] == null else 1] = get_tex(f)
		_fixes[cle] = [tex, dossier, tenus]
	return _fixes[cle]


## Size of what is drawn for a character, mount included
func taille(c: VendettaCharacter) -> Vector2:
	var t := CADRE
	var r: Dictionary = GameDB.races[c.race_idx] if c.race_idx >= 0 and c.race_idx < GameDB.races.size() else {}
	if utilise_apparence_fixe(c):
		var tex: Texture2D = _feuille_fixe(c, r)[0]
		if tex != null:
			t = cadre(tex)
	elif r.get("gabarit", "") == "colosse":
		t = Vector2(40.0, 48.0)
	if c.mount_obj_idx >= 0 and c.mount_obj_idx < GameDB.objects.size():
		var monture: Texture2D = _feuille_monture(c)
		if monture != null:
			t = Vector2(maxf(t.x, cadre(monture).x), maxf(t.y, cadre(monture).y))
	return t


func _feuille_monture(c: VendettaCharacter) -> Texture2D:
	var mo: Dictionary = GameDB.objects[c.mount_obj_idx]
	var mf: String = str(mo["appearance_file_f"] if c.female else mo["appearance_file_m"])
	return _resolve_overlay_tex(str(mo.get("appearance_path", "")), mf if mf != "" else str(mo.get("appearance_file_m", "")))


static var _tailles: Dictionary = {}

## Size of the frames of a sheet, for the simulation, which draws nothing
static func taille_image(chemin: String) -> Vector2:
	if not _tailles.has(chemin):
		var res: String = GameDB.resolve_image(chemin)
		var tex: Texture2D = load(res) as Texture2D if res != "" and ResourceLoader.exists(res) else null
		_tailles[chemin] = cadre(tex) if tex != null else Vector2.ZERO
	return _tailles[chemin]


const FACE: int = 3              # looking at us
const RETOURNEMENT: int = 220    # ms before who stops turns to us: between two legs of a way they do not
var _marche: Dictionary = {}     # instance id -> [direction walked, when]


## 1 up, 2 right, 3 down, 4 left. Not VB, which showed the back of whoever
## stands still: they face us, or the one they are fighting
func regard(c: VendettaCharacter) -> int:
	if c.is_projectile:
		return maxi(c.facing, 1)
	if c.moving and c.facing > 0:
		_marche[c.get_instance_id()] = [c.facing, Time.get_ticks_msec()]
		return c.facing
	if c.alive and c.is_in_combat() and VB.sim != null:
		var but: Object = null
		if c.action == VendettaCharacter.ACTION_ATTACK_CHAR and c.target_char_id >= 0 and c.target_char_id < VB.sim.characters.size():
			but = VB.sim.characters[c.target_char_id]
		elif c.action == VendettaCharacter.ACTION_ATTACK_HOUSE and c.target_house_id >= 0 and c.target_house_id < VB.sim.houses.size():
			but = VB.sim.houses[c.target_house_id]
		elif c.action == VendettaCharacter.ACTION_ATTACK_CASTLE and c.target_castle_id >= 0 and c.target_castle_id < VB.sim.castles.size():
			but = VB.sim.castles[c.target_castle_id]
		if but != null and but != c:
			var v := Vector2(but.x + but.width * 0.5 - c.x - c.width * 0.5, but.y + but.height - c.y - c.height)
			if absf(v.x) >= absf(v.y):
				return 2 if v.x > 0.0 else 4
			return FACE if v.y > 0.0 else 1
	var m = _marche.get(c.get_instance_id())
	if m != null:
		if Time.get_ticks_msec() - m[1] < RETOURNEMENT:
			return m[0]
		_marche.erase(c.get_instance_id())
	return FACE


## teinte: modulate of every layer (above 1 brightens, for the hit flash)
## feuille: drawn instead of its race's; sens: the way it looks, instead of its own
func draw_character(canvas: CanvasItem, c: VendettaCharacter, screen_pos: Vector2, alpha: float = 1.0, water_clip_y: int = 0, teinte: Color = Color.WHITE, immobile: bool = false, feuille: String = "", sens: int = 0) -> void:
	var debout: bool = immobile or (not c.moving and not c.get_volant() and not c.is_projectile)
	var col: int = 1 if c.walk_step == 3 or debout else clampi(c.walk_step, 0, 2)   # 1: standing
	var row: int = clampi((sens if sens > 0 else regard(c)) - 1, 0, 3)
	if not geste.is_empty():
		if pose_sens > 0 and sens == 0:   # turned towards who they strike, or spinning
			row = pose_sens - 1
		if geste[1] and debout:   # one foot forward, or back to gather strength
			col = 0 if geste[2] < 0.0 else 2 if geste[2] < 0.6 else 1
	var mod := Color(teinte.r, teinte.g, teinte.b, alpha)
	var pied := screen_pos + Vector2(c.width * 0.5, c.height)
	# In the water: one waterline for every layer (mount, body, equipment);
	# what is under it shows faintly, tinted by the water
	var ligne_eau: float = pied.y - float(water_clip_y) if water_clip_y > 0 else INF
	var r: Dictionary = GameDB.races[c.race_idx] if c.race_idx >= 0 and c.race_idx < GameDB.races.size() else {}
	if c.is_projectile:   # around its middle
		var trait_: Texture2D = _feuille_fixe(c, r)[0]
		if trait_ != null:
			_dessiner_couche(canvas, trait_, screen_pos + Vector2(c.width, c.height + cadre(trait_).y) * 0.5, col, row, mod, INF)
		return

	var fixe: bool = feuille != "" or utilise_apparence_fixe(c)
	var corps: Texture2D = null
	var dossier: String = ""
	if fixe:
		var f: Array = _feuille_fixe(c, r) if feuille == "" else [get_tex(feuille), feuille.get_base_dir().get_file().to_lower()]
		corps = f[0]
		dossier = f[1]
	if fixe and pose >= 0 and corps != null:
		var attaque: Texture2D = _attaque(corps)[1]
		if attaque != null:
			_dessiner_attaque(canvas, attaque, pied, pose, clampi((pose_sens if pose_sens > 0 else row + 1) - 1, 0, 3), mod, ligne_eau)
			return
	var gabarit: Dictionary = {} if fixe else GABARITS.get(r.get("gabarit", ""), {})
	if not gabarit.is_empty():
		dossier = gabarit["mains"]
	var mount_tex: Texture2D = null
	var mount_fg: bool = false
	var jambes: float = 0.0
	if c.mount_obj_idx >= 0 and c.mount_obj_idx < GameDB.objects.size() and (corps == null or cadre(corps).x <= 40.0):   # a horse rides nobody
		var mo: Dictionary = GameDB.objects[c.mount_obj_idx]
		mount_tex = _feuille_monture(c)
		if mount_tex != null:
			var fg_arr: Array = mo.get("appearance_fg", [])
			# The direction of the sprite row, not c.facing: slot 0 is empty
			# (the horse fell behind the rider, hidden by it)
			if row + 1 < fg_arr.size():
				mount_fg = bool(fg_arr[row + 1])
	var pied_cavalier: Vector2 = pied
	if mount_tex != null:
		var mo: Dictionary = GameDB.objects[c.mount_obj_idx]
		var dec := Vector2(float((mo.get("appearance_dx", [0, 0, 0, 0, 0]) as Array)[row + 1]), float((mo.get("appearance_dy", [0, 0, 0, 0, 0]) as Array)[row + 1]))
		pied_cavalier += dec
		if dec.y != 0.0:   # astride, not wings on their back
			jambes = JAMBES
	if mount_tex != null and not mount_fg:
		_dessiner_couche(canvas, mount_tex, pied, col, row, mod, ligne_eau)

	var rider_col: int = 1 if jambes > 0.0 else col
	var arme: Texture2D = null
	var genre: int = Panoplies.POING
	var bouclier: Texture2D = null
	var gauche: Texture2D = null       # a second blade, in the other hand
	var genre_gauche: int = Panoplies.POING
	var decal := Vector2.ZERO
	if not (fixe and (corps == null or SANS_ARME.has(dossier) or cadre(corps) != CADRE and not MAINS.has(dossier))):
		var tenus: Array = Panoplies.tenue(c)
		for f: String in tenus:   # those of the computer: the weapon of the moment, the tool of their trade
			var g: int = Panoplies.genre_feuille(f)
			if g == Panoplies.BOUCLIER:
				bouclier = get_tex(f)
			elif arme == null:
				arme = get_tex(f)
				genre = g
			else:
				gauche = get_tex(f)
				genre_gauche = g
		if tenus.is_empty():
			for i in range(mini(2, c.equipped.size())):
				var o: int = c.equipped[i]
				if o < 0 or i == 1 and c.equipped[0] == o and int(GameDB.objects[o].get("category", 0)) == 1:
					continue
				var tex: Texture2D = feuille_arme(o)
				if tex == null:
					continue
				if Panoplies.genre(o) == Panoplies.BOUCLIER:
					bouclier = tex
				elif arme == null:
					arme = tex
					genre = Panoplies.genre(o)
				else:
					gauche = tex
					genre_gauche = Panoplies.genre(o)
		if fixe and feuille == "" and arme == null and bouclier == null and (c.joueur > 0 or montrer_armes):   # the villagers of these races work empty-handed
			var siens: Array = _feuille_fixe(c, r)[2]
			arme = siens[0]
			gauche = siens[1]
			bouclier = siens[2]
			if arme != null:
				genre = Panoplies.genre_feuille((arme as CanvasTexture).diffuse_texture.resource_path if arme is CanvasTexture else arme.resource_path)
			if gauche != null:
				genre_gauche = Panoplies.genre_feuille((gauche as CanvasTexture).diffuse_texture.resource_path if gauche is CanvasTexture else gauche.resource_path)
		if not geste.is_empty() and Souffles.ARTS.has(geste[5]) and Souffles.ARTS[geste[5]][5] != "":   # another weapon, for this once; thrown, it leaves the hand
			arme = get_tex(Souffles.ARTS[geste[5]][5]) if geste[0] != "lancer" or geste[2] < 0.32 else null
			genre = Panoplies.genre_feuille(Souffles.ARTS[geste[5]][5])
			gauche = null
		if (fixe or not gabarit.is_empty()) and (arme != null or bouclier != null) and MAINS.has(dossier):
			var m: Vector3 = MAINS[dossier]
			decal = [Vector2(-m.x, m.y), Vector2(m.z, m.y), Vector2(m.x, m.y), Vector2(-m.z, m.y)][row]
	pointe = pied_cavalier + decal + (Vector2(0.0, -34.0) if not geste.is_empty() and geste[0] == "incante_ciel" else (geste[3] * 11.0 if not geste.is_empty() else Vector2.ZERO) - Vector2(0.0, 13.0))
	var avance: Vector2 = _avance_bouclier() if bouclier != null else Vector2.ZERO
	if row == 0:   # seen from behind, they are in front of the body
		if arme != null:
			_dessiner_arme(canvas, arme, pied_cavalier + decal, rider_col, row, mod, ligne_eau, genre)
		if bouclier != null:
			_dessiner_couche(canvas, bouclier, pied_cavalier + decal + avance, rider_col, row, mod, ligne_eau)
	if gauche != null and row != 2:   # in profile it is the far hand, held further forward
		_dessiner_main_gauche(canvas, gauche, pied_cavalier, decal, rider_col, row, mod, ligne_eau, genre_gauche)

	if fixe:
		if corps != null:
			_dessiner_couche(canvas, corps, pied_cavalier, rider_col, row, mod, ligne_eau, 0.0, jambes)
	else:
		# Skin and eyes, clothes, what is worn over them, then the hair, hidden above the
		# forehead by a helmet, then what is worn on the head or the back
		var dirs: Array = r["appearance_dirs_f"] if c.female else r["appearance_dirs_m"]
		var tetes: Array[Texture2D] = []
		var cheveux: Array[Texture2D] = []
		var corps_: Array[Texture2D] = []
		var habits: Array[Texture2D] = []
		var yeux: Array[Texture2D] = []
		var barbe: Texture2D = null
		var ailes: Texture2D = null
		var teinte_ch: String = Coiffures.DEFAUT   # of the hair, and of the beard
		var coiffe: bool = false
		for i in range(mini(dirs.size(), c.appearance_files.size())):
			var tex: Texture2D = _couche(str(dirs[i]), str(c.appearance_files[i]))
			if tex == null:
				continue
			var d: String = str(dirs[i]).to_lower()
			if d.contains("cheveux"):
				teinte_ch = Coiffures.teinte(str(c.appearance_files[i]))
				cheveux.append(Coiffures.teindre(tex, teinte_ch))
			elif d.contains("felins"):
				cheveux.append(tex)
			elif d.contains("yeux"):
				yeux.append(tex)
			elif d.contains("barbes"):
				barbe = tex
			elif d.contains("ailes"):
				ailes = tex
			elif d.contains("habits"):
				habits.append(tex)
			else:
				corps_.append(tex)
		for ov in c.appearance_overlays:
			if bool(ov.get("is_mount", false)):
				continue
			var objet: int = int(ov.get("obj_idx", -1))
			var tex: Texture2D = _teinter(_resolve_overlay_tex(str(ov.get("sub_dir", "")), str(ov.get("file", ""))), objet)
			if tex == null:
				continue
			var categorie: int = int(VB.of(objet, "category", 2))
			if not gabarit.is_empty() and (categorie != 3 or not gabarit["casque"]):
				continue
			if categorie == 2:
				habits.append(tex)
			else:
				tetes.append(tex)
				coiffe = coiffe or categorie == 3 and couvre(str(ov.get("file", "")))
		var tete: Vector2 = pied_cavalier + Vector2(0.0, gabarit.get("tete", 0.0))
		if ailes != null and row != 0:
			_dessiner_couche(canvas, ailes, pied_cavalier, rider_col, row, mod, ligne_eau)
		for tex in corps_:
			_dessiner_couche(canvas, tex, pied_cavalier, rider_col, row, mod, ligne_eau, 0.0, jambes)
		for tex in yeux:
			_dessiner_couche(canvas, tex, tete, rider_col, row, mod, ligne_eau)
		for tex in habits:
			_dessiner_couche(canvas, tex, pied_cavalier, rider_col, row, mod, ligne_eau, 0.0, jambes)
		if barbe != null and row != 0:
			_dessiner_couche(canvas, Coiffures.teindre(barbe, teinte_ch), tete, rider_col, row, mod, ligne_eau)
		for tex in cheveux:
			_dessiner_couche(canvas, tex, tete, rider_col, row, mod, ligne_eau, TETIERE if coiffe else 0.0)
		for tex in tetes:
			_dessiner_couche(canvas, tex, tete, rider_col, row, mod, ligne_eau)
		if ailes != null and row == 0:
			_dessiner_couche(canvas, ailes, pied_cavalier, rider_col, row, mod, ligne_eau)

	if row != 0:
		if arme != null:
			_dessiner_arme(canvas, arme, pied_cavalier + decal, rider_col, row, mod, ligne_eau, genre)
		if bouclier != null:
			_dessiner_couche(canvas, bouclier, pied_cavalier + decal + avance, rider_col, row, mod, ligne_eau)
	if gauche != null and row == 2:
		_dessiner_main_gauche(canvas, gauche, pied_cavalier, decal, rider_col, row, mod, ligne_eau, genre_gauche)
	if mount_tex != null and mount_fg:
		_dessiner_couche(canvas, mount_tex, pied, col, row, mod, ligne_eau)


## A character walking on the spot, seen from the front, both sides and the
## back, in rows of that many views filling the control
func dessiner_angles(vue: Control, c: VendettaCharacter, colonnes: int, pas: int) -> void:
	var avant: Array = [c.facing, c.walk_step, c.moving]
	c.moving = true   # at rest everyone faces the player
	var angles: Array[int] = [3, 4, 1, 2]
	var place := Vector2(vue.size.x / colonnes, vue.size.y / ceilf(float(angles.size()) / colonnes))
	var t: Vector2 = taille(c)
	var k: float = minf(place.x / t.x, place.y / t.y)
	c.walk_step = pas
	for i in range(angles.size()):
		c.facing = angles[i]
		vue.draw_set_transform(place * Vector2(i % colonnes, floori(float(i) / colonnes)), 0.0, Vector2(k, k))
		draw_character(vue, c, Vector2(place.x / k * 0.5 - c.width * 0.5, place.y / k - c.height), 1.0, 0)
	vue.draw_set_transform(Vector2.ZERO)
	c.facing = avant[0]
	c.walk_step = avant[1]
	c.moving = avant[2]


## A hat or a helmet that hides the hair under it: not a crown, a halo, fangs
static func couvre(fichier: String) -> bool:
	var f: String = fichier.to_lower()
	return f != "" and not (f.begins_with("krone") or f.begins_with("heiligenschein"))


func _couche(dossier: String, fichier: String) -> Texture2D:
	return get_tex("Apparences/" + dossier.replace("\\", "/") + "/" + Coiffures.coupe(fichier)) if fichier != "" else null


## Afficher_Persos: ChoisirApparence draws the race's fixed sprite sheet
## (AffPerso, the "Fixée" file or a metamorphosis object), otherwise the
## layered appearance (AffApparence); a race without layers has only the sheet.
static func utilise_apparence_fixe(c: VendettaCharacter) -> bool:
	if c.choose_appearance:
		return true
	var r: Dictionary = GameDB.races[c.race_idx] if c.race_idx >= 0 and c.race_idx < GameDB.races.size() else {}
	return int(r.get("appearance_categories", 0)) <= 0 or c.appearance_files.is_empty()


func _resolve_overlay_tex(sub_dir: String, fname: String) -> Texture2D:
	if fname.is_empty():
		return null
	var cle: Array = [sub_dir, fname]
	if not _couches.has(cle):
		_couches[cle] = _chercher_couche(sub_dir, fname)
	return _couches[cle]


func _chercher_couche(sub_dir: String, fname: String) -> Texture2D:
	var sub: String = sub_dir.replace("\\", "/").strip_edges().trim_suffix("/")   # ".\Images\Persos\...\" ends with a separator
	var candidates: Array[String] = []
	if not sub.is_empty():
		candidates.append("Apparences/" + sub + "/" + fname)
		candidates.append(sub + "/" + fname)
	candidates.append("Apparences/Objets/" + fname)
	candidates.append("Apparences/Races/" + fname)
	candidates.append("Apparences/Monstres/" + fname)
	candidates.append("Apparences/Habits/" + fname)
	candidates.append("Apparences/Cheveux/" + fname)
	candidates.append("Persos/" + fname)
	for path in candidates:
		var t: Texture2D = get_tex(path)
		if t != null:
			return t
	# VB finds an object's file anywhere under Apparences (the horses are in
	# Apparences/Objets/Chevaux, helmets in .../Casques...): by its name
	var chemin: String = chemin_apparence_par_nom(fname)
	return get_tex(chemin) if chemin != "" else null


static var _apparences_par_nom: Dictionary = {}

## The image of that file name (any extension) under Apparences, Objets first
static func chemin_apparence_par_nom(fname: String) -> String:
	if _apparences_par_nom.is_empty():
		var cles: Array = GameDB._images_map.keys()
		cles.sort_custom(func(a: String, b: String) -> bool:
			return (0 if a.begins_with("apparences/objets/") else 1) < (0 if b.begins_with("apparences/objets/") else 1))
		for k in cles:
			var cle: String = str(k)
			if cle.begins_with("apparences/"):
				var nom: String = cle.get_file().get_basename()
				if not _apparences_par_nom.has(nom):
					_apparences_par_nom[nom] = cle
	return str(_apparences_par_nom.get(fname.replace("\\", "/").get_file().get_basename().to_lower(), ""))
