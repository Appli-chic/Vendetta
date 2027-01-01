class_name WorldRenderer
extends Node2D
## High-performance chunked terrain renderer, Y-sorted 2D world renderer,
## Camera2D controller, and mouse/keyboard world interaction handler.

signal right_clicked_world(screen_pos: Vector2, bouton_radial: int)

const CHUNK_TILES: int = 32  # 32 * 16 = 512px chunks

var sim: GameSimulation
var composer: AppearanceComposer = AppearanceComposer.new()
var camera: Camera2D

var follow_player: bool = true
var zoom_level: float = 1.0   # Camera2D zoom: world pixel per interface pixel
## Player input state (army selection, building placement); its keyboard zoom
## starts from the current one
var ij: InterfaceJoueur:
	set(v):
		ij = v
		if v != null:
			v.zoom = zoom_utilisateur

## Default camera: HAUTEUR_VUE world pixels from top to bottom on any screen,
## i.e. a world pixel is screen_height / HAUTEUR_VUE screen pixels. The
## interface scale s already makes the logical height screen_height / s, so
## the camera adds logical_height / HAUTEUR_VUE (never below 1: the world is
## not shown smaller than the interface). 1080p: x1.5 in all, 1440p: x2,
## 2160p: x3. The mouse wheel multiplies it by zoom_utilisateur.
const HAUTEUR_VUE: float = 720.0
## In the fog of war, not wider than this: about what one sees around the
## castle, with a little fog at the edges (an ultra-wide screen showed mostly
## fog). A 16:9 screen is within it already
const LARGEUR_VUE_BROUILLARD: float = 1340.0
## ...and for who begins at the edge of the world: the camera stops there, all
## the fog is on the other side
const LARGEUR_VUE_BORD: float = 1060.0
var _largeur_brouillard: float = LARGEUR_VUE_BROUILLARD
var _largeur_pour: GameSimulation      # the game it was chosen for, at its start
const ZOOM_MIN: float = 0.5    # zoom_utilisateur range
const ZOOM_MAX: float = 4.0
const PAS_MOLETTE: float = 1.414213562   # 2^(1/2): two notches double the zoom
## How fast the shown zoom glides to zoom_utilisateur (1/s: ~0.1 s to settle)
const VITESSE_ZOOM: float = 30.0
## The settings file is written this long after the last notch
const DELAI_SAUVER_ZOOM: float = 0.6
var zoom_utilisateur: float = 1.0   # where the zoom is going
var _zoom_affiche: float = 1.0      # where it is (glides to zoom_utilisateur)
var _ancre_zoom_active: bool = false
var _ancre_zoom_ecran: Vector2 = Vector2.ZERO
var _ancre_zoom_monde: Vector2 = Vector2.ZERO
var _sauver_zoom_dans: float = -1.0
const RECT_SELECTION_MIN: float = 16.0  # RectangleSelectionMinX / Y

var _terrain_chunks: Array[Dictionary] = []  # { "pos": Vector2, "tex": ImageTexture }
var _plaine_tex: Texture2D
static var _terrain_mz: TerrainMZ           # MZ autotile atlas, built once
static var _terrain_mz_essaye: bool = false
var _couches_terrain: Array[Node2D] = []  # MZ terrain + decor, drawn behind _draw()
var _res_tex: Texture2D
var _tornade_tex: Texture2D            # TORNADE_ETAPES frames in a row
var _givre_tex: Texture2D              # 4 frames of 48x48: the shard (towards the right), the ball
var _astres_tex: Texture2D             # 96x192 each, pointing down: 2 frames of the meteor, 2 of the star
var _pieges_tex: Texture2D             # 40x40 each: the traps as Alliages numbers them, set, then closed
var _embarques: Dictionary = {}        # instance id -> {"k": 0 (on foot) to 1 (in the boat), "pied", "sens": the boat}
var _delta: float = 0.0
const DUREE_EMBARQUER: float = 0.4     # s
var _foret: ForetRendu                # null: no forest
var _vie_eau: VieEau                  # animals, jetties and boats, null without the MZ terrain
var _poissons_tex: Texture2D           # a school of fish, POISSONS_ETAPES frames in a row
const POISSONS_ETAPES: int = 32
const POISSONS_PX: float = 96.0       # one frame, drawn over 32 world px
const TORNADE_ETAPES: int = 8
const TEINTE_RAGE := Color(1.6, 0.62, 0.55)
const TORNADE := Vector2(64.0, 84.0)
const FINESSE: float = 3.0            # these sheets, like all the drawings: 3 pixels for one of the world
var _gestes := Gestes.new()
const TEINTE_GIVRE := Color(0.55, 0.85, 1.45)
# Decors/Ressources: RES_VARIANTES drawings of each kind side by side, RES_TAILLE
# world pixels each (sheet enlarged by FINESSE), standing on the bottom middle of
# the 32x32 deposit. Rows: the deposit, its copy under the snow, then what covers
# its foot on grass, earth, sand and snow
const RES_TAILLE := Vector2i(40, 48)
const RES_SOL: int = 45               # the ground's row in a drawing
const RES_VARIANTES: int = 3
const RES_RANGS: int = 6
const PIED_HERBE: int = 2
const PIED_NEIGE: int = 5
const PIEDS := {WorldMap.T_TERRE: 3, WorldMap.T_MONTAGNE: 3, WorldMap.T_DESERT: 4, WorldMap.T_NEIGE: PIED_NEIGE}   # anything else is grass
const POISSONS_MS: int = 110
var _treasures_tex: Texture2D

var _water_anim_frame: int = 0
var _water_anim_dir: int = 1
var _water_anim_timer: float = 0.0

# ---- Smooth motion: the simulation moves characters 10 times a second (Vitesse);
# between two ticks they are drawn on the line from their previous position
var interp_alpha: float = 1.0          # fraction of the current tick elapsed
var _pos_precedentes: Dictionary = {}  # instance id -> Vector2 before the last tick
var _gen_precedentes: Dictionary = {}  # instance id -> spawn_gen before the last tick
const SAUT_MAX: float = 128.0          # farther in one tick = a teleport, not lerped
var _lisser: bool = true               # SaveManager "smooth_motion"

# ---- Graphic effects the original did not have (SaveManager "enhanced_fx")
var _effets: bool = true
var _maillage_ombre: ArrayMesh         # soft ellipse under characters
var _maillage_halo: ArrayMesh          # soft disc added over spell effects
var _maillage_nuit: ArrayMesh          # the dark, open round the hero
var _brume: Brouillard = null          # the fog of the player, null: none
var _couche_brouillard: BrouillardRendu
var _couche_lueurs: _CoucheLueurs      # additive layer drawing the halos
var _couleurs_lueurs: Dictionary = {}  # effect index -> Color (a = strength)
var _pv_vus: Dictionary = {}           # instance id -> hp at the last tick
var _vivants: Dictionary = {}          # instance ids of those alive at the last tick
var _flashs: Dictionary = {}           # instance id -> seconds of hit flash left
const COL_AMI := Color(0.30, 1.0, 0.42)   # the other players: ring, name, map
const DUREE_FLASH: float = 0.2
var _temps: float = 0.0


## Additive child layer (drawn after the world, so halos light what is under them)
class _CoucheLueurs extends Node2D:
	var renderer: WorldRenderer

	func _draw() -> void:
		if renderer != null:
			renderer._dessiner_lueurs(self)


var _bouton_terrain: int = -1  # button pressed on the terrain
var _press_screen: Vector2 = Vector2.ZERO  # SourisTemp
var _selection_armee: bool = false  # SelectionArmee
var _box_start_world: Vector2 = Vector2.ZERO
var _box_cur_world: Vector2 = Vector2.ZERO
var _mouse_world: Vector2 = Vector2.ZERO


func _ready() -> void:
	camera = Camera2D.new()
	camera.enabled = true
	camera.zoom = Vector2(zoom_level, zoom_level)
	add_child(camera)
	# A new resolution or interface scale changes the default zoom
	get_viewport().size_changed.connect(appliquer_zoom)
	_plaine_tex = composer.get_tex("Terrains/Plaine")
	_res_tex = composer.get_tex("Decors/Ressources")
	_poissons_tex = composer.get_tex("Decors/Poissons")
	_treasures_tex = composer.get_tex("Decors/Tresors")
	_tornade_tex = composer.get_tex("Decors/Tornade")
	_givre_tex = composer.get_tex("Decors/Givre")
	_pieges_tex = composer.get_tex("Decors/Pieges")
	_astres_tex = composer.get_tex("Decors/Astres")
	GrimoireRendu.charger(composer)
	_gestes.charger(composer)
	material = Croissants.materiau()
	SoufflesRendu.charger(composer)
	_maillage_ombre = _creer_disque(Color.BLACK, [Vector2(0.0, 1.0), Vector2(0.6, 0.7), Vector2(1.0, 0.0)])
	_maillage_halo = _creer_disque(Color.WHITE, [Vector2(0.0, 0.8), Vector2(0.35, 0.55), Vector2(0.7, 0.18), Vector2(1.0, 0.0)])
	_maillage_nuit = _creer_disque(Color(0.02, 0.03, 0.14), [Vector2(0.0, 0.12), Vector2(0.55, 0.16), Vector2(1.0, 0.55), Vector2(40.0, 0.55)])
	_couche_lueurs = _CoucheLueurs.new()
	_couche_lueurs.renderer = self
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_couche_lueurs.material = additif
	add_child(_couche_lueurs)
	_couche_brouillard = BrouillardRendu.new()   # over everything
	add_child(_couche_brouillard)
	# Godot forgets draw_mesh's transform when it measures an item: a layer made
	# of meshes only seemed to be a dot at the map's corner, and was never drawn
	RenderingServer.canvas_item_set_custom_rect(_couche_lueurs.get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))
	appliquer_reglages()


## Reads the graphic options (the options window is only reachable from the menu)
func appliquer_reglages() -> void:
	_lisser = bool(SaveManager.settings.get("smooth_motion", true))
	_effets = bool(SaveManager.settings.get("enhanced_fx", true))
	if _couche_lueurs != null:
		_couche_lueurs.visible = _effets


## Unit disc (radius 1) as a triangle fan with alpha falling off by rings:
## anneaux = [Vector2(radius, alpha), ...] from the centre outwards
static func _creer_disque(couleur: Color, anneaux: Array) -> ArrayMesh:
	const SEGMENTS: int = 24
	var sommets := PackedVector2Array()
	var couleurs := PackedColorArray()
	var anneau := func(r: float, i: int) -> Vector2:
		var a: float = TAU * float(i) / float(SEGMENTS)
		return Vector2(cos(a), sin(a)) * r
	var teinte := func(alpha: float) -> Color:
		return Color(couleur.r, couleur.g, couleur.b, alpha)
	for k in range(anneaux.size() - 1):
		var r0: float = anneaux[k].x
		var r1: float = anneaux[k + 1].x
		var c0: Color = teinte.call(anneaux[k].y)
		var c1: Color = teinte.call(anneaux[k + 1].y)
		for i in range(SEGMENTS):
			var a0: Vector2 = anneau.call(r0, i)
			var b0: Vector2 = anneau.call(r0, i + 1)
			var a1: Vector2 = anneau.call(r1, i)
			var b1: Vector2 = anneau.call(r1, i + 1)
			sommets.append_array([a0, a1, b1])
			couleurs.append_array([c0, c1, c1])
			if r0 > 0.0:
				sommets.append_array([a0, b1, b0])
				couleurs.append_array([c0, c1, c0])
	var tableaux: Array = []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_COLOR] = couleurs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return m


# ------------------------------------------------------------ smooth motion
## Called by the game loop just before each simulation tick
## Also starts the hit flash of whoever lost life in the previous tick (shown
## with the interpolated positions, which are one tick behind as well)
func avant_tick() -> void:
	if sim == null:
		return
	var pos: Dictionary = {}
	var gen: Dictionary = {}
	for c in sim.characters:
		var id: int = c.get_instance_id()
		if (c.is_projectile or c.is_summon) and not c.alive:
			_pv_vus.erase(id)
			_flashs.erase(id)
			continue
		var prev_gen: int = int(_gen_precedentes.get(id, -1))
		pos[id] = Vector2(c.x, c.y)
		gen[id] = c.spawn_gen
		if _effets and not c.is_projectile:
			if prev_gen == c.spawn_gen:
				var avant = _pv_vus.get(id)
				if avant != null and c.hp < float(avant) - 0.5 and c.alive:
					_flashs[id] = DUREE_FLASH
			else:
				_flashs.erase(id)
			_pv_vus[id] = c.hp
	_pos_precedentes = pos
	_gen_precedentes = gen


var _tick_vu: int = -1

## Just after a tick: the blows struck in it, at once with their effects
func _suivre_gestes() -> void:
	if sim == null or sim.duree_partie == _tick_vu:
		return
	_tick_vu = sim.duree_partie
	if not _effets:
		return
	_gestes.debut_tick(get_view_world_rect(), sim)
	for c in sim.characters:
		if not c.alive and not c.is_projectile and _pv_vus.has(c.get_instance_id()):
			if _vivants.erase(c.get_instance_id()) and c.is_visible() and voit_perso(c) and int(_gen_precedentes.get(c.get_instance_id(), -1)) == c.spawn_gen:
				_gestes.mourir(c)
		elif c.alive:
			_vivants[c.get_instance_id()] = true
		if (c.is_projectile or c.is_summon) and not c.alive:
			continue
		var id: int = c.get_instance_id()
		var meme: bool = int(_gen_precedentes.get(id, -1)) == c.spawn_gen
		if c.is_projectile:
			if not meme:
				_gestes.depart(sim, c)
		elif meme:
			var avant = _pv_vus.get(id)
			_gestes.suivre(sim, c, avant != null and c.hp < float(avant) - 0.5 and c.alive)
	_gestes.fin_tick()


## While paused, the previous positions become the current ones, so resuming
## does not draw everyone one tick back
func figer() -> void:
	_pos_precedentes.clear()
	_gen_precedentes.clear()
	interp_alpha = 1.0


## Where to draw a character this frame
func position_affichee(c: VendettaCharacter) -> Vector2:
	var cur := Vector2(c.x, c.y)
	if not _lisser or interp_alpha >= 1.0:
		return cur
	var id: int = c.get_instance_id()
	if int(_gen_precedentes.get(id, -1)) != c.spawn_gen:
		return cur
	var prev = _pos_precedentes.get(id)
	if prev == null:
		return cur
	var p: Vector2 = prev
	if p.distance_squared_to(cur) > SAUT_MAX * SAUT_MAX:
		return cur
	return p.lerp(cur, interp_alpha)


func bind_simulation(p_sim: GameSimulation) -> void:
	sim = p_sim
	_bouton_terrain = -1
	_pos_precedentes.clear()
	_gen_precedentes.clear()
	_pv_vus.clear()
	_flashs.clear()
	_vivants.clear()
	_gestes.vider()
	_embarques.clear()
	interp_alpha = 1.0
	_bake_terrain_chunks()
	_foret = ForetRendu.creer(sim, composer.get_tex(ForetRendu.IMAGE)) if _terrain_mz != null else null
	if _foret != null:
		for b in _foret.bandes:
			_couches_terrain.append(b)
			add_child(b)
	if _terrain_mz != null:
		for n in LieuxRendu.creer(sim.world):
			n.show_behind_parent = true
			_couches_terrain.append(n)
			add_child(n)
	_vie_eau = VieEau.creer(sim.world) if _terrain_mz != null and sim != null else null
	if camera != null and sim != null and sim.world.pixel_w > 0 and sim.world.pixel_h > 0:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = sim.world.pixel_w
		camera.limit_bottom = sim.world.pixel_h
		camera.limit_smoothed = false
	zoom_utilisateur = clampf(float(SaveManager.settings.get("zoom_camera", 1.0)), ZOOM_MIN, ZOOM_MAX)
	if ij != null:
		ij.zoom = zoom_utilisateur
	if sim != null and sim != _largeur_pour and sim.get_player() != null:
		_largeur_pour = sim
		_largeur_brouillard = largeur_brouillard(sim.get_player().x, sim.world.pixel_w)
	appliquer_zoom()
	center_on_player()
	queue_redraw()


func get_min_zoom() -> float:
	if sim == null or sim.world.pixel_w <= 0 or sim.world.pixel_h <= 0:
		return 0.5
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	return maxf(0.5, maxf(vp_sz.x / float(sim.world.pixel_w), vp_sz.y / float(sim.world.pixel_h)))


## Camera zoom for this screen before the mouse wheel (see HAUTEUR_VUE)
func zoom_defaut() -> float:
	var h: float = get_viewport_rect().size.y
	if h <= 0.0:
		h = 768.0
	var z: float = maxf(1.0, h / HAUTEUR_VUE)
	if Brouillard.actif(sim):
		z = maxf(z, get_viewport_rect().size.x / _largeur_brouillard)
	return z


static func largeur_brouillard(x: float, largeur_monde: float) -> float:
	var vu: float = minf(Nuit.VUE_HEROS, x) + minf(Nuit.VUE_HEROS, largeur_monde - x)
	return clampf(vu * 1.05, LARGEUR_VUE_BORD, LARGEUR_VUE_BROUILLARD)


func appliquer_zoom() -> void:
	if sim == null:
		return
	_zoom_affiche = zoom_utilisateur
	_ancre_zoom_active = false
	set_zoom_level(zoom_defaut() * _zoom_affiche)


## The wheel / keyboard zoom (1 = the screen's default), kept in the settings.
## glisser: the camera glides there in ~0.1 s instead of jumping
func definir_zoom_utilisateur(z: float, enregistrer: bool = true, glisser: bool = false) -> void:
	zoom_utilisateur = clampf(z, ZOOM_MIN, ZOOM_MAX)
	if ij != null:
		ij.zoom = zoom_utilisateur
	if not glisser:
		appliquer_zoom()
	if enregistrer and not is_equal_approx(float(SaveManager.settings.get("zoom_camera", 1.0)), zoom_utilisateur):
		# written once the wheel stops: a file write per notch made it stutter
		_sauver_zoom_dans = DELAI_SAUVER_ZOOM


## The glide ends at once (tests, or before reading zoom_level)
func finir_glissement_zoom() -> void:
	_avancer_zoom(INF)


## One step of the glide; keeps the anchored world point under the cursor
var _zoom_glisse: bool = false  # a zoom glide is under way

func _avancer_zoom(delta: float) -> void:
	if is_equal_approx(_zoom_affiche, zoom_utilisateur) and not _ancre_zoom_active:
		_zoom_glisse = false
		return
	_zoom_glisse = true
	var k: float = 1.0 if is_inf(delta) else 1.0 - exp(-delta * VITESSE_ZOOM)
	# in log space: zooming in and out feel the same
	_zoom_affiche = exp(lerpf(log(_zoom_affiche), log(zoom_utilisateur), k))
	var fini: bool = absf(log(_zoom_affiche / zoom_utilisateur)) < 0.002
	if fini:
		_zoom_affiche = zoom_utilisateur
	set_zoom_level(zoom_defaut() * _zoom_affiche)
	if _ancre_zoom_active and not follow_player and camera != null:
		camera.position = _clamp_cam_pos(camera.position + _ancre_zoom_monde - screen_to_world(_ancre_zoom_ecran))
	if fini:
		_ancre_zoom_active = false


func _sauver_zoom() -> void:
	_sauver_zoom_dans = -1.0
	if not is_equal_approx(float(SaveManager.settings.get("zoom_camera", 1.0)), zoom_utilisateur):
		SaveManager.settings["zoom_camera"] = zoom_utilisateur
		SaveManager.save_settings()


func _exit_tree() -> void:
	if _sauver_zoom_dans >= 0.0:
		_sauver_zoom()


## Mouse wheel over the map: crans > 0 zooms in. When the camera does not
## follow the hero, the world point under the cursor stays under it.
func zoomer(crans: int, ancre_ecran: Vector2, enregistrer: bool = true) -> void:
	_ancre_zoom_ecran = ancre_ecran
	_ancre_zoom_monde = screen_to_world(ancre_ecran)
	_ancre_zoom_active = not follow_player
	definir_zoom_utilisateur(zoom_utilisateur * pow(PAS_MOLETTE, float(crans)), enregistrer, true)


func set_zoom_level(new_zoom: float) -> void:
	var min_z: float = get_min_zoom()
	zoom_level = clampf(new_zoom, min_z, maxf(zoom_defaut() * ZOOM_MAX, min_z))
	if camera != null:
		camera.zoom = Vector2(zoom_level, zoom_level)
		camera.position = _clamp_cam_pos(camera.position)


func center_on_player() -> void:
	if sim == null or camera == null:
		return
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		camera.position = _clamp_cam_pos(Vector2(p.x + float(p.width) * 0.5, p.y + float(p.height) * 0.5))


func pan_camera_to(world_pos: Vector2) -> void:
	follow_player = false
	if ij != null:
		ij.scrolling_auto = false
	camera.position = _clamp_cam_pos(world_pos)


func screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz == Vector2.ZERO:
		vp_sz = Vector2(1024.0, 768.0)
	return camera.position + (screen_pos - vp_sz * 0.5) / maxf(0.1, zoom_level)


func world_to_screen(world_pos: Vector2) -> Vector2:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz == Vector2.ZERO:
		vp_sz = Vector2(1024.0, 768.0)
	var cam_pos: Vector2 = camera.position if camera != null else Vector2.ZERO
	return vp_sz * 0.5 + (world_pos - cam_pos) * maxf(0.1, zoom_level)


func get_view_world_rect() -> Rect2:
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	var world_sz: Vector2 = vp_sz / maxf(0.1, zoom_level)
	var cam_pos: Vector2 = camera.position if camera != null else Vector2.ZERO
	return Rect2(cam_pos - world_sz * 0.5, world_sz)


func _clamp_cam_pos(pos: Vector2) -> Vector2:
	if sim == null:
		return pos
	var vp_sz: Vector2 = get_viewport_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1024.0, 768.0)
	var z: float = maxf(0.1, zoom_level)
	var half_w: float = (vp_sz.x * 0.5) / z
	var half_h: float = (vp_sz.y * 0.5) / z
	var pw: float = float(sim.world.pixel_w)
	var ph: float = float(sim.world.pixel_h)
	var cx: float = pw * 0.5 if pw <= half_w * 2.0 else clampf(pos.x, half_w, pw - half_w)
	var cy: float = ph * 0.5 if ph <= half_h * 2.0 else clampf(pos.y, half_h, ph - half_h)
	return Vector2(cx, cy)


## The MZ terrain layers built ahead, off the scene tree, by the loading
## thread: bind_simulation then only adds them (nothing to build on the
## main thread). Empty when the MZ sheets are missing.
var _couches_preparees: Array[Node2D] = []
var _couches_preparees_monde: WorldMap = null

func preparer_couches_terrain(world: WorldMap, peuples_neige: Array = []) -> void:
	if not _terrain_mz_essaye:
		_terrain_mz_essaye = true
		_terrain_mz = TerrainMZ.creer()
	BatimentsMZ.preparer(not peuples_neige.is_empty())
	for i in peuples_neige:   # the castles under the snow (`peuples_neige`: empty in a world without seasons)
		NeigeBatiments.feuille(composer.get_castle_tex(i), int(GameDB.peoples[i].get("castle_w", 128)), int(GameDB.peoples[i].get("castle_h", 128)))
	Chargement.etape(0.9)
	if _terrain_mz != null:
		_couches_preparees = _terrain_mz.creer_couches(world)
		_couches_preparees_monde = world


func _bake_terrain_chunks() -> void:
	_terrain_chunks.clear()
	for c in _couches_terrain:
		c.queue_free()
	_couches_terrain.clear()
	if sim == null:
		return
	if _couches_preparees_monde == sim.world and not _couches_preparees.is_empty():
		_couches_terrain = _couches_preparees   # built on the loading thread
		_couches_preparees = []
		_couches_preparees_monde = null
		for c in _couches_terrain:
			c.show_behind_parent = true
			add_child(c)
		return
	if not _terrain_mz_essaye:
		_terrain_mz_essaye = true
		_terrain_mz = TerrainMZ.creer()
	if _terrain_mz != null:
		_couches_terrain = _terrain_mz.creer_couches(sim.world)
		for c in _couches_terrain:
			c.show_behind_parent = true
			add_child(c)
		return
	var base_tex: Texture2D = composer.get_tex("Terrains/Plaine_opaque")
	var over_tex: Texture2D = composer.get_tex("Terrains/Plaine")
	if base_tex == null or over_tex == null:
		return
	var base_img: Image = base_tex.get_image()
	var over_img: Image = over_tex.get_image()
	if base_img == null or over_img == null:
		return
	if base_img.get_format() != Image.FORMAT_RGBA8:
		base_img.convert(Image.FORMAT_RGBA8)
	if over_img.get_format() != Image.FORMAT_RGBA8:
		over_img.convert(Image.FORMAT_RGBA8)

	var tw: int = sim.world.tile_w
	var th: int = sim.world.tile_h
	var w: int = sim.world.width
	var h: int = sim.world.height
	var max_row: int = maxi(0, base_img.get_height() / th - 1)
	var base_src := Rect2i(0, 0, tw, th)
	var n_anim_steps: int = clampi(GameDB.terrain_anim_steps, 1, 3)

	for cy in range(0, h, CHUNK_TILES):
		var ch_tiles_y: int = mini(CHUNK_TILES, h - cy)
		for cx in range(0, w, CHUNK_TILES):
			var ch_tiles_x: int = mini(CHUNK_TILES, w - cx)
			var has_anim: bool = false
			for ty in range(ch_tiles_y):
				var wy: int = cy + ty
				for tx in range(ch_tiles_x):
					var t_type: int = sim.world.terrain_type[wy * w + (cx + tx)]
					if t_type > 0 and t_type < GameDB.terrains.size() and bool(GameDB.terrains[t_type].get("animated", false)):
						has_anim = true
						break
				if has_anim:
					break

			var frame_count: int = n_anim_steps if has_anim else 1
			var frames: Array[ImageTexture] = []
			for af in range(frame_count):
				var c_img := Image.create(ch_tiles_x * tw, ch_tiles_y * th, false, Image.FORMAT_RGBA8)
				for ty in range(ch_tiles_y):
					var wy: int = cy + ty
					for tx in range(ch_tiles_x):
						var wx: int = cx + tx
						var idx: int = wy * w + wx
						var t_type: int = sim.world.terrain_type[idx]
						var t_app: int = sim.world.terrain_appearance[idx]
						var dst := Vector2i(tx * tw, ty * th)
						if t_type == 0:
							c_img.blit_rect(base_img, base_src, dst)
						elif t_type == 6:
							c_img.blit_rect(base_img, base_src, dst)
							var col_i: int = clampi(t_app, 0, 15)
							c_img.blend_rect(over_img, Rect2i(col_i * tw, 6 * th, tw, th), dst)
						else:
							var is_anim_t: bool = t_type < GameDB.terrains.size() and bool(GameDB.terrains[t_type].get("animated", false))
							var row_i: int = mini(t_type + (af if is_anim_t else 0), max_row)
							var col_i: int = clampi(t_app, 0, 15)
							c_img.blit_rect(base_img, Rect2i(col_i * tw, row_i * th, tw, th), dst)
				frames.append(ImageTexture.create_from_image(c_img))
			_terrain_chunks.append({
				"pos": Vector2(float(cx * tw), float(cy * th)),
				"size": Vector2(float(ch_tiles_x * tw), float(ch_tiles_y * th)),
				"frames": frames,
			})


func _process(delta: float) -> void:
	if sim == null:
		return
	# Water animation
	_water_anim_timer += delta
	if _water_anim_timer >= 0.35:
		_water_anim_timer = 0.0
		_water_anim_frame += _water_anim_dir
		if _water_anim_frame >= 2:
			_water_anim_dir = -1
		elif _water_anim_frame <= 0:
			_water_anim_dir = 1

	_avancer_zoom(delta)
	if _sauver_zoom_dans >= 0.0:
		_sauver_zoom_dans -= delta
		if _sauver_zoom_dans < 0.0:
			_sauver_zoom()
	var min_z: float = get_min_zoom()
	if zoom_level < min_z:
		set_zoom_level(min_z)
	if ij != null:
		follow_player = ij.scrolling_auto
	if follow_player:
		var p: VendettaCharacter = sim.get_player()
		if p != null:
			var pp: Vector2 = position_affichee(p)
			var target: Vector2 = _clamp_cam_pos(pp + Vector2(float(p.width), float(p.height)) * 0.5)
			if _zoom_glisse:
				# While a zoom glides, exactly on the target: near a map corner
				# the limit moves with the zoom, and the follow used to finish
				# after it (a zoom, then a second slide back to the hero).
				# The limited target changes smoothly with the zoom.
				camera.position = target
			else:
				# Exponential follow, the same at 30 or 1000 FPS
				camera.position = _clamp_cam_pos(camera.position.lerp(target, 1.0 - exp(-10.0 * delta)))
	else:
		camera.position = _clamp_cam_pos(camera.position)

	_temps += delta
	_delta = delta
	_suivre_neige()
	if _foret != null:
		_foret.suivre(sim, delta)
	_suivre_flashs(delta)
	_suivre_gestes()
	_gestes.avancer(delta)
	_couche_brouillard.suivre(sim, delta)
	queue_redraw()
	if _couche_lueurs != null and _couche_lueurs.visible:
		_couche_lueurs.queue_redraw()


var _neige: float = -1.0

## Not in VB: the snow on the ground (terrain_mz.gdshader)
func _suivre_neige() -> void:
	var pluie: float = Saisons.pluie(sim) if _effets and Saisons.saison(sim) != Saisons.HIVER else 0.0
	TerrainMZ.materiau().set_shader_parameter("pluie", pluie)
	TerrainMZ.materiau().set_shader_parameter("nuit", Nuit.obscurite(sim))
	MassifsRendu.materiau().set_shader_parameter("nuit", Nuit.obscurite(sim))
	var n: float = snappedf(Saisons.neige(sim), 0.005)
	if n != _neige:
		_neige = n
		TerrainMZ.materiau().set_shader_parameter("neige", n)
		TerrainMZ.materiau_plantes().set_shader_parameter("neige", n)
		MassifsRendu.materiau().set_shader_parameter("neige", n)
		ForetRendu.materiau().set_shader_parameter("neige", maxf(0.0, n))


func _suivre_flashs(delta: float) -> void:
	for k in _flashs.keys():
		var t: float = float(_flashs[k]) - delta
		if t <= 0.0:
			_flashs.erase(k)
		else:
			_flashs[k] = t


## Terrain mouse handling of FrmMoteur2D.MoteurJeu. A press starts on the
## terrain (CliqueSurTerrain); with soldiers, moving 16 px while held turns it
## into a selection box (SelectionArmee, RectangleSelectionMinX/Y of
## Interface1024.ini); otherwise the release gives the order.
func handle_world_input(event: InputEvent) -> void:
	if sim == null or ij == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		_mouse_world = screen_to_world(mb.position)
		if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
			return
		if mb.pressed:
			_bouton_terrain = mb.button_index
			_press_screen = mb.position
			_box_start_world = _mouse_world
			_box_cur_world = _mouse_world
			_selection_armee = false
		elif _bouton_terrain == mb.button_index:
			_bouton_terrain = -1
			_relacher(mb.button_index == MOUSE_BUTTON_LEFT, mb.position,
				mb.ctrl_pressed, mb.shift_pressed, mb.alt_pressed)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_mouse_world = screen_to_world(mm.position)
		if _bouton_terrain >= 0:
			_box_cur_world = _mouse_world
			var p: VendettaCharacter = sim.get_player()
			_selection_armee = p.alive and p.soldiers_count > 0 and \
				(absf(mm.position.x - _press_screen.x) >= RECT_SELECTION_MIN or absf(mm.position.y - _press_screen.y) >= RECT_SELECTION_MIN)


## The build site under the cursor: a light fill, diagonal stripes sliding
## slowly, a dashed border running round and corner brackets (green where the
## building fits, red where it does not)
static func dessiner_cadre_placement(ci: CanvasItem, r: Rect2, valide: bool) -> void:
	var base := Color(0.35, 1.0, 0.45) if valide else Color(1.0, 0.3, 0.3)
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	ci.draw_rect(r, Color(base, 0.12))
	# stripes at 45°: x - y = c, clipped to the rectangle
	var pas: float = 12.0
	var decalage: float = fmod(t * 8.0, pas)
	var c: float = -r.size.y + decalage
	while c < r.size.x:
		var a := Vector2(maxf(0.0, c), maxf(0.0, c) - c)          # entry (top or left edge)
		var bx: float = minf(r.size.x, c + r.size.y)
		var b := Vector2(bx, bx - c)                               # exit (bottom or right edge)
		if b.x > a.x:
			ci.draw_line(r.position + a, r.position + b, Color(base.lightened(0.5), 0.26), 1.5)
		c += pas
	# dashed border, the dashes running clockwise
	var coins: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var tiret: float = 6.0
	var phase: float = fmod(t * 16.0, tiret * 2.0)
	for i in range(4):
		var d: Vector2 = coins[i]
		var f: Vector2 = coins[(i + 1) % 4]
		var lg: float = d.distance_to(f)
		var dir: Vector2 = (f - d) / maxf(lg, 0.001)
		var u: float = phase - tiret * 2.0
		while u < lg:
			var u0: float = maxf(u, 0.0)
			var u1: float = minf(u + tiret, lg)
			if u1 > u0:
				ci.draw_line(d + dir * u0, d + dir * u1, Color(base, 0.9), 1.5)
			u += tiret * 2.0
	# corner brackets
	var k: float = minf(10.0, minf(r.size.x, r.size.y) / 3.0)
	var vif := Color(base.lightened(0.35), 1.0)
	for i in range(4):
		var o: Vector2 = coins[i]
		var sx: float = 1.0 if i == 0 or i == 3 else -1.0
		var sy: float = 1.0 if i < 2 else -1.0
		ci.draw_line(o, o + Vector2(k * sx, 0.0), vif, 2.5)
		ci.draw_line(o, o + Vector2(0.0, k * sy), vif, 2.5)


func is_terrain_pressed() -> bool:
	return _bouton_terrain >= 0


func selection_en_cours() -> bool:
	return _selection_armee


func annuler_pression() -> void:
	_bouton_terrain = -1
	_selection_armee = false


func demi_curseur_monde() -> float:
	# the cursor's real half size (it depends on the screen), not VB's 12 px
	return VendettaHUD.demi_curseur / maxf(0.1, zoom_level)


func _relacher(gauche: bool, pos: Vector2, ctrl: bool, shift: bool, alt: bool) -> void:
	var p: VendettaCharacter = sim.get_player()
	var w: Vector2 = screen_to_world(pos)
	if _selection_armee and p.alive and p.soldiers_count > 0:
		_selection_armee = false
		ij.selectionner_soldats(Rect2(_box_start_world, w - _box_start_world).abs(), shift, ctrl, gauche, not gauche, true)
		return
	_selection_armee = false
	var tc: Array = ij.calculer_curseur(w, demi_curseur_monde(), ctrl)
	var t: int = int(tc[0])
	var point := Rect2(w, Vector2.ZERO)
	if ij.armee_selectionnee and (t == 0 or (t > 3 and t < 12) or t == 16 or t == 17):
		if gauche:
			ij.clic_gauche_armee(w.x, w.y, ctrl)
		else:
			ij.clic_droit_armee(point, ctrl, shift)
		return
	if gauche:
		if t == 2:
			ij.placer_batiment(w, demi_curseur_monde(), ctrl, shift)
		elif t != 3:
			sim.cmd_interact_at(w.x, w.y, ctrl)
		return
	if p.alive:
		ij.selectionner_soldats(point, shift, ctrl, false, true, false)
	if ij.armee_selectionnee:
		return
	if p.has_selection():
		sim.cmd_perso_objet_deselectionne(p.id)
		if p.action == 206 or p.action == 207:
			sim.cmd_perso_arreter(p.id)
		return
	match t:
		0: right_clicked_world.emit(pos, 4)
		1: right_clicked_world.emit(pos, 1)
		2, 3: ij.no_batiment = -1
		4, 5, 6, 7, 8, 12: right_clicked_world.emit(pos, 0)
		9, 10, 11: sim.cmd_perso_ordonner_chargez(p.id, t - 9, int(tc[1]), ctrl, shift, alt)


## Cursor (TypeCurseur) and terrain tooltip for the mouse over the terrain
func compute_cursor_target(wpos: Vector2, ctrl_held: bool, _army_selected: bool = false) -> Dictionary:
	var out: Dictionary = {"cursor": 0, "target_id": -1, "tooltip": ""}
	if sim == null or ij == null:
		return out
	var tc: Array = ij.calculer_curseur(wpos, demi_curseur_monde(), ctrl_held)
	out["cursor"] = int(tc[0])
	out["target_id"] = int(tc[1])
	if bool(InterfaceJoueur.afficher_info_bulle_terrain):
		out["tooltip"] = ij.info_bulle_terrain(int(tc[0]), int(tc[1]))
	return out


## The castles and houses to draw, back to front. VB draws them in one pass
## (Afficher_Batiments) before any character; the port also orders them by
## their bottom edge so a tall roof never cuts the building behind it.
func _batiments_a_dessiner(view_rect: Rect2) -> Array[VendettaBuilding]:
	var liste: Array[VendettaBuilding] = []
	for cs in sim.castles:
		if cs.is_visible() and view_rect.intersects(Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height))) and (_brume == null or _brume.montre_batiment(sim, cs)):
			liste.append(cs)
	for h in sim.houses:
		if h.is_visible() and view_rect.intersects(Rect2(float(h.x), float(h.y), float(h.width), float(h.height))) and (_brume == null or _brume.montre_batiment(sim, h)):
			liste.append(h)
	# sort_custom is not stable: ties are broken by a fixed key, or equal
	# buildings could swap from one frame to the next
	liste.sort_custom(func(a: VendettaBuilding, b: VendettaBuilding) -> bool:
		if a.y + a.height != b.y + b.height:
			return a.y + a.height < b.y + b.height
		if a.x != b.x:
			return a.x < b.x
		return a.get_instance_id() < b.get_instance_id()
	)
	return liste


static func _cadre_gisement(rn: ResourceNode) -> Rect2:
	return Rect2(Vector2(rn.x + (rn.width - RES_TAILLE.x) / 2, rn.y + rn.height - RES_SOL), RES_TAILLE)


## One deposit and what covers its foot, as the ground around it: grass turns to
## snow with the season
func _dessiner_gisement(rn: ResourceNode) -> void:
	var cadre: Rect2 = _cadre_gisement(rn)
	var col: int = rn.appearance * RES_VARIANTES + (rn.x * 7 + rn.y * 13) / 16 % RES_VARIANTES   # from its place: the same for every player
	var pied: int = PIEDS.get(sim.world.terrain_at_px(rn.x + rn.width * 0.5, rn.y + rn.height - 2.0), PIED_HERBE)
	var neige: float = 1.0 if pied == PIED_NEIGE else maxf(0.0, _neige)
	_rang_gisement(cadre, col, 0)
	if neige > 0.0:
		_rang_gisement(cadre, col, 1, neige)
	if pied != PIED_HERBE:
		_rang_gisement(cadre, col, pied)
		if pied != PIED_NEIGE and neige > 0.0:   # a dusting on earth and sand
			_rang_gisement(cadre, col, PIED_NEIGE, neige * 0.45)
		return
	if neige < 1.0:
		_rang_gisement(cadre, col, PIED_HERBE)
	if neige > 0.0:
		_rang_gisement(cadre, col, PIED_NEIGE, neige)


func _rang_gisement(cadre: Rect2, col: int, rang: int, force: float = 1.0) -> void:
	var t := Vector2(RES_TAILLE * AppearanceComposer.FINESSE)
	draw_texture_rect_region(_res_tex, cadre, Rect2(Vector2(col, rang) * t, t), Color(1.0, 1.0, 1.0, force))


## Characters and projectiles to draw, back to front, each with the position
## it is drawn at ({"obj", "pos"}). Afficher_Persos draws them after every
## building, decor and treasure, so a unit is never hidden by a house; among
## themselves they are ordered by their feet.
func _persos_a_dessiner(view_rect: Rect2) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	# Afficher_Persos: the dead are drawn (as ghosts) only for the local
	# player with AfficherFantomes, or for its fief with AfficherFantomesPNJ
	var fief_joueur: int = sim.characters[sim.no_perso].fief_id if sim.no_perso >= 0 and sim.no_perso < sim.characters.size() else -1
	# drawn at most SAUT_MAX from where they are (position_affichee)
	var large: Rect2 = view_rect.grow(SAUT_MAX + 112.0)
	for c in sim.characters:
		if c.x > large.end.x or c.y > large.end.y or c.x + c.width < large.position.x or c.y + c.height < large.position.y:
			continue
		if _brume != null and not _brume.voit_perso(sim, c):
			continue
		if c.is_projectile:
			if c.alive:
				var ppos: Vector2 = position_affichee(c)
				if view_rect.intersects(Rect2(ppos, Vector2(float(c.width), float(c.height)))):
					liste.append({"pied": ppos.y + float(c.height), "obj": c, "pos": ppos})
			continue
		var visible_or_ghost: bool = c.is_visible() \
			and (c.alive or (sim.nopersos.has(c.id) and GameSimulation.cfg_afficher_fantomes) \
				or (GameSimulation.cfg_afficher_fantomes_pnj and c.fief_id == fief_joueur)) \
			and (not c.is_summon or c.alive)
		if not visible_or_ghost:
			continue
		var pos: Vector2 = position_affichee(c)
		if view_rect.intersects(Rect2(pos.x - 66.0, pos.y - 112.0, float(c.width + 132), float(c.height + 116))):
			liste.append({"pied": pos.y + float(c.height), "obj": c, "pos": pos})
	# sort_custom is not stable: characters whose feet are level (several
	# gathering the same resource) swapped every frame and blinked. Ties go
	# left to right, then by a key that never changes
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: float = float(a["pied"])
		var pb: float = float(b["pied"])
		if pa != pb:
			return pa < pb
		var xa: float = (a["pos"] as Vector2).x
		var xb: float = (b["pos"] as Vector2).x
		if xa != xb:
			return xa < xb
		return (a["obj"] as Object).get_instance_id() < (b["obj"] as Object).get_instance_id()
	)
	return liste


## Not hidden by the fog of war
func _en_vue(x: float, y: float) -> bool:
	return _brume == null or _brume.voit(x, y)


func voit_perso(c: VendettaCharacter) -> bool:
	if c.voile_fin > 0 and TechniquesRendu.voile(sim, c) == 0.0:
		return false
	return _brume == null or _brume.voit_perso(sim, c)


## The veil for the map window, null: no fog
func texture_brouillard() -> Texture2D:
	return _couche_brouillard.texture if _couche_brouillard != null else null


func _get_viewport_world_rect() -> Rect2:
	var vr: Rect2 = get_view_world_rect()
	return Rect2(vr.position - Vector2(128.0, 128.0), vr.size + Vector2(256.0, 256.0))


func _draw() -> void:
	if sim == null:
		return
	var view_rect: Rect2 = _get_viewport_world_rect()
	_brume = Brouillard.du_joueur(sim)

	# 1. Baked terrain chunks
	for ch in _terrain_chunks:
		var cr := Rect2(ch["pos"], ch["size"])
		if view_rect.intersects(cr):
			var frames: Array = ch["frames"]
			draw_texture(frames[mini(_water_anim_frame, frames.size() - 1)], ch["pos"])

	# 2. Animated water tiles (when frame > 0)
	if _water_anim_frame > 0 and _plaine_tex != null and _couches_terrain.is_empty():
		var tw: int = sim.world.tile_w
		var th: int = sim.world.tile_h
		var x0: int = clampi(int(view_rect.position.x) / tw, 0, sim.world.width - 1)
		var x1: int = clampi(int(view_rect.end.x) / tw, 0, sim.world.width - 1)
		var y0: int = clampi(int(view_rect.position.y) / th, 0, sim.world.height - 1)
		var y1: int = clampi(int(view_rect.end.y) / th, 0, sim.world.height - 1)
		var w_row: int = 11 + _water_anim_frame
		for ty in range(y0, y1 + 1):
			var row_off: int = ty * sim.world.width
			for tx in range(x0, x1 + 1):
				var idx: int = row_off + tx
				if sim.world.terrain_type[idx] == 11:
					var app: int = sim.world.terrain_appearance[idx]
					draw_texture_rect_region(_plaine_tex, Rect2(float(tx * tw), float(ty * th), float(tw), float(th)), Rect2(float(app * tw), float(w_row * th), float(tw), float(th)))

	# 3. Resource nodes (Afficher_Ressources). The shoals now, the others among
	# the buildings: a tree in front of a house must not lose its top
	var gisements: Array[ResourceNode] = []
	if _res_tex != null:
		for rn in sim.resources:
			if rn.qty <= 0.0 or not view_rect.intersects(_cadre_gisement(rn)):
				continue
			if rn.appearance != Peche.BANC:
				gisements.append(rn)
			elif _poissons_tex != null:
				var ep: int = (Time.get_ticks_msec() / POISSONS_MS + rn.x + rn.y * 3) % POISSONS_ETAPES
				draw_texture_rect_region(_poissons_tex, Rect2(float(rn.x), float(rn.y), 32.0, 32.0), Rect2(ep * POISSONS_PX, 0.0, POISSONS_PX, POISSONS_PX))
		gisements.sort_custom(func(a: ResourceNode, b: ResourceNode) -> bool: return a.y < b.y or a.y == b.y and a.id < b.id)

	if _vie_eau != null:
		_vie_eau.dessiner_pontons(self, sim, view_rect, _temps, maxf(0.0, _neige))
		if _effets:
			_vie_eau.dessiner_animaux(self, sim, view_rect, _temps, Nuit.obscurite(sim), maxf(0.0, _neige))

	var font: Font = ThemeDB.fallback_font

	# 4. Castles and houses (Afficher_Batiments). FrmMoteur2D draws whole
	# layers in a fixed order with no depth sort between them: resources,
	# buildings, decors, treasures, then every character on top.
	MarcheRendu.dessiner(self, sim, view_rect, _neige)
	var ig: int = 0
	for b in _batiments_a_dessiner(view_rect):
		while ig < gisements.size() and gisements[ig].y + gisements[ig].height <= b.y + b.height:
			_dessiner_gisement(gisements[ig])
			ig += 1
		if b.is_castle:
			_draw_castle(b)
		else:
			_draw_house(b, font)
	while ig < gisements.size():
		_dessiner_gisement(gisements[ig])
		ig += 1

	# 5. Decors (Afficher_Decors, after the buildings)
	for dec in sim.decors:
		if not dec.active:
			continue
		var dd: Dictionary = GameDB.decors[dec.decor_type] if dec.decor_type >= 0 and dec.decor_type < GameDB.decors.size() else {}
		var dw: int = int(dd.get("width", 32))
		var dh: int = int(dd.get("height", 32))
		if not view_rect.intersects(Rect2(float(dec.x), float(dec.y), float(dw), float(dh))):
			continue
		var d_tex: Texture2D = composer.get_decor_tex(dec.decor_type)
		if d_tex != null:
			draw_texture_rect_region(d_tex, Rect2(float(dec.x), float(dec.y), float(dw), float(dh)), Rect2(float(dec.anim_frame * dw), 0.0, float(dw), float(dh)))

	# 6. Treasures (Afficher_Tresors)
	if _treasures_tex != null:
		for tr in sim.treasures:
			if not tr.active or tr.is_empty():
				continue
			if not view_rect.intersects(Rect2(tr.x, tr.y, 26.0, 26.0)) or not _en_vue(tr.x + 13.0, tr.y + 13.0):
				continue
			var tier: int = tr.get_visual_tier()
			if Epiques.dans(tr):   # a boss's epic object: a purple halo that beats
				var bat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
				var ct := Vector2(tr.x + 13.0, tr.y + 13.0)
				for k in range(3):
					draw_circle(ct, 14.0 + k * 5.0 + bat * 3.0, Color(Epiques.COULEUR, 0.24 - k * 0.06))
				draw_arc(ct, 16.0 + bat * 3.0, 0.0, TAU, 32, Color(0.92, 0.70, 1.0, 0.9), 1.5, true)
			draw_texture_rect_region(_treasures_tex, Rect2(tr.x, tr.y, 26.0, 26.0), Rect2(float(tier * 26), 0.0, 26.0, 26.0))

	_dessiner_pieges(view_rect)
	_dessiner_chutes(view_rect, true)
	if not sim.sorts.is_empty():
		GrimoireRendu.sol(self, view_rect)
	if not sim.souffles.is_empty():
		SoufflesRendu.sol(self)

	# 7. Selection Box around Player's Occupied Building (Afficher_CadreSelection)
	var p: VendettaCharacter = sim.get_player()
	if p != null and not p.is_visible() and p.alive:
		var sel_col := Color(1.0, 1.0, 1.0, 0.9)
		if p.is_in_combat():
			sel_col = Color(1.0, 0.1, 0.1, 0.95)
		elif not p.is_idle():
			sel_col = Color(0.35, 0.6, 1.0, 0.95)
		if p.in_own_house or p.in_other_house:
			var hid: int = p.id if p.in_own_house else p.target_house_id
			var oh: VendettaBuilding = sim.get_house(hid)
			if oh != null and oh.is_visible():
				_cadre_batiment_occupe(Rect2(float(oh.x), float(oh.y), float(oh.width), float(oh.height)), sel_col)
		elif p.in_own_castle or p.in_other_castle:
			var cid: int = p.fief_id if p.in_own_castle else p.target_castle_id
			var ocs: VendettaBuilding = sim.get_castle(cid)
			if ocs != null and ocs.is_visible():
				_cadre_batiment_occupe(Rect2(float(ocs.x), float(ocs.y), float(ocs.width), float(ocs.height)), sel_col)

	# 8. Characters and projectiles (Afficher_Persos), over every building
	var debout: Array = GrimoireRendu.debout(self, view_rect) if not sim.sorts.is_empty() else []
	if not sim.souffles.is_empty():
		debout.append_array(SoufflesRendu.debout(self))
	for m: Array in _gestes.morts():
		if _en_vue(m[2].x, m[2].y):
			debout.append([m[2].y + m[1].height - 2.0, _dessiner_mourant.bind(m)])
	debout.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var persos: Array[Dictionary] = _persos_a_dessiner(view_rect)
	var arbres := PackedInt32Array() if _foret == null else _foret.devant(persos)
	var ia: int = 0
	for item in persos:
		while ia < arbres.size() and _foret.pieds[arbres[ia]].y < item["pied"]:
			_foret.voiler(self, arbres[ia], maxf(0.0, _neige))
			ia += 1
		while not debout.is_empty() and debout[0][0] < item["pied"]:   # flames, ice: among them
			debout.pop_front()[1].call()
		_draw_character_entity(item["obj"], p, font, item["pos"])
	while ia < arbres.size():
		_foret.voiler(self, arbres[ia], maxf(0.0, _neige))
		ia += 1
	for d: Array in debout:
		d[1].call()

	# 9. Afficher_Etat_Travail (white progress bar above active player or occupied building)
	if p != null:
		_draw_player_work_bar(p)

	# The fire of the badly damaged houses (EffetsMaisons)
	for i in range(mini(sim.houses.size(), sim.effets_maisons.size())):
		var fm: VisualEffect = sim.effets_maisons[i]
		if fm.active and Saisons.brule(sim.houses[i]):
			var ftex: Texture2D = composer.get_effect_tex(fm.effect_idx)
			var fd: Dictionary = GameDB.effects[fm.effect_idx]
			var fr := Rect2(fm.x, fm.y, float(fd.get("width", 48)), float(fd.get("height", 48)))
			if ftex != null and view_rect.intersects(fr) and _en_vue(fr.get_center().x, fr.get_center().y):
				_dessiner_effet(ftex, fr, fm.step)

	_dessiner_chutes(view_rect, false)
	if not sim.sorts.is_empty():
		GrimoireRendu.dessus(self, view_rect)
	if not sim.souffles.is_empty():
		SoufflesRendu.dessus(self)

	# 10. Visual Effects
	for ve in sim.effects:
		if _effets and Croissants.EFFETS.has(ve.effect_idx) or not ve.active or not _en_vue(ve.x + 24.0, ve.y + 24.0):
			continue
		var etex: Texture2D = composer.get_effect_tex(ve.effect_idx)
		if etex != null:
			var ed: Dictionary = GameDB.effects[ve.effect_idx]
			var ew: int = int(ed.get("width", 48))
			var eh: int = int(ed.get("height", 48))
			_dessiner_effet(etex, Rect2(ve.x, ve.y, float(ew), float(eh)), ve.step)
	_gestes.dessiner(self)

	if _effets:
		if _vie_eau != null:
			_vie_eau.dessiner_mouettes(self, view_rect, _temps, Nuit.obscurite(sim), maxf(0.0, _neige))
		_dessiner_pluie()

	# (not in VB) The night: dark beyond what the hero sees
	if _effets and p != null and not bool(GameSimulation.cfg_temps.get("afficher", false)):
		var nuit: float = Nuit.obscurite(sim)
		if nuit > 0.0:
			var portee: float = Nuit.VUE_HEROS * (1.0 if Nuit.est_mort_vivant(p) else Nuit.COEF_VUE)
			draw_mesh(_maillage_nuit, null, Transform2D(0.0, Vector2(portee, portee), 0.0,
				position_affichee(p) + Vector2(p.width, p.height) * 0.5), Color(1.0, 1.0, 1.0, nuit))

	# 11. Floating Combat/Gold Text
	# AffDegat.Afficher_Degats; a text whose origin is not in the view is skipped
	if bool(GameSimulation.cfg_degats.get("afficher", true)):  # AffDegat.AfficherDegats
		TextesFlottants.dessiner(self)

	# 12. Build placement (Afficher_Surface_A_Batir)
	if ij != null and ij.no_batiment >= 0 and p != null and p.alive:
		var bt: int = ij.no_batiment
		var bd: Dictionary = GameDB.buildings[bt]
		var bw: int = int(bd.get("width", 64))
		var bh: int = int(bd.get("height", 64))
		var bpos: Vector2i = ij.position_batiment(_mouse_world, demi_curseur_monde())
		var valid: bool = ij.emplacement_valide(_mouse_world, demi_curseur_monde())
		var btex: Texture2D = composer.get_building_tex(bt)
		var tint := Color(0.3, 1.0, 0.3, 0.65) if valid else Color(1.0, 0.25, 0.25, 0.65)
		var stages: int = int(bd.get("build_stages", 5))
		var mz: Texture2D = composer.get_building_stage_tex(bt, stages, _densite_ecran())
		if mz != null:
			draw_texture_rect(mz, _au_pixel_ecran(Rect2(float(bpos.x), float(bpos.y), float(bw), float(bh))), false, tint)
		elif btex != null:
			var ch: float = float(btex.get_height()) / float(stages + 1)
			var cw: float = float(btex.get_width()) / float(maxi(1, int(bd.get("anim_frames", 1))))
			draw_texture_rect_region(btex, Rect2(float(bpos.x), float(bpos.y), float(bw), float(bh)), Rect2(0.0, float(stages) * ch, cw, ch), tint)
		dessiner_cadre_placement(self, Rect2(float(bpos.x), float(bpos.y), float(bw), float(bh)), valid)

	# 13. Selection box (Afficher_CadreSelection_Soldats: white = left, red = right)
	if _selection_armee and _bouton_terrain >= 0 and p != null and p.alive and p.soldiers_count > 0:   # a real drag only (RectangleSelectionMin)
		var box := Rect2(_box_start_world, _box_cur_world - _box_start_world).abs()
		draw_rect(box, Color.WHITE if _bouton_terrain == MOUSE_BUTTON_LEFT else Color.RED, false, 1.0)

	# 14. AffTemps.Afficher: the period's image tiled over the world
	if bool(GameSimulation.cfg_temps.get("afficher", false)):
		dessiner_temps(self, sim.temp_en_cours, view_rect)

	# 15. Afficher_Commentaires: see BullesParole, drawn with the interface


## A step of an effect: they are side by side in its sheet, whatever its fineness
func _dessiner_effet(tex: Texture2D, r: Rect2, etape: int) -> void:
	var k: float = tex.get_height() / r.size.y
	draw_texture_rect_region(tex, r, Rect2(etape * r.size.x * k, 0.0, r.size.x * k, r.size.y * k))


func _draw_castle(cs: VendettaBuilding) -> void:
	var fief: Fief = sim.fiefs[cs.fief_id]
	# the image of the fief's people (building_type is always 0 on a castle:
	# every castle was drawn as the Humans' one), its row the fief's age
	var ctex: Texture2D = composer.get_castle_tex(fief.people_idx)
	var state: int = fief.age
	var camp: Texture2D = RepairesMZ.camp(fief.people_idx, cs.width, cs.height) if fief.repaire else null
	if camp != null:
		draw_texture_rect(camp, Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)), false)
		if _neige > 0.0:
			draw_texture_rect(NeigeBatiments.feuille(camp, camp.get_width(), camp.get_height()), Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)), false, Color(1.0, 1.0, 1.0, _neige))
	elif ctex != null:
		var max_rows: int = maxi(1, int(ctex.get_height()) / maxi(1, cs.height))
		state = clampi(state, 0, max_rows - 1)
		draw_texture_rect_region(ctex, Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)), Rect2(0.0, float(state * cs.height), float(cs.width), float(cs.height)),
			RepairesMZ.TEINTE if fief.repaire else Color.WHITE)
		if _neige > 0.0 and str(GameDB.peoples[fief.people_idx].get("image", "")) != "Dragons":   # not on the volcano
			draw_texture_rect_region(NeigeBatiments.feuille(ctex, cs.width, cs.height), Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height)),
				Rect2(0.0, float(state * cs.height), float(cs.width), float(cs.height)), Color(1.0, 1.0, 1.0, _neige))
	if LumieresRendu.eclaire(cs):
		LumieresRendu.dessiner(self, Vector2(cs.x, cs.y), LumieresRendu.chateau(cs, fief), _temps, LumieresRendu.allume(-1 - cs.fief_id, Nuit.obscurite(sim)), LumieresRendu.TAILLE_CHATEAU)
	if cs.hp < float(cs.max_hp):
		_draw_hp_bar(float(cs.x), float(cs.y + cs.height + 2), float(cs.width), 5.0, cs.hp, float(cs.max_hp))
	if fief.changing_age:
		# (an int division made it 0 until the new age: the bar stayed full)
		var prog: float = fief.progression_epoque()
		draw_rect(Rect2(float(cs.x + cs.width + 2), float(cs.y), 5.0, float(cs.height)), Color(0.1, 0.1, 0.1, 0.8), true)
		draw_rect(Rect2(float(cs.x + cs.width + 2), float(cs.y) + float(cs.height) * (1.0 - prog), 5.0, float(cs.height) * prog), Color(0.95, 0.85, 0.25), true)
	TextesFlottants.ecrire(self, TextesFlottants.police(), Vector2(cs.x + cs.width * 0.5, cs.y - 4.0), fief.name, 15.0, Color(0.90, 0.72, 1.0) if fief.repaire else Color(1.0, 0.92, 0.65), 2.6, _densite_ecran())


## World to the window's real pixels. get_screen_transform() leaves out the
## window's content scale (the interface's x2 on a 1440-high screen): the
## buildings were made at half their size on screen, then blown up and
## blurred, the more so the further out the zoom.
func _vers_ecran() -> Transform2D:
	return get_viewport().get_final_transform() * get_global_transform_with_canvas()


## Real screen pixels per world pixel
func _densite_ecran() -> float:
	return _vers_ecran().get_scale().x


## A rect whose top-left corner falls on a whole screen pixel: an image
## made at its on-screen size is then drawn 1:1 (half a pixel off, linear
## filtering spread every edge over two pixels)
func _au_pixel_ecran(r: Rect2) -> Rect2:
	var t: Transform2D = _vers_ecran()
	return Rect2(t.affine_inverse() * (t * r.position).round(), r.size)


func _draw_house(h: VendettaBuilding, _font: Font) -> void:
	var mz: Texture2D = composer.get_building_stage_tex(h.building_type, h.get_visual_state(), _densite_ecran())
	var btex: Texture2D = null if mz != null else composer.get_building_tex(h.building_type)
	var neige: float = 0.0 if Saisons.brule(h) else _neige   # no snow on a burning house
	if mz != null:
		var cadre: Rect2 = _au_pixel_ecran(Rect2(float(h.x), float(h.y), float(h.width), float(h.height)))
		draw_texture_rect(mz, cadre, false)
		if neige > 0.0:
			draw_texture_rect(composer.get_building_stage_tex(h.building_type, h.get_visual_state(), _densite_ecran(), true), cadre, false, Color(1.0, 1.0, 1.0, neige))
	elif btex != null:
		# the classic sheet's own cell size (a building's footprint may have
		# grown since: the Palais), one row per stage, one column per frame
		var bd: Dictionary = GameDB.buildings[h.building_type]
		var rows: int = maxi(1, int(bd.get("build_stages", 0)) + 1)
		var cols: int = maxi(1, int(bd.get("anim_frames", 1)))
		var cw: float = float(btex.get_width()) / float(cols)
		var ch: float = float(btex.get_height()) / float(rows)
		var state: int = clampi(h.get_visual_state(), 0, rows - 1)
		draw_texture_rect_region(btex, Rect2(float(h.x), float(h.y), float(h.width), float(h.height)), Rect2(float(h.anim_frame) * cw, float(state) * ch, cw, ch))
		if neige > 0.0:
			draw_texture_rect_region(NeigeBatiments.feuille(btex, int(cw), int(ch), 0.4), Rect2(float(h.x), float(h.y), float(h.width), float(h.height)),
				Rect2(float(h.anim_frame) * cw, float(state) * ch, cw, ch), Color(1.0, 1.0, 1.0, neige))
	PharesRendu.dessiner(self, h, _temps)
	if LumieresRendu.eclaire(h):
		LumieresRendu.dessiner(self, Vector2(h.x, h.y), LumieresRendu.points(h), _temps, LumieresRendu.allume(h.id, Nuit.obscurite(sim)))
	if h.effective_hp() < float(h.max_hp):
		_draw_hp_bar(float(h.x), float(h.y + h.height + 1), float(h.width), 4.0, h.effective_hp(), float(h.max_hp))


## (not in VB) The traps: those of one's side, and faintly those of the enemy
## the hero is about to step on. A set one is a mere trace in the ground, whose
## colours show through it. A closed one is seen by everybody.
func _dessiner_pieges(vue: Rect2) -> void:
	if _pieges_tex == null or sim.pieges.is_empty():
		return
	var p: VendettaCharacter = sim.get_player()
	for t: Dictionary in sim.pieges:
		var ici := Vector2(t["x"], t["y"])
		if not vue.has_point(ici) or not _en_vue(ici.x, ici.y):
			continue
		var ferme: bool = int(t["ferme"]) > 0
		var alpha: float = 0.7
		if ferme:
			alpha = clampf(2.0 * (Sorts.PIEGE_FERME - float(sim.duree_partie - int(t["ferme"])) / maxf(1.0, sim.speed_hz)), 0.0, 1.0)
		elif p == null or p.team_id != int(t["equipe"]):
			if p == null or not p.is_visible() or ici.distance_to(Vector2(p.x + p.width * 0.5, p.y + p.height)) > Sorts.PIEGE_REPERE:
				continue
			alpha = 0.45
		var type: int = int(GameDB.objects[int(t["objet"])]["piege"]["image"])
		var l: float = 40.0
		draw_texture_rect_region(_pieges_tex, Rect2((ici - Vector2(20.0, 26.0 if ferme else 22.0)).round(), Vector2(l, l)),
			Rect2(type * l * FINESSE, l * FINESSE if ferme else 0.0, l * FINESSE, l * FINESSE), Color(1.0, 1.0, 1.0, alpha))


## (not in VB) Meteors and stars: `sol`, their shadow growing on the ground
## where they will fall; else themselves, over everybody
func _dessiner_chutes(vue: Rect2, sol: bool) -> void:
	for t: Dictionary in sim.chutes:
		var ici := Vector2(t["x"], t["y"])
		if _astres_tex == null or not vue.grow(200.0).has_point(ici) or not _en_vue(ici.x, ici.y):
			continue
		var pluie: Dictionary = GameDB.objects[int(t["objet"])]["sort"]["pluie"]
		var duree: float = Sorts.CHUTE * maxf(1.0, sim.speed_hz)
		var reste: float = (float(int(t["impact"]) - sim.duree_partie) - interp_alpha) / duree   # 1 at the top, 0 on the ground
		var etoile: bool = int(pluie["astre"]) == 1
		if sol:
			var r: float = float(pluie["souffle"]) * clampf(1.2 - reste * 0.6, 0.25, 1.0)
			if reste < 1.6:
				draw_mesh(_maillage_halo, null, Transform2D(0.0, Vector2(r, r * 0.6), 0.0, ici),
					Color(0.65, 0.45, 1.0, 0.45) if etoile else Color(1.0, 0.35, 0.08, 0.6))
		elif reste < 1.0:
			var chemin := Vector2(-110.0, -300.0)
			var l: float = 26.0 if etoile else 52.0
			var e: int = (Time.get_ticks_msec() / 70) % 2 + (2 if etoile else 0)
			draw_set_transform(ici + chemin * maxf(0.0, reste), (-chemin).angle() - PI * 0.5)
			draw_texture_rect_region(_astres_tex, Rect2(-l * 0.5, -l * 1.75, l, l * 2.0), Rect2(e * 96.0, 0.0, 96.0, 192.0))
			draw_set_transform(Vector2.ZERO)


## The tornado standing on `pied`
func _dessiner_tornade(pied: Vector2, alpha: float) -> void:
	if _tornade_tex == null:
		return
	var e: int = (Time.get_ticks_msec() / 60) % TORNADE_ETAPES
	draw_texture_rect_region(_tornade_tex, Rect2((pied - Vector2(TORNADE.x * 0.5, TORNADE.y - 7.0)).round(), TORNADE), Rect2(Vector2(e * TORNADE.x, 0.0) * FINESSE, TORNADE * FINESSE), Color(1.0, 1.0, 1.0, alpha))


var _haches: Dictionary = {}           # race of a projectile -> is it a thrown axe

## The projectiles of Sorts. False: another one, drawn as usual
func _dessiner_projectile(c: VendettaCharacter, pos: Vector2) -> bool:
	if c.is_projectile and c.race_idx == Phares.race_sphere:
		PharesRendu.dessiner_sphere(self, _maillage_halo, c, pos + Vector2(c.width, c.height) * 0.5, _temps)
		return true
	if not c.is_projectile:
		return false
	var centre: Vector2 = pos + Vector2(c.width, c.height) * 0.5
	if TechniquesRendu.projectile(self, c, centre):
		return true
	if not Sorts.races.values().has(c.race_idx):
		if not _haches.has(c.race_idx):
			_haches[c.race_idx] = str(GameDB.races[c.race_idx].get("appearance_path_m", "")).to_lower().ends_with("haches")
		if not _haches[c.race_idx]:
			return false
		var hache: Texture2D = composer.get_tex("Persos/Projectiles/Haches/Hache1")   # it spins as it flies
		if hache == null:
			return false
		var cadre: Vector2 = AppearanceComposer.cadre(hache)
		draw_set_transform(centre, _temps * (-16.0 if c.dir_x < c.x else 16.0))
		draw_texture_rect_region(hache, Rect2(-cadre * 0.5, cadre), Rect2(Vector2(cadre.x, 0.0) * FINESSE, cadre * FINESSE))
		draw_set_transform(Vector2.ZERO)
		return true
	if c.race_idx == int(Sorts.races["tornade"]):
		_dessiner_tornade(centre + Vector2(0.0, c.height * 0.5), 1.0)
	elif _givre_tex != null:
		var boule: bool = c.race_idx == int(Sorts.races["grand_givre"])
		var t: float = 48.0
		var e: int = (Time.get_ticks_msec() / 70) % 4
		draw_set_transform(centre, 0.0 if boule else Vector2(c.dir_x - c.x, c.dir_y - c.y).angle())
		draw_texture_rect_region(_givre_tex, Rect2(-t * 0.5, -t * 0.5, t, t), Rect2(Vector2(e * t, t if boule else 0.0) * FINESSE, Vector2(t, t) * FINESSE))
		draw_set_transform(Vector2.ZERO)
	return true


func _draw_character_entity(c: VendettaCharacter, player: VendettaCharacter, _font: Font, pos: Vector2) -> void:
	if _dessiner_projectile(c, pos):
		return
	if Mer.est_kraken(sim, c):
		_dessiner_kraken(c, player, pos)
		return
	var leve: float = Sorts.hauteur(sim, c, interp_alpha - 1.0) if c.envol_fin > 0 else 0.0
	var pied_tornade := Vector2.ZERO
	if leve > 0.0:   # carried by a tornado: drawn behind them, then lightly in front
		pied_tornade = pos + Vector2(c.width * 0.5, c.height + 2.0)
		_dessiner_tornade(pied_tornade, minf(1.0, leve * 1.5) * 0.9)
		pos += Vector2(sin(Time.get_ticks_msec() * 0.012) * 5.0 * leve, -leve * Sorts.HAUTEUR)
	var feet := Vector2(pos.x + float(c.width) * 0.5, pos.y + float(c.height) - 3.0)

	# The VB test of the terrain is half a cell off: it put people in the water on
	# the grass. Here they sink little by little as they leave the bank
	var water_clip: int = 0
	var fond: float = 0.0
	var barque: bool = false
	if not c.effective_flying() and c.alive:
		var barques: Barques = sim.world.barques()
		fond = barques.immersion(feet, float(c.width) * 0.33)
		if fond > 0.0:
			var lac: int = barques.lac_de(sim, c)
			barque = _vie_eau != null and leve <= 0.0 and lac > 0 and barques.en_barque(sim, c, feet)
			if lac > 0 and barques.dans_lac(feet, lac):
				fond = minf(fond, 0.35)   # the owner of a boat wades to it, never swims there
			water_clip = roundi(fond * float(GameDB.terrains[WorldMap.T_EAU].get("offset_y", 0)))
	# Getting in and out takes a moment: the boat fades in under who climbs into it;
	# left behind, it stays on the water and fades out
	var monte: float = 0.0
	var bateau: Dictionary = _embarques.get(c.get_instance_id(), {})
	if barque or not bateau.is_empty():
		monte = move_toward(float(bateau.get("k", 0.0)), 1.0 if barque else 0.0, _delta / DUREE_EMBARQUER)
		if barque:
			var houle: float = sin(_temps * 2.1 + c.id) * 0.7 * monte   # the boat rocks, whoever is in it with it
			feet.y += houle
			pos.y += houle
			bateau = {"pied": feet, "sens": c.facing}
		bateau["k"] = monte
		if monte > 0.0:
			_embarques[c.get_instance_id()] = bateau
		else:
			_embarques.erase(c.get_instance_id())
		var doux: float = smoothstep(0.0, 1.0, monte)
		pos.y -= VieEau.ASSISE * doux
		if barque:
			water_clip = roundi(water_clip * (1.0 - doux))

	# Soft ground shadow: the sheets have their own, a phoenix has none
	if _effets and GrimoireRendu.phenix(c) and water_clip <= 0:
		var vole: bool = c.effective_flying()
		var rx: float = float(c.width) * (0.32 if vole else 0.42)
		var centre: Vector2 = feet + Vector2(0.0, 14.0 if vole else 1.0)
		draw_mesh(_maillage_ombre, null, Transform2D(0.0, Vector2(rx, maxf(3.0, rx * 0.36)), 0.0, centre),
			Color(1.0, 1.0, 1.0, 0.22 if vole else 0.38))

	# in the water the rings lie flat on its surface, at the waterline
	var dans_eau: bool = water_clip > 0
	var centre_anneau: Vector2 = Vector2(feet.x, pos.y + float(c.height - water_clip)) if dans_eau else feet
	var ecrase: float = 0.45 if dans_eau or barque else 1.0
	var large: float = 8.0 if barque else 0.0   # round the whole boat
	var rayon: float = maxf(11.0, taille_affichee(c).x * 0.34) + large   # round a dragon too
	if c.is_player:
		var pcol := Color(1.0, 1.0, 1.0, 0.9)  # Idle = White
		if c.is_in_combat():
			pcol = Color(1.0, 0.1, 0.1, 0.95)  # Combat = Red
		elif not c.is_idle():
			pcol = Color(0.0, 0.15, 0.85, 0.95)  # Moving/Working = Blue
		if barque:   # a mere trace: the boat shows well enough where the hero is
			pcol.a *= 0.55 if c.is_in_combat() else 0.22
		_anneau(centre_anneau, rayon, ecrase, pcol)
	elif sim.est_ami(c):   # another player
		_anneau(centre_anneau, rayon, ecrase, Color(COL_AMI, 0.45 if barque else 0.95))
	elif ij != null and ij.armee_selectionnee and ij.soldats_selectionnes.has(c.id):
		_anneau(centre_anneau, rayon - 1.0, ecrase, Color(0.2, 0.9, 1.0, 0.9))
	elif player != null and player.action == VendettaCharacter.ACTION_ATTACK_CHAR and player.target_char_id == c.id:
		_anneau(centre_anneau, rayon, ecrase, Color(1.0, 0.2, 0.2, 0.9))
	if barque:
		var avant: Vector2 = _pos_precedentes.get(c.get_instance_id(), Vector2(c.x, c.y))
		_vie_eau.dessiner_sillage(self, c, feet, _temps, avant.distance_to(Vector2(c.x, c.y)) > 0.5, monte)
	if monte > 0.0 and _vie_eau != null:
		_vie_eau.dessiner_barque(self, int(bateau["sens"]), bateau["pied"], false, monte)

	var alpha: float = 1.0 if c.alive else 0.45
	var teinte := Color.WHITE
	var touche: float = 0.0
	var flash = _flashs.get(c.get_instance_id())
	if flash != null:
		# Hit: red all over, then back to their colours
		touche = smoothstep(0.0, 0.5, float(flash) / DUREE_FLASH)
	if c.alive and not c.temp_effects.is_empty() and Sorts.givre(c):
		teinte *= TEINTE_GIVRE
	if c.alive and not c.temp_effects.is_empty() and (c.bonus_berserk > c.berserk or Grimoire.a_effet(c, "enrage")):   # red as long as the rage lasts
		teinte *= Color.WHITE.lerp(TEINTE_RAGE, 0.6 + 0.4 * sin(_temps * 9.0))
	var esprit: Color = GrimoireRendu.teinte(c)
	teinte *= Color(esprit.r, esprit.g, esprit.b)
	alpha *= esprit.a
	if c.voile_fin > 0:
		alpha *= TechniquesRendu.voile(sim, c)
	if touche > 0.0:
		teinte = Croissants.silhouette(touche)
	var geste: Array = _gestes.geste(c) if _effets and not c.is_projectile and not Techniques.est_tourelle(c) else []
	var corps: Array = _gestes.corps(c, geste)
	pos += corps[0]
	composer.geste = geste
	composer.pose = _gestes.pose(c, geste)
	composer.pose_sens = Gestes.sens_coup(geste)
	var deforme: bool = corps[1] != 0.0 or corps[2] != Vector2.ONE
	if deforme:   # leaning, squeezed, round their feet
		var appui: Vector2 = pos + Vector2(c.width * 0.5, c.height)
		composer.penche = Transform2D(0.0, appui) * Transform2D(corps[1], corps[2], 0.0, Vector2.ZERO) * Transform2D(0.0, -appui)
		draw_set_transform_matrix(composer.penche)
	var repaire: Fief = RepairesMZ.fief_de(sim, c)
	if GrimoireRendu.dessiner(self, c, pos, alpha, water_clip, teinte) or FauneRendu.dessiner(self, composer, sim, c, pos, alpha, water_clip, teinte):
		pass
	elif repaire == null:
		composer.draw_character(self, c, pos, alpha, water_clip, teinte, barque)
	else:
		composer.draw_character(self, c, pos, alpha, water_clip, teinte, false, RepairesMZ.image(repaire, c))
	if deforme:
		draw_set_transform(Vector2.ZERO)
	composer.penche = Transform2D.IDENTITY
	composer.geste = []
	composer.pose = -1
	composer.pose_sens = 0
	if not geste.is_empty() and not geste[1]:
		composer.pointe = pos + Vector2(c.width * 0.5, c.height * 0.4) + geste[3] * c.width * 0.6
	if not geste.is_empty():
		_gestes.magie(self, c, composer.pointe)
	pos -= corps[0]
	if barque:
		_vie_eau.dessiner_barque(self, c.facing, feet, true, monte)
	pos.y += VieEau.ASSISE * smoothstep(0.0, 1.0, monte)
	if leve > 0.0:
		_dessiner_tornade(pied_tornade, leve * 0.4)
	if dans_eau:
		_remous(c, Vector2(feet.x, pos.y + float(c.height - water_clip)), fond)

	# 3 compact bars BELOW character when < max (HP green/red, Attack red, Defense blue)
	if c.alive and not c.is_projectile:
		var by_off: float = pos.y + float(c.height) + 1.0
		if c.hp < float(c.bonus_max_hp):
			_draw_hp_bar(pos.x, by_off, float(c.width), 3.0, c.hp, float(c.bonus_max_hp))
			by_off += 4.0
		if c.attack < float(c.bonus_max_attack):
			_draw_hp_bar(pos.x, by_off, float(c.width), 3.0, c.attack, float(c.bonus_max_attack), Color(0.95, 0.1, 0.1))
			by_off += 4.0
		if c.defense < float(c.bonus_max_defense):
			_draw_hp_bar(pos.x, by_off, float(c.width), 3.0, c.defense, float(c.bonus_max_defense), Color(0.15, 0.45, 1.0))
	elif not c.alive and c.action == VendettaCharacter.ACTION_RESURRECT:
		_draw_hp_bar(pos.x, pos.y - 6.0, float(c.width), 3.0, 100.0 - c.resurrection_timer, 100.0, Color(0.95, 0.95, 1.0))


## They redden, sink and crumble (Gestes.etat_mort)
func _dessiner_mourant(m: Array) -> void:
	var c: VendettaCharacter = m[1]
	var e: Array = Gestes.etat_mort(m)
	var appui: Vector2 = (e[0] as Vector2).round() + Vector2(c.width * 0.5, c.height)
	composer.penche = Transform2D(0.0, e[1], 0.0, appui) * Transform2D(0.0, -appui)
	draw_set_transform_matrix(composer.penche)
	var teinte: Color = Croissants.silhouette(1.0, e[2])
	var repaire: Fief = RepairesMZ.fief_de(sim, c)
	if not GrimoireRendu.dessiner(self, c, appui - Vector2(c.width * 0.5, c.height), 1.0, 0, teinte) and not FauneRendu.dessiner(self, composer, sim, c, appui - Vector2(c.width * 0.5, c.height), 1.0, 0, teinte):
		composer.draw_character(self, c, appui - Vector2(c.width * 0.5, c.height), 1.0, 0, teinte, true, RepairesMZ.image(repaire, c) if repaire != null else "")
	draw_set_transform(Vector2.ZERO)
	composer.penche = Transform2D.IDENTITY


func _dessiner_kraken(c: VendettaCharacter, player: VendettaCharacter, pos: Vector2) -> void:
	if not c.alive:
		return
	var pied := Vector2(pos.x + c.width * 0.5, pos.y + c.height - 3.0)
	if player != null and player.action == VendettaCharacter.ACTION_ATTACK_CHAR and player.target_char_id == c.id:
		_anneau(pied, 40.0, 0.4, Color(1.0, 0.2, 0.2, 0.9))
	var k: float = clampf(float(_flashs.get(c.get_instance_id(), 0.0)) / DUREE_FLASH, 0.0, 1.0)
	MerRendu.dessiner_kraken(self, sim, c, pied, _temps, Color(1.0 + 1.6 * k, 1.0 + 0.8 * k, 1.0 + 0.8 * k))
	if c.hp < float(c.bonus_max_hp):
		_draw_hp_bar(pied.x - 28.0, pied.y + 20.0, 56.0, 4.0, c.hp, float(c.bonus_max_hp))


## Size of the image of a character, its feet on the bottom of its box
func taille_affichee(c: VendettaCharacter) -> Vector2:
	var repaire: Fief = RepairesMZ.fief_de(sim, c)
	var image: String = RepairesMZ.image(repaire, c) if repaire != null else GrimoireRendu.image(c)
	if image == "":
		image = FauneRendu.image(sim, c)
	return composer.taille(c) if image == "" else AppearanceComposer.taille_image(image)


## A ring round a character's feet; flattened (ecrase < 1) on the water
func _anneau(centre: Vector2, rayon: float, ecrase: float, col: Color) -> void:
	if ecrase >= 1.0:
		draw_arc(centre, rayon, 0.0, TAU, 32, col, 1.5, true)
		return
	draw_set_transform(centre, 0.0, Vector2(1.0, ecrase))
	draw_arc(Vector2.ZERO, rayon + 2.0, 0.0, TAU, 32, col, 1.5 / ecrase * 0.7, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ripples where a character meets the water: a light line at the waterline
## and rings spreading out and fading (wider, more of them while it moves)
func _remous(c: VendettaCharacter, centre: Vector2, force: float = 1.0) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0 + float(c.id) * 0.37
	var bouge: bool = not c.is_idle()
	var demi: float = float(c.width) * 0.38
	draw_set_transform(centre, 0.0, Vector2(1.0, 0.4))
	# the line where the body enters the water
	draw_arc(Vector2.ZERO, demi, 0.0, TAU, 28, Color(0.85, 0.95, 1.0, 0.55 * force), 2.0, true)
	var n: int = 3 if bouge else 2
	var periode: float = 0.9 if bouge else 1.6
	for i in range(n):
		var k: float = fmod(t / periode + float(i) / float(n), 1.0)
		var r: float = demi + k * (10.0 if bouge else 6.0) * force
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0.8, 0.92, 1.0, 0.45 * (1.0 - k) * force), 1.6, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------ effect glow
## Additive halos under the bright spell / fire effects (_CoucheLueurs._draw)
func _dessiner_lueurs(couche: CanvasItem) -> void:
	if sim == null or not _effets:
		return
	var vue: Rect2 = _get_viewport_world_rect()
	_dessiner_lumieres(couche, vue)
	var nuit: float = Nuit.obscurite(sim)
	for h in sim.houses:
		if Phares.est(h.building_type) and vue.grow(320.0).has_point(Vector2(h.x, h.y)) and _en_vue(h.x + h.width * 0.5, h.y + h.height * 0.5):
			PharesRendu.eclairer(couche, _maillage_halo, h, _temps, nuit)
	if not sim.sorts.is_empty():
		GrimoireRendu.eclairer(self, couche, vue)
	if not sim.souffles.is_empty():
		SoufflesRendu.eclairer(self, couche)
	if _vie_eau != null:
		_vie_eau.dessiner_meduses(couche, _maillage_halo, vue, _temps, Nuit.obscurite(sim), maxf(0.0, _neige))
	for ve in sim.effects:
		if _effets and Croissants.EFFETS.has(ve.effect_idx) or not ve.active or not _en_vue(ve.x + 24.0, ve.y + 24.0):
			continue
		var lueur: Color = _couleur_lueur(ve.effect_idx)
		if lueur.a <= 0.0:
			continue
		var ed: Dictionary = GameDB.effects[ve.effect_idx]
		var ew: float = float(ed.get("width", 48))
		var eh: float = float(ed.get("height", 48))
		# A pool of light on the ground around the effect's base, wider than tall
		var rayon: float = maxf(ew, eh) * 1.1
		var sol: int = int(ed.get("ground", 0))
		var centre := Vector2(float(ve.x) + ew * 0.5, float(ve.y) + (sol if sol > 0 else eh * 0.82))
		if not vue.intersects(Rect2(centre - Vector2(rayon, rayon), Vector2(rayon, rayon) * 2.0)):
			continue
		# Rises and fades with the animation, with a slight flicker
		var t: float = clampf(ve.temps / maxf(1.0, float(ve.nombre_etapes)), 0.0, 1.0)
		var enveloppe: float = sin(PI * minf(1.0, t * 1.4 + 0.15))
		var vacille: float = 0.9 + 0.1 * sin(_temps * 23.0 + float(ve.x) * 0.37)
		var force: float = lueur.a * enveloppe * vacille
		couche.draw_mesh(_maillage_halo, null, Transform2D(0.0, Vector2(rayon, rayon * 0.6), 0.0, centre),
			Color(lueur.r, lueur.g, lueur.b, force))


## Not in VB: the drops or flakes of Saisons. Each one keeps its place in the
## world while the camera moves, and wraps round the edges of the view.
func _dessiner_pluie() -> void:
	var force: float = Saisons.pluie(sim)
	if force <= 0.0:
		return
	var vue: Rect2 = get_view_world_rect().grow(24.0)
	var hiver: bool = Saisons.saison(sim) == Saisons.HIVER
	draw_rect(vue, Color(0.75, 0.8, 0.9, 0.06 * force) if hiver else Color(0.08, 0.12, 0.22, 0.20 * force))
	var n: int = int(minf(vue.size.x * vue.size.y / 2600.0, 900.0) * force)
	var vitesse: Vector2 = Vector2(18.0, 55.0) if hiver else Vector2(-110.0, 620.0)
	var traits := PackedVector2Array()
	for i in range(n):
		var h: int = hash(i)
		var allure: float = 0.75 + float(h >> 20 & 255) / 510.0
		var p := Vector2(float(h & 1023) / 1024.0 * vue.size.x, float(h >> 10 & 1023) / 1024.0 * vue.size.y) + vitesse * allure * _temps
		if hiver:
			p.x += sin(_temps * 1.3 + float(i)) * 9.0
		p = vue.position + Vector2(fposmod(p.x - vue.position.x, vue.size.x), fposmod(p.y - vue.position.y, vue.size.y))
		if hiver:
			draw_rect(Rect2(p, Vector2(2.0, 2.0) * allure), Color(1.0, 1.0, 1.0, 0.85))
		else:
			traits.append(p)
			traits.append(p + vitesse.normalized() * 13.0 * allure)
	if not traits.is_empty():
		draw_multiline(traits, Color(0.72, 0.82, 0.96, 0.45), 1.0)


## At night, the light of the buildings: their torches and lanterns, and the
## windows of those with somebody inside; the more drinkers in a tavern, the brighter
func _dessiner_lumieres(couche: CanvasItem, vue: Rect2) -> void:
	var nuit: float = Nuit.obscurite(sim)
	if nuit <= 0.0:
		return
	var gens: Dictionary = Nuit.occupants(sim)
	for i in range(sim.houses.size()):
		var h: VendettaBuilding = sim.houses[i]
		var r := Rect2(float(h.x), float(h.y), float(h.width), float(h.height))
		if not vue.intersects(r.grow(60.0)) or not LumieresRendu.eclaire(h) or not _en_vue(r.get_center().x, r.get_center().y):
			continue
		LumieresRendu.eclairer(couche, _maillage_halo, r.position, LumieresRendu.points(h), _temps, LumieresRendu.allume(h.id, nuit), r.end.y)
		if gens.has(i):
			LumieresRendu.fenetres(couche, _maillage_halo, h, nuit, _temps, minf(1.0, int(gens[i]) / 5.0) if Nuit.est_taverne(sim, i) else 0.0)
	for cs in sim.castles:
		var r := Rect2(float(cs.x), float(cs.y), float(cs.width), float(cs.height))
		if vue.intersects(r.grow(60.0)) and LumieresRendu.eclaire(cs) and _en_vue(r.get_center().x, r.get_center().y):
			LumieresRendu.eclairer(couche, _maillage_halo, r.position, LumieresRendu.chateau(cs, sim.fiefs[cs.fief_id]), _temps, LumieresRendu.allume(-1 - cs.fief_id, nuit), 0.0, LumieresRendu.TAILLE_CHATEAU)
	for f in Caravanes.marches(sim):
		var v: Vector2 = Caravanes.lieu(sim, f)
		if vue.grow(160.0).has_point(v) and _en_vue(v.x, v.y):
			LumieresRendu.eclairer(couche, _maillage_halo, v, LumieresRendu.MARCHES, _temps, LumieresRendu.allume(-1 - f.id, nuit), 0.0)


## What gives light: fire, lightning, magic; not a blade, a stone, some smoke
const LUMINEUX: Array[int] = [2, 3, 4, 5, 7, 10, 12, 16, 18, 21, 22, 23, 24, 26, 28, 29, 30, 34, 35, 36, 39, 41, 51, 52, 54]

## Halo colour of an effect from its own sprite sheet: the hue of its bright
## pixels, and a strength that grows with how bright and saturated they are
## (fire and magic glow, a dark claw mark hardly does)
func _couleur_lueur(idx: int) -> Color:
	if _couleurs_lueurs.has(idx):
		return _couleurs_lueurs[idx]
	var resultat := Color(0.0, 0.0, 0.0, 0.0)
	var tex: Texture2D = composer.get_effect_tex(idx) if idx in LUMINEUX else null
	var img: Image = tex.get_image() if tex != null else null
	if img != null:
		if img.is_compressed():
			img.decompress()
		var somme := Vector3.ZERO
		var poids: float = 0.0
		var n: int = 0
		var pas_x: int = maxi(1, img.get_width() / 160)
		var pas_y: int = maxi(1, img.get_height() / 48)
		for y in range(0, img.get_height(), pas_y):
			for x in range(0, img.get_width(), pas_x):
				var px: Color = img.get_pixel(x, y)
				if px.a < 0.5:
					continue
				n += 1
				var v: float = maxf(px.r, maxf(px.g, px.b))
				var w: float = v * v * v * (0.35 + px.s)  # bright, colourful pixels set the hue
				somme += Vector3(px.r, px.g, px.b) * w
				poids += w
		if n > 0 and poids > 0.0:
			var c: Vector3 = somme / poids
			var m: float = maxf(c.x, maxf(c.y, c.z))
			if m > 0.0:
				c /= m
			resultat = Color(c.x, c.y, c.z, clampf(poids / float(n) * 0.6, 0.0, 0.34))
	_couleurs_lueurs[idx] = resultat
	return resultat


func _draw_hp_bar(bx: float, by: float, bw: float, bh: float, cur: float, max_v: float, fill_col: Color = Color.TRANSPARENT) -> void:
	var ratio: float = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
	var col: Color = fill_col
	if fill_col == Color.TRANSPARENT:
		if ratio > 0.5: col = Color(0.2, 0.85, 0.25)
		elif ratio > 0.25: col = Color(0.95, 0.6, 0.1)
		elif ratio > 0.1: col = Color(0.95, 0.2, 0.2)
		else: col = Color(0.55, 0.05, 0.05)
	draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0, 0, 0, 0.7), true)   # outline
	draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.06, 0.08, 0.9), true)                    # groove
	if bw * ratio > 0.25:   # thinner, it is no polygon
		_remplir_barre(Rect2(bx, by, bw * ratio, bh), col, false)


## A bar's filling: lighter on its leading side, a shine along it
func _remplir_barre(r: Rect2, col: Color, vertical: bool) -> void:
	var clair: Color = col.lightened(0.3)
	var sombre: Color = col.darkened(0.3)
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	if vertical:   # left to right: light then dark
		draw_polygon(pts, PackedColorArray([clair, sombre, sombre, clair]))
		draw_rect(Rect2(r.position.x, r.position.y, 1.0, r.size.y), Color(1, 1, 1, 0.3), true)
	else:          # top to bottom
		draw_polygon(pts, PackedColorArray([clair, clair, sombre, sombre]))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1.0), Color(1, 1, 1, 0.3), true)


## Afficher_CadreSelection: the building the player is in, corner brackets
## in the state's colour (no outline between them), each over a soft dark
## edge so it reads on any ground
func _cadre_batiment_occupe(r: Rect2, col: Color) -> void:
	var k: float = minf(12.0, minf(r.size.x, r.size.y) / 3.0)
	var coins: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for passe in range(2):
		var c: Color = Color(0, 0, 0, 0.4) if passe == 0 else col
		var epais: float = 4.0 if passe == 0 else 2.5
		for i in range(4):
			var o: Vector2 = coins[i]
			var sx: float = 1.0 if i == 0 or i == 3 else -1.0
			var sy: float = 1.0 if i < 2 else -1.0
			draw_line(o, o + Vector2(k * sx, 0.0), c, epais)
			draw_line(o, o + Vector2(0.0, k * sy), c, epais)


func _draw_player_work_bar(p: VendettaCharacter) -> void:
	# Gathering, production, crafting and house stock are drawn as a floating
	# recipe card by VendettaHUD; only castle resurrection remains here.
	if p.in_own_castle and not p.alive:
		if p.resurrection_lives != 0:
			var cs: VendettaBuilding = sim.get_castle(p.fief_id)
			if cs != null and cs.is_visible():
				_draw_hp_bar(float(cs.x), float(cs.y) - 5.0, float(cs.width), 5.0, 100.0 - p.resurrection_timer, 100.0, Color(1.0, 1.0, 1.0))


## AffTemps.Afficher. The Temps images are a screen door (12.5 to 50 % of
## the pixels solid, the rest holes) that VB tiled at 1:1 to darken the
## world; scaled by the zoom each dot became a visible grid. The same
## darkening is drawn as one flat tint: the dots' mean colour, as opaque as
## the share of the image they cover.
func dessiner_temps(canvas: CanvasItem, indice: int, zone: Rect2) -> void:
	var liste: Array = GameSimulation.cfg_temps.get("temps", [])
	if indice < 0 or indice >= liste.size() or not bool(liste[indice]["afficher"]):
		return
	var teinte: Color = teinte_temps(str(liste[indice]["image"]))
	if teinte.a > 0.0:
		canvas.draw_rect(zone, teinte)


static var _teintes_temps: Dictionary = {}

## Mean colour of a Temps image's solid pixels, alpha = their share
func teinte_temps(image: String) -> Color:
	if _teintes_temps.has(image):
		return _teintes_temps[image]
	var teinte := Color(0, 0, 0, 0)
	var tex: Texture2D = composer.get_tex("Temps/" + image)
	var im: Image = tex.get_image() if tex != null else null
	if im != null and not im.is_empty():
		if im.is_compressed():
			im.decompress()
		var somme := Color(0, 0, 0, 0)
		var pleins: int = 0
		for y in im.get_height():
			for x in im.get_width():
				var c: Color = im.get_pixel(x, y)
				if c.a > 0.5:
					somme += c
					pleins += 1
		if pleins > 0:
			teinte = Color(somme.r / pleins, somme.g / pleins, somme.b / pleins,
				float(pleins) / float(im.get_width() * im.get_height()))
	_teintes_temps[image] = teinte
	return teinte
