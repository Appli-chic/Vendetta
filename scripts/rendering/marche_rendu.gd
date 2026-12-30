class_name MarcheRendu
extends RefCounted
## Draws the neutral markets (Caravanes): three stalls of our own, with crates,
## barrels and a well from RPG Maker MZ's sheets when they are there.

const IMAGE: String = "res://assets/images/Decors/Etals.png"
const COTE: float = 48.0
const TAILLE: float = 52.0             # world px of a stall
## Middle of the feet of each stall, from the place of the market
const ETALS: Array[Vector2] = [Vector2(-52, -6), Vector2(4, -26), Vector2(58, -4)]
## [sheet, x, y, w, h, feet, size]
const DECORS: Array[Array] = [
	["Outside_B", 528, 48, 48, 48, Vector2(4, 40), 32.0],     # well
	["Outside_B", 624, 48, 48, 48, Vector2(-86, 4), 26.0],    # barrel
	["Outside_B", 624, 48, 48, 48, Vector2(-80, 14), 26.0],
	["Outside_B", 672, 288, 48, 48, Vector2(92, 2), 24.0],    # crates of goods
	["Outside_B", 720, 288, 48, 48, Vector2(92, 26), 24.0],
	["Outside_B", 672, 336, 48, 48, Vector2(-24, -30), 22.0],
	["Outside_B", 432, 48, 48, 48, Vector2(-66, 44), 28.0],   # signpost
]

static var _tex: Texture2D = null


static func dessiner(ci: CanvasItem, S: GameSimulation, vue: Rect2, neige: float) -> void:
	for f in Caravanes.marches(S):
		var v: Vector2 = Caravanes.lieu(S, f)
		if not vue.grow(160.0).has_point(v):
			continue
		if _tex == null and ResourceLoader.exists(IMAGE):
			_tex = load(IMAGE)
		for d in DECORS:
			var feuille: Texture2D = RepairesMZ._feuille(d[0])
			if feuille != null:
				var t: float = d[6]
				ci.draw_texture_rect_region(feuille, Rect2(v + d[5] - Vector2(t * 0.5, t), Vector2(t, t)), Rect2(d[1], d[2], d[3], d[4]))
		if _tex == null:
			continue
		for k in range(ETALS.size()):
			var r := Rect2(v + ETALS[k] - Vector2(TAILLE * 0.5, TAILLE), Vector2(TAILLE, TAILLE))
			var source := Rect2(k * COTE, 0.0, COTE, COTE)
			ci.draw_rect(Rect2(r.position + Vector2(3.0, TAILLE - 5.0), Vector2(TAILLE, 6.0)), Color(0.0, 0.0, 0.0, 0.22))
			ci.draw_texture_rect_region(_tex, r, source)
			if neige > 0.0:   # on the awning
				ci.draw_rect(Rect2(r.position + Vector2(5.0, 3.0), Vector2(TAILLE - 10.0, 6.0)), Color(0.96, 0.98, 1.0, neige * 0.9))
		var police: Font = ThemeDB.fallback_font
		var l: float = police.get_string_size(f.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		ci.draw_string(police, v + Vector2(-l * 0.5 + 1.0, -83.0), f.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.0, 0.0, 0.0, 0.6))
		ci.draw_string(police, v + Vector2(-l * 0.5, -84.0), f.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.65))
