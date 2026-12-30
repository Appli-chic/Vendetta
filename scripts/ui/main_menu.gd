extends Control
## MDIFrmMain (the menu bar) + FrmParam (GameSetupPanel) and the windows
## they open. VB's FrmChargement (8 buttons and a hero creation wizard) is
## left out: FrmParam's tabs, its Nouveau personnage frame and the menus do
## the same, so the menu opens on FrmParam (as VB did with Afficher = 0).

const TITRE_APPLICATION: String = "Imperator"     # App.Title
const VERSION_APPLICATION: String = "3.0"         # App.Major & "." & App.Minor

var _composer: AppearanceComposer = AppearanceComposer.new()
var _setup_panel: GameSetupPanel
var _fond: TextureRect
var _char_creator: CharacterCreator
var _races_modal: InfoRacesWindow
var _options_modal: OptionsWindow
var _multijoueur: FenetreMultijoueur
var _help_modal: PanelContainer
var _apropos_modal: PanelContainer
var _barre: PanelContainer


func _ready() -> void:
	theme = ThemeFactory.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_ui()
	get_viewport().size_changed.connect(_choisir_fond)
	VendettaAudio.play_music_mood("Menu", false)
	if DocumentsStastistiques.afficher_au_retour:  # FrmParam, after MoteurJeu
		DocumentsStastistiques.afficher_au_retour = false
		DocumentsStastistiques.afficher(self)


## MDIForm_Unload -> MenuPartieQuitter_Click
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _setup_panel != null:
		_setup_panel.enregistrer()


func _choisir_fond() -> void:
	if _fond == null or not is_instance_valid(_fond):
		return
	var largeur: float = get_viewport_rect().size.x
	var nom: String = "Fond1600"
	for l in [640, 800, 1024, 1280]:
		if largeur <= float(l):
			nom = "Fond%d" % l
			break
	var tex: Texture2D = _composer.get_tex(nom)
	if tex == null:
		tex = _composer.get_tex("Fond1024")
	if tex != null and _fond.texture != tex:
		_fond.texture = tex


func _build_ui() -> void:
	for ch in get_children():
		ch.queue_free()

	# Backdrop of the MDI window (Fond640 ... Fond1600, the one drawn for the
	# closest screen width, as each VB resolution had its own)
	_fond = TextureRect.new()
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_fond)
	_choisir_fond()

	# FrmParam, in a scroll area for screens shorter than the form
	var defil := ScrollContainer.new()
	defil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	defil.offset_left = 14.0
	defil.offset_top = 44.0
	defil.offset_right = -14.0
	defil.offset_bottom = -14.0
	add_child(defil)
	_setup_panel = GameSetupPanel.new()
	_setup_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setup_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_setup_panel.visibility_changed.connect(func() -> void: defil.visible = _setup_panel.visible)
	_setup_panel.launch_requested.connect(_on_launch_game)
	_setup_panel.open_char_creator_requested.connect(_open_char_creator)
	_setup_panel.open_races_requested.connect(_open_races_modal)
	_setup_panel.open_options_requested.connect(_open_options_modal)
	_setup_panel.open_multiplayer_requested.connect(_open_multijoueur)
	_setup_panel.open_help_requested.connect(_open_help_modal)
	_setup_panel.quit_requested.connect(_quitter)
	_setup_panel.about_requested.connect(_open_apropos_modal)
	defil.add_child(_setup_panel)

	# MDIFrmMain menu bar
	_barre = PanelContainer.new()
	_barre.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_barre.custom_minimum_size = Vector2(0, 30)
	_barre.add_child(_setup_panel.creer_barre_menus())
	add_child(_barre)

	# FrmApparence and the other windows
	_char_creator = CharacterCreator.new()   # FrmApparence
	_char_creator.visible = false
	_char_creator.closed.connect(func() -> void:   # Form_Unload: FrmParam.Show
		_setup_panel.show()
		_setup_panel.refresh_all())
	add_child(_char_creator)
	_center_modal(_char_creator)

	_races_modal = InfoRacesWindow.new()   # FrmInfoRaces
	_races_modal.visible = false
	# LstRaces_Click: FrmParam.LstRaces.ListIndex follows
	_races_modal.race_choisie.connect(func(i: int) -> void: _setup_panel.choisir_race_nouveau(i))
	add_child(_races_modal)
	_center_modal(_races_modal)

	# The lobby: host, join; a client goes into the game when the host starts
	_multijoueur = FenetreMultijoueur.new()
	_multijoueur.visible = false
	_multijoueur.commencer_demande.connect(_commencer_multijoueur)
	add_child(_multijoueur)
	_center_modal(_multijoueur)
	if not Reseau.monde_recu.is_connected(_on_launch_game):
		Reseau.monde_recu.connect(_on_launch_game)
		Reseau.chargement_annonce.connect(_hote_charge)
		Reseau.termine.connect(func(_raison: String) -> void: _fermer_attente())

	_options_modal = OptionsWindow.new()
	_options_modal.visible = false
	_options_modal.ferme.connect(func(langue_changee: bool) -> void:
		if langue_changee:
			_build_ui()
		_fermer_options())
	add_child(_options_modal)
	_center_modal(_options_modal)

	_help_modal = _fenetre_texte(_t("MenuAideManuel", "Aide de jeu"), _lire_texte(GameDB.DONNEES_DIR + GameDB.lang_dir
		+ str(GameDB.tr_ui("CheminFichierFAQ", "\\Info_FAQ.txt")).replace("\\", "")))
	_help_modal.visible = false
	add_child(_help_modal)
	_center_modal(_help_modal)

	_apropos_modal = _construire_apropos()
	_apropos_modal.visible = false
	add_child(_apropos_modal)
	_center_modal(_apropos_modal)


static func _t(cle: String, defaut: String = "") -> String:
	return GameDB.tr_ui(cle, defaut).replace("&", "")


## MDIFrmMain.MenuPartieQuitter_Click: FrmParam unloads (and saves)
func _quitter() -> void:
	_setup_panel.enregistrer()
	VendettaAudio.stop_music()
	get_tree().quit()


## frmOptions.Form_Unload
func _fermer_options() -> void:
	_setup_panel.show()


# ================================================================ windows
func _center_modal(p: Control) -> void:
	# A dialog sits over a page full of text: the theme's 95 % panel let it
	# show through, so dialogs get an opaque background
	var fond := ThemeFactory.COL_PANEL
	fond.a = 1.0
	p.add_theme_stylebox_override("panel", ThemeFactory.make_box(fond, ThemeFactory.COL_GOLD_DIM, 2, 6, 8))
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_recenter_modal(p)


func _recenter_modal(p: Control) -> void:
	if p == null or not is_instance_valid(p):
		return
	var min_sz: Vector2 = p.get_combined_minimum_size()
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1024.0, 768.0)
	p.size = Vector2(
		minf(maxf(p.custom_minimum_size.x, min_sz.x), maxf(320.0, vp.x - 24.0)),
		minf(maxf(p.custom_minimum_size.y, min_sz.y), maxf(240.0, vp.y - 24.0))
	)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func _hide_modals() -> void:
	_char_creator.quitter()   # Form_Unload (saves, FrmParam back)
	_multijoueur.hide()
	_races_modal.hide()
	_options_modal.hide()
	_help_modal.hide()
	_apropos_modal.hide()


## FrmParam on one of its game tabs
func _open_setup(tab_idx: int) -> void:
	_hide_modals()
	_setup_panel.open_tab(tab_idx)


## CmdApparence_Click: FrmApparence.Show (its Form_Load hides FrmParam)
func _open_char_creator(_cname: String = "") -> void:
	_hide_modals()
	if _setup_panel.param.perso == null:
		return
	_setup_panel.hide()
	_char_creator.ouvrir(_setup_panel.param)
	call_deferred("_recenter_modal", _char_creator)


## MenuAideRaces (F6) / CmdInfoRace: the race FrmParam shows on its "Nouveau" tab
func _open_races_modal() -> void:
	_hide_modals()
	_races_modal.ouvrir(_setup_panel.param.onglet_personnage == 0, _setup_panel.param.race)
	call_deferred("_recenter_modal", _races_modal)


func _open_multijoueur() -> void:
	_hide_modals()
	_multijoueur.ouvrir(_setup_panel.param.nom)
	call_deferred("_recenter_modal", _multijoueur)


## The host starts: the setup screen's game, with the friends' heroes in the
## host's team
func _commencer_multijoueur() -> void:
	var heros: Dictionary = SaveManager.load_character(_setup_panel.param.nom)
	GameConfig.heros_reseau = Reseau.heros_invites(int(heros.get("equipe", 0)))
	_setup_panel._commencer()


func _open_options_modal() -> void:
	_hide_modals()
	_options_modal.ouvrir()  # frmOptions.Form_Load
	_recenter_modal(_options_modal)
	call_deferred("_recenter_modal", _options_modal)


## MenuAideManuel: Editer_Texte of Info_FAQ.txt
func _open_help_modal() -> void:
	_hide_modals()
	_help_modal.show()
	call_deferred("_recenter_modal", _help_modal)


## MenuAideAPropos: FrmAPropos2
func _open_apropos_modal() -> void:
	_hide_modals()
	_apropos_modal.show()
	call_deferred("_recenter_modal", _apropos_modal)


static func _lire_texte(chemin: String) -> String:
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		return ""
	var o: PackedByteArray = f.get_buffer(f.get_length())
	return o.get_string_from_utf8() if GameSimulation._utf8_valide(o) else ParamPartie._latin1(o)


## Editer_Texte opened Notepad on the file
func _fenetre_texte(titre: String, texte: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(680, 480)
	var v := VBoxContainer.new()
	p.add_child(v)
	var haut := HBoxContainer.new()
	v.add_child(haut)
	var l := Label.new()
	l.text = titre
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	haut.add_child(l)
	var x := Button.new()
	x.text = "✕"
	x.pressed.connect(p.hide)
	haut.add_child(x)
	var t := TextEdit.new()
	t.text = texte
	t.editable = false
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(t)
	return p


## FrmAPropos2.Form_Load
func _construire_apropos() -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(640, 460)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var titre := Label.new()
	titre.text = GameDB.tr_ui("EtiquetteNomFenetre", "À propos de ") + TITRE_APPLICATION
	titre.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	v.add_child(titre)
	var version := Label.new()
	version.text = GameDB.tr_ui("EtiquetteNomVersion", "Version ") + VERSION_APPLICATION
	v.add_child(version)
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for d in [[GameDB.tr_ui("EtiquetteRealisation"), "varaxor@free.fr"], [GameDB.tr_ui("EtiquetteWebMaster"), "sharlaut@netcourrier.com"]]:
		var e := Label.new()
		e.text = str(d[0])
		g.add_child(e)
		var lien := LinkButton.new()   # LblMail_Click: LienEmail & address
		lien.text = str(d[1])
		lien.uri = GameDB.tr_ui("LienEmail", "Mailto:") + str(d[1])
		g.add_child(lien)
	var decouvrez := Label.new()
	decouvrez.text = GameDB.tr_ui("EtiquetteDecouvrez")
	decouvrez.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	decouvrez.custom_minimum_size = Vector2(600, 0)
	v.add_child(decouvrez)
	var site := LinkButton.new()   # LblSiteWeb_Click
	site.text = "http://franck.leveque2.free.fr/Vendetta"
	site.uri = site.text
	v.add_child(site)
	var listes := HBoxContainer.new()
	listes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(listes)
	var equipe := ItemList.new()   # LstEquipe
	var artistes := ItemList.new()   # LstArtistes
	for l in [equipe, artistes]:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(0, 180)
		listes.add_child(l)
	for t in [GameDB.tr_ui("EtiquetteConception"), "- Sylvain Harlaut", "", GameDB.tr_ui("EtiquetteProgrammation"),
			"- Sylvain Harlaut", "- Leveque Franck", "- Vincent Fleury", "- Proger", "",
			GameDB.tr_ui("EtiquetteProgrammationSiteInternet"), "- Leveque Franck", "", GameDB.tr_ui("EtiquetteBetaTesteurs"),
			"- Mad Martigan", "- Mastergame", "- Galadrhim", "- El Diablo", "- Thug Seb", "- Matt 050", "- Tailss",
			"- Poorlittle boy", "- Ibnul", "- VictorVVV", "", GameDB.tr_ui("EtiquetteRemerciements"),
			"- Fab", "- Yoha", "- Robin", "- Vampilou"]:
		equipe.add_item(t)
	for t in [GameDB.tr_ui("EtiquetteGraphismes"), "- Sylvain Harlaut", "- Ibnul", "- rpg maker 2000, 2003 et XP",
			"- ASCII Corporation", "- Yoji Ojima", "- www.skytowergames.com", "- http://alex.ombra.net", "- Don Miguel",
			"- Grand Dragon", "- Lasse Kongo", "- Arc", "- Roman", "- DarmaX", "- Swordman Richy", "- Kimi sae ireba",
			"- Infamous Joe", "- Luke Galli", "- Silicon Hero", "- S.OTT", "- Yanbetari", "- PPAO", "- Summoner",
			"- Cam'ron", "- FFVII Guru", "- Nanny", "- Izlude", "- Oz", "- Drive By", "- Sac", "- DSK", "- Estebest",
			"- LasseCongo83", "- Dark Phoenix", "- Lasse Congo", "- Guajino", "- ^Loco^", "- Bleeding Halo", "- Weeby",
			"- Suertermann", "- Rowain", "- Syxtem", "- Log", "- 2Beers", "- MED", "- Maggedon", "- Mack & Blue",
			"- Nallyamp", "- Gormash", "- Heimdall", "- The Brave", "- Tantalus", "- Wayfarer Mage", "- Dani",
			"- Gost Clown", "- SeglaWolf", "- DarkMatter50", "- Drakul", "- Daiou", "- Star Ocen Zero", "- Vyse",
			"- Viper", "", GameDB.tr_ui("EtiquetteMusiquesEtSons"), "- rpg maker 2000, 2003 et XP", "- ASCII Corporation"]:
		artistes.add_item(t)
	var avertissement := Label.new()
	avertissement.text = GameDB.tr_ui("EtiquetteAvertissement")
	avertissement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	avertissement.custom_minimum_size = Vector2(600, 0)
	v.add_child(avertissement)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(bas)
	var lisez := Button.new()   # CmdLisezMoi_Click: Editer_Texte of Info_Lisez moi.txt
	lisez.text = _t("BoutonLisezMoi", "Lisez moi")
	lisez.pressed.connect(func() -> void:
		var f := _fenetre_texte(lisez.text, _lire_texte(GameDB.DONNEES_DIR + GameDB.lang_dir
			+ str(GameDB.tr_ui("CheminFichierLisezMoi", "\\Info_Lisez moi.txt")).replace("\\", "")))
		f.visibility_changed.connect(func() -> void:
			if not f.visible:
				f.queue_free())
		add_child(f)
		_center_modal(f))
	bas.add_child(lisez)
	var ok := Button.new()
	ok.text = _t("BoutonOK", "OK")
	ok.pressed.connect(p.hide)
	bas.add_child(ok)
	return p


## A friend, while the host prepares the game: the same loading screen, whose
## bar goes on in the game scene with this computer's own part
var _attente: CanvasLayer
var _ecran_attente: EcranChargement

func _hote_charge(p: float) -> void:
	if _attente == null:
		VendettaAudio.stop_music()
		_attente = CanvasLayer.new()
		_attente.layer = 20
		add_child(_attente)
		_ecran_attente = EcranChargement.new()
		Chargement.habiller(_ecran_attente)
		_attente.add_child(_ecran_attente)
		_ecran_attente.message = ("%s is preparing the game..." if GameDB.lang_idx == 1 else "%s prépare la partie...") % (Reseau.noms[0] if not Reseau.noms.is_empty() else "?")
	_ecran_attente.progression = p * 0.6   # PART_HOTE of the game scene


func _fermer_attente() -> void:
	if _attente != null:
		_attente.queue_free()
		_attente = null
		Chargement.oublier_image()
		VendettaAudio.play_music_mood("Menu", false)


func _on_launch_game() -> void:
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")
