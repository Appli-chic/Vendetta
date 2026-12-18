class_name CharacterCreator
extends PanelContainer
## FrmApparence (FrmParam.CmdApparence, "Personnaliser"): one file list per
## appearance category of the shown hero's race and sex (FileApparence(i)),
## each layer's sprite sheet (PicApparence(i)) and their composite
## (PicApercu), redrawn VitesseApercu ms after a change. FrmParam is hidden
## while it is open; closing it in any way keeps the chosen files, saves the
## hero and brings FrmParam back on "Personnaliser" (OptionApparence_Click 0).

signal closed()

const FICHIER: String = "Fenetre_Apparence.ini"
const SECTION: String = "Fenetre_Apparence"

var param: ParamPartie   # FrmParam: Persos(NoPerso)
var _ini: VendettaIni
var _composer: AppearanceComposer = AppearanceComposer.new()
var _colonnes: HBoxContainer
var _listes: Array[ItemList] = []           # FileApparence(i)
var _fichiers: Array = []                   # their files
var _dossiers: Array = []                   # AffApparence.Definir_Chemin(i, ...)
var _pics: Array[TextureRect] = []          # PicApparence(i)
var _apercu: TextureRect                    # PicApercu
var _timer: Timer                           # TimerApercu


func _ready() -> void:
	_ini = SaveManager.lire_ini(GameDB.lang_dir + FICHIER)
	var v := VBoxContainer.new()
	add_child(v)
	var haut := HBoxContainer.new()
	v.add_child(haut)
	var barre := MenuBar.new()   # MenuApparence: Aléatoire, Quitter
	barre.prefer_global_menu = false
	var menu := PopupMenu.new()
	menu.name = _p("EtiquetteMenuApparence", "Apparence")
	menu.add_item(_p("EtiquetteMenuApparenceAleatoire", "Aléatoire"), 0)
	menu.add_item(_p("EtiquetteMenuApparenceQuitter", "Quitter"), 1)
	menu.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			aleatoire()
		else:
			quitter())
	barre.add_child(menu)
	haut.add_child(barre)
	var titre := Label.new()
	titre.text = _p("EtiquetteNomFenetre", "Choisissez une apparence")
	titre.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	var x := Button.new()
	x.text = "✕"
	x.pressed.connect(quitter)   # the close box unloads the form too
	haut.add_child(x)
	var h := HBoxContainer.new()
	v.add_child(h)
	_colonnes = HBoxContainer.new()
	h.add_child(_colonnes)
	var droite := VBoxContainer.new()
	droite.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(droite)
	var lbl := Label.new()
	lbl.text = _p("EtiquetteApercu", "Aperçu")
	droite.add_child(lbl)
	_apercu = _image()
	droite.add_child(_apercu)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(bas)
	var alea := Button.new()
	alea.text = _p("EtiquetteBoutonApparenceAleatoire", "Apparence aléatoire")
	alea.pressed.connect(aleatoire)
	bas.add_child(alea)
	var ok := Button.new()
	ok.text = _p("EtiquetteBoutonQuitter", "OK")
	ok.pressed.connect(quitter)
	bas.add_child(ok)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = maxf(0.001, float(_p("VitesseApercu", "1000")) / 1000.0)
	_timer.timeout.connect(actualiser_apercu)   # TimerApercu_Timer
	add_child(_timer)


func _p(cle: String, defaut: String = "") -> String:
	return (_ini.get_str(SECTION, cle, defaut) if _ini != null else defaut).replace("&", "")


func _image() -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(144, 256)   # a 72x128 sheet at twice its size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


## Form_Load for FrmParam's hero
func ouvrir(p: ParamPartie) -> void:
	param = p
	var perso: VendettaCharacter = param.perso
	for c in _colonnes.get_children():
		c.queue_free()
	_listes.clear()
	_fichiers.clear()
	_pics.clear()
	var r: Dictionary = VB.race(perso.race_idx)
	_dossiers = (r.get("appearance_dirs_f", []) if perso.female else r.get("appearance_dirs_m", [])).duplicate()
	_dossiers.resize(mini(_dossiers.size(), int(r.get("appearance_categories", 0))))
	for i in range(_dossiers.size()):
		var col := VBoxContainer.new()
		_colonnes.add_child(col)
		var l := ItemList.new()
		l.custom_minimum_size = Vector2(150, 214)
		var f: Array[String] = GameDB.list_appearance_files(str(_dossiers[i]))
		for n in f:
			l.add_item(n)
		var indice: int = i
		l.item_selected.connect(func(j: int) -> void: _cliquer(indice, j))
		col.add_child(l)
		var pic := _image()
		col.add_child(pic)
		_listes.append(l)
		_fichiers.append(f)
		_pics.append(pic)
	# Charger_Apparences: the hero's files, else the first of each list
	for i in range(_listes.size()):
		var j: int = (_fichiers[i] as Array).find(str(perso.appearance_files[i]) if i < perso.appearance_files.size() else "")
		_selectionner(i, maxi(j, 0) if not (_fichiers[i] as Array).is_empty() else -1)
	actualiser_apercu()
	show()


## Setting FileApparence(i).ListIndex fires its Click
func _selectionner(i: int, j: int) -> void:
	if j < 0:
		return
	_listes[i].select(j)
	_cliquer(i, j)


## FileApparence_Click: the layer's sheet, then the preview on the timer
func _cliquer(i: int, j: int) -> void:
	_pics[i].texture = _texture(i, j)
	if _timer.is_stopped():   # Actualisation: TimerApercu.Enabled = True
		_timer.start()


func _texture(i: int, j: int) -> Texture2D:
	if j < 0 or j >= (_fichiers[i] as Array).size():
		return null
	return _composer.get_tex("Apparences/" + str(_dossiers[i]).replace("\\", "/") + "/" + str(_fichiers[i][j]))


func _choisi(i: int) -> int:
	var s: PackedInt32Array = _listes[i].get_selected_items()
	return s[0] if not s.is_empty() else -1


## Actualiser_Apercu: layer 0 whole (its black stays), then every other
## layer's coloured pixels over it
func actualiser_apercu() -> void:
	_timer.stop()
	var fond: Image = null
	for i in range(_listes.size()):
		var t: Texture2D = _texture(i, _choisi(i))
		if t == null:
			continue
		var img: Image = t.get_image()
		if img == null:
			continue
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		if fond == null:
			fond = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
			fond.fill(Color.BLACK)
		fond.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	_apercu.texture = ImageTexture.create_from_image(fond) if fond != null else null


## CmdAleatoire_Click: ListIndex = Int(Rnd * ListCount) in every list
func aleatoire() -> void:
	for i in range(_listes.size()):
		if _listes[i].item_count > 0:
			_selectionner(i, int(VB.rnd() * _listes[i].item_count))


## CmdQuitter_Click / Form_Unload: Actualiser_Apercu, Enregistrer_Apparences,
## FrmParam.Show, FrmParam.OptionApparence_Click 0
func quitter() -> void:
	if not visible:
		return
	actualiser_apercu()
	if param != null:
		var perso: VendettaCharacter = param.perso
		var fichiers: Array[String] = []
		for i in range(_listes.size()):
			var j: int = _choisi(i)
			fichiers.append(str(_fichiers[i][j]) if j >= 0 else "")
		perso.appearance_files = fichiers
		SaveManager.save_character(perso.to_persistent_dict(), param.nom)
		param.choisir_apparence(false)
	hide()
	closed.emit()
