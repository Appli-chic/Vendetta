class_name GameSimulation
extends RefCounted
## Faithful port of the Vendetta III game engine (VB6):
##  - FrmMoteur2D.MoteurJeu (initialisation + one game tick = step_tick)
##  - ModMain.Commencer (game start for every mode)
##  - ModGenererMonde, ClsPlaceObject (castle / resource / player placement)
##  - ModCommandes (command queue: Ajouter_Commande / Lire_Commandes / Cmd_*)
##  - ModTresors, ModDecors, ModEffets, ClsAffDegats, ClsAffTemps, ClsJeuCommentaires.Message
##  - ClsInterface.Actions_Automatiques and the terrain click logic of MoteurJeu
## VB names are kept (snake_case) so procedures can be compared line by line.
## The English functions at the end are the API used by the Godot UI; they only
## translate UI events into the same VB commands.

signal log_message(text: String)
signal sfx_requested(filename: String)
signal world_sfx_requested(effect_idx: int, world_x: float, world_y: float, half_extent: float)
signal music_mood_changed(mood: String, optional: bool)
signal game_ended(is_victory: bool)
signal objectives_updated(objectives: Array[String])
## A world event starts or ends (EvenementsMonde.textes gives the words)
signal evenement_annonce(annonce: Dictionary)
## Interface(i).ActualiserLent fired (once per game second, per player)
signal interface_actualiser_lent(i: int)
## Client of a network game: an order for the host instead of the local queue
signal commande_reseau(cmd: Dictionary)

# ---- Network play (scripts/net): the host simulates, clients mirror it
const RESEAU_LOCAL: int = 0
const RESEAU_HOTE: int = 1
const RESEAU_CLIENT: int = 2
var mode_reseau: int = RESEAU_LOCAL
## Host: what the clients replay this tick (effects, floating texts, signals)
var evenements_reseau: Array = []
var son_personnel: bool = false   # `son_pour` is playing: not for the others
## The friends' heroes in this world (names), kept in the world save: loaded
## without them, those heroes play as AI until their player joins
var heros_distants: Array[String] = []
var brouillards: Dictionary = {}        # kingdom -> Brouillard, what its player has seen

const RANGEES: int = 20
const NIVEAU_IA: float = 1.0        # ModIA.NiveauIA
const PLAYER_ID: int = 1            # ComReseau.PlayerID outside network games
const AFF_TRESOR_W: int = 26
const AFF_TRESOR_H: int = 26
const AFF_RES_W: int = 32
const AFF_RES_H: int = 32
const MAX_ESSAIS_PLACEMENT: int = 100000  # safety guard (VB would loop forever)

# Partie.IndiceMode
const MODE_CAMPAGNE: int = 0
const MODE_MONDE: int = 1
const MODE_BATAILLE: int = 2
const MODE_SCENARIO: int = 3
const MODE_SAUVEGARDE: int = 4

# Musique.Jouer_Musique indices -> mood names used by the AudioManager
const MUSIQUES: Dictionary = {1: "Debut", 2: "Ville", 3: "Combat", 4: "Mort", 5: "Victoire", 6: "Defaite", 7: "Boss", 8: "Empereur"}

# ModCommandes constants
const C_DEPLACER: int = 0
const C_DEPLACER_SANS_COMMENTAIRE: int = 81
const C_CHERCHER_RESSOURCE: int = 1
const C_RENTRER_CHATEAU: int = 2
const C_RENTRER_MAISON: int = 3
const C_CREER_MAISON_COORDONNEES: int = 4
const C_CREER_MAISON_TYPE: int = 5
const C_DEFINIR_IA: int = 6
const C_ATTAQUER_TERRAIN_COORDONNEES: int = 7
const C_ATTAQUER_TERRAIN_CIBLE: int = 8
const C_VENDRE_OBJETS_SELECTIONNEES: int = 9
const C_OBJET_DEPOSER_SOL: int = 11
const C_RESSOURCES_DEPOSER_SOL: int = 12
const C_DEFINIR_OBJET_SELECTIONNE: int = 13
const C_DEFINIR_CHEF_POSITION: int = 14
const C_DEFINIR_IA_ORDRE: int = 15
const C_DEFINIR_IA_ATTITUDE: int = 78
const C_DEFINIR_COMMENTAIRES: int = 16
const C_ALLER_VENDRE: int = 17
const C_ALLER_MAISON: int = 18
const C_ALLER_CHATEAU: int = 19
const C_DEFINIR_IA_CIBLE: int = 20
const C_ATTAQUER_PERSO: int = 21
const C_ATTAQUER_MAISON: int = 22
const C_ATTAQUER_CHATEAU: int = 23
const C_ALLER_TRESOR: int = 24
const C_ALLER_DONNER: int = 25
const C_OBJET_DESELECTIONNE: int = 26
const C_ORDONNER_CHARGEZ: int = 27
const C_ORDONNER_CHARGEZ2: int = 28
const C_ORDONNER_FORMATION: int = 51
const C_RECUPERER_CARAC: int = 29
const C_OBJET_CREER: int = 30
const C_OBJET_ARRETER_FABRICATION: int = 61
const C_OBJET_MAISON_PRENDRE: int = 63
const C_OBJET_MAISON_DEPOSER: int = 69
const C_OBJET_MAISON_ACHETER: int = 64
const C_OBJET_CHATEAU_VENDRE: int = 70
const C_UTILISER_SERVICE: int = 31
const C_DETRUIRE_MAISON: int = 32
const C_RESSOURCE_MANGER: int = 33
const C_RESSOURCES_DEPOSER_MAISON: int = 34
const C_RESSOURCES_ACHETER_MAISON: int = 62
const C_RESSOURCES_ACHETER_CHATEAU: int = 57
const C_RESSOURCES_VENDRE_CHATEAU: int = 35
const C_TUER_PERSO: int = 36
const C_TROUVER_RESSOURCE: int = 37
const C_TROUVER_PERSO_ENNEMI: int = 38
const C_TROUVER_PERSO_ENNEMI2: int = 39
const C_TROUVER_MAISON_ENNEMI: int = 40
const C_TROUVER_MAISON_ENNEMI2: int = 41
const C_TROUVER_CHATEAU_ENNEMI: int = 42
const C_TROUVER_CHATEAU_ENNEMI2: int = 43
const C_TROUVER_TRESOR: int = 44
const C_RESSOURCE_PRENDRE: int = 45
const C_RESSOURCE_LAISSER: int = 46
const C_ARGENT_PRENDRE: int = 77
const C_ARGENT_MAISON_PRENDRE: int = 47
const C_ARGENT_MAISON_LAISSER: int = 48
const C_RESSOURCE_MAISON_PRENDRE: int = 58
const C_RESSOURCE_MAISON_LAISSER: int = 59
const C_APPELER_DE_LAIDE: int = 49
const C_ARRETER: int = 50
const C_OBJET_RANGER: int = 52
const C_OBJET_EQUIPER: int = 53
const C_OBJET_EQUIPER_A_DROITE: int = 74
const C_OBJET_SELECTIONNE: int = 65
const C_OBJET_EQUIPES_RANGER: int = 76
const C_OBJET_EQUIPES_DETRUIRE: int = 68
const C_OBJET_INVENTAIRE_AJOUTER: int = 75
const C_OBJET_INVENTAIRE_CHARGER: int = 72
const C_OBJET_INVENTAIRE_DETRUIRE: int = 66
const C_OBJET_INVENTAIRE_NOMBRE: int = 71
const C_OBJET_MAISON_AJOUTER: int = 10
const C_OBJET_MAISON_CHARGER: int = 73
const C_OBJET_MAISON_DETRUIRE: int = 67
const C_PRENDRE_RESSOURCE: int = 55
const C_DEPOSER_RESSOURCE: int = 56
const C_RESTAURER_CHATEAU: int = 60
const C_EFFET_TEMP_EFFACER: int = 79
const C_ENVOYER_COMMENTAIRE: int = 80
const C_HOSTILE: int = 82
const C_DEVENIR_EMPEREUR: int = 83
const C_ATTAQUER_ALLIES: int = 84
# Not in VB
const C_AUBERGE_MANGER: int = 90
const C_AUBERGE_ENGAGER: int = 91
const C_CHASSE_CUIR: int = 92
const C_PRIME: int = 93
const C_MARCHE_VENDRE: int = 94
const C_MARCHE_ACHETER: int = 95
const C_MARCHE_OBJET: int = 96
const C_CONSEIL: int = 97
const C_SERVICE_AUTO: int = 98
const C_RACCOURCI_OBJET: int = 99
const C_RECUPERATION_AUTO: int = 100

# ------------------------------------------------------------ static configuration
static var _cfg_loaded: bool = false
static var cfg_vitesse: int = 10                   # Jeu.ini Vitesse
static var cfg_regles: Array[int] = [50, 1, 1, 1]  # Jeu.ini Regle1..4
static var cfg_afficher_fantomes: bool = false     # Jeu.ini AfficherFantomes
static var cfg_afficher_fantomes_pnj: bool = false # Jeu.ini AfficherFantomesPNJ
static var cfg_degats: Dictionary = {}             # Combat.ini [Degats]
static var cfg_commentaires_duree: float = 0.16    # Commentaires.ini Duree / 100 (s per character)
static var cfg_commentaires_nombre: Dictionary = {}  # NombreMessages per type
static var cfg_commentaires_afficher: bool = true  # Commentaires.ini Afficher
static var cfg_commentaires_decalage: Vector2 = Vector2(24, -16)
static var cfg_commentaires_couleur: Color = Color.WHITE
static var cfg_temps: Dictionary = {}              # Temps.ini
static var cfg_sav_periodique: bool = true         # SavPerso.ini SauvegardePeriodique
static var cfg_periode_sav: int = 60               # SavPerso.ini PeriodeSauvegarde (s)
static var cfg_sav_monde_en_quittant: bool = true  # SavMonde.ini SavMondeEnQuittant
static var cfg_sav_monde_nom: String = "Sauvegarde automatique"
static var cfg_sav_image_en_quittant: bool = false   # SavMonde.ini SavImageEnQuittant
static var cfg_sav_infos: Dictionary = {}            # SavMonde.ini Info* labels (Capture_Texte)


static func _charger_config() -> void:
	if _cfg_loaded:
		return
	_cfg_loaded = true
	var jeu := VendettaIni.load_file(GameDB.DONNEES_DIR + "Jeu.ini")
	cfg_vitesse = jeu.get_int("Jeu", "Vitesse", 10)
	cfg_afficher_fantomes = jeu.get_bool("Jeu", "AfficherFantomes", false)
	cfg_afficher_fantomes_pnj = jeu.get_bool("Jeu", "AfficherFantomesPNJ", false)
	for i in range(4):
		cfg_regles[i] = jeu.get_int("Jeu", "Regle%d" % (i + 1), cfg_regles[i])
	var cb := VendettaIni.load_file(GameDB.DONNEES_DIR + "Combat.ini")
	cfg_degats = {
		"afficher": SaveManager.afficher_degats(),
		"taille_normale": cb.get_int("Degats", "TailleNormale", 8),
		"taille_critique": cb.get_int("Degats", "TailleCritique", 10),
		"duree_max": cb.get_int("Degats", "DureeMax", 15),
		"decalage_x": cb.get_int("Degats", "DecalageX", 0),
		"decalage_y": cb.get_int("Degats", "DecalageY", -6),
		"deplacement_x": cb.get_int("Degats", "DeplacementX", 0),
		"deplacement_y": cb.get_int("Degats", "DeplacementY", -1),
		# CouleurDegat / CouleurGueri / CouleurVente (&HBBGGRR&): red, blue, yellow
		"couleurs": [
			VendettaMessages._couleur_vb(cb.get_str("Degats", "CouleurDegat", "&HFF").trim_suffix("&")),
			VendettaMessages._couleur_vb(cb.get_str("Degats", "CouleurGueri", "&HFF0000").trim_suffix("&")),
			VendettaMessages._couleur_vb(cb.get_str("Degats", "CouleurVente", "&HFFFF").trim_suffix("&")),
		],
	}
	var cm := VendettaIni.load_file(GameDB.DONNEES_DIR + GameDB.lang_dir + "Commentaires.ini")
	cfg_commentaires_duree = cm.get_float("Commentaires", "Duree", 16.0) / 100.0
	cfg_commentaires_afficher = cm.get_bool("Commentaires", "Afficher", true)
	cfg_commentaires_decalage = Vector2(cm.get_int("Commentaires", "DecalageX", 24), cm.get_int("Commentaires", "DecalageY", -16))
	cfg_commentaires_couleur = VendettaMessages._couleur_vb(cm.get_str("Commentaires", "Couleur", "&HFFFFFF"))
	var nt: int = cm.get_int("Commentaires", "NombreTypeMessages", 0)
	for i in range(nt):
		cfg_commentaires_nombre[i] = cm.get_int("Commentaires_%d" % (i + 1), "NombreMessages", 0)
	var sp := VendettaIni.load_file(GameDB.DONNEES_DIR + "SavPerso.ini")
	cfg_sav_periodique = sp.get_int("SavPerso", "SauvegardePeriodique", 1) != 0
	cfg_periode_sav = sp.get_int("SavPerso", "PeriodeSauvegarde", 60)
	var sm := VendettaIni.load_file(GameDB.DONNEES_DIR + GameDB.lang_dir + "SavMonde.ini")
	cfg_sav_monde_en_quittant = sm.get_int("SavMonde", "SavMondeEnQuittant", 1) != 0
	cfg_sav_monde_nom = sm.get_str("SavMonde", "SavMondeEnQuittantNom", cfg_sav_monde_nom)
	cfg_sav_image_en_quittant = sm.get_int("SavMonde", "SavImageEnQuittant", 0) != 0
	for cle in ["InfoDate", "InfoHeure", "InfoDimensions", "InfoJoueur", "InfoJoueursMax", "InfoPeuple", "InfoEpoque", "InfoFiefs", "InfoPersonnages"]:
		cfg_sav_infos[cle] = sm.get_str("SavMonde", cle, "")
	var tp := VendettaIni.load_file(GameDB.DONNEES_DIR + "Temps.ini")
	var liste: Array = []
	for i in range(tp.get_int("Temps", "NombreTemps", 0)):
		var sec: String = "Temp_%d" % (i + 1)
		liste.append({"debut": tp.get_int(sec, "Debut", 0), "afficher": tp.get_bool(sec, "Afficher", false),
			"image": tp.get_str(sec, "Image", "")})
	cfg_temps = {
		"afficher": tp.get_bool("Temps", "Afficher", false),
		"largeur": tp.get_int("Temps", "Largeur", 512),
		"hauteur": tp.get_int("Temps", "Hauteur", 512),
		"debut": tp.get_int("Temps", "JourneeDebut", 9),
		"vitesse": tp.get_float("Temps", "JourneeVitesse", 0.08),
		"temps": liste,
	}


# ------------------------------------------------------------ world (ModMain globals)
var world: WorldMap = WorldMap.new()
var fiefs: Array[Fief] = []
var castles: Array[VendettaBuilding] = []
var houses: Array[VendettaBuilding] = []
var characters: Array[VendettaCharacter] = []
var resources: Array[ResourceNode] = []
var treasures: Array[Treasure] = []
var decors: Array[Decor] = []
var effects: Array[VisualEffect] = []         # ModEffets.Effets
var effets_maisons: Array[VisualEffect] = []  # EffetsMaisons()
var effets_persos: Array[VisualEffect] = []   # EffetsPersos()
var floating_texts: Array[Dictionary] = []    # AffDegat.Degats { x, y, text, color_type, critical, life }

var combat: CombatSystem = CombatSystem.new()
var ai: AIController = AIController.new()
var stastistiques: DocumentsStastistiques = DocumentsStastistiques.new()  # ClsJeuStastistiques
var erreur_commencer: String = ""   # Commencer's MsgBox before Quitter (no room for a hero)
var dialogue: Dialogue = Dialogue.new()
var capacities: Capacities = Capacities.new()
var evenements: VBScriptEngine = null   # ModScenario.Evenements (compiled .scr)
var _hote_script: ScriptHost = null
var _derniere_erreur_script: String = ""
var interfaces: Array[InterfaceJoueur] = []  # Interface(i), one per local player

# ------------------------------------------------------------ Jeu (ClsJeu)
var speed_hz: int = 10            # Jeu.Definir_Vitesse
var paused: bool = false          # Jeu.EnPause
var campagne: bool = false        # Jeu.Campagne
var chrono: int = 0               # Jeu.Chrono
var chrono_label: String = ""     # Jeu.IntituleChrono
var victory_standard: bool = true
var defeat_standard: bool = true
var confrontation: bool = false
var regles: Array[int] = [50, 1, 1, 1]

var rule_multiple_summons: int:
	get: return regles[0]
var rule_reload_objects: int:
	get: return regles[1]
var rule_pathfinding: int:
	get: return regles[2]

## Not in VB: the world events' state (EvenementsMonde), {}: none in this game
var evenement: Dictionary = {}
var tactique: Dictionary = {}     # Tactique: the fights of the moment, never saved
## Traps lying on the ground (Sorts), of every side
var pieges: Array = []
## Meteors and stars on their way down (Sorts)
var chutes: Array = []
## (not in VB) The spells at work, and the recent dead (Grimoire)
var sorts: Array = []
var souffles: Array = []          # not in VB: the breath of the monsters (Souffles), a second each
var corps: Array = []

## The heroes people play in this network game (character indexes, the host's
## too), kept by the host; empty in a solo game
var joueurs_reseau: Array = []

## Another player's hero
func est_ami(c: VendettaCharacter) -> bool:
	return c.id != no_perso and joueurs_reseau.has(c.id)


# ------------------------------------------------------------ partie / engine state
var indice_mode: int = MODE_MONDE      # Partie.IndiceMode
var ressources_de_depart: int = 0      # Partie.RessourcesDeDepart
var duree_partie: int = 0              # FrmMoteur2D.DureePartie
var temp_vitesse: int = 0              # FrmMoteur2D.TempVitesse
var no_perso: int = 0                  # NoPerso
var nopersos: Array[int] = [0]         # Nopersos()
var nombre_joueurs: int = 1            # NombreJoueursMO
var victoire: Array[bool] = [false]
var defaite: Array[bool] = [false]
var type_pecherie: int = int(GameDB.building_id_map.get(Peche.PECHERIE, -2))   # building type of the fishery, read again each tick
var no_commentaire: int = -1           # NoMessage of Deplacer_Persos
var age_speed_coef: float = 1.0        # Parametres.VitesseEpoque_Coef
var difficulty: int = 0

# AffTemps
var heures: int = 9
var temp_en_cours: int = -1   # TempEnCours
var minutes: float = 0.0
var day_hour: float:
	get: return float(heures) + minutes / 60.0

var objectives: Array[String] = []
var event_log: Array[String] = []
var stats: Dictionary = {"buildings_destroyed": 0}
var _commandes: Array[Dictionary] = []
var _musique: int = -1
var _musique_optionnelle: bool = false
var _heure_derniere_sauvegarde: float = -INF
var _victoire_signalee: bool = false
var _defaite_signalee: bool = false

## ---- compatibility properties for the UI
var tick_count: int:
	get: return duree_partie
var elapsed_seconds: float:  # Jeu.Duree
	get: return float(duree_partie) / float(maxi(1, speed_hz))
var chrono_ticks: int:
	get: return chrono
	set(v): chrono = v
var victory: bool:
	get: return victoire.size() > 0 and victoire[0]
var defeat: bool:
	get: return defaite.size() > 0 and defaite[0]
var player_char_ids: Array[int]:
	get: return nopersos
var active_player_idx: int = 0
var projectiles: Array:
	get:
		var out: Array = []
		for c in characters:
			if c.is_projectile:
				out.append(c)
		return out


func _init() -> void:
	_charger_config()
	speed_hz = cfg_vitesse
	regles = cfg_regles.duplicate()
	VB.sim = self


# ================================================================ helpers
func _at(arr: Array, i: int):
	if i >= 0 and i < arr.size():
		return arr[i]
	return null


func get_character(cid: int) -> VendettaCharacter:
	return _at(characters, cid)


func get_house(hid: int) -> VendettaBuilding:
	return _at(houses, hid)


func get_castle(fid: int) -> VendettaBuilding:
	return _at(castles, fid)


func get_resource_node(rid: int) -> ResourceNode:
	return _at(resources, rid)


func get_treasure(tid: int) -> Treasure:
	return _at(treasures, tid)


func get_player() -> VendettaCharacter:
	if characters.is_empty():
		return null
	var p = _at(characters, nopersos[0] if not nopersos.is_empty() else 0)
	return p if p != null else characters[0]


## A sound for this player only (they have bought or won something)
func son_pour(p: VendettaCharacter, fichier: String) -> void:
	if mode_reseau == RESEAU_HOTE and p.id != no_perso:
		evenements_reseau.append(["son", p.id, fichier])
		return
	son_personnel = true
	sfx_requested.emit(fichier)
	son_personnel = false


func emit_log(msg: String) -> void:
	event_log.append(msg)
	if event_log.size() > 200:
		event_log.remove_at(0)
	log_message.emit(msg)


func gestion_utilisation_speciale() -> void:
	capacities.gestion_utilisation_speciale()


## Musique.Jouer_Musique
func jouer_musique(n: int, optionnelle: bool = false) -> void:
	if n != _musique or optionnelle != _musique_optionnelle:
		_musique = n
		_musique_optionnelle = optionnelle
		music_mood_changed.emit(str(MUSIQUES.get(n, "Ville")), optionnelle)


# ================================================================ ModEffets / AffDegat / comments
## Activer_Effet
func activer_effet(type_effet: int, x: float, y: float, largeur_cible: int, hauteur_cible: int, forcer_effet: bool = false) -> void:
	if type_effet >= 0 and type_effet < GameDB.effects.size():
		var e := VisualEffect.new()
		e.activer_effet(type_effet, VB.clng(x), VB.clng(y), largeur_cible, hauteur_cible, forcer_effet)
		effects.append(e)
		if mode_reseau == RESEAU_HOTE:
			evenements_reseau.append(["fx", type_effet, x, y, largeur_cible, hauteur_cible, forcer_effet])


func spawn_effect(effect_idx: int, px: float, py: float, tw: int = 0, th: int = 0) -> void:
	activer_effet(effect_idx, px, py, tw, th)


## AffDegat.Ajouter_Degat (TypeDegat 0 = damage, 1 = heal, 2 = sale)
func ajouter_degat(x: float, y: float, score, type_degat: int = 0, critique: bool = false) -> void:
	var s: int = VB.clng(float(score))
	if s != 0:
		var txt: String = str(s)
		var taille: int = int(cfg_degats.get("taille_critique" if critique else "taille_normale", 8))
		_ajouter_texte_flottant({
			"x": float(VB.clng(x) + int(cfg_degats.get("decalage_x", 0))) - txt.length() * taille / 2.0,
			"y": float(VB.clng(y) + int(cfg_degats.get("decalage_y", -6))),
			"text": txt, "color_type": type_degat, "critical": critique, "life": 0,
		})


## AffDegat.Ajouter_Texte
func ajouter_texte(x: float, y: float, texte: String) -> void:
	var taille: int = int(cfg_degats.get("taille_normale", 8))
	_ajouter_texte_flottant({
		"x": float(VB.clng(x) + int(cfg_degats.get("decalage_x", 0)) + 4) - texte.length() * taille / 2.0,
		"y": float(VB.clng(y) + int(cfg_degats.get("decalage_y", -6)) - 10),
		"text": texte, "color_type": 0, "critical": false, "life": 0,
	})


func _ajouter_texte_flottant(d: Dictionary) -> void:
	floating_texts.append(d)
	if mode_reseau == RESEAU_HOTE:
		evenements_reseau.append(["txt", d.duplicate()])


func spawn_floating_text(px: float, py: float, txt: String, critical: bool = false, color_type: int = 0) -> void:
	if txt.is_valid_float():
		ajouter_degat(px, py, float(txt), color_type, critical)
	else:
		ajouter_texte(px, py, txt)


## A player speaks: over their character, and in everybody's console (a
## network game sends log_message to the friends)
func parler(p: VendettaCharacter, texte: String) -> void:
	texte = BullesParole.nettoyer(texte)
	if texte == "" or not (p.id == no_perso or p.joueur == PLAYER_ID or heros_distants.has(p.name)):
		return
	if p.alive:
		p.speech_text = BullesParole.CHAT + texte
		p.speech_time = Time.get_ticks_msec() / 1000.0
	emit_log(BullesParole.CHAT + p.name + BullesParole.CHAT + texte)


## The game is paused: one can still talk. True if someone did
func lire_paroles() -> bool:
	var dites: Array = _commandes.filter(func(cmd: Dictionary) -> bool: return int(cmd["c"]) == C_ENVOYER_COMMENTAIRE)
	for cmd in dites:
		_commandes.erase(cmd)
		var p: VendettaCharacter = _at(characters, int(cmd["i"]))
		if p != null:
			parler(p, str(cmd["v1"]))
	return not dites.is_empty()


## Commentaires.Message
func commentaire_message(no_message: int, perso: VendettaCharacter) -> String:
	if no_message < 0:
		return ""
	var cat: int = no_message
	if perso != null and perso.specific_comment:
		cat = int(perso.specific_comment_idx)
	var arr: Array = GameDB.comments.get(cat, [])
	var n: int = int(cfg_commentaires_nombre.get(cat, arr.size()))
	var k: int = VB.vint(VB.rnd() * n)
	return BullesParole.BAVARDAGE + str(arr[k]) if k >= 0 and k < arr.size() and str(arr[k]) != "" else ""


## Afficher_Commentaires expiry (real time, BullesParole.duree); it lives in
## the display loop, so nothing expires while comments are hidden
func actualiser_commentaires() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for p in characters:
		if p.speech_text != "" and (cfg_commentaires_afficher or BullesParole.est_chat(p.speech_text)):
			if absf(now - p.speech_time) > BullesParole.duree(p.speech_text):
				p.speech_text = ""


# ================================================================ ModTresors
## Tresor_Creer (returns the 0-based index)
func tresor_creer(x: int, y: int) -> int:
	var t := Treasure.new()
	t.init()
	t.x = x
	t.y = y
	treasures.append(t)
	return treasures.size() - 1


func create_treasure(px: float, py: float) -> Treasure:
	return treasures[tresor_creer(VB.clng(px), VB.clng(py))]


## Tresors_Verifier
func tresors_verifier(indice: int) -> void:
	var t: Treasure = _at(treasures, indice)
	if t == null:
		return
	if t.is_empty():
		tresor_effacer(indice)
	else:
		for i in range(treasures.size()):
			if i != indice:
				var o: Treasure = treasures[i]
				if ai.est_superpose(o.x, o.y, t.x, t.y, AFF_TRESOR_W, AFF_TRESOR_H, AFF_TRESOR_W, AFF_TRESOR_H):
					o.set_argent(o.get_argent() + t.get_argent())
					for j in range(GameDB.resources.size()):
						o.set_ressource(j, o.get_ressource(j) + t.get_ressource(j))
					for j in range(t.nombre_objets()):
						o.ajouter_objet(t.get_objet(j))
					tresor_effacer(indice)
					break


## Tresor_Ramasser
func tresor_ramasser(indice: int, perso: VendettaCharacter) -> void:
	var t: Treasure = _at(treasures, indice)
	if t == null:
		return
	t.ramasser_tresor(perso)
	_tresor_detruire(indice)


func pickup_treasure(c: VendettaCharacter, tr: Treasure) -> void:
	tresor_ramasser(treasures.find(tr), c)


## Tresor_Detruire
func _tresor_detruire(indice: int) -> void:
	tresor_effacer(indice)
	for p in characters:
		if p.action == 204:
			if p.target_treasure_id == indice:
				p.arreter()
			elif p.target_treasure_id > indice:
				p.target_treasure_id -= 1


## Tresor_Effacer
func tresor_effacer(indice: int) -> void:
	if indice >= 0 and indice < treasures.size():
		treasures[indice].active = false
		treasures.remove_at(indice)


## Tresor_Generer (For bounds "0 To Rnd*6+1" are evaluated once, as Integer)
func tresor_generer() -> void:
	var nb: int = treasures.size()
	if (VB.rnd() < 1.0 / 60.0 or nb == 0) and nb <= 10:
		var px: float = VB.rnd() * world.width * world.tile_w - AFF_TRESOR_W
		var py: float = VB.rnd() * world.height * world.tile_h - AFF_TRESOR_H
		var i: int = tresor_creer(VB.clng(px), VB.clng(py))
		var t: Treasure = treasures[i]
		if VB.rnd() < 1.0 / 3.0:
			t.set_argent(VB.rnd() * 1000.0)
		var n_res: int = GameDB.resources.size()
		var borne: int = VB.clng(VB.rnd() * 6.0 + 1.0)
		for _j in range(borne + 1):
			if VB.rnd() < 1.0 / 6.0:
				var r: int = VB.clng(VB.rnd() * (n_res - 1))
				t.set_ressource(r, float(VB.clng(VB.rnd() * 20.0 + 1.0)))
		borne = VB.clng(VB.rnd() * 6.0 + 1.0)
		for _j in range(borne + 1):
			var k: int = VB.clng(VB.rnd() * (GameDB.nb_objets_base - 1))
			if not bool(VB.of(k, "secret", false)):
				t.ajouter_objet(k)
		if t.is_empty():
			t.set_argent(VB.rnd() * 10000.0)


# ================================================================ ModDecors
## Decor_Creer
func decor_creer(categorie: int, x: int, y: int, nom: String = "") -> void:
	var d := Decor.new()
	d.init_decor(categorie, x, y, nom, speed_hz)
	decors.append(d)


## Actualiser_Affichage_Decors (only the first expiring decor is removed each tick)
func actualiser_affichage_decors() -> void:
	for d in decors:
		d.changer_etape_animation()
	for i in range(decors.size()):
		var d: Decor = decors[i]
		if d.temporary:
			d.duration -= 1
			if d.duration <= 0:
				d.active = false
				decors.remove_at(i)
				break


# ================================================================ ModCommandes
## Ajouter_Commande
func ajouter_commande(categorie: int, indice: int, var1 = "", var2 = "") -> void:
	var cmd: Dictionary = {"c": categorie, "i": indice, "v1": var1, "v2": var2}
	if mode_reseau == RESEAU_CLIENT:
		commande_reseau.emit(cmd)   # the host runs it, the snapshots show it
		return
	_commandes.append(cmd)


## Host: a client's orders, run at the next tick like the host's own
func ajouter_commandes_reseau(cmds: Array) -> void:
	for cmd in cmds:
		if cmd is Dictionary and cmd.has("c") and cmd.has("i"):
			_commandes.append({"c": int(cmd["c"]), "i": int(cmd["i"]), "v1": cmd.get("v1", ""), "v2": cmd.get("v2", "")})


func _n(v) -> int:
	if v is bool:
		return -1 if v else 0
	if v is String and not v.is_valid_float():
		return 0
	return VB.clng(float(v))


func _f(v) -> float:
	if v is bool:
		return -1.0 if v else 0.0
	if v is String and not v.is_valid_float():
		return 0.0
	return float(v)


func _b(v) -> bool:
	if v is String:
		return v.to_lower() == "true" or (v.is_valid_float() and float(v) != 0.0)
	return bool(v)


## Lire_Commandes. The For bound is read once: commands queued while executing
## are cleared with the others. A failing command (VB runtime error) drops the rest.
func lire_commandes() -> void:
	var n: int = _commandes.size()
	for i in range(n):
		if not _executer_commande(i):
			break
	_commandes.clear()


func _executer_commande(i: int) -> bool:
	var cmd: Dictionary = _commandes[i]
	var idx: int = int(cmd["i"])
	var v1 = cmd["v1"]
	var v2 = cmd["v2"]
	var nxt: Dictionary = _commandes[i + 1] if i + 1 < _commandes.size() else {}
	var c: int = int(cmd["c"])
	if c == C_TUER_PERSO:
		var cible: VendettaCharacter = _at(characters, _n(v1))
		if cible == null:
			return false
		cible.set_vivant(false)
		return true
	if c in [C_ORDONNER_CHARGEZ2, C_CREER_MAISON_TYPE, C_ATTAQUER_TERRAIN_CIBLE,
			C_TROUVER_PERSO_ENNEMI2, C_TROUVER_MAISON_ENNEMI2, C_TROUVER_CHATEAU_ENNEMI2]:
		return true
	var p: VendettaCharacter = _at(characters, idx)
	if p == null:
		return false
	var h_own: VendettaBuilding = _at(houses, idx)
	var f_own: Fief = _at(fiefs, p.fief_id)
	match c:
		C_DEPLACER: p.aller_a(_n(v1), _n(v2))
		C_DEPLACER_SANS_COMMENTAIRE: p.aller_a(_n(v1), _n(v2), true)
		C_CHERCHER_RESSOURCE:
			var r: ResourceNode = _at(resources, _n(v1))
			if r == null:
				return false
			p.aller_ressource(r, _n(v1), AFF_RES_W, AFF_RES_H)
		C_RENTRER_CHATEAU: p.rentrer_chateau(_at(castles, p.fief_id))
		C_CREER_MAISON_COORDONNEES:
			if nxt.is_empty() or h_own == null:
				return false
			# (not in VB) checked again here, whoever sent the order: never on
			# mountains, walls or water
			var bd: Dictionary = VB.bat(_n(nxt["v1"]))
			if not world.constructible(_n(v1), _n(v2), int(bd.get("width", 0)), int(bd.get("height", 0))):
				return false
			h_own.creer(_n(v1), _n(v2), _n(nxt["v1"]), idx)
		C_RENTRER_MAISON: p.rentrer_maison(h_own, _b(v1))
		C_DEFINIR_IA:
			p.is_ai = _b(v1)
			if p.is_ai and p.ia_par_defaut() != "":
				ai.comportement_ia_persos(idx)   # at once: its turn may be seconds away
		C_ATTAQUER_TERRAIN_COORDONNEES:
			if nxt.is_empty():
				return false
			p.attaquer_terrain(_n(v1), _n(v2), _n(nxt["v1"]))
		C_VENDRE_OBJETS_SELECTIONNEES:
			var f: Fief = _at(fiefs, _n(v1))
			if f == null:
				return false
			f.vendre_objets_selectionnees(p)
		C_OBJET_DEPOSER_SOL: p.objet_deposer_sol(_n(v1), _b(v2))
		C_RESSOURCES_DEPOSER_SOL: p.ressources_deposer_sol()
		C_DEFINIR_OBJET_SELECTIONNE, C_OBJET_SELECTIONNE: p.selected_obj_idx = _n(v1)
		C_DEFINIR_CHEF_POSITION:
			p.master_pos_x = _n(v1)
			p.master_pos_y = _n(v2)
		C_DEFINIR_IA_ORDRE: p.ai_order = _n(v1)
		C_DEFINIR_IA_ATTITUDE:
			p.attitude = _n(v1)
			p.ai_order = 0
			ai.comportement_ia_persos(idx)
		C_DEFINIR_COMMENTAIRES: p.set_commentaires(str(v1))
		C_ALLER_VENDRE: p.aller_vendre(_n(v1), _b(v2))
		C_ALLER_MAISON:
			var h: VendettaBuilding = _at(houses, _n(v1))
			if h == null:
				return false
			p.aller_maison(h, _b(v2))
		C_ALLER_CHATEAU:
			var cs: VendettaBuilding = _at(castles, _n(v1))
			if cs == null:
				return false
			p.aller_chateau(cs, _n(v1))
		C_DEFINIR_IA_CIBLE: p.ai_target_id = _n(v1)
		C_ATTAQUER_PERSO: p.attaquer_perso(_n(v1))
		C_ATTAQUER_MAISON: p.attaquer_maison(_n(v1))
		C_ATTAQUER_CHATEAU: p.attaquer_chateau(_n(v1))
		C_ALLER_TRESOR:
			var t: Treasure = _at(treasures, VB.vint(_f(v1)))
			if t == null:
				return false
			p.aller_tresor(t, _n(v1), AFF_TRESOR_W, AFF_TRESOR_H)
		C_ALLER_DONNER: p.aller_donner(_n(v1))
		C_OBJET_DESELECTIONNE: p.clear_selection()
		C_ORDONNER_CHARGEZ:
			if nxt.is_empty():
				return false
			dialogue.ordonner_chargez(idx, _n(v1), _n(v2), _b(nxt["i"]), _b(nxt["v1"]), _b(nxt["v2"]))
		C_ORDONNER_FORMATION: dialogue.ordonner_formation(idx, _b(v1))
		C_RECUPERER_CARAC:
			match _n(v1):
				0: p.recuperer_vie()
				1: p.recuperer_energie()
				2: p.recuperer_magie()
				3: p.recuperer_moral()
		C_OBJET_CREER: p.creer_objet(_n(v1), h_own)
		C_OBJET_ARRETER_FABRICATION:
			p.arreter()
			p.craft_progress = 0.0
		C_OBJET_MAISON_PRENDRE: p.objet_ramasser_maison(_n(v1), h_own, _n(v2))
		C_OBJET_MAISON_DEPOSER: p.objet_deposer_maison(_n(v1), h_own, _b(v2))
		C_OBJET_MAISON_ACHETER:
			var hm: VendettaBuilding = _at(houses, _n(v1))
			if hm == null:
				return false
			p.objet_acheter_maison(_n(v2), hm)
		C_OBJET_CHATEAU_VENDRE: p.objet_vendre_chateau(_n(v1), f_own, _b(v2))
		C_UTILISER_SERVICE:
			var hs: VendettaBuilding = _at(houses, _n(v1))
			if hs == null:
				return false
			hs.service_utiliser(p)
		C_DETRUIRE_MAISON: h_own.demolir(p)
		C_RESSOURCE_MANGER: p.manger_ressources(_n(v1))
		C_RESSOURCES_DEPOSER_MAISON: h_own.transfert_stock_deposer(_f(v1), p, _b(v2))
		C_RESSOURCES_ACHETER_MAISON:
			var ha: VendettaBuilding = _at(houses, _n(v1))
			if ha == null:
				return false
			ha.acheter(_f(v2), p)
		C_RESSOURCES_ACHETER_CHATEAU: f_own.acheter(_n(v1), _f(v2), p)
		C_RESSOURCES_VENDRE_CHATEAU: f_own.vendre(_n(v1), _f(v2), p)
		C_TROUVER_RESSOURCE: ai.ia_trouver_ressource(idx, _n(v1))
		C_TROUVER_PERSO_ENNEMI:
			if nxt.is_empty():
				return false
			ai.ia_trouver_ennemi(idx, _b(v1), _b(v2), _b(nxt["v1"]), _b(nxt["v2"]))
		C_TROUVER_MAISON_ENNEMI:
			if nxt.is_empty():
				return false
			ai.ia_trouver_maison_ennemi(idx, _b(v1), _b(v2), _b(nxt["v1"]), _b(nxt["v2"]))
		C_TROUVER_CHATEAU_ENNEMI:
			if nxt.is_empty():
				return false
			ai.ia_trouver_chateau_ennemi(idx, _b(v1), _b(v2), _b(nxt["v1"]), _b(nxt["v2"]))
		C_TROUVER_TRESOR: ai.ia_trouver_tresor(idx)
		C_RESSOURCE_PRENDRE, C_PRENDRE_RESSOURCE: p.ressources_prendre(_n(v1), _f(v2))
		C_RESSOURCE_LAISSER, C_DEPOSER_RESSOURCE: p.ressources_prendre(_n(v1), _f(v2), false, true)
		C_ARGENT_PRENDRE: p.argent_prendre(_f(v1))
		C_ARGENT_MAISON_PRENDRE: h_own.transfert_argent_prendre(_f(v1), p)
		C_ARGENT_MAISON_LAISSER: h_own.transfert_argent_deposer(_f(v1), p)
		C_RESSOURCE_MAISON_PRENDRE: h_own.transfert_stock_prendre(_f(v1), p)
		C_RESSOURCE_MAISON_LAISSER: h_own.transfert_stock_deposer(_f(v1), p)
		C_APPELER_DE_LAIDE: dialogue.appeler_de_laide(idx)
		C_ARRETER: p.arreter()
		C_OBJET_RANGER, C_OBJET_EQUIPES_RANGER: p.objet_ranger(_n(v1))
		C_OBJET_EQUIPER: p.objet_equiper(_n(v1), _b(v2))
		C_OBJET_EQUIPER_A_DROITE: p.objet_equiper(_n(v1), _b(v2), true)
		C_OBJET_EQUIPES_DETRUIRE: p.objet_equipes_detruire(_n(v1))
		C_OBJET_INVENTAIRE_AJOUTER: p.objet_ajouter_inventaire(_n(v1), true)
		C_OBJET_INVENTAIRE_CHARGER: p._slot_charger_inv(_n(v1), _n(v2))
		C_OBJET_INVENTAIRE_DETRUIRE: p.objet_inventaire_detruire(_n(v1))
		C_OBJET_INVENTAIRE_NOMBRE:
			var s: int = _n(v1)
			if s < 0 or s >= p.inventory.size():
				return false
			p.inventory[s]["count"] = _n(v2)
		C_OBJET_MAISON_AJOUTER: p.objet_deposer_inventaire_maison(_n(v1), h_own)
		C_OBJET_MAISON_CHARGER:
			if _n(v1) < 0 or _n(v1) >= h_own.house_inventory.size():
				return false
			h_own.house_inventory[_n(v1)] = _n(v2)
		C_OBJET_MAISON_DETRUIRE:
			if _n(v1) < 0 or _n(v1) >= h_own.house_inventory.size():
				return false
			h_own.house_inventory[_n(v1)] = -1
		C_RESTAURER_CHATEAU: f_own.restaurer_chateau(_f(v1), p)
		C_EFFET_TEMP_EFFACER: p.effet_temp_effacer(_n(v1))
		C_ENVOYER_COMMENTAIRE:
			parler(p, str(v1))
		C_HOSTILE: combat.perso_hostile(p)
		C_DEVENIR_EMPEREUR: f_own.empereur_changer(idx, true)
		C_ATTAQUER_ALLIES: p.attaquer_allies(true)
		C_AUBERGE_MANGER, C_AUBERGE_ENGAGER, C_CHASSE_CUIR:
			var hb: VendettaBuilding = _at(houses, _n(v1))
			if hb == null:
				return false
			match c:
				C_AUBERGE_MANGER: Auberge.manger(self, p, hb)
				C_AUBERGE_ENGAGER: Auberge.engager(self, p, hb)
				C_CHASSE_CUIR: Chasse.prendre_cuir(self, p, hb, _f(v2))
		C_PRIME: Primes.encaisser(self, p, _n(v1))
		C_MARCHE_VENDRE: MarcheNeutre.vendre(self, p, _n(v1))
		C_MARCHE_ACHETER: MarcheNeutre.acheter(self, p, _n(v1), _f(v2))
		C_MARCHE_OBJET: MarcheNeutre.acheter_objet(self, p, _n(v1))
		C_CONSEIL: Strategie.repondre(self, p, bool(v1))
		C_SERVICE_AUTO: p.auto_service = _b(v1)
		C_RACCOURCI_OBJET: p.obj_hotkeys[_n(v1)] = _n(v2)
		C_RECUPERATION_AUTO:   # v2: on / off, or the threshold
			var barre: int = clampi(_n(v1), 0, 3)
			p.auto_restore[barre] = v2 if v2 is bool else true
			if not v2 is bool:
				p.auto_restore_thresholds[barre] = clampf(_f(v2), 0.0, 1.0)
	return true


# ---- Cmd_* (ModCommandes)
func cmd_perso_deplacer(i: int, x: int, y: int) -> void: ajouter_commande(C_DEPLACER, i, x, y)
func cmd_perso_deplacer_sans_commentaire(i: int, x: int, y: int) -> void: ajouter_commande(C_DEPLACER_SANS_COMMENTAIRE, i, x, y)
func cmd_perso_chercher_ressource(i: int, no_ressource: int) -> void: ajouter_commande(C_CHERCHER_RESSOURCE, i, no_ressource)
func cmd_perso_rentrer_chateau(i: int) -> void: ajouter_commande(C_RENTRER_CHATEAU, i)
func cmd_perso_rentrer_maison(i: int, rentrer: bool) -> void: ajouter_commande(C_RENTRER_MAISON, i, rentrer)
func cmd_perso_attaquer_perso(i: int, cible: int) -> void: ajouter_commande(C_ATTAQUER_PERSO, i, cible)
func cmd_perso_attaquer_maison(i: int, cible: int) -> void: ajouter_commande(C_ATTAQUER_MAISON, i, cible)
func cmd_perso_attaquer_chateau(i: int, cible: int) -> void: ajouter_commande(C_ATTAQUER_CHATEAU, i, cible)
func cmd_perso_aller_tresor(i: int, cible: int) -> void: ajouter_commande(C_ALLER_TRESOR, i, cible)
func cmd_perso_manger_auberge(i: int, maison: int) -> void: ajouter_commande(C_AUBERGE_MANGER, i, maison)
func cmd_perso_engager(i: int, maison: int) -> void: ajouter_commande(C_AUBERGE_ENGAGER, i, maison)
func cmd_perso_prendre_cuir(i: int, maison: int, q: float) -> void: ajouter_commande(C_CHASSE_CUIR, i, maison, q)
func cmd_perso_marche_vendre(i: int, ressource: int) -> void: ajouter_commande(C_MARCHE_VENDRE, i, ressource)
func cmd_perso_marche_acheter(i: int, ressource: int, quantite: float) -> void: ajouter_commande(C_MARCHE_ACHETER, i, ressource, quantite)
func cmd_perso_marche_objet(i: int, place: int) -> void: ajouter_commande(C_MARCHE_OBJET, i, place)
func cmd_perso_conseil(i: int, oui: bool) -> void: ajouter_commande(C_CONSEIL, i, oui)
func cmd_perso_service_auto(i: int, oui: bool) -> void: ajouter_commande(C_SERVICE_AUTO, i, oui)
func cmd_perso_encaisser_prime(i: int, place: int) -> void: ajouter_commande(C_PRIME, i, place)
func cmd_perso_aller_donner(i: int, cible: int) -> void: ajouter_commande(C_ALLER_DONNER, i, cible)
func cmd_perso_aller_vendre(i: int, fief: int, marche: bool) -> void: ajouter_commande(C_ALLER_VENDRE, i, fief, marche)
func cmd_perso_aller_maison(i: int, maison: int, reparer: bool) -> void: ajouter_commande(C_ALLER_MAISON, i, maison, reparer)
func cmd_perso_aller_chateau(i: int, chateau: int) -> void: ajouter_commande(C_ALLER_CHATEAU, i, chateau)
func cmd_perso_definir_ia_cible(i: int, cible: int) -> void: ajouter_commande(C_DEFINIR_IA_CIBLE, i, cible)
func cmd_perso_definir_ia_ordre(i: int, ordre: int) -> void: ajouter_commande(C_DEFINIR_IA_ORDRE, i, ordre)
func cmd_perso_definir_ia_attitude(i: int, attitude: int) -> void: ajouter_commande(C_DEFINIR_IA_ATTITUDE, i, attitude)
func cmd_perso_definir_commentaires(i: int, commentaire: String) -> void: ajouter_commande(C_DEFINIR_COMMENTAIRES, i, commentaire)
func cmd_perso_definir_chef_position(i: int, x: int, y: int) -> void: ajouter_commande(C_DEFINIR_CHEF_POSITION, i, x, y)
func cmd_perso_definir_objet_selectionne(i: int, objet: int) -> void: ajouter_commande(C_DEFINIR_OBJET_SELECTIONNE, i, objet)
func cmd_perso_objet_deselectionne(i: int) -> void: ajouter_commande(C_OBJET_DESELECTIONNE, i)
func cmd_perso_vendre_objets_selectionnees(i: int, fief: int) -> void: ajouter_commande(C_VENDRE_OBJETS_SELECTIONNEES, i, fief)
func cmd_perso_objet_deposer_sol(i: int, objet: int, inventaire: bool) -> void: ajouter_commande(C_OBJET_DEPOSER_SOL, i, objet, inventaire)
func cmd_perso_ressources_deposer_sol(i: int) -> void: ajouter_commande(C_RESSOURCES_DEPOSER_SOL, i)
func cmd_perso_ordonner_formation(i: int, changer: bool) -> void: ajouter_commande(C_ORDONNER_FORMATION, i, changer)
func cmd_perso_recuperer_carac(i: int, carac: int) -> void: ajouter_commande(C_RECUPERER_CARAC, i, carac)
func cmd_perso_creer_objet(i: int, objet: int) -> void: ajouter_commande(C_OBJET_CREER, i, objet)
func cmd_perso_objet_arreter_fabrication(i: int) -> void: ajouter_commande(C_OBJET_ARRETER_FABRICATION, i)
func cmd_perso_objet_maison_prendre(i: int, objet: int, quantite: int) -> void: ajouter_commande(C_OBJET_MAISON_PRENDRE, i, objet, quantite)
func cmd_perso_objet_maison_deposer(i: int, objet: int, inventaire: bool) -> void: ajouter_commande(C_OBJET_MAISON_DEPOSER, i, objet, inventaire)
func cmd_perso_objet_chateau_vendre(i: int, objet: int, inventaire: bool) -> void: ajouter_commande(C_OBJET_CHATEAU_VENDRE, i, objet, inventaire)
func cmd_perso_utiliser_service(i: int, maison: int) -> void: ajouter_commande(C_UTILISER_SERVICE, i, maison)
func cmd_perso_detruire_maison(i: int) -> void: ajouter_commande(C_DETRUIRE_MAISON, i)
func cmd_perso_ressource_manger(i: int, ressource: int) -> void: ajouter_commande(C_RESSOURCE_MANGER, i, ressource)
func cmd_perso_ressources_deposer_maison(i: int, quantite: float, tout: bool = false) -> void: ajouter_commande(C_RESSOURCES_DEPOSER_MAISON, i, quantite, tout)
func cmd_perso_ressources_acheter_maison(i: int, maison: int, quantite: float) -> void: ajouter_commande(C_RESSOURCES_ACHETER_MAISON, i, maison, quantite)
func cmd_perso_ressources_acheter_chateau(i: int, ressource: int, quantite: float) -> void: ajouter_commande(C_RESSOURCES_ACHETER_CHATEAU, i, ressource, quantite)
func cmd_perso_ressources_vendre_chateau(i: int, ressource: int, quantite: float) -> void: ajouter_commande(C_RESSOURCES_VENDRE_CHATEAU, i, ressource, quantite)
func cmd_perso_tuer_perso(i: int, cible: int) -> void: ajouter_commande(C_TUER_PERSO, i, cible)
func cmd_perso_trouver_ressource(i: int, type_ressource: int) -> void: ajouter_commande(C_TROUVER_RESSOURCE, i, type_ressource)
func cmd_perso_trouver_tresor(i: int) -> void: ajouter_commande(C_TROUVER_TRESOR, i)
func cmd_perso_ressource_prendre(i: int, t: int, q: float) -> void: ajouter_commande(C_RESSOURCE_PRENDRE, i, t, q)
func cmd_perso_ressource_laisser(i: int, t: int, q: float) -> void: ajouter_commande(C_RESSOURCE_LAISSER, i, t, q)
func cmd_perso_argent_prendre(i: int, q: float) -> void: ajouter_commande(C_ARGENT_PRENDRE, i, q)
func cmd_perso_argent_maison_prendre(i: int, q: float) -> void: ajouter_commande(C_ARGENT_MAISON_PRENDRE, i, q)
func cmd_perso_argent_maison_laisser(i: int, q: float) -> void: ajouter_commande(C_ARGENT_MAISON_LAISSER, i, q)
func cmd_perso_ressource_maison_prendre(i: int, q: float) -> void: ajouter_commande(C_RESSOURCE_MAISON_PRENDRE, i, q)
func cmd_perso_ressource_maison_laisser(i: int, q: float) -> void: ajouter_commande(C_RESSOURCE_MAISON_LAISSER, i, q)
func cmd_perso_appeler_de_laide(i: int) -> void: ajouter_commande(C_APPELER_DE_LAIDE, i)
func cmd_perso_arreter(i: int) -> void: ajouter_commande(C_ARRETER, i)
func cmd_perso_objet_ranger(i: int, n: int) -> void: ajouter_commande(C_OBJET_RANGER, i, n)
func cmd_perso_objet_equiper(i: int, n: int, inventaire: bool = true) -> void: ajouter_commande(C_OBJET_EQUIPER, i, n, inventaire)
func cmd_perso_objet_equiper_a_droite(i: int, n: int, inventaire: bool = true) -> void: ajouter_commande(C_OBJET_EQUIPER_A_DROITE, i, n, inventaire)
func cmd_perso_objet_selectionne(i: int, n: int) -> void: ajouter_commande(C_OBJET_SELECTIONNE, i, n)
func cmd_perso_restaurer_chateau(i: int, q: float) -> void: ajouter_commande(C_RESTAURER_CHATEAU, i, q)
func cmd_perso_envoyer_commentaire(i: int, message: String) -> void: ajouter_commande(C_ENVOYER_COMMENTAIRE, i, message)
func cmd_perso_hostile(i: int) -> void: ajouter_commande(C_HOSTILE, i)
func cmd_perso_devenir_empereur(i: int) -> void: ajouter_commande(C_DEVENIR_EMPEREUR, i)
func cmd_perso_attaquer_allies(i: int) -> void: ajouter_commande(C_ATTAQUER_ALLIES, i)


func cmd_perso_creer_maison(i: int, x: int, y: int, type_maison: int) -> void:
	ajouter_commande(C_CREER_MAISON_COORDONNEES, i, x, y)
	ajouter_commande(C_CREER_MAISON_TYPE, i, type_maison)


func cmd_perso_definir_ia(i: int, ia: bool) -> void:
	var p: VendettaCharacter = _at(characters, i)
	if p != null and (p.choose_ai or p.ia_par_defaut() != ""):   # VB: only with a chosen IA
		ajouter_commande(C_DEFINIR_IA, i, ia)


func cmd_perso_attaquer_terrain(i: int, x: int, y: int, type_cible: int) -> void:
	ajouter_commande(C_ATTAQUER_TERRAIN_COORDONNEES, i, x, y)
	ajouter_commande(C_ATTAQUER_TERRAIN_CIBLE, i, type_cible)


func cmd_perso_ordonner_chargez(i: int, type_cible: int = -1, indice_cible: int = -1, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	ajouter_commande(C_ORDONNER_CHARGEZ, i, type_cible, indice_cible)
	ajouter_commande(C_ORDONNER_CHARGEZ2, -1 if ctrl else 0, shift, alt)


func cmd_perso_objet_maison_acheter(i: int, magasin: int, objet: int, quantite: int) -> void:
	for _j in range(quantite):
		ajouter_commande(C_OBJET_MAISON_ACHETER, i, magasin, objet)


func cmd_perso_trouver_perso_ennemi(i: int, envoyer: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	ajouter_commande(C_TROUVER_PERSO_ENNEMI, i, envoyer, ctrl)
	ajouter_commande(C_TROUVER_PERSO_ENNEMI2, i, shift, alt)


func cmd_perso_trouver_maison_ennemi(i: int, envoyer: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	ajouter_commande(C_TROUVER_MAISON_ENNEMI, i, envoyer, ctrl)
	ajouter_commande(C_TROUVER_MAISON_ENNEMI2, i, shift, alt)


func cmd_perso_trouver_chateau_ennemi(i: int, envoyer: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	ajouter_commande(C_TROUVER_CHATEAU_ENNEMI, i, envoyer, ctrl)
	ajouter_commande(C_TROUVER_CHATEAU_ENNEMI2, i, shift, alt)


func cmd_perso_prendre_ressource(i: int, t: int, q: float, negatif: bool = false) -> void:
	ajouter_commande(C_DEPOSER_RESSOURCE if negatif else C_PRENDRE_RESSOURCE, i, t, q)


# ================================================================ game tick (MoteurJeu loop body)
## A network client's tick: the host simulates; the client only animates what
## it shows (effects, floating texts, comments, its interface). Buildings and
## decors are not animated here: they come in the snapshots (a temporary decor
## removing itself would shift the list)
func step_visuel() -> void:
	_choisir_musique()
	actualiser_commentaires()
	actualiser_effets_visuel()
	actualiser_effets_interfaces()
	actualiser_degats()
	Brouillard.actualiser(self)
	if interface_joueur(0).actualiser_lent():
		interface_actualiser_lent.emit(0)


func step_tick() -> void:
	_choisir_musique()
	actualiser_commentaires()
	for i in range(nombre_joueurs):
		enregistrement_periodique(characters[nopersos[i]], Time.get_ticks_msec() / 1000.0)
	if paused:
		return
	duree_partie += 1
	lire_commandes()
	ai.comportement_ia()
	ai.comportement_ia_fiefs()
	deplacer_persos()
	if not pieges.is_empty():
		Sorts.actualiser_pieges(self)
	if not chutes.is_empty():
		Sorts.actualiser_chutes(self)
	if not sorts.is_empty():
		Grimoire.actualiser(self)
	if not souffles.is_empty():
		Souffles.actualiser(self)
	temp_vitesse += 1
	if temp_vitesse >= 10:
		temp_vitesse = 0
		actions_persos()
		actions_tresors()
		Repaires.actualiser(self)
		Raids.actualiser(self)
		Tactique.actualiser(self)
		Strategie.actualiser(self)
		Strategie.mener(self)
		Eclaireurs.actualiser(self)
		EvenementsMonde.actualiser(self)
		Saisons.actualiser(self)
	capacities.gestion_utilisation_speciale()
	evenements_lancer("Jouer")
	actualiser_affichage_batiments()
	actualiser_affichage_decors()
	actualiser_effets_visuel()
	actualiser_effets_interfaces()
	actualiser_degats()
	actualiser_temps()
	Brouillard.actualiser(self)
	for i in range(nombre_joueurs):
		_victoire_defaite(i)
		no_perso = nopersos[i]
		actions_automatiques(i)
		if interface_joueur(i).actualiser_lent():
			interface_actualiser_lent.emit(i)
			# ActualiserLent: If Fenetres(3).Visible Then Actualiser_Competences Persos(NoPerso), Maisons(NoPerso)
			var ij: InterfaceJoueur = interface_joueur(i)
			if ij.fenetres_visibles[3]:
				ij.actualiser_competences(characters[no_perso], houses[no_perso] if no_perso < houses.size() else null)
	_signaler_fin()


## Music choice made every frame of the VB loop
func _choisir_musique() -> void:
	var p: VendettaCharacter = _at(characters, no_perso)
	if p == null:
		return
	var fin: bool = victory or defeat
	if p.is_in_combat():
		jouer_musique(7 if p.action == 302 else 3, fin)
	elif not p.alive:
		jouer_musique(4, fin)
	elif p.emperor:
		jouer_musique(8, true)
	else:
		jouer_musique(2, true)


func _victoire_defaite(i: int) -> void:
	var pi: VendettaCharacter = characters[nopersos[i]]
	if victory_standard:
		victoire[i] = true
		for j in range(fiefs.size()):
			if fiefs[j].team_id != pi.team_id and not fiefs[j].repaire:
				var cj: VendettaBuilding = _at(castles, j)
				if (cj != null and cj.is_visible()) or fiefs[j].dead_count < fiefs[j].citizen_count:
					victoire[i] = false
					break
	if victoire[i]:
		if i == 0:
			jouer_musique(5, false)
	elif defeat_standard:
		defaite[i] = true
		var f: int = pi.fief_id
		var cs: VendettaBuilding = _at(castles, f)
		var fi: Fief = _at(fiefs, f)
		if (cs != null and cs.is_visible()) or (fi != null and fi.dead_count < fi.citizen_count):
			defaite[i] = false
		if defaite[i] and i == 0:
			jouer_musique(6, false)


## Godot-side notification of the victory / defeat banner (rising edge only)
func _signaler_fin() -> void:
	if victory and not _victoire_signalee:
		_victoire_signalee = true
		game_ended.emit(true)
	elif defeat and not victory and not _defaite_signalee:
		_defaite_signalee = true
		game_ended.emit(false)


func trigger_victory() -> void:
	definir_victoire(true)
	_signaler_fin()


func trigger_defeat(_reason: String = "") -> void:
	definir_defaite(true)
	_signaler_fin()


## Evenements_Charger: the .scr script beside the scenario, if any
func evenements_charger(chemin_snr: String) -> void:
	evenements = null
	var chemin: String = chemin_snr.get_basename() + ".scr"
	if not FileAccess.file_exists(chemin):
		return
	var fa := FileAccess.open(chemin, FileAccess.READ)
	if fa == null:
		return
	var octets: PackedByteArray = fa.get_buffer(fa.get_length())
	var texte: String
	if _utf8_valide(octets):
		texte = octets.get_string_from_utf8()
	else:
		texte = ""  # original ANSI (Latin-1) file
		for b in octets:
			texte += String.chr(b)
	evenements = VBScriptEngine.compiler(texte)
	if evenements.parse_error != "":
		push_warning("%s : %s" % [chemin, evenements.parse_error])


static func _utf8_valide(o: PackedByteArray) -> bool:
	var i: int = 0
	var n: int = o.size()
	while i < n:
		var c: int = o[i]
		var suite: int = 0
		if c < 0x80:
			suite = 0
		elif c >= 0xC2 and c <= 0xDF:
			suite = 1
		elif c >= 0xE0 and c <= 0xEF:
			suite = 2
		elif c >= 0xF0 and c <= 0xF4:
			suite = 3
		else:
			return false
		if i + suite >= n and suite > 0:
			return false
		for k in range(1, suite + 1):
			if (o[i + k] & 0xC0) != 0x80:
				return false
		i += suite + 1
	return true


## Evenements_Lancer: Reset + AddCode + Run of the scenario script with the
## game objects. A script error stops that run (the VB program would stop
## with a run-time error; here the game goes on and the error is logged).
func evenements_lancer(commande: String) -> void:
	if evenements == null:
		return
	if _hote_script == null:
		_hote_script = ScriptHost.new(self)
	_hote_script.moteur = evenements
	if not evenements.executer(commande, _hote_script):
		var msg: String = "Evenements %s : %s" % [commande, evenements.erreur_execution]
		if msg != _derniere_erreur_script:
			_derniere_erreur_script = msg
			push_warning(msg)


## Interface(i) of local player i (created with the game, like VB's Init)
func interface_joueur(i: int = 0) -> InterfaceJoueur:
	while interfaces.size() <= i:
		var itf := InterfaceJoueur.new(self)
		itf.no_joueur = interfaces.size()
		interfaces.append(itf)
	return interfaces[i]


## Actualiser_Effets_Interfaces
func actualiser_effets_interfaces() -> void:
	for itf in interfaces:
		itf.actualiser_effets_visuels()


## Jeu.Definir_Victoire (Let)
func definir_victoire(v: bool) -> void:
	if not victoire[0] and v:
		jouer_musique(5, false)
	victoire[0] = v


## Jeu.Definir_Defaite (Let)
func definir_defaite(v: bool) -> void:
	if not defaite[0] and v:
		jouer_musique(6, false)
	defaite[0] = v


## Jeu.Definir_Chrono: "m:ss" + "s" past a minute, else "ss" + "s"
func definir_chrono() -> String:
	var duree: int = int(floor(float(chrono) / float(maxi(1, speed_hz))))
	if duree >= 60:
		var mn: int = duree / 60
		return "%d:%02ds" % [mn, duree - mn * 60]
	return "%02ds" % duree


## Not in VB: steps of path search left in this tick. Many units sent across
## the map at once froze a frame; past the budget the others (never a player's
## hero) search theirs on the next tick. Unlimited outside deplacer_persos.
const ETAPES_CHEMIN_PAR_TOUR: int = 400
const ETAPES_CHEMIN_ILLIMITEES: int = 1 << 60
var etapes_chemin_restantes: int = ETAPES_CHEMIN_ILLIMITEES


## Deplacer_Persos
func deplacer_persos() -> void:
	etapes_chemin_restantes = ETAPES_CHEMIN_PAR_TOUR
	world.preparer_vitesses()
	type_pecherie = int(GameDB.building_id_map.get(Peche.PECHERIE, -2))
	var n: int = characters.size()
	var roches: Passages = world.passages()
	var murs: Array = Grimoire.murs(self) if not sorts.is_empty() else []
	for i in range(n):
		var p: VendettaCharacter = characters[i]
		no_commentaire = -1
		if p.envol_fin > duree_partie:
			Sorts.en_l_air(self, p)
			continue
		if p.bonus_berserk > 0:
			if p.alive:
				ai.ia_comportement_berserk(i)
		p.recuperation_rapide()
		# _at, written out: this runs for everybody at every tick
		var k: int = p.target_char_id
		var pc: VendettaCharacter = characters[k] if k >= 0 and k < characters.size() else null
		k = p.target_house_id
		var mh: VendettaBuilding = houses[k] if k >= 0 and k < houses.size() else null
		k = p.target_castle_id
		var ch: VendettaBuilding = castles[k] if k >= 0 and k < castles.size() else null
		var de := Vector2(p.x, p.y)
		p.deplacement1(pc, mh, ch)
		p.deplacement2(pc, mh, ch)
		if not murs.is_empty():
			Grimoire.buter(p, de, murs)
		if roches != null and (duree_partie + i) % 10 == 0:
			roches.deloger(p)
		if not p.moving:
			p.travailler(_at(resources, p.target_resource_id), mh, ch, _at(fiefs, p.fief_id))
		if no_commentaire >= 0:
			if VB.rnd() > 0.99 or i == no_perso:
				p.set_commentaires(commentaire_message(no_commentaire, p))
	etapes_chemin_restantes = ETAPES_CHEMIN_ILLIMITEES


## Actions_Persos
func actions_persos() -> void:
	var n: int = characters.size()
	for j in range(n):
		var p: VendettaCharacter = characters[j]
		p.recuperation_lente(_at(houses, p.id), _at(fiefs, p.fief_id))


## Actions_Tresors
func actions_tresors() -> void:
	if confrontation:
		tresor_generer()


## Actualiser_Affichage_Batiments
func actualiser_affichage_batiments() -> void:
	for h in houses:
		if h.is_visible():
			h.step_animation()


## Actualiser_Effets_Visuel (+ the house fire of Afficher_Effets_Visuel)
func actualiser_effets_visuel() -> void:
	var feu: int = int(GameDB.global_effects.get("house_fire", -1))
	for i in range(houses.size()):
		while effets_maisons.size() <= i:
			effets_maisons.append(VisualEffect.new())
		var h: VendettaBuilding = houses[i]
		if h.hp < h.max_hp and feu >= 0 and Saisons.brule(h):
			effets_maisons[i].activer_effet(feu, h.x, h.y, h.width, h.height)
		if effets_maisons[i].active:
			_etape_effet(effets_maisons[i])
	for e in effets_persos:
		if e.active:
			_etape_effet(e)
	for e in effects:
		_etape_effet(e)
	var k: int = effects.size() - 1
	while k >= 0:
		if not effects[k].active:
			effects.remove_at(k)
		k -= 1


func _etape_effet(e: VisualEffect) -> void:
	var avant: int = e.etape_effet()
	e.etape_suivante()
	if e.active and avant != 1 and e.etape_effet() == 1:
		var ed: Dictionary = GameDB.effects[e.indice]
		world_sfx_requested.emit(e.indice, float(e.x), float(e.y), float(ed.get("height", 0)) / 2.0)


## AffDegat.Actualiser_Degats
func actualiser_degats() -> void:
	var i: int = 0
	while i < floating_texts.size():
		var d: Dictionary = floating_texts[i]
		if int(d["life"]) > int(cfg_degats.get("duree_max", 15)):
			floating_texts.remove_at(i)
		else:
			d["life"] = int(d["life"]) + 1
			d["x"] = float(d["x"]) + int(cfg_degats.get("deplacement_x", 0))
			d["y"] = float(d["y"]) + int(cfg_degats.get("deplacement_y", -1))
			i += 1


## AffTemps.Actualiser (Minutes Mod 60 rounds Minutes to an integer first)
func actualiser_temps() -> void:
	minutes = VB.csng(minutes + float(cfg_temps.get("vitesse", 0.08)))
	if minutes > 60.0:
		actualiser_temps_courant()  # before the hour changes, as in VB
		heures += VB.vint(minutes / 60.0)
		minutes = float(VB.clng(minutes) % 60)
		heures = heures % 24


## AffTemps.Actualiser_Temps: the period whose start hours surround Heures
## (bounds included, so hour 3 is still the first one)
func actualiser_temps_courant() -> void:
	var liste: Array = cfg_temps.get("temps", [])
	temp_en_cours = -1
	for i in range(liste.size() - 1):
		if heures >= int(liste[i]["debut"]) and heures <= int(liste[i + 1]["debut"]):
			temp_en_cours = i
			break
	if temp_en_cours == -1:
		temp_en_cours = liste.size() - 1


## ClsInterface.Actions_Automatiques
func actions_automatiques(j: int) -> void:
	var p: VendettaCharacter = characters[nopersos[j]]
	var maison: VendettaBuilding = _at(houses, p.target_house_id)
	if p.alive:
		if p.auto_restore[0] and p.get_vie() < p.get_max_vie() * p.auto_restore_thresholds[0]:
			cmd_perso_recuperer_carac(p.id, 0)
		if p.auto_restore[1] and p.get_energie() < p.get_max_energie() * p.auto_restore_thresholds[1]:
			cmd_perso_recuperer_carac(p.id, 1)
		if p.auto_restore[2] and p.get_magie() < p.get_max_magie() * p.auto_restore_thresholds[2]:
			cmd_perso_recuperer_carac(p.id, 2)
		if p.auto_restore[3] and p.get_moral() < p.get_max_moral() * p.auto_restore_thresholds[3]:
			cmd_perso_recuperer_carac(p.id, 3)
	var file: Array[int] = houses[p.id].craft_queue
	if p.in_own_house:
		if p.is_inactif() and file.size() > 0:
			if p.peut_construire_objet(file[0], maison):
				cmd_perso_creer_objet(p.id, file[0])
			file.remove_at(0)
	else:
		file.clear()
	if p.auto_service and (p.in_other_house or p.in_own_house) and maison != null and maison.service_type != 0:
		if maison.service_utilisable(p):
			cmd_perso_utiliser_service(p.id, maison.id)


# ================================================================ ModSavPerso / end of MoteurJeu
## A hero file is written only for heroes that have one (VB always plays one).
func _est_heros(p: VendettaCharacter) -> bool:
	return p.joueur == PLAYER_ID and SaveManager.has_character(p.name)


## Enregistrement_Periodique (real time, never in confrontation)
func enregistrement_periodique(p: VendettaCharacter, temps: float) -> void:
	if cfg_sav_periodique and not confrontation:
		if absf(temps - _heure_derniere_sauvegarde) > cfg_periode_sav:
			if _est_heros(p):
				SaveManager.save_character_progress(p.to_persistent_dict())
			_heure_derniere_sauvegarde = temps


## ModSAVMonde.Enregistrer_Sauvegarde_Monde: the world, Capture_Texte and,
## with SavImageEnQuittant, Capture_Ecran (the screen given by the caller)
func enregistrer_sauvegarde_monde(nom: String, ecran: Image = null) -> bool:
	return SaveManager.save_world(nom, to_save_dict(), capture_texte(), ecran if cfg_sav_image_en_quittant else null)


## ModSAVMonde.Capture_Texte
func capture_texte() -> String:
	var i: Dictionary = cfg_sav_infos
	var d: Dictionary = Time.get_datetime_dict_from_system()
	var p: VendettaCharacter = _at(characters, no_perso)
	var f: Fief = _at(fiefs, p.fief_id) if p != null else null
	var l: PackedStringArray = []
	l.append("%s%02d/%02d/%04d%s%02d:%02d" % [i.get("InfoDate", ""), d.day, d.month, d.year, i.get("InfoHeure", ""), d.hour, d.minute])
	l.append("")
	l.append("%s%d * %d" % [i.get("InfoDimensions", ""), world.width, world.height])
	l.append("")
	l.append(str(i.get("InfoJoueur", "")) + (p.name if p != null else ""))
	l.append(str(i.get("InfoJoueursMax", "")) + (str(f.citizen_count) if f != null else ""))
	l.append(str(i.get("InfoPeuple", "")) + (str(p.fief_id + 1) if p != null else ""))
	l.append(str(i.get("InfoEpoque", "")) + (str(VB.dget(GameDB.fief_ages, f.age, {}).get("name", "")) if f != null else ""))
	l.append("%s%d" % [i.get("InfoFiefs", ""), fiefs.filter(func(x: Fief) -> bool: return not x.repaire).size()])
	l.append("%s%d" % [i.get("InfoPersonnages", ""), characters.size()])
	return "\r\n".join(l) + "\r\n"


## End of FrmMoteur2D.MoteurJeu: heroes (after 10 s of play), interfaces,
## then the automatic world save when quitting a game still in progress.
func fin_partie(sauver_monde: bool = cfg_sav_monde_en_quittant, ecran: Image = null) -> void:
	if elapsed_seconds > 10.0:
		for p in characters:
			if _est_heros(p):
				SaveManager.save_character_progress(p.to_persistent_dict())
	for i in range(nombre_joueurs):
		var pj: VendettaCharacter = characters[nopersos[i]]
		if _est_heros(pj):
			SaveManager.save_character(pj.to_interface_dict(), pj.name)
	if sauver_monde and not (victory or defeat) and not campagne:
		enregistrer_sauvegarde_monde(cfg_sav_monde_nom, ecran)
	stastistiques.fin_partie(self)
	stastistiques.document(self)
	DocumentsStastistiques.afficher_au_retour = DocumentsStastistiques.afficher_stastistiques_en_quittant()


# ================================================================ ModGenererMonde
## Tirer_Monstre_Aleatoire
func tirer_monstre_aleatoire(numero_perso: int, peuple: int, grade: int = -1, sans_equipement: bool = false) -> void:
	var race: int = 0
	var fichier_ia: String = ""
	var ppl: Dictionary = VB.dget(GameDB.peoples, peuple, {})
	var monstres: Array = ppl.get("monsters", [])
	if monstres.size() > 0:
		if grade == -1:
			for m in monstres:
				if VB.rnd() < float(m["chance"]):
					race = int(m["race_idx"])
					fichier_ia = str(m["ia_file"])
					break
			if race == 0:
				race = int(monstres[monstres.size() - 1]["race_idx"])
				fichier_ia = str(monstres[monstres.size() - 1]["ia_file"])
		else:
			race = int(monstres[grade]["race_idx"])
			fichier_ia = str(monstres[grade]["ia_file"])
	else:
		if VB.rnd() < GameDB.chance_random_race:
			var temp: int = VB.vint(VB.rnd() * GameDB.playable_race_indices.size())
			for i in range(1, GameDB.races.size()):
				if bool(GameDB.races[i].get("playable", false)):
					temp -= 1
					if temp <= 0:
						race = i
						break
		else:
			race = 0
	var p: VendettaCharacter = characters[numero_perso]
	p.changer_race_personnage(race, sans_equipement)
	if fichier_ia != "":
		p.ai_file = fichier_ia
		p.choose_ai = true


func apply_people_monster(ch: VendettaCharacter, people_idx: int, grade: int = -1) -> void:
	tirer_monstre_aleatoire(ch.id, people_idx, grade)


## Placer_Chateaux
func placer_chateaux(position_aleatoire: bool = true) -> void:
	if position_aleatoire:
		var placement := _PlaceObject.new()
		placement.set_board_size(world.height - 9, world.width - 9)
		if fiefs.size() - 1 > 0:
			placement.set_number_of_object(fiefs.size())
		placement.calculate_objects_place()
		var k: int = 0
		for pt in placement.calculated:
			if k >= castles.size():
				break
			castles[k].x = VB.clng(VB.vint(world.tile_w / 2.0 - VB.rnd() * world.tile_w) + pt.y * world.tile_w)
			castles[k].y = VB.clng(VB.vint(world.tile_h / 2.0 - VB.rnd() * world.tile_h) + pt.x * world.tile_h)
			k += 1
	for i in range(castles.size()):
		var c: VendettaBuilding = castles[i]
		var ppl: Dictionary = VB.dget(GameDB.peoples, fiefs[i].people_idx, {})
		c.is_castle = true
		c.id = i
		c.numero = 0
		c.fief_id = i
		c.max_hp = int(ppl.get("castle_max_hp", 0))
		c.width = int(ppl.get("castle_w", 0))
		c.height = int(ppl.get("castle_h", 0))
		c.entry_x = int(ppl.get("castle_entry_x", 0))
		c.entry_y = int(ppl.get("castle_entry_y", 0))
		for j in range(fiefs[i].age + 1):
			c.max_hp += int(VB.dget(GameDB.fief_ages, j, {}).get("castle_hp_bonus", 0))
		c.set_vie(float(c.max_hp))


func place_castles_procedurally(_start_idx: int = 0) -> void:
	placer_chateaux(true)


## Placer_Ressources
func placer_ressources() -> void:
	if WorldMap.BIOMES_COHERENTS and GameDB.terrain_resources.size() >= AFFINITE_RESSOURCES.size():
		_placer_ressources_par_biome()
		return
	for r in resources:
		var v: Vector2i = find_free_resource_spot()
		r.x = v.x
		r.y = v.y
		r.set_random_type()


# ---- Resources where they belong (not in the VB game) ----------------------
# VB drops every resource anywhere. Each one still draws its type at random
# (so the amounts stay the same), then takes, among a few free spots, the one
# its type likes best: trees in woods, ore by the mountains, sulphur in the
# desert. A deposit never runs out, so two of a kind side by side are no use:
# they keep apart, as far as the size of the map and their number allow.
# Per terrain resource (Parametres_RessourcesTerrains order):
#   [plain, herbs, dirt, desert, snow, by a mountain, by water]
const AFFINITE_RESSOURCES: Array = [
	[0.5, 1.0, 0.2, 0.0, 0.1, 0.0, 0.5],   # medicinal herbs
	[1.0, 0.6, 0.3, 0.0, 0.0, 0.0, 0.2],   # apple tree
	[1.0, 0.8, 0.4, 0.05, 0.3, 0.0, 0.1],  # tree: woods
	[0.2, 0.1, 0.8, 0.4, 0.4, 1.0, 0.0],   # stone
	[0.1, 0.0, 0.7, 0.3, 0.3, 1.2, 0.0],   # iron
	[0.05, 0.0, 0.3, 0.1, 0.9, 1.2, 0.0],  # crystal
	[0.05, 0.0, 0.5, 0.8, 0.2, 1.0, 0.0],  # gold
	[0.05, 0.0, 0.6, 1.0, 0.0, 0.5, 0.0],  # sulphur
]
const AFFINITE_FORET: Array[float] = [0.0, -2.0, 1.4, -0.5, -0.5, -0.5, -0.5, -0.5]   # in a wood or by it: apples elsewhere, wood there
const COLONNE_TERRAIN: Dictionary = {WorldMap.T_PLAINE: 0, WorldMap.T_HERBES: 1, WorldMap.T_TERRE: 2, WorldMap.T_DESERT: 3, WorldMap.T_NEIGE: 4}
const ESSAIS_PAR_RESSOURCE: int = 40
const ECART_VOULU: float = 0.7         # x the spacing of a type spread evenly over the map
const ECART_MIN: float = 0.4           # under it, only when nothing else is free
const ECART_MAX: float = 600.0         # px: further apart brings nothing more
const POIDS_ECART: float = 1.5         # against the affinities above
const DISTANCE_PROCHE: int = 4         # cells: "by a mountain", "by water"
const HASARD_RESSOURCE: float = 0.35   # so not every tree is in the same wood


func _placer_ressources_par_biome() -> void:
	for r in resources:
		r.x = -10000  # not placed yet: no obstacle to the others
		r.y = -10000
		r.set_random_type()
	_placer_par_affinite(resources)


## The deposits in the sight of a lair's guards go elsewhere (a lair has just
## appeared). The schools of fish stay where they are.
func ecarter_ressources() -> void:
	if GameDB.terrain_resources.size() < AFFINITE_RESSOURCES.size():
		return
	var chassees: Array[ResourceNode] = []
	for k in range(resources.size()):
		var r: ResourceNode = resources[k]
		if r.appearance == Peche.BANC or Repaires.distance_repaire(self, r.x, r.y) >= Repaires.DISTANCE_RESSOURCES:
			continue
		chassees.append(r)
		r.x = -10000
		r.y = -10000
		for p in characters:   # who was going there looks for another one
			if p.target_resource_id == k and p.action in [VendettaCharacter.ACTION_GATHER, VendettaCharacter.ACTION_GO_GATHER]:
				p.arreter()
	if not chassees.is_empty():
		_placer_par_affinite(chassees)


## A place for each of `liste`, whose types are known; the others do not move
func _placer_par_affinite(liste: Array[ResourceNode]) -> void:
	var d_mont: PackedByteArray = world.distance_terrain([WorldMap.T_MONTAGNE], DISTANCE_PROCHE)
	var d_eau: PackedByteArray = world.distance_terrain([WorldMap.T_EAU], DISTANCE_PROCHE)
	var lw: float = world.width * world.tile_w - AFF_RES_W
	var lh: float = world.height * world.tile_h - AFF_RES_H
	var poses: Dictionary = {}  # type -> Array[Vector2]
	for r in resources:
		if r.x >= 0:
			poses.get_or_add(r.appearance, []).append(Vector2(r.x, r.y))
	var reguliere: float = sqrt(lw * lh * AFFINITE_RESSOURCES.size() / maxf(1.0, resources.size()))
	var ecart: float = minf(reguliere * ECART_VOULU, ECART_MAX)
	var ecart_min: float = ecart * ECART_MIN / ECART_VOULU
	var bois: bool = Foret.existent(world)
	for r in liste:
		var type_r: int = clampi(r.appearance, 0, AFFINITE_RESSOURCES.size() - 1)
		var aff: Array = AFFINITE_RESSOURCES[type_r]
		var memes: Array = poses.get(type_r, [])
		var meilleur := Vector2i(-1, -1)
		var meilleur_score: float = -INF
		for _e in range(ESSAIS_PAR_RESSOURCE):
			var x: int = VB.clng(VB.rnd() * lw)
			var y: int = VB.clng(VB.rnd() * lh)
			var cx: int = clampi((x + AFF_RES_W / 2) / world.tile_w, 0, world.width - 1)
			var cy: int = clampi((y + AFF_RES_H / 2) / world.tile_h, 0, world.height - 1)
			var i: int = cy * world.width + cx
			var t: int = world.terrain_type[i]
			if not COLONNE_TERRAIN.has(t):
				continue  # roads
			if not world.iles.is_empty() and Iles.sur(world, Vector2(x + AFF_RES_W / 2.0, y + AFF_RES_H / 2.0)):
				continue
			var score: float = float(aff[COLONNE_TERRAIN[t]])
			if d_mont[i] <= DISTANCE_PROCHE:
				score += float(aff[5])
			if d_eau[i] <= DISTANCE_PROCHE:
				score += float(aff[6])
			if bois and Foret.pres(world, Vector2(x + AFF_RES_W / 2.0, y + AFF_RES_H / 2.0)):
				score += float(AFFINITE_FORET[type_r])
			var proche: float = ecart   # the nearest of its kind
			for q: Vector2 in memes:
				proche = minf(proche, q.distance_to(Vector2(x, y)))
			score += POIDS_ECART * proche / ecart + VB.rnd() * HASARD_RESSOURCE
			if proche < ecart_min:
				score += 10.0 * (proche / ecart_min - 1.0) - 10.0
			var repaire: float = Repaires.distance_repaire(self, x, y)
			if repaire < Repaires.DISTANCE_RESSOURCES:
				score += 30.0 * (repaire / Repaires.DISTANCE_RESSOURCES - 1.0) - 30.0   # worse than a twin
			# the obstacles last: by far the slowest test
			if score > meilleur_score and ai.obstacle(0, x, y, AFF_RES_W, AFF_RES_H) == 0:
				meilleur_score = score
				meilleur = Vector2i(x, y)
		if meilleur.x < 0:
			meilleur = find_free_resource_spot()
		r.x = meilleur.x
		r.y = meilleur.y
		memes.append(Vector2(meilleur))
		poses[type_r] = memes


func find_free_resource_spot() -> Vector2i:
	var lw: float = world.width * world.tile_w - AFF_RES_W
	var lh: float = world.height * world.tile_h - AFF_RES_H
	var x: int = 0
	var y: int = 0
	for _e in range(MAX_ESSAIS_PLACEMENT):
		x = VB.clng(VB.rnd() * lw)
		y = VB.clng(VB.rnd() * lh)
		if characters.is_empty() or ai.obstacle(0, x, y, AFF_RES_W, AFF_RES_H) == 0:
			break
	return Vector2i(x, y)


## Placer_Joueurs
func placer_joueurs() -> void:
	for p in characters:
		var c: VendettaBuilding = castles[p.fief_id]
		p.x = VB.clng(c.x + c.width / 2.0 - p.width / 2.0 + c.entry_x)
		p.y = VB.clng(c.y + c.height / 2.0 - p.height / 2.0 + c.entry_y)
		p.in_own_castle = true
		p.dir_x = int(p.x)
		p.dir_y = int(p.y)


## Perso_Charger_Ressources_Depart
func perso_charger_ressources_depart(p: VendettaCharacter) -> void:
	if indice_mode == MODE_MONDE:
		if not bool(VB.race(p.race_idx).get("start_no_resources", false)):
			var rd: Dictionary = VB.dget(GameDB.starting_resources, ressources_de_depart, {})
			for i in range(GameDB.resources.size()):
				if int(VB.res(i).get("age", 0)) <= fiefs[p.fief_id].age and bool(VB.res(i).get("needed_build", false)):
					p.set_ressource(i, float(rd.get("char_res", 0.0)))
				p.set_argent(float(rd.get("char_gold", 0.0)))


# ================================================================ ClsPlaceObject
class _PlaceObject:
	## Port of ClsPlaceObject.cls. Points are Vector2i(LinePos, ColumnPos).
	var nb_line: int = 0
	var nb_column: int = 0
	var nb_objects: int = 0
	var min_space: int = 0
	var calculated: Array[Vector2i] = []

	func _min_space() -> void:
		min_space = VB.vint((nb_line + nb_column) / (sqrt(float(nb_objects - 2)) + 1.0)) \
			- (VB.vint(nb_objects / sqrt(float(nb_objects))) + 2)

	func set_number_of_object(n: int) -> void:
		nb_objects = n
		if nb_column > 0 and nb_line > 0:
			_min_space()

	func set_board_size(lines: int, columns: int) -> void:
		nb_column = columns
		nb_line = lines
		if nb_objects > 0:
			_min_space()

	func calculate_objects_place() -> void:
		_init_object_place()
		_move_objects()

	func _get_box_size() -> Vector2i:
		var size: int = nb_objects
		var box := Vector2i(nb_line, nb_column)
		while size > 1:
			size = VB.vint(size / 2.0 + 0.5)
			if box.x > box.y:
				box.x = VB.vint(box.x / 2.0)
			else:
				box.y = VB.vint(box.y / 2.0)
		return box

	func _init_object_place() -> void:
		var box: Vector2i = _get_box_size()
		var top: int = 1
		var left: int = 1
		var remaining: int = nb_objects
		calculated.clear()
		while remaining > 0:
			var occupied: bool = false
			for c in calculated:
				if c.x >= top and c.x <= top + box.x and c.y >= left and c.y <= left + box.y:
					occupied = true
					break
			if not occupied:
				remaining -= 1
				var line: int = VB.vint(VB.rnd() * box.x + top)
				var col: int = VB.vint(VB.rnd() * box.y + left)
				calculated.append(Vector2i(line, col))
			if not (left + (2 * box.y - 1) > nb_column):
				left += box.y
			else:
				left = 1
				top += box.x

	func _move_objects() -> void:
		var i: int = 0
		var faux: bool = true
		while i < 10000 and faux:
			faux = false
			for jn in range(calculated.size()):
				var j: Vector2i = calculated[jn]
				var pos: Array[int] = []
				for _k in range(9):
					pos.append(nb_column * nb_line)
				for k in range(-1, 2):
					for l in range(-1, 2):
						var pi: int = (k + 1) * 3 + (l + 1)
						for m in calculated:
							if m.y != j.y or m.x != j.x:
								var tmp: int = absi(j.x + k - m.x) + absi(j.y + l - m.y)
								if tmp < min_space and tmp < pos[pi]:
									pos[pi] = tmp
				if pos[4] < min_space:
					faux = true
					var valeur: int = pos[4]
					var tmp_lig: int = j.x
					var tmp_col: int = j.y
					for k in range(-1, 2):
						for l in range(-1, 2):
							var v: int = pos[(k + 1) * 3 + (l + 1)]
							if v >= valeur and v > 0 and j.x + k > 0 and j.x + k <= nb_line \
									and j.y + l > 0 and j.y + l <= nb_column:
								var tirage: bool = VB.rnd() < 0.5
								if (v == valeur and tirage) or v > valeur:
									valeur = v
									tmp_lig = j.x + k
									tmp_col = j.y + l
					calculated[jn] = Vector2i(tmp_lig, tmp_col)
			i += 1


# ================================================================ ModMain.Commencer
func reset_empty() -> void:
	VB.sim = self
	brouillards.clear()
	fiefs.clear()
	castles.clear()
	houses.clear()
	characters.clear()
	resources.clear()
	treasures.clear()
	decors.clear()
	effects.clear()
	effets_maisons.clear()
	effets_persos.clear()
	floating_texts.clear()
	event_log.clear()
	objectives.clear()
	_commandes.clear()
	duree_partie = 0
	temp_vitesse = 0
	# Jeu.Init
	chrono = 0
	chrono_label = ""
	paused = false
	victory_standard = true
	defeat_standard = true
	confrontation = false
	campagne = false
	# AffTemps.Init
	heures = int(cfg_temps.get("debut", 9))
	minutes = 0.0
	actualiser_temps_courant()
	victoire = [false]
	defaite = [false]
	nopersos = [0]
	no_perso = 0
	nombre_joueurs = 1
	_victoire_signalee = false
	_defaite_signalee = false
	_musique = -1
	evenements = null
	evenement = {}
	pieges = []
	chutes = []
	sorts = []
	souffles = []
	corps = []
	Alliages.synchroniser(self)
	_derniere_erreur_script = ""
	interfaces.clear()
	stats = {"buildings_destroyed": 0}


func _cfg(cfg, key: String, def):
	var v = cfg.get(key) if cfg != null else null
	return def if v == null else v


func _nouveau_perso(i: int) -> VendettaCharacter:
	var p := VendettaCharacter.new()
	characters.append(p)
	effets_persos.append(VisualEffect.new())
	var h := VendettaBuilding.new()
	h.id = i
	h.numero = i
	houses.append(h)
	effets_maisons.append(VisualEffect.new())
	return p


## Commencer, mode NouveauMonde
func setup_custom_world(cfg: Node) -> void:
	reset_empty()
	indice_mode = MODE_MONDE
	_commencer_debut(cfg)
	var fc: Array = _cfg(cfg, "fief_configs", [])
	var n_peuples: int = GameDB.peoples.size()
	for i in range(fc.size()):
		var f := Fief.new()
		fiefs.append(f)
		castles.append(VendettaBuilding.new())
		f.team_id = int(fc[i].get("team_id", i + 1))
		var pp: int = int(fc[i].get("people_idx", 0))
		if pp > n_peuples - 1 or pp < 0:
			f.set_type_peuple(VB.vint(VB.rnd() * n_peuples))
		else:
			f.set_type_peuple(pp)
		f.citizen_count = int(fc[i].get("citizens", 1))
	var total: int = 0
	for f in fiefs:
		total += f.citizen_count
	var j: int = 0
	var k: int = fiefs[0].citizen_count if not fiefs.is_empty() else 0
	for i in range(total):
		if k == 0:
			j += 1
			k = fiefs[j].citizen_count
		k -= 1
		var p: VendettaCharacter = _nouveau_perso(i)
		p.fief_id = j
		p.init(i)
		tirer_monstre_aleatoire(i, fiefs[p.fief_id].people_idx)
	ressources_de_depart = int(_cfg(cfg, "starting_resources_tier", 0))
	var rd: Dictionary = VB.dget(GameDB.starting_resources, ressources_de_depart, {})
	for i in range(fiefs.size()):
		var f: Fief = fiefs[i]
		f.init(i)
		f.age = int(_cfg(cfg, "starting_age", 0))
		for r in range(GameDB.resources.size()):
			if int(VB.res(r).get("age", 0)) <= f.age and not Alliages.hors_echange(r):
				f.set_ressource(r, float(rd.get("castle_res", 0.0)))
	for p in characters:
		perso_charger_ressources_depart(p)
		p.team_id = fiefs[p.fief_id].team_id
	if bool(_cfg(cfg, "use_premade_map", false)):
		_charger_carte(str(_cfg(cfg, "premade_map_name", "")))
		placer_chateaux(false)
		Repaires.creer(self, int(_cfg(cfg, "repaires", 0)))
		ecarter_ressources()
	else:
		world.generate_procedural(int(_cfg(cfg, "world_preset_idx", 0)), true)
		placer_chateaux()
		Massifs.creer(world, castles, world.part_montagnes)
		world.degager_chateaux(castles)
		Chargement.etape(0.82)
		world.build_roads_between_castles(castles, decors)
		world.oublier_eaux()
		Iles.creer(world, int(_cfg(cfg, "repaires", 0)) > 0, castles)
		Chargement.etape(0.85)
		Repaires.creer(self, int(_cfg(cfg, "repaires", 0)))
		placer_ressources()
	Peche.placer(self)
	Chargement.etape(0.86)
	placer_joueurs()
	Chargement.etape(0.88)
	_vitesse_epoque(cfg)
	_commencer_fin(cfg, true, false)
	_moteur_init()
	Repaires.preparer(self)
	EvenementsMonde.preparer(self)
	evenement["brouillard"] = 1 if bool(_cfg(cfg, "brouillard", false)) else 0
	evenement["ia"] = clampi(int(_cfg(cfg, "intelligence", 1)), 0, Strategie.NIVEAUX - 1)
	Iles.deposer_tresors(self)
	evenement["peche"] = 1


## Commencer, mode NouvelleBataille
func setup_battlefield(cfg: Node) -> void:
	reset_empty()
	indice_mode = MODE_BATAILLE
	_commencer_debut(cfg)
	var fc: Array = _cfg(cfg, "fief_configs", [])
	var soldats: Array[int] = []
	for i in range(2):
		soldats.append(int(fc[i].get("citizens", 100)) if i < fc.size() else 100)
	var n_peuples: int = GameDB.peoples.size()
	for i in range(2):
		var f := Fief.new()
		fiefs.append(f)
		f.init(i)
		f.age = int(_cfg(cfg, "starting_age", 0))
		f.set_type_peuple(0)
		f.dead_count = 0
		f.citizen_count = soldats[i]
		f.team_id = i + 1
		var pp: int = int(fc[i].get("people_idx", 0)) if i < fc.size() else 0
		if pp > n_peuples - 1 or pp < 0:
			f.set_type_peuple(VB.vint(VB.rnd() * n_peuples))
		else:
			f.set_type_peuple(pp)
	for i in range(2):
		var c := VendettaBuilding.new()
		c.is_castle = true
		c.id = i
		c.numero = 0
		c.fief_id = i
		c.max_hp = int(VB.dget(GameDB.peoples, fiefs[i].people_idx, {}).get("castle_max_hp", 0))
		c.hp = 0.0
		castles.append(c)
	var n0: int = soldats[0]
	var n1: int = soldats[1]
	var j: int = 0
	var k: int = 0
	for i in range(n0 + n1):
		var p: VendettaCharacter = _nouveau_perso(i)
		p.init(i)
		if i <= n0 - 1:
			p.x = k * p.width + 640
			p.y = j * p.height + 640
			p.fief_id = 0
			p.target_char_id = n0 + i
			while p.target_char_id >= n0 + n1:
				p.target_char_id -= n1
		else:
			p.fief_id = 1
			p.x = k * p.width + 1640
			p.y = j * p.height + 640
			p.target_char_id = i - n0
			while p.target_char_id >= n0:
				p.target_char_id -= n0
		if i != no_perso:
			tirer_monstre_aleatoire(i, fiefs[p.fief_id].people_idx)
		p.action = 300
		p.dir_x = int(p.x)
		p.dir_y = int(p.y)
		p.ai_file = "Bataille.ia"
		p.choose_ai = true
		if i != no_perso:
			p.gestion_tous_niveaux()
			p.ajuster_bonus()
		p.set_attaque(p.get_max_attaque())
		p.set_defense(p.get_max_defense())
		j += 1
		if j % RANGEES == 0:
			j = 0
			k += 1
		p.team_id = fiefs[p.fief_id].team_id
	var mid: int = VB.clng(n0 / 2.0)
	var pn: VendettaCharacter = characters[no_perso]
	var pm: VendettaCharacter = characters[mid]
	pn.x = pm.x
	pn.y = pm.y
	var temp: int = pn.target_char_id
	pn.target_char_id = pm.target_char_id
	pm.x = pn.dir_x
	pm.y = pn.dir_y
	pm.target_char_id = temp
	var equip_on: Array = _cfg(cfg, "battle_equip_enabled", [false, false])
	var equip_list: Array = _cfg(cfg, "battle_objects", [[], []])
	for p in characters:
		if p.target_char_id == no_perso:
			p.target_char_id = mid
		elif p.target_char_id == mid:
			p.target_char_id = no_perso
		if p.fief_id < equip_on.size() and bool(equip_on[p.fief_id]) and p.fief_id < equip_list.size():
			for o in equip_list[p.fief_id]:
				var oi: int = int(o)
				p.objet_ajouter_inventaire(oi, true)
				if float(VB.of(oi, "cost_res_qty", 0.0)) > 0.0:
					p.set_ressource(int(VB.of(oi, "cost_res_idx", 0)), float(GameDB.persos_cfg.get("max_resources", 0)))
	if bool(_cfg(cfg, "use_premade_map", false)):
		_charger_carte(str(_cfg(cfg, "premade_map_name", "")))
	else:
		world.generate_procedural(int(_cfg(cfg, "world_preset_idx", 0)))
	placer_ressources()
	_vitesse_epoque(cfg)
	_commencer_fin(cfg, true, true)
	_moteur_init()


## Commencer, modes Campagnes / ChargerScenario
func setup_scenario(scen_name: String, cfg: Node) -> bool:
	reset_empty()
	indice_mode = MODE_SCENARIO
	_commencer_debut(cfg)
	var chemin: String = GameDB.get_scenario_path(scen_name)
	var ok: bool = ScenarioLoader.load_snr(chemin, self, {})
	if ok:
		evenements_charger(chemin)
		_apres_scenario(cfg)
	return ok


func setup_campaign(camp_name: String, mission_name: String, cfg: Node) -> bool:
	reset_empty()
	indice_mode = MODE_CAMPAGNE
	_commencer_debut(cfg)
	var chemin: String = GameDB.get_campaign_mission_path(camp_name, mission_name)
	var ok: bool = ScenarioLoader.load_snr(chemin, self, {})
	if ok:
		campagne = true
		evenements_charger(chemin)
		_apres_scenario(cfg)
	return ok


func _apres_scenario(cfg) -> void:
	while castles.size() < fiefs.size():
		castles.append(VendettaBuilding.new())
	while houses.size() < characters.size():
		var h := VendettaBuilding.new()
		h.id = houses.size()
		h.numero = h.id
		houses.append(h)
	while effets_maisons.size() < houses.size():
		effets_maisons.append(VisualEffect.new())
	while effets_persos.size() < characters.size():
		effets_persos.append(VisualEffect.new())
	_vitesse_epoque(cfg)
	_commencer_fin(cfg, false, false)
	_moteur_init()


func recount_fief_citizens() -> void:
	for f in fiefs:
		f.citizen_count = 0
	for p in characters:
		if p.fief_id >= 0 and p.fief_id < fiefs.size():
			fiefs[p.fief_id].citizen_count += 1


func apply_hero_override(ch: VendettaCharacter, hd: Dictionary) -> void:
	if not hd.is_empty():
		charger_sauvegarde_perso(hd, ch)


func _commencer_debut(cfg) -> void:
	world.init_size(int(_cfg(cfg, "world_width", 256)), int(_cfg(cfg, "world_height", 256)), int(_cfg(cfg, "world_preset_idx", 0)))
	var n: int = maxi(0, int(_cfg(cfg, "resource_count", 200))) + 1
	for _i in range(n):
		resources.append(ResourceNode.new())
	difficulty = int(_cfg(cfg, "difficulty", 0))


func _vitesse_epoque(cfg) -> void:
	var idx: int = int(_cfg(cfg, "age_speed_idx", GameDB.default_age_speed_idx))
	age_speed_coef = float(VB.dget(GameDB.age_speeds, idx, {}).get("coef", 1.0))


## FrmParam.CmdChargerCarte_Click: Charger_Monde, Charger_Chateaux, Charger_Ressources
func _charger_carte(nom: String) -> void:
	var r: Dictionary = world.load_premade_map(nom)
	var pos: Array = r.get("castle_positions", [])
	for i in range(mini(pos.size(), castles.size())):
		castles[i].x = int(pos[i].x)
		castles[i].y = int(pos[i].y)
	resources.clear()
	if bool(r.get("has_resources_image", false)):
		var spawns: Array = r.get("resource_spawns", [])
		var fixe: int = int(r.get("fixed_resource_count", -1))
		if fixe >= 0:
			for _i in range(fixe):
				resources.append(ResourceNode.new())
		for k in range(spawns.size()):
			var s: Dictionary = spawns[k]
			if fixe >= 0 and k >= fixe:
				break  # VB writes past the array (bounds checks off): those resources never exist
			var rn: ResourceNode = resources[k] if fixe >= 0 else ResourceNode.new()
			rn.x = int(s["x"])
			rn.y = int(s["y"])
			rn.set_terrain_resource_type(int(s["terrain_res_idx"]))
			if fixe < 0:
				resources.append(rn)
	else:
		for _i in range(VB.clng(world.nombre_cases_constructibles() / 300.0) + 1):
			resources.append(ResourceNode.new())
		placer_ressources()


## End of Commencer (after the mode-specific setup)
func _commencer_fin(cfg, monde_ou_bataille: bool, bataille: bool) -> void:
	var fichiers_ia: Array[String] = GameDB.ai_player_list
	for p in characters:
		p.is_ai = not p.is_projectile
		if p.joueur == 0 and not p.choose_ai and bool(VB.race(p.race_idx).get("ia_select", false)):
			if NIVEAU_IA > VB.rnd():
				p.choose_ai = true
				if not fichiers_ia.is_empty():
					p.ai_file = fichiers_ia[mini(VB.vint(VB.rnd() * fichiers_ia.size()), fichiers_ia.size() - 1)]
		p.actualiser_bonus()
	Peche.recruter(self)
	if monde_ou_bataille and not bataille:
		Alliages.recruter(self)
		Chasse.recruter(self)
		Auberge.recruter(self)
		Grimoire.recruter(self)
	_charger_heros(cfg)
	for i in range(nombre_joueurs):
		characters[nopersos[i]].is_ai = false
	if monde_ou_bataille:
		var coef: float = float(_cfg(cfg, "castle_hp_coef", 1.0))
		for c in castles:
			c.max_hp = int(c.max_hp * coef)
			if not bataille:
				c.set_vie(float(c.max_hp))
		var bonus: float = float(_cfg(cfg, "bonus_xp", 0))
		var res_nb: int = int(_cfg(cfg, "resurrection_lives", -1))
		var res_vit: float = float(_cfg(cfg, "resurrection_speed", 1.0))
		for p in characters:
			if p.joueur == 0:
				var temp2: bool = p.gain_experience
				p.gain_experience = true
				p.xp_hp = bonus
				p.xp_energy = bonus
				p.xp_magic = bonus
				p.xp_morale = bonus
				p.xp_attack = bonus * 20.0
				p.xp_defense = bonus * 20.0
				for j in range(p.xp_special_skills.size()):
					p.xp_special_skills[j] = bonus
				for j in range(p.xp_resource_skills.size()):
					p.xp_resource_skills[j] = bonus
				for j in range(mini(p.xp_service_skills.size(), GameDB.services.size() - 1)):
					p.xp_service_skills[j] = bonus
				for j in range(1, p.xp_object_skills.size()):
					p.xp_object_skills[j] = bonus
				p.gestion_tous_niveaux()
				p.actualiser_bonus()
				p.gain_experience = temp2
			p.resurrection_lives = res_nb
			p.resurrection_speed = p.resurrection_speed * res_vit


## Player heroes: each selected save goes to the first AI slot of its team.
func _charger_heros(cfg) -> void:
	var noms: Array = _cfg(cfg, "selected_character_names", [])   # LstPerso.Selected
	var principal: String = str(_cfg(cfg, "selected_character_name", ""))   # FrmParam.LblNom
	var saves: Array[Dictionary] = []
	for nom in noms:
		var d: Dictionary = SaveManager.load_character(str(nom))
		if not d.is_empty():
			saves.append(d)
	# Network game: the friends' heroes join the host's ones
	for hr in _cfg(cfg, "heros_reseau", []):
		if hr is Dictionary and not hr.is_empty():
			saves.append(hr)
	var qh = _cfg(cfg, "quick_hero", {})
	if saves.is_empty() and principal == "" and qh is Dictionary and not qh.is_empty():
		# No FrmParam behind this launch (tests, a scene run directly): a default hero.
		# From the menu nothing is added: with no hero selected VB places none.
		saves.append(qh)
		principal = str(qh.get("name", ""))
	if campagne:
		# Charger_Sauvegarde_Perso FrmParam.LblNom: the hero shown, selected or not
		var dc: Dictionary = SaveManager.load_character(principal) if principal != "" else {}
		if dc.is_empty() and not saves.is_empty():
			dc = saves[0]
		var p0: VendettaCharacter = _at(characters, no_perso)
		if p0 != null and not dc.is_empty():
			p0.joueur = PLAYER_ID
			p0.init_carac()
			charger_sauvegarde_perso(dc, p0)
			charger_sauvegarde_tresor(dc, p0)
			p0.team_id = 1
			p0.fief_id = 0
			p0.control_player = true
			p0.is_player = true
		return
	for d in saves:
		var temp: int = int(d.get("equipe", 0)) + 1
		var sans_place: bool = true
		for j in range(characters.size()):
			var p: VendettaCharacter = characters[j]
			if p.joueur == 0 and p.team_id == temp:
				p.joueur = PLAYER_ID
				p.init_carac()
				charger_sauvegarde_perso(d, p)
				charger_sauvegarde_tresor(d, p)
				p.is_ai = p.choose_ai
				if p.name == principal or principal == "":
					no_perso = j
					nopersos[0] = j
					p.control_player = true
					p.is_player = true
					principal = p.name
				sans_place = false
				break
		if sans_place:
			# MsgBox ... vbCritical, "Erreur" then Quitter: the game does not start
			erreur_commencer = "Il n'y a pas assez de place pour tous vos personnages dans le fief %d." % temp
			return


## ModSavPerso.Charger_Sauvegarde_Perso (data from SaveManager)
func charger_sauvegarde_perso(d: Dictionary, p: VendettaCharacter) -> void:
	p.charger_sauvegarde(d)
	if p.fief_id < 0 or p.fief_id > fiefs.size() - 1:
		p.fief_id = clampi(p.fief_id, 0, maxi(0, fiefs.size() - 1))  # guard: VB reads past Fiefs()


## ModSavPerso.Charger_Sauvegarde_Tresor: race treasures unlocked by the hero
func charger_sauvegarde_tresor(d: Dictionary, p: VendettaCharacter) -> void:
	var liste: Array = VB.race(p.race_idx).get("objects", [])  # Race_Objet: own then common
	var drapeaux: Array = d.get("tresors", [])
	var objets: Array = d.get("treasures", [])
	for i in range(liste.size()):
		var oi: int = int(liste[i])
		var actif: bool = bool(drapeaux[i]) if i < drapeaux.size() else objets.has(oi)
		if actif and p.objet_nombre_type(oi) == 0:
			p.objet_ajouter_inventaire(oi, p.equip_level > 0)
			p.objets_utilisation_automatique()


## FrmMoteur2D.MoteurJeu, after ModMain.Commencer
func _moteur_init() -> void:
	for i in range(nombre_joueurs):
		interface_joueur(i).objectifs_initialiser()
	victoire.resize(nombre_joueurs)
	defaite.resize(nombre_joueurs)
	for i in range(characters.size()):
		perso_finalier(i)
	for p in characters:
		if p.joueur == 0:
			p.changer_race_personnage_equipement()
	for p in characters:
		p.actualiser_bonus()
	for f in fiefs:
		f.marches_actualiser()
	for i in range(nombre_joueurs):
		var pj: VendettaCharacter = characters[nopersos[i]]
		pj.charger_sauvegarde_interface(SaveManager.load_character(pj.name) if pj.name != "" else {})
	ai.ia_init()
	jouer_musique(1)
	for i in range(nombre_joueurs):
		victoire[i] = false
		defaite[i] = false
	stastistiques.init(self)
	evenements_lancer("Commencer")


## ModSavPerso.Perso_Finalier
func perso_finalier(i: int) -> void:
	var p: VendettaCharacter = characters[i]
	if p.joueur == 0:
		p.randomize_appearance()
	if p.choose_ai:
		p.ai_number = ai.charger_ia(p.ai_file)
		if p.ai_number == -1:
			p.choose_ai = false


# ================================================================ players / UI-facing API
## ToucheChangerPersonnage
func cmd_switch_player(prev: bool = false) -> VendettaCharacter:
	var old: VendettaCharacter = get_player()
	if old == null:
		return null
	old.control_player = false
	old.is_player = false
	var n: int = characters.size()
	var i: int = nopersos[0]
	for _k in range(n):
		i = i - 1 if prev else i + 1
		if i < 0:
			i = n - 1
		if i > n - 1:
			i = 0
		if characters[i].joueur == PLAYER_ID:
			break
	nopersos[0] = i
	no_perso = i
	characters[i].control_player = true
	characters[i].is_player = true
	return characters[i]


## Cursor type of MoteurJeu for the mouse at world position (mx, my).
## Returns [TypeCurseur, IndiceCible].
func type_curseur(mx: int, my: int, ctrl: bool = false, armee_selectionnee: bool = false) -> Array:
	var p: VendettaCharacter = get_player()
	var np: int = p.id
	var t: int = 0
	var cible: int = -1
	if p.alive:
		if p.has_selection():
			var donnable: bool = p.selected_res_flag or p.selected_gold > 0 \
				or not bool(VB.of(p.selected_obj_idx, "inseparable", false))
			match ai.obstacle_ami(np, mx, my):
				1:
					if donnable:
						t = 14
						cible = ai.indice_obstacle
				2:
					var h: VendettaBuilding = houses[ai.indice_obstacle]
					if h.is_market and h.built:
						t = 6
						cible = ai.indice_obstacle
					elif donnable:
						t = 14
						cible = ai.indice_obstacle
				3:
					t = 6
					cible = ai.indice_obstacle
				4:
					t = 8
		else:
			t = ai.obstacle(np, mx, my, 0, 0, true)
			cible = ai.indice_obstacle
			if (t == 0 or t == 1 or t == 7 or t == 999) and armee_selectionnee:
				var oa: int = ai.obstacle_ami(np, mx, my)
				if oa == 1 or oa == 2:
					t = 17
					cible = ai.indice_obstacle
			elif t == 999:
				t = 0
		match t:
			4:
				if ctrl and houses[cible].built:
					t = 5
			7:
				if ctrl and houses[cible].hp < houses[cible].max_hp:
					t = 4
			9:
				if ctrl and Faune.est_loup(self, characters[cible]):
					t = 14   # holds out meat to it
	else:
		if p.has_selection():
			t = 0
		else:
			t = ai.obstacle_mort(np, mx, my, 0, 0, true)
			cible = ai.indice_obstacle
	if t != 0 and _cache(t, cible, mx, my):
		return [0, -1]
	return [t, cible]


## What the cursor is on, in the fog: nothing shows there
func _cache(t: int, cible: int, mx: int, my: int) -> bool:
	var b: Brouillard = Brouillard.du_joueur(self)
	if b == null:
		return false
	match t:
		9: return not b.voit_perso(self, characters[cible])
		10, 12: return not b.montre_batiment(self, houses[cible])
		11: return not b.montre_batiment(self, castles[cible])
		13: return not b.voit(mx, my)
		_: return not b.connait(mx, my)


## Left button released on the terrain (no army selected).
func cmd_interact_at(wx: float, wy: float, ctrl_held: bool = false) -> void:
	var p: VendettaCharacter = get_player()
	if p == null:
		return
	var np: int = p.id
	var tc: Array = type_curseur(VB.clng(wx), VB.clng(wy), ctrl_held)
	var t: int = int(tc[0])
	var cible: int = int(tc[1])
	if t == 1:
		cmd_perso_chercher_ressource(np, cible)
		return
	match t:
		0, 16:
			if p.has_selection() and p.alive:
				var mh: VendettaBuilding = _at(houses, p.target_house_id)
				if p.in_own_castle or p.in_other_castle or (p.in_other_house and mh != null and mh.is_market and mh.built):
					cmd_perso_vendre_objets_selectionnees(np, p.target_castle_id)
				elif p.selected_obj_idx >= 0:
					if not bool(VB.of(p.selected_obj_idx, "inseparable", false)):
						if p.in_own_house:
							cmd_perso_objet_maison_deposer(np, p.selected_obj_idx, false)
						else:
							cmd_perso_objet_deposer_sol(np, p.selected_obj_idx, false)
						cmd_perso_definir_objet_selectionne(np, -1)
					else:
						cmd_perso_ressources_deposer_sol(np)
				else:
					cmd_perso_ressources_deposer_sol(np)
			else:
				cmd_perso_deplacer(np, VB.clng(wx - p.width / 2.0), VB.clng(wy - p.height / 2.0))
		4:
			if cible == np:
				cmd_perso_rentrer_maison(np, false)
			else:
				cmd_perso_aller_maison(np, cible, true)
		5: cmd_perso_rentrer_maison(np, true)
		6:
			if p.has_selection():
				var hm: VendettaBuilding = _at(houses, cible)
				if hm != null and hm.is_market and hm.built:
					cmd_perso_aller_vendre(np, cible, true)
				else:
					cmd_perso_aller_vendre(np, p.fief_id, false)
			else:
				cmd_perso_rentrer_chateau(np)
		7: cmd_perso_aller_maison(np, cible, false)
		8:
			if p.has_selection():
				cmd_perso_aller_vendre(np, cible, false)
			else:
				cmd_perso_aller_chateau(np, cible)
		9: cmd_perso_attaquer_perso(np, cible)
		10: cmd_perso_attaquer_maison(np, cible)
		11: cmd_perso_attaquer_chateau(np, cible)
		12: cmd_perso_aller_maison(np, cible, false)
		13: cmd_perso_aller_tresor(np, cible)
		14: cmd_perso_aller_donner(np, cible)


func cmd_use_service_for(p: VendettaCharacter, bldg: VendettaBuilding) -> bool:
	if p == null or bldg == null or not bldg.service_utilisable(p):
		return false
	cmd_perso_utiliser_service(p.id, bldg.id)
	return true


func cmd_attack_allies() -> void:
	var p: VendettaCharacter = get_player()
	if p != null:
		cmd_perso_attaquer_allies(p.id)


# ================================================================ save / load
func to_save_dict() -> Dictionary:
	var p: VendettaCharacter = get_player()
	return {
		"version": 2,
		"duree_partie": duree_partie,
		"age_speed_coef": age_speed_coef,
		"difficulty": difficulty,
		"heures": heures,
		"minutes": minutes,
		"chrono": chrono,
		"chrono_label": chrono_label,
		"victory_standard": victory_standard,
		"defeat_standard": defeat_standard,
		"indice_mode": indice_mode,
		"no_perso": no_perso,
		"player_name": p.name if p != null else "",
		"map_width": world.width,
		"map_height": world.height,
		"world": world.to_dict(),
		"fiefs": fiefs.map(func(f): return f.to_dict()),
		"castles": castles.map(func(c): return c.to_dict()),
		"houses": houses.map(func(h): return h.to_dict()),
		"characters": characters.map(func(c): return c.to_dict()),
		"resources": resources.map(func(r): return r.to_dict()),
		"treasures": treasures.map(func(t): return t.to_dict()),
		"decors": decors.map(func(d): return d.to_dict()),
		"heros_distants": heros_distants.duplicate(),
		"evenement": evenement.duplicate(true),
		"pieges": pieges.duplicate(true),
		"chutes": chutes.duplicate(true),
		"sorts": sorts.duplicate(true),
		"brouillards": Brouillard.sauver(self),
	}


## heros_local: the player hero takes the look from its own file (a network
## client mirroring the host's world must not)
func from_save_dict(d: Dictionary, heros_local: bool = true) -> bool:
	if d.is_empty() or not d.has("world"):
		return false
	reset_empty()
	indice_mode = MODE_SAUVEGARDE
	world.from_dict(d["world"])
	duree_partie = int(d.get("duree_partie", d.get("tick_count", 0)))
	age_speed_coef = float(d.get("age_speed_coef", 1.0))
	difficulty = int(d.get("difficulty", 0))
	heures = int(d.get("heures", int(d.get("day_hour", 9.0))))
	minutes = float(d.get("minutes", 0.0))
	actualiser_temps_courant()
	chrono = int(d.get("chrono", 0))
	chrono_label = str(d.get("chrono_label", ""))
	victory_standard = bool(d.get("victory_standard", true))
	defeat_standard = bool(d.get("defeat_standard", true))
	for fd in d.get("fiefs", []):
		var f := Fief.new(); f.from_dict(fd); fiefs.append(f)
	for cd in d.get("castles", []):
		var c := VendettaBuilding.new(); c.from_dict(cd); castles.append(c)
	for hd in d.get("houses", []):
		var h := VendettaBuilding.new(); h.from_dict(hd); houses.append(h)
		effets_maisons.append(VisualEffect.new())
	for chd in d.get("characters", []):
		var ch := VendettaCharacter.new(); characters.append(ch); ch.from_dict(chd)
		effets_persos.append(VisualEffect.new())
	for rd in d.get("resources", []):
		var r := ResourceNode.new(); r.from_dict(rd); resources.append(r)
	for td in d.get("treasures", []):
		var t := Treasure.new(); t.from_dict(td); treasures.append(t)
	for dd in d.get("decors", []):
		var dc := Decor.new(); dc.from_dict(dd); decors.append(dc)
	no_perso = clampi(int(d.get("no_perso", 0)), 0, maxi(0, characters.size() - 1))
	nopersos = [no_perso]
	for c in characters:
		c.is_player = c.id == no_perso
	heros_distants.assign(d.get("heros_distants", []))
	EvenementsMonde.charger(self, d.get("evenement", {}))
	Sorts.charger(self, d.get("pieges", []), d.get("chutes", []))
	Grimoire.charger(self, d.get("sorts", []))
	souffles = []
	if int(evenement.get("peche", 1)) == 0:
		Peche.placer(self)   # a world saved before there were fish
		evenement["peche"] = 1
	for c in characters:
		if c.id != no_perso and heros_distants.has(c.name):
			c.is_ai = true   # their player is not here (yet)
	# The look changed in the menu since the save
	var pj: VendettaCharacter = _at(characters, no_perso)
	if heros_local and pj != null and pj.name != "":
		pj.appliquer_apparence_sauvegarde(SaveManager.load_character(pj.name))
	for i in range(characters.size()):
		var p: VendettaCharacter = characters[i]
		if p.choose_ai:
			p.ai_number = ai.charger_ia(p.ai_file)
			if p.ai_number == -1:
				p.choose_ai = false
		p.actualiser_bonus()
	for f in fiefs:
		f.marches_actualiser()
	ai.ia_init()
	Brouillard.charger(self, d.get("brouillards", []), not d.get("evenement", {}).has("brouillard"))
	jouer_musique(1)
	stastistiques.init(self)  # MoteurJeu runs Stastistiques.Init for a loaded world too
	return true
