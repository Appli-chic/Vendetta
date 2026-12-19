class_name ChateauxMZ
extends RefCounted
## Castles drawn from RPG Maker MZ's World_B (map-scale castles, ruins, a
## volcano, a floating island...), built at run time like the MZ terrain: the
## sheet stays on the owner's computer and never goes into the repository.
## Without it the classic castle images are used.
##
## A design is one image per age (Humains change with the fief's age, the
## other peoples have one). Each image is a list of layers drawn back to
## front: [x, y, w, h] of a World_B region, then optionally [x, y, w, h] where
## it goes in a 128x128 box. A region without a place is centred at the
## bottom of the box. The box sits at the bottom of the castle's footprint.
##
## Nothing is ever enlarged: World_B's pixel art only stays sharp at its own
## size or smaller (at 1.33x the 96 px castles looked pixelated), so a 96 px
## castle stands at 96 px in its 128 px footprint.

const FEUILLE: String = TerrainMZ.DOSSIER + "World_B.png"
const BOITE: float = 128.0

const DESIGNS: Dictionary = {
	"Humains": [   # one per age: walled town -> great citadel
		[[0, 576, 96, 96]],
		[[192, 192, 96, 96]],
		[[192, 576, 96, 96]],
		[[96, 192, 96, 96]],
		[[384, 96, 144, 144]],   # 144 px, shrunk into the box
	],
	"Imperiaux": [[[0, 192, 96, 96]]],          # gold castle
	"Demons": [[[528, 96, 96, 96]]],            # purple castle on a dark moat
	"MortsVivants": [[[192, 288, 96, 96]]],     # castle overgrown with moss
	"Pillards": [[[288, 288, 96, 96]]],         # fortress in rubble
	"Sorciers": [[[96, 288, 96, 96]]],          # palace with violet domes
	"Technologistes": [[[288, 192, 96, 96]]],   # grey iron castle
	"Elementaux": [[[480, 624, 96, 96]]],       # floating island
	"Dragons": [[                                # erupting volcano: lava top over the lower slopes
		[384, 480, 96, 48, 16, 32, 96, 48],
		[384, 576, 96, 48, 16, 80, 96, 48],
	]],
	"Animaux": [[                                # sheep farms, four quarters
		[192, 672, 48, 48, 16, 32, 48, 48],
		[240, 672, 48, 48, 64, 32, 48, 48],
		[288, 672, 48, 48, 16, 80, 48, 48],
		[336, 672, 48, 48, 64, 80, 48, 48],
	]],
	"BetesSauvages": [[                          # den dug into a rock mesa
		[576, 432, 96, 96, 16, 24, 96, 96],
		[48, 96, 48, 48, 40, 80, 48, 48],
	]],
	"HommesBetes": [[                            # camp of tents
		[0, 48, 48, 48, 18, 40, 48, 48],
		[0, 48, 48, 48, 62, 40, 48, 48],
		[0, 48, 48, 48, 0, 72, 48, 48],
		[0, 48, 48, 48, 40, 80, 48, 48],
		[0, 48, 48, 48, 80, 72, 48, 48],
	]],
	"Sylvestres": [[                             # grove
		[144, 48, 48, 48, 8, 38, 48, 48],
		[144, 48, 48, 48, 40, 28, 48, 48],
		[144, 48, 48, 48, 72, 38, 48, 48],
		[144, 48, 48, 48, 22, 72, 48, 48],
		[144, 48, 48, 48, 58, 76, 48, 48],
	]],
}

static var _feuille: Image
static var _feuille_essayee: bool = false
static var _cache: Dictionary = {}  # "name WxH" -> Texture2D


## The castle image for this people's image name, `w` x `h` per age (ages
## stacked downward); null without the sheet or without a design
static func texture(nom: String, w: int, h: int) -> Texture2D:
	if not DESIGNS.has(nom) or w <= 0 or h <= 0:
		return null
	var cle: String = "%s %dx%d" % [nom, w, h]
	if _cache.has(cle):
		return _cache[cle]
	var feuille: Image = _charger_feuille()
	if feuille == null:
		return null
	var ages: Array = DESIGNS[nom]
	var img := Image.create(w, h * ages.size(), false, Image.FORMAT_RGBA8)
	for a in range(ages.size()):
		_composer(img, feuille, ages[a], Rect2i(0, a * h, w, h))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[cle] = tex
	return tex


static func _charger_feuille() -> Image:
	if not _feuille_essayee:
		_feuille_essayee = true
		if ResourceLoader.exists(FEUILLE):
			var img: Image = (load(FEUILLE) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			_feuille = img
	return _feuille


## One age's layers into `zone` of `img`: the 128 box is scaled to the zone's
## width and sits at its bottom
static func _composer(img: Image, feuille: Image, couches: Array, zone: Rect2i) -> void:
	var e: float = float(zone.size.x) / BOITE
	var origine := Vector2(zone.position.x, zone.end.y - BOITE * e)
	for c in couches:
		var src := Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3]))
		var dst: Rect2
		if c.size() >= 8:
			dst = Rect2(float(c[4]), float(c[5]), float(c[6]), float(c[7]))
		else:
			var s: float = minf(1.0, minf(BOITE / src.size.x, BOITE / src.size.y))
			var t := Vector2(src.size) * s
			dst = Rect2((BOITE - t.x) * 0.5, BOITE - t.y, t.x, t.y)
		dst = Rect2(origine + dst.position * e, dst.size * e)
		var morceau: Image = feuille.get_region(src)
		var taille := Vector2i(maxi(1, roundi(dst.size.x)), maxi(1, roundi(dst.size.y)))
		if taille != morceau.get_size():
			morceau.resize(taille.x, taille.y, Image.INTERPOLATE_LANCZOS)
		var pos := Vector2i(roundi(dst.position.x), roundi(dst.position.y))
		# clip to the zone (a layer may poke out of the box)
		var r := Rect2i(pos, morceau.get_size()).intersection(zone)
		if r.has_area():
			img.blend_rect(morceau, Rect2i(r.position - pos, r.size), r.position)
