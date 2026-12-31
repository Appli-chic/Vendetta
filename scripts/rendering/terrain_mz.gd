class_name TerrainMZ
extends RefCounted
## Terrain drawn with the RPG Maker MZ outdoor autotiles (48 px) on a GPU
## TileMapLayer, scaled to the 16 px world cells.
##
## An MZ autotile block is 96x144 px = 4x6 quarters of 24 px. A cell is made
## of four quarters; each quarter depends only on its horizontal neighbour,
## its vertical neighbour and the diagonal between them, so it takes one of
## five looks: outer corner, horizontal edge, vertical edge, inner corner,
## interior (the same composition as MZ's FLOOR_AUTOTILE_TABLE).

const DOSSIER: String = "res://assets/images/Terrains/RPGMakerMZ/"
const T: int = 48          # MZ tile
const Q: int = 24          # quarter
const BORD: int = 8        # extruded border around each atlas cell: no bleeding,
                           # even at the 1/8 mipmap seen when zoomed out
const PAS: int = T + 2 * BORD
const DUREE_IMAGE: float = 0.35  # water frame, as the classic renderer

# Quarter source (in quarters, inside a block) for each look, per corner
# [outer corner, horizontal edge, vertical edge, inner corner, interior].
# Corners: 0 = top-left, 1 = top-right, 2 = bottom-left, 3 = bottom-right.
const QUARTS: Array = [
	[Vector2i(0, 2), Vector2i(2, 2), Vector2i(0, 4), Vector2i(2, 0), Vector2i(2, 4)],
	[Vector2i(3, 2), Vector2i(1, 2), Vector2i(3, 4), Vector2i(3, 0), Vector2i(1, 4)],
	[Vector2i(0, 5), Vector2i(2, 5), Vector2i(0, 3), Vector2i(2, 1), Vector2i(2, 3)],
	[Vector2i(3, 5), Vector2i(1, 5), Vector2i(3, 3), Vector2i(3, 1), Vector2i(1, 3)],
]
# Neighbour bits: 1 up, 2 down, 4 left, 8 right, 16 up-left, 32 up-right,
# 64 down-left, 128 down-right. Per corner: [vertical, horizontal, diagonal].
const BITS_COIN: Array = [[1, 4, 16], [1, 8, 32], [2, 4, 64], [2, 8, 128]]

# Vendetta terrain type -> MZ autotile block.
#   feuille: sheet, bloc: top-left of the 96x144 block,
#   images: x offsets of the animation frames (MZ water ping-pongs 0,1,2,1),
#   teinte: multiplies the non-grass pixels (a brown dirt from the sand one).
# Every tile is laid over the meadow, so the transparent overlays (bush,
# snow, wall tops) keep grass around them.
const TERRAINS: Dictionary = {
	0: {"feuille": "Outside_A2", "bloc": Vector2i(0, 0)},        # Plain: meadow
	1: {"feuille": "Outside_A2", "bloc": Vector2i(384, 0)},      # Herbs: bush
	2: {"feuille": "Outside_A2", "bloc": Vector2i(96, 0), "teinte": Color(0.78, 0.6, 0.45)},  # Ground: dirt
	3: {"feuille": "Outside_A2", "bloc": Vector2i(96, 0)},       # Desert: sand
	4: {"feuille": "Outside_A2", "bloc": Vector2i(96, 0), "teinte": Color(0.6, 0.5, 0.5)},  # Mountain: rocky foot under the peaks
	5: {"feuille": "Outside_A2", "bloc": Vector2i(192, 0)},      # Road: paved road
	6: {"feuille": "Outside_A4", "bloc": Vector2i(96, 480)},     # Wall1: hedge
	7: {"feuille": "Outside_A4", "bloc": Vector2i(0, 0)},        # Wall2: grey brick
	8: {"feuille": "Outside_A4", "bloc": Vector2i(192, 240)},    # Wall3: cobblestone
	9: {"feuille": "Outside_A4", "bloc": Vector2i(0, 240)},      # Wall4: red brick
	10: {"feuille": "Outside_A2", "bloc": Vector2i(384, 432)},   # Snow: snow mound
	11: {"feuille": "Outside_A1", "bloc": Vector2i(0, 0), "images": [0, 96, 192, 96]},  # Water
	# Not a Vendetta terrain: darker grass patches laid on the plain by noise
	PRAIRIE_SOMBRE: {"feuille": "Outside_A2", "bloc": Vector2i(672, 288), "opacite": 0.45},  # Moss
}
const PRAIRIE_SOMBRE: int = 100
const FEUILLES: Array[String] = ["Outside_A1", "Outside_A2", "Outside_A4", "World_A2", "World_B"]
const MONTAGNE: int = 4
const SPRITE_MONTAGNE := Rect2i(480, 432, 96, 96)  # World_B: one big peak
const ECHELLE_MONTAGNE: float = 0.5                # 96 px -> 3 cells wide

const SEUIL_PRAIRIE_SOMBRE: float = 0.22  # noise above it: darker grass

# Small decor from Outside_B (optional: none without the sheet), purely
# visual, and never on the grass (Herbe: its bush texture is busy enough). Per terrain: the share of its inner cells that get one, then
# [column, row, weight] of the 48 px tiles to draw from.
const FEUILLE_DECOR: String = "Outside_B"
const DECORS: Dictionary = {
	0: [0.025, [[8, 3, 5.0], [8, 4, 2.0], [9, 4, 1.0], [10, 4, 1.0], [11, 4, 1.5], [10, 15, 2.0], [11, 3, 2.0], [10, 13, 0.4], [12, 3, 0.3], [11, 5, 0.6]]],  # plain: tufts, flowers
	2: [0.025, [[11, 5, 3.0], [12, 15, 2.0], [15, 13, 2.0], [15, 14, 1.0], [12, 4, 0.3], [8, 3, 1.0]]],    # dirt: pebbles, dead leaves
	3: [0.02, [[15, 13, 3.0], [15, 14, 2.0], [11, 15, 1.0], [14, 13, 0.8], [11, 5, 1.0]]],                 # desert: dry tufts, cactus
	10: [0.025, [[9, 11, 3.0], [10, 11, 2.0], [11, 12, 2.0], [12, 11, 1.0], [12, 10, 1.0], [8, 10, 0.3]]],  # snow: frosted tufts
	11: [0.03, [[13, 15, 2.0], [14, 15, 1.0], [15, 15, 1.0]]],                                            # water: lily pads (near the shore)
}
const ECHELLE_DECOR: float = 1.0 / 3.0  # 48 px tile -> one 16 px cell
const DECALAGE_DECOR: int = 3           # px of jitter inside the cell
const GROUPES_DECOR: float = 0.08       # noise frequency: decor comes in patches
const CHUNK_DECOR: int = 32             # cells per side of a decor node (culled alone)

const NENUPHAR_MAX: float = 3.0         # cells from the land: the open sea has none
const PROFONDEUR_MAX: int = 20          # cells

static var _materiau: ShaderMaterial

var tileset: TileSet
var _tex_montagne: ImageTexture
var _tex_decor: ImageTexture
var _rect_decor: Dictionary = {}  # Vector2i(column, row) -> Rect2 in _tex_decor
var _formes: PackedInt32Array = PackedInt32Array()  # neighbour mask -> atlas column
var _lignes: Dictionary = {}                         # terrain type -> atlas row
var _nb_formes: int = 0


## null when the MZ sheets are missing (the classic terrain is drawn then)
static func creer() -> TerrainMZ:
	for f in FEUILLES:
		if not ResourceLoader.exists(DOSSIER + f + ".png"):
			return null
	var t := TerrainMZ.new()
	t._construire()
	return t


## Every corner look for a mask: the four [0..4] picks packed in one key
static func _cle(masque: int) -> int:
	var cle: int = 0
	for c in range(4):
		var b: Array = BITS_COIN[c]
		var v: bool = (masque & int(b[0])) != 0
		var h: bool = (masque & int(b[1])) != 0
		var d: bool = (masque & int(b[2])) != 0
		var look: int
		if not v and not h:
			look = 0
		elif h and not v:
			look = 1
		elif v and not h:
			look = 2
		elif not d:
			look = 3
		else:
			look = 4
		cle = cle * 5 + look
	return cle


func _construire() -> void:
	# Distinct shapes among the 256 masks (47 for a floor autotile)
	var cle_vers_col: Dictionary = {}
	var cles: Array[int] = []
	_formes.resize(256)
	for m in range(256):
		var k: int = _cle(m)
		if not cle_vers_col.has(k):
			cle_vers_col[k] = cles.size()
			cles.append(k)
		_formes[m] = int(cle_vers_col[k])
	_nb_formes = cles.size()

	var feuilles: Dictionary = {}
	for f in FEUILLES:
		var img: Image = (load(DOSSIER + f + ".png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		feuilles[f] = img

	var nb_lignes: int = 0
	for t in TERRAINS:
		_lignes[t] = nb_lignes
		nb_lignes += (TERRAINS[t] as Dictionary).get("images", [0]).size()

	var atlas := Image.create(_nb_formes * PAS, nb_lignes * PAS, false, Image.FORMAT_RGBA8)
	var prairie: Image = _composer(feuilles["Outside_A2"], Vector2i(0, 0), cles[_formes[0]], null)
	for t in TERRAINS:
		var def: Dictionary = TERRAINS[t]
		var feuille: Image = feuilles[def["feuille"]]
		var images: Array = def.get("images", [0])
		for i in range(images.size()):
			var bloc: Vector2i = def["bloc"] + Vector2i(int(images[i]), 0)
			for col in range(_nb_formes):
				var tuile: Image = prairie.duplicate()
				var dessus: Image = _composer(feuille, bloc, cles[col], def.get("teinte"))
				if def.has("opacite"):
					_attenuer(dessus, float(def["opacite"]))
				tuile.blend_rect(dessus, Rect2i(0, 0, T, T), Vector2i.ZERO)
				_poser(atlas, tuile, col, int(_lignes[t]) + i)
	atlas.generate_mipmaps()

	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(atlas)
	src.margins = Vector2i(BORD, BORD)
	src.separation = Vector2i(2 * BORD, 2 * BORD)
	src.texture_region_size = Vector2i(T, T)
	# Godot's own copy of the tiles has a border of 1 px: the ripple of the water
	# reads further, and drew light dashes along the cells. Ours has BORD px.
	src.use_texture_padding = false
	for t in TERRAINS:
		var n_images: int = (TERRAINS[t] as Dictionary).get("images", [0]).size()
		for col in range(_nb_formes):
			var co := Vector2i(col, int(_lignes[t]))
			src.create_tile(co)
			if n_images > 1:
				# Frames go downward: one column, one frame per row
				src.set_tile_animation_columns(co, 1)
				src.set_tile_animation_frames_count(co, n_images)
				for i in range(n_images):
					src.set_tile_animation_frame_duration(co, i, DUREE_IMAGE)
	tileset = TileSet.new()
	tileset.tile_size = Vector2i(T, T)
	tileset.add_source(src, 0)

	var m_img: Image = feuilles["World_B"].get_region(SPRITE_MONTAGNE)
	m_img.generate_mipmaps()
	_tex_montagne = ImageTexture.create_from_image(m_img)
	_construire_decor()


## The decor tiles copied into their own atlas, each with extruded borders
## (they sit side by side in Outside_B and would bleed when zoomed out)
func _construire_decor() -> void:
	if not ResourceLoader.exists(DOSSIER + FEUILLE_DECOR + ".png"):
		return
	var feuille: Image = (load(DOSSIER + FEUILLE_DECOR + ".png") as Texture2D).get_image()
	if feuille.is_compressed():
		feuille.decompress()
	feuille.convert(Image.FORMAT_RGBA8)
	var tuiles: Array[Vector2i] = []
	for t in DECORS:
		for d in (DECORS[t] as Array)[1]:
			var co := Vector2i(int(d[0]), int(d[1]))
			if not tuiles.has(co):
				tuiles.append(co)
	for co: Vector2i in MassifsRendu.ROCHERS + MassifsRendu.ROCHERS_NEIGE + MassifsRendu.FLEURS:
		if not tuiles.has(co):
			tuiles.append(co)
	var cols: int = 8
	var lignes: int = ceili(float(tuiles.size()) / float(cols))
	var atlas := Image.create(cols * PAS, lignes * PAS, false, Image.FORMAT_RGBA8)
	for k in range(tuiles.size()):
		var tuile: Image = feuille.get_region(Rect2i(tuiles[k] * T, Vector2i(T, T)))
		_poser(atlas, tuile, k % cols, k / cols)
		_rect_decor[tuiles[k]] = Rect2(float((k % cols) * PAS + BORD), float((k / cols) * PAS + BORD), T, T)
	atlas.generate_mipmaps()
	_tex_decor = ImageTexture.create_from_image(atlas)


## One 48 px cell from its four quarters
func _composer(feuille: Image, bloc: Vector2i, cle: int, teinte: Variant) -> Image:
	var tuile := Image.create(T, T, false, Image.FORMAT_RGBA8)
	var k: int = cle
	for c in range(3, -1, -1):
		var look: int = k % 5
		k /= 5
		var q: Vector2i = QUARTS[c][look]
		var dst := Vector2i((c % 2) * Q, (c / 2) * Q)
		tuile.blit_rect(feuille, Rect2i(bloc + q * Q, Vector2i(Q, Q)), dst)
	if teinte is Color:
		var tc: Color = teinte
		for y in range(T):
			for x in range(T):
				var p: Color = tuile.get_pixel(x, y)
				if p.a > 0.0 and not (p.g > p.r and p.g > p.b):  # keep the grass tufts
					tuile.set_pixel(x, y, Color(p.r * tc.r, p.g * tc.g, p.b * tc.b, p.a))
	return tuile


static func _attenuer(img: Image, f: float) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var p: Color = img.get_pixel(x, y)
			p.a *= f
			img.set_pixel(x, y, p)


## Copies a cell into the atlas with its edge pixels extruded by BORD
func _poser(atlas: Image, tuile: Image, col: int, ligne: int) -> void:
	var o := Vector2i(col * PAS + BORD, ligne * PAS + BORD)
	atlas.blit_rect(tuile, Rect2i(0, 0, T, T), o)
	for b in range(1, BORD + 1):
		atlas.blit_rect(tuile, Rect2i(0, 0, T, 1), o + Vector2i(0, -b))
		atlas.blit_rect(tuile, Rect2i(0, T - 1, T, 1), o + Vector2i(0, T - 1 + b))
	for b in range(1, BORD + 1):
		atlas.blit_rect(atlas, Rect2i(o.x, o.y - BORD, 1, T + 2 * BORD), Vector2i(o.x - b, o.y - BORD))
		atlas.blit_rect(atlas, Rect2i(o.x + T - 1, o.y - BORD, 1, T + 2 * BORD), Vector2i(o.x + T - 1 + b, o.y - BORD))


static func materiau() -> ShaderMaterial:
	if _materiau == null:
		_materiau = ShaderMaterial.new()
		_materiau.shader = load("res://scripts/rendering/terrain_mz.gdshader")
	return _materiau


static var _materiau_plantes: ShaderMaterial

static func materiau_plantes() -> ShaderMaterial:
	if _materiau_plantes == null:
		_materiau_plantes = ShaderMaterial.new()
		_materiau_plantes.shader = load("res://scripts/rendering/plantes_mz.gdshader")
	return _materiau_plantes


## How far each cell of water is from the land, in thirds of a cell (0: land).
## Straight steps count 3 and diagonal ones 4, in one pass down and one up:
## rounder than counting cells, and quick on the largest maps.
static func _profondeurs(world: WorldMap) -> PackedInt32Array:
	var w: int = world.width
	var h: int = world.height
	var maxi_d: int = PROFONDEUR_MAX * 3
	var d := PackedInt32Array()
	d.resize(w * h)
	for i in range(w * h):
		d[i] = maxi_d if world.terrain_type[i] == WorldMap.T_EAU else 0
	for y in range(h):
		for x in range(w):
			var i: int = y * w + x
			var v: int = d[i]
			if v == 0:
				continue
			if x > 0: v = mini(v, d[i - 1] + 3)
			if y > 0:
				v = mini(v, d[i - w] + 3)
				if x > 0: v = mini(v, d[i - w - 1] + 4)
				if x < w - 1: v = mini(v, d[i - w + 1] + 4)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i: int = y * w + x
			var v: int = d[i]
			if v == 0:
				continue
			if x < w - 1: v = mini(v, d[i + 1] + 3)
			if y < h - 1:
				v = mini(v, d[i + w] + 3)
				if x > 0: v = mini(v, d[i + w - 1] + 4)
				if x < w - 1: v = mini(v, d[i + w + 1] + 4)
			d[i] = v
	return d


static func _donner_profondeur(world: WorldMap, d: PackedInt32Array) -> void:
	var octets := PackedByteArray()
	octets.resize(d.size())
	for i in range(d.size()):
		octets[i] = mini(255, d[i] * 4)
	var img := Image.create_from_data(world.width, world.height, false, Image.FORMAT_R8, octets)
	materiau().set_shader_parameter("profondeur", ImageTexture.create_from_image(img))
	materiau().set_shader_parameter("cote", float(world.tile_w))
	materiau().set_shader_parameter("avec_profondeur", true)


func _nouvelle_couche(world: WorldMap, ts: TileSet) -> TileMapLayer:
	var couche := TileMapLayer.new()
	couche.tile_set = ts
	couche.scale = Vector2(float(world.tile_w) / T, float(world.tile_h) / T)
	couche.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	couche.material = materiau()
	return couche


## The terrain as drawn: the world's types, with the darker grass patches
## on the plain (purely visual, the simulation never sees them)
func _types_visuels(world: WorldMap) -> PackedInt32Array:
	var w: int = world.width
	var h: int = world.height
	var vis := PackedInt32Array()
	vis.resize(w * h)
	var bruit := FastNoiseLite.new()
	bruit.seed = w * 7919 + h
	bruit.frequency = 0.045
	for y in range(h):
		for x in range(w):
			var t: int = world.terrain_type[y * w + x]
			if not _lignes.has(t):
				t = 0
			if t == 0 and bruit.get_noise_2d(x, y) > SEUIL_PRAIRIE_SOMBRE:
				t = PRAIRIE_SOMBRE
			vis[y * w + x] = t
	return vis


## The terrain TileMapLayer, scaled to the world's cell size, then the
## mountain peaks drawn over it
func creer_couches(world: WorldMap) -> Array[Node2D]:
	var w: int = world.width
	var h: int = world.height
	var vis: PackedInt32Array = _types_visuels(world)
	var massifs: MassifsRendu = MassifsRendu.creer(world) if world.massifs else null
	var sols := PackedInt32Array()
	if massifs != null:
		sols = massifs.sols_autour()
		massifs.sous_les_massifs(vis, sols)
	var couche: TileMapLayer = _nouvelle_couche(world, tileset)
	for y in range(h):
		for x in range(w):
			var t: int = vis[y * w + x]
			var col: int = 0  # plain is the same everywhere
			if t != 0:
				col = _formes[_masque(vis, w, h, x, y, t)]
			couche.set_cell(Vector2i(x, y), 0, Vector2i(col, int(_lignes[t])))
		Chargement.dans(0.9, 0.98, float(y + 1) / float(h))

	var couches: Array[Node2D] = [couche]
	var profondeur: PackedInt32Array = _profondeurs(world)
	_donner_profondeur(world, profondeur)
	couches.append_array(_creer_decors(world, vis, profondeur))
	couches.append_array(VieEau.rives(world, profondeur))
	if massifs != null:
		couches.append_array(massifs.couches(self, sols))
	else:
		couches.append(_creer_montagnes(world, vis))
	return couches


## A few tufts, flowers, pebbles, frosted grass or lily pads on the inner
## cells of each terrain (never on a border, where they would sit across two
## biomes). Drawn from the cell's position only: every player of a network
## game sees the same ones. One node per chunk so the hidden ones are culled.
func _creer_decors(world: WorldMap, vis: PackedInt32Array, profondeur: PackedInt32Array) -> Array[Node2D]:
	var out: Array[Node2D] = []
	if _tex_decor == null:
		return out
	var w: int = world.width
	var h: int = world.height
	var tw: float = float(world.tile_w)
	var th: float = float(world.tile_h)
	var groupes := FastNoiseLite.new()
	groupes.seed = w * 104729 + h * 7
	groupes.frequency = GROUPES_DECOR
	var cumuls: Dictionary = {}  # terrain -> [total weight, tiles]
	for t in DECORS:
		var total: float = 0.0
		for d in (DECORS[t] as Array)[1]:
			total += float(d[2])
		cumuls[t] = total
	for cy in range(0, h, CHUNK_DECOR):
		for cx in range(0, w, CHUNK_DECOR):
			var noeud := _Decors.new()
			noeud.texture = _tex_decor
			noeud.material = materiau_plantes()
			noeud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			for y in range(cy, mini(cy + CHUNK_DECOR, h)):
				for x in range(cx, mini(cx + CHUNK_DECOR, w)):
					var t: int = vis[y * w + x]
					if t == PRAIRIE_SOMBRE:
						t = 0
					if not DECORS.has(t) or not _interieur(world.terrain_type, w, h, x, y):
						continue
					if t == WorldMap.T_EAU and profondeur[y * w + x] > NENUPHAR_MAX * 3.0:
						continue
					var de: int = hash(Vector2i(x * 31 + 7, y * 17 + 3)) & 0x7FFFFFFF
					# density follows the patch noise: 0.2x between patches, 1.8x in them
					var densite: float = float((DECORS[t] as Array)[0]) * (1.0 + groupes.get_noise_2d(x, y) * 0.8 / 0.5)
					if world.massifs and world.passages().en_vallee(Vector2((x + 0.5) * tw, (y + 0.5) * th)):
						densite = densite * 3.0 + 0.02   # flowers and lilies in the valleys
					if float(de % 10000) / 10000.0 >= densite:
						continue
					var choix: float = float(de / 10000 % 1000) / 1000.0 * float(cumuls[t])
					var tuile: Array = (DECORS[t] as Array)[1][0]
					for d in (DECORS[t] as Array)[1]:
						choix -= float(d[2])
						if choix < 0.0:
							tuile = d
							break
					var taille := Vector2(T, T) * ECHELLE_DECOR
					var jx: float = float(de / 10000000 % (2 * DECALAGE_DECOR + 1) - DECALAGE_DECOR)
					var jy: float = float(de / 300000 % (2 * DECALAGE_DECOR + 1) - DECALAGE_DECOR)
					var r := Rect2(Vector2(x * tw + jx, y * th + jy), taille)
					if de / 7 % 2 == 1:
						r = _miroir(r)
					noeud.cibles.append(r)
					noeud.sources.append(_rect_decor[Vector2i(int(tuile[0]), int(tuile[1]))])
			if not noeud.cibles.is_empty():
				out.append(noeud)
			else:
				noeud.free()
	return out


## The same place, drawn mirrored: Godot flips a rect of negative width where it
## is, its position stays the left edge
static func _miroir(r: Rect2) -> Rect2:
	return Rect2(r.position, Vector2(-r.size.x, r.size.y))


## The cell and its 8 neighbours are the same terrain (in the simulation's
## types: the darker grass patches are still plain)
static func _interieur(types: PackedInt32Array, w: int, h: int, x: int, y: int) -> bool:
	if x <= 0 or y <= 0 or x >= w - 1 or y >= h - 1:
		return false
	var t: int = types[y * w + x]
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if types[(y + dy) * w + x + dx] != t:
				return false
	return true


class _Decors extends Node2D:
	var texture: Texture2D
	var cibles: Array[Rect2] = []
	var sources: Array[Rect2] = []

	func _draw() -> void:
		for i in range(cibles.size()):
			draw_texture_rect_region(texture, cibles[i], sources[i])


## Big peaks packed over the mountains (every other cell, every row) and
## drawn from the back row to the front one so they overlap like a range
func _creer_montagnes(world: WorldMap, vis: PackedInt32Array) -> Node2D:
	var w: int = world.width
	var h: int = world.height
	var tw: float = float(world.tile_w)
	var th: float = float(world.tile_h)
	var m := _Montagnes.new()
	m.texture = _tex_montagne
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var taille := Vector2(SPRITE_MONTAGNE.size) * ECHELLE_MONTAGNE
	# Every row, every other cell (shifted one cell on odd rows): a peak is 3
	# cells wide and tall, so each one overlaps its neighbours and the row behind
	for y in range(h):
		for x in range(y % 2, w, 2):
			if vis[y * w + x] != MONTAGNE:
				continue
			var de: int = hash(Vector2i(x, y))
			var e: float = 0.85 + float(de % 31) / 100.0  # 0.85 .. 1.15
			var bas := Vector2((x + 0.5) * tw + float(de / 31 % 9 - 4), (y + 1) * th + float(de / 279 % 5 - 2))
			# Shrink the peak until it only covers mountain cells: a peak that
			# spilled over the plain would hide buildable ground
			var r := Rect2()
			for f in [e, 0.66, 0.45, 0.33]:
				var sz: Vector2 = taille * minf(e, f)
				r = Rect2(bas - Vector2(sz.x * 0.5, sz.y), sz)
				if _sur_montagne(vis, w, h, tw, th, r):
					break
			m.pics.append(r)
			m.miroirs.append(de / 1395 % 2 == 1)
	return m


## Every cell under the peak's rect (less a small margin: the sprite's
## corners are transparent) is a mountain; off the map counts as one
static func _sur_montagne(vis: PackedInt32Array, w: int, h: int, tw: float, th: float, r: Rect2) -> bool:
	var marge := Vector2(r.size.x * 0.08, r.size.y * 0.15)
	var x0: int = int(floor((r.position.x + marge.x) / tw))
	var x1: int = int(floor((r.end.x - marge.x) / tw))
	var y0: int = int(floor((r.position.y + marge.y) / th))
	var y1: int = int(floor((r.end.y - 1.0) / th))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			if vis[y * w + x] != MONTAGNE:
				return false
	return true


class _Montagnes extends Node2D:
	var texture: Texture2D
	var pics: Array[Rect2] = []  # already in back-to-front order
	var miroirs: Array[bool] = []

	func _draw() -> void:
		for i in range(pics.size()):
			var r: Rect2 = pics[i]
			if miroirs[i]:
				r = TerrainMZ._miroir(r)
			draw_texture_rect(texture, r, false)


## Which of the 8 neighbours join this cell (off the map counts as joined)
static func _masque(types: PackedInt32Array, w: int, h: int, x: int, y: int, t: int) -> int:
	var m: int = 0
	if _relie(types, w, h, x, y - 1, t): m |= 1
	if _relie(types, w, h, x, y + 1, t): m |= 2
	if _relie(types, w, h, x - 1, y, t): m |= 4
	if _relie(types, w, h, x + 1, y, t): m |= 8
	if _relie(types, w, h, x - 1, y - 1, t): m |= 16
	if _relie(types, w, h, x + 1, y - 1, t): m |= 32
	if _relie(types, w, h, x - 1, y + 1, t): m |= 64
	if _relie(types, w, h, x + 1, y + 1, t): m |= 128
	return m


static func _relie(types: PackedInt32Array, w: int, h: int, x: int, y: int, t: int) -> bool:
	if x < 0 or y < 0 or x >= w or y >= h:
		return true
	return types[y * w + x] == t
