class_name OptionsJeu
extends RefCounted
## frmOptions without its controls: what Form_Load shows and what cmdOK_Click
## writes. Each value is named after the VB control and stored where the VB
## property Let wrote it (file relative to Donnees\, section, key).
##
## Conversions:
##   bool   0/1               int    as is
##   x10    slider = value/10 (SliderRegle0, Regle1 in percent)
##   plus1  combo index + 1   (LangueChoisie, Resolution, NavigateurChoisi)
##   duree  slider = Duree / 100 / DureeIntervale (comments, s per letter)
##   inv    checked = 0      (CheckModeFenetre: checked means full screen)
##   str    text

const LANGUE: String = "<langue>"  # replaced by the language folder

const CHAMPS: Dictionary = {
	# Jeu
	"SliderVitesse": ["Jeu.ini", "Jeu", "Vitesse", "int"],
	"SliderFPS": ["Jeu.ini", "Jeu", "FPS", "int"],
	"CheckAffichageRapide": ["Jeu.ini", "Jeu", "AffichageRapide", "bool"],
	"ComboLangues": ["Langues.ini", "Langues", "LangueChoisie", "plus1"],
	# Regles
	"SliderRegle0": ["Jeu.ini", "Jeu", "Regle1", "x10"],
	"CheckRegles1": ["Jeu.ini", "Jeu", "Regle2", "int"],
	"CheckAfficherProjectiles": ["Jeu.ini", "Jeu", "AfficherProjectiles", "bool"],
	# Affichage (ComboResolution and CheckModeFenetre live in the port's settings)
	"CheckOptimiserAffichage": [LANGUE + "Terrain.ini", "Terrains", "TerrainOptimise", "bool"],
	# Terrain
	"CheckTerrainAnime": [LANGUE + "Terrain.ini", "Terrains", "TerrainAnime", "bool"],
	"CheckAfficherTemps": ["Temps.ini", "Temps", "Afficher", "bool"],
	# Personnages
	"ComboPathfinding": ["Jeu.ini", "Jeu", "Regle3", "int"],
	"CheckAfficherFantomes0": ["Jeu.ini", "Jeu", "AfficherFantomes", "bool"],
	"CheckAfficherFantomes1": ["Jeu.ini", "Jeu", "AfficherFantomesPNJ", "bool"],
	"CheckAfficherCommentaires": [LANGUE + "Commentaires.ini", "Commentaires", "Afficher", "bool"],
	"SliderDureeCommentaires": [LANGUE + "Commentaires.ini", "Commentaires", "Duree", "duree"],
	# Interface
	"CheckAfficherInfosBulles": ["Boutons.ini", "Boutons", "AfficherInfoBulle", "bool"],
	"CheckAfficherEpoques": ["Interface1024.ini", "Interface", "AfficherEpoques", "bool"],
	"CheckAfficherFPS": ["Interface1024.ini", "Interface", "AfficherFPS", "bool"],
	"CheckAfficherAction": ["Interface1024.ini", "Interface", "AfficherAction", "bool"],
	"CheckAfficherInfoBulleTerrain": ["Interface1024.ini", "Interface", "AfficherInfoBulleTerrain", "bool"],
	"CheckAfficherBarresStatut": ["Interface1024.ini", "Interface", "AfficherBarresStatut", "bool"],
	"CheckAfficherBoutonsInfos": ["Interface1024.ini", "Interface", "AfficherBoutonsInfos", "bool"],
	"CheckAfficherBoutonsDeplacement": ["Interface1024.ini", "Interface", "AfficherBoutonsDeplacement", "bool"],
	"CheckAfficherBoutonsConstruire": ["Interface1024.ini", "Interface", "AfficherBoutonsConstruire", "bool"],
	"CheckMasquerAutoBoutonsDeplacement": ["Interface1024.ini", "Interface", "MasquerAutoBoutonsDeplacement", "bool"],
	"CheckMasquerAutoBoutonsConstruire": ["Interface1024.ini", "Interface", "MasquerAutoBoutonsConstruire", "bool"],
	"CheckAfficherMessageModeAuto": ["Interface1024.ini", "Interface", "AfficherMessageModeAuto", "bool"],
	"CheckAfficherRaccourciObjets": ["Interface1024.ini", "Interface", "AfficherRaccourciObjets", "bool"],
	"CheckAfficherEffetsTemporaires": ["Interface1024.ini", "Interface", "AfficherEffetsTemporaires", "bool"],
	"CheckAfficherStastistiques": ["Interface1024.ini", "Interface", "AfficherStastistiques", "bool"],
	# Informations (Messages.ini of the language)
	"CheckMessagesAfficher": [LANGUE + "Messages.ini", "Messages", "Afficher", "bool"],
	"CheckMessagesAfficherConseil": [LANGUE + "Messages.ini", "Messages", "AfficherConseil", "bool"],
	"CheckMessagesAfficherVie": [LANGUE + "Messages.ini", "Messages", "AfficherVie", "bool"],
	"CheckMessagesAfficherBestiaire": [LANGUE + "Messages.ini", "Messages", "AfficherBestiaire", "bool"],
	"CheckMessagesAfficherArgent": [LANGUE + "Messages.ini", "Messages", "AfficherArgent", "bool"],
	"CheckMessagesAfficherRessources": [LANGUE + "Messages.ini", "Messages", "AfficherRessources", "bool"],
	"CheckMessagesAfficherObjets": [LANGUE + "Messages.ini", "Messages", "AfficherObjets", "bool"],
	"CheckMessagesAfficherSoldats": [LANGUE + "Messages.ini", "Messages", "AfficherSoldats", "bool"],
	"CheckMessagesAfficherExperience": [LANGUE + "Messages.ini", "Messages", "AfficherExperience", "bool"],
	"CheckMessagesAfficherEmpereur": [LANGUE + "Messages.ini", "Messages", "AfficherEmpereur", "bool"],
	# Sons
	"CheckJouerBruitages": ["Sons.ini", "Sons", "Jouer", "bool"],
	"CheckJouerMusiques": ["Musiques.ini", "Musiques", "Jouer", "bool"],
	"OptionLecteurMusique1": ["Musiques.ini", "Musiques", "UtiliserDirectMusic", "bool"],
	# Cartes
	"CheckCreerFichierInformations": ["Cartes.ini", "Cartes", "CreerFichierInformations", "bool"],
	# Reseau
	"CheckReseauActif": ["Reseau.ini", "Reseau", "Actif", "bool"],
	"CheckOuverturePort": ["Reseau.ini", "Reseau", "OuverturePort", "bool"],
	"TxtURL_Serveur": ["Reseau.ini", "Reseau", "URL_Serveur", "str"],
	# Sauvegardes
	"CheckSAVPersoPeriodique": ["SavPerso.ini", "SavPerso", "SauvegardePeriodique", "bool"],
	"CheckSavMondeEnQuittant": [LANGUE + "SavMonde.ini", "SavMonde", "SavMondeEnQuittant", "bool"],
	"CheckSavImageEnQuittant": [LANGUE + "SavMonde.ini", "SavMonde", "SavImageEnQuittant", "bool"],
	# Stastistiques
	"CheckEnregistrerStastistiques": ["Documents.ini", "Documents", "EnregistrerStastistiques", "bool"],
	"CheckAfficherStastistiquesEnQuittant": ["Documents.ini", "Documents", "AfficherStastistiquesEnQuittant", "bool"],
	"ComboNavigateurWeb": ["Documents.ini", "Documents", "NavigateurChoisi", "plus1"],
}

## Controls whose click shows "Redémarrez le jeu..." (LblRedemarrer)
## (the display ones apply at once in the port)
const REDEMARRER: Array[String] = ["CheckAfficherProjectiles", "CheckOuverturePort",
	"CheckRegles1", "CheckReseauActif", "CheckTerrainAnime", "ComboLangues",
	"OptionLecteurMusique1"]


static func _fichier(champ: String) -> String:
	return str(CHAMPS[champ][0]).replace(LANGUE, GameDB.lang_dir)


static func intervalle_commentaires() -> Vector3:
	var ini: VendettaIni = SaveManager.lire_ini(GameDB.lang_dir + "Commentaires.ini")
	return Vector3(ini.get_float("Commentaires", "DureeMin", 0.1), ini.get_float("Commentaires", "DureeMax", 0.2),
		ini.get_float("Commentaires", "DureeIntervale", 0.01))


## Form_Load
static func charger() -> Dictionary:
	var v: Dictionary = {}
	var cache: Dictionary = {}
	for champ in CHAMPS.keys():
		var f: String = _fichier(champ)
		if not cache.has(f):
			cache[f] = SaveManager.lire_ini(f)
		var ini: VendettaIni = cache[f]
		var d: Array = CHAMPS[champ]
		var brut: String = ini.get_str(d[1], d[2], "0")
		match str(d[3]):
			"bool": v[champ] = float(brut) != 0.0
			"int": v[champ] = VB.clng(float(brut))
			"x10": v[champ] = VB.clng(float(brut) / 10.0)
			"plus1": v[champ] = VB.clng(float(brut)) - 1
			"inv": v[champ] = float(brut) == 0.0
			"str": v[champ] = brut
			"duree": v[champ] = VB.clng(float(brut) / 100.0 / intervalle_commentaires().z)
	# Values the port keeps in its own settings
	v["CheckJouerBruitages"] = bool(SaveManager.settings.get("sfx_enabled", true))
	v["CheckJouerMusiques"] = bool(SaveManager.settings.get("music_enabled", true))
	v["ComboLangues"] = int(SaveManager.settings.get("language", 0))
	v["CheckModeFenetre"] = bool(SaveManager.settings.get("fullscreen", true))
	var taille := Vector2i(int(SaveManager.settings.get("window_width", 0)), int(SaveManager.settings.get("window_height", 0)))
	v["ComboResolution"] = maxi(0, resolutions().find(taille))
	v["ComboEchelleInterface"] = clampi(int(SaveManager.settings.get("ui_scale", 0)), 0, DisplaySettings.MAX_SCALE)
	v["CheckVSync"] = bool(SaveManager.settings.get("vsync", false))
	v["CheckMouvementsFluides"] = bool(SaveManager.settings.get("smooth_motion", true))
	v["CheckEffetsGraphiques"] = bool(SaveManager.settings.get("enhanced_fx", true))
	var fps: int = int(SaveManager.settings.get("max_fps", 0))
	v["CheckAffichageRapide"] = fps <= 0
	if fps > 0:
		v["SliderFPS"] = fps
	v["CheckAfficherDegats"] = SaveManager.afficher_degats()
	if not v["CheckEnregistrerStastistiques"]:
		v["CheckAfficherStastistiquesEnQuittant"] = false
	return v


## cmdOK_Click
static func appliquer(v: Dictionary) -> void:
	for champ in CHAMPS.keys():
		if not v.has(champ):
			continue
		var d: Array = CHAMPS[champ]
		var x = v[champ]
		var s: String
		match str(d[3]):
			"bool": s = "1" if bool(x) else "0"
			"int": s = str(int(x))
			"x10": s = str(int(x) * 10)
			"plus1": s = str(int(x) + 1)
			"inv": s = "0" if bool(x) else "1"
			"str": s = str(x)
			"duree": s = str(float(x) * intervalle_commentaires().z * 100.0)
		SaveManager.definir_option_ini(_fichier(champ), d[1], d[2], s)
	# AffDegat.Definir_AfficherDegats keeps the value for the session but
	# writes it under "AfficherInfoBulle" (the next launch reads AfficherDegats)
	if v.has("CheckAfficherDegats"):
		SaveManager.afficher_degats_session = 1 if bool(v["CheckAfficherDegats"]) else 0
		SaveManager.definir_option_ini("Combat.ini", "Degats", "AfficherInfoBulle", "1" if bool(v["CheckAfficherDegats"]) else "0")
	SaveManager.settings["sfx_enabled"] = bool(v.get("CheckJouerBruitages", true))
	SaveManager.settings["music_enabled"] = bool(v.get("CheckJouerMusiques", true))
	SaveManager.settings["language"] = int(v.get("ComboLangues", 0))
	SaveManager.settings["fullscreen"] = bool(v.get("CheckModeFenetre", true))
	SaveManager.settings["max_fps"] = 0 if bool(v.get("CheckAffichageRapide", true)) else int(v.get("SliderFPS", 60))
	var res: Vector2i = resolution(int(v.get("ComboResolution", 0)))
	SaveManager.settings["window_width"] = res.x
	SaveManager.settings["window_height"] = res.y
	SaveManager.settings["ui_scale"] = int(v.get("ComboEchelleInterface", 0))
	SaveManager.settings["vsync"] = bool(v.get("CheckVSync", false))
	SaveManager.settings["smooth_motion"] = bool(v.get("CheckMouvementsFluides", true))
	SaveManager.settings["enhanced_fx"] = bool(v.get("CheckEffetsGraphiques", true))
	SaveManager.save_settings()
	SaveManager.recharger_options()


## Window sizes of ComboResolution: index 0 (ZERO) is "maximized", then the
## sizes that fit on this screen (VB listed Ecran.ini's five 4:3 modes)
static func resolutions() -> Array[Vector2i]:
	var out: Array[Vector2i] = [Vector2i.ZERO]
	out.append_array(DisplaySettings.window_sizes())
	return out


static func resolution(i: int) -> Vector2i:
	var r: Array[Vector2i] = resolutions()
	return r[i] if i >= 0 and i < r.size() else Vector2i.ZERO
