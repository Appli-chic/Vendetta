class_name InfoRacesWindow
extends PanelContainer
## FrmInfoRaces (MenuAideRaces / F6, FrmParam.LstRaces_DblClick): the playable
## races, their portrait, description, characteristic coefficients (bars
## capped at 200 %), skill bonuses and penalties, particularities and own
## objects. Choosing a race also moves FrmParam.LstRaces.

signal race_choisie(indice_liste: int)   # FrmParam.LstRaces.ListIndex = LstRaces.ListIndex

const FICHIER: String = "Fenetre_InfoRaces.ini"
const SECTION: String = "Fenetre_InfoRaces"

var _ini: VendettaIni
var _composer: AppearanceComposer = AppearanceComposer.new()
var _races: Array[int] = []
var _liste: ItemList
var _titre: Label
var _portrait: TextureRect
var _indisponible: Label
var _description: TextEdit
var _barres: Array[ProgressBar] = []
var _lbl_carac: Array[Label] = []
var _bonus: ItemList
var _malus: ItemList
var _particularites: ItemList
var _capacites: ItemList


func _ready() -> void:
	custom_minimum_size = Vector2(820, 560)
	_construire()


func _p(cle: String, defaut: String = "") -> String:
	return _ini.get_str(SECTION, cle, defaut) if _ini != null else defaut


func _construire() -> void:
	_ini = SaveManager.lire_ini(GameDB.lang_dir + FICHIER)
	var v := VBoxContainer.new()
	add_child(v)
	var haut := HBoxContainer.new()
	v.add_child(haut)
	_titre = Label.new()
	_titre.text = _p("EtiquetteNomFenetre", "Races")
	_titre.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(_titre)
	var x := Button.new()
	x.text = "✕"
	x.pressed.connect(hide)   # Unload
	haut.add_child(x)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	_liste = ItemList.new()
	_liste.custom_minimum_size = Vector2(160, 0)
	_liste.item_selected.connect(_clic)
	h.add_child(_liste)
	var droite := VBoxContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(droite)
	var h1 := HBoxContainer.new()
	droite.add_child(h1)
	var apercu := VBoxContainer.new()   # FrameApercu
	h1.add_child(apercu)
	apercu.add_child(_label(_p("CadreApercu")))
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = Vector2(130, 130)
	apercu.add_child(cadre)
	_portrait = TextureRect.new()
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	cadre.add_child(_portrait)
	_indisponible = _label(_p("EtiquetteApercuIndisponible"))
	_indisponible.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_indisponible.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cadre.add_child(_indisponible)
	_description = TextEdit.new()   # TxtDescription
	_description.editable = false
	_description.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_description.custom_minimum_size = Vector2(0, 150)
	h1.add_child(_description)
	droite.add_child(_label(_p("CadreCaracs")))   # FrameCaracs
	var g := GridContainer.new()
	g.columns = 3
	droite.add_child(g)
	for cle in ["EtiquetteVie", "EtiquetteEnergie", "EtiquetteMagie", "EtiquetteMoral", "EtiquetteAttaque", "EtiquetteDefense"]:
		g.add_child(_label(GameDB.tr_ui(cle) + " :"))
		var b := ProgressBar.new()
		b.max_value = 200
		b.show_percentage = false
		b.custom_minimum_size = Vector2(260, 14)
		g.add_child(b)
		_barres.append(b)
		var l := _label("")
		l.custom_minimum_size.x = 60
		g.add_child(l)
		_lbl_carac.append(l)
	var listes := GridContainer.new()
	listes.columns = 2
	listes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	droite.add_child(listes)
	var titres: Array = [_p("EtiquetteBonus"), _p("EtiquetteMalus"), _p("EtiquetteParticularites"), _p("EtiquetteCapacitesSpeciales")]
	var boites: Array[ItemList] = []
	for t in titres:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(_label(str(t)))
		var il := ItemList.new()
		il.size_flags_vertical = Control.SIZE_EXPAND_FILL
		il.custom_minimum_size = Vector2(0, 90)
		c.add_child(il)
		listes.add_child(c)
		boites.append(il)
	_bonus = boites[0]
	_malus = boites[1]
	_particularites = boites[2]
	_capacites = boites[3]


func _label(t: String) -> Label:
	var l := Label.new()
	l.text = t
	return l


## Form_Load: the races (all of them with JouerToutesLesRaces), then the one
## FrmParam shows when its "Nouveau personnage" tab is open, else the first.
func ouvrir(onglet_nouveau: bool, indice_param: int) -> void:
	_races.clear()
	_liste.clear()
	for i in range(GameDB.races.size()):
		if GameDB.jouer_toutes_races or bool(GameDB.races[i].get("playable", false)):
			_races.append(i)
			_liste.add_item(GameDB.get_race_name(i, false))
	var i0: int = indice_param if onglet_nouveau else -1
	if i0 < 0 or i0 >= _races.size():
		i0 = 0
	if not _races.is_empty():
		_liste.select(i0)
		_clic(i0)   # setting ListIndex fires LstRaces_Click
	show()


static func _pc(v: float) -> String:   # Single * 100 & PCent
	return VB.cstr(VB.csng(VB.csng(v) * 100.0))


## LstRaces_Click
func _clic(indice: int) -> void:
	if indice < 0 or indice >= _races.size():
		return
	var i: int = _races[indice]
	race_choisie.emit(indice)
	var r: Dictionary = GameDB.races[i]
	var pcent: String = _p("PCent", "% ")
	var bonus: String = _p("Bonus", "+")
	var malus: String = _p("Malus", "-")
	# Charger_Apercu
	var tex: Texture2D = _composer.get_portrait(i)
	_portrait.texture = tex
	_portrait.visible = tex != null
	_indisponible.visible = tex == null
	_description.text = str(r.get("description", ""))
	var coefs: Array = [r.get("coef_hp", 1.0), r.get("coef_energy", 1.0), r.get("coef_magic", 1.0),
		r.get("coef_morale", 1.0), r.get("coef_attack", 1.0), r.get("coef_defense", 1.0)]
	for k in range(6):
		_barres[k].value = minf(float(coefs[k]) * 100.0, _barres[k].max_value)
		_lbl_carac[k].text = _pc(float(coefs[k])) + pcent
	_bonus.clear()
	_malus.clear()
	_particularites.clear()
	_capacites.clear()
	var ajouter := func(coef: float, nom: String) -> void:
		if coef > 1.0:
			_bonus.add_item(bonus + _pc(coef - 1.0) + pcent + nom)
		elif coef < 1.0:
			_malus.add_item(malus + _pc(1.0 - coef) + pcent + nom)
	for j in range(GameDB.special_skills.size()):
		ajouter.call(float(VB.dget(r.get("coef_comp_special", {}), j, 1.0)), GameDB.special_skills[j])
	for j in range(VB.n_res()):
		ajouter.call(float(VB.dget(r.get("coef_comp_resource", {}), j, 1.0)), str(VB.res(j).get("skill_name", "")))
	for j in range(GameDB.services.size() - 1):
		ajouter.call(float(VB.dget(r.get("coef_comp_service", {}), j, 1.0)), str(VB.srv(j + 1).get("skill_name", "")))
	for k in range(GameDB.object_skills.size()):
		var j: int = int(GameDB.object_skills[k].get("list_order", k))
		ajouter.call(float(VB.dget(r.get("coef_comp_object", {}), j, 1.0)), str(VB.dget(GameDB.object_skills, j, {}).get("name", "")))
	var e := func(cle: String) -> String: return GameDB.tr_ui(cle)
	if not bool(r.get("use_mount", true)):
		_particularites.add_item(e.call("EtiquetteUtilisationMontureImpossible"))
	var ar: int = int(r.get("attack_resistance", 0))
	if ar > 0:
		_particularites.add_item(str(VB.dget(GameDB.resistances, ar, {}).get("attack_name", "")))
	var mult: float = float(_p("MultipRegeneration", "1000"))
	var infatigable: bool = bool(r.get("untiring", false))
	for d in [["regen_hp", "EtiquetteRegenerationVie", false], ["regen_energy", "EtiquetteRegenerationEnergie", true],
			["regen_magic", "EtiquetteRegenerationMagie", false], ["regen_morale", "EtiquetteRegenerationMoral", true]]:
		var v: float = float(r.get(d[0], 0.0))
		if infatigable and bool(d[2]):
			v = 0.01   # Infatigable: VitesseRegenerationEnergie / Moral = 0.01, then hidden
		if v > 0.0 and not (bool(d[2]) and infatigable):
			_particularites.add_item(e.call(d[1]) + " : " + _format_regeneration(VB.csng(v) * mult) + pcent)
	if bool(r.get("flying", false)):
		_particularites.add_item(e.call("EtiquetteVolant"))
	if not bool(r.get("speech", false)):
		_particularites.add_item(e.call("EtiquetteMuet"))
	if not bool(r.get("experience", false)):
		_particularites.add_item(e.call("EtiquettePasdExperience"))
	if int(r.get("specific_comment", 0)) > 0:
		_particularites.add_item(e.call("EtiquetteCommentairesSpecifique"))
	if int(r.get("bonus_max_resources", 0)) > 0:
		_particularites.add_item(e.call("EtiquetteTranport") + " " + str(int(r["bonus_max_resources"])) + " " + e.call("EtiquetteRessourcesSupplementaires"))
	var portee: int = int(r.get("attack_range", 0))
	if portee != int(GameDB.persos_cfg.get("attack_range", 0)):
		_particularites.add_item(bonus + str(portee) + " " + e.call("EtiquettePorteeAttaque"))
	var eff: int = int(r.get("attack_effect", 0))
	if eff != 0:
		_particularites.add_item(e.call("EtiquetteEffetAttaque") + " : " + str(VB.dget(GameDB.effects, eff, {}).get("name", "")))
	if int(r.get("armor", 0)) != 0:
		_particularites.add_item(bonus + str(int(r["armor"])) + " " + e.call("EtiquetteArmure"))
	var vitesse: int = int(r.get("speed", 0))
	var vitesse_base: int = int(GameDB.persos_cfg.get("speed", 4))
	if vitesse > vitesse_base:
		_particularites.add_item(bonus + str(vitesse - vitesse_base) + " " + e.call("EtiquetteVitesse"))
	if vitesse < vitesse_base:
		_particularites.add_item(str(vitesse - vitesse_base) + " " + e.call("EtiquetteVitesse"))
	if infatigable:
		_particularites.add_item(e.call("EtiquetteInfatiguable"))
	if bool(r.get("full_restore", false)):
		_particularites.add_item(e.call("EtiquetteRestaurationComplete"))
	if bool(r.get("kamikaze", false)):
		_particularites.add_item(e.call("EtiquetteKamikaze"))
	# The carried resources only show before each resistance that differs (as VB adds them)
	var t: String = ""
	for j in range(VB.n_res()):
		var q: float = float(VB.dget(r.get("start_resources", {}), j, 0.0))
		if q > 0.0:
			t = (t + ", " if t != "" else "") + VB.cstr(q) + " " + str(VB.res(j).get("name", "")).to_lower()
	var res: Array = r.get("resistances", [])
	for j in range(res.size()):
		var v: float = float(res[j])
		if v != GameDB.res_default:
			if t != "":
				_particularites.add_item(t)
			var nom: String = str(GameDB.resistances[j].get("full_name", ""))
			if v == GameDB.res_min:   # the minimum resistance factor is labelled "MAX"
				_particularites.add_item(nom + " : " + e.call("EtiquetteMaximumAbr").to_upper())
			elif v == GameDB.res_max:
				_particularites.add_item(nom + " : " + e.call("EtiquetteMinimumAbr").to_upper())
			else:
				_particularites.add_item(nom + " : " + ("+" if v < GameDB.res_default else "") + str(int(roundf(-(v - 1.0) * 100.0))) + e.call("EtiquettePourcent"))
	t = ""
	for o in r.get("equipment", []):
		if int(VB.of(int(o), "treasure_points", 0)) == 0:
			t = (e.call("EtiquetteEquipement") + " : " if t == "" else t + ", ") + str(VB.obj(int(o)).get("name", "")).to_lower()
	if t != "":
		_particularites.add_item(t)
	for o in r.get("treasures", []):   # Race_ObjetRace (the race's own objects)
		_capacites.add_item(str(VB.obj(int(o)).get("name", "")))


## Format(v, FormatRegeneration) with the French decimal comma
func _format_regeneration(v: float) -> String:
	var f: String = _p("FormatRegeneration", "0.00")
	var decimales: int = f.length() - f.find(".") - 1 if f.contains(".") else 0
	var s: String = ("%." + str(decimales) + "f") % v
	return s.replace(".", ",") if GameDB.lang_idx == 0 else s
