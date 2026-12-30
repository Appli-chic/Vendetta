class_name FenetreMarche
extends RefCounted
## The window of a neutral market (MarcheNeutre), in the place of the building
## window of VendettaWindows: open while the player stands among the stalls.

const LIGNE: float = 31.0
const Y_DEMANDES: float = 82.0
const Y_OFFRES: float = 194.0
const Y_OBJETS: float = 306.0


static func _ligne(y: float, k: int) -> Rect2:
	return Rect2(10.0, y + k * LIGNE, 300.0, LIGNE - 3.0)


static func _bouton_vendre(k: int) -> Rect2:
	return Rect2(236.0, Y_DEMANDES + k * LIGNE + 4.0, 68.0, 20.0)


static func _bouton_acheter(k: int, j: int) -> Rect2:
	return Rect2(218.0 + j * 44.0, Y_OFFRES + k * LIGNE + 4.0, 42.0, 20.0)


## Two objects side by side
static func _objet(k: int) -> Rect2:
	return Rect2(10.0 + k * 152.0, Y_OBJETS, 148.0, 54.0)


static func _bouton_objet(k: int) -> Rect2:
	var r: Rect2 = _objet(k)
	return Rect2(r.position + Vector2(50.0, 28.0), Vector2(92.0, 20.0))


## What is under the mouse -> [part, row, column]
static func _sous(m: Fief, lp: Vector2) -> Array:
	for k in range(m.convoi["dem"].size()):
		if _bouton_vendre(k).has_point(lp):
			return ["vendre", k, 0]
	for k in range(m.convoi["off"].size()):
		for j in range(2):
			if _bouton_acheter(k, j).has_point(lp):
				return ["acheter", k, j]
	for k in range(m.convoi["obj"].size()):
		if _bouton_objet(k).has_point(lp):
			return ["objet", k, 0]
		if _objet(k).has_point(lp):
			return ["voir", k, 0]
	return ["", -1, -1]


## False: not on a button
static func clic(F: VendettaWindows, m: Fief, lp: Vector2, p: VendettaCharacter) -> bool:
	var s: Array = _sous(m, lp)
	match s[0]:
		"vendre": F.sim.cmd_perso_marche_vendre(p.id, m.convoi["dem"][s[1]])
		"acheter": F.sim.cmd_perso_marche_acheter(p.id, m.convoi["off"][s[1]], 5.0 if s[2] == 0 else 1000.0)
		"objet": F.sim.cmd_perso_marche_objet(p.id, s[1])
		_: return false
	return true


static func survol(F: VendettaWindows, m: Fief, lp: Vector2, p: VendettaCharacter) -> String:
	var en: bool = GameDB.lang_idx == 1
	var s: Array = _sous(m, lp)
	F._bld_hover_part = s[0]
	F._bld_hover_row = s[1]
	F._bld_hover_col = s[2]
	if s[0] == "" and lp.y < 38.0:
		F._bld_hover_part = "header"
	match s[0]:
		"vendre":
			var r: int = m.convoi["dem"][s[1]]
			var n: int = int(p.get_ressource(r))
			return ("Sell %d %s: %d gold" if en else "Vendre %d %s : %d or") % [n, str(VB.res(r).get("name", "")), VB.clng(n * MarcheNeutre.prix_vente(m, r, p))]
		"acheter":
			var r: int = m.convoi["off"][s[1]]
			var n: int = int(MarcheNeutre.achetable(m, r, 5.0 if s[2] == 0 else 1000.0, p))
			return ("Buy %d %s: %d gold" if en else "Acheter %d %s : %d or") % [n, str(VB.res(r).get("name", "")), VB.clng(n * MarcheNeutre.prix_achat(m, r, p))]
		"objet", "voir":
			var o: int = m.convoi["obj"][s[1]]
			if o < 0:
				return ""
			var non: String = MarcheNeutre.refus_objet(m, s[1], p)
			return F.format_object_tooltip(o, p) + ("" if non == "" else "\n&" + non)
	return ""


static func dessiner(F: VendettaWindows, ci: CanvasItem, font: Font, wp: Vector2, m: Fief, p: VendettaCharacter) -> void:
	var en: bool = GameDB.lang_idx == 1
	var taille := Vector2(F.WIN_W, F.WIN_H)
	F._boite(ci, Rect2(wp + Vector2(2.0, 3.0), taille), Color(0.0, 0.0, 0.0, 0.35), Color.TRANSPARENT, 7)
	F._boite(ci, Rect2(wp, taille), Color(ThemeFactory.COL_PANEL, 0.94), ThemeFactory.COL_GOLD if F._live_drag_win_idx == 0 else Color(ThemeFactory.COL_GOLD_DIM, 0.95), 6)
	F._boite(ci, Rect2(wp + Vector2.ONE, Vector2(F.WIN_W - 2.0, 37.0)), Color(0.10, 0.11, 0.17, 0.92) if F._bld_hover_part == "header" else Color(0.06, 0.07, 0.11, 0.85), Color.TRANSPARENT, 5)
	ci.draw_line(wp + Vector2(8.0, 38.0), wp + Vector2(F.WIN_W - 8.0, 38.0), Color(ThemeFactory.COL_GOLD_DIM, 0.55), 1.0)
	F._texte_ombre(ci, font, wp + Vector2(12.0, 24.0), m.name, HORIZONTAL_ALIGNMENT_LEFT, 264.0, 13, ThemeFactory.COL_GOLD)
	F._draw_modern_close_btn(ci, Rect2(wp + F._btn_close_pos(0), Vector2(24.0, 24.0)), F._bld_hover_part == "close")
	# in favour, and when the goods change
	var fav: int = m.convoi["fav"]
	var reste: int = ceili(maxf(0.0, m.convoi["chg"] - F.sim.duree_partie) / maxf(1.0, F.sim.speed_hz))
	var faveur: String = ("No caravan yet" if en else "Aucune caravane reçue") if fav < 0 else (("Your nation: better prices" if en else "Votre nation : meilleurs prix") if fav == p.fief_id \
		else ("In favour: %s" if en else "En faveur : %s") % Raids.nom(F.sim, F.sim.fiefs[fav]))
	F._texte_ombre(ci, font, wp + Vector2(12.0, 55.0), faveur, HORIZONTAL_ALIGNMENT_LEFT, 170.0, 10, Color(0.62, 0.86, 0.46) if fav == p.fief_id else ThemeFactory.COL_TEXT_DIM)
	F._texte_ombre(ci, font, wp + Vector2(170.0, 55.0), ("New goods in %d:%02d" if en else "Nouvel arrivage : %d:%02d") % [reste / 60, reste % 60], HORIZONTAL_ALIGNMENT_RIGHT, 138.0, 10, ThemeFactory.COL_TEXT_DIM)
	_titre(F, ci, font, wp, Y_DEMANDES, "Wanted: the market pays double" if en else "Recherché : le marché paie le double")
	for k in range(m.convoi["dem"].size()):
		var r: int = m.convoi["dem"][k]
		_ressource(F, ci, font, wp, _ligne(Y_DEMANDES, k), r, MarcheNeutre.prix_vente(m, r, p), p)
		_bouton(F, ci, font, wp, _bouton_vendre(k), "Sell all" if en else "Tout vendre", p.get_ressource(r) >= 1.0, ["vendre", k, 0])
	_titre(F, ci, font, wp, Y_OFFRES, "On sale: cheaper than at the castle" if en else "En vente : moins cher qu'au château")
	for k in range(m.convoi["off"].size()):
		var r: int = m.convoi["off"][k]
		_ressource(F, ci, font, wp, _ligne(Y_OFFRES, k), r, MarcheNeutre.prix_achat(m, r, p), p)
		for j in range(2):
			_bouton(F, ci, font, wp, _bouton_acheter(k, j), "+5" if j == 0 else "Max", MarcheNeutre.achetable(m, r, 1.0, p) >= 1.0, ["acheter", k, j])
	_titre(F, ci, font, wp, Y_OBJETS, "Epic objects" if en else "Objets épiques")
	for k in range(m.convoi["obj"].size()):
		var o: int = m.convoi["obj"][k]
		var c := Rect2(wp + _objet(k).position, _objet(k).size)
		F._boite(ci, c, Color(0.06, 0.07, 0.11, 0.78), Color(Epiques.COULEUR, 0.75) if o >= 0 else Color(ThemeFactory.COL_GOLD_DIM, 0.30), 5)
		if o < 0:
			F._texte_ombre(ci, font, c.position + Vector2(0.0, 31.0), "Sold" if en else "Vendu", HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 11, ThemeFactory.COL_TEXT_DIM)
			continue
		F._draw_inv_item_icon(ci, F.composer.get_item_icon(o), Rect2(c.position + Vector2(6.0, 9.0), Vector2(36.0, 36.0)))
		F._texte_ombre(ci, font, c.position + Vector2(48.0, 18.0), str(VB.of(o, "name", "")), HORIZONTAL_ALIGNMENT_LEFT, 98.0, 10, Epiques.COULEUR)
		_bouton(F, ci, font, wp, _bouton_objet(k), "%d %s" % [MarcheNeutre.prix_objet(m, o, p), "gold" if en else "or"], MarcheNeutre.refus_objet(m, k, p) == "", ["objet", k, 0])


static func _titre(F: VendettaWindows, ci: CanvasItem, font: Font, wp: Vector2, y: float, t: String) -> void:
	F._texte_ombre(ci, font, wp + Vector2(12.0, y - 6.0), t, HORIZONTAL_ALIGNMENT_LEFT, 296.0, 11, Color(1.0, 0.94, 0.74))


static func _bouton(F: VendettaWindows, ci: CanvasItem, font: Font, wp: Vector2, r: Rect2, t: String, actif: bool, qui: Array) -> void:
	F._bouton(ci, font, Rect2(wp + r.position, r.size), t, actif, actif and [F._bld_hover_part, F._bld_hover_row, F._bld_hover_col] == qui)


static func _ressource(F: VendettaWindows, ci: CanvasItem, font: Font, wp: Vector2, r: Rect2, res: int, prix: float, p: VendettaCharacter) -> void:
	var en: bool = GameDB.lang_idx == 1
	var o: Vector2 = wp + r.position
	F._boite(ci, Rect2(o, r.size), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.35), 4)
	F._draw_inv_item_icon(ci, F.composer.get_resource_icon(res), Rect2(o + Vector2(5.0, 3.0), Vector2(22.0, 22.0)))
	F._texte_ombre(ci, font, o + Vector2(34.0, 12.0), str(VB.res(res).get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 110.0, 11, ThemeFactory.COL_TEXT)
	F._texte_ombre(ci, font, o + Vector2(34.0, 24.0), ("carried: %d" if en else "sur vous : %d") % int(p.get_ressource(res)), HORIZONTAL_ALIGNMENT_LEFT, 110.0, 9, ThemeFactory.COL_TEXT_DIM)
	F._texte_ombre(ci, font, o + Vector2(134.0, 18.0), "%s %s" % [VendettaWindows.nombre(snappedf(prix, 0.1)), "gold" if en else "or"], HORIZONTAL_ALIGNMENT_RIGHT, 66.0, 11, Color(0.96, 0.84, 0.44))
