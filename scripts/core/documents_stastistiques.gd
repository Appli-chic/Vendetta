class_name DocumentsStastistiques
extends RefCounted
## ClsJeuStastistiques + ModDocuments.Document_Stastistiques / Afficher_Stastistiques.
## Init: a copy of each human hero as saved on disk (the state before this
## game); Fin_Partie: the heroes lose their temporary effects, inventory and
## equipment (so the report shows their own maxima), then the HTML table of
## the gains is written (when EnregistrerStastistiques) and the menu opens it
## on return (when AfficherStastistiquesEnQuittant).

const DOSSIER: String = "user://documents"

static var afficher_au_retour: bool = false   # FrmParam: Afficher_Stastistiques after the game

var _numeros: Array[int] = []                 # PersosNumero
var _stats: Array[VendettaCharacter] = []     # PersosStats


static func _ini() -> VendettaIni:
	return SaveManager.lire_ini("Documents.ini")


static func enregistrer_stastistiques() -> bool:
	return _ini().get_int("Documents", "EnregistrerStastistiques", 0) != 0


## Only when the statistics are recorded too: the Options window greys the
## box out otherwise, and the page would be an old game's
static func afficher_stastistiques_en_quittant() -> bool:
	return enregistrer_stastistiques() and _ini().get_int("Documents", "AfficherStastistiquesEnQuittant", 0) != 0


static func fichier() -> String:
	var ini := _ini()
	return DOSSIER + "/" + ini.get_str("Documents", "FichierDocumentStastistiques", "Doc_Stastistiques") \
		+ ini.get_str("Documents", "FichierDocumentExtension", ".html")


## ClsJeuStastistiques.Init
func init(sim: GameSimulation) -> void:
	_numeros.clear()
	_stats.clear()
	for i in range(sim.characters.size()):
		var p: VendettaCharacter = sim.characters[i]
		if p.joueur > 0:
			var s := VendettaCharacter.new()
			s.init(_stats.size())
			if p.name != "" and SaveManager.has_character(p.name):
				sim.charger_sauvegarde_perso(SaveManager.load_character(p.name), s)
			_numeros.append(i)
			_stats.append(s)


## ClsJeuStastistiques.Fin_Partie
func fin_partie(sim: GameSimulation) -> void:
	for n in _numeros:
		var p: VendettaCharacter = sim.characters[n]
		p.effet_temp_effacer_tout()
		p.objet_inventaire_vider_tout()
		p.objet_equipes_vider_tout()
		p.actualiser_bonus()


func nombre_persos() -> int:
	return _numeros.size()


## Document_Stastistiques
func document(sim: GameSimulation, chemin: String = "") -> void:
	if not enregistrer_stastistiques() or _numeros.is_empty():
		return
	var ini := _ini()
	var doc := _Document.new(ini, 7)
	doc.ligne(ini.get_str("Documents", "PageDebut", "<HTML><BODY>"))
	var rl: String = ini.get_str("Documents", "RetourLigne", "<BR>")
	doc.ligne("<B>" + _date_longue() + "<B>")   # VB closes with <B>, not </B>
	doc.ligne(rl)
	doc.ligne(rl)
	for cle in ["EtiquettePersonnages", "EtiquetteFrags", "EtiquetteMorts", "EtiquetteNivPlus"]:
		doc.case(GameDB.tr_ui(cle).to_upper(), true)
	for cle in ["EtiquetteGainCaracs", "EtiquetteGainCompetences", "EtiquetteBestiaire"]:
		doc.case(GameDB.tr_ui(cle).to_upper(), true, false)
	var alpha: Array[int] = _bestiaire_ordre_alpha()
	for i in range(_numeros.size()):
		var p: VendettaCharacter = sim.characters[_numeros[i]]
		var s: VendettaCharacter = _stats[i]
		doc.case(p.name)
		var e: String = ""
		for f in [[p.kills_chars, "EtiquettePersonnages", "EtiquettePersonnage"],
				[p.kills_buildings, "EtiquetteBatiments", "EtiquetteBatiment"],
				[p.kills_castles, "EtiquetteChateaux", "EtiquetteChateau"]]:
			if int(f[0]) > 0:
				e = _ajouter(e, rl, "%d %s" % [int(f[0]), GameDB.tr_ui(f[1] if int(f[0]) > 1 else f[2])])
		doc.case(e if e != "" else "-")
		doc.case(str(p.deaths) if p.deaths != 0 else "-")
		e = "%.2f" % (p.niveau() - s.niveau())
		var tresor: int = p.score_tresor() - s.score_tresor()
		if tresor >= 1:
			e += rl + "(+%d %s)" % [tresor, GameDB.tr_ui("EtiquetteTresor").to_lower()]
		doc.case(e)
		e = ""
		for c in [[p.get_max_vie() - s.get_max_vie(), "EtiquetteVie"], [p.get_max_energie() - s.get_max_energie(), "EtiquetteEnergie"],
				[p.get_max_magie() - s.get_max_magie(), "EtiquetteMagie"], [p.get_max_moral() - s.get_max_moral(), "EtiquetteMoral"],
				[p.get_max_attaque() - s.get_max_attaque(), "EtiquetteAttaque"], [p.get_max_defense() - s.get_max_defense(), "EtiquetteDefense"]]:
			var g: int = VB.clng(float(c[0]))   # Gain_* As Integer
			if g > 0:
				e = _ajouter(e, rl, "+ %d %s" % [g, GameDB.tr_ui(c[1])])
		doc.case(e if e != "" else "-", false, false)
		e = ""
		for j in range(GameDB.special_skills.size()):
			var g: int = p.get_niveau_comp_speciales(j) - s.get_niveau_comp_speciales(j)
			if g > 0:
				e = _ajouter(e, rl, "+ %d %s" % [g, GameDB.special_skills[j]])
		for j in range(GameDB.resources.size()):
			var g: int = p.get_niveau_comp_ressources(j) - s.get_niveau_comp_ressources(j)
			if g > 0:
				e = _ajouter(e, rl, "+ %d %s" % [g, str(GameDB.resources[j].get("skill_name", ""))])
		for j in range(GameDB.services.size() - 1):
			var g: int = p.get_niveau_comp_services(j) - s.get_niveau_comp_services(j)
			if g > 0:
				e = _ajouter(e, rl, "+ %d %s" % [g, str(GameDB.services[j + 1].get("skill_name", ""))])
		for j in range(1, GameDB.object_skills.size()):
			var k: int = int(GameDB.object_skills[j].get("list_order", j))
			var g: int = p.get_niveau_comp_objets(k) - s.get_niveau_comp_objets(k)
			if g > 0:
				e = _ajouter(e, rl, "+ %d %s" % [g, str(VB.dget(GameDB.object_skills, k, {}).get("name", ""))])
		doc.case(e if e != "" else "-", false, false)
		e = ""
		for x in alpha:
			var g: int = p.get_bestiaire(x) - s.get_bestiaire(x)
			if g > 0:
				var r: Dictionary = GameDB.races[x]
				e = _ajouter(e, rl, "%d %s" % [g, str(r.get("name_m_plural" if g >= 2 else "name_m", ""))])
		doc.case(e if e != "" else "-", false, false)
	doc.ligne(ini.get_str("Documents", "PageFin", "</TABLE></BODY></HTML>"))
	if chemin == "":
		chemin = fichier()
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f != null:
		f.store_buffer(_ansi(doc.texte))


static func _ajouter(e: String, rl: String, t: String) -> String:
	return t if e == "" else e + rl + t


## Parametres.Bestiaire_Tri_Alphabetique: bubble sort on NomMPluriel (binary
## compare), done once when the parameters load: cached until the names change
## (language, mods)
static var _ordre_alpha_cache: Array[int] = []
static var _ordre_alpha_cle: int = 0


static func _bestiaire_ordre_alpha() -> Array[int]:
	var noms := PackedStringArray()
	for r in GameDB.races:
		noms.append(str(r.get("name_m_plural", "")))
	var cle: int = "\n".join(noms).hash()
	if cle != _ordre_alpha_cle or _ordre_alpha_cache.size() != GameDB.races.size():
		_ordre_alpha_cache = _calculer_ordre_alpha()
		_ordre_alpha_cle = cle
	return _ordre_alpha_cache


static func _calculer_ordre_alpha() -> Array[int]:
	var o: Array[int] = []
	for i in range(GameDB.races.size()):
		o.append(i)
	if o.size() > 1:
		var change: bool = true
		while change:
			change = false
			for i in range(1, o.size()):
				if VB.str_gt(str(GameDB.races[o[i - 1]].get("name_m_plural", "")), str(GameDB.races[o[i]].get("name_m_plural", ""))):
					var t: int = o[i - 1]
					o[i - 1] = o[i]
					o[i] = t
					change = true
	return o


## Format(Date, "DDDD dd MMMM YYYY")
static func _date_longue() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	var fr: bool = GameDB.lang_idx == 0
	var jours: Array = ["dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi"] if fr \
		else ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
	var mois: Array = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"] if fr \
		else ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return "%s %02d %s %04d" % [jours[int(d.weekday)], int(d.day), mois[int(d.month) - 1], int(d.year)]


## VB writes the page in the ANSI code page (no charset in PageDebut)
static func _ansi(t: String) -> PackedByteArray:
	var b := PackedByteArray()
	for i in range(t.length()):
		var c: int = t.unicode_at(i)
		b.append(c if c < 256 else 63)
	return b


## Afficher_Stastistiques: the page, or "Fichier manquant"
static func afficher(parent: Node) -> void:
	if FileAccess.file_exists(fichier()):
		if DisplayServer.get_name() != "headless":
			OS.shell_open(ProjectSettings.globalize_path(fichier()))
		return
	var ini := _ini()
	var d := AcceptDialog.new()
	d.title = ini.get_str("Documents", "MessageFichierManquantTitre", "")
	d.dialog_text = ini.get_str("Documents", "MessageFichierManquantTexte", "")
	parent.add_child(d)
	d.popup_centered()


## ModDocuments.Document_Perso (MenuPersonnageExporter): the hero card of
## FrmParam in a one-column page, then Ouvir_PageWeb. Returns the file path.
static func document_perso(param: ParamPartie, _parent: Node = null) -> String:
	if param.nom == "":
		return ""
	var p: VendettaCharacter = param.perso
	var ini := _ini()
	var rl: String = ini.get_str("Documents", "RetourLigne", "<BR>")
	var chemin: String = DOSSIER + "/" + ini.get_str("Documents", "FichierDocumentPerso", "Doc_Perso_") + p.name \
		+ ini.get_str("Documents", "FichierDocumentExtension", ".html")
	var doc := _Document.new(ini, 1)
	doc.ligne(ini.get_str("Documents", "PageDebut", "<HTML><BODY>"))
	doc.case(GameDB.tr_ui("EtiquetteNom").to_upper() + " : " + p.name.to_upper(), true, false)
	doc.case(GameDB.tr_ui("EtiquetteNiveau") + " : " + param.niveau_texte()[0] + rl
		+ GameDB.tr_ui("EtiquetteRace") + " : " + GameDB.get_race_name(p.race_idx, p.female) + rl
		+ GameDB.tr_ui("EtiquetteMetier") + " : " + p.metier(), false, false)
	doc.case("CARACTERISTIQUES", true, false)
	var e: String = ""
	var cles: Array = ["EtiquetteVie", "EtiquetteEnergie", "EtiquetteMagie", "EtiquetteMoral", "EtiquetteAttaque", "EtiquetteDefense"]
	var vals: Array = [p.get_max_vie(), p.get_max_energie(), p.get_max_magie(), p.get_max_moral(), p.get_max_attaque(), p.get_max_defense()]
	for i in range(6):
		e += GameDB.tr_ui(cles[i]) + " : " + ParamPartie._nombre(float(vals[i])) + rl
	doc.case(e, false, false)
	doc.case(GameDB.tr_ui("EtiquetteCompetences").to_upper(), true, false)
	e = ""
	var lc: Array[String] = param.lignes_competences()
	for i in range(lc.size()):
		if not lc[i].begins_with("-"):
			e += lc[i]
			if i < lc.size() - 1:
				e += rl
	doc.case(e, false, false)
	doc.case(GameDB.tr_ui("EtiquetteBestiaire").to_upper(), true, false)
	e = ""
	for j in _bestiaire_ordre_alpha():
		var b: int = p.get_bestiaire(j)
		if b > 0:
			var r: Dictionary = GameDB.races[j]
			e = _ajouter(e, rl, str(r.get("name_m_plural" if b > 1 else "name_m", "")) + " : " + str(b))
	if e == "":
		e = "-"
	else:
		e += rl + GameDB.tr_ui("EtiquetteTotal").to_upper() + " : " + str(p.get_bestiaire_total())
	doc.case(e, false, false)
	doc.ligne(ini.get_str("Documents", "PageFin", "</TABLE></BODY></HTML>"))
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(_ansi(doc.texte))
	f.close()
	if DisplayServer.get_name() != "headless":
		OS.shell_open(ProjectSettings.globalize_path(chemin))
	return chemin


## Afficher_Case / Definir_Nombre_Colonnes
class _Document:
	var texte: String = ""
	var colonnes: int
	var ligne_courante: int = 0
	var colonne_courante: int = 0
	var debut_ligne: String
	var fin_ligne: String
	var gras_debut: String
	var gras_fin: String

	func _init(ini: VendettaIni, n: int) -> void:
		colonnes = n
		debut_ligne = ini.get_str("Documents", "LigneDebut", "<TR>")
		fin_ligne = ini.get_str("Documents", "LigneFin", "</TR>")
		gras_debut = ini.get_str("Documents", "TexteGrasDebut", "<B>")
		gras_fin = ini.get_str("Documents", "TexteGrasFin", "</B>")

	func ligne(t: String) -> void:
		texte += t + "\r\n"

	func case(t: String, gras: bool = false, centre: bool = true) -> void:
		if ligne_courante == 0:
			ligne("<table width=100% border=1 cellspacing=0;>")
			ligne_courante += 1
		if colonne_courante == 0:
			ligne(debut_ligne)
		if gras:
			t = gras_debut + t + gras_fin
		ligne(("<td align=center>" if centre else "<td>") + t + "</td>")
		colonne_courante += 1
		if colonne_courante == colonnes:
			colonne_courante = 0
			ligne_courante += 1
			ligne(fin_ligne)
