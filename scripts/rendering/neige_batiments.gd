class_name NeigeBatiments
extends RefCounted
## Snow on the buildings (not in the VB game), as Saisons.neige covers the
## ground: a snowy copy of each image, drawn over the ordinary one with the
## snow's strength as its opacity.
## The houses built from the MZ tiles are drawn again with snowy roof tiles, so
## their chimneys and signs stay in front of the snow; every image then gets
## a cap of snow along its top edges.

const BLANC := Color(0.93, 0.96, 1.0)
const OMBRE := Color(0.70, 0.79, 0.92)
const RANGS_TOITS: Array[int] = [0, 192]   # y of the roof rows of Outside_A3, 96 px high
const COTE_BLOC: int = 96

static var _cache_poudres: Dictionary = {}  # size -> snow to cut the caps from
static var _feuilles: Dictionary = {}      # instance id of a texture -> [texture, its snowy copy]


## Outside_A3 with snow lying on its roofs: the tiles still show through, and
## the eaves stick out at the bottom
static func toits(a3: Image) -> Image:
	var img: Image = a3.duplicate()
	for rang in RANGS_TOITS:
		for y in range(rang, mini(rang + COTE_BLOC, img.get_height())):
			var dy: int = y - rang
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				if c.a <= 0.0:
					continue
				# the ragged lower edge, the same every 24 px (a quarter tile)
				var bord: float = 80.0 + 4.0 * sin(x * TAU / 24.0) + 2.5 * sin(x * TAU / 8.0 + 1.0)
				var force: float = 0.9 if dy < bord - 2.0 else (0.55 if dy < bord else 0.0)
				if force <= 0.0:
					continue
				var neige: Color = OMBRE.lerp(BLANC, clampf(0.35 + c.get_luminance() * 1.5, 0.0, 1.0))
				neige.a = 1.0
				var n: Color = c.lerp(neige if dy < bord - 2.0 else OMBRE, force)
				n.a = c.a
				img.set_pixel(x, y, n)
	return img


## A sheet with its grass, hedges and leaves under the snow (yards of the
## buildings). On the bytes: the sheets hold half a million pixels
static func verdure(source: Image) -> Image:
	var d: PackedByteArray = source.get_data()
	var i: int = 0
	var n: int = d.size()
	while i < n:
		var g: int = d[i + 1]
		if d[i + 3] != 0 and g * 100 > d[i] * 103 and g * 100 > d[i + 2] * 125:
			d[i] = int(d[i] * 0.3 + 166.0)
			d[i + 1] = int(g * 0.3 + 171.0)
			d[i + 2] = int(d[i + 2] * 0.3 + 178.0)
		i += 4
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, d)


## [whole, with columns missing], of exactly this size (Image's masks want it)
static func _poudres(taille: Vector2i) -> Array:
	if _cache_poudres.has(taille):
		return _cache_poudres[taille]
	var pleine := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	pleine.fill(BLANC)
	var trouee := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	for x in range(taille.x):
		if sin(x * 0.55) + sin(x * 0.23 + 1.0) > 0.1:
			trouee.fill_rect(Rect2i(x, 0, 1, taille.y), OMBRE.lerp(BLANC, 0.55))
	_cache_poudres[taille] = [pleine, trouee]
	return _cache_poudres[taille]


## `img` where it is opaque, for Image's masks (they take any alpha above 0, and
## the soft shadows on the ground would get their own snow)
static func _plein(img: Image) -> Image:
	var bits := BitMap.new()
	bits.create_from_image_alpha(img, 0.7)
	# one byte per pixel, doubled into grey + alpha: no loop over the pixels
	var gris: Image = bits.convert_to_image()
	gris.resize(img.get_width() * 2, img.get_height(), Image.INTERPOLATE_NEAREST)
	var masque := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_LA8, gris.get_data())
	masque.convert(Image.FORMAT_RGBA8)
	return masque


## A cap of snow, `epaisseur` pixels, wherever `img` has nothing above it
static func coiffer(img: Image, epaisseur: int) -> void:
	var taille: Vector2i = img.get_size()
	var poudres: Array = _poudres(taille)
	var tout := Rect2i(Vector2i.ZERO, taille)
	var vide := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	var plein: Image = _plein(img)
	var bonnet: Image
	for passe in [[poudres[1], epaisseur + maxi(1, epaisseur / 2)], [poudres[0], epaisseur]]:
		var couche := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
		couche.blit_rect_mask(passe[0], plein, tout, Vector2i.ZERO)       # all of the building...
		couche.blit_rect_mask(vide, plein, tout, Vector2i(0, int(passe[1])))   # ... less what lies deeper
		if bonnet == null:
			bonnet = couche
		else:
			bonnet.blend_rect(couche, tout, Vector2i.ZERO)
	img.blend_rect(bonnet, tout, Vector2i.ZERO)


## The snowy copy of a sheet of w x h images (castles, lairs, classic houses),
## snowed on down to the part `bas` of their height (a house seen from the
## front: its roof only)
static func feuille(tex: Texture2D, w: int, h: int, bas: float = 1.0, epaisseur: int = 2) -> Texture2D:
	if tex == null or w <= 0 or h <= 0:
		return null
	var cle: int = tex.get_instance_id()
	if _feuilles.has(cle):
		return _feuilles[cle][1]
	var img: Image = tex.get_image()
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	for y in range(0, img.get_height(), h):
		for x in range(0, img.get_width(), w):
			var zone := Rect2i(x, y, mini(w, img.get_width() - x), mini(h, img.get_height() - y))
			var une: Image = img.get_region(zone)
			_couvrir(une, bas)
			coiffer(une, epaisseur)
			img.blit_rect(une, Rect2i(Vector2i.ZERO, zone.size), zone.position)
	img.generate_mipmaps()
	var neige := ImageTexture.create_from_image(img)
	_feuilles[cle] = [tex, neige]
	return neige


## Snow inside a drawing seen from above: on what its light makes stand out (the
## top of a wall is lighter than what is behind it), on grass and leaves, and a
## white veil
static func _couvrir(img: Image, bas: float) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var avant: Image = img.duplicate()
	for x in range(w):
		var reste: int = 0
		var fin: int = h if bas >= 1.0 else roundi(h * bas + 1.5 * sin(x * 0.9))
		for y in range(1, fin):
			var c: Color = avant.get_pixel(x, y)
			if c.a < 0.5:
				reste = 0
				continue
			if c.get_luminance() - avant.get_pixel(x, y - 1).get_luminance() > 0.16:
				reste = 3
			var force: float = 0.8 if reste > 1 else (0.5 if reste == 1 else 0.18)
			if c.g > c.r * 1.03 and c.g > c.b * 1.25:
				force = maxf(force, 0.62)
			var n: Color = c.lerp(BLANC, force)
			n.a = c.a
			img.set_pixel(x, y, n)
			reste = maxi(0, reste - 1)
