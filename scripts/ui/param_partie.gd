class_name ParamPartie
extends RefCounted
## FrmParam without its controls: the lists, values and handlers of the
## setup window, read from Partie.ini (+ the language Partie.ini) at
## Form_Load and written back at Form_Unload (INI overlay of SaveManager).
## The view (GameSetupPanel) only draws this state and calls the handlers.

# TabStripMonde2 keys (Mode2Joueurs is not ported: no split-screen engine)
const CAMPAGNES: int = 0
const NOUVEAU_MONDE: int = 1
const NOUVELLE_BATAILLE: int = 2
const CHARGER_SCENARIO: int = 3
const CHARGER_MONDE: int = 4
const NOMBRE_ONGLETS: int = 5

const FICHIER: String = "Partie.ini"
const CARACTERES_INTERDITS: Array[String] = ["\\", "/", ":", "*", "?", "\"", "<", ">", "|", "."]

# ------------------------------------------------------------ TabStripMonde
var type_partie: int = NOUVEAU_MONDE
var derniere_partie: int = 1          # DernierePartie (last of tabs 1..4)

# Campagnes
var campagnes: Array[String] = []
var campagne: int = -1
var scenarios_campagne: Array[String] = []
var scenario_campagne: int = -1
var description_campagne: String = ""
var description_scenario_campagne: String = ""

# FrameMonde: generated or chosen map
var option_carte: int = 0             # OptionCarte(0) générer / (1) choisir
var option_carte_choisir_active: bool = true   # OptionCarte(1).Enabled
var cartes: Array[String] = []
var carte: int = -1
var description_carte: String = ""
var tailles: Array[Dictionary] = []   # {nom, largeur, hauteur, ressources, fiefs}
var taille: int = 0
var terrains: Array[String] = []
var terrain: int = 0
var ressources: Array[Dictionary] = []   # {nom, multiplicateur}
var ressource: int = 0
var epoques: Array[String] = []
var epoque: int = 0
var ressources_depart: Array[String] = []
var ressource_depart: int = 0
var vitesses_epoque: Array[String] = []
var vitesse_epoque: int = 0
var choix_repaires: Array[String] = []   # not in VB: monster lairs
var repaires: int = 2
var brouillard: bool = true              # not in VB: fog of war
var choix_intelligence: Array[String] = []   # not in VB: Strategie
var intelligence: int = 1
var difficultes: Array[Dictionary] = []  # {nom, bonus_xp, coef_vie_chateaux}
var difficulte: int = 0
var largeur: Vector3i = Vector3i(128, 1024, 256)     # (min, max, valeur)
var hauteur: Vector3i = Vector3i(128, 1024, 256)
var nombre_arbres: Vector3i = Vector3i(20, 6400, 200)
var resurrections_nombre: Array[Dictionary] = []   # {nom, valeur}
var resurrection_nombre: int = 0
var resurrections_vitesse: Array[Dictionary] = []  # {nom, valeur}
var resurrection_vitesse: int = 0

# FrameFiefs
var fiefs: Vector3i = Vector3i(2, 16, 4)
var fiefs_actif: bool = true           # SliderFiefs.Enabled
var villageois_min: int = 1
var villageois_max: int = 250
var villageois: Array[int] = []        # SliderVillageois(i), i < fiefs.y
var peuples: Array[int] = []           # ComboPeuple(i).ListIndex (last = Aléatoire)
var equipes: Array[int] = []           # ComboEquipe(i).ListIndex (team - 1)
var equilibre: bool = true
var noms_peuples: Array[String] = []   # Peuples_Nom + EtiquetteAleatoire

# FrameArmees
var armees: Array[Dictionary] = []     # {soldats: Vector3i, peuple, equipement, objets: Array[bool]}
var objets_armee: Array[String] = []   # LstObjets (Sorted)

# FrameChargerMonde (scenarios or saved worlds)
var mondes: Array[String] = []
var monde: int = -1
var dernier_scenario: int = 0
var dernier_monde: int = 0
var description_monde: String = ""

# ------------------------------------------------------------ personnages
var persos: Array[String] = []         # LstPerso (hero files)
var selection: Array[bool] = []       # LstPerso.Selected
var indice_perso: int = -1             # LstPerso.ListIndex
var nom: String = ""                   # LblNom: the hero shown (and played)
var perso: VendettaCharacter = VendettaCharacter.new()   # Persos(NoPerso) of FrmParam
var onglet_personnage: int = 0         # TabStripPersonnage: 0 nouveau, 1 charger
var onglet_fiche: int = 0              # 0 apparence, 1 IA, 2 compétences, 3 bestiaire, 4 trésors

var competences_afficher_toutes: bool = false
var competences_tri: int = 2           # MDIFrmMain.TriCompetences
var competences_affichage: int = 0     # MDIFrmMain.AffichageCompetences
var tresors: Array[bool] = []          # LstTalents.Selected
var message_fortune: String = ""       # MsgBox of Actualiser_Talents_Score

# FrameNouveauPersonnage
var races_jouables: Array[int] = []    # LstRaces (race indices)
var race: int = 0                      # LstRaces.ListIndex
var feminin: bool = false              # OptionSexe(1)
var _essais: Dictionary = {}           # Vector2i(race, female) -> VendettaCharacter (essai)
var sexe_impose: bool = false          # LblRestictionSexe.Visible (OptionSexe disabled)
var erreur_nom: String = ""            # LblErreurNom

var _ini: VendettaIni
var _ini_langue: VendettaIni


static func _t(cle: String, defaut: String = "") -> String:
	return GameDB.tr_ui(cle, defaut).replace("&", "")


# ================================================================ Form_Load
func charger() -> void:
	_ini = SaveManager.lire_ini(FICHIER)
	_ini_langue = SaveManager.lire_ini(GameDB.lang_dir + FICHIER)
	var aleatoire: String = _t("EtiquetteAleatoire", "Aléatoire")
	_actualiser_liste_campagnes()
	var dc: int = _ini.get_int("Campagnes", "DerniereCampagne", 0)
	if dc >= 0 and dc < campagnes.size():
		choisir_campagne(dc)
	var ds: int = _ini.get_int("Campagnes", "DernierScenario", 0)
	if ds >= 0 and ds < scenarios_campagne.size():
		choisir_scenario_campagne(ds)
	# Fiefs
	fiefs = Vector3i(_ini.get_int("Fiefs", "MinFiefs", 2), _ini.get_int("Fiefs", "MaxFiefs", 16), 0)
	fiefs.z = clampi(_ini.get_int("Fiefs", "ValFiefs", 4), fiefs.x, fiefs.y)
	villageois_min = _ini.get_int("Fiefs", "MinVillageoisFief", 1)
	villageois_max = _ini.get_int("Fiefs", "MaxVillageoisFief", 250)
	noms_peuples.clear()
	for p in GameDB.peoples:
		noms_peuples.append(str(p.get("name", "")))
	noms_peuples.append(aleatoire)
	villageois.clear()
	peuples.clear()
	equipes.clear()
	for i in range(fiefs.y):
		villageois.append(clampi(_ini.get_int("Fiefs", "ValVillageoisFief%d" % (i + 1), 50), villageois_min, villageois_max))
		var pf: int = _ini.get_int("Fiefs", "PeupleFief%d" % (i + 1), noms_peuples.size())
		peuples.append(pf - 1 if pf <= noms_peuples.size() else noms_peuples.size() - 1)
		equipes.append(clampi(_ini.get_int("Fiefs", "EquipeFief%d" % (i + 1), i + 1) - 1, 0, fiefs.y - 1))
	equilibre = _ini.get_int("Fiefs", "EquilibreFiefs", 1) != 0
	# Monde
	cartes = GameDB.premade_maps.duplicate()
	type_partie = _ini.get_int("Monde", "TypePartie", 1)
	if type_partie < 0 or type_partie >= NOMBRE_ONGLETS:
		type_partie = CAMPAGNES
	dernier_scenario = _ini.get_int("Monde", "DernierScenario", 0)
	dernier_monde = _ini.get_int("Monde", "DernierMonde", 0)
	derniere_partie = _ini.get_int("Monde", "DernierePartie", 1)
	var type_carte: int = _ini.get_int("Monde", "TypeCarte", 1) - 1
	if type_carte == 1 and option_carte_choisir_active and not cartes.is_empty():
		var dcarte: int = _ini.get_int("Monde", "DerniereCarte", 1)
		carte = 0 if dcarte > cartes.size() else maxi(0, dcarte - 1)
		choisir_option_carte(1)
	else:
		choisir_option_carte(0)
	tailles.clear()
	for i in range(_ini.get_int("Monde", "NombreTailles", 0)):
		var dim: String = _ini.get_str("Monde", "Taille%dDimensions" % (i + 1), "256*256")
		tailles.append({"nom": _ini_langue.get_str("Monde", "Taille%dNom" % (i + 1), dim),
			"largeur": int(dim.get_slice("*", 0)), "hauteur": int(dim.get_slice("*", 1)),
			"ressources": _ini.get_int("Monde", "Taille%dRessources" % (i + 1), 200),
			"fiefs": _ini.get_int("Monde", "Taille%dFiefs" % (i + 1), 4)})
	taille = clampi(_ini.get_int("Monde", "TailleChoisie", 1) - 1, 0, maxi(0, tailles.size() - 1))
	terrains.clear()
	for wp in GameDB.world_presets:
		terrains.append(str(wp.get("name", "")))
	terrain = clampi(_ini.get_int("Monde", "TerrainChoisi", 1) - 1, 0, maxi(0, terrains.size() - 1))
	ressources.clear()
	for i in range(_ini.get_int("Monde", "NombreRessources", 0)):
		ressources.append({"nom": _ini_langue.get_str("Monde", "Ressources%dNom" % (i + 1), ""),
			"multiplicateur": _ini.get_float("Monde", "Ressources%dMultiplicateur" % (i + 1), 1.0)})
	# ComboRessources.ListIndex fires ComboRessources_Click -> ComboTaille_Click:
	# with a generated map the fief count becomes the size's count
	ressource = clampi(_ini.get_int("Monde", "RessourceChoisie", 1) - 1, 0, maxi(0, ressources.size() - 1))
	if fiefs_actif and not tailles.is_empty():
		fiefs.z = clampi(int(tailles[taille]["fiefs"]), fiefs.x, fiefs.y)
	epoques.clear()
	for i in range(mini(GameDB.num_official_ages, GameDB.fief_ages.size())):
		epoques.append(str(GameDB.fief_ages[i].get("name", "")))
	epoque = clampi(_ini.get_int("Monde", "EpoqueChoisie", 1) - 1, 0, maxi(0, epoques.size() - 1))
	ressources_depart.clear()
	for sr in GameDB.starting_resources:
		ressources_depart.append(str(sr.get("name", "")))
	ressource_depart = clampi(_ini.get_int("Monde", "RessourcesDepartsChoisie", 1) - 1, 0, maxi(0, ressources_depart.size() - 1))
	vitesses_epoque.clear()
	for sp in GameDB.age_speeds:
		vitesses_epoque.append(str(sp.get("name", "")))
	choix_repaires.clear()
	for i in range(Repaires.QUANTITES.size()):
		choix_repaires.append(_ini_langue.get_str("Monde", "Repaires%dNom" % (i + 1), str(Repaires.QUANTITES[i])))
	repaires = clampi(_ini.get_int("Monde", "RepairesChoisis", 3) - 1, 0, choix_repaires.size() - 1)
	brouillard = _ini.get_int("Monde", "Brouillard", 1) != 0
	choix_intelligence.clear()
	for i in range(Strategie.NIVEAUX):
		choix_intelligence.append(_ini_langue.get_str("Monde", "Intelligence%dNom" % (i + 1), str(i)))
	intelligence = clampi(_ini.get_int("Monde", "IntelligenceChoisie", 2) - 1, 0, Strategie.NIVEAUX - 1)
	vitesse_epoque = clampi(_ini.get_int("Monde", "VitesseEpoqueChoisie", 1) - 1, 0, maxi(0, vitesses_epoque.size() - 1))
	difficultes.clear()
	for i in range(_ini.get_int("Monde", "NombreDifficultes", 0)):
		difficultes.append({"nom": _ini_langue.get_str("Monde", "Difficulte%dNom" % (i + 1), ""),
			"bonus_xp": _ini.get_int("Monde", "Difficulte%dBonusXP" % (i + 1), 0),
			"coef_vie_chateaux": _ini.get_float("Monde", "Difficulte%dCoefVieChateaux" % (i + 1), 1.0)})
	difficulte = clampi(_ini.get_int("Monde", "DifficulteChoisie", 1) - 1, 0, maxi(0, difficultes.size() - 1))
	largeur = _curseur("MinLargeur", "MaxLargeur", "ValLargeur", 256)
	hauteur = _curseur("MinHauteur", "MaxHauteur", "ValHauteur", 256)
	nombre_arbres = _curseur("MinQuantitéRessources", "MaxQuantitéRessources", "ValQuantitéRessources", 200)
	_agrandir_anciens_reglages()
	resurrections_nombre = _liste_resurrections("Resurrections_Nombre")
	resurrection_nombre = clampi(_ini.get_int("Resurrections_Nombre", "ResurrectionChoisie", 1) - 1, 0, maxi(0, resurrections_nombre.size() - 1))
	resurrections_vitesse = _liste_resurrections("Resurrections_Vitesse")
	resurrection_vitesse = clampi(_ini.get_int("Resurrections_Vitesse", "ResurrectionChoisie", 1) - 1, 0, maxi(0, resurrections_vitesse.size() - 1))
	# Armées
	objets_armee = _liste_objets_armee()
	armees.clear()
	for i in range(2):
		var sec: String = "Armée_%d" % (i + 1)
		var s := Vector3i(_ini.get_int(sec, "MinSoldats", 1), _ini.get_int(sec, "MaxSoldats", 300), 0)
		s.z = clampi(_ini.get_int(sec, "ValSoldats", 100), s.x, s.y)
		var pp: int = _ini.get_int(sec, "Peuple", 1)
		var eq: bool = _ini.get_int(sec, "Equipement", 0) == 1
		var sel: Array[bool] = []
		for j in range(objets_armee.size()):
			sel.append(eq and _ini.get_int(sec, "Objet%d" % j, 0) != 0)
		armees.append({"soldats": s, "peuple": pp - 1 if pp <= noms_peuples.size() else noms_peuples.size() - 1,
			"equipement": eq, "objets": sel})
	selectionner_onglet(type_partie)
	# Personnages
	races_jouables.clear()
	var toutes: bool = GameDB.jouer_toutes_races
	for i in range(GameDB.races.size()):
		if not GameDB.races[i].is_empty() and (toutes or bool(GameDB.races[i].get("playable", false))):
			races_jouables.append(i)
	choisir_race(0)
	competences_afficher_toutes = _ini.get_int("Personnages", "CompetencesAfficherToutes", 0) != 0
	competences_tri = clampi(_ini.get_int("Personnages", "CompetencesTri", 2), 0, 2)
	competences_affichage = clampi(_ini.get_int("Personnages", "CompetencesAffichage", 0), 0, 2)
	onglet_fiche = clampi(_ini.get_int("Personnages", "FichiersSelection", 0), 0, 4)
	actualiser_liste_persos()
	if not persos.is_empty():
		for i in range(_ini.get_int("Personnages", "NombrePersonnages", 0)):
			if i < persos.size():
				selection[i] = _ini.get_int("Personnages", "Personnage%d" % i, 0) != 0
		var dp: int = _ini.get_int("Personnages", "DernierPersonnage", 0)
		indice_perso = dp if dp < persos.size() else 0
		selection[indice_perso] = true
		cliquer_perso(indice_perso)
		onglet_personnage = 1
	else:
		onglet_personnage = 0


func _curseur(cle_min: String, cle_max: String, cle_val: String, defaut: int) -> Vector3i:
	var v := Vector3i(_ini.get_int("Monde", cle_min, 0), _ini.get_int("Monde", cle_max, defaut), 0)
	v.z = clampi(_ini.get_int("Monde", cle_val, defaut), v.x, v.y)
	return v


func _liste_resurrections(section: String) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for i in range(_ini.get_int(section, "NombreResurrections", 0)):
		l.append({"nom": _ini_langue.get_str(section, "Resurrection%dNom" % (i + 1), ""),
			"valeur": _ini.get_float(section, "Resurrection%dValeur" % (i + 1), 0.0)})
	return l


## LstObjets: objects neither unique nor free, Sorted
static func _liste_objets_armee() -> Array[String]:
	var l: Array[String] = []
	for o in GameDB.objects:
		if not o.is_empty() and not bool(o.get("unique", false)) and not bool(o.get("epique", false)) and float(o.get("sell_price", 0)) > 0.0:
			l.append(str(o.get("name", "")))
	l.sort_custom(func(a: String, b: String) -> bool: return _cle_tri(a) < _cle_tri(b))
	return l


## ListBox Sorted (locale order: case and accents ignored)
static func _cle_tri(s: String) -> String:
	var t: String = s.to_lower()
	for p in [["àâä", "a"], ["éèêë", "e"], ["îï", "i"], ["ôö", "o"], ["ùûü", "u"], ["ç", "c"]]:
		for c in str(p[0]):
			t = t.replace(c, p[1])
	return t


# ================================================================ Form_Unload
func enregistrer() -> void:
	var w := func(section: String, cle: String, valeur) -> void:
		SaveManager.definir_option_ini(FICHIER, section, cle, str(valeur))
	w.call("Campagnes", "DerniereCampagne", campagne)
	w.call("Campagnes", "DernierScenario", scenario_campagne)
	w.call("Personnages", "FichiersSelection", onglet_fiche)
	w.call("Personnages", "CompetencesAfficherToutes", 1 if competences_afficher_toutes else 0)
	w.call("Personnages", "CompetencesTri", competences_tri)
	w.call("Personnages", "CompetencesAffichage", competences_affichage)
	w.call("Personnages", "NombrePersonnages", persos.size())
	for i in range(persos.size()):
		w.call("Personnages", "Personnage%d" % i, "1" if selection[i] else "0")
	if indice_perso >= 0:
		w.call("Personnages", "DernierPersonnage", indice_perso)
	w.call("Monde", "TypePartie", type_partie)
	w.call("Monde", "TypeCarte", 1 if option_carte == 0 else 2)
	w.call("Monde", "DerniereCarte", carte + 1)
	w.call("Monde", "DernierePartie", derniere_partie)
	w.call("Monde", "DernierScenario", dernier_scenario)
	w.call("Monde", "DernierMonde", dernier_monde)
	w.call("Monde", "TailleChoisie", taille + 1)
	w.call("Monde", "TerrainChoisi", terrain + 1)
	w.call("Monde", "RessourceChoisie", ressource + 1)
	w.call("Monde", "EpoqueChoisie", epoque + 1)
	w.call("Monde", "RessourcesDepartsChoisie", ressource_depart + 1)
	w.call("Monde", "VitesseEpoqueChoisie", vitesse_epoque + 1)
	w.call("Monde", "RepairesChoisis", repaires + 1)
	w.call("Monde", "IntelligenceChoisie", intelligence + 1)
	w.call("Monde", "Brouillard", 1 if brouillard else 0)
	w.call("Monde", "VersionTailles", 2)   # see _agrandir_anciens_reglages
	w.call("Monde", "ValLargeur", largeur.z)
	w.call("Monde", "ValHauteur", hauteur.z)
	w.call("Monde", "ValQuantitéRessources", nombre_arbres.z)
	w.call("Monde", "DifficulteChoisie", difficulte + 1)
	w.call("Resurrections_Nombre", "ResurrectionChoisie", resurrection_nombre + 1)
	w.call("Resurrections_Vitesse", "ResurrectionChoisie", resurrection_vitesse + 1)
	w.call("Fiefs", "ValFiefs", fiefs.z)
	w.call("Fiefs", "EquilibreFiefs", 1 if equilibre else 0)
	for i in range(fiefs.y):
		w.call("Fiefs", "ValVillageoisFief%d" % (i + 1), villageois[i])
		w.call("Fiefs", "PeupleFief%d" % (i + 1), peuples[i] + 1)
		w.call("Fiefs", "EquipeFief%d" % (i + 1), equipes[i] + 1)
	for i in range(armees.size()):
		var sec: String = "Armée_%d" % (i + 1)
		var a: Dictionary = armees[i]
		var s: Vector3i = a["soldats"]
		w.call(sec, "MinSoldats", s.x)
		w.call(sec, "ValSoldats", s.z)
		w.call(sec, "MaxSoldats", s.y)
		w.call(sec, "Peuple", int(a["peuple"]) + 1)
		w.call(sec, "Equipement", 1 if bool(a["equipement"]) else 0)
		if bool(a["equipement"]):
			for j in range(objets_armee.size()):
				w.call(sec, "Objet%d" % j, 1 if bool(a["objets"][j]) else 0)
	SaveManager.save_settings()


# ================================================================ onglets du monde
## TabStripMonde_Click
func selectionner_onglet(i: int) -> void:
	type_partie = clampi(i, 0, NOMBRE_ONGLETS - 1)
	if type_partie == NOUVEAU_MONDE:
		option_carte_choisir_active = true
	elif type_partie == NOUVELLE_BATAILLE:
		choisir_option_carte(0)
		option_carte_choisir_active = false
	if type_partie == CHARGER_SCENARIO or type_partie == CHARGER_MONDE:
		actualiser_liste_mondes()
	if type_partie > 0 and type_partie < 5:
		derniere_partie = type_partie


## Actualiser_Bouton_Commencer
func commencer_actif() -> bool:
	var actif: bool = true
	match type_partie:
		CAMPAGNES:
			actif = campagne >= 0 and scenario_campagne >= 0
		CHARGER_SCENARIO, CHARGER_MONDE:
			actif = not mondes.is_empty()
	return actif and not persos.is_empty()


# ---------------------------------------------------------------- campagnes
func _dossier_langue() -> String:
	return "Francais" if GameDB.lang_idx == 0 else "English"


## Actualiser_Liste_Campagnes
func _actualiser_liste_campagnes() -> void:
	campagnes.clear()
	for c in GameDB.campaigns_list.get(_dossier_langue(), []):
		campagnes.append(str(c["name"]))
	campagne = -1
	scenarios_campagne.clear()
	scenario_campagne = -1
	if not campagnes.is_empty():
		choisir_campagne(0)


## LstCampagnes_Click
func choisir_campagne(i: int) -> void:
	campagne = i
	scenarios_campagne.clear()
	scenario_campagne = -1
	description_campagne = ""
	if i < 0 or i >= campagnes.size():
		return
	for c in GameDB.campaigns_list.get(_dossier_langue(), []):
		if str(c["name"]) == campagnes[i]:
			for m in c.get("missions", []):
				scenarios_campagne.append(str(m))
	if not scenarios_campagne.is_empty():
		choisir_scenario_campagne(0)
	var dossier: String = "res://data/sauvegardes/Campagnes/%s/%s/" % [_dossier_langue(), campagnes[i]]
	description_campagne = _lire_description(dossier + campagnes[i] + ".txt")


## LstCampagnesScenarios_Click
func choisir_scenario_campagne(i: int) -> void:
	scenario_campagne = i
	description_scenario_campagne = ""
	if campagne >= 0 and i >= 0 and i < scenarios_campagne.size():
		description_scenario_campagne = _lire_description("res://data/sauvegardes/Campagnes/%s/%s/%s.txt" % [_dossier_langue(), campagnes[campagne], scenarios_campagne[i]])


## Line Input loop: the first line, then the others only if it is not empty
static func _lire_description(chemin: String) -> String:
	if not FileAccess.file_exists(chemin):
		return ""
	var o: PackedByteArray = FileAccess.get_file_as_bytes(chemin)
	var t: String = o.get_string_from_utf8() if GameSimulation._utf8_valide(o) else _latin1(o)
	var lignes: PackedStringArray = t.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	if lignes.is_empty() or lignes[0] == "":
		return ""
	if lignes[lignes.size() - 1] == "":
		lignes.remove_at(lignes.size() - 1)
	return "\n".join(lignes)


static func _latin1(o: PackedByteArray) -> String:
	var s := ""
	for b in o:
		s += char(b)
	return s


# ---------------------------------------------------------------- carte
## OptionCarte_Click
func choisir_option_carte(i: int) -> void:
	option_carte = i
	if i == 0:
		fiefs_actif = true
	else:
		choisir_carte(carte)


## LstCartes_Click: the map fixes the number of fiefs
func choisir_carte(i: int) -> void:
	if cartes.is_empty():
		return
	carte = i if i >= 0 and i < cartes.size() else 0
	var dossier: String = GameDB.get_map_dir(cartes[carte])
	var d: String = ""
	for f in [dossier + "Description%s.txt" % GameDB.lang_suffix, dossier + "Description.txt"]:
		if FileAccess.file_exists(f):
			var o: PackedByteArray = FileAccess.get_file_as_bytes(f)
			var t: String = o.get_string_from_utf8() if GameSimulation._utf8_valide(o) else _latin1(o)
			d = "\n".join(t.replace("\r\n", "\n").replace("\r", "\n").split("\n"))
			break
	description_carte = d.strip_edges(false, true)
	fiefs.z = clampi(nombre_chateaux(cartes[carte]), fiefs.x, fiefs.y)
	fiefs_actif = false


func apercu_carte() -> String:
	if carte < 0 or carte >= cartes.size():
		return ""
	var dossier: String = GameDB.get_map_dir(cartes[carte])
	for f in [dossier + "Apercu.png", dossier + "Terrain.png"]:
		if ResourceLoader.exists(f):
			return f
	return ""


## Cartes.Definir_Nombre_Chateaux: Informations.ini, else the white pixels of Chateaux
static func nombre_chateaux(nom_carte: String) -> int:
	var dossier: String = GameDB.get_map_dir(nom_carte)
	if FileAccess.file_exists(dossier + "Informations.ini"):
		return VendettaIni.load_file(dossier + "Informations.ini").get_int("Chateaux", "NombreChateaux", 0)
	var img: Image = WorldMap._load_png_image(dossier + "Chateaux.png")
	var n: int = 0
	if img != null:
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				if c.r8 == 255 and c.g8 == 255 and c.b8 == 255:
					n += 1
	return n


## ComboTaille_Click (ComboRessources_Click calls it too)
func choisir_taille(i: int) -> void:
	taille = i
	if tailles.is_empty() or ressources.is_empty():
		return
	var t: Dictionary = tailles[clampi(i, 0, tailles.size() - 1)]
	largeur.z = clampi(int(t["largeur"]), largeur.x, largeur.y)
	hauteur.z = clampi(int(t["hauteur"]), hauteur.x, hauteur.y)
	nombre_arbres.z = clampi(VB.clng(float(t["ressources"]) * float(ressources[ressource]["multiplicateur"])), nombre_arbres.x, nombre_arbres.y)
	if fiefs_actif:
		definir_fiefs(int(t["fiefs"]))


func choisir_ressources(i: int) -> void:
	ressource = i
	choisir_taille(taille)


# ---------------------------------------------------------------- fiefs
## Not in VB: the map follows the number of peoples, as long as its size is the
## one advised for them (a size set by hand is kept)
func definir_nombre_peuples(n: int) -> void:
	var suit: bool = _dimensions(fiefs.z) == Vector2i(largeur.z, hauteur.z)
	definir_fiefs(n)
	if not suit or not fiefs_actif:
		return
	var d: Vector2i = _dimensions(fiefs.z)
	largeur.z = clampi(d.x, largeur.x, largeur.y)
	hauteur.z = clampi(d.y, hauteur.x, hauteur.y)
	nombre_arbres.z = clampi(VB.clng(_entre_tailles(fiefs.z, "ressources") * float(ressources[ressource]["multiplicateur"])), nombre_arbres.x, nombre_arbres.y)
	for i in range(tailles.size()):
		if int(tailles[i]["fiefs"]) <= fiefs.z:
			taille = i


## Width and height for that many peoples, between the two nearest sizes of the list
func _dimensions(n: int) -> Vector2i:
	return Vector2i(roundi(_entre_tailles(n, "largeur") / 16.0) * 16, roundi(_entre_tailles(n, "hauteur") / 16.0) * 16)


func _entre_tailles(n: int, cle: String) -> float:
	var avant: Dictionary = tailles[0]
	for t in tailles:
		if int(t["fiefs"]) >= n:
			var ecart: float = float(int(t["fiefs"]) - int(avant["fiefs"]))
			return lerpf(float(avant[cle]), float(t[cle]), (n - int(avant["fiefs"])) / ecart) if ecart > 0.0 else float(t[cle])
		avant = t
	return float(avant[cle])


## The maps have grown (lairs, herds, caravans... need room). Settings saved
## with the former size of the list take the new one, any other is a choice.
const ANCIENNES_TAILLES: Array[int] = [128, 192, 256, 384, 512, 640, 768, 1024]

func _agrandir_anciens_reglages() -> void:
	if _ini.get_int("Monde", "VersionTailles", 1) >= 2 or taille >= mini(tailles.size(), ANCIENNES_TAILLES.size()):
		return
	var ancienne: int = ANCIENNES_TAILLES[taille]
	if largeur.z != ancienne or hauteur.z != ancienne or int(tailles[taille]["largeur"]) == ancienne:
		return
	var coef: float = float(int(tailles[taille]["largeur"]) * int(tailles[taille]["hauteur"])) / (ancienne * ancienne)
	nombre_arbres.z = clampi(roundi(nombre_arbres.z * coef), nombre_arbres.x, nombre_arbres.y)
	largeur.z = int(tailles[taille]["largeur"])
	hauteur.z = int(tailles[taille]["hauteur"])


## SliderFiefs_Scroll
func definir_fiefs(n: int) -> void:
	fiefs.z = clampi(n, fiefs.x, fiefs.y)


## SliderVillageois_Scroll: balanced fiefs all follow the moved slider
func definir_villageois(i: int, n: int) -> void:
	villageois[i] = clampi(n, villageois_min, villageois_max)
	if equilibre:
		for k in range(villageois.size()):
			villageois[k] = villageois[i]


## CheckEquilibreFiefs_Click
func definir_equilibre(b: bool) -> void:
	equilibre = b
	definir_villageois(0, villageois[0])


## LblTotalVillageois
func total_villageois() -> int:
	var t: int = 0
	for i in range(fiefs.z):
		t += villageois[i]
	return t


# ---------------------------------------------------------------- armées
func definir_soldats(i: int, n: int) -> void:
	var s: Vector3i = armees[i]["soldats"]
	s.z = clampi(n, s.x, s.y)
	armees[i]["soldats"] = s


# ---------------------------------------------------------------- mondes
## Actualiser_Liste_Mondes
func actualiser_liste_mondes() -> void:
	description_monde = ""
	mondes.clear()
	if type_partie == CHARGER_SCENARIO:
		for s in GameDB.scenarios_list.get(_dossier_langue(), []):
			mondes.append(str(s))
	else:
		for sv in SaveManager.list_world_saves():
			mondes.append(str(sv["name"]))
	monde = -1
	if not mondes.is_empty():
		var d: int = dernier_scenario if type_partie == CHARGER_SCENARIO else dernier_monde
		choisir_monde(d if d < mondes.size() else 0)


## LstMonde_Click + FileMonde_Click
func choisir_monde(i: int) -> void:
	monde = i
	if type_partie == CHARGER_SCENARIO:
		dernier_scenario = i
		description_monde = _lire_description("res://data/sauvegardes/Scenarios/%s/%s.txt" % [_dossier_langue(), mondes[i]])
	else:
		dernier_monde = i
		description_monde = SaveManager.lire_texte_monde(mondes[i])


func apercu_monde() -> String:
	if type_partie == CHARGER_MONDE and monde >= 0 and monde < mondes.size():
		return SaveManager.chemin_apercu_monde(mondes[monde])
	return ""


# ================================================================ CmdCommencer_Click
## The values Commencer reads from FrmParam
func remplir_config(cfg: Node) -> void:
	var choisis: Array[String] = []
	for i in range(persos.size()):
		if selection[i]:
			choisis.append(persos[i])
	cfg.selected_character_names = choisis
	cfg.selected_character_name = nom
	cfg.quick_hero = {}   # the menu always names its heroes
	match type_partie:
		CAMPAGNES:
			cfg.mode = GameConfig.LaunchMode.CAMPAIGN
			cfg.campaign_name = campagnes[campagne]
			cfg.campaign_mission = scenarios_campagne[scenario_campagne]
		NOUVEAU_MONDE, NOUVELLE_BATAILLE:
			cfg.mode = GameConfig.LaunchMode.CUSTOM_WORLD if type_partie == NOUVEAU_MONDE else GameConfig.LaunchMode.BATTLEFIELD
			cfg.world_width = largeur.z
			cfg.world_height = hauteur.z
			cfg.resource_count = nombre_arbres.z
			cfg.world_preset_idx = terrain
			cfg.use_premade_map = option_carte == 1
			cfg.premade_map_name = cartes[carte] if carte >= 0 and carte < cartes.size() else ""
			cfg.starting_age = epoque
			cfg.starting_resources_tier = ressource_depart
			cfg.age_speed_idx = vitesse_epoque
			cfg.difficulty = difficulte
			cfg.repaires = repaires if type_partie == NOUVEAU_MONDE else 0
			cfg.intelligence = intelligence
			cfg.brouillard = brouillard and type_partie == NOUVEAU_MONDE
			cfg.bonus_xp = int(difficultes[difficulte]["bonus_xp"]) if not difficultes.is_empty() else 0
			cfg.castle_hp_coef = float(difficultes[difficulte]["coef_vie_chateaux"]) if not difficultes.is_empty() else 1.0
			cfg.resurrection_lives = int(resurrections_nombre[resurrection_nombre]["valeur"]) if not resurrections_nombre.is_empty() else -1
			cfg.resurrection_speed = float(resurrections_vitesse[resurrection_vitesse]["valeur"]) if not resurrections_vitesse.is_empty() else 1.0
			var fc: Array[Dictionary] = []
			if type_partie == NOUVEAU_MONDE:
				for i in range(fiefs.z):
					fc.append({"people_idx": peuples[i], "team_id": equipes[i] + 1, "citizens": villageois[i]})
			else:
				var equip: Array = []
				var objets: Array = []
				for a in armees:
					fc.append({"people_idx": int(a["peuple"]), "team_id": fc.size() + 1, "citizens": int(a["soldats"].z)})
					equip.append(bool(a["equipement"]))
					var l: Array[int] = []
					for j in range(objets_armee.size()):
						if bool(a["objets"][j]):
							var k: int = _indice_objet(objets_armee[j])
							if k >= 0:
								l.append(k)
					objets.append(l)
				cfg.battle_equip_enabled = equip
				cfg.battle_objects = objets
			cfg.fief_configs = fc
		CHARGER_SCENARIO:
			cfg.mode = GameConfig.LaunchMode.SCENARIO
			cfg.scenario_name = mondes[monde]
		CHARGER_MONDE:
			cfg.mode = GameConfig.LaunchMode.LOAD_SAVE
			cfg.save_name = mondes[monde]


## Parametres.Objet_Nom(k) = LstObjets.List(j): the first object of that name
static func _indice_objet(n: String) -> int:
	for k in range(GameDB.objects.size()):
		if str(GameDB.objects[k].get("name", "")) == n:
			return k
	return -1


# ================================================================ personnages
## Actualiser_Liste_Persos (FilePerso is sorted)
func actualiser_liste_persos() -> void:
	var anciens: Dictionary = {}
	for i in range(persos.size()):
		anciens[persos[i]] = selection[i]
	persos = SaveManager.list_characters()
	persos.sort_custom(func(a: String, b: String) -> bool: return a.nocasecmp_to(b) < 0)
	selection.clear()
	for p in persos:
		selection.append(false)
	onglet_personnage = 1 if not persos.is_empty() else 0
	if indice_perso >= persos.size():
		indice_perso = persos.size() - 1


## LstPerso_Click: the clicked hero is shown when it is selected
func cliquer_perso(i: int) -> void:
	indice_perso = i
	if i >= 0 and i < persos.size() and selection[i]:
		_actualiser_infos_perso()


func nombre_personnages() -> int:
	var n: int = 0
	for s in selection:
		if s:
			n += 1
	return n


## Actualiser_Infos_Perso
func _actualiser_infos_perso() -> void:
	perso = VendettaCharacter.new()
	perso.init(0)
	perso.charger_sauvegarde(SaveManager.load_character(persos[indice_perso]))
	nom = perso.name
	var d: Dictionary = SaveManager.load_character(nom)
	tresors.clear()
	var flags: Array = d.get("tresors", [])
	for k in range(VB.race(perso.race_idx).get("objects", []).size()):
		tresors.append(k < flags.size() and bool(flags[k]))


## LblNiveau / LblNivPlus
func niveau_texte() -> Array[String]:
	var niv: float = perso.niveau()
	if str(niv) == str(float(floori(niv) + 1)):
		return [str(floori(niv) + 1), "0 %"]
	var arrondi: float = float("%.2f" % niv)
	return [str(floori(niv)), "%d %%" % floori((arrondi - floori(niv)) * 100.0)]


## LblVie..LblDefense for MDIFrmMain.AffichageCompetences
func caracteristiques() -> Array[String]:
	var p := perso
	match competences_affichage:
		1:
			return [str(p.lvl_hp + 1), str(p.lvl_energy + 1), str(p.lvl_magic + 1), str(p.lvl_morale + 1), str(p.lvl_attack + 1), str(p.lvl_defense + 1)]
		2:
			return [_nombre(p.xp_hp), _nombre(p.xp_energy), _nombre(p.xp_magic), _nombre(p.xp_morale),
				str(floori(p.xp_attack / 20.0)), str(floori(p.xp_defense / 20.0))]
	return [_nombre(p.get_max_vie()), _nombre(p.get_max_energie()), _nombre(p.get_max_magie()), _nombre(p.get_max_moral()),
		_nombre(p.get_max_attaque()), _nombre(p.get_max_defense())]


static func _nombre(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(v)


## One competence value for AffichageCompetences (0 bonus level, 1 level, 2 XP)
func _valeur(categorie: int, i: int, affichage: int) -> float:
	var p := perso
	match categorie:
		0:
			match affichage:
				0: return p.get_niveau_comp_speciales(i)
				1: return _arr(p.lvl_special_skills, i) + 1
				_: return _arr(p.xp_special_skills, i)
		1:
			match affichage:
				0: return p.get_niveau_comp_ressources(i) + float(GameDB.persos_cfg.get("max_resources", 0))
				1: return _arr(p.resource_skills, i) + 1
				_: return _arr(p.xp_resource_skills, i)
		2:
			match affichage:
				0: return p.get_niveau_comp_services(i)
				1: return _arr(p.lvl_service_skills, i) + 1
				_: return _arr(p.xp_service_skills, i)
	match affichage:
		0: return p.get_niveau_comp_objets(i)
		1: return _arr(p.lvl_object_skills, i) + 1
	return _arr(p.xp_object_skills, i)


static func _arr(a, i: int) -> float:
	return float(a[i]) if i >= 0 and i < a.size() else 0.0


## Actualiser_Infos_Perso_Competences
func lignes_competences() -> Array[String]:
	var p := perso
	var tab: Array = []   # [nom, valeur]
	for i in range(GameDB.special_skills.size()):
		if competences_afficher_toutes or _arr(p.lvl_special_skills, i) > 0:
			tab.append([GameDB.special_skills[i], VB.clng(_valeur(0, i, competences_affichage))])
	for i in range(GameDB.resources.size()):
		if competences_afficher_toutes or _arr(p.resource_skills, i) > 0:
			tab.append([str(GameDB.resources[i].get("skill_name", "")), VB.clng(_valeur(1, i, competences_affichage))])
	for i in range(p.lvl_service_skills.size()):
		if competences_afficher_toutes or _arr(p.lvl_service_skills, i) > 0:
			tab.append([str(VB.dget(GameDB.services, i + 1, {}).get("skill_name", "")), VB.clng(_valeur(2, i, competences_affichage))])
	for i in range(1, GameDB.object_skills.size()):
		var j: int = int(GameDB.object_skills[i].get("list_order", i))
		if competences_afficher_toutes or _arr(p.lvl_object_skills, j) > 0:
			tab.append([str(VB.dget(GameDB.object_skills, j, {}).get("name", "")), VB.clng(_valeur(3, j, competences_affichage))])
	if competences_tri == 1 or competences_tri == 2:
		var fini: bool = false
		while not fini:
			fini = true
			for i in range(1, tab.size()):
				var echanger: bool = str(tab[i - 1][0]) > str(tab[i][0]) if competences_tri == 1 else int(tab[i - 1][1]) < int(tab[i][1])
				if echanger:
					var t = tab[i]
					tab[i] = tab[i - 1]
					tab[i - 1] = t
					fini = false
	var l: Array[String] = []
	for c in tab:
		l.append("%s : %d" % [c[0], c[1]])
	if not l.is_empty():
		l.append("----------------------------------------------------")
		var s: Vector3 = statistiques_competences(competences_affichage)
		l.append("%s : %d" % [GameDB.tr_ui("EtiquetteMinimum").to_upper(), int(s.x)])
		l.append("%s : %.2f" % [GameDB.tr_ui("EtiquetteMoyenne").to_upper(), s.y])
		l.append("%s : %d" % [GameDB.tr_ui("EtiquetteMaximum").to_upper(), int(s.z)])
	return l


## Definir_Min_Competence / Definir_Moy_Competence / Definir_Max_Competence
## (values go through Long variables; resources use MaxRessources for min
## and the mean, Niveau + PersosMaxRessources for the maximum)
func statistiques_competences(affichage: int) -> Vector3:
	var p := perso
	var valeurs: Array[int] = []
	var maxi_v: Array[int] = []
	for i in range(GameDB.special_skills.size()):
		valeurs.append(VB.clng(_valeur(0, i, affichage)))
	var n_spe: int = valeurs.size()
	for i in range(GameDB.resources.size()):
		var v: float = p.get_max_ressources(i) if affichage == 0 else _valeur(1, i, affichage)
		valeurs.append(VB.clng(v))
		maxi_v.append(VB.clng(_arr(p.resource_skills, i) + float(GameDB.persos_cfg.get("max_resources", 0))) if affichage == 0 else VB.clng(v))
	for i in range(p.lvl_service_skills.size()):
		valeurs.append(VB.clng(_valeur(2, i, affichage)))
	for i in range(1, GameDB.object_skills.size()):
		valeurs.append(VB.clng(_valeur(3, i, affichage)))
	var mini_r: int = valeurs[0] if not valeurs.is_empty() else 0
	var somme: int = 0
	for v in valeurs:
		mini_r = mini(mini_r, v)
		somme += v
	var maxi_r: int = 0
	for k in range(valeurs.size()):
		var v: int = valeurs[k]
		if k >= n_spe and k < n_spe + maxi_v.size():
			v = maxi_v[k - n_spe]
		maxi_r = maxi(maxi_r, v)
	var nb: int = GameDB.special_skills.size() + GameDB.resources.size() + p.lvl_service_skills.size() + GameDB.object_skills.size() - 1
	return Vector3(mini_r, float(somme) / maxf(1.0, float(nb)), maxi_r)


## Actualiser_Infos_Perso_Bestiaire
func lignes_bestiaire() -> Array[String]:
	var l: Array[String] = []
	if perso.get_bestiaire_total() > 0:
		for x in DocumentsStastistiques._bestiaire_ordre_alpha():
			var n: int = perso.get_bestiaire(x)
			if n > 0:
				l.append("%s : %d" % [str(GameDB.races[x].get("name_m_plural" if n > 1 else "name_m", "")), n])
		l.append("----------------------------------------------------")
		l.append("%s : %d" % [GameDB.tr_ui("EtiquetteTotal").to_upper(), perso.get_bestiaire_total()])
	return l


## Actualiser_Talents_Liste: race treasures, "(price)" when not free
func lignes_tresors() -> Array[String]:
	var l: Array[String] = []
	for o in VB.race(perso.race_idx).get("objects", []):
		var prix: int = int(VB.of(int(o), "treasure_points", 0))
		l.append(str(VB.of(int(o), "name", "")) + ("" if prix <= 0 else " (%d)" % prix))
	return l


## LstTalents_Click + Actualiser_Talents_Score: unaffordable treasures are unchecked
func definir_tresor(i: int, coche: bool) -> void:
	if i < 0 or i >= tresors.size():
		return
	tresors[i] = coche
	message_fortune = ""
	var restant: int = perso.score_tresor()
	var objets: Array = VB.race(perso.race_idx).get("objects", [])
	for k in range(tresors.size()):
		if tresors[k]:
			var prix: int = int(VB.of(int(objets[k]), "treasure_points", 0))
			if restant < prix:
				if message_fortune == "":
					message_fortune = GameDB.tr_ui("MessageFortuneManquante") + str(VB.of(int(objets[k]), "name", ""))
				tresors[k] = false
			else:
				restant -= prix
	SaveManager.save_character({"tresors": tresors.duplicate()}, nom)


func fortune() -> Vector2i:
	var restant: int = perso.score_tresor()
	var objets: Array = VB.race(perso.race_idx).get("objects", [])
	for k in range(tresors.size()):
		if tresors[k]:
			restant -= int(VB.of(int(objets[k]), "treasure_points", 0))
	return Vector2i(perso.score_tresor(), restant)


## ComboEquipePerso_Validate: Changer_Equipe_Perso
func changer_equipe(i: int) -> void:
	perso.fief_id = i
	SaveManager.save_character({"equipe": i}, nom)


## OptionIAScript_Click / FileIA_Click
func choisir_ia(choix: int, fichier: String = "") -> void:
	perso.choose_ai = choix == 1 or choix == 2
	perso.choose_ai_script = choix == 2
	if fichier != "":
		perso.ai_file = fichier
	SaveManager.save_character(perso.to_persistent_dict(), nom)


## Whose look is chosen: the hero being made on the "Nouveau personnage" tab,
## else the one of the sheet
func porteur() -> VendettaCharacter:
	return essai() if onglet_personnage == 0 and not races_jouables.is_empty() else perso


## The hero being made: one for each race and sex, kept until a hero is created,
## so that going from a race to another to compare them loses nothing
func essai() -> VendettaCharacter:
	var cle := Vector2i(races_jouables[race], int(feminin))
	if not _essais.has(cle):
		var p := VendettaCharacter.new()
		p.init_from_race(0, cle.x, feminin, 0, 1)   # Init, Changer_Race, Tirer_Apparence_Au_Hasard
		p.choose_appearance = int(VB.race(p.race_idx).get("appearance_categories", 0)) <= 0   # a look of their own first
		_essais[cle] = p
	return _essais[cle]


## Another look drawn at random, of the kind being chosen
func apparence_au_hasard() -> void:
	var p: VendettaCharacter = porteur()
	if p.choose_appearance:
		var fichiers: Array[String] = fichiers_apparence()
		if not fichiers.is_empty():
			choisir_apparence(true, fichiers[randi() % fichiers.size()])
		return
	var tenue: String = p.race_sprite_file
	p.randomize_appearance()
	p.race_sprite_file = tenue
	choisir_apparence(false)


## FileApparence: the sprites of the hero's race and sex
func fichiers_apparence() -> Array[String]:
	var r: Dictionary = VB.race(porteur().race_idx)
	var pdir: String = str(r.get("appearance_path_f" if porteur().female else "appearance_path_m", ""))
	if pdir == "":
		return []
	var norm: String = pdir.replace("\\", "/")
	if not norm.to_lower().begins_with("persos/"):
		norm = "Persos/" + norm
	return GameDB.list_appearance_files(norm)


## The names of these heroes, in the same order
func noms_apparence() -> Array[String]:
	var dossier: String = str(VB.race(porteur().race_idx).get("appearance_path_f" if porteur().female else "appearance_path_m", ""))
	var noms: Array[String] = []
	for f in fichiers_apparence():
		noms.append(Tenues.nom(dossier, f))
	return noms


## Race_DefinirApparence: OptionApparence locked on "Fixée", but not VB, only
## when the race has no layers to choose from
func apparence_imposee() -> bool:
	return bool(VB.race(porteur().race_idx).get("define_appearance", false)) and int(VB.race(porteur().race_idx).get("appearance_categories", 0)) <= 0


## The layers of a "Personnalisée" look for the hero's race and sex:
## [name shown, their files]
func couches_apparence() -> Array:
	var r: Dictionary = VB.race(porteur().race_idx)
	var dossiers: Array = r.get("appearance_dirs_f" if porteur().female else "appearance_dirs_m", [])
	var liste: Array = []
	for i in range(mini(dossiers.size(), int(r.get("appearance_categories", 0)))):
		var d: String = str(dossiers[i]).to_lower()
		var nom_: Array = ["Cheveux", "Hair"] if d.contains("cheveux") else ["Habits", "Clothes"] if d.contains("habits") else ["Oreilles", "Ears"] if d.contains("felins") else ["Yeux", "Eyes"] if d.contains("yeux") else ["Barbe", "Beard"] if d.contains("barbes") else ["Ailes", "Wings"] if d.contains("ailes") else ["Corps", "Body"]
		liste.append([nom_[1 if GameDB.lang_idx == 1 else 0], GameDB.list_appearance_files(str(dossiers[i]))])
	return liste


## What the arrows of the hero's sheet change: [name shown, layer, how many, the
## one worn or -1, part]. A layer each, but the eyes, "<shape> <colour>.png", and
## the hair with its colour: two
const PART_TEINTE: int = 2
const ORDRE_REGLAGES: Array[String] = ["Corps", "Body", "Habits", "Clothes", "Cheveux", "Hair", "Teinte", "Hair colour", "Yeux", "Eyes", "Forme", "Eye shape"]

func reglages_apparence() -> Array:
	var en: bool = GameDB.lang_idx == 1
	var liste: Array = []
	var couches: Array = couches_apparence()
	for i in range(couches.size()):
		var fichiers: Array = couches[i][1]
		var porte: String = porteur().appearance_files[i] if i < porteur().appearance_files.size() else ""
		if couches[i][0] in ["Cheveux", "Hair"]:
			liste.append(["Hair colour" if en else "Teinte", i, Coiffures.TEINTES.size(), Coiffures.TEINTES.keys().find(Coiffures.teinte(porte)) if porte != "" else -1, PART_TEINTE])
			porte = Coiffures.coupe(porte)
		if not couches[i][0] in ["Yeux", "Eyes"]:
			liste.append([couches[i][0], i, fichiers.size(), fichiers.find(porte), -1])
			continue
		for part in [1, 0]:
			var choix: Array = _parts_yeux(fichiers, part)
			liste.append([couches[i][0] if part == 1 else ("Eye shape" if en else "Forme"), i, choix.size(),
				choix.find(porte.get_slice(" ", part)) if porte in fichiers else -1, part])
	var rang := func(l: Array) -> int:
		return ORDRE_REGLAGES.find(l[0]) if l[0] in ORDRE_REGLAGES else ORDRE_REGLAGES.size()
	liste.sort_custom(func(a: Array, b: Array) -> bool: return rang.call(a) < rang.call(b))
	return liste


## The shapes (0) or the colours (1) of the eyes
func _parts_yeux(fichiers: Array, part: int) -> Array:
	var choix: Array = []
	for f: String in fichiers:
		if not choix.has(f.get_slice(" ", part)):
			choix.append(f.get_slice(" ", part))
	return choix


## The arrows of a setting. The other half of the eyes stays as it is
func changer_reglage(reglage: Array, pas: int) -> void:
	var i: int = reglage[1]
	if reglage[4] < 0 or reglage[3] < 0:   # the eyes of the body: the first ones
		changer_couche(i, pas)
		return
	if reglage[4] == PART_TEINTE:
		porteur().appearance_files[i] = Coiffures.avec(porteur().appearance_files[i], Coiffures.TEINTES.keys()[posmod(reglage[3] + pas, reglage[2])])
		choisir_apparence(false)
		return
	var fichiers: Array = couches_apparence()[i][1]
	var parts: PackedStringArray = str(porteur().appearance_files[i]).split(" ")
	parts[reglage[4]] = _parts_yeux(fichiers, reglage[4])[posmod(reglage[3] + pas, reglage[2])]
	if " ".join(parts) in fichiers:
		porteur().appearance_files[i] = " ".join(parts)
		choisir_apparence(false)


## The next (pas 1) or previous (-1) file of a layer, round and round; a layer
## without a file yet takes its first, except one added since the hero was made
## (the eyes: the body has its own). couche -1: only that
func changer_couche(couche: int, pas: int) -> void:
	var couches: Array = couches_apparence()
	var choix: Array[String] = []
	for i in range(couches.size()):
		var fichiers: Array = couches[i][1]
		var porte: String = porteur().appearance_files[i] if i < porteur().appearance_files.size() else ""
		var j: int = fichiers.find(Coiffures.coupe(porte))
		if i == couche and j >= 0:
			j = posmod(j + pas, fichiers.size())
		elif i != couche and porte == "" and porteur().appearance_files.any(func(f: String) -> bool: return f != ""):
			choix.append("")
			continue
		var f: String = str(fichiers[maxi(j, 0)]) if not fichiers.is_empty() else ""
		choix.append(Coiffures.avec(f, Coiffures.teinte(porte)) if couches[i][0] in ["Cheveux", "Hair"] else f)   # the colour stays when the cut changes
	porteur().appearance_files = choix
	choisir_apparence(false)


## The other of the two looks: each keeps what was chosen for it, in the hero's file
func basculer_apparence(fixee: bool) -> void:
	if not fixee:
		changer_couche(-1, 0)   # a look of their own from the first moment
		return
	var fichiers: Array[String] = fichiers_apparence()
	choisir_apparence(true, "" if fichiers.is_empty() else fichiers[0] if porteur().race_sprite_file == "" else Tenues.moderne(porteur().race_sprite_file, fichiers))


## OptionApparence_Click / FileApparence_Click
func choisir_apparence(fixee: bool, fichier: String = "") -> void:
	porteur().choose_appearance = fixee or apparence_imposee()
	if fichier != "":
		porteur().race_sprite_file = fichier
	if porteur() == perso:   # the one being made is not saved yet
		SaveManager.save_character(perso.to_persistent_dict(), nom)


## MenuPersonnageSelectionnerTous
func selectionner_tous() -> void:
	for i in range(selection.size()):
		selection[i] = true


## MenuPersonnageSelectionMeilleur(critere): only the best hero stays selected
func selectionner_meilleur(critere: int) -> void:
	var meilleur: float = 0.0
	var nom_meilleur: String = ""
	for n in persos:
		var p := VendettaCharacter.new()
		p.init(0)
		p.charger_sauvegarde(SaveManager.load_character(n))
		var ancien: VendettaCharacter = perso
		perso = p
		var v: float = 0.0
		match critere:
			0: v = p.niveau()
			1: v = statistiques_competences(0).y
			2: v = p.get_bestiaire_total()
			3: v = p.get_max_vie()
			4: v = p.get_max_energie()
			5: v = p.get_max_magie()
			6: v = p.get_max_moral()
		perso = ancien
		if v > meilleur:
			meilleur = v
			nom_meilleur = n
	for i in range(persos.size()):
		selection[i] = persos[i] == nom_meilleur
		if selection[i]:
			cliquer_perso(i)


## CmdSupprimerPerso_Click (after the confirmation): one hero, or all the selected ones
func supprimer_persos() -> void:
	if nombre_personnages() <= 1:
		if indice_perso >= 0:
			SaveManager.delete_character(persos[indice_perso])
	else:
		for i in range(persos.size()):
			if selection[i]:
				SaveManager.delete_character(persos[i])
	actualiser_liste_persos()
	if not persos.is_empty():
		selection[0] = true
		cliquer_perso(0)


# ================================================================ nouveau personnage
## LstRaces_Click: a sex restriction forces and locks OptionSexe
func choisir_race(i: int) -> void:
	race = clampi(i, 0, maxi(0, races_jouables.size() - 1))
	if races_jouables.is_empty():
		return
	var r: Dictionary = GameDB.races[races_jouables[race]]
	var rm: bool = bool(r.get("restrict_male", false))
	var rf: bool = bool(r.get("restrict_female", false))
	sexe_impose = rm or rf
	if rm:
		feminin = false
	elif rf:
		feminin = true


## TxtNomPerso_Change: "" when the name can be created
func valider_nom(n: String) -> String:
	erreur_nom = ""
	if n == "":
		erreur_nom = _t("ErreurNomPersonnage1")
	else:
		for c in CARACTERES_INTERDITS:
			if c in n:
				erreur_nom = _t("ErreurNomPersonnage2")
				return erreur_nom
		for p in persos:
			if p.to_lower() == n.to_lower():
				erreur_nom = _t("ErreurNomPersonnage3")
	return erreur_nom


## CmdCreerPerso_Click
func creer_perso(n: String) -> String:
	if valider_nom(n) != "" or races_jouables.is_empty():
		return ""
	var p := VendettaCharacter.new()
	var modele: VendettaCharacter = essai()   # as seen when the race was chosen
	p.init_from_race(0, races_jouables[race], feminin, 0, 1)   # Init, Changer_Race, Tirer_Apparence_Au_Hasard
	p.name = n.substr(0, 1).to_upper() + n.substr(1)
	p.choose_appearance = modele.choose_appearance
	p.appearance_files = modele.appearance_files.duplicate()
	p.race_sprite_file = modele.race_sprite_file
	_essais.clear()
	p.choose_ai = false
	p.ai_file = "_Defaut"
	var d: Dictionary = p.to_persistent_dict(true)
	d["interface"] = {"auto_service": true}   # Enregistrer_Sauvegarde_Interface_Defaut
	# TabStripCompBest.Tabs(3) + LstTalents: the free treasures are checked
	var flags: Array = []
	for o in VB.race(p.race_idx).get("objects", []):
		flags.append(int(VB.of(int(o), "treasure_points", 0)) <= 0)
	d["tresors"] = flags
	SaveManager.save_character(d)
	actualiser_liste_persos()
	for i in range(persos.size()):
		if persos[i] == p.name:
			selection[i] = true
			cliquer_perso(i)
	onglet_fiche = 4
	onglet_personnage = 1
	return p.name


## CmdGenererPersos_Click: 1, 10 or 50 random heroes
func generer_persos(index: int) -> void:
	var nombre: int = [1, 10, 50][clampi(index, 0, 2)]
	var essais: int = 0
	var i: int = 0
	_essais.clear()
	while i < nombre:
		choisir_race(VB.vint(VB.rnd() * races_jouables.size()))
		if not sexe_impose:
			feminin = VB.rnd() >= 0.5
		var n: String = GameDB.get_random_name(feminin)
		if creer_perso(n) != "":
			i += 1
		essais += 1
		if essais > 1000:
			break
