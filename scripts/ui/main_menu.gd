extends Control
## MDIFrmMain (the menu bar) + FrmChargement (the 8 buttons and the hero
## creation wizard) + FrmParam (GameSetupPanel) and the windows they open.

const FICHIER_MENU: String = "Fenetre_Menu.ini"   # Langues.Dossier & FichierFenetreINI
const SECTION_MENU: String = "Fenetre_Menu"
const TITRE_APPLICATION: String = "Imperator"     # App.Title
const VERSION_APPLICATION: String = "3.0"         # App.Major & "." & App.Minor

# FrmChargement stays loaded for the whole session in VB: its wizard memory
# outlives the scene reloads between two games.
static var _txt_nom: String = ""        # TxtNom (kept from one creation to the next)
static var _nom_change: bool = false    # NomChange
static var _wiz_race: int = -1          # LstRaces.ListIndex (-1: list not filled yet)
static var _apres_partie: bool = false  # CmdCommencer_Click ends with "Load Me": FrmParam shows

var _composer: AppearanceComposer = AppearanceComposer.new()
var _setup_panel: GameSetupPanel
var _fond: TextureRect
var _char_creator: CharacterCreator
var _races_modal: InfoRacesWindow
var _options_modal: OptionsWindow
var _help_modal: PanelContainer
var _apropos_modal: PanelContainer
var _barre: PanelContainer

# FrmChargement
var _chargement_frame: Control
var _carte: Control
var _afficher: bool = true              # Afficher (Fenetre_Menu.ini)
var _etape: int = 0                     # EtapeCreationPersonnage
var _wiz_feminin: bool = false          # OptionSexe(1)
var _wiz_description: bool = false      # LblDescription.Visible (ImgPortrait otherwise)
var _wiz_erreur: Label                  # LblErreurNom
var _wiz_suivant: Button                # CmdEtape(1)


func _ready() -> void:
	theme = ThemeFactory.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_afficher = afficher_chargement()   # FrmChargement.Form_Load
	_build_ui()
	get_viewport().size_changed.connect(_choisir_fond)
	VendettaAudio.play_music_mood("Menu", false)
	if _apres_partie:
		_apres_partie = false
		_chargement_frame.hide()
		_setup_panel.show()
	else:
		_rafraichir_boutons()
	if DocumentsStastistiques.afficher_au_retour:  # FrmParam, after MoteurJeu
		DocumentsStastistiques.afficher_au_retour = false
		DocumentsStastistiques.afficher(self)


## MDIForm_Unload -> MenuPartieQuitter_Click
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _setup_panel != null:
		_setup_panel.enregistrer()


## FrmChargement.Afficher as Form_Load reads it ("0": FrmParam opens at once)
static func afficher_chargement() -> bool:
	return SaveManager.lire_ini(GameDB.lang_dir + FICHIER_MENU).get_int(SECTION_MENU, "Afficher", 0) != 0


## FrmChargement.Afficher, written back by Form_Unload as -CDbl(Afficher)
func _definir_afficher(valeur: bool) -> void:
	_afficher = valeur
	SaveManager.definir_option_ini(GameDB.lang_dir + FICHIER_MENU, SECTION_MENU, "Afficher", "1" if valeur else "0")
	SaveManager.save_settings()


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

	# FrmChargement (Chargement.png centred in the dark MDI workspace)
	_chargement_frame = Control.new()
	_chargement_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_chargement_frame)
	var mdi_black := ColorRect.new()
	mdi_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mdi_black.color = Color(0.0, 0.0, 0.0, 0.92)
	_chargement_frame.add_child(mdi_black)
	var ch_center := CenterContainer.new()
	ch_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chargement_frame.add_child(ch_center)
	_carte = Control.new()
	_carte.custom_minimum_size = Vector2(640, 640)
	_carte.size = Vector2(640, 640)
	ch_center.add_child(_carte)
	var ch_bg := TextureRect.new()
	ch_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ch_bg.texture = _composer.get_tex("Chargement")
	_carte.add_child(ch_bg)

	# FrmParam, in a scroll area for screens shorter than the form
	var defil := ScrollContainer.new()
	defil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	defil.offset_left = 14.0
	defil.offset_top = 44.0
	defil.offset_right = -14.0
	defil.offset_bottom = -14.0
	defil.visible = false
	add_child(defil)
	_setup_panel = GameSetupPanel.new()
	_setup_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setup_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_setup_panel.visible = false
	_setup_panel.visibility_changed.connect(func() -> void: defil.visible = _setup_panel.visible)
	_setup_panel.launch_requested.connect(_on_launch_game)
	_setup_panel.closed.connect(_show_chargement)
	_setup_panel.open_char_creator_requested.connect(_open_char_creator)
	_setup_panel.open_races_requested.connect(_open_races_modal)
	_setup_panel.open_options_requested.connect(_open_options_modal)
	_setup_panel.open_help_requested.connect(_open_help_modal)
	_setup_panel.quit_requested.connect(_quitter)
	_setup_panel.about_requested.connect(_open_apropos_modal)
	defil.add_child(_setup_panel)

	# MDIFrmMain menu bar, over both forms
	_barre = PanelContainer.new()
	_barre.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_barre.custom_minimum_size = Vector2(0, 30)
	_barre.add_child(_setup_panel.creer_barre_menus())
	add_child(_barre)

	_construire_chargement()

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


# ================================================================ FrmChargement
## Rafraichir_Boutons: the 8 buttons, or FrmParam when Afficher is off
func _rafraichir_boutons() -> void:
	_construire_chargement()
	if not _afficher:
		_chargement_frame.hide()
		_setup_panel.show()


func _rebuild_chargement() -> void:
	_construire_chargement()


## The 8 CmdChoix buttons; during the wizard CmdChoix(0) stays greyed, 1..6
## are hidden and CmdChoix(7) cancels the creation.
func _construire_chargement() -> void:
	for c in _carte.get_children():
		if c is TextureRect:
			continue
		_carte.remove_child(c)
		c.queue_free()
	var pile := VBoxContainer.new()
	pile.position = Vector2(184, 150)
	pile.size = Vector2(272, 400)
	pile.add_theme_constant_override("separation", 6)
	_carte.add_child(pile)
	var heros: bool = not _setup_panel.param.persos.is_empty()   # FrmParam.LstPerso.ListCount > 0
	var legendes: Array = [_t("BandeNouveauPersonnage", "Nouveau personnage"), _t("BandeCampagne"), _t("BandePersonnaliser"),
		_t("BandeBataille"), _t("BandeScenario"), _t("BandeSauvegarde"), _t("MenuOptions", "Options"), _t("MenuPartieQuitter", "Quitter")]
	for i in range(8):
		if _etape > 0 and i >= 1 and i <= 6:
			continue
		if _etape > 0 and i == 7:
			_construire_etape(pile)
		var b := Button.new()
		b.name = "CmdChoix%d" % i
		b.text = str(legendes[i])
		b.custom_minimum_size = Vector2(272, 34)
		b.disabled = (i == 0 and _etape > 0) or (i >= 1 and i <= 5 and not heros)
		var k: int = i
		b.pressed.connect(func() -> void: _cmd_choix(k))
		pile.add_child(b)


## CmdChoix_Click
func _cmd_choix(index: int) -> void:
	match index:
		0:
			_cmd_etape(1)   # Creer_Personnage True
		1, 2, 3, 4, 5:
			_chargement_frame.hide()
			_setup_panel.open_tab(index - 1)
			_definir_afficher(false)
		6:
			_open_options_modal()
			_chargement_frame.hide()
		7:
			if _etape == 0:
				_quitter()
			else:
				_etape = 0   # Creer_Personnage False
				_construire_chargement()


## CmdEtape_Click: 0 previous, 1 next, 2 finish (step 4 creates the hero)
func _cmd_etape(index: int) -> void:
	match index:
		0:
			_etape -= 1
		1:
			_etape += 1
		2:
			_etape = 4
	match _etape:
		1:
			if not _nom_change:
				_tirer_nom()   # TxtNom_DblClick
			else:
				_txt_nom_change(_txt_nom)
		2:
			if _wiz_race < 0:   # LstRaces filled once, ListIndex = 0 fires LstRaces_Click
				_wiz_race = 0
				_setup_panel.choisir_race_nouveau(0)
			_wiz_description = false   # LblDescription_Click
		3:
			_wiz_feminin = _setup_panel.param.feminin
		4:
			_setup_panel.definir_nom_nouveau(_txt_nom)
			_setup_panel.param.feminin = _wiz_feminin
			_setup_panel.creer_perso()
			_etape = 0
			_rafraichir_boutons()
			return
	_construire_chargement()


## TxtNom_Change: the name goes to FrmParam, which judges it
func _txt_nom_change(n: String) -> void:
	_txt_nom = n
	_nom_change = true
	var erreur: String = _setup_panel.definir_nom_nouveau(n)
	if _wiz_erreur != null and is_instance_valid(_wiz_erreur):
		_wiz_erreur.text = erreur
	if _wiz_suivant != null and is_instance_valid(_wiz_suivant):
		_wiz_suivant.disabled = erreur != ""


## TxtNom_DblClick: a random name of a random sex
func _tirer_nom() -> void:
	_txt_nom_change(GameDB.get_random_name(VB.rnd() < 0.5))


func _construire_etape(pile: VBoxContainer) -> void:
	var zone := VBoxContainer.new()
	zone.custom_minimum_size = Vector2(272, 0)
	zone.add_theme_constant_override("separation", 8)
	pile.add_child(zone)
	var titre := Label.new()
	titre.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	zone.add_child(titre)
	if _etape == 2 or _etape == 3:
		var lbl_nom := Label.new()   # LblNom
		lbl_nom.text = _txt_nom
		lbl_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zone.add_child(lbl_nom)
	var param: ParamPartie = _setup_panel.param
	match _etape:
		1:
			titre.text = GameDB.tr_ui("EtiquetteChoixNom")
			var e := LineEdit.new()
			e.name = "TxtNom"
			e.text = _txt_nom
			e.text_changed.connect(_txt_nom_change)
			e.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.double_click:
					_tirer_nom()
					e.text = _txt_nom
					e.select_all())
			zone.add_child(e)
			_wiz_erreur = Label.new()
			_wiz_erreur.name = "LblErreurNom"
			_wiz_erreur.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
			_wiz_erreur.text = param.erreur_nom
			zone.add_child(_wiz_erreur)
			(func() -> void:   # TxtNom.SetFocus, SelStart = 0, SelLength = Len(TxtNom)
				if is_instance_valid(e) and e.is_inside_tree():
					e.grab_focus()
					e.select_all()).call_deferred()
		2:
			titre.text = GameDB.tr_ui("EtiquetteChoixRace")
			var h := HBoxContainer.new()
			h.custom_minimum_size = Vector2(272, 190)
			zone.add_child(h)
			var lst := ItemList.new()
			lst.name = "LstRaces"
			lst.custom_minimum_size = Vector2(120, 190)
			for r in param.races_jouables:
				lst.add_item(GameDB.get_race_name(r, false))
			h.add_child(lst)
			var cadre := PanelContainer.new()   # Shape1: ImgPortrait or LblDescription
			cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(cadre)
			var portrait := TextureButton.new()
			portrait.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			portrait.ignore_texture_size = true
			cadre.add_child(portrait)
			var description := Button.new()
			description.flat = true
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.clip_text = true
			cadre.add_child(description)
			var montrer := func() -> void:
				if _wiz_race >= 0 and _wiz_race < param.races_jouables.size():
					var ri: int = param.races_jouables[_wiz_race]
					portrait.texture_normal = _composer.get_portrait(ri)
					description.text = str(GameDB.races[ri].get("description", ""))
				portrait.visible = not _wiz_description
				description.visible = _wiz_description
			portrait.pressed.connect(func() -> void:   # ImgPortrait_Click
				_wiz_description = true
				montrer.call())
			description.pressed.connect(func() -> void:   # LblDescription_Click
				_wiz_description = false
				montrer.call())
			lst.item_selected.connect(func(i: int) -> void:   # LstRaces_Click
				_wiz_race = i
				_setup_panel.choisir_race_nouveau(i)
				montrer.call())
			if _wiz_race >= 0 and _wiz_race < lst.item_count:
				lst.select(_wiz_race)
			montrer.call()
		3:
			titre.text = GameDB.tr_ui("EtiquetteChoixSexe")
			var g := ButtonGroup.new()
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			zone.add_child(h)
			var legendes: Array = [_t("BoutonSexePersonnage1", "Masculin"), _t("BoutonSexePersonnage2", "Féminin")]
			for i in range(2):
				var c := CheckBox.new()
				c.name = "OptionSexe%d" % i
				c.text = str(legendes[i])
				c.button_group = g
				c.disabled = param.sexe_impose
				c.button_pressed = (i == 1) == _wiz_feminin
				var fem: bool = i == 1
				c.pressed.connect(func() -> void: _wiz_feminin = fem)
				h.add_child(c)
			if param.sexe_impose:   # LblSexeDescription (its design-time caption)
				var l := Label.new()
				l.text = "Ce choix est imposé par votre race"
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				zone.add_child(l)
	# CmdEtape(0) Retour, (1) Suite (steps 1-2), (2) Terminer (step 3)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 16)
	zone.add_child(nav)
	var precedent := Button.new()
	precedent.text = GameDB.tr_ui("BoutonPrecedent", "<-Retour")
	precedent.pressed.connect(func() -> void: _cmd_etape(0))
	nav.add_child(precedent)
	if _etape < 3:
		_wiz_suivant = Button.new()
		_wiz_suivant.name = "CmdEtapeSuivant"
		_wiz_suivant.text = GameDB.tr_ui("BoutonSuivant", "Suite->")
		_wiz_suivant.disabled = _etape == 1 and param.erreur_nom != ""
		_wiz_suivant.pressed.connect(func() -> void: _cmd_etape(1))
		nav.add_child(_wiz_suivant)
	else:
		var fin := Button.new()
		fin.name = "CmdEtapeFin"
		fin.text = GameDB.tr_ui("BoutonFin", "Terminer")
		fin.pressed.connect(func() -> void: _cmd_etape(2))
		nav.add_child(fin)


## FrmParam.CmdRetour_Click
func _show_chargement() -> void:
	_hide_modals()
	_setup_panel.hide()
	_chargement_frame.show()
	_definir_afficher(true)
	_rafraichir_boutons()


## MDIFrmMain.MenuPartieQuitter_Click: FrmParam and FrmChargement unload (and save)
func _quitter() -> void:
	_setup_panel.enregistrer()
	VendettaAudio.stop_music()
	get_tree().quit()


## frmOptions.Form_Unload
func _fermer_options() -> void:
	if _afficher:
		_setup_panel.hide()
		_chargement_frame.show()
	else:
		_chargement_frame.hide()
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
	_races_modal.hide()
	_options_modal.hide()
	_help_modal.hide()
	_apropos_modal.hide()


## FrmChargement.CmdChoix(1..5)
func _open_setup(tab_idx: int) -> void:
	_hide_modals()
	_cmd_choix(tab_idx + 1)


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


func _on_launch_game() -> void:
	_apres_partie = true
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")
