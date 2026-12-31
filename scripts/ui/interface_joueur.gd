class_name InterfaceJoueur
extends RefCounted
## What the player's mouse and keyboard do in a game, ported from Vendetta III:
##  - ClsInterface.Interieur_Boutons (every interface button -> ModCommandes)
##  - ClsInterface.Bouton_ChangerAttitude / FileFabricationObjets_Changer /
##    Raccourcis_Objets_Equiper / Trouver_Maison / Actionner_Boutons_Infos
##  - FrmMoteur2D.MoteurJeu: army selection (Selectionner_Soldats), terrain
##    clicks with or without an army, building placement
##  - ClsIntTouches.Presser_Touche (keys from Touches.ini, DirectInput codes)
## The Godot HUD and windows only draw and hit-test; they call these methods
## with the VB button index, so the game state changes only through commands.

signal confirmation_demandee(type_confirmation: int)  # 0 quit, 1 attack allies
signal sauvegarde_monde_demandee()
signal capture_demandee()
signal son_effet_demande(indice_effet: int)  # Son.Lire when an interface effect reaches step 1

const NB_FENETRES: int = 9
const BOUTON_INFO_PAUSE: int = 7
const BOUTON_INFO_OBJECTIFS: int = 8
const BOUTON_INFO_CONSTRUCTIONS: int = 9

var sim: GameSimulation
var no_joueur: int = 0

# FrmMoteur2D per-player state
var armee_selectionnee: bool = false
var soldats_selectionnes: Array[int] = []
var no_batiment: int = -1            # NoBatiment - 1 (building being placed)
var zoom: float = 1.0
var scrolling_auto: bool = true

# ClsInterface state
var fenetres_visibles: Array[bool] = []
var boutons_infos: Array[bool] = []  # BoutonsInfos(i).Enabled
var bascule: int = 0                 # Fenetres(4).Bascule (1 = house inventory)
var decalage_raccourcis: int = 0     # BoutonRaccourciObjetDecalageY
var competences_tri: int = 1
var competences_toutes: bool = false
var nouveaux_objectifs: bool = false
var afficher_objectifs: bool = false   # AfficherObjectifs (info button 8 shown)

# Interface display flags (Interface1024.ini, frmOptions). Affichage_PleinEcran
# hides them; turning it off restores the option values (Temp*).
const ELEMENTS_AFFICHAGE: Array[String] = ["Cadre", "Epoques", "Action", "BarresStatut",
	"BoutonsConstruire", "BoutonsInfos", "BoutonsDeplacement", "Stastistiques",
	"RaccourciObjets", "EffetsTemporaires"]
var afficher: Dictionary = {}          # "BoutonsInfos" -> AfficherBoutonsInfos
var _afficher_temp: Dictionary = {}    # TempAfficher*
var _affichage_plein_ecran: bool = false
var forcer_curseur_sur_bouton_construire: bool = false  # set by campaign scripts

# Interface visual effects (screen coordinates): campaign pointers and the
# new-objective flash
var effets_visuels: Array[VisualEffect] = []
var compteur: float = 0.0              # Compteur (Single): ActualiserLent once per game second
var dialogue_curseur_visible: bool = false
## Object giving the screen position of interface elements (the HUD):
## position_element(nom: String, a: int, b: int) -> Vector2i
## element_visible(nom: String, a: int) -> bool
## defilement_objets() -> int
var disposition: Object = null

# Dialogue bar (AfficherDialogue, DialogueTexte1 | cursor | DialogueTexte2)
var afficher_dialogue: bool = false
var dialogue_texte1: String = ""
var dialogue_texte2: String = ""
var _messages_precedents: Array[String] = []
var _messages_precedents_position: int = 1  # 1-based, as the VB Collection
var _messages_precedents_affiche: bool = false

# Touches.ini
static var touches: Dictionary = {}
static var nombre_touches_objets: int = 9
static var touches_dialogue: Dictionary = {}
# Interface1024.ini
static var afficher_info_bulle_terrain: bool = true
static var afficher_info_bulle: bool = true          # Boutons.ini AfficherInfoBulle
static var afficher_fps: bool = true                 # AfficherFPS
static var fps_position: Vector2 = Vector2(940, 0)
static var fps_couleur: Color = Color.WHITE
static var afficher_message_mode_auto: bool = false  # AfficherMessageModeAuto
static var mode_auto_position: Vector2 = Vector2(28, 192)
static var mode_auto_couleur: Color = Color.BLACK
static var masquer_auto_boutons_construire: bool = true
static var masquer_auto_boutons_deplacement: bool = true
static var options_affichage: Dictionary = {}   # "Cadre" -> bool, from the ini


## Afficher_Dialogue history: [line offset (- above, + below), text]
func lignes_historique_dialogue() -> Array:
	var out: Array = []
	if _messages_precedents_affiche and _messages_precedents.size() > 1:
		for i in range(_messages_precedents_position - 1, 0, -1):
			out.append([i - _messages_precedents_position, _messages_precedents[i - 1]])
		for i in range(_messages_precedents_position + 1, _messages_precedents.size() + 1):
			out.append([i - _messages_precedents_position, _messages_precedents[i - 1]])
	return out


## ActualiserLent's counter: true once every Vitesse game ticks (Single
## arithmetic, so e.g. 12 ticks at speed 11). The slow part (messages,
## statistics, skills window) runs when it fires; the dialogue caret blinks.
func actualiser_lent() -> bool:
	compteur = VB.csng(compteur + 1.0 / float(maxi(1, sim.speed_hz)))
	if compteur >= 1.0:
		compteur = 0.0
		dialogue_curseur_visible = not dialogue_curseur_visible
		return true
	return false


func _init(p_sim: GameSimulation = null) -> void:
	sim = p_sim
	fenetres_visibles.resize(NB_FENETRES)
	fenetres_visibles.fill(false)
	boutons_infos.resize(10)
	boutons_infos.fill(false)
	_charger_touches()
	for e in ELEMENTS_AFFICHAGE:
		var v: bool = bool(options_affichage.get(e, true))
		afficher[e] = v
		_afficher_temp[e] = v


static func _charger_touches() -> void:
	if not touches.is_empty():
		return
	var ini := VendettaIni.load_file(GameDB.DONNEES_DIR + "Touches.ini")
	for k in ["ToucheQuitter", "ToucheZoomNormal", "ToucheZoomPlus", "ToucheZoomMoins", "ToucheDialogue",
			"ToucheFenetreBatiment", "ToucheFenetreConstructions", "ToucheFenetrePersonnage", "ToucheFenetreRessources", "ToucheFenetreCompetences",
			"ToucheFenetreInventaire", "ToucheFenetreBestiaire", "ToucheFenetreCarte", "ToucheFenetreObjectifs",
			"ToucheFenetresFermer", "ToucheAction", "ToucheRetourChateau", "ToucheRetourMaison",
			"ToucheTrouverRessource1", "ToucheTrouverRessource2", "ToucheTrouverRessource3", "ToucheTrouverRessource4",
			"ToucheTrouverRessource5", "ToucheTrouverRessource6", "ToucheTrouverRessource7", "ToucheTrouverRessource8", "ToucheTrouverPoisson",
			"ToucheTrouverAttaquerPerso", "ToucheTrouverAttaquerMaison", "ToucheTrouverAttaquerChateau",
			"ToucheTrouverTresor", "ToucheModeAuto", "ToucheAide", "ToucheArret",
			"ToucheDefinirAttitude1", "ToucheDefinirAttitude2", "ToucheDefinirAttitude3", "ToucheDefinirAttitude4",
			"ToucheDefinirAttitude5", "ToucheDefinirFormation", "ToucheArgentDeposer", "ToucheArgentRecuperer",
			"ToucheDemolirMaison", "ToucheAfficherConseil", "ToucheMenu", "ToucheMusique", "ToucheCaptureEcran",
			"ToucheSauvegarderMonde", "ToucheInterfacePleinEcran", "ToucheChangerPersonnage",
			"ToucheDirectionHaut", "ToucheDirectionBas", "ToucheDirectionGauche", "ToucheDirectionDroite",
			"ToucheObjets", "ToucheSoldatsToutes", "ToucheSoldatsMemeType", "ToucheSoldatsEnArme", "ToucheSoldatsEcran",
			"ToucheSoldatsReposes", "ToucheSoldatsEnArret", "ToucheSoldatsRapides", "ToucheSoldatsNonAffectees",
			"ToucheSoldatsTerrestres", "ToucheSoldatsVolants", "ToucheSoldatsDefensifs", "ToucheSoldatsOffensifs",
			"ToucheSoldatsInverser", "ToucheSoldatsSupprimer"]:
		touches[k] = ini.get_int("Touches", k, -1)
	if int(touches.get("ToucheFenetreConstructions", -1)) == -1:
		touches["ToucheFenetreConstructions"] = 46
	nombre_touches_objets = ini.get_int("Touches", "NombreTouchesObjets", 9)
	var tdi := VendettaIni.load_file(GameDB.DONNEES_DIR + "TouchesDialogue.ini")
	for k in ["Valider1", "Valider2", "Annuler1", "Annuler2", "EffacerPrecedent", "EffacerSuivant",
			"MessagePrecedent", "MessageSuivant", "CurseurDebut", "CurseurPrecedent", "CurseurSuivant", "CurseurFin"]:
		touches_dialogue[k] = tdi.get_int("TouchesDialogue", k, -1)
	var iface := VendettaIni.load_file(GameDB.DONNEES_DIR + "Interface1024.ini")
	afficher_info_bulle_terrain = iface.get_int("Interface", "AfficherInfoBulleTerrain", 1) != 0
	afficher_fps = iface.get_bool("Interface", "AfficherFPS", true)
	fps_position = Vector2(iface.get_int("Interface", "FPSPositionX", 940), iface.get_int("Interface", "FPSPositionY", 0))
	fps_couleur = VendettaMessages._couleur_vb(iface.get_str("Interface", "FPSCouleur", "&HFFFFFF"))
	afficher_message_mode_auto = iface.get_bool("Interface", "AfficherMessageModeAuto", false)
	mode_auto_position = Vector2(iface.get_int("Interface", "MessageModeAutoPositionX", 28), iface.get_int("Interface", "MessageModeAutoPositionY", 192))
	mode_auto_couleur = VendettaMessages._couleur_vb(iface.get_str("Interface", "MessageModeAutoCouleur", "&H0&").trim_suffix("&"))
	masquer_auto_boutons_construire = iface.get_bool("Interface", "MasquerAutoBoutonsConstruire", true)
	masquer_auto_boutons_deplacement = iface.get_bool("Interface", "MasquerAutoBoutonsDeplacement", true)
	afficher_info_bulle = VendettaIni.load_file(GameDB.DONNEES_DIR + "Boutons.ini").get_bool("Boutons", "AfficherInfoBulle", true)
	for e in ELEMENTS_AFFICHAGE:
		options_affichage[e] = iface.get_int("Interface", "Afficher" + e, 1) != 0


## After frmOptions in a game: the keys and the Interface1024.ini flags are
## read again (SaveManager.recharger_options cleared them), and the shown
## elements follow the new options unless the interface is hidden
func recharger_options() -> void:
	_charger_touches()
	for e in ELEMENTS_AFFICHAGE:
		_afficher_temp[e] = bool(options_affichage.get(e, true))
		afficher[e] = false if _affichage_plein_ecran else bool(_afficher_temp[e])


# ================================================================ display flags
## Affichage_PleinEcran (Let)
var affichage_plein_ecran: bool:
	get:
		return _affichage_plein_ecran
	set(v):
		_affichage_plein_ecran = v
		for e in ELEMENTS_AFFICHAGE:
			afficher[e] = false if v else bool(_afficher_temp[e])


## Definir_Afficher* (Let) from the options: the value and its Temp copy
func definir_option_affichage(element: String, v: bool) -> void:
	afficher[element] = v
	_afficher_temp[element] = v


func affiche(element: String) -> bool:
	return bool(afficher.get(element, true))


# ================================================================ Activer_Effet_Visuel
## Starts effect type_effet centred on (x, y) unless the same effect already
## runs centred there.
func activer_effet_visuel(type_effet: int, x: int, y: int) -> void:
	if type_effet < 0 or type_effet >= GameDB.effects.size():
		return
	for e in effets_visuels:
		if e.indice == type_effet:
			var ed: Dictionary = GameDB.effects[e.indice]
			if VB.clng(e.x + float(ed.get("width", 0)) / 2.0) == x and VB.clng(e.y + float(ed.get("height", 0)) / 2.0) == y:
				return
	var ve := VisualEffect.new()
	ve.activer_effet(type_effet, x, y, 0, 0)
	effets_visuels.append(ve)


## Activer_EffetVisuel_Clique (EffetClique at the mouse, no duplicate check)
func activer_effet_visuel_clique(x: int, y: int) -> void:
	var e: int = int(GameDB.global_effects.get("click", -1))
	if e > 0 and e < GameDB.effects.size():
		var ve := VisualEffect.new()
		ve.activer_effet(e, x, y, 0, 0)
		effets_visuels.append(ve)


## Actualiser_Effets_Visuels: one step per game frame, removes at most one
## finished effect per call (the following ones wait for the next frame)
func actualiser_effets_visuels() -> void:
	for i in range(effets_visuels.size()):
		var e: VisualEffect = effets_visuels[i]
		var avant: int = e.etape_effet()
		e.etape_suivante()
		if not e.active:
			effets_visuels.remove_at(i)
			return
		if avant != 1 and e.etape_effet() == 1:
			son_effet_demande.emit(e.indice)


# ================================================================ objectives
## Objectifs_Initialiser
func objectifs_initialiser() -> void:
	sim.objectives.clear()
	afficher_objectifs = false


## Objectifs_Ajouter: adds the line once; earlier lines are drawn as done
func objectifs_ajouter(message: String) -> void:
	if message in sim.objectives:
		return
	sim.objectives.append(message)
	sim.objectives_updated.emit(sim.objectives)
	if not fenetres_visibles[6]:
		nouveaux_objectifs = true
	afficher_objectifs = true
	var effet: int = int(GameDB.global_effects.get("new_objective", -1))
	if effet > -1 and disposition != null:
		var c: Vector2i = disposition.position_element("info_centre", BOUTON_INFO_OBJECTIFS, 0)
		activer_effet_visuel(effet, c.x, c.y)


## Screen position of an interface element (Definir_Bouton*Position*)
func position_element(nom: String, a: int, b: int = 0) -> Vector2i:
	if disposition == null:
		return Vector2i.ZERO
	return disposition.position_element(nom, a, b)


func element_visible(nom: String, a: int) -> bool:
	return disposition != null and disposition.element_visible(nom, a)


func defilement_objets() -> int:
	return disposition.defilement_objets() if disposition != null else 0


func _p() -> VendettaCharacter:
	return sim.characters[sim.nopersos[no_joueur]]


func _np() -> int:
	return sim.nopersos[no_joueur]


func _maison(p: VendettaCharacter) -> VendettaBuilding:
	return sim.get_house(p.target_house_id)  # Maisons(Perso.IndiceMaison)


func _sa_maison(p: VendettaCharacter) -> VendettaBuilding:
	return sim.houses[p.id]


func _dans_marche(p: VendettaCharacter) -> bool:
	var m: VendettaBuilding = _maison(p)
	return p.in_own_castle or p.in_other_castle or (p.in_other_house and m != null and m.is_market)


func _info_btn_for_window(i: int) -> int:
	if i == 7:
		return BOUTON_INFO_OBJECTIFS
	if i == 8:
		return BOUTON_INFO_CONSTRUCTIONS
	return i


# ================================================================ Actionner_Boutons_Infos
## 0 building, 1 resources, 2 character, 3 skills, 4 inventory, (5 bestiary removed),
## 6 map, 7 = pause (menu buttons), 8 = objectives (Fenetres(7)), 9 = constructions (Fenetres(8))
func actionner_boutons_infos(index: int) -> void:
	if index == 5 or index < 0 or index >= boutons_infos.size():
		return
	if index <= 6:
		fenetres_visibles[index] = not boutons_infos[index]
		if index == 6 and not fenetres_visibles[6]:
			scrolling_auto = true
	elif index == BOUTON_INFO_PAUSE:
		if sim.mode_reseau != GameSimulation.RESEAU_CLIENT:   # the host's to decide
			sim.paused = not sim.paused
	elif index == BOUTON_INFO_OBJECTIFS:
		fenetres_visibles[7] = not boutons_infos[8]
		nouveaux_objectifs = false
	elif index == BOUTON_INFO_CONSTRUCTIONS:
		fenetres_visibles[8] = not boutons_infos[9]
	boutons_infos[index] = not boutons_infos[index]


## Fermer_Toutes_les_fenetres
func fermer_toutes_les_fenetres() -> void:
	for i in range(NB_FENETRES):
		if fenetres_visibles[i]:
			actionner_boutons_infos(_info_btn_for_window(i))


## Close button of window i
func fermer_fenetre(i: int) -> void:
	actionner_boutons_infos(_info_btn_for_window(i))


# ================================================================ menu buttons
## BoutonsMenu: 0 save the world (not in a campaign), 1 quit (confirmation)
func bouton_menu(i: int) -> void:
	if i == 0 and not sim.campagne:
		sauvegarde_monde_demandee.emit()
	elif i == 1:
		confirmation_demandee.emit(0)


# ================================================================ build buttons
## Actualiser_BoutonsConstruire: 1 enabled, 0 disabled, 2 later age.
## type_batiment = -1 for the demolish button (index 0).
func etat_bouton_construire(type_batiment: int) -> int:
	var p: VendettaCharacter = _p()
	if type_batiment < 0:
		var mh: VendettaBuilding = _maison(p)
		var chef_ok: bool = mh != null and sim.characters[mh.id].master_id == p.id and p.in_other_house
		return 1 if (_sa_maison(p).is_visible() or chef_ok) else 0
	var ep: int = sim.fiefs[p.fief_id].age
	if ep >= int(VB.bat(type_batiment).get("age", 1)) - 1:
		return 1 if (p.alive and p.peut_construire_maison(type_batiment)) else 0
	return 2


## Left / right click on a build button. Returns true when the placement
## cursor starts (no_batiment set).
func bouton_construire(type_batiment: int, clic_gauche: bool, clic_droit: bool, ctrl: bool, radial: bool = false) -> bool:
	var actif: bool = etat_bouton_construire(type_batiment) == 1
	if clic_gauche and actif:
		if type_batiment < 0:
			sim.cmd_perso_detruire_maison(_np())
			return false
		no_batiment = type_batiment
		return true
	if clic_droit and not radial:
		trouver_maison(type_batiment, ctrl)
	return false


## Trouver_Maison: next visible house of this type in the team, after one's own
func trouver_maison(type_batiment: int, reparer: bool) -> void:
	var p: VendettaCharacter = _p()
	var n: int = sim.houses.size()
	var j: int = p.target_house_id + 1
	for _i in range(n):
		if j > n - 1:
			j = 0
		if p.team_id == sim.characters[j].team_id and sim.houses[j].building_type == type_batiment and sim.houses[j].is_visible():
			sim.cmd_perso_aller_maison(p.id, j, reparer)
			return
		j += 1


## Top-left corner of the building under the mouse: MoteurJeu uses
## Souris - Largeur / 2 + AffSouris.Largeur / 2 (the cursor sprite is 24 px)
func position_batiment(souris: Vector2, demi_curseur: float) -> Vector2i:
	var bd: Dictionary = VB.bat(no_batiment)
	return Vector2i(VB.clng(souris.x - float(bd.get("width", 0)) / 2.0 + demi_curseur),
		VB.clng(souris.y - float(bd.get("height", 0)) / 2.0 + demi_curseur))


## TypeCurseur 2 (valid) or 3 (invalid) of MoteurJeu. The right and bottom
## bounds are tested as in VB: Souris + Largeur - AffSouris.Largeur.
func emplacement_valide(souris: Vector2, demi_curseur: float) -> bool:
	if no_batiment < 0:
		return false
	var bd: Dictionary = VB.bat(no_batiment)
	var bw: int = int(bd.get("width", 0))
	var bh: int = int(bd.get("height", 0))
	var pos: Vector2i = position_batiment(souris, demi_curseur)
	var b: Brouillard = Brouillard.du_joueur(sim)
	if b != null and not b.connait_zone(Rect2(pos, Vector2(bw, bh))):
		return false   # nobody has seen this ground
	return not (not sim.ai.batissable(_np(), no_batiment, pos.x, pos.y) or pos.x < 0 or pos.y < 0 \
		or souris.x + bw - demi_curseur * 2.0 > sim.world.width * sim.world.tile_w \
		or souris.y + bh - demi_curseur * 2.0 > sim.world.height * sim.world.tile_h)


## Left release on the terrain while placing (TypeCurseur 2): Cmd_Perso_Creer_Maison.
## Ctrl or Shift keeps the placement cursor. Returns true if a house was ordered.
func placer_batiment(souris: Vector2, demi_curseur: float, ctrl: bool, shift: bool) -> bool:
	if calculer_curseur(souris, demi_curseur, ctrl)[0] != 2:
		return false
	var pos: Vector2i = position_batiment(souris, demi_curseur)
	sim.cmd_perso_creer_maison(_np(), pos.x, pos.y, no_batiment)
	if not (ctrl or shift):
		no_batiment = -1
	return true


## TypeCurseur and IndiceCible of MoteurJeu for the mouse over the terrain
func calculer_curseur(souris: Vector2, demi_curseur: float, ctrl: bool) -> Array:
	var p: VendettaCharacter = _p()
	if no_batiment >= 0:
		if p.alive and p.peut_construire_maison(no_batiment):
			return [2 if emplacement_valide(souris, demi_curseur) else 3, -1]
		no_batiment = -1  # TypeCurseur = 0 ends the placement
	return sim.type_curseur(VB.clng(souris.x), VB.clng(souris.y), ctrl, armee_selectionnee)


## Afficher_Infos_Bulles_Terrain ('#' of VB = new line, '&' = red line)
func info_bulle_terrain(curseur: int, cible: int, sur_interface: bool = false) -> String:
	var p: VendettaCharacter = _p()
	var np: int = p.id
	var nl: String = "\n"
	if curseur == 4 and cible != np:
		curseur = 7
	match curseur:
		0:
			if not sur_interface and p.selected_obj_idx >= 0:
				var m: VendettaBuilding = _maison(p)
				var insep: bool = bool(VB.of(p.selected_obj_idx, "inseparable", false))
				if p.in_own_castle or p.in_other_castle or (p.in_other_house and m != null and m.is_market):
					if insep:
						return GameDB.tr_ui("EtiquetteObjetVenteImpossible", "&Ne peut être vendu")
					elif p.alive:
						return GameDB.tr_ui("EtiquetteObjetVente", "Vendre ")
				else:
					if insep:
						return GameDB.tr_ui("EtiquetteObjetDepotImpossible", "&Ne peut être déposé")
					elif p.alive:
						return GameDB.tr_ui("EtiquetteObjetDepot", "Déposer ")
		1:
			var tr: int = sim.resources[cible].resource_type
			return "%s : %d / %d" % [str(VB.res(tr).get("name", "")), VB.vint(p.get_ressource(tr)), int(p.get_max_ressources(tr))]
		4, 5:
			var h: VendettaBuilding = sim.houses[np]
			if h.is_visible():
				var bd: Dictionary = VB.bat(h.building_type)
				var rf: int = int(bd.get("crafted_resource", -1))
				if rf > 0:
					return "%s%s%s : %d / %d " % [str(bd.get("name", "")), nl, str(VB.res(rf).get("name", "")),
						VB.vint(p.get_ressource(rf)), int(p.get_max_ressources(rf))]
				elif bool(bd.get("is_factory", false)):
					if p.craft_progress > 0.0:
						var co: Array = bd.get("crafted_objects", [])
						var oi: int = int(co[p.craft_idx]) if p.craft_idx < co.size() else -1
						var duree: float = maxf(1.0, float(VB.of(oi, "craft_duration", 1)))
						return "%s%s%s : %d%%" % [str(bd.get("name", "")), nl, str(VB.of(oi, "name", "")), VB.vint(p.craft_progress / duree * 100.0)]
					return str(bd.get("name", "")) + " "
				return str(bd.get("name", "")) + "  "
		7:
			var h7: VendettaBuilding = sim.houses[cible]
			var bd7: Dictionary = VB.bat(h7.building_type)
			var proprio: VendettaCharacter = sim.characters[h7.id]
			var t: String = str(bd7.get("name", ""))
			t += (" (" + sim.characters[proprio.master_id].name + ")") if proprio.is_summon else " "
			var fem: bool = bool(bd7.get("female", false))
			if not h7.built or (h7.get_stock() < 1.0 and not (bool(bd7.get("can_shoot", false)) or bool(bd7.get("is_market", false)))):
				t += nl + "&" + GameDB.tr_ui("EtiquetteFermeF" if fem else "EtiquetteFermeM", "Fermé")
			if not proprio.alive:
				t += nl + "&" + GameDB.tr_ui("EtiquetteAbandonneF" if fem else "EtiquetteAbandonneM", "Abandonné") + " "
			return t
		6:
			var f: Fief = sim.fiefs[p.fief_id]
			var t6: String = ""
			if f.changing_age and f.age + 1 < GameDB.fief_ages.size():
				var d: float = float(GameDB.fief_ages[f.age + 1].get("duration", 0)) * sim.age_speed_coef
				t6 = nl + str(GameDB.fief_ages[f.age + 1].get("name", "")) + " : "
				t6 += "%.2f %s" % [(d - f.age_timer) / maxf(d, 1.0) * 100.0, GameDB.tr_ui("EtiquettePourcent", "%")]
			if p.action == 400:
				# (17, "Destroy castle", in VB: its list starts at 1)
				t6 += nl + (GameDB.action_messages[18] if GameDB.action_messages.size() > 18 else "") \
					+ " : %d %s" % [VB.vint(100.0 - p.resurrection_timer), GameDB.tr_ui("EtiquettePourcent", "%")]
			var nom_chateau: String = str(GameDB.peoples[f.people_idx].get("castle_name", f.name))
			if p.resurrection_lives > -1 and not p.alive:
				if p.resurrection_lives == 0:
					return "%s  %s%s&%s : %d" % [nom_chateau, t6, nl, GameDB.tr_ui("EtiquetteVieRestante", "Vie restante"), p.resurrection_lives]
				elif p.resurrection_lives == 1:
					return "%s  %s%s%s : %d" % [nom_chateau, t6, nl, GameDB.tr_ui("EtiquetteVieRestante", "Vie restante"), p.resurrection_lives]
				return "%s  %s%s%s : %d" % [nom_chateau, t6, nl, GameDB.tr_ui("EtiquetteViesRestantes", "Vies restantes"), p.resurrection_lives]
			if p.has_selection():
				return GameDB.tr_ui("EtiquetteObjetVente", "Vendre ")
			return nom_chateau + "  " + t6
		8:
			var f8: Fief = sim.fiefs[cible]
			return str(GameDB.peoples[f8.people_idx].get("castle_name", f8.name)) + "  "
		9:
			var c: VendettaCharacter = sim.characters[cible]
			var t9: String = "&" + c.name + "  "
			for te in c.temp_effects:
				var oi9: int = int(te["obj_idx"])
				t9 += nl + "&(" + str(VB.of(oi9, "effect_name_f" if c.female else "effect_name_m", "")) + ")"
			if Caravanes.est(sim, c):
				t9 += nl + "&" + Caravanes.description(sim, c).replace("\n", nl + "&")
			if Faune.est_loup(sim, c) and p.alive:
				var non: String = Faune.refus(sim, p, c)
				t9 += nl + ("Ctrl+click: tame it (%d meat)" if GameDB.lang_idx == 1 else "Ctrl+clic : l'apprivoiser (%d viandes)") % Faune.VIANDES_LOUP
				t9 += nl + "&" + non if non != "" else ""
			return t9
		10:
			var h10: VendettaBuilding = sim.houses[cible]
			var bd10: Dictionary = VB.bat(h10.building_type)
			var t10: String = "&" + str(bd10.get("name", "")) + "  "
			if not sim.characters[cible].alive:
				t10 += nl + "&" + GameDB.tr_ui("EtiquetteAbandonneF" if bool(bd10.get("female", false)) else "EtiquetteAbandonneM", "Abandonné") + " "
			return t10
		11:
			var f11: Fief = sim.fiefs[cible]
			if f11.repaire:
				return "&" + f11.name + "  "
			return "&" + str(GameDB.peoples[f11.people_idx].get("castle_name", f11.name)) + "  "
		12:
			return str(VB.bat(sim.houses[cible].building_type).get("name", "")) + " "
		13:
			return sim.treasures[cible].nom() + "  "
		14, 17:
			var c14: VendettaCharacter = sim.characters[cible]
			if c14.name == "":
				return GameDB.get_race_name(c14.race_idx, c14.female) + "  "
			return c14.name + "  "
		16:
			if sim.decors[cible].name != "":
				return sim.decors[cible].name + "  "
	return ""


# ================================================================ map window (6)
func clic_carte(wx: float, wy: float, clic_gauche: bool, droit_enfonce: bool) -> Dictionary:
	var p: VendettaCharacter = _p()
	if droit_enfonce:
		scrolling_auto = false
		return {"centrer": Vector2(wx, wy)}
	var b: Brouillard = Brouillard.du_joueur(sim)
	if sim.ai.obstacle_ennemi(p, VB.clng(wx), VB.clng(wy), p.width, p.height) \
			and (b == null or b.voit_perso(sim, sim.characters[sim.ai.indice_obstacle])):
		if clic_gauche:
			if p.alive:
				if armee_selectionnee:
					sim.dialogue.ordonner_attaquer_perso(p, soldats_selectionnes, sim.ai.indice_obstacle)
				else:
					sim.cmd_perso_attaquer_perso(p.id, sim.ai.indice_obstacle)
			else:
				sim.cmd_perso_deplacer(p.id, VB.clng(wx), VB.clng(wy))
		else:
			return {"info_bulle": "&" + sim.characters[sim.ai.indice_obstacle].name + " "}
	elif clic_gauche:
		if armee_selectionnee:
			sim.dialogue.ordonner_deplacement(p, soldats_selectionnes, VB.clng(wx), VB.clng(wy))
		else:
			sim.cmd_perso_deplacer(p.id, VB.clng(wx), VB.clng(wy))
	return {}


# ================================================================ resources window (1)
func bouton_manger(ressource: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive:
		sim.cmd_perso_ressource_manger(p.id, ressource)


## Shop stock deposit (own shop): 1, 5, all
func bouton_transfert_stock_perso(i: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive and p.in_own_house and _sa_maison(p).is_shop:
		match i:
			0: sim.cmd_perso_ressources_deposer_maison(p.id, 1.0)
			1: sim.cmd_perso_ressources_deposer_maison(p.id, 5.0)
			2: sim.cmd_perso_ressources_deposer_maison(p.id, 0.0, true)


## Resource row buttons: sell in a castle / market, else select or put back
func bouton_commerce_perso(ressource: int, j: int, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	if not p.alive:
		return
	var q: float = 1.0 if j == 0 else (5.0 if j == 1 else p.get_ressource(ressource))
	if _dans_marche(p):
		sim.cmd_perso_ressources_vendre_chateau(p.id, ressource, q)
	elif clic_droit:
		sim.cmd_perso_ressource_laisser(p.id, ressource, q)
	else:
		sim.cmd_perso_ressource_prendre(p.id, ressource, q)


## Own house money deposit: 1, 5, all
func bouton_transfert_argent_perso(i: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive and p.in_own_house:
		match i:
			0: sim.cmd_perso_argent_maison_laisser(p.id, 1.0)
			1: sim.cmd_perso_argent_maison_laisser(p.id, 5.0)
			2: sim.cmd_perso_argent_maison_laisser(p.id, p.get_argent())


## The three "all resources" buttons: 0 keep 20, 1 non essential, 2 all
func bouton_commerce_global(k: int, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	if not p.alive:
		return
	var marche: bool = _dans_marche(p)
	for j in range(GameDB.resources.size()):
		var rj: Dictionary = VB.res(j)
		match k:
			2:
				if marche:
					sim.cmd_perso_ressources_vendre_chateau(p.id, j, p.get_ressource(j))
				else:
					sim.cmd_perso_prendre_ressource(p.id, j, p.get_ressource(j), clic_droit)
			1:
				if not bool(rj.get("edible", false)) and not bool(rj.get("needed_build", false)) \
						and not bool(rj.get("needed_attack", false)):
					if marche:
						sim.cmd_perso_ressources_vendre_chateau(p.id, j, p.get_ressource(j))
					else:
						sim.cmd_perso_prendre_ressource(p.id, j, p.get_ressource(j), clic_droit)
			0:
				if p.get_ressource(j) >= 21.0:
					if marche:
						sim.cmd_perso_ressources_vendre_chateau(p.id, j, float(VB.vint(p.get_ressource(j) - 20.0)))
					else:
						var sel: float = float(p.selected_resources.get(j, 0.0))
						if clic_droit:
							if sel > 20.0:
								sim.cmd_perso_prendre_ressource(p.id, j, sel - 20.0, true)
							elif sel < 20.0:
								sim.cmd_perso_prendre_ressource(p.id, j, 20.0)
						else:
							if sel > p.get_ressource(j) - 20.0:
								p.selected_resources.erase(j)
								_ordre_client(GameSimulation.C_DEPOSER_RESSOURCE, j, p.get_ressource(j) + sel)
								sim.cmd_perso_prendre_ressource(p.id, j, float(VB.vint(p.get_ressource(j) - 20.0)))
							else:
								sim.cmd_perso_prendre_ressource(p.id, j, float(VB.vint(p.get_ressource(j) - 20.0 - sel)))


# ================================================================ building window (0)
func bouton_empereur() -> void:
	var p: VendettaCharacter = _p()
	if (p.in_own_castle or p.in_other_castle) and p.peut_devenir_empereur(sim.fiefs[p.fief_id]):
		sim.cmd_perso_devenir_empereur(p.id)


func bouton_restauration(i: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive and (p.in_own_castle or p.in_other_castle):
		match i:
			0: sim.cmd_perso_restaurer_chateau(p.id, 5.0)
			1: sim.cmd_perso_restaurer_chateau(p.id, 50.0)
			2: sim.cmd_perso_restaurer_chateau(p.id, p.get_argent())


## Castle / market purchase: 1, 5, max carried
func bouton_acheter_chateau(ressource: int, j: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive and _dans_marche(p):
		var q: float = 1.0 if j == 0 else (5.0 if j == 1 else float(p.get_max_ressources(ressource)))
		sim.cmd_perso_ressources_acheter_chateau(p.id, ressource, q)


func bouton_argent_maison_prendre(i: int) -> void:
	var p: VendettaCharacter = _p()
	if p.alive and p.in_own_house:
		var m: VendettaBuilding = _maison(p)
		match i:
			0: sim.cmd_perso_argent_maison_prendre(p.id, 1.0)
			1: sim.cmd_perso_argent_maison_prendre(p.id, 5.0)
			2: sim.cmd_perso_argent_maison_prendre(p.id, m.gold if m != null else 0.0)


func bouton_stock_maison_prendre(i: int) -> void:
	var p: VendettaCharacter = _p()
	var sm: VendettaBuilding = _sa_maison(p)
	if p.alive and p.in_own_house and sm.is_shop and not sm.is_factory:
		match i:
			0: sim.cmd_perso_ressource_maison_prendre(p.id, 1.0)
			1: sim.cmd_perso_ressource_maison_prendre(p.id, 5.0)
			2: sim.cmd_perso_ressource_maison_prendre(p.id, sm.get_stock())


## Buying the product of another player's shop: 1, 5, max carried
func bouton_acheter_maison(i: int) -> void:
	var p: VendettaCharacter = _p()
	var m: VendettaBuilding = _maison(p)
	if p.alive and p.in_other_house and m != null and m.is_shop:
		var res: int = int(VB.bat(m.building_type).get("crafted_resource", -1))
		match i:
			0: sim.cmd_perso_ressources_acheter_maison(p.id, m.id, 1.0)
			1: sim.cmd_perso_ressources_acheter_maison(p.id, m.id, 5.0)
			2: sim.cmd_perso_ressources_acheter_maison(p.id, m.id, float(p.get_max_ressources(res)))


## FileFabricationObjets_Changer (objet = index in the building's product list)
func file_fabrication_changer(objet: int, ajout: bool, ctrl: bool, shift: bool) -> void:
	var p: VendettaCharacter = _p()
	var file: Array[int] = sim.houses[p.id].craft_queue
	var quantite: int = (20 if ctrl else 10) if shift else (5 if ctrl else 1)
	for _i in range(quantite):
		if ajout:
			file.append(objet)
		elif file.size() > 0:
			var k: int = file.find(objet)
			if k >= 0:
				file.remove_at(k)
			elif not file.has(objet):
				sim.cmd_perso_objet_arreter_fabrication(p.id)
		else:
			sim.cmd_perso_objet_arreter_fabrication(p.id)


## Craft buttons of one's own factory
func bouton_fabriquer(i: int, clic_gauche: bool, clic_droit: bool, ctrl: bool, shift: bool, actif: bool) -> void:
	var p: VendettaCharacter = _p()
	if clic_gauche and p.alive:
		if actif:
			file_fabrication_changer(i, true, ctrl, shift)
	elif clic_droit:
		if sim.houses[p.id].craft_queue.size() > 0:
			file_fabrication_changer(i, false, ctrl, shift)
		else:
			sim.cmd_perso_objet_arreter_fabrication(p.id)


## Object rows of a factory (own: take or queue, other: buy)
func bouton_objets_maison(i: int, clic_gauche: bool, clic_droit: bool, ctrl: bool, shift: bool, actif: bool) -> void:
	var p: VendettaCharacter = _p()
	var m: VendettaBuilding = _maison(p)
	if m == null:
		return
	var q: int = (20 if ctrl else 10) if shift else (5 if ctrl else 1)
	if clic_gauche:
		if p.in_own_house:
			if actif and m.get_stock_objets(i) == 0:
				file_fabrication_changer(i, true, ctrl, shift)
			else:
				sim.cmd_perso_objet_maison_prendre(p.id, i, q)
		elif m.get_stock_objets(i) > 0:
			var co: Array = VB.bat(m.building_type).get("crafted_objects", [])
			var oi: int = int(co[i]) if i < co.size() else -1
			if float(VB.of(oi, "sell_price", 0.0)) > 0.0:
				sim.cmd_perso_objet_maison_acheter(p.id, m.id, i, q)
	elif clic_droit and p.in_own_house:
		if sim.houses[p.id].craft_queue.size() > 0:
			file_fabrication_changer(i, false, ctrl, shift)
		else:
			sim.cmd_perso_objet_arreter_fabrication(p.id)


## Service button: left uses it, right toggles the automatic use
func bouton_service(clic_gauche: bool, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	var m: VendettaBuilding = _maison(p)
	if m == null or m.service_type == 0 or not (p.in_other_house or p.in_own_house):
		return
	if clic_gauche and m.service_utilisable(p):
		sim.cmd_perso_utiliser_service(p.id, m.id)
	elif clic_droit:
		if sim.mode_reseau == GameSimulation.RESEAU_CLIENT:
			sim.cmd_perso_service_auto(p.id, not p.auto_service)
		else:
			p.auto_service = not p.auto_service


# ================================================================ skills window (3)
## Returns true when the list changed (the scroll goes back to the top).
## VB rebuilds TabComp there (Actualiser_Competences Perso, SaMaison).
func bouton_competences(i: int) -> bool:
	if i < 3:
		if competences_tri == i:
			return false
		competences_tri = i
	else:
		competences_toutes = not competences_toutes
	if sim != null:
		var p: VendettaCharacter = sim.characters[sim.nopersos[_indice()]]
		actualiser_competences(p, sim.houses[p.id] if p.id < sim.houses.size() else null)
	return true


func _indice() -> int:
	for i in range(sim.nombre_joueurs):
		if sim.interface_joueur(i) == self:
			return i
	return 0


## Actualiser_Competences: TabComp, the list the skills window draws. It is a
## snapshot: rebuilt once per game second while the window shows, and by the
## sort buttons (so a window just opened shows the last list for up to 1 s).
## Rows: nom (with " :"), valeur, active, bonus, niv_plus.
var tab_comp: Array[Dictionary] = []


func actualiser_competences(p: VendettaCharacter, maison: VendettaBuilding) -> void:
	tab_comp.clear()
	var ajouter := func(nom: String, valeur: int, active: bool, bonus: bool, niv_plus: float) -> void:
		tab_comp.append({"nom": nom + " :", "valeur": valeur, "active": active, "bonus": bonus, "niv_plus": niv_plus})
	for i in range(p.special_skills.size()):
		if competences_toutes or p.lvl_special_skills[i] > 0 or p.progression_comp_speciale(i) > 0.0:
			ajouter.call(str(VB.dget(GameDB.special_skills, i, "")), p.get_niveau_comp_speciales(i),
				(p.action == 6 and i == 0) or ((p.action == 301 or p.action == 302) and i == 1),
				p.bonus_competence_speciales(i), p.progression_comp_speciale(i))
	var pmr: int = int(GameDB.persos_cfg.get("max_resources", 20))   # PersosMaxRessources
	for i in range(p.resource_skills.size()):
		if competences_toutes or p.resource_skills[i] > 0 or p.progression_comp_ressource(i) > 0.0:
			ajouter.call(str(VB.res(i).get("skill_name", "")), p.get_niveau_comp_ressources(i) + pmr,
				i == p.current_resource, p.bonus_competence_ressources(i), p.progression_comp_ressource(i))
	for i in range(p.service_skills.size()):
		if competences_toutes or p.lvl_service_skills[i] > 0 or p.progression_comp_service(i) > 0.0:
			ajouter.call(str(VB.srv(i + 1).get("skill_name", "")), p.get_niveau_comp_services(i),
				p.action == 600 and p.current_service == i + 1,
				p.bonus_competence_services(i), p.progression_comp_service(i))
	# Object skills from list position 1: the position-0 skill never shows
	for i in range(1, p.object_skills.size()):
		var j: int = int(VB.dget(GameDB.object_skills, i, {}).get("list_order", i))
		if not (competences_toutes or p.lvl_object_skills[j] > 0 or p.progression_comp_objet(j) > 0.0):
			continue
		var active := false
		if p.action == 500:
			var co: Array = GameDB.buildings[maison.building_type].get("crafted_objects", []) if maison != null else []
			var o: int = int(co[p.craft_idx]) if p.craft_idx >= 0 and p.craft_idx < co.size() else -1
			active = int(VB.of(o, "skill_idx", 0)) == j
		elif p.current_resource >= 0:
			for k in range(p.equipped.size()):
				if p._eq_actif(k) and int(VB.dget(VB.of(p._eq_num(k), "bonus_resource_skills", {}), p.current_resource, 0)) > 0 and p._eq_comp(k) == j:
					active = true
					break
		if not p.is_inactif() and p.alive:
			for k in range(p.equipped.size()):
				if p._eq_actif(k):
					# (BonusEnergie > 0 Or BonusMoral): a bitwise Or, so any non-zero morale bonus
					var o: int = p._eq_num(k)
					if (int(VB.of(o, "bonus_energy", 0)) > 0 or int(VB.of(o, "bonus_morale", 0)) != 0) and p._eq_comp(k) == j:
						active = true
						break
		ajouter.call(str(VB.dget(GameDB.object_skills, j, {}).get("name", "")), p.get_niveau_comp_objets(j),
			active, p.bonus_competence_objets(j), p.progression_comp_objet(j))
	# CompetencesTri 1 (name) and 2 (value + progress): bubble sorts, so stable
	if competences_tri == 1 or competences_tri == 2:
		var trie := false
		while not trie:
			trie = true
			for i in range(1, tab_comp.size()):
				var a: Dictionary = tab_comp[i - 1]
				var b: Dictionary = tab_comp[i]
				var echanger: bool
				if competences_tri == 1:
					echanger = VB.str_gt(str(a["nom"]), str(b["nom"]))
				else:
					echanger = float(a["valeur"]) + float(a["niv_plus"]) < float(b["valeur"]) + float(b["niv_plus"])
				if echanger:
					tab_comp[i - 1] = b
					tab_comp[i] = a
					trie = false


# ================================================================ inventory window (4)
## Slot i: 0..N-1 inventory (or the house inventory with bascule = 1),
## N.. equipment. Ported line by line from Interieur_Boutons.
func bouton_inventaire(i: int, clic_gauche: bool, clic_droit: bool, ctrl: bool) -> void:
	var p: VendettaCharacter = _p()
	var np: int = p.id
	var n_inv: int = p.inventory.size()
	var m: VendettaBuilding = _maison(p)
	var maison_inv: bool = not (bascule == 0 or not p.in_own_house or not p.alive)
	if clic_gauche:
		if p.selected_obj_idx == -1:
			if i < n_inv:
				var t: int = int(p.inventory[i]["obj_idx"])
				if ctrl and t > -1:
					if p.alive and not bool(VB.of(t, "inseparable", false)):
						if p.in_own_house:
							if bascule == 0:
								sim.cmd_perso_objet_maison_deposer(np, i, true)
								sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_DETRUIRE, np, i)
							else:
								sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_AJOUTER, np, m.house_inventory[i])
								sim.ajouter_commande(GameSimulation.C_OBJET_MAISON_DETRUIRE, np, i)
						elif p.in_own_castle or p.in_other_castle or (p.in_other_house and m != null and m.is_market):
							sim.cmd_perso_objet_chateau_vendre(np, i, true)
						else:
							sim.cmd_perso_objet_deposer_sol(np, i, true)
				else:
					if not maison_inv:
						sim.cmd_perso_objet_selectionne(np, t)
						sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_DETRUIRE, np, i)
					else:
						sim.cmd_perso_objet_selectionne(np, m.house_inventory[i])
						sim.ajouter_commande(GameSimulation.C_OBJET_MAISON_DETRUIRE, np, i)
			else:
				var e: int = i - n_inv
				if p.objet_equipes_2_mains() and e == 1:
					e = 0
				sim.cmd_perso_objet_selectionne(np, p.equipped[e])
				sim.ajouter_commande(GameSimulation.C_OBJET_EQUIPES_DETRUIRE, np, e)
		else:
			var sel: int = p.selected_obj_idx
			if i < n_inv:
				if not maison_inv:
					var t: int = int(p.inventory[i]["obj_idx"])
					if t > -1:
						var nb: int = int(p.inventory[i]["count"])
						if t == sel and nb < int(VB.of(t, "stackable", 1)):
							sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_NOMBRE, np, i, nb + 1)
							sim.cmd_perso_objet_selectionne(np, -1)
						elif nb < 2:
							sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_CHARGER, np, i, sel)
							sim.cmd_perso_objet_selectionne(np, t)
					else:
						sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_CHARGER, np, i, sel)
						sim.cmd_perso_objet_selectionne(np, -1)
				elif not bool(VB.of(sel, "inseparable", false)):
					var hm: int = m.house_inventory[i]
					sim.ajouter_commande(GameSimulation.C_OBJET_MAISON_CHARGER, np, i, sel)
					sim.cmd_perso_objet_selectionne(np, hm if hm > -1 else -1)
			else:
				var e2: int = i - n_inv
				if bool(VB.of(sel, "usable", false)):
					sim.cmd_perso_objet_equiper(np, sel, false)
				elif e2 == 1 or e2 == 7:
					sim.cmd_perso_objet_equiper_a_droite(np, sel, false)
				else:
					sim.cmd_perso_objet_equiper(np, sel, false)
	elif clic_droit:
		if i < n_inv:
			if not maison_inv:
				if p._inv_actif(i):
					sim.cmd_perso_objet_equiper(np, i)
			elif m.house_inventory[i] > -1:
				sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_AJOUTER, np, m.house_inventory[i])
				sim.ajouter_commande(GameSimulation.C_OBJET_MAISON_DETRUIRE, np, i)
		elif i - n_inv == 1 and p.objet_equipes_2_mains():
			if p._eq_actif(0):
				sim.ajouter_commande(GameSimulation.C_OBJET_EQUIPES_RANGER, np, 0)
		elif p._eq_actif(i - n_inv):
			sim.ajouter_commande(GameSimulation.C_OBJET_EQUIPES_RANGER, np, i - n_inv)


## Object key (scan code ToucheObjets .. ToucheObjets + NombreTouchesObjets)
## pressed while the mouse is over inventory / equipment slot i: assigns the
## hotkey (the last key clears it). Returns the key left for Presser_Touche
## (0 when used).
func touche_sur_objet(i: int, key: int) -> int:
	var t0: int = int(touches["ToucheObjets"])
	if key < t0 or key > t0 + nombre_touches_objets:
		return key
	var p: VendettaCharacter = _p()
	var n_inv: int = p.inventory.size()
	var oi: int = -1
	if i < n_inv:
		if p._inv_actif(i):
			oi = int(p.inventory[i]["obj_idx"])
	elif p._eq_actif(i - n_inv):
		oi = p.equipped[i - n_inv]
	if oi < 0:
		return key
	if key == t0 + nombre_touches_objets:
		_raccourci(p, oi, -1)
	else:
		_raccourci(p, oi, key - 1 + decalage_raccourcis * nombre_touches_objets)
	return 0


## The house inventory toggle button (own house only)
func bouton_inventaire_maison() -> void:
	var p: VendettaCharacter = _p()
	if not (p.in_own_house and p.alive):
		return
	if p.selected_obj_idx == -1:
		bascule = 1 if bascule == 0 else 0
	elif bascule == 0:
		if not bool(VB.of(p.selected_obj_idx, "inseparable", false)):
			sim.ajouter_commande(GameSimulation.C_OBJET_MAISON_AJOUTER, p.id, p.selected_obj_idx)
			sim.cmd_perso_objet_selectionne(p.id, -1)
	else:
		sim.ajouter_commande(GameSimulation.C_OBJET_INVENTAIRE_AJOUTER, p.id, p.selected_obj_idx)
		sim.cmd_perso_objet_selectionne(p.id, -1)


## Gold buttons of windows 1 and 4: left takes 100, right takes everything
func bouton_argent_prendre(clic_gauche: bool, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	if clic_gauche:
		sim.cmd_perso_argent_prendre(p.id, 100.0)
	elif clic_droit:
		sim.cmd_perso_argent_prendre(p.id, p.get_argent())


# ================================================================ movement buttons
## Returns the NoBouton of VB: 200 (castle) / 101 (house) act on the left
## release, through bouton_deplacement_relache().
const BOUTON_POISSON: int = 23   # not in VB: after its 18 buttons and 5 army orders

func bouton_deplacement(i: int, clic_gauche: bool, clic_droit: bool, ctrl: bool, shift: bool, alt: bool) -> int:
	var p: VendettaCharacter = _p()
	match i:
		0:
			return 200
		1:
			return 101 if (p.alive or _sa_maison(p).service_type == 1) else 999
		2, 3, 4, 5, 6, 7, 8, 9:
			if clic_gauche and p.alive:
				sim.cmd_perso_trouver_ressource(p.id, i - 2)
		BOUTON_POISSON:
			if clic_gauche and p.alive:
				sim.cmd_perso_trouver_ressource(p.id, Peche.BANC)
		10:
			if (clic_gauche or clic_droit) and p.alive:
				if armee_selectionnee:
					sim.dialogue.ordonner_attaquer_perso(p, soldats_selectionnes, sim.ai.trouver_ennemi(p.id))
				else:
					sim.cmd_perso_trouver_perso_ennemi(p.id, clic_droit or ctrl or shift or alt, ctrl, shift, alt)
		11:
			if (clic_gauche or clic_droit) and p.alive:
				if armee_selectionnee:
					sim.dialogue.ordonner_attaquer_maison(p, soldats_selectionnes, sim.ai.trouver_maison_ennemi(p.id))
				else:
					sim.cmd_perso_trouver_maison_ennemi(p.id, clic_droit or ctrl or shift or alt, ctrl, shift, alt)
		12:
			if (clic_gauche or clic_droit) and p.alive:
				if armee_selectionnee:
					sim.dialogue.ordonner_attaquer_chateau(p, soldats_selectionnes, sim.ai.trouver_chateau_ennemi(p.id))
				else:
					sim.cmd_perso_trouver_chateau_ennemi(p.id, clic_droit or ctrl or shift or alt, ctrl, shift, alt)
		13:
			if (clic_gauche or clic_droit) and p.alive:
				sim.cmd_perso_trouver_tresor(p.id)
		14:
			if clic_gauche or clic_droit:
				sim.cmd_perso_definir_ia(p.id, not p.is_ai)
		15:
			if (clic_gauche or clic_droit) and p.alive:
				confirmation_demandee.emit(1)
		16:
			if clic_gauche:
				if armee_selectionnee and p.alive:
					sim.dialogue.ordonner_arret(p.id, armee_selectionnee, soldats_selectionnes)
				else:
					sim.cmd_perso_arreter(p.id)
			elif clic_droit and p.alive:
				sim.dialogue.ordonner_arret(p.id, false, soldats_selectionnes)
		17:
			if clic_gauche:
				sim.cmd_perso_ordonner_formation(p.id, true)
		_:
			if i > 17 and clic_gauche:
				bouton_changer_attitude(i - 18)
	return 999


## MoteurJeu: left release over the castle / house movement buttons
func bouton_deplacement_relache(no_bouton: int, ctrl: bool) -> void:
	var p: VendettaCharacter = _p()
	match no_bouton:
		101: sim.cmd_perso_rentrer_maison(p.id, ctrl and sim.houses[p.id].built)
		200: sim.cmd_perso_rentrer_chateau(p.id)


## Bouton_ChangerAttitude
func bouton_changer_attitude(attitude: int) -> void:
	var p: VendettaCharacter = _p()
	sim.dialogue.ordonner_activer_ia(p.id)
	for s in soldats_selectionnes:
		sim.cmd_perso_definir_ia_attitude(s, attitude)
	armee_selectionnee = false
	soldats_selectionnes.clear()


# ================================================================ hotkeys bar
## A setting of the hero: written at once, and on a friend's computer also
## ordered to the host, whose world would otherwise undo it
func _ordre_client(ordre: int, v1: Variant, v2: Variant) -> void:
	if sim.mode_reseau == GameSimulation.RESEAU_CLIENT:
		sim.ajouter_commande(ordre, _p().id, v1, v2)


func _raccourci(p: VendettaCharacter, objet: int, touche: int) -> void:
	p.obj_hotkeys[objet] = touche
	_ordre_client(GameSimulation.C_RACCOURCI_OBJET, objet, touche)


## BoutonsRaccourciObjets: right clears, left equips or assigns the cursor object
func bouton_raccourci(i: int, clic_gauche: bool, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	var n: int = i + 1 + decalage_raccourcis * nombre_touches_objets
	if clic_droit:
		for k in p.obj_hotkeys.keys():
			if int(p.obj_hotkeys[k]) == n:
				_raccourci(p, k, 0)
	elif clic_gauche:
		if p.selected_obj_idx == -1:
			raccourcis_objets_equiper(n)
		else:
			_raccourci(p, p.selected_obj_idx, n)
			sim.cmd_perso_objet_deselectionne(p.id)


## Alt / Shift choose the hotkey page (BoutonRaccourciObjetDecalageY)
func actualiser_decalage_raccourcis(shift: bool, alt: bool) -> void:
	decalage_raccourcis = 1 if alt else (2 if shift else 0)


## Raccourcis_Objets_Equiper (indice already includes the page)
func raccourcis_objets_equiper(indice: int, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	var p: VendettaCharacter = _p()
	if alt:
		indice += nombre_touches_objets
	elif shift:
		indice += nombre_touches_objets * 2
	var t1: bool = false
	var t2: bool = false
	for i in range(p.inventory.size()):
		if p._inv_actif(i):
			var oi: int = int(p.inventory[i]["obj_idx"])
			if int(p.obj_hotkeys.get(oi, -1)) == indice:
				var cat: int = int(VB.of(oi, "category", 0))
				if cat == 0:
					if t1 and p._eq_actif(1):
						sim.ajouter_commande(GameSimulation.C_OBJET_RANGER, p.id, 1)
					else:
						t1 = true
				if cat == 6:
					if t2 and p._eq_actif(6):
						sim.ajouter_commande(GameSimulation.C_OBJET_RANGER, p.id, 6)
					else:
						t2 = true
				sim.cmd_perso_objet_equiper(p.id, i)


# ================================================================ temporary effects
## i is 0-based here (VB loops 1 To Nombre_EffetsTemp)
func bouton_effet_temporaire(i: int, clic_gauche: bool, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	if i < 0 or i >= p.temp_effects.size():
		return
	var no: int = int(p.temp_effects[i]["obj_idx"])
	if clic_droit:
		if not bool(VB.of(no, "unremovable_effect", false)):
			sim.ajouter_commande(GameSimulation.C_EFFET_TEMP_EFFACER, p.id, i)
	elif clic_gauche:
		for j in range(p.inventory.size()):
			if p._inv_actif(j) and int(p.inventory[j]["obj_idx"]) == no:
				sim.cmd_perso_objet_equiper(p.id, j)


# ================================================================ status bars
func bouton_barre_statut(i: int, clic_gauche: bool, clic_droit: bool) -> void:
	var p: VendettaCharacter = _p()
	if clic_droit:
		p.auto_restore[i] = not p.auto_restore[i]
		_ordre_client(GameSimulation.C_RECUPERATION_AUTO, i, p.auto_restore[i])
	elif clic_gauche and p.alive:
		var actuel: Array[float] = [p.hp, p.energy, p.magic, p.morale]
		var maxi_: Array[float] = [p.get_max_vie(), p.get_max_energie(), p.get_max_magie(), p.get_max_moral()]
		if actuel[i] < maxi_[i]:
			sim.cmd_perso_recuperer_carac(p.id, i)


## Mouse wheel over a status bar: threshold +- 2.5 % per notch
func molette_barre_statut(i: int, crans: int) -> void:
	var p: VendettaCharacter = _p()
	p.auto_restore[i] = true
	var v: float = p.auto_restore_thresholds[i] + crans * 0.025
	v = snappedf(v, 0.01)
	p.auto_restore_thresholds[i] = clampf(v, 0.0, 1.0)
	_ordre_client(GameSimulation.C_RECUPERATION_AUTO, i, p.auto_restore_thresholds[i])


# ================================================================ army (FrmMoteur2D)
## Selectionner_Soldats. rect is in world coordinates. glisser = SelectionArmee
## (a drag); a plain click selects at most one soldier.
func selectionner_soldats(rect: Rect2, ajout: bool, suppression: bool, relache_gauche: bool,
		relache_droit: bool, glisser: bool) -> bool:
	var resultat: bool = false
	if ajout and suppression:
		suppression = false
	if not (ajout or suppression):
		soldats_selectionnes.clear()
	var np: int = _np()
	for c in sim.characters:
		if c.master_id == np and c.alive and not c.incommandable:
			if sim.ai.est_superpose(VB.clng(c.x), VB.clng(c.y), VB.clng(rect.position.x), VB.clng(rect.position.y),
					c.width, c.height, VB.clng(rect.size.x), VB.clng(rect.size.y)):
				resultat = true
				if suppression:
					while soldats_selectionnes.has(c.id):
						soldats_selectionnes.erase(c.id)
						sim.cmd_perso_definir_ia(c.id, true)
				elif not (relache_droit and c.choose_ai):
					soldats_selectionnes.append(c.id)
					sim.cmd_perso_definir_ia(c.id, false)
				if not glisser:
					break
	var p: VendettaCharacter = _p()
	if relache_gauche and sim.ai.est_superpose(VB.clng(p.x), VB.clng(p.y), VB.clng(rect.position.x), VB.clng(rect.position.y),
			p.width, p.height, VB.clng(rect.size.x), VB.clng(rect.size.y)):
		resultat = true
		if suppression:
			soldats_selectionnes.erase(np)
		else:
			soldats_selectionnes.append(np)
	if ajout and soldats_selectionnes.size() > 1:
		var uniques: Array[int] = []
		for s in soldats_selectionnes:
			if not uniques.has(s):
				uniques.append(s)
		soldats_selectionnes.assign(uniques)
	if soldats_selectionnes.size() > 0:
		armee_selectionnee = soldats_selectionnes.size() > 1 or soldats_selectionnes[0] != np
	else:
		armee_selectionnee = false
	return resultat


## Every frame of MoteurJeu: a dead hero or one without soldiers has no army
## and his soldiers get their AI back
func verifier_armee() -> void:
	var p: VendettaCharacter = _p()
	if not (p.alive and p.soldiers_count > 0):
		armee_selectionnee = false
		sim.dialogue.ordonner_activer_ia(p.id)
	else:
		var i: int = soldats_selectionnes.size() - 1
		while i >= 0:  # Afficher_CadreSelection_Soldats drops the dead
			if not sim.characters[soldats_selectionnes[i]].alive:
				soldats_selectionnes.remove_at(i)
			i -= 1


## Right release on the terrain with an army: re-select, or deselect everything
func clic_droit_armee(rect: Rect2, ctrl: bool, shift: bool) -> void:
	if not selectionner_soldats(rect, shift, ctrl, false, true, rect.size.length() > 0.0):
		armee_selectionnee = false
		sim.dialogue.ordonner_activer_ia(_np())


## Left release on the terrain with an army (TypeCurseur dispatch of MoteurJeu)
func clic_gauche_armee(wx: float, wy: float, ctrl: bool) -> void:
	var p: VendettaCharacter = _p()
	var np: int = p.id
	var tc: Array = sim.type_curseur(VB.clng(wx), VB.clng(wy), ctrl, true)
	var t: int = int(tc[0])
	var cible: int = int(tc[1])
	if not (t == 0 or (t > 3 and t < 12) or t == 16 or t == 17):
		return
	match t:
		0, 16:
			if p.has_selection():
				if p.in_own_castle or p.in_other_castle:
					sim.cmd_perso_vendre_objets_selectionnees(np, p.target_castle_id)
				elif p.selected_obj_idx >= 0:
					if p.in_own_house:
						sim.cmd_perso_objet_maison_deposer(np, p.selected_obj_idx, false)
					else:
						sim.cmd_perso_objet_deposer_sol(np, p.selected_obj_idx, false)
					sim.cmd_perso_definir_objet_selectionne(np, -1)
				else:
					sim.cmd_perso_ressources_deposer_sol(np)
			else:
				sim.dialogue.ordonner_deplacement(p, soldats_selectionnes, VB.clng(wx - p.width / 2.0), VB.clng(wy - p.height / 2.0))
		4:
			if cible == np:
				sim.cmd_perso_rentrer_maison(np, false)
			else:
				sim.cmd_perso_aller_maison(np, cible, true)
		5: sim.cmd_perso_rentrer_maison(np, true)
		6:
			if p.has_selection():
				sim.cmd_perso_aller_vendre(np, p.fief_id, false)
			else:
				sim.cmd_perso_rentrer_chateau(np)
		7: sim.cmd_perso_aller_maison(np, cible, false)
		8:
			if p.has_selection():
				sim.cmd_perso_aller_vendre(np, cible, false)
			else:
				sim.cmd_perso_aller_chateau(np, cible)
		9: sim.dialogue.ordonner_attaquer_perso(p, soldats_selectionnes, cible)
		10: sim.dialogue.ordonner_attaquer_maison(p, soldats_selectionnes, cible)
		11: sim.dialogue.ordonner_attaquer_chateau(p, soldats_selectionnes, cible)
		17:
			sim.dialogue.ordonner_garder_perso(p, soldats_selectionnes, cible)
			armee_selectionnee = false


# ================================================================ dialogue bar
## Dialogue_Valider: "_heure=N", "_regner sans partage", "_test", else a comment
func dialogue_valider() -> void:
	var p: VendettaCharacter = _p()
	var message: String = dialogue_texte1 + dialogue_texte2
	if message != "":
		var bas: String = message.to_lower()
		if sim.mode_reseau == GameSimulation.RESEAU_CLIENT and (bas.left(7) == "_heure=" or bas == "_test"):
			pass   # they write into the world, which is the host's
		elif bas.left(7) == "_heure=":
			var v: String = message.substr(7)
			if v.strip_edges().is_valid_float():
				sim.heures = VB.clng(v.strip_edges().to_float())
		elif bas == "_regner sans partage":
			sim.cmd_perso_hostile(p.id)
		elif bas == "_test":
			p.gold += 10000.0
			for i in range(GameDB.resources.size()):
				p.resources[i] = p.get_max_ressources(i)
			for _i in range(p.inventory.size()):
				var j: int = VB.clng(VB.rnd() * (GameDB.nb_objets_base - 1))
				if not bool(VB.of(j, "secret", false)):
					p.objet_ajouter_inventaire(j)
		else:
			sim.cmd_perso_envoyer_commentaire(p.id, message)
		_messages_precedents.append(message)
		if _messages_precedents_affiche:
			var k: int = _messages_precedents_position - 1
			if k >= 0 and k < _messages_precedents.size():
				_messages_precedents.remove_at(k)
		_messages_precedents_position = _messages_precedents.size() + 1
		if _messages_precedents.size() > 10:
			_messages_precedents.remove_at(0)
	dialogue_annuler()


func dialogue_annuler() -> void:
	afficher_dialogue = false
	_messages_precedents_affiche = false
	dialogue_texte1 = ""
	dialogue_texte2 = ""


func dialogue_message(suivant: bool) -> void:
	var n: int = _messages_precedents.size()
	if n == 0:
		return
	if suivant:
		if _messages_precedents_position < n:
			_messages_precedents_position += 1
		else:
			_messages_precedents_position = n
	elif _messages_precedents_position > 1:
		_messages_precedents_position -= 1
		if _messages_precedents_position > n:
			_messages_precedents_position = n
	else:
		return
	dialogue_texte1 = _messages_precedents[_messages_precedents_position - 1]
	dialogue_texte2 = ""
	_messages_precedents_affiche = true


func dialogue_effacer(suivant: bool) -> void:
	if suivant:
		if dialogue_texte2 != "":
			dialogue_texte2 = dialogue_texte2.substr(1)
	elif dialogue_texte1 != "":
		dialogue_texte1 = dialogue_texte1.left(dialogue_texte1.length() - 1)


## 0 start, 1 previous, 2 next, 3 end
func dialogue_curseur(position: int) -> void:
	match position:
		0:
			dialogue_texte2 = dialogue_texte1 + dialogue_texte2
			dialogue_texte1 = ""
		1:
			if dialogue_texte1 != "":
				dialogue_texte2 = dialogue_texte1.right(1) + dialogue_texte2
				dialogue_texte1 = dialogue_texte1.left(dialogue_texte1.length() - 1)
		2:
			if dialogue_texte2 != "":
				dialogue_texte1 += dialogue_texte2.left(1)
				dialogue_texte2 = dialogue_texte2.substr(1)
		3:
			dialogue_texte1 += dialogue_texte2
			dialogue_texte2 = ""


## Keys while the dialogue bar is shown (TouchesDialogue.ini). lettre is the
## typed character ("" for none).
func touche_dialogue(key: int, ctrl: bool, lettre: String) -> void:
	var d: Dictionary = touches_dialogue
	if key == touches["ToucheDialogue"]:
		afficher_dialogue = false
	elif key == d["Valider1"] or key == d["Valider2"]:
		dialogue_valider()
	elif key == d["Annuler1"] or key == d["Annuler2"]:
		dialogue_annuler()
	elif key == d["EffacerPrecedent"]:
		dialogue_effacer(false)
	elif key == d["EffacerSuivant"]:
		dialogue_effacer(true)
	elif key == d["MessagePrecedent"]:
		dialogue_message(false)
	elif key == d["MessageSuivant"]:
		dialogue_message(true)
	elif key == d["CurseurDebut"]:
		dialogue_curseur(0)
	elif key == d["CurseurPrecedent"]:
		dialogue_curseur(0 if ctrl else 1)
	elif key == d["CurseurSuivant"]:
		dialogue_curseur(3 if ctrl else 2)
	elif key == d["CurseurFin"]:
		dialogue_curseur(3)
	elif lettre != "" and dialogue_texte1.length() + dialogue_texte2.length() < BullesParole.LONGUEUR_CHAT:
		dialogue_texte1 += lettre


# ================================================================ ClsIntTouches.Presser_Touche
## Keyboard movement (the direction keys are disabled (-1) in Touches.ini)
func touches_direction(haut: bool, bas: bool, gauche: bool, droite: bool) -> void:
	if not (haut or bas or gauche or droite):
		return
	var p: VendettaCharacter = _p()
	var garder_303: bool = p.action == 303
	var j: int = (p.bonus_move + 1) if p.alive else (VendettaCharacter.VitesseDeplacementFantome + 1)
	var tx: float = p.x
	var ty: float = p.y
	if haut:
		ty = p.y - j
		if gauche: tx = p.x - j
		elif droite: tx = p.x + j
	elif bas:
		ty = p.y + j
		if gauche: tx = p.x - j
		elif droite: tx = p.x + j
	else:
		if gauche: tx = p.x - j
		elif droite: tx = p.x + j
	tx = clampf(tx, 0.0, float(sim.world.width * sim.world.tile_w - p.width))
	ty = clampf(ty, 0.0, float(sim.world.height * sim.world.tile_h - p.height))
	sim.cmd_perso_deplacer_sans_commentaire(p.id, VB.clng(tx), VB.clng(ty))
	if garder_303:
		p.action = 303


## Ctrl + soldier keys
func _selection_soldats_touche(key: int, shift: bool, ecran: Rect2) -> void:
	var p: VendettaCharacter = _p()
	var np: int = p.id
	sim.dialogue.ordonner_activer_ia(np)
	var est_cmd := func(c: VendettaCharacter) -> bool:
		return c.master_id == np and c.alive and not c.incommandable and not c.choose_ai
	var ajouter := func(c: VendettaCharacter) -> void:
		soldats_selectionnes.append(c.id)
		if c.is_ai:
			sim.cmd_perso_definir_ia(c.id, false)
	if key == touches["ToucheSoldatsToutes"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsMemeType"]:
		if armee_selectionnee:
			for c in sim.characters:
				if c.master_id == np and c.alive and not c.incommandable:
					for s in soldats_selectionnes.duplicate():
						if c.race_idx == sim.characters[s].race_idx and c.id != s:
							ajouter.call(c)
							break
	elif key == touches["ToucheSoldatsEnArme"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if (c._eq_actif(0) or c._eq_actif(1)) and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsEcran"]:
		selectionner_soldats(ecran, shift, false, false, false, true)
	elif key == touches["ToucheSoldatsReposes"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.hp == c.get_max_vie() and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsEnArret"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.is_inactif() and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsRapides"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.step_len >= p.step_len and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsNonAffectees"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.attitude == 0 and c.ai_order != 4 and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsTerrestres"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if not c.get_volant() and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsVolants"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.get_volant() and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsDefensifs"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.attack < c.defense and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsOffensifs"]:
		soldats_selectionnes.clear()
		for c in sim.characters:
			if c.attack >= c.defense and est_cmd.call(c): ajouter.call(c)
	elif key == touches["ToucheSoldatsInverser"]:
		var avant: Array[int] = soldats_selectionnes.duplicate()
		soldats_selectionnes.clear()
		for c in sim.characters:
			if est_cmd.call(c): ajouter.call(c)
		for s in avant:
			if soldats_selectionnes.has(s):
				if not sim.characters[s].is_ai:
					sim.cmd_perso_definir_ia(s, true)
				soldats_selectionnes.erase(s)
	elif key == touches["ToucheSoldatsSupprimer"]:
		if armee_selectionnee:
			for s in soldats_selectionnes:
				if s != np:
					sim.cmd_perso_tuer_perso(np, s)
			soldats_selectionnes.clear()
	armee_selectionnee = soldats_selectionnes.size() > 0


const _TOUCHES_SOLDATS: Array[String] = ["ToucheSoldatsToutes", "ToucheSoldatsMemeType", "ToucheSoldatsEnArme",
	"ToucheSoldatsEcran", "ToucheSoldatsReposes", "ToucheSoldatsEnArret", "ToucheSoldatsRapides",
	"ToucheSoldatsNonAffectees", "ToucheSoldatsTerrestres", "ToucheSoldatsVolants", "ToucheSoldatsDefensifs",
	"ToucheSoldatsOffensifs", "ToucheSoldatsInverser", "ToucheSoldatsSupprimer"]


## Presser_Touche for one key press (DirectInput scan code). Returns an action
## name for what the UI layer must do itself ("quitter", "dialogue", "conseil",
## "plein_ecran", "musique", "changer_perso", "fermer_tout", "zoom",
## "menu_pause", "") .
func presser_touche(key: int, ctrl: bool, shift: bool, alt: bool, curseur_sur_objet: bool, ecran: Rect2) -> String:
	var p: VendettaCharacter = _p()
	var np: int = p.id
	if ctrl and p.soldiers_count > 0:
		for nom in _TOUCHES_SOLDATS:
			if touches[nom] == key:
				_selection_soldats_touche(key, shift, ecran)
				return ""
	if ctrl and key == touches["ToucheMusique"]:
		return "musique"
	if key <= 0:
		return ""
	var t: Dictionary = touches
	if key == t["ToucheQuitter"]:
		# VB asked "quit?" at once; the port pauses and shows the pause menu
		# (Reprendre, Options, Sauvegarder, Quitter), which asks it
		return "menu_pause"
	elif key == t["ToucheZoomNormal"]:
		zoom = 1.0
		return "zoom"
	elif key == t["ToucheZoomPlus"]:
		zoom = minf(WorldRenderer.ZOOM_MAX, zoom + 0.5)
		return "zoom"
	elif key == t["ToucheZoomMoins"]:
		# VB stopped at 1 (it could only magnify); the port also zooms out
		zoom = maxf(WorldRenderer.ZOOM_MIN, zoom - 0.5)
		return "zoom"
	elif key == t["ToucheFenetreBatiment"]:
		actionner_boutons_infos(0)
	elif key == t["ToucheFenetreConstructions"]:
		actionner_boutons_infos(BOUTON_INFO_CONSTRUCTIONS)
	elif key == t["ToucheDialogue"]:
		afficher_dialogue = true
	elif key == t["ToucheFenetreRessources"]:
		actionner_boutons_infos(1)
	elif key == t["ToucheFenetrePersonnage"]:
		actionner_boutons_infos(2)
	elif key == t["ToucheFenetreCompetences"]:
		actionner_boutons_infos(3)
	elif key == t["ToucheFenetreInventaire"]:
		actionner_boutons_infos(4)
	elif key == t["ToucheFenetreCarte"]:
		actionner_boutons_infos(6)
	elif key == t["ToucheFenetreObjectifs"]:
		if afficher_objectifs:
			actionner_boutons_infos(8)
	elif key == t["ToucheFenetresFermer"]:
		fermer_toutes_les_fenetres()
		return "fermer_tout"
	elif key == t["ToucheRetourChateau"]:
		sim.cmd_perso_rentrer_chateau(np)
	elif key == t["ToucheAction"]:
		_touche_action(p, ctrl)
	elif key == t["ToucheRetourMaison"]:
		var m: VendettaBuilding = _maison(p)
		if p.alive or (m != null and m.service_type == 1):
			sim.cmd_perso_rentrer_maison(np, ctrl and sim.houses[np].built)
	elif key in [t["ToucheTrouverRessource1"], t["ToucheTrouverRessource2"], t["ToucheTrouverRessource3"],
			t["ToucheTrouverRessource4"], t["ToucheTrouverRessource5"], t["ToucheTrouverRessource6"],
			t["ToucheTrouverRessource7"], t["ToucheTrouverRessource8"]]:
		if p.alive:
			for k in range(8):
				if key == t["ToucheTrouverRessource%d" % (k + 1)]:
					sim.cmd_perso_trouver_ressource(np, k)
					break
	elif key == t["ToucheTrouverPoisson"]:
		if p.alive and Peche.il_y_en_a(sim):
			sim.cmd_perso_trouver_ressource(np, Peche.BANC)
	elif key == t["ToucheTrouverAttaquerPerso"]:
		if p.alive:
			if armee_selectionnee:
				sim.dialogue.ordonner_attaquer_perso(p, soldats_selectionnes, sim.ai.trouver_ennemi(np))
			else:
				sim.cmd_perso_trouver_perso_ennemi(np, ctrl or shift or alt, ctrl, shift, alt)
	elif key == t["ToucheTrouverAttaquerMaison"]:
		if p.alive:
			if armee_selectionnee:
				sim.dialogue.ordonner_attaquer_maison(p, soldats_selectionnes, sim.ai.trouver_maison_ennemi(np))
			else:
				sim.cmd_perso_trouver_maison_ennemi(np, ctrl or shift or alt, ctrl, shift, alt)
	elif key == t["ToucheTrouverAttaquerChateau"]:
		if p.alive:
			if armee_selectionnee:
				sim.dialogue.ordonner_attaquer_chateau(p, soldats_selectionnes, sim.ai.trouver_chateau_ennemi(np))
			else:
				sim.cmd_perso_trouver_chateau_ennemi(np, ctrl or shift or alt, ctrl, shift, alt)
	elif key == t["ToucheTrouverTresor"]:
		if p.alive:
			sim.cmd_perso_trouver_tresor(np)
	elif key == t["ToucheModeAuto"]:
		sim.cmd_perso_definir_ia(np, not p.is_ai)
	elif key == t["ToucheAide"]:
		if p.alive:
			confirmation_demandee.emit(1)
	elif key == t["ToucheArret"]:
		if ctrl or shift or alt:
			if p.alive:
				sim.dialogue.ordonner_arret(np, false, soldats_selectionnes)
		elif armee_selectionnee:
			if p.alive:
				sim.dialogue.ordonner_arret(np, armee_selectionnee, soldats_selectionnes)
		else:
			sim.cmd_perso_arreter(np)
	elif key in [t["ToucheDefinirAttitude1"], t["ToucheDefinirAttitude2"], t["ToucheDefinirAttitude3"],
			t["ToucheDefinirAttitude4"], t["ToucheDefinirAttitude5"]]:
		for k in range(5):
			if key == t["ToucheDefinirAttitude%d" % (k + 1)]:
				bouton_changer_attitude(k)
				break
	elif key == t["ToucheDefinirFormation"]:
		sim.cmd_perso_ordonner_formation(np, true)
	elif key == t["ToucheArgentDeposer"]:
		if p.in_own_house:
			sim.cmd_perso_argent_maison_laisser(np, p.get_argent())
	elif key == t["ToucheArgentRecuperer"]:
		if p.in_own_house:
			var mh: VendettaBuilding = _maison(p)
			sim.cmd_perso_argent_maison_prendre(np, mh.gold if mh != null else 0.0)
	elif key == t["ToucheDemolirMaison"]:
		sim.cmd_perso_detruire_maison(np)
	elif key == t["ToucheAfficherConseil"]:
		return "conseil"
	elif key == t["ToucheMenu"]:
		actionner_boutons_infos(BOUTON_INFO_PAUSE)
	elif key == t["ToucheCaptureEcran"]:
		capture_demandee.emit()
	elif key == t["ToucheSauvegarderMonde"]:
		if not sim.campagne:
			sauvegarde_monde_demandee.emit()
	elif key == t["ToucheInterfacePleinEcran"]:
		affichage_plein_ecran = not affichage_plein_ecran
		return "plein_ecran"
	elif key == t["ToucheChangerPersonnage"]:
		changer_personnage(shift)
		return "changer_perso"
	elif key >= t["ToucheObjets"] and key <= nombre_touches_objets + t["ToucheObjets"] - 1:
		if not curseur_sur_objet:
			raccourcis_objets_equiper(key - 1, ctrl, shift, alt)
	return ""


## Ctrl + object key (Interieur_Boutons): every equipped object gets the key
func ctrl_touche_objet(key: int) -> void:
	if key < 2 or key > 11:
		return
	var p: VendettaCharacter = _p()
	for i in range(p.equipped.size()):
		if p._eq_actif(i):
			_raccourci(p, p.equipped[i], key - 1 + decalage_raccourcis * nombre_touches_objets)


func _touche_action(p: VendettaCharacter, ctrl: bool) -> void:
	var np: int = p.id
	var m: VendettaBuilding = _maison(p)
	if p.in_own_castle and p.peut_devenir_empereur(sim.fiefs[p.fief_id]):
		sim.cmd_perso_devenir_empereur(np)
	elif (p.in_other_house or p.in_own_house) and m != null and m.service_type != 0 and m.service_utilisable(p):
		sim.cmd_perso_utiliser_service(np, p.target_house_id)
	else:
		var o: int = sim.ai.obstacle(np, VB.clng(p.x), VB.clng(p.y), p.width, p.height, true)
		var cible: int = sim.ai.indice_obstacle
		match o:
			1:
				if p.alive: sim.cmd_perso_chercher_ressource(np, cible)
			4, 5: sim.cmd_perso_rentrer_maison(np, ctrl and sim.houses[np].built)
			6: sim.cmd_perso_rentrer_chateau(np)
			7:
				if p.alive: sim.cmd_perso_aller_maison(np, cible, ctrl)
			8:
				if p.alive: sim.cmd_perso_aller_chateau(np, cible)
			9:
				if p.alive: sim.cmd_perso_attaquer_perso(np, cible)
			10:
				if p.alive: sim.cmd_perso_attaquer_maison(np, cible)
			11:
				if p.alive: sim.cmd_perso_attaquer_chateau(np, cible)
			12: sim.cmd_perso_aller_maison(np, cible, false)
			13:
				if p.alive: sim.cmd_perso_aller_tresor(np, cible)


## ToucheChangerPersonnage: save this hero's interface, switch, load the next one's
func changer_personnage(arriere: bool) -> void:
	var ancien: VendettaCharacter = _p()
	if SaveManager.has_character(ancien.name):
		SaveManager.save_character(ancien.to_interface_dict(), ancien.name)
	sim.cmd_switch_player(arriere)
	var nouveau: VendettaCharacter = _p()
	nouveau.charger_sauvegarde_interface(SaveManager.load_character(nouveau.name) if nouveau.name != "" else {})
	armee_selectionnee = false
	soldats_selectionnes.clear()


const SCAN_CODES: Dictionary = {
	KEY_ESCAPE: 1, KEY_1: 2, KEY_2: 3, KEY_3: 4, KEY_4: 5, KEY_5: 6, KEY_6: 7, KEY_7: 8, KEY_8: 9,
	KEY_9: 10, KEY_0: 11, KEY_MINUS: 12, KEY_EQUAL: 13, KEY_BACKSPACE: 14, KEY_TAB: 15,
	KEY_Q: 16, KEY_W: 17, KEY_E: 18, KEY_R: 19, KEY_T: 20, KEY_Y: 21, KEY_U: 22, KEY_I: 23, KEY_O: 24,
	KEY_P: 25, KEY_BRACKETLEFT: 26, KEY_BRACKETRIGHT: 27, KEY_ENTER: 28, KEY_CTRL: 29,
	KEY_A: 30, KEY_S: 31, KEY_D: 32, KEY_F: 33, KEY_G: 34, KEY_H: 35, KEY_J: 36, KEY_K: 37, KEY_L: 38,
	KEY_SEMICOLON: 39, KEY_APOSTROPHE: 40, KEY_QUOTELEFT: 41, KEY_SHIFT: 42, KEY_BACKSLASH: 43,
	KEY_Z: 44, KEY_X: 45, KEY_C: 46, KEY_V: 47, KEY_B: 48, KEY_N: 49, KEY_M: 50, KEY_COMMA: 51,
	KEY_PERIOD: 52, KEY_SLASH: 53, KEY_KP_MULTIPLY: 55, KEY_SPACE: 57,
	KEY_F1: 59, KEY_F2: 60, KEY_F3: 61, KEY_F4: 62, KEY_F5: 63, KEY_F6: 64, KEY_F7: 65, KEY_F8: 66,
	KEY_F9: 67, KEY_F10: 68, KEY_KP_SUBTRACT: 74, KEY_KP_ADD: 78, KEY_KP_ENTER: 156,
	KEY_F11: 87, KEY_F12: 88, KEY_SECTION: 41,
	KEY_UP: 200, KEY_PAGEUP: 201, KEY_LEFT: 203, KEY_RIGHT: 205, KEY_DOWN: 208, KEY_PAGEDOWN: 209,
	KEY_HOME: 199, KEY_END: 207, KEY_INSERT: 210, KEY_DELETE: 211,
}


## Godot key -> DirectInput scan code used by Touches.ini
static func scan_code(kev: InputEventKey) -> int:
	var k: int = kev.physical_keycode if kev.physical_keycode != 0 else kev.keycode
	if kev.unicode == 60 or kev.unicode == 62 or k == KEY_LESS:
		return 86  # '<' (ISO key, DIK_OEM_102)
	return int(SCAN_CODES.get(k, 0))


## True while the key with this DirectInput code is held (-1 = no key)
static func touche_enfoncee(code: int) -> bool:
	if code <= 0:
		return false
	for k in SCAN_CODES.keys():
		if int(SCAN_CODES[k]) == code and Input.is_physical_key_pressed(k):
			return true
	return false
