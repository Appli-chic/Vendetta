extends Node2D
## Root controller for GameWorld scene: owns GameSimulation, WorldRenderer,
## VendettaHUD (1-for-1 UI), fixed-tick simulation driver, and full Touches.ini shortcuts.

var sim: GameSimulation
var renderer: WorldRenderer
var vendetta_hud: VendettaHUD

var _hud_layer: CanvasLayer
var menu_pause: MenuPause
var _couche_menu: CanvasLayer
var _pause_avant_menu: bool = false   # Jeu.EnPause when Escape opened the menu
var _tick_accum: float = 0.0
## The world save this game was loaded from or last saved to: saving again
## writes over it ("" until then: a new dated save)
var nom_sauvegarde: String = ""
var _speed_mult: float = 1.0
## false while the game is being prepared behind the loading screen
var charge: bool = false
signal chargement_termine
var _ecran_chargement: EcranChargement
var _couche_chargement: CanvasLayer
var _erreur_chargement: String = ""   # "fatale:..." or "commencer" from the thread


func _ready() -> void:
	sim = GameSimulation.new()

	renderer = WorldRenderer.new()
	add_child(renderer)
	renderer.right_clicked_world.connect(_on_right_clicked_world)

	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)
	vendetta_hud = VendettaHUD.new()
	vendetta_hud.quit_to_menu_requested.connect(_return_to_menu)
	vendetta_hud.save_world_requested.connect(_quick_save)
	_hud_layer.add_child(vendetta_hud)

	# Pause menu (Escape), over the HUD
	_couche_menu = CanvasLayer.new()
	_couche_menu.layer = 10
	add_child(_couche_menu)
	_creer_menu_pause()

	if Reseau.est_client() and Reseau.client != null:
		_connecter_signaux_sim(0)
		_rejoindre_partie_reseau()
		charge = true
		chargement_termine.emit()
	else:
		_charger_partie()


## The simulation's signals reach nodes: while the loading thread runs they
## are deferred to the main thread (flags = CONNECT_DEFERRED)
var _signaux_sim: Array = []

func _connecter_signaux_sim(flags: int) -> void:
	for co in _signaux_sim:
		if sim.is_connected(co[0], co[1]):
			sim.disconnect(co[0], co[1])
	_signaux_sim = [
		["sfx_requested", func(fn: String) -> void: VendettaAudio.play_sfx(fn, true)],
		["world_sfx_requested", _on_world_sfx_requested],
		["music_mood_changed", func(mood: String, optional: bool) -> void: VendettaAudio.play_music_mood(mood, optional)],
		["game_ended", _on_game_ended],
		["log_message", _on_sim_log],
		["evenement_annonce", func(a: Dictionary) -> void: vendetta_hud.annoncer(a)],
	]
	for co in _signaux_sim:
		sim.connect(co[0], co[1], flags)


## A new game, a scenario or a save: prepared on a worker thread (world
## generation, castles, roads, terrain layers) behind the loading screen,
## whose bar follows Chargement.progression; then the main thread only
## adds the prepared nodes and binds the HUD
func _charger_partie() -> void:
	_couche_chargement = CanvasLayer.new()
	_couche_chargement.layer = 20
	add_child(_couche_chargement)
	_ecran_chargement = EcranChargement.new()
	var load_imgs: Array[String] = GameDB.get_loading_images()
	if not load_imgs.is_empty():
		_ecran_chargement.texture = vendetta_hud.composer.get_tex(load_imgs[randi() % load_imgs.size()])
	_ecran_chargement.astuce = GameDB.get_random_tip()
	_couche_chargement.add_child(_ecran_chargement)
	_hud_layer.visible = false
	vendetta_hud.process_mode = Node.PROCESS_MODE_DISABLED
	renderer.process_mode = Node.PROCESS_MODE_DISABLED

	_connecter_signaux_sim(CONNECT_DEFERRED)
	Chargement.commencer()
	# the loading screen is on screen before the work starts
	await get_tree().process_frame
	var tache: int = WorkerThreadPool.add_task(_preparer_partie, true, "Chargement de la partie")
	while not WorkerThreadPool.is_task_completed(tache):
		_ecran_chargement.progression = Chargement.progression
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(tache)
	Chargement.finir()
	_ecran_chargement.progression = 1.0
	_connecter_signaux_sim(0)

	vendetta_hud.process_mode = Node.PROCESS_MODE_INHERIT
	renderer.process_mode = Node.PROCESS_MODE_INHERIT
	_hud_layer.visible = true
	if _erreur_chargement.begins_with("fatale:"):
		_erreur_fatale(_erreur_chargement.trim_prefix("fatale:"))
	else:
		_lier_partie()
		GameConfig.heros_reseau.clear()   # only for the game the lobby started
		if Reseau.est_hote and sim != null and sim.erreur_commencer == "":
			Reseau.commencer(sim)
		if sim != null:
			# the game's own splash takes over with the same picture and fades out
			vendetta_hud._splash_tex = _ecran_chargement.texture
			vendetta_hud._splash_tip = _ecran_chargement.astuce
			vendetta_hud.splash_timer = minf(vendetta_hud.splash_timer, 0.4)
	_couche_chargement.queue_free()
	_ecran_chargement = null
	charge = true
	chargement_termine.emit()


## A friend's game: the host's world, mirrored. The host simulates; each of its
## ticks arrives as a delta, applied between the renderer's two positions
func _rejoindre_partie_reseau() -> void:
	var ancien: GameSimulation = sim
	sim = Reseau.client.sim
	VB.sim = sim   # the empty simulation made in _ready had taken VB.sim
	for nom_signal in ["sfx_requested", "world_sfx_requested", "music_mood_changed", "game_ended", "log_message", "evenement_annonce"]:
		for co in ancien.get_signal_connection_list(nom_signal):
			sim.connect(nom_signal, co["callable"])
	Reseau.avant_delta.connect(renderer.avant_tick)
	Reseau.apres_delta.connect(func() -> void:
		sim.step_visuel()
		_tick_accum = 0.0
		if Reseau.client.monde_modifie:
			Reseau.client.monde_modifie = false
			renderer.bind_simulation(sim))
	Reseau.termine.connect(func(raison: String) -> void:
		vendetta_hud.messages.add_message(raison)
		_return_to_menu())
	renderer.bind_simulation(sim)
	vendetta_hud.bind_world(sim, renderer)
	sim.interface_joueur(0).son_effet_demande.connect(func(e: int) -> void:
		VendettaAudio.play_effect_sfx(e))


## On the loading thread: no node of the scene tree is touched here
func _preparer_partie() -> void:
	_erreur_chargement = _preparer_simulation()
	if _erreur_chargement == "" and sim.erreur_commencer == "":
		var peuples: Array = []   # whose castles will see the snow
		if Saisons.actives(sim):
			for f in sim.fiefs:
				if f != null and f.people_idx >= 0 and not peuples.has(f.people_idx):
					peuples.append(f.people_idx)
		renderer.preparer_couches_terrain(sim.world, peuples)


## The simulation for GameConfig: "" or "fatale:<message>"
func _preparer_simulation() -> String:
	match GameConfig.mode:
		GameConfig.LaunchMode.CUSTOM_WORLD:
			sim.setup_custom_world(GameConfig)
		GameConfig.LaunchMode.BATTLEFIELD:
			sim.setup_battlefield(GameConfig)
		GameConfig.LaunchMode.SCENARIO:
			# Charger_Scenario has no error handler: a run-time error ends the program
			if not sim.setup_scenario(GameConfig.scenario_name, GameConfig):
				return "fatale:" + "Erreur d'exécution : le scénario %s est introuvable ou invalide." % GameConfig.scenario_name
		GameConfig.LaunchMode.CAMPAIGN:
			if not sim.setup_campaign(GameConfig.campaign_name, GameConfig.campaign_mission, GameConfig):
				return "fatale:" + "Erreur d'exécution : le scénario %s est introuvable ou invalide." % GameConfig.campaign_mission
		GameConfig.LaunchMode.LOAD_SAVE:
			# Charger_Sauvegarde_Monde: MsgBox ... vbCritical, then End
			var sdata: Dictionary = SaveManager.load_world(GameConfig.save_name)
			if sdata.is_empty() or not sim.from_save_dict(sdata):
				return "fatale:" + "Le fichier de monde " + GameConfig.save_name + " est invalide"
			nom_sauvegarde = "" if est_sauvegarde_automatique(GameConfig.save_name) else GameConfig.save_name
	return ""


## Main thread, once the simulation is ready
func _lier_partie() -> void:
	if sim.erreur_commencer != "":
		_erreur_commencer(sim.erreur_commencer)
		return
	renderer.bind_simulation(sim)
	vendetta_hud.bind_world(sim, renderer)
	# Afficher_Effets_Visuels: Son.Lire when an interface effect reaches step 1
	sim.interface_joueur(0).son_effet_demande.connect(func(e: int) -> void:
		if not sim.paused:
			VendettaAudio.play_effect_sfx(e))


func _process(delta: float) -> void:
	if sim == null or not charge:
		return
	var step_dt: float = 1.0 / maxf(1.0, float(sim.speed_hz) * _speed_mult)
	if sim.mode_reseau == GameSimulation.RESEAU_CLIENT:
		# the host's ticks come as deltas (apres_delta resets the accumulator)
		_tick_accum += minf(delta, 0.25)
		renderer.interp_alpha = clampf(_tick_accum / step_dt, 0.0, 1.0)
		return
	if not sim.paused:
		_tick_accum += minf(delta, 0.25)
		var steps: int = 0
		while _tick_accum >= step_dt and steps < 6:
			_tick_accum -= step_dt
			renderer.avant_tick()
			sim.step_tick()
			Reseau.diffuser_tick()
			steps += 1
		# How far into the next tick this frame is drawn (smooth motion)
		renderer.interp_alpha = clampf(_tick_accum / step_dt, 0.0, 1.0)
	else:
		if _tick_accum > 0.0 or renderer.interp_alpha < 1.0:
			renderer.figer()
		_tick_accum = 0.0


## Escape: the game pauses under the menu, and comes back as it was
## (still paused if the pause button was down)
func ouvrir_menu_pause() -> void:
	if sim == null or not charge or menu_pause.visible:
		return
	_pause_avant_menu = sim.paused
	if not Reseau.actif:   # solo only: a network game goes on for the others
		sim.paused = true
	vendetta_hud.radial_open = false
	vendetta_hud.entree_bloquee = true
	menu_pause.ouvrir(sim.campagne)


func _fermer_menu_pause() -> void:
	vendetta_hud.entree_bloquee = false
	if sim != null and not Reseau.actif:
		sim.paused = _pause_avant_menu


## Options changed in a game: what is read at the start (keys, Jeu.ini,
## Combat.ini, Interface1024.ini...) is read again; display and sound are
## already applied by SaveManager
func _options_fermees(langue_changee: bool) -> void:
	InterfaceJoueur._charger_touches()
	GameSimulation._charger_config()
	if vendetta_hud.ij != null:
		vendetta_hud.ij.recharger_options()
	if langue_changee:
		# the menu's captions come from the new language
		menu_pause.queue_free()
		_creer_menu_pause()
		menu_pause.ouvrir(sim.campagne if sim != null else false)


func _creer_menu_pause() -> void:
	menu_pause = MenuPause.new()
	menu_pause.reprise.connect(_fermer_menu_pause)
	menu_pause.sauvegarde_demandee.connect(func() -> void: _sans_menu_a_l_ecran(_quick_save))
	menu_pause.quitter_confirme.connect(func() -> void:
		menu_pause.hide()
		_sans_menu_a_l_ecran(_return_to_menu))
	menu_pause.options_fermees.connect(_options_fermees)
	_couche_menu.add_child(menu_pause)


## The save image (SavImageEnQuittant) is the last frame: wait for one
## drawn without the menu
func _sans_menu_a_l_ecran(action: Callable) -> void:
	if GameSimulation.cfg_sav_image_en_quittant and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	action.call()


func _on_world_sfx_requested(effect_idx: int, wx: float, wy: float, half_ext: float) -> void:
	if sim == null or sim.paused or renderer == null:
		return
	var vr: Rect2 = renderer.get_view_world_rect()
	if wx + half_ext >= vr.position.x and wx - half_ext <= vr.end.x \
		and wy + half_ext >= vr.position.y and wy - half_ext <= vr.end.y:
		VendettaAudio.play_effect_sfx(effect_idx)


## Right release on the terrain that opens the radial buttons (MoteurJeu)
func _on_right_clicked_world(screen_pos: Vector2, bouton_radial: int) -> void:
	vendetta_hud.open_radial_at(screen_pos, bouton_radial, true)


func _on_sim_log(msg: String) -> void:
	vendetta_hud.messages.add_message(msg)


func _on_game_ended(_is_victory: bool) -> void:
	vendetta_hud.show_end_banner()


static func est_sauvegarde_automatique(nom: String) -> bool:
	var clean: String = nom.strip_edges().to_lower()
	if clean.is_empty():
		return false
	if clean == GameSimulation.cfg_sav_monde_nom.strip_edges().to_lower():
		return true
	return clean == "sauvegarde automatique" or clean == "automatic save"


func _quick_save() -> void:
	if sim == null or sim.campagne:
		return
	# Enregistrer_Sauvegarde_Monde without a name: Format(Date, "dd_mm_yyyy") & "__" & Format(Time, "hh_mm"),
	# only the first time (or after loading an automatic save): then the same manual save is written again
	var sname: String = nom_sauvegarde
	if sname == "" or est_sauvegarde_automatique(sname):
		var d: Dictionary = Time.get_datetime_dict_from_system()
		var base: String = "%02d_%02d_%04d__%02d_%02d" % [d.day, d.month, d.year, d.hour, d.minute]
		sname = base
		var suffix: int = 2
		while SaveManager.world_exists(sname):
			sname = "%s_%d" % [base, suffix]
			suffix += 1
	if sim.enregistrer_sauvegarde_monde(sname, _capture_ecran()):
		nom_sauvegarde = sname
		vendetta_hud.messages.ajouter_message_sauvegarde_monde()


## MsgBox vbCritical (title App.Title) then End: the program closes
func _erreur_fatale(message: String) -> void:
	sim = null
	var d := AcceptDialog.new()
	d.title = "Imperator"
	d.dialog_text = message
	d.confirmed.connect(func() -> void: get_tree().quit())
	d.canceled.connect(func() -> void: get_tree().quit())
	add_child(d)
	d.popup_centered()


## Commencer: MsgBox vbCritical "Erreur", then MoteurJeu ends at once
func _erreur_commencer(message: String) -> void:
	var d := AcceptDialog.new()
	d.title = "Erreur"
	d.dialog_text = message
	d.confirmed.connect(_retour_menu_sans_partie)
	d.canceled.connect(_retour_menu_sans_partie)
	add_child(d)
	d.popup_centered()
	sim = null


func _retour_menu_sans_partie() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## Capture_Ecran (GrabScreen) when SavImageEnQuittant
func _capture_ecran() -> Image:
	if not GameSimulation.cfg_sav_image_en_quittant or DisplayServer.get_name() == "headless":
		return null
	return get_viewport().get_texture().get_image()


func _return_to_menu() -> void:
	if sim != null and sim.mode_reseau != GameSimulation.RESEAU_CLIENT:
		sim.fin_partie(GameSimulation.cfg_sav_monde_en_quittant, _capture_ecran())
	Reseau.fermer()
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## Keyboard: ClsIntTouches.Presser_Touche with the DirectInput codes of
## Touches.ini (confirmation and dialogue keys first, as in VB)
func _unhandled_input(event: InputEvent) -> void:
	if sim == null or not charge or not (event is InputEventKey) or not event.pressed:
		return
	var kev: InputEventKey = event
	var ij: InterfaceJoueur = vendetta_hud.ij
	if ij == null:
		return
	var key: int = InterfaceJoueur.scan_code(kev)
	var ctrl: bool = kev.ctrl_pressed
	var shift: bool = kev.shift_pressed
	var alt: bool = kev.alt_pressed
	get_viewport().set_input_as_handled()
	if key == 62 and alt:  # Alt+F4
		_return_to_menu()
		return
	if key == 15 and alt:  # Alt+Tab
		return

	# Pause menu: only Escape (ToucheQuitter) goes past its buttons
	if menu_pause.visible:
		if not kev.echo and (key == int(InterfaceJoueur.touches.get("ToucheQuitter", 1)) or kev.keycode == KEY_ESCAPE):
			menu_pause.retour()
		return

	if vendetta_hud.windows.confirm_visible:
		if kev.echo:
			return
		var td: Dictionary = InterfaceJoueur.touches_dialogue
		if key == td["Valider1"] or key == td["Valider2"]:
			if vendetta_hud.windows.validate_confirmation() == "quit":
				_return_to_menu()
		elif key == td["Annuler1"] or key == td["Annuler2"]:
			vendetta_hud.windows.cancel_confirmation()
		return

	# Constructions search field: while it has the keyboard, keys type text
	# (with repeats) instead of acting as shortcuts
	if vendetta_hud.windows.saisie_recherche_active():
		vendetta_hud.windows.touche_recherche(kev)
		return

	if ij.afficher_dialogue:
		var lettre: String = char(kev.unicode) if kev.unicode >= 32 and kev.unicode != 127 else ""
		ij.touche_dialogue(key, ctrl, lettre)
		return

	if kev.echo:
		return
	# Keys used by the interface first (Interieur_Boutons): hotkey of the object
	# under the mouse, Ctrl + object key on the equipped objects
	ij.actualiser_decalage_raccourcis(shift, alt)
	var slot: int = vendetta_hud.windows.slot_inventaire_survole(vendetta_hud._mouse_pos)
	if slot >= 0:
		key = ij.touche_sur_objet(slot, key)
	elif ctrl:
		ij.ctrl_touche_objet(key)
	if key <= 0:
		return
	var vue: Rect2 = renderer.get_view_world_rect()
	var action: String = ij.presser_touche(key, ctrl, shift, alt, slot >= 0, vue)
	match action:
		"menu_pause":
			ouvrir_menu_pause()
		"zoom":
			renderer.definir_zoom_utilisateur(ij.zoom, true, true)
		"conseil":
			vendetta_hud.messages.show_tip()
		"plein_ecran":
			pass  # Affichage_PleinEcran already toggled by Presser_Touche
		"musique":
			SaveManager.settings["music_enabled"] = not bool(SaveManager.settings.get("music_enabled", true))
			SaveManager.save_settings()
			if bool(SaveManager.settings["music_enabled"]):
				VendettaAudio.play_music_mood("Debut", false, true)
		"changer_perso":
			renderer.center_on_player()
			vendetta_hud.messages.reset_tracking(sim)
		"fermer_tout":
			vendetta_hud.windows.dragging_win_idx = -1
			vendetta_hud.messages.clear()  # Message.Effacer


## Direction keys of Touches.ini (-1 = disabled by default)
func _physics_process(_delta: float) -> void:
	var ij: InterfaceJoueur = vendetta_hud.ij if vendetta_hud != null else null
	if ij == null or sim == null or ij.afficher_dialogue or menu_pause.visible:
		return
	var t: Dictionary = InterfaceJoueur.touches
	ij.touches_direction(InterfaceJoueur.touche_enfoncee(int(t.get("ToucheDirectionHaut", -1))),
		InterfaceJoueur.touche_enfoncee(int(t.get("ToucheDirectionBas", -1))),
		InterfaceJoueur.touche_enfoncee(int(t.get("ToucheDirectionGauche", -1))),
		InterfaceJoueur.touche_enfoncee(int(t.get("ToucheDirectionDroite", -1))))
