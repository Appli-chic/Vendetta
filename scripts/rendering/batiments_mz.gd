class_name BatimentsMZ
extends RefCounted
## Player buildings redrawn with the RPG Maker MZ tiles, built at run time
## like the MZ terrain and castles (the sheets stay on the owner's computer;
## without them the classic images are used).
##
## Each stage is drawn on a canvas of 48 px MZ tiles at their own size and
## kept at that resolution: the texture only reports the building's
## footprint (192 px of canvas in 64 world px for a 4x4 canvas), so zoomed
## in on a large screen it stays sharp instead of a blown-up 64 px image.
## The rows follow the classic sheet: one per construction stage (VB picks
## it from the building's health), the finished building last; the row
## before it doubles as "finished, nothing in stock".

const DOSSIER: String = TerrainMZ.DOSSIER
const T: int = 48
const Q: int = 24
const FEUILLES: Array[String] = ["Outside_A2", "Outside_A3", "Outside_B"]

# A3 blocks (96x96: a 2x2-tile piece cut in 24 px quarters, edges outside)
const TOIT_BARDEAUX := Vector2i(384, 0)     # wooden shingles
const TOIT_TUILES := Vector2i(192, 0)       # red clay tiles
const MUR_PLANCHES := Vector2i(384, 96)     # planks between posts
const MUR_CREPI := Vector2i(96, 96)         # beige plaster
# A2 floor block
const SOL_TERRE := Vector2i(96, 0)           # tinted to dirt as on the map
const CLOTURE := Vector2i(576, 0)            # wooden fence
const TEINTE_TERRE := Color(0.78, 0.6, 0.45)
# Outside_B tiles (x, y, w, h)
const PORTE := Rect2i(288, 576, 48, 96)
const FENETRE := Rect2i(0, 576, 48, 48)
const ECHELLE := Rect2i(96, 96, 48, 96)
const ARBRE := Rect2i(624, 144, 48, 96)
const SOUCHE := Rect2i(576, 144, 48, 48)
const RONDIN := Rect2i(576, 192, 48, 48)
const BUCHES := Rect2i(480, 240, 48, 48)
const SEMIS := Rect2i(528, 240, 48, 48)
const BLE := Rect2i(576, 240, 48, 48)

## Buildings with an MZ design: image name -> drawing function (stage, stages)
const DESSINS: Dictionary = {
	"Scierie": "_scierie",
	"Ferme de ble": "_ferme_ble",
}

static var _feuilles: Dictionary = {}
static var _essaye: bool = false
static var _cache: Dictionary = {}
const PAS_NIVEAU: float = 1.414213562   # between two prepared sizes
const NIVEAUX_MAX: int = 8


## The texture of a building's stage (the classic sheet's row `e`), sharp
## at `densite` screen pixels per world pixel, or null without a design or
## without the MZ sheets. It measures the footprint (w x h) whatever its
## resolution, and is a texture of its own (sharing a sheet, smooth
## filtering bled a line of the row above into each stage).
##
## Mipmaps blurred it: shown a bit smaller than its resolution (the default
## zoom on a 1440p screen shows 192 px of sawmill in ~128 screen px), the
## GPU blends in the half-size copy. Instead each stage exists at sizes
## 1.41x apart (a wheel notch), each shrunk with Lanczos, and the one just
## above the screen size is drawn with plain linear filtering.
static func etape(nom: String, w: int, h: int, lignes: int, e: int, densite: float) -> Texture2D:
	if not DESSINS.has(nom) or w <= 0 or h <= 0 or lignes <= 0:
		return null
	var cle: String = "%s %dx%d %d" % [nom, w, h, lignes]
	if not _cache.has(cle):
		if not _charger():
			return null
		var images: Array = []
		for i in range(lignes):
			var img: Image = _dessiner(str(DESSINS[nom]), i, lignes)
			var ph: int = roundi(float(img.get_width()) * float(h) / float(w))
			if img.get_height() != ph:
				img.resize(img.get_width(), ph, Image.INTERPOLATE_LANCZOS)
			images.append(img)
		_cache[cle] = {"images": images, "textures": {}}
	var entree: Dictionary = _cache[cle]
	e = clampi(e, 0, entree.images.size() - 1)
	var base: Image = entree.images[e]
	# the smallest size still at least `densite` pixels per world pixel
	var niveau: int = 0
	var base_densite: float = float(base.get_width()) / float(w)
	while niveau < NIVEAUX_MAX and base_densite * pow(PAS_NIVEAU, -float(niveau + 1)) >= maxf(densite, 0.5):
		niveau += 1
	var cle_tex: Vector2i = Vector2i(e, niveau)
	if entree.textures.has(cle_tex):
		return entree.textures[cle_tex]
	var img: Image = base
	if niveau > 0:
		img = base.duplicate()
		var f: float = pow(PAS_NIVEAU, -float(niveau))
		img.resize(maxi(1, roundi(base.get_width() * f)), maxi(1, roundi(base.get_height() * f)), Image.INTERPOLATE_LANCZOS)
	var img_tex := ImageTexture.create_from_image(img)
	img_tex.set_size_override(Vector2i(w, h))
	var tex := CanvasTexture.new()
	tex.diffuse_texture = img_tex
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	entree.textures[cle_tex] = tex
	return tex


static func _dessiner(fonction: String, e: int, n: int) -> Image:
	match fonction:
		"_ferme_ble":
			return _ferme_ble(e, n)
		_:
			return _scierie(e, n)


static func _charger() -> bool:
	if not _essaye:
		_essaye = true
		for f in FEUILLES:
			if not ResourceLoader.exists(DOSSIER + f + ".png"):
				_feuilles.clear()
				return false
			var img: Image = (load(DOSSIER + f + ".png") as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			_feuilles[f] = img
	return not _feuilles.is_empty()


## Sawmill, 4x4 tiles: the house on the right three columns (roof over a
## plank wall), the yard on the left with the tree to fell, then its stump
## and the cut wood. `e`: 0 cleared plot .. n-1 finished with wood.
static func _scierie(e: int, n: int) -> Image:
	var c := Image.create(4 * T, 4 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2   # finished, nothing in stock
	# ground: the whole site while it is built, the yard and the door's path after
	if e < fini:
		_sol(c, Rect2i(0, 1, 4, 3))
	else:
		_sol(c, Rect2i(0, 2, 2, 2))
	# walls rise, then the roof
	if e == 1:
		_bloc_a3(c, MUR_PLANCHES, Rect2i(1, 3, 3, 1))
	elif e >= 2:
		_bloc_a3(c, MUR_PLANCHES, Rect2i(1, 2, 3, 2))
	if e >= 3:
		_bloc_a3(c, TOIT_BARDEAUX, Rect2i(1, 0, 3, 2))
	if e >= fini:
		_tuile(c, PORTE, Vector2i(T + 6, 2 * T))
		_tuile(c, FENETRE, Vector2i(3 * T - 6, 2 * T + 18))
	if e == 1 or e == 2:
		_tuile(c, ECHELLE, Vector2i(3 * T - 8, 2 * T - (24 if e == 2 else -24)))
	# the yard: the tree, felled once the sawmill runs; the wood when in stock
	if e < fini:
		_tuile(c, ARBRE, Vector2i(0, T))
	else:
		_tuile(c, SOUCHE, Vector2i(0, 2 * T - 4))
	if e > fini:
		_tuile(c, RONDIN, Vector2i(-4, 2 * T + 30))
		_tuile(c, BUCHES, Vector2i(2, 3 * T))
	return c


## Wheat farm, 5x5 tiles: a plastered house with a red tiled roof on the
## right two columns, the field on the left, fenced all round once finished
## (the fence runs through the middle of its ring of tiles), sown, then
## golden with wheat when in stock.
static func _ferme_ble(e: int, n: int) -> Image:
	var c := Image.create(5 * T, 5 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	if e < fini:
		_sol(c, Rect2i(0, 1, 5, 4))
	else:
		_sol(c, Rect2i(0, 1, 3, 4))
	if e == 1:
		_bloc_a3(c, MUR_CREPI, Rect2i(3, 4, 2, 1))
	elif e >= 2:
		_bloc_a3(c, MUR_CREPI, Rect2i(3, 3, 2, 2))
	if e >= 3:
		_bloc_a3(c, TOIT_TUILES, Rect2i(3, 1, 2, 2))
	if e >= fini:
		_tuile(c, PORTE, Vector2i(3 * T + 2, 3 * T))
		_tuile(c, FENETRE, Vector2i(4 * T - 2, 3 * T + 18))
		for y in range(3):
			for x in range(2):
				_tuile(c, BLE if e > fini else SEMIS, Vector2i(Q + x * T, T + Q + y * T))
		var cloture: Dictionary = {}
		for y in range(1, 5):
			for x in range(3):
				if x == 0 or x == 2 or y == 1 or y == 4:
					cloture[Vector2i(x, y)] = true
		_autotuile(c, CLOTURE, cloture, false)
	if e == 1 or e == 2:
		_tuile(c, ECHELLE, Vector2i(4 * T - 4, 3 * T - (24 if e == 2 else -24)))
	return c


static func _tuile(c: Image, src: Rect2i, pos: Vector2i) -> void:
	c.blend_rect(_feuilles["Outside_B"], src, pos)


## An A3 roof or wall over a rectangle of tiles: each 24 px quarter comes from
## the block's edge column/row on the rectangle's edges, its middle elsewhere
static func _bloc_a3(c: Image, bloc: Vector2i, r: Rect2i) -> void:
	var nx: int = r.size.x * 2
	var ny: int = r.size.y * 2
	for qy in range(ny):
		for qx in range(nx):
			var sx: int = 0 if qx == 0 else (3 if qx == nx - 1 else 1 + qx % 2)
			var sy: int = 0 if qy == 0 else (3 if qy == ny - 1 else 1 + qy % 2)
			c.blend_rect(_feuilles["Outside_A3"], Rect2i(bloc + Vector2i(sx, sy) * Q, Vector2i(Q, Q)),
				r.position * T + Vector2i(qx, qy) * Q)


## Bare earth over a rectangle of tiles, with the floor autotile's ragged edges
static func _sol(c: Image, r: Rect2i) -> void:
	var cellules: Dictionary = {}
	for ty in range(r.position.y, r.end.y):
		for tx in range(r.position.x, r.end.x):
			cellules[Vector2i(tx, ty)] = true
	_autotuile(c, SOL_TERRE, cellules, true)


## An A2 autotile over a set of tiles, each joined to its neighbours in the
## set. `terre`: tint it to the map's dirt and drop its own grass rim;
## otherwise it is a fence, joined only to its straight neighbours.
static func _autotuile(c: Image, bloc: Vector2i, cellules: Dictionary, terre: bool) -> void:
	var a2: Image = _feuilles["Outside_A2"]
	const VOISINS: Array = [[Vector2i(0, -1), 1], [Vector2i(0, 1), 2], [Vector2i(-1, 0), 4], [Vector2i(1, 0), 8],
		[Vector2i(-1, -1), 16], [Vector2i(1, -1), 32], [Vector2i(-1, 1), 64], [Vector2i(1, 1), 128]]
	for cel in cellules:
		var m: int = 0
		for v in VOISINS:
			if cellules.has(cel + v[0]) and (terre or int(v[1]) < 16):
				m |= int(v[1])
		var k: int = TerrainMZ._cle(m)
		for coin in range(3, -1, -1):
			var look: int = k % 5
			k /= 5
			var q: Vector2i = TerrainMZ.QUARTS[coin][look]
			var morceau: Image = a2.get_region(Rect2i(bloc + q * Q, Vector2i(Q, Q)))
			if terre:
				for y in range(Q):
					for x in range(Q):
						var p: Color = morceau.get_pixel(x, y)
						if p.a <= 0.0:
							continue
						if p.g > p.r and p.g > p.b:
							morceau.set_pixel(x, y, Color(0, 0, 0, 0))  # its own grass rim: the map's grass shows instead
						else:
							morceau.set_pixel(x, y, Color(p.r * TEINTE_TERRE.r, p.g * TEINTE_TERRE.g, p.b * TEINTE_TERRE.b, p.a))
			c.blend_rect(morceau, Rect2i(0, 0, Q, Q), cel * T + Vector2i((coin % 2) * Q, (coin / 2) * Q))
