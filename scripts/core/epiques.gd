class_name Epiques
extends RefCounted
## Epic objects (not in the VB game): what the bosses of the monster lairs
## carry. Each is made from the best craftable object of its kind, with a name
## of its own, stronger characteristics and a purple image. They cannot be
## crafted, and never turn up in a random treasure (`secret`).
##
## They are added after the objects of Parametres_Objets.ini, in this order:
## saves keep object numbers and those of Alliages come next, so this list
## must not change size: further ones go at the end of Alliages.

const COULEUR := Color(0.78, 0.42, 0.98)
const FORCE: float = 1.5            # bonuses, compared with the craftable object
const PORTEE: float = 1.25
const PRIX: float = 3.0             # the AI wears what is worth the most

## [craftable object (index in GameDB.objects), French name, English name]
const LISTE: Array[Array] = [
	# one-handed weapons and shield
	[204, "Lame du crépuscule", "Twilight blade"],
	[209, "Masse des damnés", "Mace of the damned"],
	[200, "Croc de l'ombre", "Shadow fang"],
	[224, "Rempart maudit", "Cursed bulwark"],
	# two-handed weapons
	[210, "Fendoir du néant", "Void cleaver"],
	[211, "Hache du Minotaure", "Minotaur's axe"],
	[14, "Faucheuse d'âmes", "Soul reaper"],
	[207, "Arc des abysses", "Bow of the abyss"],
	[208, "Arbalète du démon", "Demon's crossbow"],
	[93, "Mousquet infernal", "Infernal musket"],
	[212, "Sceptre du liche", "Lich's sceptre"],
	# armours
	[20, "Cuirasse du dragon", "Dragon cuirass"],
	[107, "Haubert spectral", "Spectral hauberk"],
	[27, "Robe du vide", "Robe of the void"],
	# gear
	[24, "Heaume du roi mort", "Dead king's helm"],
	[214, "Coiffe de l'archimage", "Archmage's hat"],
	[47, "Bottes du titan", "Titan's boots"],
	[80, "Poings du géant", "Giant's fists"],
	[75, "Griffes de la bête", "Claws of the beast"],
	[68, "Anneau de vie éternelle", "Ring of eternal life"],
	[99, "Anneau du gardien", "Guardian's ring"],
	[65, "Sac sans fond", "Bottomless bag"],
]

## Characteristics multiplied by FORCE; a penalty (negative) is halved instead
const ENTIERS: Array[String] = ["bonus_hp", "bonus_energy", "bonus_magic", "bonus_morale",
	"bonus_attack", "bonus_defense", "bonus_armor", "bonus_max_resources"]
const TABLES: Array[String] = ["bonus_special_skills", "bonus_resource_skills", "bonus_service_skills", "bonus_object_skills"]

static var _images: Dictionary = {}   # Texture2D -> its purple version
static var _icones: Dictionary = {}


## At the end of the loading of GameDB, once every object is complete
static func creer() -> void:
	var n: int = GameDB.objects.size()
	for l in LISTE:
		var base: Dictionary = GameDB.objects[l[0]] if l[0] < n else {}
		var o: Dictionary = base.duplicate(true)
		if not o.is_empty():
			_renforcer(o, l)
			o["id"] = GameDB.objects.size()
		GameDB.objects.append(o)   # an empty object keeps the numbers of the next ones


static func _renforcer(o: Dictionary, l: Array) -> void:
	var en: bool = GameDB.lang_idx == 1
	o["epique"] = true
	o["name"] = l[2] if en else l[1]
	o["name_plural"] = o["name"]
	o["effect_name_m"] = o["name"]
	o["effect_name_f"] = o["name"]
	o["description"] = "Carried by the boss of a monster lair. Cannot be crafted." if en \
		else "Porté par le chef d'un repaire. Ne peut pas être fabriqué."
	o["secret"] = true
	o["age"] = -1
	o["price_resources"] = {}
	o["sell_price"] = int(o["sell_price"] * PRIX)
	for c in ENTIERS:
		o[c] = _plus_fort(int(o[c]))
	for t in TABLES:
		for k in o[t]:
			o[t][k] = _plus_fort(int(o[t][k]))
	for k in o["bonus_resistances"]:
		var v: float = o["bonus_resistances"][k]
		o["bonus_resistances"][k] = v * FORCE if v > 0.0 else v * 0.5
	o["bonus_range"] = ceili(o["bonus_range"] * PORTEE)


static func _plus_fort(v: int) -> int:
	return ceili(v * FORCE) if v > 0 else -(-v / 2)


static func est(obj_idx: int) -> bool:
	return bool(VB.of(obj_idx, "epique", false))


## One at random that is not in `sauf`, -1 if there is none
static func au_hasard(sauf: Array[int] = []) -> int:
	var l: Array[int] = []
	for i in range(GameDB.objects.size()):
		if est(i) and not sauf.has(i):
			l.append(i)
	return l[mini(int(VB.rnd() * l.size()), l.size() - 1)] if not l.is_empty() else -1


static func dans(t: Treasure) -> bool:
	return t.objects.any(func(o: int) -> bool: return est(o))


# ================================================================ images
## The purple version of an image, for the object worn by a character
static func teindre(tex: Texture2D) -> Texture2D:
	if tex != null and not _images.has(tex):
		var img: Image = _violet(tex, AppearanceComposer.FINESSE)
		img.resize(img.get_width() * AppearanceComposer.FINESSE, img.get_height() * AppearanceComposer.FINESSE, Image.INTERPOLATE_NEAREST)
		_images[tex] = ImageTexture.create_from_image(img)
	return _images.get(tex)


## The icon: purple, with a bright outline and a halo around the object
static func icone(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if not _icones.has(tex):
		var src: Image = _violet(tex)
		var t: Vector2i = src.get_size()
		var img := Image.create(t.x + 4, t.y + 4, false, Image.FORMAT_RGBA8)
		for y in range(t.y + 4):
			for x in range(t.x + 4):
				if _plein(src, x - 2, y - 2):
					img.set_pixel(x, y, src.get_pixel(x - 2, y - 2))
				elif _voisin(src, x - 2, y - 2, 1):
					img.set_pixel(x, y, Color(0.90, 0.62, 1.0, 0.95))
				elif _voisin(src, x - 2, y - 2, 2):
					img.set_pixel(x, y, Color(COULEUR, 0.45))
		_icones[tex] = ImageTexture.create_from_image(img)
	return _icones[tex]


static func _plein(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.5


static func _voisin(img: Image, x: int, y: int, d: int) -> bool:
	for dy in range(-d, d + 1):
		for dx in range(-d, d + 1):
			if absi(dx) + absi(dy) <= d and _plein(img, x + dx, y + dy):
				return true
	return false


## The pixels of a texture, `fin` times fewer (the sheets are enlarged that much)
static func image_nette(tex: Texture2D, fin: int = 1) -> Image:
	var img: Image = ((tex as CanvasTexture).diffuse_texture if tex is CanvasTexture else tex).get_image().duplicate()   # without a screen it is the very image of the texture
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	if fin > 1:
		img.resize(img.get_width() / fin, img.get_height() / fin, Image.INTERPOLATE_NEAREST)
	return img


## Light and shade are kept, the colours become a purple ramp; bright gold
## parts stay gold
static func _violet(tex: Texture2D, fin: int = 1) -> Image:
	var img: Image = image_nette(tex, fin)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0 or (c.h > 0.10 and c.h < 0.17 and c.s > 0.5 and c.v > 0.7):
				continue
			var l: float = sqrt(c.get_luminance())
			var v: Color = Color(0.10, 0.02, 0.18).lerp(Color(0.60, 0.20, 0.92), l * 2.0) if l < 0.5 \
				else Color(0.60, 0.20, 0.92).lerp(Color(1.0, 0.92, 1.0), l * 2.0 - 1.0)
			img.set_pixel(x, y, Color(v, c.a))
	return img
