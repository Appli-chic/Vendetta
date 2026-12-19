class_name FenetreMultijoueur
extends PanelContainer
## The lobby (no server): host a game, or join one by address or from the
## LAN list, with the hero chosen on the setup screen. The host starts the
## game with the setup screen's settings; the friends' heroes are placed in
## the host's team.

signal commencer_demande()   # host: start with the setup screen's settings
signal ferme()

var _nom_heros: String = ""
var _heros: Dictionary = {}
var _lbl_heros: Label
var _port: SpinBox
var _adresse: LineEdit
var _btn_heberger: Button
var _btn_rejoindre: Button
var _btn_commencer: Button
var _btn_quitter_salon: Button
var _lst_lan: ItemList
var _lst_joueurs: ItemList
var _lbl_etat: Label


func _ready() -> void:
	custom_minimum_size = Vector2(620, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var titre := Label.new()
	titre.text = "Multijoueur"
	titre.add_theme_font_size_override("font_size", 18)
	v.add_child(titre)
	_lbl_heros = Label.new()
	v.add_child(_lbl_heros)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	# Host
	var hote := VBoxContainer.new()
	hote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hote)
	hote.add_child(_titre_section("Héberger une partie"))
	var lp := HBoxContainer.new()
	var et_port := Label.new()
	et_port.text = "Port :"
	lp.add_child(et_port)
	_port = SpinBox.new()
	_port.min_value = 1024
	_port.max_value = 65535
	_port.value = int(SaveManager.settings.get("net_port", SessionReseau.PORT_DEFAUT))
	lp.add_child(_port)
	hote.add_child(lp)
	_btn_heberger = Button.new()
	_btn_heberger.text = "Héberger"
	_btn_heberger.pressed.connect(_heberger)
	hote.add_child(_btn_heberger)
	# Join
	var rej := VBoxContainer.new()
	rej.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rej)
	rej.add_child(_titre_section("Rejoindre une partie"))
	_adresse = LineEdit.new()
	_adresse.placeholder_text = "Adresse de l'hôte (ex. 192.168.1.20)"
	_adresse.text = str(SaveManager.settings.get("net_adresse", ""))
	_adresse.text_submitted.connect(func(_t: String) -> void: _rejoindre())
	rej.add_child(_adresse)
	_btn_rejoindre = Button.new()
	_btn_rejoindre.text = "Rejoindre"
	_btn_rejoindre.pressed.connect(_rejoindre)
	rej.add_child(_btn_rejoindre)
	var et_lan := Label.new()
	et_lan.text = "Parties sur le réseau local (double-clic) :"
	rej.add_child(et_lan)
	_lst_lan = ItemList.new()
	_lst_lan.custom_minimum_size = Vector2(0, 72)
	_lst_lan.item_activated.connect(_rejoindre_lan)
	rej.add_child(_lst_lan)

	v.add_child(_titre_section("Joueurs (4 au plus)"))
	_lst_joueurs = ItemList.new()
	_lst_joueurs.custom_minimum_size = Vector2(0, 96)
	v.add_child(_lst_joueurs)
	_lbl_etat = Label.new()
	_lbl_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_etat.custom_minimum_size = Vector2(580, 0)
	v.add_child(_lbl_etat)
	var aide := Label.new()
	aide.text = "Sur Internet, l'hôte donne son adresse Internet à ses amis ; si son routeur n'ouvre pas le port tout seul, ouvrez-le en UDP, ou utilisez tous un réseau virtuel gratuit (Tailscale, ZeroTier) et l'adresse qu'il donne."
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aide.custom_minimum_size = Vector2(580, 0)
	aide.add_theme_font_size_override("font_size", 11)
	aide.modulate = Color(1, 1, 1, 0.75)
	v.add_child(aide)

	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(bas)
	_btn_quitter_salon = Button.new()
	_btn_quitter_salon.text = "Quitter le salon"
	_btn_quitter_salon.pressed.connect(func() -> void:
		Reseau.fermer()
		_actualiser())
	bas.add_child(_btn_quitter_salon)
	_btn_commencer = Button.new()
	_btn_commencer.text = "Commencer la partie"
	_btn_commencer.pressed.connect(func() -> void: commencer_demande.emit())
	bas.add_child(_btn_commencer)
	var fermer := Button.new()
	fermer.text = "Fermer"
	fermer.pressed.connect(func() -> void:
		Reseau.ecouter_lan(false)
		hide()
		ferme.emit())
	bas.add_child(fermer)

	Reseau.joueurs_changes.connect(_actualiser)
	Reseau.etat.connect(func(t: String) -> void: _lbl_etat.text = t)
	Reseau.termine.connect(func(raison: String) -> void:
		_lbl_etat.text = raison
		_actualiser())


func _titre_section(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	return l


## Shown with the hero selected on the setup screen
func ouvrir(nom_heros: String) -> void:
	_nom_heros = nom_heros
	_heros = SaveManager.load_character(nom_heros) if nom_heros != "" else {}
	_lbl_heros.text = ("Héros : " + nom_heros) if not _heros.is_empty() else "Choisissez d'abord un héros sur l'écran de partie."
	Reseau.ecouter_lan(true)
	show()
	_actualiser()


func _heberger() -> void:
	if _heros.is_empty():
		return
	SaveManager.settings["net_port"] = int(_port.value)
	SaveManager.save_settings()
	var e: Error = Reseau.heberger(_heros, int(_port.value))
	if e != OK:
		_lbl_etat.text = "Impossible d'héberger sur le port %d (déjà utilisé ?)" % int(_port.value)
	_actualiser()


func _rejoindre() -> void:
	var a: String = _adresse.text.strip_edges()
	if _heros.is_empty() or a == "":
		return
	var p: int = int(SaveManager.settings.get("net_port", SessionReseau.PORT_DEFAUT))
	if a.contains(":") and a.count(":") == 1:   # "address:port"
		p = int(a.get_slice(":", 1))
		a = a.get_slice(":", 0)
	SaveManager.settings["net_adresse"] = _adresse.text.strip_edges()
	SaveManager.save_settings()
	if Reseau.rejoindre(a, _heros, p) != OK:
		_lbl_etat.text = "Adresse invalide : " + a
	_actualiser()


func _rejoindre_lan(i: int) -> void:
	var cle: String = str(_lst_lan.get_item_metadata(i))
	if not Reseau.parties_lan.has(cle) or _heros.is_empty():
		return
	var g: Dictionary = Reseau.parties_lan[cle]
	Reseau.rejoindre(str(g["ip"]), _heros, int(g["port"]))
	_actualiser()


func _actualiser() -> void:
	if _lst_joueurs == null:
		return
	_lst_joueurs.clear()
	for i in range(Reseau.noms.size()):
		_lst_joueurs.add_item(Reseau.noms[i] + ("  (hôte)" if i == 0 else ""))
	_lst_lan.clear()
	for cle in Reseau.parties_lan:
		var g: Dictionary = Reseau.parties_lan[cle]
		_lst_lan.add_item("%s — %s (%d/4)" % [str(g["nom"]), str(g["ip"]), int(g["joueurs"])])
		_lst_lan.set_item_metadata(_lst_lan.item_count - 1, cle)
	var sans_heros: bool = _heros.is_empty()
	_btn_heberger.disabled = sans_heros or Reseau.actif
	_btn_rejoindre.disabled = sans_heros or Reseau.actif
	_lst_lan.mouse_filter = Control.MOUSE_FILTER_IGNORE if Reseau.actif else Control.MOUSE_FILTER_STOP
	_btn_commencer.visible = Reseau.est_hote
	_btn_commencer.disabled = Reseau.noms.size() < 2
	_btn_quitter_salon.visible = Reseau.actif
	if Reseau.est_client() and Reseau.noms.size() > 0:
		_lbl_etat.text = "Connecté. En attente du lancement par %s..." % Reseau.noms[0]
