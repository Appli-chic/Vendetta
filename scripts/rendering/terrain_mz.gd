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
const BORD: int = 2        # extruded border around each atlas cell (no bleeding)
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
const FEUILLES: Array[String] = ["Outside_A1", "Outside_A2", "Outside_A4", "World_A2", "Outside_B", "World_B"]
const MONTAGNE: int = 4
const SPRITE_MONTAGNE := Rect2i(480, 432, 96, 96)  # World_B: one big peak
const ECHELLE_MONTAGNE: float = 0.5                # 96 px -> 3 cells wide

# Outside_B cells (in 48 px tiles) scattered on the plain
const FLEURS: Array[Vector2i] = [Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 4), Vector2i(11, 4), Vector2i(10, 15)]
const TOUFFES: Array[Vector2i] = [Vector2i(8, 3), Vector2i(9, 3), Vector2i(10, 3), Vector2i(11, 3), Vector2i(0, 7)]
const SEUIL_PRAIRIE_SOMBRE: float = 0.22  # noise above it: darker grass
const SEUIL_FLEURS: float = 0.3           # noise above it: a flower meadow
const TAUX_FLEURS: int = 160              # per mille, inside a flower meadow
const TAUX_TOUFFES: int = 35              # per mille, anywhere on the plain

static var _materiau: ShaderMaterial

var tileset: TileSet
var tileset_decor: TileSet
var _tex_montagne: ImageTexture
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

	var b_img: Image = feuilles["Outside_B"].duplicate()
	b_img.generate_mipmaps()
	var src_b := TileSetAtlasSource.new()
	src_b.texture = ImageTexture.create_from_image(b_img)
	src_b.texture_region_size = Vector2i(T, T)
	for co in FLEURS + TOUFFES:
		src_b.create_tile(co)
	var m_img: Image = feuilles["World_B"].get_region(SPRITE_MONTAGNE)
	m_img.generate_mipmaps()
	_tex_montagne = ImageTexture.create_from_image(m_img)
	tileset_decor = TileSet.new()
	tileset_decor.tile_size = Vector2i(T, T)
	tileset_decor.add_source(src_b, 0)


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


## Two TileMapLayers, scaled to the world's cell size: the terrain, then the
## flowers and grass tufts scattered on the plain
func creer_couches(world: WorldMap) -> Array[Node2D]:
	var w: int = world.width
	var h: int = world.height
	var vis: PackedInt32Array = _types_visuels(world)
	var couche: TileMapLayer = _nouvelle_couche(world, tileset)
	for y in range(h):
		for x in range(w):
			var t: int = vis[y * w + x]
			var col: int = 0  # plain is the same everywhere
			if t != 0:
				col = _formes[_masque(vis, w, h, x, y, t)]
			couche.set_cell(Vector2i(x, y), 0, Vector2i(col, int(_lignes[t])))

	var decor: TileMapLayer = _nouvelle_couche(world, tileset_decor)
	var bruit := FastNoiseLite.new()
	bruit.seed = w * 104729 + h * 7
	bruit.frequency = 0.06
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if not _herbe(vis[y * w + x]) or not _herbe(vis[y * w + x - 1]) or not _herbe(vis[y * w + x + 1]) \
					or not _herbe(vis[(y - 1) * w + x]) or not _herbe(vis[(y + 1) * w + x]):
				continue
			var de: int = hash(Vector2i(x, y)) % 1000
			if bruit.get_noise_2d(x, y) > SEUIL_FLEURS and de < TAUX_FLEURS:
				decor.set_cell(Vector2i(x, y), 0, FLEURS[de % FLEURS.size()])
			elif de < TAUX_TOUFFES:
				decor.set_cell(Vector2i(x, y), 0, TOUFFES[de % TOUFFES.size()])
	return [couche, decor, _creer_montagnes(world, vis)]


## Big peaks scattered over the mountains, staggered every 2 cells and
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
	for y in range(0, h, 2):
		for x in range((y / 2) % 2, w, 2):
			if vis[y * w + x] != MONTAGNE:
				continue
			if x > 0 and vis[y * w + x - 1] != MONTAGNE or x < w - 1 and vis[y * w + x + 1] != MONTAGNE:
				continue
			var de: int = hash(Vector2i(x, y))
			var e: float = 0.85 + float(de % 31) / 100.0  # 0.85 .. 1.15
			var sz: Vector2 = taille * e
			var bas := Vector2((x + 0.5) * tw + float(de / 31 % 9 - 4), (y + 1) * th + float(de / 279 % 5 - 2))
			m.pics.append(Rect2(bas - Vector2(sz.x * 0.5, sz.y), sz))
			m.miroirs.append(de / 1395 % 2 == 1)
	return m


class _Montagnes extends Node2D:
	var texture: Texture2D
	var pics: Array[Rect2] = []  # already in back-to-front order
	var miroirs: Array[bool] = []

	func _draw() -> void:
		for i in range(pics.size()):
			var r: Rect2 = pics[i]
			if miroirs[i]:
				r = Rect2(r.position + Vector2(r.size.x, 0.0), Vector2(-r.size.x, r.size.y))
			draw_texture_rect(texture, r, false)


static func _herbe(t: int) -> bool:
	return t == 0 or t == PRAIRIE_SOMBRE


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
