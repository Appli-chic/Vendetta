class_name GameSetupPanel
extends PanelContainer
## FrmParam view. ParamPartie (param) holds the state and runs the handlers;
## this panel only shows it, in three steps instead of VB's single form: the
## hero (TabStripPersonnage), the kind of game (TabStripMonde2) and its
## settings. The steps, at the top, sum up what is chosen; the game can start
## from any of them. The MDIFrmMain menus open on right clicks, as FrmParam's
## PopupMenu calls do.

signal launch_requested()
signal open_races_requested()
signal open_options_requested()
signal open_multiplayer_requested()
signal open_help_requested()
signal quit_requested()
signal about_requested()

const HEROS: int = 0
const PARTIE: int = 1
const REGLAGES: int = 2
const DOSSIER_PEINTURES: String = "res://assets/images/Chargement/"
## The five kinds of game, in the order of ParamPartie: painting, the part of
## it shown (of 1024x768), what it is
const CARTES_PARTIE: Array = [
	["Chevalier.png", Rect2(60, 0, 500, 400), "Suivez une histoire, un scénario après l'autre.", "Follow a story, one scenario after another."],
	["Usine.png", Rect2(400, 20, 600, 480), "Bâtissez votre royaume dans un monde créé selon vos réglages. Le mode principal.", "Build your kingdom in a world made from your settings. The main mode."],
	["Golem d acier.png", Rect2(60, 0, 760, 608), "Deux armées, un seul combat, rien à construire.", "Two armies, a single battle, nothing to build."],
	["Feline.png", Rect2(300, 0, 560, 448), "Jouez une carte préparée, avec ses propres règles.", "Play a map made in advance, with its own rules."],
	["Tectomagicienne.png", Rect2(440, 20, 560, 448), "Reprenez une partie là où vous l'aviez laissée.", "Go on with a game where you left it."]]
## What each setting changes, said when the mouse stays on it
const AIDES: Dictionary = {
	"taille": ["Plus le monde est grand, plus il a de peuples et de place entre eux.", "The larger the world, the more peoples and the more room between them."],
	"terrain": ["Le paysage dominant : plaines, îles, montagnes...", "The main landscape: plains, islands, mountains..."],
	"ressources": ["La quantité d'arbres, de mines et de champs sur la carte.", "How many trees, mines and fields there are."],
	"largeur": ["Pour choisir vous-même la largeur du monde.", "To choose the width of the world yourself."],
	"hauteur": ["Pour choisir vous-même la hauteur du monde.", "To choose the height of the world yourself."],
	"arbres": ["Le nombre exact de gisements sur la carte.", "The exact number of deposits on the map."],
	"epoque": ["L'âge où commencent tous les peuples. Chaque âge ouvre de nouveaux bâtiments et de nouvelles armes.", "The age all peoples start in. Each age opens new buildings and weapons."],
	"ressources_depart": ["Ce que chaque château a en réserve au début.", "What each castle has in store at the start."],
	"vitesse_epoque": ["Le temps qu'il faut pour passer à l'âge suivant.", "How long it takes to reach the next age."],
	"difficulte": ["La solidité des châteaux et la vitesse à laquelle votre héros progresse.", "How sturdy castles are and how fast your hero improves."],
	"resurrection_nombre": ["Combien de fois un mort peut revenir à son château.", "How many times the dead may come back at their castle."],
	"resurrection_vitesse": ["Le temps d'attente avant de revenir.", "How long the dead wait before coming back."],
	"fiefs": ["Votre peuple compris.", "Yours included."],
	"repaires": ["Des camps de monstres gardent des trésors entre les villages.", "Camps of monsters guard treasures between the villages."],
	"intelligence": ["Comment les autres peuples s'organisent, attaquent et se défendent.", "How well the other peoples plan, attack and defend."],
}
const COLONNES_GALERIE: int = 6
const HAUT_CHOIX: float = 134.0
const CASE_GALERIE := Vector2(66, 64)
const LIGNES_FICHIERS: int = 5   # appearance / AI files visible without scrolling

var param: ParamPartie = ParamPartie.new()
var _composer: AppearanceComposer = AppearanceComposer.new()
var _portrait_race: TextureRect
var _maj: bool = false   # refreshing the controls (VB: EnregistrerPerso = False)

# --- personnage
var _onglets_perso: TabContainer
var _txt_nom: LineEdit
var _lbl_erreur_nom: Label
var _lst_races: ItemList
var _lbl_race_description: Label
var _opt_sexe: Array[CheckBox] = []
var _lbl_sexe_impose: Label
var _btn_creer: Button
var _opt_look: Array[CheckBox] = []        # the look of the hero being made: layers or ready-made
var _lbl_tenue: Label
var _grille_essai: GridContainer
var _galerie: GridContainer                # their ready-made heroes, one button each
var _galerie_de: Array = []                # [race, female] it shows
var _modele_tenue: VendettaCharacter
var _angles_essai: Control
var _lst_perso: ItemList
var _lbl_nombre_persos: Label
var _btn_supprimer: Button
var _fiche: Control
var _lbl_nom: Label
var _lbl_verrou: Label
var _lbl_ia: Label
var _lbl_infos: Label
var _combo_equipe: OptionButton
var _lbl_carac: Array[Label] = []
var _apercu: Control
var _angles: Control   # the hero from the four sides, while the look is chosen
var _pas_apercu: int = 0
var _temps_apercu: float = 0.0
var _onglets_fichiers: TabContainer
var _opt_apparence: Array[CheckBox] = []
var _lst_fichiers_apparence: ItemList
var _boite_couches: VBoxContainer
var _grille_couches: GridContainer
var _opt_ia: Array[CheckBox] = []
var _lst_ia: ItemList
var _lst_competences: ItemList
var _lst_bestiaire: ItemList
var _boite_tresors: VBoxContainer
var _lbl_fortune: Label
var _menu_perso: PopupMenu
var _menu_competences: PopupMenu
var _menu_options: PopupMenu
var _menus: Array[PopupMenu] = []

# --- monde
var _onglets_monde: TabContainer
var _pages: Array[HBoxContainer] = []
var _lst_campagnes: ItemList
var _lst_scenarios_campagne: ItemList
var _lbl_desc_campagne: Label
var _lbl_desc_scenario_campagne: Label
var _cadre_monde: HBoxContainer
var _opt_carte: Array[CheckBox] = []
var _cadre_carte_generee: GridContainer
var _cadre_carte_chargee: VBoxContainer
var _lst_cartes: ItemList
var _img_carte: TextureRect
var _lbl_desc_carte: Label
var _combos: Dictionary = {}       # name -> OptionButton
var _curseurs: Dictionary = {}     # name -> [HSlider, Label]
var _cadre_fiefs: VBoxContainer
var _lignes_fiefs: Array[HBoxContainer] = []
var _chk_equilibre: CheckBox
var _chk_brouillard: CheckBox
var _lbl_total: Label
var _cadre_armees: VBoxContainer
var _cadre_charger_monde: HBoxContainer
var _lst_mondes: ItemList
var _lbl_desc_monde: Label
var _img_monde: TextureRect
var _menu_monde: PopupMenu
var _btn_jouer: Button

# --- the three steps
var etape: int = HEROS
var _etapes: Array[Control] = []
var _btn_etapes: Array[Button] = []
var _resumes: Array[Label] = []
var _btn_retour: Button
var _btn_suivant: Button
var _lbl_manque: Label             # what is missing before the game can start
var _cartes_partie: Array[Button] = []
var _lbl_sans_heros: Label
var _btn_nouveau: Button
var _lbl_sans_monde: Label
var _lbl_aide: Label               # the setting under the mouse, explained


static func _t(cle: String, defaut: String = "") -> String:
	return GameDB.tr_ui(cle, defaut).replace("&", "")


func _ready() -> void:
	custom_minimum_size = Vector2(640, 480)
	param.charger()
	_maj = true   # the TabContainers fire tab_changed while their pages are added
	_construire()
	_maj = false
	_rafraichir()
	aller(HEROS)


func _process(delta: float) -> void:
	if not visible:
		return
	_temps_apercu += delta
	if _temps_apercu >= 0.24:   # TimerApparence
		_temps_apercu = 0.0
		_pas_apercu = (_pas_apercu + 1) % 4
		if _apercu != null:
			_apercu.queue_redraw()
			_angles.queue_redraw()
			if _angles_essai.is_visible_in_tree():
				_angles_essai.queue_redraw()
				for b in _galerie.get_children():
					b.queue_redraw()


## One of the game tabs (Campagne ... Charger partie), FrmParam shown
func open_tab(i: int) -> void:
	_selectionner_onglet(i)
	aller(REGLAGES)
	show()


## The hero list changed outside (FrmApparence)
func refresh_all() -> void:
	param.actualiser_liste_persos()
	if param.persos.size() > 0:
		param.selection[clampi(param.indice_perso, 0, param.persos.size() - 1)] = true
		param.cliquer_perso(clampi(param.indice_perso, 0, param.persos.size() - 1))
	_rafraichir()


## TxtNomPerso = n, returns LblErreurNom
func definir_nom_nouveau(n: String) -> String:
	_txt_nom.text = n
	_rafraichir_nouveau()
	return param.erreur_nom


## FrmInfoRaces.LstRaces_Click: FrmParam.LstRaces.ListIndex
func choisir_race_nouveau(i: int) -> void:
	param.choisir_race(i)
	_rafraichir_nouveau()


## CmdCreerPerso_Click (TxtNomPerso = "" once the hero is saved)
func creer_perso() -> void:
	if param.creer_perso(_txt_nom.text) != "":
		_txt_nom.text = ""
	_rafraichir()


## Form_Unload (the values are kept for the next session)
func enregistrer() -> void:
	param.enregistrer()


# ================================================================ construction
static func _d(fr: String, en: String) -> String:
	return en if GameDB.lang_idx == 1 else fr


func _construire() -> void:
	var racine := VBoxContainer.new()
	racine.add_theme_constant_override("separation", 8)
	add_child(racine)
	# The steps: what each is for, and what is chosen there
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 8)
	racine.add_child(haut)
	var groupe := ButtonGroup.new()
	for i in range(3):
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = groupe
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(aller.bind(i))
		haut.add_child(b)
		_btn_etapes.append(b)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 12.0
		v.offset_right = -12.0
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		_titre(v, [_d("1. Votre héros", "1. Your hero"), _d("2. Votre partie", "2. Your game"), _d("3. Les réglages", "3. The settings")][i])
		var r := _etiquette(v, "")
		r.clip_text = true
		r.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM)
		_resumes.append(r)
	for i in range(3):
		var e := HBoxContainer.new()
		e.size_flags_vertical = Control.SIZE_EXPAND_FILL
		e.add_theme_constant_override("separation", 10)
		e.visible = i == etape
		racine.add_child(e)
		_etapes.append(e)
	_construire_personnage(_etapes[HEROS])
	_construire_partie(_etapes[PARTIE])
	_construire_monde(_etapes[REGLAGES])
	# CmdCommencer (+ the MDIFrmMain menus the port shows as buttons). No
	# CmdRetour: FrmChargement, where it led, is not in the port
	var bas := HBoxContainer.new()
	racine.add_child(bas)
	# Quitter: MDIFrmMain.MenuPartieQuitter as a button, next to Options
	for d in [[_d("Multijoueur", "Multiplayer"), open_multiplayer_requested], [_d("Aide", "Help"), open_help_requested],
			[_t("MenuOptions", "Options"), open_options_requested], [_t("MenuPartieQuitter", "Quitter"), quit_requested]]:
		var b := Button.new()
		b.text = str(d[0])
		b.custom_minimum_size = Vector2(80, 40)
		var sig: Signal = d[1]
		b.pressed.connect(func() -> void: sig.emit())
		bas.add_child(b)
	_lbl_manque = _etiquette(bas, "")
	_lbl_manque.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_manque.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_manque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_manque.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_manque.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_manque.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	_btn_retour = Button.new()
	_btn_retour.text = _d("◀ Retour", "◀ Back")
	_btn_retour.custom_minimum_size = Vector2(86, 40)
	_btn_retour.pressed.connect(func() -> void: aller(etape - 1))
	bas.add_child(_btn_retour)
	_btn_suivant = Button.new()
	_btn_suivant.text = _d("Suivant ▶", "Next ▶")
	_btn_suivant.custom_minimum_size = Vector2(96, 40)
	_btn_suivant.pressed.connect(func() -> void: aller(etape + 1))
	bas.add_child(_btn_suivant)
	_btn_jouer = Button.new()
	_btn_jouer.text = _t("BoutonJouer", "Jouer")
	_btn_jouer.custom_minimum_size = Vector2(150, 40)
	_btn_jouer.pressed.connect(_commencer)
	_dorer(_btn_jouer)
	bas.add_child(_btn_jouer)


## The step shown: HEROS, PARTIE or REGLAGES
func aller(i: int) -> void:
	etape = clampi(i, HEROS, REGLAGES)
	for k in range(_etapes.size()):
		_etapes[k].visible = k == etape
		_btn_etapes[k].set_pressed_no_signal(k == etape)
	_btn_retour.disabled = etape == HEROS
	_btn_suivant.disabled = etape == REGLAGES


## A title, in the lettering of the game
func _titre(parent: Control, texte: String) -> Label:
	var l := _etiquette(parent, texte)
	l.add_theme_font_override("font", TextesFlottants.police())
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	return l


## The one button of a screen to press next
static func _dorer(b: Button) -> void:
	b.add_theme_font_override("font", TextesFlottants.police())
	b.add_theme_font_size_override("font_size", 24)
	for d: Array in [["normal", Color(0.72, 0.56, 0.20)], ["hover", Color(0.88, 0.71, 0.30)], ["pressed", Color(0.58, 0.44, 0.15)]]:
		b.add_theme_stylebox_override(d[0], ThemeFactory.make_box(d[1], Color(0.95, 0.83, 0.48), 1, 4, 4))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color(0.10, 0.08, 0.04))


## A framed part of a step under its title
func _section(parent: Control, titre: String, largeur: float) -> VBoxContainer:
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", ThemeFactory.make_box(ThemeFactory.COL_PANEL_LIGHT, Color(ThemeFactory.COL_GOLD_DIM, 0.5), 1, 5, 8))
	cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cadre.size_flags_stretch_ratio = largeur
	parent.add_child(cadre)
	var v := VBoxContainer.new()
	cadre.add_child(v)
	_titre(v, titre)
	return v


func _etiquette(parent: Control, texte: String) -> Label:
	var l := Label.new()
	l.text = texte
	parent.add_child(l)
	return l


func _liste(parent: Control, hauteur: float = 0.0) -> ItemList:
	var l := ItemList.new()
	l.custom_minimum_size = Vector2(0, hauteur)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l


## Height that shows `n` rows of `l` without scrolling (font, row spacing
## and the list's frame, from the theme it is drawn with)
static func hauteur_lignes(l: ItemList, n: int) -> float:
	var police: Font = l.get_theme_font("font")
	var ligne: float = police.get_height(l.get_theme_font_size("font_size")) + float(l.get_theme_constant("v_separation"))
	var cadre: StyleBox = l.get_theme_stylebox("panel")
	return ceilf(ligne * float(n) + (cadre.get_minimum_size().y if cadre != null else 0.0) + 2.0)


func _radios(parent: Control, legendes: Array, action: Callable) -> Array[CheckBox]:
	var g := ButtonGroup.new()
	var out: Array[CheckBox] = []
	for i in range(legendes.size()):
		var c := CheckBox.new()
		c.text = str(legendes[i])
		c.button_group = g
		var k: int = i
		c.pressed.connect(func() -> void:
			if not _maj:
				action.call(k))
		parent.add_child(c)
		out.append(c)
	return out


# ---------------------------------------------------------------- personnage
func _construire_personnage(parent: Control) -> void:
	_construire_liste_persos(parent)
	_onglets_perso = TabContainer.new()
	_onglets_perso.tabs_visible = false   # the list on the left says which one
	_onglets_perso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(_onglets_perso)
	_onglets_perso.tab_changed.connect(func(i: int) -> void:
		if not _maj:
			param.onglet_personnage = i
			_rafraichir())
	# FrameNouveauPersonnage
	var creation := HBoxContainer.new()
	creation.name = _t("BandeNouveauPersonnage", "Nouveau personnage")
	creation.add_theme_constant_override("separation", 14)
	_onglets_perso.add_child(creation)
	var vp := VBoxContainer.new()
	creation.add_child(vp)
	_titre(vp, _d("Sa race", "Their race"))
	_lst_races = _liste(vp, 120)
	_lst_races.custom_minimum_size.x = 140
	_lst_races.item_selected.connect(func(i: int) -> void:
		param.choisir_race(i)
		_rafraichir_nouveau())
	_lst_races.item_activated.connect(func(_i: int) -> void: open_races_requested.emit())   # LstRaces_DblClick
	var be := Button.new()
	be.text = _d("Comparer les races", "Compare the races")
	be.pressed.connect(func() -> void: open_races_requested.emit())
	vp.add_child(be)
	var n := VBoxContainer.new()
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creation.add_child(n)
	var hn := HBoxContainer.new()
	n.add_child(hn)
	_etiquette(hn, _t("CadreNomPersonnage", "Nom :"))
	_txt_nom = LineEdit.new()
	_txt_nom.placeholder_text = _d("Son nom", "Their name")
	_txt_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_txt_nom.text_changed.connect(func(_t2: String) -> void: _rafraichir_nouveau())
	_txt_nom.text_submitted.connect(func(_t2: String) -> void: creer_perso())
	hn.add_child(_txt_nom)
	var bn := Button.new()   # TxtNomPerso_DblClick: a random name for the chosen sex
	bn.text = _d("Nom au hasard", "Random name")
	bn.pressed.connect(func() -> void:
		_txt_nom.text = GameDB.get_random_name(param.feminin)
		_rafraichir_nouveau())
	hn.add_child(bn)
	_opt_sexe = _radios(hn, [_t("BoutonSexePersonnage1", "Masculin"), _t("BoutonSexePersonnage2", "Féminin")],
		func(i: int) -> void:
			param.feminin = i == 1
			_rafraichir_nouveau())
	# the race's portrait (FrmInfoRaces' Charger_Apercu), beside what it is
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 10)
	n.add_child(hs)
	_portrait_race = TextureRect.new()
	_portrait_race.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_race.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_race.custom_minimum_size = Vector2(72, 72)
	_portrait_race.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hs.add_child(_portrait_race)
	_lbl_race_description = _description(hs)
	(_lbl_race_description.get_parent() as Control).custom_minimum_size = Vector2(200, 84)
	_lbl_sexe_impose = _etiquette(n, _t("ErreurSexePersonnage"))
	_lbl_sexe_impose.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM)
	# The look, before the hero is made: what each race can be helps to choose one
	var hl2 := HBoxContainer.new()
	n.add_child(hl2)
	_titre(hl2, _d("Son apparence", "Their look"))
	_opt_look = _radios(hl2, [_d("À composer", "Made up"), _d("Modèle tout fait", "Ready-made")],
		func(i: int) -> void:
			param.basculer_apparence(i == 1)
			_rafraichir_nouveau())
	_lbl_tenue = _etiquette(hl2, "")
	_lbl_tenue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_tenue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_tenue.clip_text = true
	_lbl_tenue.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	var bh := Button.new()
	bh.text = _d("Au hasard", "Random")
	bh.pressed.connect(func() -> void:
		param.apparence_au_hasard()
		_rafraichir_nouveau())
	hl2.add_child(bh)
	var choix := MarginContainer.new()   # as high for both looks: nothing jumps
	choix.custom_minimum_size.y = HAUT_CHOIX
	n.add_child(choix)
	_grille_essai = GridContainer.new()
	_grille_essai.columns = 2
	_grille_essai.add_theme_constant_override("h_separation", 18)
	choix.add_child(_grille_essai)
	_galerie = GridContainer.new()
	_galerie.columns = COLONNES_GALERIE
	choix.add_child(_galerie)
	_modele_tenue = VendettaCharacter.new()
	_modele_tenue.init(0)
	_angles_essai = Control.new()
	_angles_essai.custom_minimum_size = Vector2(0, 56)   # takes all the room left
	_angles_essai.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_angles_essai.draw.connect(func() -> void:
		if not param.races_jouables.is_empty():
			_composer.dessiner_angles(_angles_essai, param.essai(), 4, _pas_apercu))
	n.add_child(_angles_essai)
	var hc := HBoxContainer.new()
	n.add_child(hc)
	_lbl_erreur_nom = _etiquette(hc, "")
	_lbl_erreur_nom.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
	_lbl_erreur_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_erreur_nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_creer = Button.new()
	_btn_creer.text = _d("Créer ce héros", "Create this hero")
	_btn_creer.custom_minimum_size = Vector2(170, 36)
	_btn_creer.pressed.connect(creer_perso)
	_dorer(_btn_creer)
	hc.add_child(_btn_creer)

	# FrameChargerPersonnage: the sheet of the hero chosen in the list
	var c := VBoxContainer.new()
	c.name = _t("BandeChargerPersonnage", "Charger personnage")
	_onglets_perso.add_child(c)
	_fiche = VBoxContainer.new()
	_fiche.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(_fiche)
	var ht := HBoxContainer.new()
	_fiche.add_child(ht)
	_lbl_nom = _titre(ht, "")
	_lbl_verrou = _etiquette(ht, "")
	_lbl_ia = _etiquette(ht, _t("EtiquetteIA", "IA"))
	_lbl_ia.tooltip_text = _t("EtiquetteIAInfoBulle")
	_lbl_ia.mouse_filter = Control.MOUSE_FILTER_PASS
	var hi := HBoxContainer.new()
	_fiche.add_child(hi)
	_apercu = Control.new()
	_apercu.custom_minimum_size = Vector2(64, 72)
	_apercu.draw.connect(_dessiner_apercu)
	hi.add_child(_apercu)
	_lbl_infos = Label.new()
	_lbl_infos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hi.add_child(_lbl_infos)
	var g := GridContainer.new()
	g.columns = 4
	hi.add_child(g)
	for cle in ["EtiquetteVie", "EtiquetteEnergie", "EtiquetteMagie", "EtiquetteMoral", "EtiquetteAttaque", "EtiquetteDefense"]:
		_etiquette(g, GameDB.tr_ui(cle) + " :")
		_lbl_carac.append(_etiquette(g, ""))
	# Equipe on the name line: FrmParam must fit a 672-line view unscrolled
	var he := ht
	var pousse := Control.new()
	pousse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	he.add_child(pousse)
	var le: Label = _etiquette(he, _d("Camp :", "Side:"))
	le.tooltip_text = _d("Votre héros commence chez le premier peuple de ce camp.", "Your hero starts with the first people on this side.")
	le.mouse_filter = Control.MOUSE_FILTER_PASS
	_combo_equipe = OptionButton.new()
	for i in range(param.fiefs.y):
		_combo_equipe.add_item(str(i + 1))
	_combo_equipe.item_selected.connect(func(i: int) -> void:
		if not _maj:
			param.changer_equipe(i))
	he.add_child(_combo_equipe)

	# Everything about the hero, in one row of tabs over the free height
	_onglets_fichiers = TabContainer.new()
	_onglets_fichiers.tab_changed.connect(func(i: int) -> void:
		if not _maj:
			param.onglet_fiche = i)
	_onglets_fichiers.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_onglets_fichiers.add_theme_constant_override("side_margin", 0)
	_onglets_fichiers.ready.connect(func() -> void:   # the theme is known only then
		for etat: String in ["tab_unselected", "tab_selected"]:   # five of them in the width of the sheet
			var boite: StyleBox = _onglets_fichiers.get_theme_stylebox(etat).duplicate()
			boite.content_margin_left = 5
			boite.content_margin_right = 5
			_onglets_fichiers.add_theme_stylebox_override(etat, boite))
	_fiche.add_child(_onglets_fichiers)
	var pa := VBoxContainer.new()
	pa.name = _t("BandeApparencePersonnage", "Apparence")
	_onglets_fichiers.add_child(pa)
	var hap := HBoxContainer.new()
	pa.add_child(hap)
	_opt_apparence = _radios(hap, [_d("À composer", "Made up"), _d("Modèle tout fait", "Ready-made")],
		func(i: int) -> void:
			param.basculer_apparence(i == 1)
			_rafraichir_fiche())
	# "Personnalisée": the layers are chosen here, seen at once on the hero
	_boite_couches = VBoxContainer.new()
	pa.add_child(_boite_couches)
	_angles = Control.new()
	_angles.custom_minimum_size = Vector2(0, 80)
	_angles.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_angles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_angles.draw.connect(func() -> void:
		if param.nom != "":
			_composer.dessiner_angles(_angles, param.perso, 4, _pas_apercu))
	_grille_couches = GridContainer.new()
	_grille_couches.columns = 2
	_grille_couches.add_theme_constant_override("h_separation", 18)
	_boite_couches.add_child(_grille_couches)
	_lst_fichiers_apparence = _liste(pa)
	_lst_fichiers_apparence.custom_minimum_size.y = hauteur_lignes(_lst_fichiers_apparence, LIGNES_FICHIERS)
	_lst_fichiers_apparence.item_selected.connect(func(i: int) -> void:
		if not _maj:
			param.choisir_apparence(true, param.fichiers_apparence()[i])
			_angles.queue_redraw()
			_apercu.queue_redraw())
	pa.add_child(_angles)   # the four sides, as large as there is room
	_composer.montrer_armes = true
	var pi := VBoxContainer.new()
	pi.name = _t("BandeAIPersonnage", "IA")
	_onglets_fichiers.add_child(pi)
	var hia := HBoxContainer.new()
	pi.add_child(hia)
	_opt_ia = _radios(hia, [_t("ChoixIA1"), _t("ChoixIA2"), _t("ChoixIA3")], func(i: int) -> void:
		param.choisir_ia(i)
		_rafraichir_fiche())
	_lst_ia = _liste(pi)
	_lst_ia.custom_minimum_size.y = hauteur_lignes(_lst_ia, LIGNES_FICHIERS)
	for f in GameDB.ai_player_list:
		_lst_ia.add_item(f)
	_lst_ia.item_selected.connect(func(i: int) -> void:
		if not _maj:
			param.choisir_ia(1 if not param.perso.choose_ai_script else 2, _lst_ia.get_item_text(i)))
	_lst_ia.item_clicked.connect(func(_i: int, pos: Vector2, bouton: int) -> void:
		if bouton == MOUSE_BUTTON_RIGHT:   # FileIA_MouseDown: PopupMenu MenuOptions
			_popup(_menu_options, _lst_ia, pos))

	_lst_competences = ItemList.new()
	_lst_competences.name = _t("BandeCompetencesPersonnage", "Compétences")
	_lst_competences.item_clicked.connect(func(_i: int, pos: Vector2, bouton: int) -> void:
		if bouton == MOUSE_BUTTON_RIGHT:
			_popup(_menu_competences, _lst_competences, pos))
	_onglets_fichiers.add_child(_lst_competences)
	_lst_bestiaire = ItemList.new()
	_lst_bestiaire.name = _t("BandeBestiairePersonnage", "Bestiaire")
	_onglets_fichiers.add_child(_lst_bestiaire)
	var pt := HBoxContainer.new()
	pt.name = _t("BandeTresorsPersonnage", "Trésors")
	_onglets_fichiers.add_child(pt)
	var defil := ScrollContainer.new()
	defil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pt.add_child(defil)
	_boite_tresors = VBoxContainer.new()
	defil.add_child(_boite_tresors)
	_lbl_fortune = _etiquette(pt, "")
	_menu_perso = creer_menu("personnage")
	add_child(_menu_perso)
	_menu_competences = creer_menu("competences")
	add_child(_menu_competences)
	_menu_options = creer_menu("options")
	add_child(_menu_options)


## LstPerso: the heroes already made, always in sight beside the sheet
func _construire_liste_persos(parent: Control) -> void:
	var v := _section(parent, _d("Vos héros", "Your heroes"), 1.0)
	var cadre := v.get_parent() as Control
	cadre.size_flags_horizontal = Control.SIZE_FILL
	cadre.custom_minimum_size.x = 214
	_lbl_sans_heros = _etiquette(v, _d("Aucun héros pour l'instant. Créez le premier à droite.", "No hero yet. Create the first one on the right."))
	_lbl_sans_heros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_sans_heros.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lst_perso = _liste(v)
	_lst_perso.custom_minimum_size.y = hauteur_lignes(_lst_perso, 2)
	_lst_perso.tooltip_text = _t("CadreSelectionnerPersonnage")
	_lst_perso.select_mode = ItemList.SELECT_MULTI   # MultiSelect = 2 (extended)
	_lst_perso.multi_selected.connect(func(i: int, _sel: bool) -> void: _clic_perso(i))
	_lst_perso.item_selected.connect(func(i: int) -> void: _clic_perso(i))
	_lst_perso.item_clicked.connect(func(i: int, pos: Vector2, bouton: int) -> void:
		if bouton == MOUSE_BUTTON_RIGHT:
			_popup(_menu_perso, _lst_perso, pos)
		elif param.onglet_personnage == 0:   # already selected: back to their sheet
			_clic_perso(i))
	_lbl_nombre_persos = _etiquette(v, "")
	_btn_nouveau = Button.new()
	_btn_nouveau.text = _d("Nouveau héros", "New hero")
	_btn_nouveau.toggle_mode = true
	_btn_nouveau.pressed.connect(_nouveau_heros)
	v.add_child(_btn_nouveau)
	var h := HBoxContainer.new()
	v.add_child(h)
	var hasard := Button.new()
	var combien := PopupMenu.new()
	hasard.add_child(combien)
	hasard.text = _d("Au hasard", "Random")
	hasard.tooltip_text = _t("CadreGenerationPersonnage")
	hasard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(3):
		combien.add_item(_t("BoutonGenerationPersonnage%d" % (i + 1)), i)
	hasard.pressed.connect(func() -> void: _popup(combien, hasard, Vector2(0.0, hasard.size.y)))
	combien.id_pressed.connect(func(k: int) -> void:
		param.generer_persos(k)
		_rafraichir())
	h.add_child(hasard)
	_btn_supprimer = Button.new()
	_btn_supprimer.text = _t("MenuPersonnageSupprimer", "Supprimer")
	_btn_supprimer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_supprimer.pressed.connect(_supprimer_perso)
	h.add_child(_btn_supprimer)


func _nouveau_heros() -> void:
	param.onglet_personnage = 0
	_rafraichir_personnage()
	aller(HEROS)
	_txt_nom.grab_focus()


# ---------------------------------------------------------------- partie
## TabStripMonde2 as five cards: each says what it is
func _construire_partie(parent: Control) -> void:
	for i in range(CARTES_PARTIE.size()):
		var d: Array = CARTES_PARTIE[i]
		var b := Button.new()
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_selectionner_onglet(i)
			aller(REGLAGES))
		parent.add_child(b)
		_cartes_partie.append(b)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		v.add_theme_constant_override("separation", 8)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var decoupe := AtlasTexture.new()
		decoupe.atlas = load(DOSSIER_PEINTURES + str(d[0]))
		decoupe.region = d[1]
		var im := TextureRect.new()
		im.texture = decoupe
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.size_flags_vertical = Control.SIZE_EXPAND_FILL
		im.size_flags_stretch_ratio = 2.2
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(im)
		var bas := VBoxContainer.new()
		bas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bas)
		for l: Label in [_titre(bas, nom_partie(i)), _etiquette(bas, _d(d[2], d[3]))]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func nom_partie(i: int) -> String:
	return [_d("Campagne", "Campaign"), _d("Monde personnalisé", "Custom world"), _d("Champ de bataille", "Battlefield"),
		_d("Scénario", "Scenario"), _d("Partie sauvegardée", "Saved game")][i]


# ================================================================ MDIFrmMain menus
## One builder per MDIFrmMain menu. The menu bar and the right-click popups
## (PopupMenu MDIFrmMain.MenuXxx) each get their own copy, and actualiser_menus
## sets their state as FrmParam set the MDIFrmMain items.
func creer_menu(genre: String) -> PopupMenu:
	var m := PopupMenu.new()
	m.set_meta("menu", genre)
	match genre:
		"partie":
			m.name = _t("MenuPartie", "Partie")
			var raccourcis: Array = [0, KEY_P, KEY_B, KEY_S, KEY_G]
			for i in range(ParamPartie.NOMBRE_ONGLETS):   # MenuPartieMonde(5), Mode 2 joueurs: not ported
				m.add_item(_t("MenuPartieMonde(%d)" % i), i, _touche(raccourcis[i], KEY_MASK_CTRL))
			m.add_separator()
			m.add_item(_t("MenuPartieCommencer", "Commencer"), 10, KEY_F5)
			m.add_separator()
			m.add_item(_t("MenuPartieQuitter", "Quitter"), 11, _touche(KEY_Q, KEY_MASK_CTRL))
			m.id_pressed.connect(_menu_partie_choisi)
		"monde":
			m.name = _t("MenuMonde", "Mondes")
			m.id_pressed.connect(_menu_monde_choisi)
		"personnage":
			m.name = _t("MenuPersonnage", "Personnages")
			m.add_item(_t("MenuPersonnageNouveau"), 0, _touche(KEY_N, KEY_MASK_CTRL))
			m.add_item(_t("MenuPersonnageCharger"), 1)
			m.add_item(_t("MenuPersonnageExporter"), 2)
			m.add_separator()
			var sel := PopupMenu.new()
			sel.add_item(_t("MenuPersonnageSelectionnerTous"), 0, _touche(KEY_A, KEY_MASK_CTRL))
			sel.add_separator()
			for i in range(7):
				sel.add_item(_t("MenuPersonnageSelectionMeilleur(%d)" % i), 10 + i, _touche(KEY_I, KEY_MASK_CTRL) if i == 0 else KEY_NONE)
			sel.id_pressed.connect(_menu_selection_choisi)
			m.add_submenu_node_item(_t("MenuPersonnageSelectionner"), sel, 3)
			m.add_separator()
			m.add_submenu_node_item(_t("MenuPersonnageCompetences"), creer_menu("competences"), 4)
			m.add_separator()
			m.add_item(_t("MenuPersonnageSupprimer"), 5, _touche(KEY_DELETE, KEY_MASK_SHIFT))
			m.id_pressed.connect(_menu_perso_choisi)
		"competences":
			m.name = _t("MenuPersonnageCompetences")
			m.add_check_item(_t("MenuPersonnageCompetencesAfficherToutes"), 0)
			m.add_separator()
			for i in range(3):
				m.add_radio_check_item(_t("MenuPersonnageCompetencesTri(%d)" % i), 10 + i)
			m.add_separator()
			for i in range(3):
				m.add_radio_check_item(_t("MenuPersonnageCompetencesAffichage(%d)" % i), 20 + i)
			m.id_pressed.connect(_menu_competences_choisi)
		"listes":
			m.name = _t("MenuListes", "Listes")
			var cles: Array = ["MenuAideBatiments", "MenuAideBestiaire", "MenuAideObjets", "MenuAideRessources", "MenuAideRaces", "MenuAidePeuples"]
			var touches: Array = [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F6, KEY_F7]
			for i in range(cles.size()):
				m.add_item(_t(cles[i]), i, touches[i])
			m.add_separator()
			m.add_item(_t("MenuAideStastistiques", "Statistiques"), 6, KEY_F8)
			m.add_separator()
			m.add_item("Artworks", 7, KEY_F9)
			m.id_pressed.connect(_menu_listes_choisi)
		"options":
			m.name = _t("MenuOptions", "Options")
			m.add_item(_t("MenuOptionParametres", "Paramètres"), 0, _touche(KEY_O, KEY_MASK_CTRL))
			m.add_check_item(_t("MenuOptionMusique", "Musique"), 1, _touche(KEY_M, KEY_MASK_CTRL))
			# MenuOptionEditeurCartes is hidden; MenuOptionEditeurIA (FrmEditeurIA): not ported
			m.id_pressed.connect(_menu_options_choisi)
		"aide":
			m.name = _t("MenuAide", "?")
			m.add_item(_t("MenuAideResume", "Résumé"), 0, KEY_F11)
			m.add_separator()
			m.add_item(_t("MenuAideManuel", "Aide de jeu"), 1, KEY_F12)
			m.add_separator()
			m.add_item(_t("MenuAideAPropos", "A propos"), 2)
			m.id_pressed.connect(_menu_aide_choisi)
	m.about_to_popup.connect(actualiser_menus)
	_menus.append(m)
	return m


static func _touche(k: Key, masque: int) -> Key:
	return (k | masque) as Key if k != KEY_NONE else KEY_NONE


## The MenuBar of MDIFrmMain (Partie, Mondes, Personnages, Listes, Options, ?)
func creer_barre_menus() -> MenuBar:
	var barre := MenuBar.new()
	barre.prefer_global_menu = false
	for genre in ["partie", "monde", "personnage", "listes", "options", "aide"]:
		barre.add_child(creer_menu(genre))
	actualiser_menus()
	return barre


## The MDIFrmMain items FrmParam enables, checks or hides
func actualiser_menus() -> void:
	var musique: bool = true
	var audio: VendettaAudio = VendettaAudio.get_singleton()
	if audio != null:
		musique = audio.music_enabled   # Musique.Definir_JouerMusique
	for m in _menus:
		if not is_instance_valid(m):
			continue
		match str(m.get_meta("menu")):
			"partie":
				m.set_item_disabled(m.get_item_index(10), not param.commencer_actif())
			"monde":
				# TabStripMonde_Click: enabled on the two load tabs, Editer shown for scenarios
				m.clear()
				var actif: bool = param.type_partie == ParamPartie.CHARGER_SCENARIO or param.type_partie == ParamPartie.CHARGER_MONDE
				m.add_item(_t("MenuMondeRenommer"), 0)
				m.add_item(_t("MenuMondeCommentaires"), 1)
				if param.type_partie == ParamPartie.CHARGER_SCENARIO:
					m.add_item(_t("MenuMondeEditer"), 2)
				m.add_separator()
				m.add_item(_t("MenuMondeSupprimer"), 3)
				for i in range(m.item_count):
					m.set_item_disabled(i, not actif)
			"personnage":
				# Actualiser_Liste_Persos: Exporter / Sélectionner / Supprimer need a hero
				for id in [2, 3, 5]:
					m.set_item_disabled(m.get_item_index(id), param.persos.is_empty())
			"competences":
				m.set_item_checked(m.get_item_index(0), param.competences_afficher_toutes)
				for i in range(3):
					m.set_item_checked(m.get_item_index(10 + i), param.competences_tri == i)
					m.set_item_checked(m.get_item_index(20 + i), param.competences_affichage == i)
			"options":
				m.set_item_checked(m.get_item_index(1), musique)


func _menu_partie_choisi(id: int) -> void:
	if id < ParamPartie.NOMBRE_ONGLETS:
		_selectionner_onglet(id)   # MenuPartieMonde_Click
		aller(REGLAGES)
	elif id == 10:
		_commencer()
	elif id == 11:
		quit_requested.emit()


func _menu_selection_choisi(id: int) -> void:
	if id == 0:
		param.selectionner_tous()
	else:
		param.selectionner_meilleur(id - 10)
	_rafraichir()


## MenuPersonnageNouveau / Charger / Exporter / Supprimer
func _menu_perso_choisi(id: int) -> void:
	match id:
		0:
			_nouveau_heros()
		1:
			if not param.persos.is_empty():
				param.onglet_personnage = 1
				_rafraichir_personnage()
				aller(HEROS)
		2:
			DocumentsStastistiques.document_perso(param, self)
		5:
			_supprimer_perso()


## MenuPersonnageCompetencesAfficherToutes / Tri / Affichage, then LstPerso_Click
func _menu_competences_choisi(id: int) -> void:
	if id == 0:
		param.competences_afficher_toutes = not param.competences_afficher_toutes
	elif id >= 20:
		param.competences_affichage = id - 20
	elif id >= 10:
		param.competences_tri = id - 10
	_rafraichir_fiche()
	actualiser_menus()


## MenuAideBatiments..MenuDocumentsArtWorks
func _menu_listes_choisi(id: int) -> void:
	match id:
		0: Documents.batiments()
		1: Documents.bestiaire()
		2: Documents.objets()
		3: Documents.ressources()
		4: open_races_requested.emit()
		5: Documents.peuples()
		6: DocumentsStastistiques.afficher(self)
		7: Documents.artworks()


## MenuOptionParametres / MenuOptionMusique (the session only, as Definir_JouerMusique)
func _menu_options_choisi(id: int) -> void:
	if id == 0:
		open_options_requested.emit()
		return
	var audio: VendettaAudio = VendettaAudio.get_singleton()
	if audio == null:
		return
	var jouer: bool = not audio.music_enabled
	VendettaAudio.apply_settings(jouer, audio.sfx_enabled, audio.music_volume_db, audio.sfx_volume_db)
	if jouer:
		VendettaAudio.play_music_mood("Menu", false, true)   # Musique.Jouer_Musique 0
	actualiser_menus()


## MenuAideResume (Document_Resume = LstPerso_Click) / Manuel / A propos
func _menu_aide_choisi(id: int) -> void:
	match id:
		0:
			if param.indice_perso >= 0:
				param.cliquer_perso(param.indice_perso)
			_rafraichir()
		1:
			open_help_requested.emit()
		2:
			about_requested.emit()


func _popup(menu: PopupMenu, source: Control, pos: Vector2) -> void:
	menu.position = Vector2i(source.get_screen_position() + pos)
	menu.popup()


# ---------------------------------------------------------------- monde
func _construire_monde(parent: Control) -> void:
	_onglets_monde = TabContainer.new()
	_onglets_monde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onglets_monde.tabs_visible = false   # chosen at the step before
	_onglets_monde.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	parent.add_child(_onglets_monde)
	for cle in ["BandeCampagne", "BandePersonnaliser", "BandeBataille", "BandeScenario", "BandeSauvegarde"]:
		var p := HBoxContainer.new()
		p.name = _t(cle, cle)
		p.add_theme_constant_override("separation", 10)
		_onglets_monde.add_child(p)
		_pages.append(p)
	_onglets_monde.tab_changed.connect(func(i: int) -> void:
		if not _maj:
			_selectionner_onglet(i))
	# FrameCampagnes
	var vc1 := _section(_pages[0], _d("La campagne", "The campaign"), 1.0)
	_lst_campagnes = _liste(vc1, 100)
	_lst_campagnes.item_selected.connect(func(i: int) -> void:
		param.choisir_campagne(i)
		_rafraichir())
	_lbl_desc_campagne = _description(vc1)
	var vc2 := _section(_pages[0], _d("Le scénario", "The scenario"), 1.0)
	_lst_scenarios_campagne = _liste(vc2, 100)
	_lst_scenarios_campagne.item_selected.connect(func(i: int) -> void:
		param.choisir_scenario_campagne(i)
		_rafraichir())
	_lbl_desc_scenario_campagne = _description(vc2)
	_construire_cadre_monde()
	_construire_cadre_fiefs()
	_construire_cadre_armees()
	_construire_cadre_charger_monde()


## A description (TxtDescription*): a wrapped text that scrolls in the space
## it gets, as VB's multi-line TextBox, instead of making the panel taller
## (Le 4e age.txt keeps its second paragraph 18 blank lines down)
func _description(parent: Control) -> Label:
	var defil := ScrollContainer.new()
	defil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.custom_minimum_size = Vector2(200, 60)
	parent.add_child(defil)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.add_child(l)
	return l


## What the setting `nom_c` changes, on its name and on its control
func _aider(c: Control, nom_c: String) -> void:
	if AIDES.has(nom_c):
		c.tooltip_text = _d(AIDES[nom_c][0], AIDES[nom_c][1])
		if c is Label:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.mouse_entered.connect(func() -> void: _lbl_aide.text = c.tooltip_text)


func _combo(parent: Control, nom_c: String, legende: String, action: Callable) -> OptionButton:
	_aider(_etiquette(parent, legende), nom_c)
	var o := OptionButton.new()
	_aider(o, nom_c)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Not as wide as its longest choice (the default): cut in the button, whole
	# in its list, so two rules fit side by side in a 1024-wide view
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size.x = 60
	o.item_selected.connect(func(i: int) -> void:
		if not _maj:
			action.call(i)
			_rafraichir())
	parent.add_child(o)
	_combos[nom_c] = o
	return o


func _curseur(parent: Control, nom_c: String, legende: String, action: Callable) -> void:
	_aider(_etiquette(parent, legende), nom_c)
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := HSlider.new()
	s.step = 1
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(80, 0)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_aider(s, nom_c)
	var l := Label.new()
	l.custom_minimum_size = Vector2(36, 0)
	s.value_changed.connect(func(v: float) -> void:
		if not _maj:
			action.call(int(v))
			_rafraichir())
	h.add_child(s)
	h.add_child(l)
	parent.add_child(h)
	_curseurs[nom_c] = [s, l]


## FrameMonde (shared by Monde personnalisé and Champ de bataille)
func _construire_cadre_monde() -> void:
	_cadre_monde = HBoxContainer.new()
	_cadre_monde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cadre_monde.size_flags_stretch_ratio = 1.55
	_cadre_monde.add_theme_constant_override("separation", 10)
	var vc := _section(_cadre_monde, _d("La carte", "The map"), 1.0)
	var hc := HBoxContainer.new()
	vc.add_child(hc)
	_opt_carte = _radios(hc, [_d("Inventée", "Made up"), _d("Toute faite", "Ready-made")], func(i: int) -> void:
		param.choisir_option_carte(i)
		_rafraichir())
	_cadre_carte_generee = GridContainer.new()
	_cadre_carte_generee.columns = 2
	vc.add_child(_cadre_carte_generee)
	var g := _cadre_carte_generee
	_combo(g, "taille", _t("EtiquetteMondeTaille", "Taille :"), func(i: int) -> void: param.choisir_taille(i))
	_combo(g, "terrain", _t("EtiquetteMondeTerrain", "Relief :"), func(i: int) -> void: param.terrain = i)
	_combo(g, "ressources", _t("EtiquetteMondeRessources", "Ressources :"), func(i: int) -> void: param.choisir_ressources(i))
	_curseur(g, "largeur", _t("EtiquetteMondeLargeur", "Largeur :"), func(v: int) -> void: param.largeur.z = v)
	_curseur(g, "hauteur", _t("EtiquetteMondeHauteur", "Hauteur :"), func(v: int) -> void: param.hauteur.z = v)
	_curseur(g, "arbres", _d("Gisements :", "Deposits :"), func(v: int) -> void: param.nombre_arbres.z = v)
	_cadre_carte_chargee = VBoxContainer.new()
	_cadre_carte_chargee.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vc.add_child(_cadre_carte_chargee)
	_lst_cartes = _liste(_cadre_carte_chargee, 110)
	_lst_cartes.custom_minimum_size.x = 150
	_lst_cartes.item_selected.connect(func(i: int) -> void:
		param.choisir_carte(i)
		_rafraichir())
	_img_carte = TextureRect.new()
	_img_carte.custom_minimum_size = Vector2(110, 110)
	_img_carte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_carte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cadre_carte_chargee.add_child(_img_carte)
	_lbl_desc_carte = _description(_cadre_carte_chargee)
	_chk_brouillard = CheckBox.new()   # not in VB
	_chk_brouillard.text = _t("BoutonMondeBrouillard", "Brouillard de guerre")
	_chk_brouillard.tooltip_text = _d("La carte se découvre en l'explorant, et on ne voit l'ennemi que de près.", "The map is uncovered by exploring, and enemies are seen only from near.")
	_chk_brouillard.toggled.connect(func(b: bool) -> void:
		if not _maj:
			param.brouillard = b)
	vc.add_child(_chk_brouillard)
	var vr := _section(_cadre_monde, _d("Les règles", "The rules"), 1.1)
	var g2 := GridContainer.new()
	g2.columns = 2
	vr.add_child(g2)
	_combo(g2, "epoque", _t("EtiquetteMondeEpoqueDepart", "Epoque de départ :"), func(i: int) -> void: param.epoque = i)
	_combo(g2, "ressources_depart", _t("EtiquetteMondeRessourcesDepart", "Ressources de départ :"), func(i: int) -> void: param.ressource_depart = i)
	_combo(g2, "vitesse_epoque", _t("EtiquetteMondeChangementEpoque", "Changement d'époque :"), func(i: int) -> void: param.vitesse_epoque = i)
	_combo(g2, "difficulte", _t("EtiquetteMondeDifficulte", "Difficulté :"), func(i: int) -> void: param.difficulte = i)
	_combo(g2, "resurrection_nombre", _t("EtiquetteMondeResurrectionsNombre"), func(i: int) -> void: param.resurrection_nombre = i)
	_combo(g2, "resurrection_vitesse", _t("EtiquetteMondeResurrectionsVitesse"), func(i: int) -> void: param.resurrection_vitesse = i)

	var trait_aide := HSeparator.new()
	vr.add_child(trait_aide)
	_lbl_aide = _etiquette(vr, _d("Passez la souris sur un réglage pour savoir ce qu'il change.", "Move the mouse over a setting to know what it changes."))
	_lbl_aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_aide.custom_minimum_size.y = 76
	_lbl_aide.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM)


## FrameFiefs
func _construire_cadre_fiefs() -> void:
	_cadre_fiefs = VBoxContainer.new()
	_cadre_fiefs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _section(_cadre_fiefs, _d("Les peuples", "The peoples"), 1.0)
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	_curseur(g, "fiefs", _t("EtiquetteFiefsNombre", "Nombre de peuples :"), func(n: int) -> void: param.definir_nombre_peuples(n))
	_combo(g, "intelligence", _t("EtiquetteMondeIntelligence", "Intelligence de l'IA :"), func(i: int) -> void: param.intelligence = i)
	_combo(g, "repaires", _t("EtiquetteMondeRepaires", "Repaires de monstres :"), func(i: int) -> void: param.repaires = i)
	_chk_equilibre = CheckBox.new()
	_chk_equilibre.text = _d("Autant de villageois pour tous", "As many villagers for all")
	_chk_equilibre.toggled.connect(func(b: bool) -> void:
		if not _maj:
			param.definir_equilibre(b)
			_rafraichir())
	v.add_child(_chk_equilibre)
	var entete := HBoxContainer.new()
	v.add_child(entete)
	for d in [["", 46], [_d("Villageois", "Villagers"), 132], [_d("Peuple", "People"), 112], [_d("Camp", "Side"), 50]]:
		var l := _etiquette(entete, d[0])
		l.custom_minimum_size.x = d[1]
		l.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM)
		if d[1] == 112:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if d[1] == 50:
			l.tooltip_text = _d("Les peuples du même camp sont alliés.", "Peoples on the same side are allies.")
			l.mouse_filter = Control.MOUSE_FILTER_PASS
	var defil := ScrollContainer.new()
	defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Grows with the screen; the floor keeps FrmParam within a 720-high view
	defil.custom_minimum_size = Vector2(0, 90)
	v.add_child(defil)
	var lignes := VBoxContainer.new()
	lignes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defil.add_child(lignes)
	for i in range(param.fiefs.y):
		var h := HBoxContainer.new()
		lignes.add_child(h)
		var n := _etiquette(h, str(i + 1))
		n.custom_minimum_size.x = 46
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(92, 0)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.min_value = param.villageois_min
		s.max_value = param.villageois_max
		s.step = 1
		var k: int = i
		h.add_child(s)
		var lv := _etiquette(h, "")
		lv.custom_minimum_size.x = 36
		s.value_changed.connect(func(v: float) -> void:
			if not _maj:
				param.definir_villageois(k, int(v))
				_rafraichir())
		var cp := OptionButton.new()
		cp.custom_minimum_size.x = 112
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.fit_to_longest_item = false
		cp.clip_text = true
		for np in param.noms_peuples:
			cp.add_item(np)
		cp.item_selected.connect(func(x: int) -> void:
			if not _maj:
				param.peuples[k] = x)
		h.add_child(cp)
		var ce := OptionButton.new()
		for j in range(param.fiefs.y):
			ce.add_item(str(j + 1))
		ce.disabled = i == 0   # ComboEquipe(0).Enabled = False
		ce.item_selected.connect(func(x: int) -> void:
			if not _maj:
				param.equipes[k] = x)
		h.add_child(ce)
		_lignes_fiefs.append(h)
	_lbl_total = _etiquette(v, "")


## FrameArmees
func _construire_cadre_armees() -> void:
	_cadre_armees = VBoxContainer.new()
	_cadre_armees.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cadre_armees.add_theme_constant_override("separation", 8)
	for i in range(param.armees.size()):
		var v := _section(_cadre_armees, [_d("Votre armée", "Your army"), _d("L'armée ennemie", "The enemy army")][mini(i, 1)], 1.0)
		var g := GridContainer.new()
		g.columns = 2
		v.add_child(g)
		var k: int = i
		_curseur(g, "soldats%d" % i, _t("EtiquetteArmeeNombre"), func(x: int) -> void: param.definir_soldats(k, x))
		var cp := _combo(g, "armee%d" % i, _t("EtiquetteArmeePeuple"), func(x: int) -> void: param.armees[k]["peuple"] = x)
		for np in param.noms_peuples:
			cp.add_item(np)
		var eq := CheckBox.new()
		eq.text = _d("Choisir son équipement", "Choose its equipment")
		eq.name = "Equipement"
		eq.toggled.connect(func(b: bool) -> void:
			if not _maj:
				param.armees[k]["equipement"] = b
				_rafraichir())
		v.add_child(eq)
		var defil := ScrollContainer.new()
		defil.name = "Objets"
		defil.size_flags_vertical = Control.SIZE_EXPAND_FILL
		defil.custom_minimum_size = Vector2(0, 64)
		v.add_child(defil)
		var lo := VBoxContainer.new()
		defil.add_child(lo)
		for j in range(param.objets_armee.size()):
			var c := CheckBox.new()
			c.text = param.objets_armee[j]
			var jj: int = j
			c.toggled.connect(func(b: bool) -> void:
				if not _maj:
					param.armees[k]["objets"][jj] = b)
			lo.add_child(c)


## FrameChargerMonde (Charger scénario / Charger partie)
func _construire_cadre_charger_monde() -> void:
	_cadre_charger_monde = HBoxContainer.new()
	_cadre_charger_monde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cadre_charger_monde.add_theme_constant_override("separation", 10)
	var v := _section(_cadre_charger_monde, _d("Choisissez", "Choose"), 1.0)
	_lbl_sans_monde = _etiquette(v, _d("Aucune partie sauvegardée pour l'instant.", "No saved game yet."))
	_lst_mondes = _liste(v, 160)
	_lst_mondes.item_selected.connect(func(i: int) -> void:
		param.choisir_monde(i)
		_rafraichir())
	_lst_mondes.item_clicked.connect(func(_i: int, pos: Vector2, bouton: int) -> void:
		if bouton == MOUSE_BUTTON_RIGHT:   # LstMonde_MouseDown: PopupMenu MenuMonde
			_popup(_menu_monde, _lst_mondes, pos))
	var d := _section(_cadre_charger_monde, _d("Aperçu", "Preview"), 1.0)
	_img_monde = TextureRect.new()
	_img_monde.custom_minimum_size = Vector2(200, 150)
	_img_monde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_monde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d.add_child(_img_monde)
	_lbl_desc_monde = _description(d)
	_menu_monde = creer_menu("monde")
	add_child(_menu_monde)


# ================================================================ rafraîchir
func _selectionner_onglet(i: int) -> void:
	param.selectionner_onglet(i)
	# FrameMonde / FrameChargerMonde follow the selected tab
	var page: HBoxContainer = _pages[param.type_partie]
	for cadre in [_cadre_monde, _cadre_fiefs, _cadre_armees, _cadre_charger_monde]:
		if cadre.get_parent() != null:
			cadre.get_parent().remove_child(cadre)
	match param.type_partie:
		ParamPartie.NOUVEAU_MONDE:
			page.add_child(_cadre_monde)
			page.add_child(_cadre_fiefs)
		ParamPartie.NOUVELLE_BATAILLE:
			page.add_child(_cadre_monde)
			page.add_child(_cadre_armees)
		ParamPartie.CHARGER_SCENARIO, ParamPartie.CHARGER_MONDE:
			page.add_child(_cadre_charger_monde)
	_rafraichir()


func _remplir_combo(o: OptionButton, items: Array, choix: int) -> void:
	if o.item_count != items.size():
		o.clear()
		for it in items:
			o.add_item(str(it.get("nom", "")) if it is Dictionary else str(it))
	if choix >= 0 and choix < o.item_count:
		o.select(choix)


func _remplir_liste(l: ItemList, items: Array, choix: int) -> void:
	var meme: bool = l.item_count == items.size()
	if meme:
		for i in range(items.size()):
			if l.get_item_text(i) != str(items[i]):
				meme = false
				break
	if not meme:
		l.clear()
		for it in items:
			l.add_item(str(it))
	if choix >= 0 and choix < l.item_count:
		l.select(choix)
		l.ensure_current_is_visible()
	else:
		l.deselect_all()


func _regler_curseur(nom_c: String, v: Vector3i) -> void:
	var c: Array = _curseurs[nom_c]
	var s: HSlider = c[0]
	s.min_value = v.x
	s.max_value = v.y
	s.value = v.z
	(c[1] as Label).text = str(v.z)


func _rafraichir() -> void:
	_maj = true
	if _onglets_monde.current_tab != param.type_partie:
		_onglets_monde.current_tab = param.type_partie
		if _cadre_monde.get_parent() == null and _cadre_charger_monde.get_parent() == null:
			_maj = false
			_selectionner_onglet(param.type_partie)
			return
	if _cadre_monde.get_parent() == null and _cadre_charger_monde.get_parent() == null and param.type_partie != ParamPartie.CAMPAGNES:
		_maj = false
		_selectionner_onglet(param.type_partie)
		return
	# Campagnes
	_remplir_liste(_lst_campagnes, param.campagnes, param.campagne)
	_remplir_liste(_lst_scenarios_campagne, param.scenarios_campagne, param.scenario_campagne)
	_lbl_desc_campagne.text = param.description_campagne
	_lbl_desc_scenario_campagne.text = param.description_scenario_campagne
	# FrameMonde
	_opt_carte[0].button_pressed = param.option_carte == 0
	_opt_carte[1].button_pressed = param.option_carte == 1
	_opt_carte[1].disabled = not param.option_carte_choisir_active
	_cadre_carte_generee.visible = param.option_carte == 0
	_cadre_carte_chargee.visible = param.option_carte == 1
	_remplir_liste(_lst_cartes, param.cartes, param.carte)
	var ap: String = param.apercu_carte()
	_img_carte.texture = load(ap) as Texture2D if ap != "" else null
	_lbl_desc_carte.text = param.description_carte
	_remplir_combo(_combos["taille"], param.tailles, param.taille)
	_remplir_combo(_combos["terrain"], param.terrains, param.terrain)
	_remplir_combo(_combos["ressources"], param.ressources, param.ressource)
	_remplir_combo(_combos["epoque"], param.epoques, param.epoque)
	_remplir_combo(_combos["ressources_depart"], param.ressources_depart, param.ressource_depart)
	_remplir_combo(_combos["vitesse_epoque"], param.vitesses_epoque, param.vitesse_epoque)
	_remplir_combo(_combos["repaires"], param.choix_repaires, param.repaires)
	_remplir_combo(_combos["intelligence"], param.choix_intelligence, param.intelligence)
	_remplir_combo(_combos["difficulte"], param.difficultes, param.difficulte)
	_remplir_combo(_combos["resurrection_nombre"], param.resurrections_nombre, param.resurrection_nombre)
	_remplir_combo(_combos["resurrection_vitesse"], param.resurrections_vitesse, param.resurrection_vitesse)
	_regler_curseur("largeur", param.largeur)
	_regler_curseur("hauteur", param.hauteur)
	_regler_curseur("arbres", param.nombre_arbres)
	# FrameFiefs
	_regler_curseur("fiefs", param.fiefs)
	(_curseurs["fiefs"][0] as HSlider).editable = param.fiefs_actif
	_chk_equilibre.button_pressed = param.equilibre
	_chk_brouillard.button_pressed = param.brouillard
	_chk_brouillard.visible = param.type_partie == ParamPartie.NOUVEAU_MONDE   # not on the battlefield
	for i in range(_lignes_fiefs.size()):
		var h: HBoxContainer = _lignes_fiefs[i]
		h.visible = i < param.fiefs.z
		var vous: bool = param.nom != "" and i == param.equipes.find(param.perso.fief_id)   # the first people on the hero's side
		(h.get_child(0) as Label).text = _d("Vous", "You") if vous else str(i + 1)
		(h.get_child(0) as Label).add_theme_color_override("font_color", ThemeFactory.COL_GOLD if vous else ThemeFactory.COL_TEXT)
		(h.get_child(1) as HSlider).value = param.villageois[i]
		(h.get_child(2) as Label).text = str(param.villageois[i])
		(h.get_child(3) as OptionButton).select(param.peuples[i])
		(h.get_child(4) as OptionButton).select(param.equipes[i])
	_lbl_total.text = _t("EtiquetteFiefsTotal", "Total : ") + str(param.total_villageois())
	# FrameArmees
	for i in range(param.armees.size()):
		var a: Dictionary = param.armees[i]
		_regler_curseur("soldats%d" % i, a["soldats"])
		(_combos["armee%d" % i] as OptionButton).select(int(a["peuple"]))
		var v: VBoxContainer = _cadre_armees.get_child(i).get_child(0)
		(v.get_node("Equipement") as CheckBox).button_pressed = bool(a["equipement"])
		var objets: ScrollContainer = v.get_node("Objets")
		objets.visible = bool(a["equipement"])   # CheckEquipementArmee_Click
		var lo: VBoxContainer = objets.get_child(0)
		for j in range(lo.get_child_count()):
			(lo.get_child(j) as CheckBox).button_pressed = bool(a["objets"][j])
	# FrameChargerMonde
	_remplir_liste(_lst_mondes, param.mondes, param.monde)
	_lbl_desc_monde.text = param.description_monde
	var am: String = param.apercu_monde()
	_img_monde.texture = ImageTexture.create_from_image(Image.load_from_file(am)) if am != "" else null
	_img_monde.visible = am != ""
	_lbl_sans_monde.visible = param.mondes.is_empty()
	_lst_mondes.visible = not param.mondes.is_empty()
	for i in range(_cartes_partie.size()):
		_cartes_partie[i].set_pressed_no_signal(i == param.type_partie)
	_maj = false
	_rafraichir_personnage()


func _rafraichir_personnage() -> void:
	_maj = true
	_onglets_perso.current_tab = param.onglet_personnage
	# LstPerso
	var meme: bool = _lst_perso.item_count == param.persos.size()
	if meme:
		for i in range(param.persos.size()):
			meme = meme and _lst_perso.get_item_text(i) == param.persos[i]
	if not meme:
		_lst_perso.clear()
		for p in param.persos:
			_lst_perso.add_item(p)
	for i in range(param.persos.size()):
		if param.selection[i]:
			_lst_perso.select(i, false)
		else:
			_lst_perso.deselect(i)
	var n: int = param.nombre_personnages()
	_lbl_nombre_persos.visible = n > 1
	_lbl_nombre_persos.text = "%d %s" % [n, GameDB.tr_ui("EtiquettePersonnages")]
	_btn_supprimer.disabled = param.persos.is_empty()
	_lst_perso.visible = not param.persos.is_empty()
	_lbl_sans_heros.visible = param.persos.is_empty()
	_btn_nouveau.set_pressed_no_signal(param.onglet_personnage == 0)
	_maj = false
	_rafraichir_fiche()
	_rafraichir_nouveau()
	_rafraichir_resumes()
	actualiser_menus()


## What is chosen at each step, and what is missing to play
func _rafraichir_resumes() -> void:
	var sans: bool = param.persos.is_empty() or param.nom == ""
	_resumes[HEROS].text = _d("À créer", "To be created") if sans else "%s, %s, %s %s" % [param.nom,
		GameDB.get_race_name(param.perso.race_idx, param.perso.female).to_lower(), _d("niveau", "level"), param.niveau_texte()[0]]
	_resumes[PARTIE].text = nom_partie(param.type_partie)
	var r: String = ""
	match param.type_partie:
		ParamPartie.CAMPAGNES:
			r = param.scenarios_campagne[param.scenario_campagne] if param.scenario_campagne >= 0 else ""
		ParamPartie.NOUVEAU_MONDE, ParamPartie.NOUVELLE_BATAILLE:
			var carte: String = param.cartes[param.carte] if param.option_carte == 1 and param.carte >= 0 else param.terrains[param.terrain]
			var qui: String = _d("%d peuples", "%d peoples") % param.fiefs.z if param.type_partie == ParamPartie.NOUVEAU_MONDE \
				else _d("%d contre %d", "%d against %d") % [param.armees[0]["soldats"].z, param.armees[1]["soldats"].z]
			r = "%s, %s" % [carte, qui]
		_:
			r = param.mondes[param.monde] if param.monde >= 0 and param.monde < param.mondes.size() else ""
	_resumes[REGLAGES].text = r if r != "" else _d("Rien à charger", "Nothing to load")
	_btn_jouer.disabled = not param.commencer_actif()
	_lbl_manque.text = ""
	if param.persos.is_empty():
		_lbl_manque.text = _d("Créez un héros pour pouvoir jouer.", "Create a hero to play.")
	elif _btn_jouer.disabled:
		_lbl_manque.text = _d("Il n'y a rien à charger ici.", "There is nothing to load here.")


func _rafraichir_fiche() -> void:
	_maj = true
	_fiche.visible = param.nom != "" and not param.persos.is_empty()
	if _fiche.visible:
		var p: VendettaCharacter = param.perso
		_lbl_nom.text = param.nom
		# ImgLocker(1) for a protected hero, ImgLocker(0) otherwise
		_lbl_verrou.text = "🔒" if p.protege else "🔓"
		_lbl_verrou.tooltip_text = _t("ImageCadenatOuvert") if p.protege else _t("ImageCadenatFerme")
		_lbl_verrou.mouse_filter = Control.MOUSE_FILTER_PASS
		_lbl_ia.visible = p.choose_ai
		var niv: Array[String] = param.niveau_texte()
		_lbl_infos.text = "%s %s   %s %s\n%s %s\n%s %s\n%s %s" % [
			GameDB.tr_ui("EtiquetteNiveau") + " :", niv[0], GameDB.tr_ui("EtiquetteNivPlus"), niv[1],
			GameDB.tr_ui("EtiquetteRace") + " :", GameDB.get_race_name(p.race_idx, p.female),
			GameDB.tr_ui("EtiquetteSexe") + " :", GameDB.tr_ui("EtiquetteFeminin" if p.female else "EtiquetteMasculin"),
			GameDB.tr_ui("EtiquetteMetier") + " :", p.metier()]
		var c: Array[String] = param.caracteristiques()
		for i in range(6):
			_lbl_carac[i].text = c[i]
		_combo_equipe.select(clampi(p.fief_id, 0, _combo_equipe.item_count - 1))
		_onglets_fichiers.current_tab = param.onglet_fiche
		var imposee: bool = param.apparence_imposee()
		_opt_apparence[0].button_pressed = not (p.choose_appearance or imposee)
		_opt_apparence[1].button_pressed = p.choose_appearance or imposee
		_opt_apparence[0].disabled = imposee
		_opt_apparence[1].disabled = imposee
		_boite_couches.visible = _opt_apparence[0].button_pressed
		if _boite_couches.visible:
			_remplir_couches()
		var fichiers: Array[String] = param.fichiers_apparence()
		_remplir_liste(_lst_fichiers_apparence, param.noms_apparence(), fichiers.find(Tenues.moderne(p.race_sprite_file, fichiers)))
		_angles.queue_redraw()
		_lst_fichiers_apparence.visible = _opt_apparence[1].button_pressed
		var choix_ia: int = 2 if p.choose_ai_script else (1 if p.choose_ai else 0)
		for i in range(3):
			_opt_ia[i].button_pressed = i == choix_ia
		_opt_ia[2].visible = false   # FichiersIAScripts: no IAScripts folder
		_lst_ia.visible = choix_ia == 1
		var ia: int = GameDB.ai_player_list.find(p.ai_file)
		if ia >= 0:
			_lst_ia.select(ia)
		_remplir_liste(_lst_competences, param.lignes_competences(), -1)
		_remplir_liste(_lst_bestiaire, param.lignes_bestiaire(), -1)
		var lt: Array[String] = param.lignes_tresors()
		for ch in _boite_tresors.get_children():
			_boite_tresors.remove_child(ch)
			ch.queue_free()
		for i in range(lt.size()):
			var cb := CheckBox.new()
			cb.text = lt[i]
			cb.button_pressed = i < param.tresors.size() and param.tresors[i]
			var k: int = i
			cb.toggled.connect(func(b: bool) -> void:
				if not _maj:
					param.definir_tresor(k, b)
					if param.message_fortune != "":
						_message(param.message_fortune, param.nom)
					_rafraichir_fiche())
			_boite_tresors.add_child(cb)
		var f: Vector2i = param.fortune()
		_lbl_fortune.text = "%s : %d\n%s : %d" % [GameDB.tr_ui("EtiquetteFortuneTotale"), f.x, GameDB.tr_ui("EtiquetteFortuneRestante"), f.y]
		_apercu.queue_redraw()
	_maj = false


## One "Cheveux  ◀ 12 / 45 ▶" per layer of the hero's look, two for the eyes
func _remplir_couches(grille: GridContainer = _grille_couches, apres: Callable = _rafraichir_fiche) -> void:
	for ch in grille.get_children():
		grille.remove_child(ch)
		ch.queue_free()
	var reglages: Array = param.reglages_apparence()
	for reglage: Array in reglages:
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grille.add_child(h)
		_etiquette(h, reglage[0]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for pas: int in [-1, 1]:
			var b := Button.new()
			b.text = "◀" if pas < 0 else "▶"
			b.disabled = reglage[2] < 2
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func() -> void:
				param.changer_reglage(reglage, pas)
				apres.call())
			h.add_child(b)
			if pas < 0:
				var n: Label = _etiquette(h, "%d / %d" % [reglage[3] + 1, reglage[2]] if reglage[3] >= 0 else "–")
				n.custom_minimum_size.x = 48
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_angles.queue_redraw()


func _rafraichir_nouveau() -> void:
	_maj = true
	var noms: Array = []
	for r in param.races_jouables:
		noms.append(GameDB.get_race_name(r, false))
	_remplir_liste(_lst_races, noms, param.race)
	if not param.races_jouables.is_empty():
		_lbl_race_description.text = str(GameDB.races[param.races_jouables[param.race]].get("description", ""))
		_portrait_race.texture = _composer.get_portrait(param.races_jouables[param.race])
	_opt_sexe[0].button_pressed = not param.feminin
	_opt_sexe[1].button_pressed = param.feminin
	_opt_sexe[0].disabled = param.sexe_impose
	_opt_sexe[1].disabled = param.sexe_impose
	_lbl_sexe_impose.visible = param.sexe_impose
	if param.onglet_personnage == 0 and not param.races_jouables.is_empty():
		_rafraichir_essai()
	var erreur: String = param.valider_nom(_txt_nom.text)
	_btn_creer.disabled = erreur != ""
	var vierge: bool = _txt_nom.text == ""   # nothing wrong yet: only what to do
	_lbl_erreur_nom.text = _d("Donnez-lui un nom.", "Give them a name.") if vierge else erreur
	_lbl_erreur_nom.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM if vierge else Color(1.0, 0.42, 0.36))
	_maj = false


## The look of the hero being made
func _rafraichir_essai() -> void:
	var p: VendettaCharacter = param.essai()
	var imposee: bool = param.apparence_imposee()
	var fixe: bool = p.choose_appearance or imposee
	for i in range(2):
		_opt_look[i].button_pressed = fixe == (i == 1)
		_opt_look[i].disabled = imposee
	_grille_essai.visible = not fixe
	_galerie.visible = fixe
	_lbl_tenue.text = ""
	if fixe:
		_remplir_galerie(p)
	else:
		_remplir_couches(_grille_essai, _rafraichir_nouveau)
	_angles_essai.queue_redraw()


## The ready-made heroes of the race and sex, all in sight, the chosen one named
func _remplir_galerie(p: VendettaCharacter) -> void:
	var fichiers: Array[String] = param.fichiers_apparence()
	var noms: Array[String] = param.noms_apparence()
	if _galerie_de != [p.race_idx, p.female]:
		_galerie_de = [p.race_idx, p.female]
		_modele_tenue.changer_race_personnage(p.race_idx)
		_modele_tenue.female = p.female
		_modele_tenue.choose_appearance = true
		for ch in _galerie.get_children():
			_galerie.remove_child(ch)
			ch.queue_free()
		for i in range(fichiers.size()):
			var b := Button.new()
			b.toggle_mode = true
			b.custom_minimum_size = CASE_GALERIE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = noms[i]
			var f: String = fichiers[i]
			b.pressed.connect(func() -> void:
				param.choisir_apparence(true, f)
				_rafraichir_nouveau())
			b.draw.connect(func() -> void: _dessiner_tenue(b, f))
			_galerie.add_child(b)
	var choisi: int = fichiers.find(Tenues.moderne(p.race_sprite_file, fichiers))
	for i in range(_galerie.get_child_count()):
		(_galerie.get_child(i) as Button).set_pressed_no_signal(i == choisi)
	if choisi >= 0:
		_lbl_tenue.text = noms[choisi]


func _dessiner_tenue(b: Button, fichier: String) -> void:
	_modele_tenue.race_sprite_file = fichier
	_modele_tenue.facing = 3
	_modele_tenue.walk_step = _pas_apercu if b.button_pressed or b.is_hovered() else 1
	var t: Vector2 = _composer.taille(_modele_tenue)
	var k: float = minf(b.size.x / t.x, (b.size.y - 6.0) / t.y)
	b.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	_composer.draw_character(b, _modele_tenue, Vector2(b.size.x / k * 0.5 - _modele_tenue.width * 0.5, (b.size.y - 3.0) / k - _modele_tenue.height), 1.0, 0)
	b.draw_set_transform(Vector2.ZERO)


# ================================================================ actions
## LstPerso_Click
func _clic_perso(i: int) -> void:
	if _maj:
		return
	for k in range(param.persos.size()):
		param.selection[k] = _lst_perso.is_selected(k)
	param.cliquer_perso(i)
	param.onglet_personnage = 1
	_rafraichir()


## CmdSupprimerPerso_Click: one hero, or the selected ones, after a confirmation
func _supprimer_perso() -> void:
	if param.persos.is_empty():
		return
	var d := ConfirmationDialog.new()
	d.title = "Confirmation de la suppression du personnage"
	if param.nombre_personnages() <= 1:
		d.dialog_text = "Etes-vous sûr de vouloir effacer %s ?" % param.persos[param.indice_perso]
	else:
		d.dialog_text = "Etes-vous sûr de vouloir effacer les personnages sélectionés  ?"
	d.confirmed.connect(func() -> void:
		param.supprimer_persos()
		_rafraichir()
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


func _message(texte: String, titre: String) -> void:
	var d := AcceptDialog.new()
	d.title = titre
	d.dialog_text = texte
	d.confirmed.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


## MDIFrmMain.MenuMonde
func _menu_monde_choisi(id: int) -> void:
	if param.monde < 0 or param.monde >= param.mondes.size():
		return
	var n: String = param.mondes[param.monde]
	var scenario: bool = param.type_partie == ParamPartie.CHARGER_SCENARIO
	match id:
		0:   # Monde_Changer_Nom (InputBox). For a scenario VB copies from CheminScenario,
			# which lacks the language folder: the copy and the deletion fail, nothing changes.
			var d := ConfirmationDialog.new()
			d.title = "Changer le nom du monde"
			var v := VBoxContainer.new()
			var l := Label.new()
			l.text = "Entrez le nouveau nom du monde : \n" + n
			v.add_child(l)
			var e := LineEdit.new()
			e.text = n
			v.add_child(e)
			d.add_child(v)
			d.confirmed.connect(func() -> void:
				if not scenario:
					SaveManager.renommer_monde(n, e.text)
				param.actualiser_liste_mondes()
				_rafraichir()
				d.queue_free())
			d.canceled.connect(d.queue_free)
			add_child(d)
			d.popup_centered(Vector2i(360, 120))
		1:   # Monde_Changer_Commentaires (Editer_Texte); a scenario's path is wrong: an empty new text
			_editer_texte("" if scenario else SaveManager.lire_texte_monde(n), func(t: String) -> void:
				if not scenario:
					SaveManager.ecrire_texte_monde(n, t)
					param.choisir_monde(param.monde)
				_rafraichir())
		2:   # Scenario_Editer
			var f := FileAccess.open(GameDB.get_scenario_path(n), FileAccess.READ)
			_editer_texte(f.get_as_text() if f != null else "", Callable())
		3:   # MenuMondeSupprimer (Monde_Supprimer fails on a scenario's path)
			var d := ConfirmationDialog.new()
			d.title = _t("TitreEffacerMonde")
			d.dialog_text = _t("MessageEffacerMonde") + " " + n + " ?"
			d.confirmed.connect(func() -> void:
				if not scenario:
					SaveManager.delete_world(n)
				param.actualiser_liste_mondes()
				_rafraichir()
				d.queue_free())
			d.canceled.connect(d.queue_free)
			add_child(d)
			d.popup_centered()


## Editer_Texte (Notepad): editable when a callback saves it
func _editer_texte(texte: String, enregistrer_texte: Callable) -> void:
	var d := ConfirmationDialog.new() if enregistrer_texte.is_valid() else AcceptDialog.new()
	var t := TextEdit.new()
	t.text = texte
	t.editable = enregistrer_texte.is_valid()
	t.custom_minimum_size = Vector2(560, 360)
	d.add_child(t)
	d.confirmed.connect(func() -> void:
		if enregistrer_texte.is_valid():
			enregistrer_texte.call(t.text)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered()


## CmdCommencer_Click
func _commencer() -> void:
	if not param.commencer_actif():
		return
	param.remplir_config(GameConfig)
	param.enregistrer()
	launch_requested.emit()


func _dessiner_apercu() -> void:
	if param.nom == "":
		return
	var p: VendettaCharacter = param.perso
	p.facing = 3
	p.walk_step = _pas_apercu
	var place: Vector2 = _apercu.custom_minimum_size
	var t: Vector2 = _composer.taille(p)
	var k: float = minf(place.x / t.x, place.y / t.y)
	_apercu.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	_composer.draw_character(_apercu, p, Vector2(place.x / k * 0.5 - p.width * 0.5, place.y / k - p.height), 1.0, 0)
