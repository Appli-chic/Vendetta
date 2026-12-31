class_name Coiffures
extends RefCounted
## The colour of the hair, chosen apart from the cut: "cut.png|colour" in
## appearance_files. One sheet per cut, all drawn in the colour DEFAUT: three tones
## and an outline; what is not hair (ribbons, the gold of a beard) is marked by an
## alpha of 254. The beard follows the hair

const SEPARATEUR: String = "|"
const DEFAUT: String = "châtain"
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

## What the people of the game have: a player may choose any
const NATURELLES: Array[String] = ["noir", "brun", "châtain", "auburn", "roux", "miel", "blond", "platine", "gris", "blanc"]
const PAR_COUPE: int = 3   # colours of a same cut among them: each is a sheet in memory

static var _teintes: Dictionary = {}   # [sheet, colour] -> the sheet in that colour
static var _pixels: Dictionary = {}    # sheet -> [its small image, the pixels of each tone]


static func coupe(fichier: String) -> String:
	return fichier.get_slice(SEPARATEUR, 0)


static func teinte(fichier: String) -> String:
	var t: String = fichier.get_slice(SEPARATEUR, 1) if fichier.contains(SEPARATEUR) else ""
	return t if TEINTES.has(t) else DEFAUT


static func avec(fichier: String, couleur: String) -> String:
	return coupe(fichier) + SEPARATEUR + couleur if fichier != "" else ""


## A cut and its colour for someone of the game, from one number drawn
static func au_hasard(fichiers: Array[String], tirage: int) -> String:
	var i: int = tirage % fichiers.size()
	return avec(fichiers[i], NATURELLES[(i * PAR_COUPE + floori(float(tirage) / fichiers.size()) % PAR_COUPE) % NATURELLES.size()])


## The file of a hero or a world saved when the same cuts came back in several
## colours: the cut that is left, in the nearest colour
static func moderne(fichier: String) -> String:
	var a: String = ANCIENNES.get(coupe(fichier).to_lower(), "")
	if a == "":
		return fichier
	return avec(a, teinte(fichier)) if fichier.contains(SEPARATEUR) else a


## The small image of a sheet and where its three tones are, darkest first
static func _lire(tex: Texture2D) -> Array:
	if not _pixels.has(tex):
		var img: Image = Epiques.image_nette(tex, AppearanceComposer.FINESSE)
		var tons: Dictionary = {}
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				if c.a8 == 255 and c != CONTOUR:
					tons.get_or_add(c, []).append(Vector2i(x, y))
		var l: Array = tons.keys()
		l.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
		_pixels[tex] = [img, l.map(func(c: Color) -> Array: return tons[c])]
	return _pixels[tex]


static func teindre(tex: Texture2D, couleur: String) -> Texture2D:
	if tex == null:
		return tex
	var cle: Array = [tex, couleur]
	if not _teintes.has(cle):
		var lu: Array = _lire(tex)
		var tons: Array = lu[1]
		if couleur == DEFAUT or tons.size() != 3:
			_teintes[cle] = tex
			return tex
		var img: Image = lu[0].duplicate()
		for k in range(3):
			var c := Color(TEINTES[couleur][k])
			for v: Vector2i in tons[k]:
				img.set_pixelv(v, c)
		img.resize(img.get_width() * AppearanceComposer.FINESSE, img.get_height() * AppearanceComposer.FINESSE, Image.INTERPOLATE_NEAREST)
		_teintes[cle] = AppearanceComposer.lisser(ImageTexture.create_from_image(img))
	return _teintes[cle]


const ANCIENNES: Dictionary = {
	"chignon 1.png": "chignon.png|brun",
	"chignon 2.png": "chignon.png|blond",
	"couettes 1.png": "couettes.png|gris",
	"couettes 2.png": "couettes.png|noir",
	"courte 1.png": "courte.png|rouge",
	"courte 2.png": "courte.png|gris",
	"frau.png": "queue de cheval.png|noir",
	"frau-ayla.png": "longs.png|miel",
	"frau-bravefencermusashi.png": "ondules.png|bleu",
	"frau-cammy.png": "queue de cheval.png|noir",
	"frau-chunli.png": "carre.png|gris",
	"frau-diadem.png": "couettes.png|noir",
	"frau-ff7-tifa.png": "longs.png|noir",
	"frau-ff7-turks.png": "chignon.png|châtain",
	"frau-ff7-yuffie.png": "boucles.png|brun",
	"frau-ff7aeris.png": "tresses.png|châtain",
	"frau-ff8-fujin.png": "natte.png|châtain",
	"frau-langes haar.png": "macarons.png|turquoise",
	"frau-laracroft.png": "longs.png|auburn",
	"frau-starwars_leila.png": "ondules.png|brun",
	"frau02.png": "carre.png|noir",
	"frau03.png": "couettes.png|miel",
	"frau04.png": "longs.png|noir",
	"frau05.png": "chignon.png|gris",
	"frau06.png": "boucles.png|vert",
	"frau08.png": "tresses.png|roux",
	"frau09.png": "natte.png|blond",
	"frau10.png": "macarons.png|gris",
	"frau11.png": "longs.png|brun",
	"frau12.png": "ondules.png|miel",
	"frau13.png": "queue de cheval.png|violet",
	"frau14.png": "carre.png|roux",
	"frau15.png": "couettes.png|rouge",
	"frau16.png": "longs.png|roux",
	"frau17.png": "chignon.png|violet",
	"frau18.png": "boucles.png|roux",
	"frau19.png": "tresses.png|noir",
	"frau20.png": "natte.png|noir",
	"frau22.png": "macarons.png|châtain",
	"frau23.png": "longs.png|rose",
	"frau24.png": "ondules.png|violet",
	"frau33.png": "queue de cheval.png|vert",
	"frau34.png": "carre.png|bleu",
	"frau35.png": "couettes.png|châtain",
	"frau36.png": "longs.png|rouge",
	"frau37.png": "chignon.png|rose",
	"frau38.png": "boucles.png|brun",
	"frau39.png": "tresses.png|brun",
	"frau41.png": "natte.png|brun",
	"frau42.png": "macarons.png|bleu",
	"frau43.png": "longs.png|miel",
	"frau44.png": "ondules.png|châtain",
	"frau45.png": "queue de cheval.png|brun",
	"frau46.png": "carre.png|châtain",
	"frau47.png": "couettes.png|violet",
	"frau49.png": "longs.png|noir",
	"frau50.png": "chignon.png|noir",
	"frau51.png": "boucles.png|gris",
	"frau52.png": "tresses.png|violet",
	"frau53.png": "natte.png|brun",
	"frau54.png": "macarons.png|miel",
	"frau56.png": "longs.png|vert",
	"frau57.png": "ondules.png|brun",
	"frau58.png": "queue de cheval.png|brun",
	"frau59.png": "carre.png|rouge",
	"frau60.png": "couettes.png|brun",
	"frau61.png": "longs.png|miel",
	"longue 1.png": "longue.png|blond",
	"longue 2.png": "longue.png|châtain",
	"mann.png": "court.png|bleu",
	"mann-alex.png": "court.png|auburn",
	"mann-crono.png": "pics.png|châtain",
	"mann-curly.png": "banane.png|gris",
	"mann-elvis.png": "rase.png|noir",
	"mann-ff6-locke.png": "mi-longs.png|bleu",
	"mann-ff6-sabin.png": "samourai.png|blond",
	"mann-ff6-sabin02.png": "court.png|blond",
	"mann-ff7-cid.png": "catogan.png|blond",
	"mann-ff7-cloud.png": "crete.png|blond",
	"mann-ff7-rufus.png": "court.png|blond",
	"mann-ff7-sephriot.png": "pics.png|violet",
	"mann-ff7-sephriot02.png": "banane.png|gris",
	"mann-ff7-turks.png": "rase.png|auburn",
	"mann-ff7-vincent.png": "mi-longs.png|noir",
	"mann-setzer.png": "samourai.png|brun",
	"mann01.png": "catogan.png|bleu",
	"mann03.png": "crete.png|châtain",
	"mann04.png": "court.png|miel",
	"mann05.png": "pics.png|gris",
	"mann06.png": "banane.png|noir",
	"mann07.png": "rase.png|noir",
	"mann08.png": "mi-longs.png|noir",
	"mann09.png": "samourai.png|châtain",
	"mann10.png": "court.png|noir",
	"mann11.png": "catogan.png|châtain",
	"mann12.png": "crete.png|bleu",
	"mann13.png": "court.png|miel",
	"mann14.png": "pics.png|miel",
	"mann15.png": "banane.png|châtain",
	"mann16.png": "rase.png|roux",
	"mann17.png": "mi-longs.png|miel",
	"mann20.png": "samourai.png|brun",
	"mann22.png": "court.png|brun",
	"mann23.png": "catogan.png|auburn",
	"mann24.png": "crete.png|noir",
	"mann25.png": "court.png|violet",
	"mann26.png": "pics.png|roux",
	"mann27.png": "banane.png|brun",
	"mann28.png": "rase.png|miel",
	"mann29.png": "mi-longs.png|noir",
	"mann30.png": "samourai.png|châtain",
	"mann31.png": "court.png|rouge",
	"mann32.png": "catogan.png|gris",
	"mensch55.png": "crete.png|brun",
	"queue 1.png": "queue.png|brun",
	"queue 2.png": "queue.png|blond",
	"tresses 1.png": "tresses.png|gris",
	"tresses 2.png": "tresses.png|noir",
}
