class_name AppearanceComposer
extends RefCounted
## Loads, caches, and draws Vendetta textures: terrain tiles, layered character sprites,
## mounts, buildings, castles, decors, resources, treasures, effects, icons, and portraits.

var _tex_cache: Dictionary = {}  # lower_key -> Texture2D


func get_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	var k: String = rel_path.replace("\\", "/").to_lower()
	if _tex_cache.has(k):
		return _tex_cache[k]
	var res_p: String = GameDB.resolve_image(rel_path)
	if res_p.is_empty() or not ResourceLoader.exists(res_p):
		_tex_cache[k] = null
		return null
	var tex: Texture2D = load(res_p) as Texture2D
	if tex != null and (tex.get_width() == 96 and k.begins_with("objets/") or k.begins_with("ressources/") or k.begins_with("boutons/ui/") or k == "decors/ressources" or k in ["decors/poissons", "decors/givre", "decors/pieges", "decors/tornade", "decors/astres"]):
		var ct := CanvasTexture.new()
		ct.diffuse_texture = tex
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tex = ct
	_tex_cache[k] = tex
	return tex


func get_item_icon(obj_idx: int) -> Texture2D:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size() or GameDB.objects[obj_idx].is_empty():
		return null
	var img_name: String = str(GameDB.objects[obj_idx].get("image", ""))
	if img_name.is_empty():
		return null
	var icone: Texture2D = get_tex("Objets/" + img_name)
	return Epiques.icone(icone) if Epiques.est(obj_idx) else icone


func get_resource_icon(res_idx: int) -> Texture2D:
	if res_idx < 0 or res_idx >= GameDB.resources.size() or GameDB.resources[res_idx].is_empty():
		return null
	var img_name: String = str(GameDB.resources[res_idx].get("image", ""))
	if img_name.is_empty():
		return null
	return get_tex("Ressources/" + img_name)


func get_building_icon(b_type: int) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	var img_btn: String = str(GameDB.buildings[b_type].get("image_btn", ""))
	if not img_btn.is_empty():
		var tex: Texture2D = get_tex("Boutons/Construire/" + img_btn)
		if tex != null:
			return tex
	var img_name: String = str(GameDB.buildings[b_type].get("image", ""))
	var tex2: Texture2D = get_tex("Boutons/Construire/" + img_name)
	if tex2 != null:
		return tex2
	return get_tex("Batiments/" + img_name)


func get_demolish_icon() -> Texture2D:
	return get_tex("Boutons/Construire/_Demolir")


func get_building_icon_atlas(b_type: int, state_row: int = 1) -> AtlasTexture:
	var tex: Texture2D = get_building_icon(b_type)
	if tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var row: int = clampi(state_row, 0, maxi(0, (int(tex.get_height()) / 28) - 1))
	atlas.region = Rect2(0, row * 28, mini(28, int(tex.get_width())), mini(28, int(tex.get_height())))
	return atlas


func get_portrait(race_idx: int) -> Texture2D:
	if race_idx < 0 or race_idx >= GameDB.races.size() or GameDB.races[race_idx].is_empty():
		return null
	var p: String = str(GameDB.races[race_idx].get("portrait", ""))
	if p.is_empty():
		return null
	return get_tex(p)


func get_building_tex(b_type: int) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	return get_tex("Batiments/" + str(GameDB.buildings[b_type].get("image", "")))


## The RPG Maker MZ image of a building's stage (a row of its classic sheet:
## VB's visual state), drawn over its whole footprint; null when it has no MZ
## design, is animated, or the MZ sheets are missing (then use the sheet).
## `densite`: screen pixels per world pixel where it is drawn.
func get_building_stage_tex(b_type: int, stage: int, densite: float, neige: bool = false) -> Texture2D:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return null
	var bd: Dictionary = GameDB.buildings[b_type]
	if int(bd.get("anim_frames", 1)) > 1:
		return null
	return BatimentsMZ.etape(str(bd.get("image", "")), int(bd.get("width", 64)), int(bd.get("height", 64)), int(bd.get("build_stages", 5)) + 1, stage, densite, neige)


func get_castle_tex(people_idx: int) -> Texture2D:
	if people_idx < 0 or people_idx >= GameDB.peoples.size():
		return null
	var pd: Dictionary = GameDB.peoples[people_idx]
	# the RPG Maker MZ castle when its sheet is on this computer
	var mz: Texture2D = ChateauxMZ.texture(str(pd.get("image", "")), int(pd.get("castle_w", 128)), int(pd.get("castle_h", 128)))
	if mz != null:
		return mz
	return get_tex("Batiments/Chateaux/" + str(pd.get("image", "")))


func get_effect_tex(eff_idx: int) -> Texture2D:
	if eff_idx < 0 or eff_idx >= GameDB.effects.size():
		return null
	return get_tex("Effets/" + str(GameDB.effects[eff_idx].get("file", "")))


func get_decor_tex(decor_type: int) -> Texture2D:
	if decor_type < 0 or decor_type >= GameDB.decors.size():
		return null
	return get_tex("Decors/" + str(GameDB.decors[decor_type].get("image", "")))


## teinte: modulate of every layer (above 1 brightens, for the hit flash)
## One sprite layer cut at the waterline: above it as is, below it faint and
## blue (seen through the water)
static func _dessiner_couche(canvas: CanvasItem, tex: Texture2D, pos: Vector2, src: Rect2, mod: Color, ligne_eau: float) -> void:
	var hors_eau: float = clampf(ligne_eau - pos.y, 0.0, src.size.y)
	if hors_eau > 0.0:
		canvas.draw_texture_rect_region(tex, Rect2(pos, Vector2(src.size.x, hors_eau)), Rect2(src.position, Vector2(src.size.x, hors_eau)), mod)
	var dessous: float = src.size.y - hors_eau
	if dessous > 0.0:
		var sous_eau := Color(mod.r * 0.45, mod.g * 0.65, mod.b * 0.95, mod.a * 0.3)
		canvas.draw_texture_rect_region(tex, Rect2(pos + Vector2(0.0, hors_eau), Vector2(src.size.x, dessous)),
			Rect2(src.position + Vector2(0.0, hors_eau), Vector2(src.size.x, dessous)), sous_eau)


func draw_character(canvas: CanvasItem, c: VendettaCharacter, screen_pos: Vector2, alpha: float = 1.0, water_clip_y: int = 0, teinte: Color = Color.WHITE, immobile: bool = false) -> void:
	var col: int = 1 if c.walk_step == 3 or immobile else clampi(c.walk_step, 0, 2)   # 1: standing
	var row: int = clampi(c.facing - 1, 0, 3)
	var mod := Color(teinte.r, teinte.g, teinte.b, alpha)
	# In the water: one waterline for every layer (mount, body, equipment);
	# what is under it shows faintly, tinted by the water
	var ligne_eau: float = screen_pos.y + float(c.height - water_clip_y) if water_clip_y > 0 else INF

	var mount_tex: Texture2D = null
	var mount_fg: bool = false
	var mount_w: int = c.width
	var mount_h: int = c.height
	var rider_dx: int = 0
	var rider_dy: int = 0

	if c.mount_obj_idx >= 0 and c.mount_obj_idx < GameDB.objects.size():
		var mo: Dictionary = GameDB.objects[c.mount_obj_idx]
		var mf: String = str(mo["appearance_file_f"] if c.female else mo["appearance_file_m"])
		if mf.is_empty():
			mf = str(mo.get("appearance_file_m", ""))
		var sub: String = str(mo.get("appearance_path", ""))
		mount_tex = _resolve_overlay_tex(sub, mf)
		if mount_tex != null:
			mount_w = maxi(24, int(mo.get("appearance_w", c.width)))
			mount_h = maxi(32, int(mo.get("appearance_h", c.height)))
			var fg_arr: Array = mo.get("appearance_fg", [])
			var dx_arr: Array = mo.get("appearance_dx", [])
			var dy_arr: Array = mo.get("appearance_dy", [])
			# The direction of the sprite row: facing 0 (arrived) shows the "up"
			# row, so the mount takes that row's offsets and plane too (slot 0
			# is empty: the horse fell behind the rider, hidden by it)
			var sens: int = row + 1
			if sens < fg_arr.size():
				mount_fg = bool(fg_arr[sens])
			if sens < dx_arr.size():
				rider_dx = int(dx_arr[sens])
			if sens < dy_arr.size():
				rider_dy = int(dy_arr[sens])

	var draw_mount := func() -> void:
		if mount_tex != null:
			var m_pos := Vector2(screen_pos.x - float(mount_w - c.width) * 0.5, screen_pos.y - float(mount_h - c.height) * 0.5)
			_dessiner_couche(canvas, mount_tex, m_pos, Rect2(float(col * mount_w), float(row * mount_h), float(mount_w), float(mount_h)), mod, ligne_eau)

	if mount_tex != null and not mount_fg:
		draw_mount.call()

	var rider_pos := screen_pos + Vector2(float(rider_dx), float(rider_dy))
	var rider_col: int = 1 if mount_tex != null else col
	var r: Dictionary = GameDB.races[c.race_idx] if c.race_idx >= 0 and c.race_idx < GameDB.races.size() else {}

	if not utilise_apparence_fixe(c):
		var dirs: Array = r["appearance_dirs_f"] if c.female else r["appearance_dirs_m"]
		for i in range(mini(dirs.size(), c.appearance_files.size())):
			var fname: String = str(c.appearance_files[i])
			if fname.is_empty():
				continue
			var tex: Texture2D = get_tex("Apparences/" + str(dirs[i]).replace("\\", "/") + "/" + fname)
			if tex != null:
				_dessiner_couche(canvas, tex, rider_pos, Rect2(float(rider_col * c.width), float(row * c.height), float(c.width), float(c.height)), mod, ligne_eau)
	else:
		var pdir: String = str(r.get("appearance_path_f", "") if c.female else r.get("appearance_path_m", ""))
		var tex: Texture2D = null
		if not pdir.is_empty() and not c.race_sprite_file.is_empty():
			var norm: String = pdir.replace("\\", "/")
			if not norm.to_lower().begins_with("persos/") and not norm.to_lower().begins_with("apparences/"):
				norm = "Persos/" + norm
			tex = get_tex(norm + "/" + c.race_sprite_file)
		if tex == null and not pdir.is_empty():
			var norm: String = pdir.replace("\\", "/")
			if not norm.to_lower().begins_with("persos/"):
				norm = "Persos/" + norm
			var files: Array[String] = GameDB.list_appearance_files(norm)
			if not files.is_empty():
				tex = get_tex(norm + "/" + files[0])
		if tex != null:
			_dessiner_couche(canvas, tex, rider_pos, Rect2(float(rider_col * c.width), float(row * c.height), float(c.width), float(c.height)), mod, ligne_eau)

	# Draw non-mount equipment overlays (hats, robes, etc.): AffApparence only,
	# a fixed sprite (AffPerso) shows the sprite and the mount alone
	if c.choose_appearance:
		if mount_tex != null and mount_fg:
			draw_mount.call()
		return
	for ov in c.appearance_overlays:
		if bool(ov.get("is_mount", false)):
			continue
		var tex: Texture2D = _resolve_overlay_tex(str(ov.get("sub_dir", "")), str(ov.get("file", "")))
		if Epiques.est(int(ov.get("obj_idx", -1))):
			tex = Epiques.teindre(tex)
		elif Alliages.est(int(ov.get("obj_idx", -1))):
			tex = Alliages.teindre(tex, int(ov["obj_idx"]))
		if tex != null:
			_dessiner_couche(canvas, tex, rider_pos, Rect2(float(rider_col * c.width), float(row * c.height), float(c.width), float(c.height)), mod, ligne_eau)

	if mount_tex != null and mount_fg:
		draw_mount.call()


## Afficher_Persos: ChoisirApparence draws the race's fixed sprite sheet
## (AffPerso, the "Fixée" file or a metamorphosis object), otherwise the
## layered appearance (AffApparence); a race without layers has only the sheet.
static func utilise_apparence_fixe(c: VendettaCharacter) -> bool:
	if c.choose_appearance:
		return true
	var r: Dictionary = GameDB.races[c.race_idx] if c.race_idx >= 0 and c.race_idx < GameDB.races.size() else {}
	return int(r.get("appearance_categories", 0)) <= 0 or c.appearance_files.is_empty()


func _resolve_overlay_tex(sub_dir: String, fname: String) -> Texture2D:
	if fname.is_empty():
		return null
	var sub: String = sub_dir.replace("\\", "/").strip_edges().trim_suffix("/")   # ".\Images\Persos\...\" ends with a separator
	var candidates: Array[String] = []
	if not sub.is_empty():
		candidates.append("Apparences/" + sub + "/" + fname)
		candidates.append(sub + "/" + fname)
	candidates.append("Apparences/Objets/" + fname)
	candidates.append("Apparences/Races/" + fname)
	candidates.append("Apparences/Monstres/" + fname)
	candidates.append("Apparences/Habits/" + fname)
	candidates.append("Apparences/Cheveux/" + fname)
	candidates.append("Persos/" + fname)
	for path in candidates:
		var t: Texture2D = get_tex(path)
		if t != null:
			return t
	# VB finds an object's file anywhere under Apparences (the horses are in
	# Apparences/Objets/Chevaux, helmets in .../Casques...): by its name
	var chemin: String = chemin_apparence_par_nom(fname)
	return get_tex(chemin) if chemin != "" else null


static var _apparences_par_nom: Dictionary = {}

## The image of that file name (any extension) under Apparences, Objets first
static func chemin_apparence_par_nom(fname: String) -> String:
	if _apparences_par_nom.is_empty():
		var cles: Array = GameDB._images_map.keys()
		cles.sort_custom(func(a: String, b: String) -> bool:
			return (0 if a.begins_with("apparences/objets/") else 1) < (0 if b.begins_with("apparences/objets/") else 1))
		for k in cles:
			var cle: String = str(k)
			if cle.begins_with("apparences/"):
				var nom: String = cle.get_file().get_basename()
				if not _apparences_par_nom.has(nom):
					_apparences_par_nom[nom] = cle
	return str(_apparences_par_nom.get(fname.replace("\\", "/").get_file().get_basename().to_lower(), ""))
