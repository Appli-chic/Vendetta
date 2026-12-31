class_name ForetRendu
extends RefCounted
## The trees of the forests (Foret), drawn in strips across the map, the far ones
## first, under the buildings. A tree is not there where something is built, nor
## round a deposit: those stand in a clearing, and the wood to gather has its
## logs and its stumps. Whoever walks behind a tree is seen through it.

const IMAGE: String = "Decors/Foret"   # our own drawings: CASE each, summer then snow
const CASE := Vector2(48.0, 64.0)
const PIED := Vector2(24.0, 60.0)      # the foot in a drawing
const FINESSE: float = 3.0
const CHENES: Array[int] = [0, 1, 2]
const HETRES: Array[int] = [3, 4, 0]
const BOULEAUX: Array[int] = [5, 6, 3]
const SAPINS: Array[int] = [7, 8, 9]
const BUISSONS: Array[int] = [10, 11]
const SOUCHES: Array[int] = [12, 13]
const RONDINS: int = 14
const PAS := Vector2(27.0, 19.0)       # px between two trees
const BANDE: float = 48.0              # px: the height of a strip
const MAILLE: float = 64.0             # px: to find the trees round somebody
const FEUILLAGE := Rect2(-18.0, -54.0, 36.0, 40.0)   # what hides somebody, from the foot
const VOILE: float = 0.42              # how much of the tree is left over them
const COEUR: int = 60                  # Foret: from there no more bushes and birches
const REGARD: float = 0.5              # s between two looks at what was built
const APPEARANCE_BOIS: int = 2         # GameDB.terrain_resources
const CLAIRIERE := Vector2(26.0, 20.0) # px free round a deposit, more before it

var texture: Texture2D
var pieds: PackedVector2Array = []     # every tree, from the far ones to the near
var genres: PackedByteArray = []       # its drawing
var froids: PackedByteArray = []       # 1: under the snow all the year
var debout: PackedByteArray = []       # 0: felled
var bandes: Array[_Bande] = []
var _debuts: PackedInt32Array = []     # the first tree of each strip
var _mailles: Dictionary = {}          # Vector2i -> PackedInt32Array
var _colonnes: int = 0
var _places: Array[Rect2] = []         # what stood there at the last look
var _coupes: Array[Array] = []         # [foot, drawing, snow all the year] of the logs and stumps
var _attente: float = 0.0
static var _materiau: ShaderMaterial


class _Bande extends Node2D:
	var foret: ForetRendu
	var rang: int = 0

	func _draw() -> void:
		var ci: RID = get_canvas_item()
		for i in range(foret._debuts[rang], foret._debuts[rang + 1]):
			if foret.debout[i] == 1:
				foret._dessin(ci, foret.pieds[i], foret.genres[i], foret.froids[i] == 1)
		for c: Array in foret._coupes:
			if floori(c[0].y / BANDE) == rang:
				foret._dessin(ci, c[0], c[1], c[2])


## The snow comes over the leaves with the season; red at 0: always there
static func materiau() -> ShaderMaterial:
	if _materiau == null:
		var s := Shader.new()
		s.code = """shader_type canvas_item;
uniform float neige : hint_range(0.0, 1.0) = 0.0;
varying float froid;
void vertex() { froid = 1.0 - COLOR.r; }
void fragment() {
	vec4 ete = texture(TEXTURE, UV);
	vec4 hiver = texture(TEXTURE, UV + vec2(0.0, 0.5));
	float a = hiver.a * max(neige, froid);
	float t = a + ete.a * (1.0 - a);
	COLOR = vec4((hiver.rgb * a + ete.rgb * ete.a * (1.0 - a)) / max(t, 0.001), t);
}"""
		_materiau = ShaderMaterial.new()
		_materiau.shader = s
	return _materiau


## null: no forest in this world
static func creer(S: GameSimulation, tex: Texture2D) -> ForetRendu:
	if S == null or tex == null or not Foret.actives(S) or not Foret.existent(S.world):
		return null
	var f := ForetRendu.new()
	f.texture = tex
	f._planter(S.world)
	f._regarder(S)
	return f


func _dessin(ci: RID, pied: Vector2, genre: int, froid: bool) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(pied - PIED, CASE), texture.get_rid(),
		Rect2(Vector2(genre * CASE.x, 0.0) * FINESSE, CASE * FINESSE), Color(0.0 if froid else 1.0, 1.0, 1.0))


# ================================================================ where they grow
func _planter(W: WorldMap) -> void:
	var m: PackedByteArray = W.forets()
	var large: float = W.width * W.tile_w
	var haut: float = W.height * W.tile_h
	var essences := FastNoiseLite.new()   # firs here, oaks there
	essences.seed = W.width * 31 + W.height * 17
	essences.frequency = 0.0035
	_colonnes = ceili(large / PAS.x)
	var n_bandes: int = ceili(haut / BANDE) + 1
	var par_bande: Array[Array] = []
	for _i in range(n_bandes):
		par_bande.append([])
	for j in range(ceili(haut / PAS.y)):
		for i in range(_colonnes):
			var de: int = hash(Vector2i(i * 37 + 5, j * 53 + 11)) & 0x7FFFFFFF
			var v := Vector2((i + (0.5 if j % 2 == 1 else 0.0)) * PAS.x + de % 15 - 7, j * PAS.y + de / 15 % 11 - 5).round()
			if v.x < 0.0 or v.y < 0.0 or v.x >= large or v.y >= haut:
				continue
			var c: int = floori(v.y / W.tile_h) * W.width + floori(v.x / W.tile_w)
			var fond: int = m[c]
			var cime: int = W.sommets[c] if W.sommets.size() == m.size() else 0
			if cime > 0 and de / 200 % 100 < (12 if cime == 3 else 42):   # firs on the ranges
				par_bande[floori(v.y / BANDE)].append([v, SAPINS[de / 900000 % SAPINS.size()], cime == 2])
				continue
			if fond == 0 or de / 200 % 100 >= (55 if fond < COEUR else 74):
				continue
			var neige: bool = W.terrain_type[c] == WorldMap.T_NEIGE
			var e: float = essences.get_noise_2d(v.x, v.y) + float(de / 30000 % 100) * 0.003 - 0.15
			var tirage: int = de / 7000 % 100
			var liste: Array[int] = CHENES
			if neige or e > 0.14:
				liste = SAPINS
			elif e < -0.16:
				liste = HETRES
			if fond < COEUR and tirage < 30:
				liste = BUISSONS
			elif fond < COEUR and tirage < 50 and not neige:
				liste = BOULEAUX
			par_bande[floori(v.y / BANDE)].append([v, liste[de / 900000 % liste.size()], neige])
	for b in par_bande:
		b.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y or p[0].y == q[0].y and p[0].x < q[0].x)
		_debuts.append(pieds.size())
		for a: Array in b:
			var k := Vector2i(a[0] / MAILLE)
			var l: PackedInt32Array = _mailles.get(k, PackedInt32Array())
			l.append(pieds.size())
			_mailles[k] = l
			pieds.append(a[0])
			genres.append(a[1])
			froids.append(1 if a[2] else 0)
	_debuts.append(pieds.size())
	debout.resize(pieds.size())
	debout.fill(1)
	for i in range(n_bandes):
		var n := _Bande.new()
		n.foret = self
		n.rang = i
		n.material = materiau()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.show_behind_parent = true
		bandes.append(n)


# ================================================================ what is felled
func suivre(S: GameSimulation, delta: float) -> void:
	_attente -= delta
	if _attente <= 0.0:
		_attente = REGARD
		_regarder(S)


## The room to leave free: before a house its door, round a deposit a clearing
static func _emprises(S: GameSimulation) -> Array[Rect2]:
	var l: Array[Rect2] = []
	for b in S.castles:
		if b.is_visible() and b.width > 0:
			l.append(Rect2(b.x, b.y, b.width, b.height).grow_individual(26.0, 10.0, 26.0, 46.0))
	for b in S.houses:
		if b.is_visible():
			l.append(Rect2(b.x, b.y, b.width, b.height).grow_individual(5.0, 0.0, 5.0, 26.0))
	for d in S.decors:
		if d.width > 0:
			l.append(Rect2(d.x, d.y, d.width, d.height).grow(8.0))
	for r in S.resources:
		if r.x >= 0 and r.appearance != Peche.BANC:
			l.append(Rect2(r.x, r.y - 12.0, r.width, r.height + 12.0).grow_individual(CLAIRIERE.x, 0.0, CLAIRIERE.x, CLAIRIERE.y))
	return l


func _regarder(S: GameSimulation) -> void:
	var l: Array[Rect2] = _emprises(S)
	if l == _places:
		return
	var avant: Dictionary = {}
	for r in _places:
		avant[r] = true
	var changes: Array[Rect2] = []
	for r in l:
		if not avant.erase(r):
			changes.append(r)
	for r: Rect2 in avant:
		changes.append(r)
	_places = l
	_installer_coupes(S)
	var a_refaire: Dictionary = {}
	var vus: Dictionary = {}
	for r in changes:
		var zone: Rect2 = r.grow_individual(30.0, 8.0, 30.0, 66.0)   # the feet whose tree may reach it
		var proches: Array[Rect2] = l.filter(func(q: Rect2) -> bool: return q.intersects(zone.grow(40.0)))
		for i in _dans(zone):
			if not vus.has(i):
				vus[i] = true
			var reste: int = 1
			var arbre := Rect2(pieds[i] + Vector2(-17.0, -46.0), Vector2(34.0, 48.0))
			for q in proches:
				if q.intersects(arbre):
					reste = 0
					break
			debout[i] = reste
		for k in range(maxi(0, floori(zone.position.y / BANDE)), mini(bandes.size(), floori(zone.end.y / BANDE) + 1)):
			a_refaire[k] = true
	for k: int in a_refaire:
		bandes[k].queue_redraw()


## The logs and the stumps beside each wood to gather
func _installer_coupes(S: GameSimulation) -> void:
	_coupes.clear()
	var murs: Array[Rect2] = []
	for b in S.castles + S.houses:
		if b.is_visible():
			murs.append(Rect2(b.x, b.y, b.width, b.height).grow(4.0))
	for r in S.resources:
		if r.appearance != APPEARANCE_BOIS or r.x < 0:
			continue
		var pied := Vector2(r.x + r.width / 2, r.y + r.height)
		var de: int = hash(Vector2i(r.x, r.y)) & 0x7FFFFFFF
		var cote: float = 1.0 if de % 2 == 0 else -1.0
		for q: Array in [[Vector2(29.0 * cote, 1.0), RONDINS], [Vector2(-25.0 * cote, 3.0), SOUCHES[de / 2 % 2]], [Vector2(-9.0 * cote, 13.0), SOUCHES[de / 4 % 2]]]:
			var v: Vector2 = pied + q[0]
			if not S.world.constructible(int(v.x) - 12, int(v.y) - 10, 24, 12) or murs.any(func(m: Rect2) -> bool: return m.intersects(Rect2(v - Vector2(14.0, 18.0), Vector2(28.0, 20.0)))):
				continue
			_coupes.append([v, q[1], S.world.terrain_at_px(v.x, v.y) == WorldMap.T_NEIGE])


func _dans(zone: Rect2) -> PackedInt32Array:
	var l := PackedInt32Array()
	for y in range(floori(zone.position.y / MAILLE), floori(zone.end.y / MAILLE) + 1):
		for x in range(floori(zone.position.x / MAILLE), floori(zone.end.x / MAILLE) + 1):
			for i: int in _mailles.get(Vector2i(x, y), PackedInt32Array()):
				if zone.has_point(pieds[i]):
					l.append(i)
	return l


# ================================================================ who is behind
## The trees which stand before somebody of `persos` ({"pied", "obj", "pos"}),
## the far ones first. One for each person, the nearest: under three of them
## nobody could be seen any more
func devant(persos: Array[Dictionary]) -> PackedInt32Array:
	var vus: Dictionary = {}
	for q in persos:
		var c: VendettaCharacter = q["obj"]
		if c.is_projectile:
			continue
		var corps := Rect2(q["pos"], Vector2(c.width, c.height))
		var proche: int = -1
		var zone := Rect2(corps.position.x - 18.0, corps.end.y, corps.size.x + 36.0, 54.0)
		for y in range(floori(zone.position.y / MAILLE), floori(zone.end.y / MAILLE) + 1):
			for x in range(floori(zone.position.x / MAILLE), floori(zone.end.x / MAILLE) + 1):
				var l: Variant = _mailles.get(Vector2i(x, y))
				if l == null:
					continue
				for i: int in l:
					if debout[i] == 1 and pieds[i].y > corps.end.y and genres[i] < BUISSONS[0] and corps.intersects(Rect2(pieds[i] + FEUILLAGE.position, FEUILLAGE.size)) \
							and (proche < 0 or pieds[i].y < pieds[proche].y):
						proche = i
		if proche >= 0:
			vus[proche] = true
	var res := PackedInt32Array(vus.keys())
	res.sort()   # numbered by strip, then by foot
	return res


func voiler(ci: CanvasItem, i: int, neige: float) -> void:
	var r := Rect2(pieds[i] - PIED, CASE)
	var t: Vector2 = CASE * FINESSE
	ci.draw_texture_rect_region(texture, r, Rect2(Vector2(genres[i] * t.x, 0.0), t), Color(1.0, 1.0, 1.0, VOILE))
	var n: float = 1.0 if froids[i] == 1 else neige
	if n > 0.0:
		ci.draw_texture_rect_region(texture, r, Rect2(Vector2(genres[i] * t.x, t.y), t), Color(1.0, 1.0, 1.0, VOILE * n))
