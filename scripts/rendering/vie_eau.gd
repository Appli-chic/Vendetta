class_name VieEau
extends RefCounted
## Life on and around the water (not in the VB game): a few stones along the
## shores, gulls, ducks, jumping fish, faint jellyfish lights at night; the
## jetties and boats of the fishermen.
## Only drawn, never seen by the simulation. Everything follows from the map and
## the renderer's clock, so nothing is saved nor sent over the network.
## All of it stays ON the water: things lying under it looked wrong.

const IMAGE: String = "res://assets/images/Decors/Eau.png"   # our own drawings, PX each, in a row
const PX: int = 96
const PIERRES: Array[int] = [0, 1]
const BARQUE_COTE: int = 2      # each boat is followed by its near side alone, drawn over who sits in it
const BARQUE_BOUT: int = 4
const OISEAUX: String = "res://assets/images/Decors/Oiseaux.png"   # CASE each, heading left
const CASE: float = 96.0
const RANG_CANARD: int = 0      # drake, duck, duckling: 3 swimming (side), 1 head under water, 2 facing out, 2 from the back
const RANG_MOUETTE: int = 3     # side, facing out, from the back: 4 beats of the wings
const RANG_POISSON: int = 6     # 3 beats of the tail

const TAUX_PIERRES: float = 0.05       # of the shore cells

# ---- Animals
const GRAND_CASES: int = 350           # cells of a large water...
const GRAND_FOND: float = 5.0          # ... with some this far from the land
const BLOC: int = 14                   # cells: at most one spot of animals in each such square
const TAILLE: float = 18.0             # world px of a case
const FLOTTAISON: float = 5.0          # the water line of a duck, under the middle of its case
const ALTITUDE: float = 34.0
const DUREE_SAUT: float = 0.75         # s

# ---- Fishermen
const TAILLE_BARQUE: float = 36.0
const ASSISE: float = 7.0              # px: how much higher than a swimmer somebody sits in a boat

var tex: Texture2D
var oiseaux: Texture2D
var spots: Array[Dictionary] = []      # {"pos", "rayon", "espece", "de"}
var _monde: WorldMap
var _planches: Array = []              # [texture, region] of the boards: jetty going up or down, then sideways
var _amarrees: Dictionary = {}         # house id -> [how visible its moored boat is, when it was last drawn]
var _pontons: Dictionary = {}          # house id -> Barques.rive, and "cle": where the hut stood


static func creer(world: WorldMap) -> VieEau:
	if world == null or not ResourceLoader.exists(IMAGE):
		return null
	var v := VieEau.new()
	v._monde = world
	v.tex = load(IMAGE)
	v.oiseaux = load(OISEAUX)
	v._trouver_spots(TerrainMZ._profondeurs(world))
	var carte: String = TerrainMZ.DOSSIER + "World_B.png"
	if ResourceLoader.exists(carte):
		for r: Rect2i in [Rect2i(96, 0, 48, 48), Rect2i(144, 0, 48, 48)]:
			var img: Image = (load(carte) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			img = img.get_region(r)
			img = img.get_region(img.get_used_rect())
			img.generate_mipmaps()
			v._planches.append(ImageTexture.create_from_image(img))
	return v


static func _source(k: int) -> Rect2:
	return Rect2(k * PX, 0, PX, PX)


# ================================================================ shores
## A few stones right against the land. Laid once, one node per chunk.
static func rives(world: WorldMap, profondeur: PackedInt32Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	if not ResourceLoader.exists(IMAGE):
		return out
	var w: int = world.width
	var h: int = world.height
	var noeuds: Dictionary = {}
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if profondeur[y * w + x] != 3:   # right against the land
				continue
			var de: int = hash(Vector2i(x * 41 + 3, y * 23 + 9)) & 0x7FFFFFFF
			if float(de % 1000) / 1000.0 > TAUX_PIERRES:
				continue
			var vers := Vector2i.ZERO
			for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				if world.terrain_type[(y + d.y) * w + x + d.x] != WorldMap.T_EAU:
					vers = d
					break
			var l: float = 17.0 * (0.85 + float(de / 1000 % 40) / 100.0)
			var pied := Vector2((x + 0.5 + vers.x * 0.15) * world.tile_w, (y + 0.75 + vers.y * 0.15) * world.tile_h)
			var r := Rect2(pied - Vector2(l * 0.5, l * 0.68), Vector2(l, l))
			if de / 7 % 2 == 1:
				r = TerrainMZ._miroir(r)
			var k := Vector2i(x / TerrainMZ.CHUNK_DECOR, y / TerrainMZ.CHUNK_DECOR)
			if not noeuds.has(k):
				var n := TerrainMZ._Decors.new()
				n.texture = load(IMAGE)
				n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				noeuds[k] = n
				out.append(n)
			noeuds[k].cibles.append(r)
			noeuds[k].sources.append(_source(PIERRES[de / 40000 % PIERRES.size()]))
	return out


# ================================================================ animals
## The spots where animals live, from the shape of the waters: gulls,
## jumping fish and jellyfish in the large ones, ducks in the small ones
func _trouver_spots(d: PackedInt32Array) -> void:
	var w: int = _monde.width
	var h: int = _monde.height
	var vu := PackedByteArray()
	vu.resize(w * h)
	for depart in range(w * h):
		if d[depart] == 0 or vu[depart] == 1:
			continue
		var cases := PackedInt32Array([depart])
		vu[depart] = 1
		var k: int = 0
		var fond: int = depart
		var blocs: Dictionary = {}   # square of the map -> its cell furthest from the land
		while k < cases.size():
			var i: int = cases[k]
			k += 1
			var x: int = i % w
			var y: int = i / w
			if d[i] > d[fond]:
				fond = i
			var b := Vector2i(x / BLOC, y / BLOC)
			if not blocs.has(b) or d[i] > d[blocs[b]]:
				blocs[b] = i
			for v: Array in [[x > 0, i - 1], [x < w - 1, i + 1], [y > 0, i - w], [y < h - 1, i + w]]:
				if v[0] and d[v[1]] > 0 and vu[v[1]] == 0:
					vu[v[1]] = 1
					cases.append(v[1])
		var grand: bool = cases.size() >= GRAND_CASES and d[fond] >= GRAND_FOND * 3.0
		for b: Vector2i in blocs:
			var i: int = blocs[b]
			if d[i] < 8:
				continue   # too narrow
			var de: int = hash(Vector2i(b.x * 97 + 5, b.y * 61 + 2)) & 0x7FFFFFFF
			var espece: String = ["mouette", "", "", "saut", "saut", "meduse", "meduse", "", "", ""][de % 10] if grand else ["canard", ""][de % 2]
			if _monde.massifs and _monde.passages().en_vallee(Vector2((i % w + 0.5) * _monde.tile_w, (i / w + 0.5) * _monde.tile_h)):
				espece = ["canard", "canard", "saut", "mouette", "saut"][de % 5]   # the lakes of the mountains teem with life
			if i == fond:   # every water has some life
				espece = "mouette" if grand else "canard"
			if espece != "":
				spots.append({"pos": Vector2((i % w + 0.5) * _monde.tile_w, (i / w + 0.5) * _monde.tile_h),
					"rayon": (d[i] / 3.0 - 1.0) * _monde.tile_w, "espece": espece, "de": de})


## Where an animal going slowly round its spot is, and where it heads
static func _ronde(s: Dictionary, t: float, rayon: Vector2, periode: float, phase: float) -> Array[Vector2]:
	var a: float = t * TAU / periode * (1.0 if int(s["de"]) % 2 == 0 else -1.0) + phase + float(int(s["de"]) % 628) / 100.0
	var sens: float = 1.0 if int(s["de"]) % 2 == 0 else -1.0
	return [Vector2(s["pos"]) + Vector2(cos(a) * rayon.x, sin(a) * rayon.y), Vector2(-sin(a) * rayon.x, cos(a) * rayon.y) * sens]


func _image(ci: CanvasItem, k: int, centre: Vector2, l: float, teinte: Color, miroir: bool = false) -> void:
	ci.draw_texture_rect_region(tex, Rect2(centre - Vector2(l, l) * 0.5, Vector2(-l if miroir else l, l)), _source(k), teinte)


## A bird or fish of the sheet, its middle at `centre`; it looks left, or right with `miroir`
func _bete(ci: CanvasItem, rang: int, colonne: int, centre: Vector2, teinte: Color, miroir: bool = false, taille := Vector2(TAILLE, TAILLE)) -> void:
	ci.draw_texture_rect_region(oiseaux, Rect2(centre - taille * 0.5, Vector2(-taille.x if miroir else taille.x, taille.y)),
		Rect2(colonne * CASE, rang * CASE, CASE, CASE), teinte)


static func _rond(ci: CanvasItem, centre: Vector2, k: float, taille: float) -> void:
	ci.draw_set_transform(centre, 0.0, Vector2(1.0, 0.45))
	ci.draw_arc(Vector2.ZERO, 1.5 + k * taille, 0.0, TAU, 20, Color(0.8, 0.93, 1.0, 0.5 * (1.0 - k)), 1.2, true)
	ci.draw_set_transform(Vector2.ZERO)


## On the water: ducks and jumping fish. nuit, neige: 0 to 1
func dessiner_animaux(ci: CanvasItem, S: GameSimulation, vue: Rect2, t: float, nuit: float, neige: float) -> void:
	var jour := Color(1.0, 1.0, 1.0, (1.0 - nuit) * (1.0 - neige))
	for s in spots:
		if not vue.grow(80.0).has_point(s["pos"]):
			continue
		match str(s["espece"]):
			"canard":
				if jour.a <= 0.01:
					continue
				# a drake, his duck, and their ducklings in a line behind her
				var r: float = clampf(float(s["rayon"]) * 0.6, 8.0, 34.0)
				var ecart: float = 14.0 / maxf(r, 12.0)   # rad: one body
				var recul: float = 0.0
				var bande: Array = []
				for k in range(2 + int(s["de"]) / 8 % 4):
					var m: Array[Vector2] = _ronde(s, t, Vector2(r, r * 0.5), 38.0, -recul * (1.0 if int(s["de"]) % 2 == 0 else -1.0))
					# their way is half as high as wide: closer bodies when it goes up or down
					recul += ecart * (1.35 if k == 0 else 1.2 if k == 1 else 0.85)
					bande.append([mini(k, 2), m[0], m[1], t + k * 0.4, int(s["de"]) + k * 5])
				bande.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y)   # the nearer over the further
				for b in bande:
					_canard(ci, b[0], b[1], b[2], b[3], b[4], jour)
			"saut":
				_saut(ci, s["pos"], int(s["de"]), t)
	for r in S.resources:
		if r.appearance == Peche.BANC and r.qty > 0.0 and vue.grow(40.0).has_point(Vector2(r.x, r.y)):
			_saut(ci, Vector2(r.x + 16.0, r.y + 14.0), r.id * 7919 + 13, t)


## One duck swimming towards `cap`; now and then a grown one puts its head
## under water
func _canard(ci: CanvasItem, qui: int, pos: Vector2, cap: Vector2, t: float, de: int, teinte: Color) -> void:
	var colonne: int = [0, 1, 2, 1][int(t * 3.0) % 4]
	var plonge: bool = qui < 2 and fposmod(t + float(de * 7 % 17), 17.0) < 1.8
	if plonge:
		colonne = 3
	elif absf(cap.y) > absf(cap.x):
		colonne = (4 if cap.y > 0.0 else 6) + int(t * 2.0) % 2
	var y: float = roundf(sin(t * 2.0) * 0.8) * 0.5
	var l: float = 3.7 if qui == 2 else 6.2
	ci.draw_set_transform(pos - Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.4))
	ci.draw_arc(Vector2.ZERO, l + (2.0 * fposmod(t, 1.0) if plonge else 0.0), 0.0, TAU, 20, Color(0.85, 0.95, 1.0, 0.45 * teinte.a), 1.2, true)
	ci.draw_set_transform(Vector2.ZERO)
	_bete(ci, RANG_CANARD + qui, colonne, pos + Vector2(0.0, y - FLOTTAISON + 1.7), teinte, cap.x > 0.0 and colonne < 4)


## A fish leaps from time to time: a ring where it leaves the water, one where it falls
func _saut(ci: CanvasItem, pos: Vector2, de: int, t: float) -> void:
	var periode: float = 13.0 + float(de % 11)
	var tour: float = floorf(t / periode + float(de % 97) / 97.0)
	var k: float = (fposmod(t + periode * float(de % 97) / 97.0, periode)) / DUREE_SAUT
	if k > 2.0:
		return
	var h: int = hash([de, int(tour)])
	var sens: float = 1.0 if h % 2 == 0 else -1.0
	pos += Vector2(float(h / 2 % 17) - 8.0, float(h / 40 % 11) - 5.0)
	var bond: float = 11.0 * sens
	if k < 1.0:
		_rond(ci, pos - Vector2(bond, 0.0), k, 8.0)
		var p: Vector2 = pos + Vector2(lerpf(-bond, bond, k), -sin(k * PI) * 13.0)
		var pente := Vector2(2.0 * absf(bond), -cos(k * PI) * PI * 13.0)
		ci.draw_set_transform(p, pente.angle() * sens, Vector2(-sens, 1.0))
		_bete(ci, RANG_POISSON, int(t * 14.0) % 3, Vector2.ZERO, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		_rond(ci, pos + Vector2(bond, 0.0), k - 1.0, 11.0)


## Over everything: the gulls, each with its shadow below. One flock in three stays for the winter.
func dessiner_mouettes(ci: CanvasItem, vue: Rect2, t: float, nuit: float, neige: float) -> void:
	for s in spots:
		if s["espece"] != "mouette" or not vue.grow(200.0).has_point(s["pos"]):
			continue
		var a: float = (1.0 - nuit) * (1.0 if int(s["de"]) / 10 % 3 == 0 else 1.0 - neige)
		if a <= 0.01:
			continue
		for k in range(1 + int(s["de"]) / 32 % 3):
			var r: float = 62.0 + k * 21.0
			var m: Array[Vector2] = _ronde(s, t, Vector2(r, r * 0.55), 15.0 + k * 2.5, k * 1.9)
			# a few beats of the wings, then it glides
			var colonne: int = int(t * 9.0 + k) % 4 if fposmod(t * 0.35 + k * 0.4, 1.0) < 0.45 else 1
			var rang: int = RANG_MOUETTE + (0 if absf(m[1].x) > absf(m[1].y) else 1 if m[1].y > 0.0 else 2)
			_bete(ci, rang, colonne, m[0], Color(0.0, 0.05, 0.12, 0.22 * a), m[1].x > 0.0, Vector2(TAILLE * 0.8, TAILLE * 0.45))
			_bete(ci, rang, colonne, m[0] - Vector2(0.0, ALTITUDE), Color(1.0, 1.0, 1.0, a), m[1].x > 0.0)


## In the additive layer: a few pale lights that breathe under the surface at night
func dessiner_meduses(couche: CanvasItem, halo: ArrayMesh, vue: Rect2, t: float, nuit: float, neige: float) -> void:
	var force: float = nuit * (1.0 - neige)
	if force <= 0.01:
		return
	for s in spots:
		if s["espece"] != "meduse" or not vue.grow(60.0).has_point(s["pos"]):
			continue
		for k in range(4):
			var h: int = hash([s["de"], k])
			var r: float = float(s["rayon"]) * 0.7
			var p: Vector2 = s["pos"] + Vector2.from_angle(float(h % 628) / 100.0 + t * 0.02) * r * (0.35 + 0.2 * k)
			var souffle: float = 0.5 + 0.5 * sin(t * 0.9 + k * 1.7)
			var l: float = 4.0 + 1.5 * souffle
			couche.draw_mesh(halo, null, Transform2D(0.0, Vector2(l, l * 0.8), 0.0, p), Color(0.35, 0.75, 1.0, force * (0.14 + 0.14 * souffle)))


# ================================================================ fishermen
## The jetty of a hut, away from those of the others
func _ponton(h: VendettaBuilding) -> Dictionary:
	var cle := Vector2i(h.x, h.y)
	if not _pontons.has(h.id) or _pontons[h.id]["cle"] != cle:
		var autres: Array = _pontons.keys().filter(func(i: int) -> bool: return i != h.id)
		var b: Barques = _monde.barques()
		_pontons[h.id] = b.rive(h, autres.map(func(i: int) -> Vector2: return Vector2(_pontons[i]["x"], _pontons[i]["y"])), b.lac_de_hutte(h))
		_pontons[h.id]["cle"] = cle
	return _pontons[h.id]


func dessiner_pontons(ci: CanvasItem, S: GameSimulation, vue: Rect2, t: float, neige: float) -> void:
	if _planches.is_empty():
		return
	var tw: float = float(_monde.tile_w)
	for h in S.houses:
		if not Peche.est_pecherie(h.building_type) or not h.built or not h.is_visible():
			continue
		if not vue.grow(Barques.PORTEE * tw + 80.0).has_point(Vector2(h.x, h.y)):
			continue
		var p: Dictionary = _ponton(h)
		var dir := Vector2(p["dir"])
		if dir == Vector2.ZERO:
			continue
		var bord: Vector2 = (Vector2(p["x"], p["y"]) + Vector2(0.5, 0.5) + dir * 0.35) * tw
		var bout: Vector2 = bord + dir * (Barques.LONGUEUR_PONTON + 0.1) * tw
		var large: float = 13.0
		var travers := Vector2(absf(dir.y), absf(dir.x)) * large * 0.5
		var r := Rect2(bord - travers, Vector2.ZERO).expand(bord + travers).expand(bout - travers).expand(bout + travers)
		# its shadow on the water, the posts, then the boards
		ci.draw_rect(Rect2(r.position + Vector2(1.5, 3.5), r.size), Color(0.02, 0.12, 0.25, 0.35))
		for k in range(Barques.LONGUEUR_PONTON + 1):
			for c in [-1.0, 1.0]:
				var q: Vector2 = bord.lerp(bout, 0.12 + 0.28 * k) + travers * c
				ci.draw_rect(Rect2(q - Vector2(1.6, 1.0), Vector2(3.2, 6.0)), Color(0.24, 0.13, 0.06))
		var planche: Texture2D = _planches[0 if dir.y != 0.0 else 1]
		var morceau: Vector2 = Vector2(r.size.x, r.size.y / Barques.LONGUEUR_PONTON) if dir.y != 0.0 else Vector2(r.size.x / Barques.LONGUEUR_PONTON, r.size.y)
		for k in range(Barques.LONGUEUR_PONTON):
			ci.draw_texture_rect(planche, Rect2(r.position + morceau * (Vector2(0.0, k) if dir.y != 0.0 else Vector2(k, 0.0)), morceau), false, Color(0.86, 0.78, 0.7))
		if neige > 0.0:
			ci.draw_rect(r.grow(-1.0), Color(0.93, 0.96, 1.0, 0.7 * neige))
		# the boat, unless its owner is out in it
		var maitre: VendettaCharacter = S.characters[h.id] if h.id >= 0 and h.id < S.characters.size() else null
		var la: float = 0.0 if maitre != null and _monde.barques().en_barque(S, maitre) else 1.0
		var vu: Array = _amarrees.get(h.id, [la, t])
		la = move_toward(vu[0], la, (t - vu[1]) / 0.6)
		_amarrees[h.id] = [la, t]
		if la > 0.0:
			var cote := Vector2(p["cote"])
			var b: Vector2 = bord + dir * (2.1 if dir.x == 0.0 else 2.9) * tw + cote * (17.0 if dir.x == 0.0 else 15.0) + Vector2(0.0, sin(t * 1.6 + h.id) * 0.7)
			_image(ci, BARQUE_BOUT if dir.x == 0.0 else BARQUE_COTE, b, TAILLE_BARQUE, Color(1.0, 1.0, 1.0, la))


## The water round a boat: it laps against the hull; when the boat goes, a wake
## opens behind it and small waves run along its sides
func dessiner_sillage(ci: CanvasItem, c: VendettaCharacter, pied: Vector2, t: float, avance: bool, force: float) -> void:
	var de_cote: bool = c.facing == 2 or c.facing == 4
	var coque := Vector2(17.0, 6.5) if de_cote else Vector2(9.5, 12.0)   # half sizes at the waterline
	var centre: Vector2 = pied + Vector2(0.0, 0.5 if de_cote else -1.0)
	t += c.id * 0.37
	for i in range(3):
		var k: float = fmod(t / (1.1 if avance else 2.4) + i / 3.0, 1.0)
		var e: Vector2 = coque + Vector2(1.0, 0.7) * (1.0 + k * (6.0 if avance else 8.0))
		ci.draw_set_transform(centre, 0.0, Vector2(1.0, e.y / e.x))
		# broken arcs that slide slowly round the hull, not a full circle
		for m in range(3):
			var a: float = m * TAU / 3.0 + i * 0.9 + sin(t * 0.5 + i) * 0.4
			ci.draw_arc(Vector2.ZERO, e.x, a, a + 1.35, 12, Color(0.8, 0.93, 1.0, 0.5 * (1.0 - k) * force), 1.3, true)
	ci.draw_set_transform(Vector2.ZERO)
	if not avance:
		return
	var cap: Vector2 = {1: Vector2.UP, 2: Vector2.RIGHT, 3: Vector2.DOWN, 4: Vector2.LEFT}.get(c.facing, Vector2.UP)
	var poupe: Vector2 = centre - cap * (coque.x if de_cote else coque.y) * 0.8
	var travers := Vector2(cap.y, cap.x).abs() * (0.55 if de_cote else 1.0)
	for i in range(5):
		var k: float = fmod(t * 1.3 + i / 5.0, 1.0)
		for sens in [-1.0, 1.0]:
			var q: Vector2 = poupe - cap * (2.0 + k * 24.0) + travers * sens * (3.0 + k * 9.0)
			ci.draw_line(q, q - cap * 5.0 + travers * sens * 2.0, Color(0.88, 0.96, 1.0, 0.6 * (1.0 - k) * force), 1.5, true)


## `devant`: only its near side, over the character
func dessiner_barque(ci: CanvasItem, sens: int, pied: Vector2, devant: bool, alpha: float) -> void:
	var de_cote: bool = sens == 2 or sens == 4
	var k: int = (BARQUE_COTE if de_cote else BARQUE_BOUT) + (1 if devant else 0)
	_image(ci, k, pied + Vector2(0.0, -5.0 if de_cote else -6.0), TAILLE_BARQUE, Color(1.0, 1.0, 1.0, alpha), sens == 4)
