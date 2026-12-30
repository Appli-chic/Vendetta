class_name RepairesMZ
extends RefCounted
## The look of the monster lairs (Repaires): guards, bosses and camps drawn
## from RPG Maker MZ sheets that nothing else in the game uses, so a lair is
## never taken for a kingdom, even one of the same people. Like the other MZ
## art the sheets stay on the owner's computer; without them the classic
## images are drawn with TEINTE.

const TEINTE := Color(0.82, 0.52, 1.0)      # classic images of a lair, without the sheets

const TAILLE_GARDE: float = 38.0            # world px, side of the square drawn
const TAILLE_CHEF: float = 58.0             # a boss from a sheet of 48 px frames
const TAILLE_GEANT: float = 84.0            # a boss from BigMonster1 / 2

## A character: [sheet, index]. Sheets of 8 characters: index 0..7. BigMonster:
## one creature per row (always seen from the front), index 0..3.
## "camp": layers back to front, [sheet, x, y, w, h of the region, x, y, w, h
## in a 128 x 128 box]
const DESIGNS: Dictionary = {
	2: {   # wild beasts: a den among bones
		"gardes": [["Monster", 0], ["Monster", 4]], "noms": [["Harpie", "Harpy"], ["Renard démon", "Demon fox"]],
		"chef": ["BigMonster1", 3], "nom_chef": ["Hydre", "Hydra"],
		"camp": [
			["Dungeon_B", 384, 432, 96, 96, 4, 0, 120, 104],
			["World_B", 48, 96, 48, 48, 38, 48, 54, 54],
			["Dungeon_B", 384, 672, 96, 96, 0, 76, 52, 52],
			["Dungeon_B", 480, 672, 48, 48, 88, 84, 38, 38],
		]},
	8: {   # raiders: loot under their banners
		"gardes": [["Evil", 0], ["Actor3", 4]], "noms": [["Brigand", "Bandit"], ["Coupe-jarret", "Cutthroat"]],
		"chef": ["Evil", 1], "nom_chef": ["Chef des brigands", "Bandit chief"],
		"camp": [
			["World_B", 720, 48, 48, 48, 30, 4, 68, 68],
			["Dungeon_C", 672, 576, 48, 96, 2, 14, 30, 60],
			["Dungeon_C", 672, 576, 48, 96, 96, 14, 30, 60],
			["Dungeon_C", 576, 576, 96, 96, 0, 66, 60, 60],
			["Dungeon_B", 576, 528, 96, 96, 72, 72, 54, 54],
		]},
	3: {   # undead: a sealed crypt
		"gardes": [["SF_Monster", 2], ["Monster", 3]], "noms": [["Ombre damnée", "Damned shade"], ["Chevalier maudit", "Cursed knight"]],
		"chef": ["Monster", 6], "nom_chef": ["Roi squelette", "Skeleton king"],
		"camp": [
			["Dungeon_B", 96, 384, 144, 96, 4, 4, 120, 80],
			["Dungeon_B", 0, 384, 48, 96, 0, 28, 34, 68],
			["Dungeon_B", 0, 384, 48, 96, 96, 28, 34, 68],
			["Dungeon_C", 288, 432, 96, 48, 34, 86, 64, 32],
			["Dungeon_B", 48, 384, 48, 48, 0, 92, 34, 34],
			["Dungeon_B", 480, 720, 48, 48, 96, 92, 34, 34],
		]},
	5: {   # beastmen: huts behind stakes, a trophy
		"gardes": [["Monster", 1], ["Monster", 2]], "noms": [["Ogre", "Ogre"], ["Homme-loup", "Wolfman"]],
		"chef": ["BigMonster1", 1], "nom_chef": ["Ancien de la forêt", "Forest elder"],
		"camp": [
			["World_B", 144, 48, 48, 48, 0, 0, 58, 58],
			["World_B", 144, 48, 48, 48, 70, 0, 58, 58],
			["World_B", 720, 48, 48, 48, 32, 14, 64, 64],
			["Dungeon_B", 288, 720, 48, 48, 0, 82, 44, 44],
			["Dungeon_B", 384, 672, 96, 96, 40, 76, 50, 50],
			["Dungeon_B", 288, 720, 48, 48, 86, 82, 44, 44],
		]},
	4: {   # sorcerers: a circle of crystals
		"gardes": [["Evil", 2], ["Evil", 7]], "noms": [["Sorcier noir", "Dark wizard"], ["Cultiste", "Cultist"]],
		"chef": ["BigMonster2", 2], "nom_chef": ["Horreur des abysses", "Horror of the deep"],
		"camp": [
			["Dungeon_C", 144, 480, 144, 144, 0, 0, 128, 128],
			["Dungeon_B", 240, 384, 144, 96, 22, 4, 84, 56],
			["Dungeon_B", 240, 288, 48, 96, 0, 40, 32, 64],
			["Dungeon_B", 240, 288, 48, 96, 96, 40, 32, 64],
			["Dungeon_B", 240, 240, 48, 48, 47, 94, 34, 34],
		]},
	10: {   # demons: a throne between the gargoyles
		"gardes": [["Monster", 7], ["Monster", 5]], "noms": [["Diable ailé", "Winged devil"], ["Faucheur", "Reaper"]],
		"chef": ["BigMonster1", 0], "nom_chef": ["Seigneur démon", "Demon lord"],
		"camp": [
			["Dungeon_B", 96, 288, 48, 96, 4, 0, 36, 72],
			["Dungeon_B", 96, 288, 48, 96, 88, 0, 36, 72],
			["Dungeon_C", 624, 672, 144, 96, 10, 24, 108, 72],
			["Dungeon_C", 288, 336, 48, 96, 0, 48, 38, 76],
			["Dungeon_C", 336, 336, 48, 96, 90, 48, 38, 76],
			["Dungeon_B", 96, 240, 48, 48, 47, 92, 34, 34],
		]},
	12: {   # dragons: the hoard
		"gardes": [["Evil", 6], ["Actor3", 6]], "noms": [["Garde du dragon", "Dragon guard"], ["Chevalier-dragon", "Dragon knight"]],
		"chef": ["BigMonster2", 0], "nom_chef": ["Dragon rouge", "Red dragon"],
		"camp": [
			["World_B", 480, 432, 96, 96, 14, 0, 100, 100],
			["World_B", 0, 96, 48, 48, 42, 48, 46, 46],
			["Dungeon_B", 576, 432, 96, 96, 0, 62, 62, 62],
			["Dungeon_B", 288, 480, 96, 96, 80, 40, 48, 48],
			["Dungeon_B", 384, 672, 96, 96, 72, 80, 48, 48],
		]},
}

## Row of an MZ sheet (down, left, right, up) for `facing` - 1 (up, right, down, left)
const RANGEES: Array[int] = [3, 2, 0, 1]

static var _feuilles: Dictionary = {}   # name -> Texture2D or null
static var _camps: Dictionary = {}      # "people WxH" -> Texture2D or null


static func _feuille(nom: String) -> Texture2D:
	if not _feuilles.has(nom):
		var chemin: String = TerrainMZ.DOSSIER + nom + ".png"
		_feuilles[nom] = load(chemin) as Texture2D if ResourceLoader.exists(chemin) else null
	return _feuilles[nom]


## The fief of a guard or boss, null for anyone else (a summoned creature
## keeps its own look)
static func fief_de(sim: GameSimulation, c: VendettaCharacter) -> Fief:
	if c.is_projectile or c.is_summon or c.fief_id < 0 or c.fief_id >= sim.fiefs.size():
		return null
	var f: Fief = sim.fiefs[c.fief_id]
	if f.animaux >= 0:
		return null   # Faune: see FauneRendu
	if not f.convoi.is_empty() and f.convoi["g"] != Caravanes.BRIGANDS:
		return null   # a caravan: ordinary people, and a mule
	if f.horde and not DESIGNS.has(f.people_idx):
		return null   # the merchant of the world events: an ordinary person
	return f if f.repaire else null


## Nothing is stored in the character: its place in the lair (the boss first,
## then its guards) tells its look, in old saves and on every network client
static func _rang(f: Fief, c: VendettaCharacter) -> int:
	return maxi(0, c.id - f.repaire_chef - 1) % 2


static func nom(f: Fief, c: VendettaCharacter) -> String:
	if not DESIGNS.has(f.people_idx):
		return c.name
	var d: Dictionary = DESIGNS[f.people_idx]
	var l: Array = d["nom_chef"] if c.id == f.repaire_chef else d["noms"][_rang(f, c)]
	return str(l[1 if GameDB.lang_idx == 1 else 0])


## False when the sheet is missing: the caller draws the classic sprite
static func dessiner(canvas: CanvasItem, f: Fief, c: VendettaCharacter, pos: Vector2, alpha: float, eau: int, teinte: Color) -> bool:
	if not DESIGNS.has(f.people_idx):
		return false
	var d: Dictionary = DESIGNS[f.people_idx]
	var chef: bool = c.id == f.repaire_chef
	var s: Array = d["chef"] if chef else d["gardes"][_rang(f, c)]
	var tex: Texture2D = _feuille(s[0])
	if tex == null:
		return false
	var geant: bool = str(s[0]).begins_with("BigMonster")
	var cote: float = float(tex.get_width()) / (3.0 if geant else 12.0)
	var col: int = 1 if c.walk_step == 3 else clampi(c.walk_step, 0, 2)
	var src := Rect2(col * cote, int(s[1]) * cote, cote, cote)
	if not geant:   # facing 0: standing still, it looks at us
		src.position = Vector2((int(s[1]) % 4 * 3 + col) * cote, (int(s[1]) / 4 * 4 + (RANGEES[clampi(c.facing - 1, 0, 3)] if c.facing > 0 else 0)) * cote)
	var t: float = TAILLE_GEANT if geant else (TAILLE_CHEF if chef else TAILLE_GARDE)
	var dst := Rect2(pos.x + c.width * 0.5 - t * 0.5, pos.y + c.height - t, t, t)
	var mod := Color(teinte.r, teinte.g, teinte.b, alpha)
	# in the water: the part below the waterline is faint and blue
	var sous: float = clampf(float(eau), 0.0, t)
	var k: float = (t - sous) / t
	canvas.draw_texture_rect_region(tex, Rect2(dst.position, Vector2(t, t * k)), Rect2(src.position, Vector2(cote, cote * k)), mod)
	if sous > 0.0:
		canvas.draw_texture_rect_region(tex, Rect2(dst.position + Vector2(0, t * k), Vector2(t, sous)),
			Rect2(src.position + Vector2(0, cote * k), Vector2(cote, cote * (1.0 - k))), Color(mod.r * 0.45, mod.g * 0.65, mod.b * 0.95, alpha * 0.3))
	return true


## The camp, twice as large as its footprint (sharp when zoomed in); null
## without the sheets
static func camp(people_idx: int, w: int, h: int) -> Texture2D:
	var cle: String = "%d %dx%d" % [people_idx, w, h]
	if _camps.has(cle):
		return _camps[cle]
	_camps[cle] = null
	if not DESIGNS.has(people_idx) or w <= 0 or h <= 0:
		return null
	var img := Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	var e: float = w * 2 / 128.0
	for c in DESIGNS[people_idx]["camp"]:
		var tex: Texture2D = _feuille(c[0])
		if tex == null:
			return null
		var feuille: Image = tex.get_image()
		if feuille.is_compressed():
			feuille.decompress()
		feuille.convert(Image.FORMAT_RGBA8)
		var m: Image = feuille.get_region(Rect2i(c[1], c[2], c[3], c[4]))
		m.resize(maxi(1, roundi(c[7] * e)), maxi(1, roundi(c[8] * e)), Image.INTERPOLATE_LANCZOS)
		img.blend_rect(m, Rect2i(Vector2i.ZERO, m.get_size()), Vector2i(roundi(c[5] * e), roundi(h * 2 - (128.0 - c[6]) * e)))
	img.generate_mipmaps()
	_camps[cle] = ImageTexture.create_from_image(img)
	return _camps[cle]
