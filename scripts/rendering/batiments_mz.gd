class_name BatimentsMZ
extends RefCounted
## Player buildings redrawn with the RPG Maker MZ tiles, built at run time
## like the MZ terrain and castles (the sheets stay on the owner's computer;
## without them the classic images are used).
##
## Each stage is drawn on a canvas of 48 px MZ tiles at their own size, then
## shrunk to the building's footprint (192 -> 64 px for a 4x4 canvas): the
## same density as the terrain, and shrinking keeps the pixel art sharp.
## The rows follow the classic sheet: one per construction stage (VB picks
## it from the building's health), the finished building last; the row
## before it doubles as "finished, nothing in stock".

const DOSSIER: String = TerrainMZ.DOSSIER
const T: int = 48
const Q: int = 24
const FEUILLES: Array[String] = ["Outside_A2", "Outside_A3", "Outside_B"]

# A3 blocks (96x96: a 2x2-tile piece cut in 24 px quarters, edges outside)
const TOIT_BARDEAUX := Vector2i(384, 0)     # wooden shingles
const MUR_PLANCHES := Vector2i(384, 96)     # planks between posts
# A2 floor block
const SOL_TERRE := Vector2i(96, 0)           # tinted to dirt as on the map
const TEINTE_TERRE := Color(0.78, 0.6, 0.45)
# Outside_B tiles (x, y, w, h)
const PORTE := Rect2i(288, 576, 48, 96)
const FENETRE := Rect2i(0, 576, 48, 48)
const ECHELLE := Rect2i(96, 96, 48, 96)
const ARBRE := Rect2i(624, 144, 48, 96)
const SOUCHE := Rect2i(576, 144, 48, 48)
const RONDIN := Rect2i(576, 192, 48, 48)
const BUCHES := Rect2i(480, 240, 48, 48)

static var _feuilles: Dictionary = {}
static var _essaye: bool = false
static var _cache: Dictionary = {}


## The building's sheet (rows of `w` x `h`), or null without a design or
## without the MZ sheets
static func texture(nom: String, w: int, h: int, lignes: int) -> Texture2D:
	if nom != "Scierie" or w <= 0 or h <= 0 or lignes <= 0:
		return null
	var cle: String = "%s %dx%d %d" % [nom, w, h, lignes]
	if _cache.has(cle):
		return _cache[cle]
	if not _charger():
		return null
	var feuille := Image.create(w, h * lignes, false, Image.FORMAT_RGBA8)
	for e in range(lignes):
		var etape: Image = _scierie(e, lignes)
		etape.resize(w, h, Image.INTERPOLATE_LANCZOS)
		feuille.blit_rect(etape, Rect2i(0, 0, w, h), Vector2i(0, e * h))
	feuille.generate_mipmaps()
	var tex := ImageTexture.create_from_image(feuille)
	_cache[cle] = tex
	return tex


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
	var a2: Image = _feuilles["Outside_A2"]
	for ty in range(r.position.y, r.end.y):
		for tx in range(r.position.x, r.end.x):
			var m: int = 0
			if ty > r.position.y: m |= 1
			if ty < r.end.y - 1: m |= 2
			if tx > r.position.x: m |= 4
			if tx < r.end.x - 1: m |= 8
			if (m & 5) == 5: m |= 16
			if (m & 9) == 9: m |= 32
			if (m & 6) == 6: m |= 64
			if (m & 10) == 10: m |= 128
			var k: int = TerrainMZ._cle(m)
			for coin in range(3, -1, -1):
				var look: int = k % 5
				k /= 5
				var q: Vector2i = TerrainMZ.QUARTS[coin][look]
				var morceau: Image = a2.get_region(Rect2i(SOL_TERRE + q * Q, Vector2i(Q, Q)))
				for y in range(Q):
					for x in range(Q):
						var p: Color = morceau.get_pixel(x, y)
						if p.a <= 0.0:
							continue
						if p.g > p.r and p.g > p.b:
							morceau.set_pixel(x, y, Color(0, 0, 0, 0))  # its own grass rim: the map's grass shows instead
						else:
							morceau.set_pixel(x, y, Color(p.r * TEINTE_TERRE.r, p.g * TEINTE_TERRE.g, p.b * TEINTE_TERRE.b, p.a))
				c.blend_rect(morceau, Rect2i(0, 0, Q, Q), Vector2i(tx, ty) * T + Vector2i((coin % 2) * Q, (coin / 2) * Q))
