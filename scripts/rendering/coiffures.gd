class_name Coiffures
extends RefCounted
## The colour of the hair, chosen apart from the cut: "cut.png|colour" in
## appearance_files, "cut.png" alone keeps the colours it was drawn with.
## A sheet of hair has three tones and an outline; what is not hair (ribbons,
## the gold of a beard) is marked by an alpha of 254. The beard follows the hair

const SEPARATEUR: String = "|"
const CONTOUR := Color8(8, 8, 10)
const TEINTES: Dictionary = {   # dark, body, light
	"noir": ["171419", "26232b", "3a3742"],
	"brun": ["251c13", "402d21", "5e3f33"],
	"châtain": ["3d2f1d", "694a32", "95644b"],
	"auburn": ["442817", "753b28", "a54e3d"],
	"roux": ["5e3a1e", "a25734", "ca7c65"],
	"miel": ["534a25", "907641", "ba9a6d"],
	"blond": ["7b6c25", "c8a44d", "e0c9a2"],
	"platine": ["a3983c", "ddd0a4", "f6f2e8"],
	"gris": ["4a494c", "7f7f84", "b4b4b6"],
	"blanc": ["6d6a82", "c6c6d1", "eeeef1"],
	"rouge": ["52231d", "8e3232", "be535d"],
	"rose": ["793645", "bf708b", "e3c3d1"],
	"violet": ["442b4d", "6e4b86", "9477b0"],
	"bleu": ["242c4f", "3e5689", "6586b6"],
	"turquoise": ["24484d", "3e8483", "62b2a9"],
	"vert": ["2a462e", "497949", "74a56f"],
}

static var _teintes: Dictionary = {}   # [sheet, colour, model] -> the sheet in that colour
static var _tons: Dictionary = {}      # sheet -> its own three


static func coupe(fichier: String) -> String:
	return fichier.get_slice(SEPARATEUR, 0)


## "": its own
static func teinte(fichier: String) -> String:
	return fichier.get_slice(SEPARATEUR, 1) if fichier.contains(SEPARATEUR) else ""


static func avec(fichier: String, couleur: String) -> String:
	return coupe(fichier) + (SEPARATEUR + couleur if couleur != "" and fichier != "" else "")


## "" then every colour
static func choix() -> Array:
	return [""] + TEINTES.keys()


## The three tones of a sheet of hair
static func tons(tex: Texture2D) -> Array:
	if not _tons.has(tex):
		_tons[tex] = _lire_tons(Epiques.image_nette(tex, AppearanceComposer.FINESSE))
	return _tons[tex]


static func _lire_tons(img: Image) -> Array:
	var vus: Dictionary = {}
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a8 == 255 and c != CONTOUR:
				vus[c] = true
	var l: Array = vus.keys()
	l.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return l


## The sheet in that colour; without one, in the colour of `modele` (a beard and
## its hair) or as it is
static func teindre(tex: Texture2D, couleur: String, modele: Texture2D = null) -> Texture2D:
	if tex == null or not TEINTES.has(couleur) and modele == null:
		return tex
	var cle: Array = [tex, couleur, modele]
	if not _teintes.has(cle):
		_teintes[cle] = _peindre(tex, TEINTES[couleur].map(func(h: String) -> Color: return Color(h)) if TEINTES.has(couleur) else tons(modele))
	return _teintes[cle]


static func _peindre(tex: Texture2D, vers: Array) -> Texture2D:
	var de: Array = tons(tex)
	if de.size() != 3 or vers.size() != 3:
		return tex
	var img: Image = Epiques.image_nette(tex, AppearanceComposer.FINESSE)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			var k: int = de.find(c) if c.a8 == 255 else -1
			if k >= 0:
				img.set_pixel(x, y, vers[k])
	img.resize(img.get_width() * AppearanceComposer.FINESSE, img.get_height() * AppearanceComposer.FINESSE, Image.INTERPOLATE_NEAREST)
	return AppearanceComposer.lisser(ImageTexture.create_from_image(img))
