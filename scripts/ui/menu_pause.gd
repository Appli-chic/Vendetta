class_name MenuPause
extends Control
## In-game pause menu (Escape): Reprendre, Options, Sauvegarder le monde,
## Quitter. Not in VB, where Escape (ToucheQuitter) only asked "quit?" and
## frmOptions was reached from the menus outside a game. It hosts the same
## OptionsWindow as the main menu. The caller pauses the game while it shows.

signal reprise                 # closed: the game goes on
signal sauvegarde_demandee     # BoutonsMenu(0)
signal quitter_confirme        # FenetreConfirmation(0) answered yes
signal options_fermees(langue_changee: bool)

var _fond: ColorRect
var _cadre: PanelContainer
var _menu: VBoxContainer
var _confirmation: VBoxContainer
var _btn_sauver: Button
var options: OptionsWindow


static func _tl(fr: String, en: String) -> String:
	return en if GameDB.lang_idx == 1 else fr


## "Quitter (Esc)" -> "Quitter": the key hint of the VB tooltips
static func _sans_touche(texte: String) -> String:
	var i: int = texte.rfind(" (")
	return texte.substr(0, i) if i > 0 and texte.ends_with(")") else texte


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing reaches the map or the HUD
	theme = ThemeFactory.build_theme()
	visible = false

	_fond = ColorRect.new()
	_fond.color = Color(0.0, 0.0, 0.0, 0.55)
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fond)

	_cadre = PanelContainer.new()
	_cadre.add_theme_stylebox_override("panel", _fond_opaque())
	_cadre.custom_minimum_size = Vector2(300, 0)
	add_child(_cadre)
	var pile := VBoxContainer.new()
	_cadre.add_child(pile)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	pile.add_child(_menu)
	var titre := Label.new()
	titre.text = "Pause"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	titre.add_theme_font_size_override("font_size", 20)
	_menu.add_child(titre)
	_bouton(_menu, _tl("Reprendre", "Resume"), fermer)
	_bouton(_menu, str(GameDB.tr_ui("MenuOptions", _tl("Options", "Settings"))).replace("&", ""), ouvrir_options)
	var sauver: String = GameDB.menu_tooltips[0] if GameDB.menu_tooltips.size() > 0 else ""
	_btn_sauver = _bouton(_menu, _sans_touche(sauver) if sauver != "" else _tl("Sauvegarder le monde", "Save the game"), func() -> void:
		sauvegarde_demandee.emit()
		fermer())
	var quitter: String = GameDB.menu_tooltips[1] if GameDB.menu_tooltips.size() > 1 else ""
	_bouton(_menu, _sans_touche(quitter) if quitter != "" else _tl("Quitter", "Quit"), _demander_confirmation)

	# FenetreConfirmation(0), inside the menu
	_confirmation = VBoxContainer.new()
	_confirmation.add_theme_constant_override("separation", 12)
	_confirmation.visible = false
	pile.add_child(_confirmation)
	var question := Label.new()
	question.text = GameDB.tr_iface("MessageConfirmationQuitter", "Voulez-vous vraiment quitter la partie ?")
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# a wrapped label is measured at its current width: without one it is a
	# word per line, and the frame took that height
	question.custom_minimum_size.x = 360
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirmation.add_child(question)
	var oui_non := HBoxContainer.new()
	oui_non.alignment = BoxContainer.ALIGNMENT_CENTER
	oui_non.add_theme_constant_override("separation", 12)
	_confirmation.add_child(oui_non)
	_bouton(oui_non, _tl("Oui", "Yes"), func() -> void: quitter_confirme.emit()).custom_minimum_size.x = 110
	_bouton(oui_non, _tl("Non", "No"), _retour_menu).custom_minimum_size.x = 110

	options = OptionsWindow.new()
	options.visible = false
	options.add_theme_stylebox_override("panel", _fond_opaque())
	options.grow_horizontal = Control.GROW_DIRECTION_BOTH
	options.grow_vertical = Control.GROW_DIRECTION_BOTH
	options.ferme.connect(_options_fermees)
	options.resized.connect(_centrer.bind(options))
	add_child(options)
	resized.connect(func() -> void:
		_centrer(_cadre)
		_centrer(options))


## The main menu's dialog frame: opaque, over a busy map
static func _fond_opaque() -> StyleBox:
	var fond := ThemeFactory.COL_PANEL
	fond.a = 1.0
	return ThemeFactory.make_box(fond, ThemeFactory.COL_GOLD_DIM, 2, 12, 12)


func _bouton(parent: Control, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size.y = 36
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Centred, no larger than the screen less a margin
func _centrer(c: Control) -> void:
	if c == null or not c.visible:
		return
	var vue: Vector2 = size if size.x > 0.0 else get_viewport_rect().size
	var mini: Vector2 = c.get_combined_minimum_size()
	var taille := Vector2(minf(maxf(c.custom_minimum_size.x, mini.x), maxf(240.0, vue.x - 24.0)),
		minf(maxf(c.custom_minimum_size.y, mini.y), maxf(200.0, vue.y - 24.0)))
	c.size = taille
	c.position = ((vue - taille) * 0.5).round()


func ouvrir(campagne: bool) -> void:
	_btn_sauver.visible = not campagne   # BoutonsMenu(0) is hidden in a campaign
	_retour_menu()
	options.visible = false
	show()
	_ajuster_cadre()
	(_menu.get_child(1) as Button).grab_focus()


func fermer() -> void:
	if not visible:
		return
	options.visible = false
	hide()
	reprise.emit()


## Escape: closes what is on top (options, the quit question, the menu)
func retour() -> void:
	if options.visible:
		options.hide()
		_options_fermees(false)
	elif _confirmation.visible:
		_retour_menu()
	else:
		fermer()


func ouvrir_options() -> void:
	_cadre.visible = false
	options.ouvrir()   # frmOptions.Form_Load
	_centrer(options)
	call_deferred("_centrer", options)


func _options_fermees(langue_changee: bool) -> void:
	_cadre.visible = true
	options_fermees.emit(langue_changee)
	_ajuster_cadre()


func _demander_confirmation() -> void:
	_menu.visible = false
	_confirmation.visible = true
	_ajuster_cadre()
	(_confirmation.get_child(1).get_child(1) as Button).grab_focus()   # "Non"


func _retour_menu() -> void:
	_confirmation.visible = false
	_menu.visible = true
	_ajuster_cadre()


## The frame as small as its content (menu or question), centred: now and
## once the layout has settled
func _ajuster_cadre() -> void:
	_cadre.reset_size()
	_centrer(_cadre)
	call_deferred("_reajuster_cadre")


func _reajuster_cadre() -> void:
	_cadre.reset_size()
	_centrer(_cadre)
