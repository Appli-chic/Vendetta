class_name CharacterCreator
extends PanelContainer
## Persistent Character Manager & Appearance Customizer (12 playable races,
## gender, random name, 4-direction animated sprite preview, starting treasures).

signal closed()
signal character_chosen(char_name: String)

var _composer: AppearanceComposer = AppearanceComposer.new()
var _saved_list: ItemList
var _name_edit: LineEdit
var _race_opt: OptionButton
var _gender_opt: OptionButton
var _portrait_rect: TextureRect
var _stats_label: RichTextLabel
var _app_container: VBoxContainer
var _treasures_list: ItemList
var _treasure_pts_lbl: Label
var _preview_ctrl: Control

var _cur_race_idx: int = 0
var _cur_female: bool = false
var _cur_app_files: Array[String] = []
var _cur_sprite_file: String = ""
var _selected_treasures: Array[int] = []
var _max_treasure_pts: int = 5
var _preview_dir: int = 3
var _preview_step: int = 0
var _anim_accum: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(920, 560)
	_build_ui()
	refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_accum += delta
	if _anim_accum >= 0.22:
		_anim_accum = 0.0
		_preview_step = (_preview_step + 1) % 4
		if _preview_ctrl != null:
			_preview_ctrl.queue_redraw()


func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	add_child(root_v)

	# Title bar
	var top_h := HBoxContainer.new()
	root_v.add_child(top_h)
	var title := Label.new()
	title.text = GameDB.tr_ui("TitreFenetrePersonnage", "Création & Gestion des Personnages")
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", ThemeFactory.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.pressed.connect(func() -> void:
		hide()
		closed.emit()
	)
	top_h.add_child(close_btn)

	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 10)
	root_v.add_child(body_h)

	# Left column: Saved Characters
	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(210, 0)
	body_h.add_child(left_v)
	var lbl_saved := Label.new()
	lbl_saved.text = "Personnages sauvegardés" if GameDB.lang_idx == 0 else "Saved Characters"
	left_v.add_child(lbl_saved)
	_saved_list = ItemList.new()
	_saved_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_saved_list.item_selected.connect(_on_saved_selected)
	left_v.add_child(_saved_list)

	var left_btns := HBoxContainer.new()
	left_v.add_child(left_btns)
	var btn_new := Button.new()
	btn_new.text = "Nouveau" if GameDB.lang_idx == 0 else "New"
	btn_new.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_new.pressed.connect(_on_new_character)
	left_btns.add_child(btn_new)
	var btn_del := Button.new()
	btn_del.text = "Suppr." if GameDB.lang_idx == 0 else "Delete"
	btn_del.pressed.connect(_on_delete_character)
	left_btns.add_child(btn_del)

	# Center column: Race, Name, Gender, Preview, Appearance
	var mid_v := VBoxContainer.new()
	mid_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_v.add_theme_constant_override("separation", 6)
	body_h.add_child(mid_v)

	var name_h := HBoxContainer.new()
	mid_v.add_child(name_h)
	var lbl_n := Label.new()
	lbl_n.text = GameDB.tr_ui("EtiquetteNom", "Nom") + ":"
	name_h.add_child(lbl_n)
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text = GameDB.get_random_name(false)
	name_h.add_child(_name_edit)
	var btn_rnd := Button.new()
	btn_rnd.text = "🎲"
	btn_rnd.pressed.connect(func() -> void:
		_name_edit.text = GameDB.get_random_name(_cur_female)
	)
	name_h.add_child(btn_rnd)

	var rg_h := HBoxContainer.new()
	mid_v.add_child(rg_h)
	_race_opt = OptionButton.new()
	_race_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_opt.item_selected.connect(_on_race_selected)
	rg_h.add_child(_race_opt)
	_gender_opt = OptionButton.new()
	_gender_opt.add_item(GameDB.tr_ui("EtiquetteMasculin", "Masculin"), 0)
	_gender_opt.add_item(GameDB.tr_ui("EtiquetteFeminin", "Féminin"), 1)
	_gender_opt.item_selected.connect(_on_gender_selected)
	rg_h.add_child(_gender_opt)

	var prev_h := HBoxContainer.new()
	prev_h.add_theme_constant_override("separation", 12)
	mid_v.add_child(prev_h)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(96, 96)
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_h.add_child(_portrait_rect)

	var sprite_box := VBoxContainer.new()
	prev_h.add_child(sprite_box)
	_preview_ctrl = Control.new()
	_preview_ctrl.custom_minimum_size = Vector2(72, 84)
	_preview_ctrl.draw.connect(_draw_preview_sprite)
	sprite_box.add_child(_preview_ctrl)
	var rot_btn := Button.new()
	rot_btn.text = "↻ Tourner" if GameDB.lang_idx == 0 else "↻ Rotate"
	rot_btn.pressed.connect(func() -> void:
		_preview_dir = (_preview_dir % 4) + 1
	)
	sprite_box.add_child(rot_btn)

	_app_container = VBoxContainer.new()
	_app_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_h.add_child(_app_container)

	_stats_label = RichTextLabel.new()
	_stats_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats_label.bbcode_enabled = true
	mid_v.add_child(_stats_label)

	# Right column: Starting Treasures
	var right_v := VBoxContainer.new()
	right_v.custom_minimum_size = Vector2(260, 0)
	body_h.add_child(right_v)
	_treasure_pts_lbl = Label.new()
	right_v.add_child(_treasure_pts_lbl)
	_treasures_list = ItemList.new()
	_treasures_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_treasures_list.item_activated.connect(_on_treasure_toggled)
	right_v.add_child(_treasures_list)
	var hint_t := Label.new()
	hint_t.text = "Double-clic pour ajouter/retirer" if GameDB.lang_idx == 0 else "Double-click to toggle"
	hint_t.add_theme_font_size_override("font_size", 11)
	hint_t.add_theme_color_override("font_color", ThemeFactory.COL_TEXT_DIM)
	right_v.add_child(hint_t)

	# Footer
	var foot_h := HBoxContainer.new()
	foot_h.alignment = BoxContainer.ALIGNMENT_END
	root_v.add_child(foot_h)
	var save_btn := Button.new()
	save_btn.text = "Sauvegarder Héros" if GameDB.lang_idx == 0 else "Save Hero"
	save_btn.pressed.connect(_on_save_and_select)
	foot_h.add_child(save_btn)


func refresh_all() -> void:
	_saved_list.clear()
	for cname in SaveManager.list_characters():
		_saved_list.add_item(cname)

	_race_opt.clear()
	for r_idx in GameDB.playable_race_indices:
		_race_opt.add_item(GameDB.get_race_name(r_idx, false), r_idx)
	if _race_opt.item_count > 0:
		_race_opt.select(0)
		_cur_race_idx = _race_opt.get_item_id(0)
	_on_race_changed()


func _on_race_selected(idx: int) -> void:
	_cur_race_idx = _race_opt.get_item_id(idx)
	_selected_treasures.clear()
	_on_race_changed()


func _on_gender_selected(idx: int) -> void:
	_cur_female = (idx == 1)
	_on_race_changed()


func _on_race_changed() -> void:
	if _cur_race_idx < 0 or _cur_race_idx >= GameDB.races.size():
		return
	var r: Dictionary = GameDB.races[_cur_race_idx]
	if bool(r.get("restrict_male", false)):
		_cur_female = true
		_gender_opt.select(1)
		_gender_opt.disabled = true
	elif bool(r.get("restrict_female", false)):
		_cur_female = false
		_gender_opt.select(0)
		_gender_opt.disabled = true
	else:
		_gender_opt.disabled = false

	_portrait_rect.texture = _composer.get_portrait(_cur_race_idx)
	_build_appearance_controls(r)
	_refresh_treasures_list()

	var desc: String = str(r.get("description", ""))
	var txt: String = "[b]%s[/b]\n%s\n\n" % [GameDB.get_race_name(_cur_race_idx, _cur_female), desc]
	txt += "HP: %d (x%.2f)  EN: %d (x%.2f)  MG: %d (x%.2f)\n" % [
		int(r.get("hp", 20)), float(r.get("coef_hp", 1.0)),
		int(r.get("energy", 20)), float(r.get("coef_energy", 1.0)),
		int(r.get("magic", 20)), float(r.get("coef_magic", 1.0)),
	]
	txt += "ATK: %d (x%.2f)  DEF: %d (x%.2f)  Flying: %s" % [
		int(r.get("attack", 20)), float(r.get("coef_attack", 1.0)),
		int(r.get("defense", 20)), float(r.get("coef_defense", 1.0)),
		"Oui" if bool(r.get("flying", false)) else "Non",
	]
	_stats_label.text = txt


func _build_appearance_controls(r: Dictionary) -> void:
	for c in _app_container.get_children():
		c.queue_free()
	_cur_app_files.clear()
	_cur_sprite_file = ""
	var n_cat: int = int(r.get("appearance_categories", 0))
	if n_cat > 0:
		var dirs: Array = r["appearance_dirs_f"] if _cur_female else r["appearance_dirs_m"]
		for ci in range(dirs.size()):
			var files: Array[String] = GameDB.list_appearance_files(str(dirs[ci]))
			_cur_app_files.append(files[0] if not files.is_empty() else "")
			var h := HBoxContainer.new()
			_app_container.add_child(h)
			var lbl := Label.new()
			lbl.text = str(dirs[ci]).get_base_dir().get_file() + ":"
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(lbl)
			var prev_b := Button.new()
			prev_b.text = "◀"
			var next_b := Button.new()
			next_b.text = "▶"
			var val_l := Label.new()
			val_l.text = "1/%d" % maxi(1, files.size())
			var cat_idx: int = ci
			var cycle := func(delta: int) -> void:
				if files.is_empty(): return
				var cur_i: int = files.find(_cur_app_files[cat_idx])
				cur_i = (cur_i + delta + files.size()) % files.size()
				_cur_app_files[cat_idx] = files[cur_i]
				val_l.text = "%d/%d" % [cur_i + 1, files.size()]
				_preview_ctrl.queue_redraw()
			prev_b.pressed.connect(func() -> void: cycle.call(-1))
			next_b.pressed.connect(func() -> void: cycle.call(1))
			h.add_child(prev_b)
			h.add_child(val_l)
			h.add_child(next_b)
	else:
		var pdir: String = str(r.get("appearance_path_f", "") if _cur_female else r.get("appearance_path_m", ""))
		if not pdir.is_empty():
			var norm: String = pdir.replace("\\", "/")
			if not norm.to_lower().begins_with("persos/"):
				norm = "Persos/" + norm
			var files: Array[String] = GameDB.list_appearance_files(norm)
			if not files.is_empty():
				_cur_sprite_file = files[0]
			var h := HBoxContainer.new()
			_app_container.add_child(h)
			var lbl := Label.new()
			lbl.text = "Apparence:"
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(lbl)
			var val_l := Label.new()
			val_l.text = "1/%d" % maxi(1, files.size())
			var prev_b := Button.new()
			prev_b.text = "◀"
			var next_b := Button.new()
			next_b.text = "▶"
			var cycle := func(delta: int) -> void:
				if files.is_empty(): return
				var cur_i: int = files.find(_cur_sprite_file)
				cur_i = (cur_i + delta + files.size()) % files.size()
				_cur_sprite_file = files[cur_i]
				val_l.text = "%d/%d" % [cur_i + 1, files.size()]
				_preview_ctrl.queue_redraw()
			prev_b.pressed.connect(func() -> void: cycle.call(-1))
			next_b.pressed.connect(func() -> void: cycle.call(1))
			h.add_child(prev_b)
			h.add_child(val_l)
			h.add_child(next_b)


func _refresh_treasures_list() -> void:
	_treasures_list.clear()
	var spent: int = 0
	for ti in _selected_treasures:
		spent += int(GameDB.objects[ti].get("treasure_points", 0))
	var rem: int = _max_treasure_pts - spent
	_treasure_pts_lbl.text = ("Trésors (Points restants: %d/%d)" if GameDB.lang_idx == 0 else "Treasures (Points left: %d/%d)") % [rem, _max_treasure_pts]

	for ti in GameDB.get_available_treasures(_cur_race_idx):
		var o: Dictionary = GameDB.objects[ti]
		var pts: int = int(o.get("treasure_points", 0))
		var mark: String = "[✓] " if _selected_treasures.has(ti) else ""
		var idx: int = _treasures_list.add_item("%s%s (%d pts)" % [mark, str(o.get("name", "")), pts], _composer.get_item_icon(ti))
		_treasures_list.set_item_metadata(idx, ti)


func _on_treasure_toggled(idx: int) -> void:
	var ti: int = int(_treasures_list.get_item_metadata(idx))
	if _selected_treasures.has(ti):
		_selected_treasures.erase(ti)
	else:
		var spent: int = 0
		for s in _selected_treasures:
			spent += int(GameDB.objects[s].get("treasure_points", 0))
		var cost: int = int(GameDB.objects[ti].get("treasure_points", 0))
		if spent + cost <= _max_treasure_pts:
			_selected_treasures.append(ti)
	_refresh_treasures_list()


func _draw_preview_sprite() -> void:
	var dummy := VendettaCharacter.new()
	dummy.race_idx = _cur_race_idx
	dummy.female = _cur_female
	dummy.appearance_files = _cur_app_files.duplicate()
	dummy.race_sprite_file = _cur_sprite_file
	var r: Dictionary = GameDB.races[_cur_race_idx] if _cur_race_idx < GameDB.races.size() else {}
	dummy.width = int(r.get("width", 24))
	dummy.height = int(r.get("height", 32))
	dummy.facing = _preview_dir
	dummy.walk_step = _preview_step
	_preview_ctrl.draw_set_transform(Vector2(12, 8), 0.0, Vector2(2.0, 2.0))
	_composer.draw_character(_preview_ctrl, dummy, Vector2.ZERO, 1.0, 0)


func _on_new_character() -> void:
	_name_edit.text = GameDB.get_random_name(_cur_female)
	_selected_treasures.clear()
	_on_race_changed()


func _on_saved_selected(idx: int) -> void:
	var cname: String = _saved_list.get_item_text(idx)
	var d: Dictionary = SaveManager.load_character(cname)
	if d.is_empty():
		return
	_name_edit.text = str(d.get("name", cname))
	_cur_race_idx = int(d.get("race_idx", 0))
	for i in range(_race_opt.item_count):
		if _race_opt.get_item_id(i) == _cur_race_idx:
			_race_opt.select(i)
			break
	_cur_female = bool(d.get("female", false))
	_gender_opt.select(1 if _cur_female else 0)
	_on_race_changed()
	var af: Array = d.get("appearance_files", [])
	if not af.is_empty():
		_cur_app_files.clear()
		for item in af:
			_cur_app_files.append(str(item))
	_cur_sprite_file = str(d.get("race_sprite_file", _cur_sprite_file))
	character_chosen.emit(cname)


func _on_delete_character() -> void:
	var sel: PackedInt32Array = _saved_list.get_selected_items()
	if sel.is_empty():
		return
	var cname: String = _saved_list.get_item_text(sel[0])
	SaveManager.delete_character(cname)
	refresh_all()


func _on_save_and_select() -> void:
	var ch := VendettaCharacter.new()
	ch.init_from_race(0, _cur_race_idx, _cur_female, 0, 1)
	var nm: String = _name_edit.text.strip_edges()
	if nm.is_empty():
		nm = GameDB.get_random_name(_cur_female)
	ch.name = nm
	if not _cur_app_files.is_empty():
		ch.appearance_files = _cur_app_files.duplicate()
	if not _cur_sprite_file.is_empty():
		ch.race_sprite_file = _cur_sprite_file
	for ti in _selected_treasures:
		ch.add_inventory_item(ti, 1)
		ch.equip_best_slot_from_inventory_item(ti)
	SaveManager.save_character(ch.to_persistent_dict())
	GameConfig.selected_character_name = ch.name
	refresh_all()
	character_chosen.emit(ch.name)
	hide()
	closed.emit()
