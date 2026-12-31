class_name LieuxRendu
extends RefCounted
## What stands in the guarded places (Lieux): columns, palms, bones, ice... from
## the RPG Maker MZ sheets. All from the place itself: nothing to save nor to
## send. One node for each place, under the buildings and the people.

const TOUT: String = "res://assets/images/Terrains/RPGMakerMZ/"
const T: int = 48
const MARGE: int = 2
## sheet, then column, row, width, height in tiles
const OBJETS: Dictionary = {
	"colonne": ["Outside_C", 1, 0, 1, 2], "colonne_cassee": ["Outside_C", 1, 2, 1, 1], "gravats": ["Outside_C", 2, 3, 1, 1],
	"mousse": ["Outside_C", 3, 0, 1, 2], "mousse_cassee": ["Outside_C", 3, 2, 1, 1], "gravats_mousse": ["Outside_C", 3, 3, 1, 1],
	"stele": ["Outside_C", 0, 0, 1, 3], "megalithe": ["Outside_C", 0, 4, 1, 2], "ange": ["Outside_C", 2, 8, 1, 2], "chevalier": ["Outside_C", 0, 8, 1, 2],
	"socle": ["Outside_C", 4, 9, 1, 1],
	"palmier": ["Outside_B", 12, 13, 1, 2], "palme": ["Outside_B", 13, 13, 1, 1], "cactus": ["Outside_B", 14, 13, 1, 1], "seche": ["Outside_B", 15, 13, 1, 1],
	"fleurs": ["Outside_B", 13, 14, 1, 1], "fougere": ["Outside_B", 14, 14, 1, 1], "blanches": ["Outside_B", 10, 15, 1, 1],
	"dragon": ["Dungeon_B", 8, 14, 2, 2], "bete": ["Outside_C", 0, 3, 1, 1], "mort": ["Outside_C", 1, 3, 1, 1],
	"arbre_mort": ["Outside_B", 8, 13, 1, 2], "arbre_mort2": ["Outside_B", 9, 13, 1, 2],
	"glace": ["Dungeon_B", 3, 6, 1, 2], "glacon": ["Dungeon_B", 3, 5, 1, 1], "eclats": ["Dungeon_B", 3, 4, 1, 1],
	"colonne_neige": ["Outside_C", 4, 0, 1, 2], "neige_cassee": ["Outside_C", 4, 2, 1, 1], "chevalier_neige": ["Outside_C", 0, 10, 1, 2],
	"champignons": ["Outside_B", 10, 13, 1, 1], "amanites": ["Outside_B", 11, 13, 1, 1], "geante": ["Outside_B", 10, 14, 1, 1], "souche": ["Outside_B", 11, 14, 1, 1],
	"feu": ["Outside_B", 12, 2, 1, 1], "tonneau": ["Outside_B", 13, 1, 1, 1], "pieux": ["Dungeon_B", 6, 15, 1, 1], "pieux2": ["Dungeon_B", 7, 15, 1, 1], "roc": ["Outside_B", 15, 3, 1, 1],
}
const HAUT: float = 0.5                # scale of what stands two tiles high, near that of the trees
const BAS: float = 0.42

static var _atlas: ImageTexture
static var _sources: Dictionary = {}   # name -> Rect2


class _Lieu extends Node2D:
	var poses: Array = []              # [name, foot, scale, mirrored], the far ones first

	func _draw() -> void:
		for p: Array in poses:
			var s: Rect2 = LieuxRendu._sources[p[0]]
			var t: Vector2 = s.size * float(p[2])
			draw_texture_rect_region(LieuxRendu._atlas, Rect2(p[1] - Vector2(t.x * 0.5, t.y), Vector2(-t.x if p[3] else t.x, t.y)), s)


static func _preparer() -> void:
	if _atlas != null:
		return
	var feuilles: Dictionary = {}
	var x: int = MARGE
	var large: int = 0
	for o: Array in OBJETS.values():
		large += int(o[3]) * T + 2 * MARGE
	var img := Image.create(large, 3 * T + 2 * MARGE, false, Image.FORMAT_RGBA8)
	for nom: String in OBJETS:
		var o: Array = OBJETS[nom]
		if not feuilles.has(o[0]):
			var f: Image = (load(TOUT + o[0] + ".png") as Texture2D).get_image()
			if f.is_compressed():
				f.decompress()
			f.convert(Image.FORMAT_RGBA8)
			feuilles[o[0]] = f
		var r := Rect2i(int(o[1]) * T, int(o[2]) * T, int(o[3]) * T, int(o[4]) * T)
		img.blit_rect(feuilles[o[0]], r, Vector2i(x, MARGE))
		_sources[nom] = Rect2(Vector2(x, MARGE), r.size)
		x += r.size.x + 2 * MARGE
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)


static func creer(W: WorldMap) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for l in W.iles:
		var poses: Array = _composer(W, l)
		if poses.is_empty():
			continue
		_preparer()
		var n := _Lieu.new()
		n.poses = poses
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if not Lieux.genre(l) == Lieux.GLACE:
			n.material = TerrainMZ.materiau_plantes()
		out.append(n)
	return out


## Its things, from the middle where the treasure lies
static func _composer(W: WorldMap, l: Dictionary) -> Array:
	var poses: Array = []
	var c: Vector2 = Iles.centre(W, l)
	var cote: float = W.tile_w
	var poser := func(nom: String, x: float, y: float) -> void:   # cells from the middle
		var de: int = Lieux.de(l, 100 + poses.size())
		var v: Vector2 = (c + Vector2(x, y) * cote + Vector2(de % 7 - 3, de / 7 % 5 - 2)).round()
		var t: int = W.terrain_at_px(v.x, v.y - 2.0)
		if t == WorldMap.T_EAU or t == WorldMap.T_MONTAGNE:
			return
		if int(OBJETS[nom][4]) > 1 and absf(x) < 1.9 and y > 0.0 and y < 4.5:
			return   # it would hide the treasure
		var asym: bool = nom in ["palmier", "palme", "arbre_mort", "arbre_mort2", "bete", "mort", "fougere", "roc"]   # those without a shade on one side
		poses.append([nom, v, HAUT if int(OBJETS[nom][4]) > 1 else BAS, asym and de / 40 % 2 == 1])
	var autour := func(noms: Array, combien: int, rx: float, ry: float) -> void:
		var depart: float = Lieux.de(l, 50) % 628 / 100.0
		for k in range(combien):
			var a: float = depart + TAU * k / combien
			poser.call(noms[(k + Lieux.de(l, 51) % 7) % noms.size()], cos(a) * rx, sin(a) * ry)
	match Lieux.genre(l):
		Lieux.ILE:
			if not l["repaire"] and W.terrain_at_px(c.x, c.y) != WorldMap.T_NEIGE and Lieux.de(l) % 3 > 0:
				poser.call("palmier", -2.2, -0.6)
				if Lieux.de(l) % 3 == 1:
					poser.call("palmier", 2.4, 0.9)
				poser.call("palme", 1.6, -1.6)
		Lieux.CLAIRIERE:
			if Lieux.de(l) % 2 == 0:   # an old stone circle, or the mushrooms of the fairies
				autour.call(["megalithe", "mousse_cassee", "megalithe", "gravats_mousse"], 7, 3.6, 2.9)
			else:
				autour.call(["amanites", "champignons", "souche", "amanites", "fougere"], 9, 3.5, 2.8)
			autour.call(["blanches", "fleurs", "fougere"], 5, 4.7, 4.0)
		Lieux.RUINES:
			var vieux: bool = Lieux.de(l) % 2 == 0
			var droites: Array = ["mousse", "mousse_cassee", "gravats_mousse"] if vieux else ["colonne", "colonne_cassee", "gravats"]
			for k in range(5):   # two rows, some fallen
				for rang: float in [-3.2, 3.7]:
					var de: int = Lieux.de(l, 60 + k + int(rang) * 10) % 10
					if k == 2 and rang < 0.0:
						continue   # the stele stands there
					poser.call(droites[0 if de < 5 else 1 if de < 8 else 2], (k - 2) * 2.5, rang)
			poser.call("stele", 0.0, -1.5)
			poser.call("ange" if vieux else "chevalier", -3.7, -0.7)
			poser.call("socle", 3.7, -0.7)
		Lieux.MARAIS:
			autour.call(["arbre_mort", "champignons", "arbre_mort2", "souche", "geante"], 9, 4.6, 4.0)
			autour.call(["fougere", "arbre_mort", "champignons"], 7, 8.6, 8.0)
		Lieux.OASIS:
			var sens: float = 1.0 if Lieux.de(l, 2) % 2 == 0 else -1.0
			poser.call("palmier", -3.6 * sens, -3.0)
			poser.call("palmier", -4.8 * sens, -0.8)
			poser.call("palmier", 5.0 * sens, -0.6)
			poser.call("palmier", 3.4 * sens, 3.4)
			poser.call("palme", -3.4 * sens, 2.8)
			poser.call("fleurs", 2.6 * sens, -0.6)
			poser.call("fougere", -1.8 * sens, -1.2)
			poser.call("palme", 1.0, 4.6)
			autour.call(["cactus", "seche", "seche"], 5, 7.9, 7.6)
		Lieux.OSSUAIRE:
			poser.call("dragon", 0.2, -1.2)
			autour.call(["bete", "arbre_mort", "mort", "seche", "arbre_mort2", "gravats"], 8, 4.6, 4.0)
			poser.call("mort", 2.6, 1.0)
		Lieux.GLACE:
			autour.call(["glace", "glacon", "glace", "eclats"], 9, 4.7, 4.0)
			poser.call("chevalier_neige", -2.0, -1.5)
			poser.call("colonne_neige", 2.0, -1.5)
			poser.call("eclats", 1.8, 1.7)
		Lieux.CIRQUE:
			poser.call("feu", -2.3, 1.2)
			poser.call("tonneau", 2.6, -1.8)
			poser.call("tonneau", 3.4, -1.2)
			poser.call("mort", 2.4, 2.4)
			poser.call("bete", -3.0, -1.6)
			var e: Vector2 = Vector2.from_angle(Lieux.angle_entree(l))
			for bord: float in [-1.0, 1.0]:   # stakes on both sides of the way in
				var v: Vector2 = e * 11.5 + e.orthogonal() * bord * 2.4
				poser.call("pieux", v.x, v.y + 0.5)
	poses.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y < b[1].y)
	return poses
