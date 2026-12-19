class_name OptionsWindow
extends PanelContainer
## frmOptions: a tree of 12 frames (TreeViewOptions), the VB controls with
## their Fenetre_Options.ini captions, OK / Annuler. The values come from
## OptionsJeu (Form_Load) and are written back by OptionsJeu.appliquer
## (cmdOK_Click); "Redémarrez le jeu..." appears after the same clicks as VB.

signal ferme(langue_changee: bool)

const CADRES: Array[String] = ["Jeu", "Regles", "Affichage", "Interface", "Informations", "Personnages",
	"Terrain", "Sons", "Cartes", "Reseau", "Sauvegardes", "Stastistiques"]

var _valeurs: Dictionary = {}
var _controles: Dictionary = {}     # VB control name -> Control
var _cadres: Array[Control] = []
var _arbre: Tree
var _notes: Array[Label] = []       # Label6, Label7, Label8 (EtiquetteNotes1..3)
var _redemarrer: Label
var _langue_initiale: int = 0
var _pile: MarginContainer    # holds the frames; its height is the window's
var _zone_notes: VBoxContainer   # notes + restart warning, as tall as their tallest set
var _cadre_choisi: int = 0
var _ini: VendettaIni   # Fenetre_Options.ini of the current language

## Width of the frame column; every control wraps or clips inside it
const LARGEUR_CADRE: float = 500.0
const HAUTEUR_CADRE_MIN: float = 340.0


## A caption of Fenetre_Options.ini. Read from that file first: GameDB.tr_ui
## merges every form's file, where keys such as EtiquetteNomFenetre clash
## (Fenetre_APropos.ini, read last, made this window "À propos de").
func _t(cle: String, defaut: String = "") -> String:
	var texte: String = _ini.get_str("Fenetre_Options", cle, "") if _ini != null else ""
	if texte.is_empty():
		texte = GameDB.tr_ui(cle, defaut)
	# VB accelerators ("Accéder aux &bruitages") are not shown
	return texte.replace("&", "").replace("\n", " ")


## Captions of the controls the port adds (no Fenetre_Options.ini key)
static func _tl(fr: String, en: String) -> String:
	return en if GameDB.lang_idx == 1 else fr


func _ready() -> void:
	custom_minimum_size = Vector2(720, 0)


## Form_Load (each time the window opens)
func ouvrir() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_controles.clear()
	_cadres.clear()
	_notes.clear()
	_ini = SaveManager.lire_ini(GameDB.lang_dir + "Fenetre_Options.ini")
	_valeurs = OptionsJeu.charger()
	_langue_initiale = int(_valeurs["ComboLangues"])
	_construire()
	_selectionner(0)
	show()
	_ajuster_hauteur()


## Gives the window one size whatever the frame shown or the clicks: the
## frame area as wide and tall as the largest frame (Interface has 15
## options, within the screen, so no frame scrolls when there is room), and
## the notes area as tall as its tallest set (Terrain's two notes or
## Personnages' one, plus the restart warning). Everything is measured laid
## out at its real width (wrapped captions), shown at once for two frames
## while the window is transparent.
func _ajuster_hauteur() -> void:
	if not is_inside_tree() or _pile == null:
		return
	modulate.a = 0.0
	custom_minimum_size = Vector2(720, 0)
	for c in _cadres:
		c.get_parent().visible = true
	for n in _notes:
		n.visible = true
	var redemarrer_vu: bool = _redemarrer.visible
	_redemarrer.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_pile):
		return
	var haut: float = 0.0
	var large: float = LARGEUR_CADRE
	for c in _cadres:
		var m: Vector2 = c.get_combined_minimum_size()
		haut = maxf(haut, m.y)
		large = maxf(large, m.x)
	var sep: float = float(_zone_notes.get_theme_constant("separation"))
	var hn: Array[float] = []
	for n in _notes:
		hn.append(n.get_combined_minimum_size().y)
	_zone_notes.custom_minimum_size.y = maxf(hn[0] + sep + hn[2], hn[1]) + sep + _redemarrer.get_combined_minimum_size().y
	_redemarrer.visible = redemarrer_vu
	var reste: float = get_viewport_rect().size.y - (size.y - _pile.size.y) - 24.0
	_pile.custom_minimum_size = Vector2(large, clampf(haut + 4.0, HAUTEUR_CADRE_MIN, maxf(HAUTEUR_CADRE_MIN, reste)))
	_selectionner(_cadre_choisi)
	await get_tree().process_frame
	if not is_instance_valid(_pile):
		return
	custom_minimum_size = get_combined_minimum_size()   # frozen: no frame or note changes it
	size = custom_minimum_size
	position = ((get_parent_area_size() - size) * 0.5).round()
	modulate.a = 1.0


func _construire() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var titre := Label.new()
	titre.text = _t("EtiquetteNomFenetre", "Options")
	titre.add_theme_font_size_override("font_size", 18)
	v.add_child(titre)
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)

	_arbre = Tree.new()
	_arbre.custom_minimum_size = Vector2(190, 0)
	_arbre.hide_root = true
	h.add_child(_arbre)
	# Nodes added in CADRES order, then re-parented as in Form_Load
	var racine: TreeItem = _arbre.create_item()
	var items: Dictionary = {}
	var parents: Dictionary = {"Terrain": "Affichage", "Personnages": "Affichage", "Informations": "Affichage",
		"Interface": "Affichage", "Reseau": "Jeu", "Cartes": "Jeu", "Sons": "Jeu", "Affichage": "Jeu", "Regles": "Jeu"}
	for nom in ["Jeu", "Sauvegardes", "Stastistiques"]:
		items[nom] = _arbre.create_item(racine)
	for nom in ["Reseau", "Cartes", "Sons", "Affichage", "Regles"]:
		items[nom] = _arbre.create_item(items[parents[nom]])
	for nom in ["Terrain", "Personnages", "Informations", "Interface"]:
		items[nom] = _arbre.create_item(items[parents[nom]])
	for nom in items.keys():
		var it: TreeItem = items[nom]
		it.set_text(0, _t("Bande" + nom, nom))
		it.set_metadata(0, CADRES.find(nom))
	_arbre.item_selected.connect(func() -> void:
		_selectionner(int(_arbre.get_selected().get_metadata(0))))

	var droite := VBoxContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(droite)
	# A container (not a bare Control): the shown frame's minimum size is the
	# window's, so no control can stick out of it
	var pile := MarginContainer.new()
	pile.custom_minimum_size = Vector2(LARGEUR_CADRE, HAUTEUR_CADRE_MIN)
	pile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	droite.add_child(pile)
	_pile = pile
	for i in range(CADRES.size()):
		# One frame (Frame(i)); scrolls if its controls are taller than the window
		var defil := ScrollContainer.new()
		defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pile.add_child(defil)
		var cadre := VBoxContainer.new()
		cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		defil.add_child(cadre)
		var lt := Label.new()
		lt.text = _t("Bande" + CADRES[i], CADRES[i])
		lt.add_theme_font_size_override("font_size", 15)
		cadre.add_child(lt)
		_cadres.append(cadre)
	_remplir_cadres()
	_zone_notes = VBoxContainer.new()
	droite.add_child(_zone_notes)
	for k in range(1, 4):
		var n := Label.new()
		n.text = _t("EtiquetteNotes%d" % k)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size = Vector2(LARGEUR_CADRE, 0)
		n.add_theme_font_size_override("font_size", 11)
		_zone_notes.add_child(n)
		_notes.append(n)
	_redemarrer = Label.new()
	_redemarrer.text = _t("EtiquetteAvertissementRedemarrer")
	_redemarrer.add_theme_color_override("font_color", Color(0.85, 0.1, 0.1))
	_redemarrer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_redemarrer.custom_minimum_size = Vector2(LARGEUR_CADRE, 0)
	_redemarrer.visible = false
	_zone_notes.add_child(_redemarrer)

	var boutons := HBoxContainer.new()
	boutons.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(boutons)
	var ok := Button.new()
	ok.text = _t("BoutonOK", "OK")
	ok.pressed.connect(_ok)
	boutons.add_child(ok)
	var annuler := Button.new()
	annuler.text = _t("BoutonAnnuler", "Annuler")
	annuler.pressed.connect(func() -> void:
		hide()
		ferme.emit(false))
	boutons.add_child(annuler)
	items["Jeu"].select(0)


## TreeViewOptions_NodeClick: one frame, and the notes of that frame
func _selectionner(j: int) -> void:
	_cadre_choisi = j
	for i in range(_cadres.size()):
		_cadres[i].get_parent().visible = i == j
	if _notes.size() < 3:
		return
	_notes[0].visible = CADRES[j] in ["Jeu", "Regles", "Affichage", "Terrain", "Sons", "Reseau"]
	_notes[1].visible = CADRES[j] == "Personnages"
	_notes[2].visible = CADRES[j] == "Terrain"


# ------------------------------------------------------------ controls
func _case(cadre: int, nom: String, legende: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = legende
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.button_pressed = bool(_valeurs.get(nom, false))
	c.toggled.connect(func(b: bool) -> void:
		_valeurs[nom] = b
		_apres_clic(nom))
	_cadres[cadre].add_child(c)
	_controles[nom] = c
	return c


func _curseur(cadre: int, nom: String, legende: String, mini: int, maxi: int, affichage: Callable) -> HSlider:
	var ligne := HBoxContainer.new()
	ligne.add_child(_legende(legende))
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi
	s.step = 1
	s.value = clampi(int(_valeurs.get(nom, mini)), mini, maxi)
	s.custom_minimum_size = Vector2(160, 0)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(s)
	var val := Label.new()
	val.text = affichage.call(int(s.value))
	val.custom_minimum_size = Vector2(64, 0)
	ligne.add_child(val)
	s.value_changed.connect(func(x: float) -> void:
		_valeurs[nom] = int(x)
		val.text = affichage.call(int(x)))
	_cadres[cadre].add_child(ligne)
	_controles[nom] = ligne
	return s


func _liste(cadre: int, nom: String, legende: String, choix: Array) -> OptionButton:
	var ligne := HBoxContainer.new()
	ligne.add_child(_legende(legende))
	var o := OptionButton.new()
	# long choices ("DirectMusic.   (Rapide, ne lit que les MIDI)") are cut
	# in the button and shown whole in its list
	o.clip_text = true
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.custom_minimum_size = Vector2(160, 0)
	for c in choix:
		o.add_item(str(c))
	var i: int = int(_valeurs.get(nom, 0))
	if i >= 0 and i < choix.size():
		o.select(i)
	o.item_selected.connect(func(x: int) -> void:
		_valeurs[nom] = x
		_apres_clic(nom))
	ligne.add_child(o)
	_cadres[cadre].add_child(ligne)
	return o


## The caption left of a slider or a list: a fixed column, wrapped if longer
func _legende(texte: String) -> Label:
	var l := Label.new()
	l.text = texte
	l.custom_minimum_size = Vector2(170, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _bouton(cadre: int, legende: String, action: Callable) -> void:
	var b := Button.new()
	b.text = legende
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	_cadres[cadre].add_child(b)


func _remplir_cadres() -> void:
	var jeu: VendettaIni = SaveManager.lire_ini("Jeu.ini")
	# 0 Jeu
	_curseur(0, "SliderVitesse", "Vitesse :", jeu.get_int("Jeu", "VitesseMin", 5), jeu.get_int("Jeu", "VitesseMax", 30), func(x: int) -> String: return str(x))
	# FPSMax (60) was the VB timer's ceiling; the port can go to any refresh rate
	var fps_max: int = maxi(jeu.get_int("Jeu", "FPSMax", 60), maxi(360, ceili(DisplaySettings.refresh_rate())))
	_curseur(0, "SliderFPS", _tl("FPS max :", "Max FPS:"), jeu.get_int("Jeu", "FPSMin", 5), fps_max, func(x: int) -> String: return str(x))
	_case(0, "CheckAffichageRapide", _tl("FPS illimités", "Unlimited FPS"))
	var langues: VendettaIni = SaveManager.lire_ini("Langues.ini")
	var noms: Array = []
	for i in range(1, langues.get_int("Langues", "NombreLangues", 2) + 1):
		noms.append(langues.get_str("Langue_%d" % i, "Nom", ""))
	_liste(0, "ComboLangues", _t("EtiquetteLangue", "Langue :"), noms)
	# 1 Regles
	_curseur(1, "SliderRegle0", _t("EtiquetteRegle1"), 0, 20, func(x: int) -> String: return str(x * 10) + " " + _t("EtiquettePourcent", "%"))
	_case(1, "CheckRegles1", _t("EtiquetteRegle2"))
	_case(1, "CheckAfficherProjectiles", _t("EtiquettePersonnagesProjectiles"))
	# 2 Affichage: the resolution is what the game renders; full screen
	# stretches it to the whole screen. Applied at once (VB asked for a restart).
	var ecran: Vector2i = DisplaySettings.screen_size()
	if SaveManager.fenetre_integree():
		var note := Label.new()
		note.text = _tl("Le jeu tourne dans l'onglet Jeu de l'éditeur Godot : le plein écran et la taille de la fenêtre n'y changent rien. Désactivez « Intégrer le jeu à la prochaine exécution » dans l'onglet Jeu, ou lancez le jeu hors de l'éditeur.",
			"The game runs in the Godot editor's Game tab: full screen and window size have no effect there. Turn off \"Embed Game on Next Play\" in the Game tab, or run the game outside the editor.")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(LARGEUR_CADRE - 20.0, 0)
		note.add_theme_color_override("font_color", Color(0.95, 0.45, 0.2))
		_cadres[2].add_child(note)
	_case(2, "CheckModeFenetre", _tl("Plein écran", "Full screen"))
	var res: Array = []
	for r in OptionsJeu.resolutions():
		if r == Vector2i.ZERO:
			res.append(_tl("Automatique", "Automatic"))
		elif r == ecran:
			res.append("%d * %d (%s)" % [r.x, r.y, _tl("écran", "screen")])
		else:
			res.append("%d * %d" % [r.x, r.y])
	_liste(2, "ComboResolution", _tl("Résolution :", "Resolution:"), res)
	# Automatique: grows with the screen height (x1.5 at 1080p, x2 at 1440p);
	# a whole factor keeps every pixel square
	var echelles: Array = [_tl("Automatique (selon l'écran)", "Automatic (follows the screen)")]
	for e in range(1, DisplaySettings.max_scale(ecran) + 1):
		echelles.append("x%d" % e)
	_controles["ComboEchelleInterface"] = _liste(2, "ComboEchelleInterface", _tl("Taille de l'interface :", "Interface size:"), echelles)
	_case(2, "CheckVSync", _tl("Synchronisation verticale (limite les FPS à l'écran)", "Vertical sync (caps FPS to the screen)"))
	_case(2, "CheckOptimiserAffichage", _t("EtiquetteOptimiserAffichage"))
	_case(2, "CheckMouvementsFluides", _tl("Mouvements fluides entre les tours de jeu", "Smooth movement between game ticks"))
	_case(2, "CheckEffetsGraphiques", _tl("Effets graphiques (ombres, lueurs des sorts, impacts)", "Graphic effects (shadows, spell glow, hit flashes)"))
	# 3 Interface
	for d in [["CheckAfficherMessageModeAuto", "EtiquetteInterfaceModeAuto"], ["CheckAfficherInfosBulles", "EtiquetteInterfaceInfoBulles"],
			["CheckAfficherFPS", "EtiquetteInterfaceFPS"], ["CheckAfficherAction", "EtiquetteInterfaceActions"],
			["CheckAfficherInfoBulleTerrain", "EtiquetteInterfaceInfobullesTerrain"], ["CheckAfficherBarresStatut", "EtiquetteInterfaceStatuts"],
			["CheckAfficherBoutonsInfos", "EtiquetteInterfaceBoutonsInfos"], ["CheckAfficherBoutonsDeplacement", "EtiquetteInterfaceBoutonsDeplacement"],
			["CheckMasquerAutoBoutonsDeplacement", "EtiquetteInterfaceBoutonsDeplacementGlisser"],
			["CheckAfficherBoutonsConstruire", "EtiquetteInterfaceBoutonsConstruction"],
			["CheckMasquerAutoBoutonsConstruire", "EtiquetteInterfaceBoutonsConstructionGlisser"],
			["CheckAfficherStastistiques", "EtiquetteInterfaceInfosFiefs"], ["CheckAfficherEffetsTemporaires", "EtiquetteInterfaceEffetsTemporaires"],
			["CheckAfficherRaccourciObjets", "EtiquetteInterfaceRaccourcisObjets"], ["CheckAfficherEpoques", "EtiquetteInterfaceChangementEpoque"]]:
		_case(3, d[0], _t(d[1]))
	# 4 Informations
	_case(4, "CheckMessagesAfficher", _t("EtiquetteAfficherInformations"))
	var details := Label.new()
	details.text = _t("BandeDetailsInformations")
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cadres[4].add_child(details)
	_case(4, "CheckMessagesAfficherConseil", _t("EtiquetteInformationsConseil"))
	_bouton(4, _t("BoutonInformationsConseil"), _consulter_conseils)
	for d in [["CheckMessagesAfficherVie", "EtiquetteInformationsVie"], ["CheckMessagesAfficherBestiaire", "EtiquetteInformationsCombat"],
			["CheckMessagesAfficherArgent", "EtiquetteInformationsArgent"], ["CheckMessagesAfficherRessources", "EtiquetteInformationsRessources"],
			["CheckMessagesAfficherObjets", "EtiquetteInformationsObjets"], ["CheckMessagesAfficherSoldats", "EtiquetteInformationsSoldats"],
			["CheckMessagesAfficherExperience", "EtiquetteInformationsNiveaux"], ["CheckMessagesAfficherEmpereur", "EtiquetteInformationsEmpereur"]]:
		_case(4, d[0], _t(d[1]))
	# 5 Personnages
	_liste(5, "ComboPathfinding", _t("EtiquettePathfinding1"), [_t("OptionPathfinding1"), _t("OptionPathfinding2"), _t("OptionPathfinding3")])
	var pf := Label.new()
	pf.text = _t("EtiquettePathfinding2")
	pf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cadres[5].add_child(pf)
	_case(5, "CheckAfficherDegats", _t("EtiquettePersonnagesDegats"))
	_case(5, "CheckAfficherFantomes0", _t("EtiquettePersonnagesFantomes1"))
	_case(5, "CheckAfficherFantomes1", _t("EtiquettePersonnagesFantomes2"))
	_case(5, "CheckAfficherCommentaires", _t("EtiquettePersonnagesCommentaires"))
	var iv: Vector3 = OptionsJeu.intervalle_commentaires()
	_curseur(5, "SliderDureeCommentaires", _t("EtiquettePersonnagesCommentairesDuree"), VB.clng(iv.x / iv.z), VB.clng(iv.y / iv.z),
		func(x: int) -> String: return "%.2f %s" % [float(x) * iv.z, _t("EtiquettePersonnagesCommentairesTemps", "s")])
	# 6 Terrain
	_case(6, "CheckTerrainAnime", _t("EtiquetteTerrainAnimation"))
	_case(6, "CheckAfficherTemps", _t("EtiquetteAfficherTemps"))
	# 7 Sons
	_case(7, "CheckJouerBruitages", _t("EtiquetteBruitages"))
	_bouton(7, _t("BoutonBruitages"), func() -> void: _ouvrir_dossier("res://assets/sounds"))
	_case(7, "CheckJouerMusiques", _t("EtiquetteMusiques"))
	_bouton(7, _t("BoutonMusiques"), func() -> void: _ouvrir_dossier("res://assets/music"))
	_liste(7, "OptionLecteurMusique1", _t("BandeLecteurMusique"), [_t("OptionWMP"), _t("OptionDM")])
	# 8 Cartes
	_case(8, "CheckCreerFichierInformations", _t("EtiquetteCreerFichierInformations"))
	_bouton(8, _t("BoutonCartes"), func() -> void: _ouvrir_dossier("res://data/cartes"))
	# 9 Reseau
	_case(9, "CheckReseauActif", _t("EtiquetteReseauActif"))
	_case(9, "CheckOuverturePort", _t("EtiquetteOuverturePort"))
	var url := HBoxContainer.new()
	url.add_child(_legende(_t("EtiquetteURL_Serveur")))
	var txt := LineEdit.new()
	txt.text = str(_valeurs.get("TxtURL_Serveur", ""))
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.text_changed.connect(func(t: String) -> void: _valeurs["TxtURL_Serveur"] = t)
	url.add_child(txt)
	_cadres[9].add_child(url)
	# 10 Sauvegardes
	_case(10, "CheckSAVPersoPeriodique", _t("EtiquetteSauvegardePersonnage"))
	_case(10, "CheckSavMondeEnQuittant", _t("EtiquetteSauvegardePartie"))
	_case(10, "CheckSavImageEnQuittant", _t("EtiquetteSauvegardeImagePartie"))
	# 11 Stastistiques
	_case(11, "CheckEnregistrerStastistiques", _t("EtiquetteEnregistrerStastistiques"))
	_case(11, "CheckAfficherStastistiquesEnQuittant", _t("EtiquetteAfficherStastistiques"))
	var docs: VendettaIni = SaveManager.lire_ini("Documents.ini")
	_liste(11, "ComboNavigateurWeb", _t("EtiquetteNavigateurWeb"), [docs.get_str("Documents", "LogicielIExplorer", "IExplorer"), docs.get_str("Documents", "LogicielFireFox", "FireFox")])
	_bouton(11, _t("BoutonConsulterStastistiques"), func() -> void: DocumentsStastistiques.afficher(self))
	for nom in ["CheckAffichageRapide", "ComboResolution", "CheckMessagesAfficher", "CheckAfficherFantomes0", "CheckEnregistrerStastistiques"]:
		_etats_dependants(nom)


## The *_Click handlers: enabled states, and the restart warning
func _apres_clic(nom: String) -> void:
	_etats_dependants(nom)
	if nom in OptionsJeu.REDEMARRER:
		_redemarrer.visible = true


func _etats_dependants(nom: String) -> void:
	match nom:
		"CheckAffichageRapide":
			if _controles.has("SliderFPS"):
				_controles["SliderFPS"].visible = not bool(_valeurs["CheckAffichageRapide"])
		"ComboResolution":
			pass   # the interface size applies to every resolution
		"CheckMessagesAfficher":
			for k in ["CheckMessagesAfficherConseil", "CheckMessagesAfficherVie", "CheckMessagesAfficherBestiaire",
					"CheckMessagesAfficherArgent", "CheckMessagesAfficherObjets", "CheckMessagesAfficherRessources",
					"CheckMessagesAfficherSoldats", "CheckMessagesAfficherExperience", "CheckMessagesAfficherEmpereur"]:
				if _controles.has(k):
					(_controles[k] as CheckBox).disabled = not bool(_valeurs["CheckMessagesAfficher"])
		"CheckAfficherFantomes0":
			if _controles.has("CheckAfficherFantomes1"):
				(_controles["CheckAfficherFantomes1"] as CheckBox).disabled = not bool(_valeurs["CheckAfficherFantomes0"])
		"CheckEnregistrerStastistiques":
			var c: CheckBox = _controles.get("CheckAfficherStastistiquesEnQuittant")
			if c != null:
				c.disabled = not bool(_valeurs["CheckEnregistrerStastistiques"])
				if c.disabled:
					c.button_pressed = false


func _ok() -> void:
	OptionsJeu.appliquer(_valeurs)
	hide()
	ferme.emit(int(_valeurs["ComboLangues"]) != _langue_initiale)


## CmdConseils_Click (Editer_Texte): the tips file, read-only here
func _consulter_conseils() -> void:
	var f := FileAccess.open(GameDB.DONNEES_DIR + GameDB.lang_dir + "Info_Conseils.txt", FileAccess.READ)
	var d := AcceptDialog.new()
	d.title = _t("BoutonInformationsConseil")
	var t := TextEdit.new()
	t.editable = false
	t.text = f.get_as_text() if f != null else ""
	t.custom_minimum_size = Vector2(620, 420)
	d.add_child(t)
	add_child(d)
	d.popup_centered()


## Editer_Repertoire
func _ouvrir_dossier(chemin: String) -> void:
	var global: String = ProjectSettings.globalize_path(chemin) if chemin.begins_with("res://") or chemin.begins_with("user://") else chemin
	DirAccess.make_dir_recursive_absolute(global)
	OS.shell_open(global)
