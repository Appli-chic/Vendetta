class_name Documents
extends RefCounted
## ModDocuments: the HTML lists of the MDIFrmMain "Listes" menu (Bâtiments,
## Bestiaire, Objets, Ressources, Peuples, Artworks), written in the ANSI code
## page as VB did, then opened in the browser (Ouvir_PageWeb).
## The pictures point at the port's PNG files (VB pointed at Images\*.bmp).


static func _ini() -> VendettaIni:
	return SaveManager.lire_ini("Documents.ini")


static func _e(cle: String) -> String:   # Parametres.EtiquetteXxx
	return GameDB.tr_ui(cle)


static func _n(v: float) -> String:
	return VB.cstr(v)


static func _chemin(cle: String, defaut: String) -> String:
	var ini := _ini()
	return DocumentsStastistiques.DOSSIER + "/" + ini.get_str("Documents", cle, defaut) \
		+ ini.get_str("Documents", "FichierDocumentExtension", ".html")


## <img> of Images/<dossier>/<nom>
static func _image(dossier: String, nom: String) -> String:
	var g: String = ProjectSettings.globalize_path("res://assets/images/%s/%s.png" % [dossier, nom])
	if FileAccess.file_exists(g):
		return "file://" + g
	return "Images/%s/%s.bmp" % [dossier, nom]


## Close #1 + Ouvir_PageWeb
static func _ecrire(chemin: String, texte: String) -> String:
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(DocumentsStastistiques._ansi(texte))
	f.close()
	if DisplayServer.get_name() != "headless":
		OS.shell_open(ProjectSettings.globalize_path(chemin))
	return chemin


static func _document(colonnes: int) -> DocumentsStastistiques._Document:
	var doc := DocumentsStastistiques._Document.new(_ini(), colonnes)
	doc.ligne(_ini().get_str("Documents", "PageDebut", "<HTML><BODY>"))
	return doc


static func _fin(doc: DocumentsStastistiques._Document) -> void:
	doc.ligne(_ini().get_str("Documents", "PageFin", "</TABLE></BODY></HTML>"))


static func _rl() -> String:
	return _ini().get_str("Documents", "RetourLigne", "<BR>")


static func _sep() -> String:
	return _ini().get_str("Documents", "Separateur", ", ")


## Etiquette & (separator when Temp) & t
static func _ajout(e: String, sep: String, t: String) -> String:
	return t if e == "" else e + sep + t


static func _race_nom(i: int, pluriel: bool = false) -> String:
	return str(VB.race(i).get("name_m_plural" if pluriel else "name_m", ""))


static func _epoque_nom(i: int) -> String:
	return str(VB.dget(GameDB.fief_ages, i, {}).get("name", ""))


# ================================================================ Document_Batiments
static func batiments() -> String:
	var doc := _document(8)
	var rl: String = _rl()
	for cle in ["EtiquetteEpoque", "EtiquetteNom", "EtiquettePrix"]:
		doc.case(_e(cle).to_upper(), true)
	doc.case((_e("EtiquetteMetier") + " " + _e("EtiquetteMasculin").left(1) + " / " + _e("EtiquetteFeminin").left(1)).to_upper(), true)
	for cle in ["EtiquetteTaille", "EtiquetteVie", "EtiquetteStock"]:
		doc.case(_e(cle).to_upper(), true)
	doc.case(_e("EtiquetteFabrique").to_upper(), true, false)
	var epoque_affichee: int = 0
	for i in GameDB.buildings_sorted:
		var b: Dictionary = VB.bat(i)
		var no_epoque: int = int(b.get("age", 1))
		var e: String = _epoque_nom(no_epoque - 1) if no_epoque <= GameDB.fief_ages.size() else _e("EtiquetteSecret").to_upper()
		if no_epoque > epoque_affichee:
			doc.case(e)
			epoque_affichee = no_epoque
		else:
			doc.case("")
		doc.case(str(b.get("name", "")))
		e = ""
		if int(b.get("price_gold", 0)) > 0:
			e = "%d %s" % [int(b["price_gold"]), _e("EtiquetteArgent")]
		for j in range(VB.n_res()):
			var q: int = int(VB.dget(b.get("price_resources", {}), j, 0))
			if q > 0:
				e = _ajout(e, rl, "%d %s" % [q, str(VB.res(j).get("name", ""))])
		doc.case(e if e != "" else "-")
		doc.case(str(b.get("job_m", "")) + " / " + str(b.get("job_f", "")))
		doc.case("%d*%d" % [int(b.get("width", 0)), int(b.get("height", 0))])
		doc.case(str(int(b.get("max_hp", 0))))
		var stock: float = float(b.get("max_stock", 0.0))
		doc.case("-" if stock == 0.0 else VB.cstr(stock, 15))
		if int(b.get("crafted_resource", -1)) >= 0:
			doc.case(str(VB.res(int(b["crafted_resource"])).get("name", "")), false, false)
		elif bool(b.get("is_factory", false)):
			e = ""
			for o in b.get("crafted_objects", []):
				e = _ajout(e, _sep(), str(VB.obj(int(o)).get("name", "")))
			doc.case(e, false, false)
		elif int(b.get("service", 0)) > 0:
			doc.case(str(VB.srv(int(b["service"])).get("name", "")), false, false)
		else:
			doc.case(str(b.get("description", "")), false, false)
	_fin(doc)
	return _ecrire(_chemin("FichierDocumentBatiments", "Doc_Batiments"), doc.texte)


# ================================================================ Document_Bestiaire
static func bestiaire() -> String:
	var doc := _document(8)
	var rl: String = _rl()
	var sep: String = _sep()
	for cle in ["EtiquetteNom", "EtiquetteVie", "EtiquetteAttaque", "EtiquetteDefense", "EtiquetteVitesse", "EtiquetteEffetAttaque", "EtiquetteXP"]:
		doc.case(_e(cle).to_upper(), true)
	doc.case(_e("EtiquetteParticularite").to_upper(), true, false)
	for x in DocumentsStastistiques._bestiaire_ordre_alpha():
		var r: Dictionary = VB.race(x)
		if bool(r.get("unattackable", false)):
			continue
		doc.case(_race_nom(x))
		doc.case(str(VB.vint(VB.csng(float(r.get("hp", 0)) * float(r.get("coef_hp", 1.0))))))
		doc.case(str(VB.vint(VB.csng(float(r.get("attack", 0)) * float(r.get("coef_attack", 1.0))))))
		doc.case(str(VB.vint(VB.csng(float(r.get("defense", 0)) * float(r.get("coef_defense", 1.0))))))
		doc.case(str(int(r.get("speed", 0))))
		var eff: int = int(r.get("attack_effect", -1))
		if eff > 0:
			var ar: int = int(r.get("attack_resistance", -1))
			doc.case(str(VB.dget(GameDB.effects, eff, {}).get("name", ""))
				+ (rl + "(" + str(VB.dget(GameDB.resistances, ar, {}).get("attack_name", "")) + ")" if ar > 0 else ""))
		else:
			doc.case("-")
		doc.case("X" if bool(r.get("experience", false)) else "-")
		var e: String = ""
		if bool(r.get("flying", false)):
			e = _ajout(e, sep, _e("EtiquetteVolant"))
		if int(r.get("attack_range", 0)) > 0:
			e = _ajout(e, sep, _e("EtiquettePorteeAttaque") + " : " + str(int(r["attack_range"])))
		if int(r.get("armor", 0)) > 0:
			e = _ajout(e, sep, _e("EtiquetteArmure") + " : " + str(int(r["armor"])))
		if int(r.get("trample", 0)) > 0:
			e = _ajout(e, sep, _e("EtiquettePietinement") + " : " + str(int(r["trample"])))
		if bool(r.get("untiring", false)):
			e = _ajout(e, sep, _e("EtiquetteInfatiguable"))
		for j in range(VB.n_res()):
			var q: float = float(VB.dget(r.get("start_resources", {}), j, 0.0))
			if q > 0.0:
				e = _ajout(e, sep, "%d %s" % [VB.vint(q), str(VB.res(j).get("name", ""))])
		for o in r.get("objects", []):
			if int(VB.of(int(o), "treasure_points", 0)) == 0:
				e = _ajout(e, sep, str(VB.obj(int(o)).get("name", "")))
		for o in r.get("equipment", []):
			e = _ajout(e, sep, str(VB.obj(int(o)).get("name", "")))
		if float(r.get("regen_hp", 0.0)) > 0.0:
			e = _ajout(e, sep, _e("EtiquetteRegeneration"))
		if bool(r.get("speech", false)):
			e = _ajout(e, sep, _e("EtiquetteParole"))
		if int(r.get("equip_level", 0)) != 0:
			e = _ajout(e, sep, _e("EtiquetteSEquipe"))
		if bool(r.get("ia_eat", false)):
			e = _ajout(e, sep, _e("EtiquetteMange"))
		if bool(r.get("ia_pacific", false)):
			e = _ajout(e, sep, _e("EtiquettePacifique"))
		if bool(r.get("ia_reckless", false)):
			e = _ajout(e, sep, _e("EtiquetteTemeraire"))
		if int(r.get("ia_berserk", 0)) == 1:
			e = _ajout(e, sep, _e("EtiquetteBerserker"))
		if bool(r.get("auto_resurrection", false)):
			e = _ajout(e, sep, _e("EtiquetteRessuscite"))
		if bool(r.get("kamikaze", false)):
			e = _ajout(e, sep, _e("EtiquetteKamikaze"))
		if str(r.get("ia_file", "")) != "":
			e = _ajout(e, sep, _e("EtiquetteIA") + ":\"" + str(r["ia_file"]) + "\"")
		var res: Array = r.get("resistances", [])
		for j in range(res.size()):
			var v: float = float(res[j])
			if v != GameDB.res_default:
				e = _ajout(e, sep, str(GameDB.resistances[j].get("full_name", "")) + " : " + ("+" if v < GameDB.res_default else "")
					+ str(int(roundf(-(v - 1.0) * 100.0))) + _e("EtiquettePourcent"))
		doc.case(e if e != "" else "-", false, false)
	_fin(doc)
	return _ecrire(_chemin("FichierDocumentBestiaire", "Doc_Bestiaire"), doc.texte)


# ================================================================ Document_Objets
static func objets() -> String:
	var doc := _document(9)
	var rl: String = _rl()
	for cle in ["EtiquetteCompetence", "EtiquetteImage", "EtiquetteNom", "EtiquetteDisponibilite", "EtiquetteCout",
			"EtiquettePrix", "EtiquetteBonus", "EtiquetteEffet"]:
		doc.case(_e(cle).to_upper(), true)
	doc.case(_e("EtiquetteParticularite").to_upper(), true, false)
	var competence_affichee: int = -1
	for l in range(GameDB.object_skills.size()):
		var k: int = int(GameDB.object_skills[l].get("list_order", l))
		for i in range(VB.n_obj()):
			var o: Dictionary = VB.obj(i)
			if o.is_empty() or int(o.get("skill_idx", 0)) != k:
				continue
			if k != competence_affichee:
				doc.case(str(VB.dget(GameDB.object_skills, k, {}).get("name", "")))
				competence_affichee = k
			else:
				doc.case("")
			doc.case("<img src=\"%s\" width=32 height=%s >" % [_image("Objets", str(o.get("image", ""))), "64" if int(o.get("duration", 0)) != 0 else "32"])
			var nom_effet: String = str(o.get("effect_name_raw", ""))
			doc.case(str(o.get("name", "")) + (rl + "(" + nom_effet + ")" if nom_effet != "" else ""))
			if bool(o.get("unique", false)):
				doc.case(_e("EtiquetteTresor"))
			elif bool(o.get("secret", false)):
				doc.case("-")
			elif int(o.get("age", 0)) - 1 >= 0:
				doc.case(_epoque_nom(int(o["age"]) - 1))
			else:
				doc.case("-")
			var e: String = ""
			for j in range(VB.n_res()):
				var q: int = int(VB.dget(o.get("price_resources", {}), j, 0))
				if q > 0:
					e = _ajout(e, rl, "%d %s" % [q, str(VB.res(j).get("name", ""))])
			doc.case(e if e != "" else "-")
			doc.case(str(int(o["sell_price"])) if int(o.get("sell_price", 0)) > 0 else "-")
			doc.case(_bonus_objet(o, rl))
			var eff: int = int(o.get("attack_effect", -1))
			doc.case(str(VB.dget(GameDB.effects, eff, {}).get("name", "")) if eff > 0 else "-")
			var p: String = _particularites_objet(o, rl)
			doc.case(p if p != "" else "-", false, false)
	_fin(doc)
	return _ecrire(_chemin("FichierDocumentObjets", "Doc_Objets"), doc.texte)


## The BONUS column of Document_Objets
static func _bonus_objet(o: Dictionary, rl: String) -> String:
	var e: String = ""
	var lignes: Array = [["bonus_hp", "EtiquetteVie"], ["bonus_energy", "EtiquetteEnergie"], ["bonus_magic", "EtiquetteMagie"],
		["bonus_morale", "EtiquetteMoral"], ["bonus_attack", "EtiquetteAttaque"]]
	for d in lignes:
		var v: int = int(o.get(d[0], 0))
		if v != 0:
			e = _ajout(e, rl, ("+" if v > 0 else "") + " " + str(v) + " " + _e(d[1]))
	if int(o.get("attack_cooldown", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteDureeRechargeAttaque") + " : " + str(int(o["attack_cooldown"])))
	var ar: int = int(o.get("attack_resistance", -1))
	if ar > 0:
		e = _ajout(e, rl, "(" + str(VB.dget(GameDB.resistances, ar, {}).get("attack_name", "")) + ")")
	var ce: int = int(o.get("attack_cause_effect", -1))
	if ce > 0:
		e = _ajout(e, rl, "(" + str(VB.obj(ce).get("name", "")) + " : " + str(int(VB.of(ce, "duration", 0))) + _e("EtiquetteUniteDuree") + ")")
	var dv: int = int(o.get("bonus_defense", 0))
	if dv != 0:
		e = _ajout(e, rl, ("+" if dv > 0 else "") + " " + str(dv) + " " + _e("EtiquetteDefense"))
	if int(o.get("bonus_range", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquettePortee") + " : " + str(int(o["bonus_range"])) + " " + _e("EtiquetteUniteDistance"))
	if int(o.get("use_range", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquettePortee") + " : " + str(int(o["use_range"])) + " " + _e("EtiquetteUniteDistance"))
	return e if e != "" else "-"


## The PARTICULARITE column of Document_Objets
static func _particularites_objet(o: Dictionary, rl: String) -> String:
	var e: String = ""
	if bool(o.get("mount", false)):
		e = _e("EtiquetteMonture")
	if int(o.get("bonus_armor", 0)) > 0:
		e = _ajout(e, rl, "+ " + str(int(o["bonus_armor"])) + " " + _e("EtiquetteArmure").to_lower())
	var dep: float = float(o.get("bonus_move", 0.0))
	if dep != 0.0:
		e = _ajout(e, rl, ("+ " if dep > 0.0 else "") + _n(dep) + " " + _e("EtiquetteDeplacement").to_lower())
	var vit: float = float(o.get("bonus_speed", 0.0))
	if vit != 0.0:
		e = _ajout(e, rl, ("+" if vit > 0.0 else "") + " " + _n(vit) + " " + _e("EtiquetteVitesse").to_lower())
	var vita: float = float(o.get("bonus_vitality", 0.0))
	if vita != 0.0:
		e = _ajout(e, rl, ("+" if vita > 0.0 else "") + " " + _n(VB.csng(vita) * 100.0) + _e("EtiquettePourcent") + " " + _e("EtiquetteVitalite").to_lower())
	for j in range(GameDB.special_skills.size()):
		var v: int = int(VB.dget(o.get("bonus_special_skills", {}), j, 0))
		if v > 0:
			e = _ajout(e, rl, "+ %d %s" % [v, GameDB.special_skills[j]])
	for j in range(VB.n_res()):
		var v: int = int(VB.dget(o.get("bonus_resource_skills", {}), j, 0))
		if v > 0:
			e = _ajout(e, rl, "+ %d %s" % [v, str(VB.res(j).get("skill_name", ""))])
	for j in range(GameDB.services.size() - 1):
		var v: int = int(VB.dget(o.get("bonus_service_skills", {}), j, 0))
		if v > 0:
			e = _ajout(e, rl, "+ %d %s" % [v, str(VB.srv(j + 1).get("skill_name", ""))])
	for j in range(1, GameDB.object_skills.size()):
		var m: int = int(GameDB.object_skills[j].get("list_order", j))
		var v: int = int(VB.dget(o.get("bonus_object_skills", {}), m, 0))
		if v > 0:
			e = _ajout(e, rl, "+ %d %s" % [v, str(VB.dget(GameDB.object_skills, m, {}).get("name", ""))])
	if int(o.get("aoe_radius", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteSurfaceAttaque") + " : " + str(int(o["aoe_radius"])))
	var inv: int = int(o.get("summon_race", -1))
	var qte: float = float(o.get("qty", 0.0))
	if inv >= 0:
		e = _ajout(e, rl, _e("EtiquetteInvoque") + " : " + _n(qte) + " " + _race_nom(inv, qte >= 2.0))
		var qmax: float = float(o.get("qty_max", 0.0))
		if qmax > 0.0:
			e = _ajout(e, rl, _e("EtiquetteInvoqueMax1Pluriel" if qmax >= 2.0 else "EtiquetteInvoqueMax1") + _n(qmax) + " "
				+ _race_nom(inv, qte >= 2.0).to_lower() + _e("EtiquetteInvoqueMax2Pluriel" if qmax >= 2.0 else "EtiquetteInvoqueMax2"))
	var pertes: Array = [["cost_hp", "EtiquetteVie"], ["cost_energy", "EtiquetteEnergie"], ["cost_magic", "EtiquetteMagie"],
		["cost_morale", "EtiquetteMoral"], ["cost_gold", "EtiquetteArgent"]]
	for d in pertes:
		var v: float = float(o.get(d[0], 0.0))
		if v > 0.0:
			e = _ajout(e, rl, "- " + _n(v) + " " + _e(d[1]) + " " + _e("EtiquetteParUtilisation"))
	var pq: float = float(o.get("cost_res_qty", 0.0))
	if pq > 0.0:
		e = _ajout(e, rl, "- " + _n(pq) + " " + str(VB.res(int(o.get("cost_res_idx", 0))).get("name", "")) + " " + _e("EtiquetteParUtilisation"))
	var ps: float = float(o.get("extra_projectiles", 0.0))
	if ps > 0.0:
		e = _ajout(e, rl, _n(ps + 1.0) + " " + _e("EtiquetteProjectilesSupplementaires"))
	if float(o.get("poison", 0.0)) >= 1.0:
		e = _ajout(e, rl, _e("EtiquettePoison") + " : " + _n(float(o["poison"])) + " ")
	var gains: Array = [["gain_hp", "EtiquetteVie"], ["gain_energy", "EtiquetteEnergie"], ["gain_magic", "EtiquetteMagie"], ["gain_morale", "EtiquetteMoral"]]
	for d in gains:
		var v: float = float(o.get(d[0], 0.0))
		if v > 0.0:
			e = _ajout(e, rl, "+ " + _n(v) + " " + _e(d[1]).to_lower())
	if float(o.get("gain_gold", 0.0)) > 0.0:
		e = _ajout(e, rl, _e("EtiquetteGenere") + " " + _n(float(o["gain_gold"])) + " argent")
	for j in range(VB.n_res()):
		var v: float = float(VB.dget(o.get("gain_resources", {}), j, 0.0))
		if v > 0.0:
			e = _ajout(e, rl, _e("EtiquetteGenere") + " " + _n(v) + " " + str(VB.res(j).get("name", "")))
	if int(o.get("resurrect_count", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteRessuscite") + " " + _n(qte) + " " + _e("EtiquettePersonnes" if qte >= 2.0 else "EtiquettePersonne"))
	if bool(o.get("self_resurrect", false)):
		e = _ajout(e, rl, _e("EtiquetteRessusciteSoi"))
	if int(o.get("berserk", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteBerserk"))
	if int(o.get("bonus_max_resources", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteTranport") + " " + str(int(o["bonus_max_resources"])) + " " + _e("EtiquetteRessourcesSupplementaires"))
	var regens: Array = [["bonus_regen_hp", "EtiquetteVie"], ["bonus_regen_energy", "EtiquetteEnergie"],
		["bonus_regen_magic", "EtiquetteMagie"], ["bonus_regen_morale", "EtiquetteMoral"]]
	for d in regens:
		var v: float = float(o.get(d[0], 0.0))
		if v > 0.0:
			# Format(v, "0.000000000") * 1000
			e = _ajout(e, rl, _e("EtiquetteRegenere") + " " + VB.cstr(snappedf(VB.csng(v), 1e-9) * 1000.0, 15) + _e("EtiquettePourcent") + " " + _e(d[1]))
	if bool(o.get("single_use", false)):
		e = _ajout(e, rl, _e("EtiquetteUtilisationUnique"))
	if bool(o.get("usable_dead", false)):
		e = _ajout(e, rl, _e("EtiquetteUtilisationMort"))
	if bool(o.get("indestructible", false)):
		e = _ajout(e, rl, _e("EtiquetteIndestructible"))
	for j in range(GameDB.resistances.size()):
		var v: float = float(VB.dget(o.get("bonus_resistances", {}), j, 0.0))
		if v != 0.0:
			e = _ajout(e, rl, str(GameDB.resistances[j].get("full_name", "")) + " : " + ("+" if v > 0.0 else "") + _n(VB.csng(v) * 100.0) + _e("EtiquettePourcent"))
	if int(o.get("duration", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteDuree") + " : " + str(int(o["duration"])) + " " + _e("EtiquetteUniteDuree"))
	for c: Array in Grimoire.fiche(o):
		e = _ajout(e, rl, "%s : %s" % c)
	if int(o.get("cooldown", 0)) > 0:
		e = _ajout(e, rl, _e("EtiquetteDureeRecharge") + " : " + str(int(o["cooldown"])) + " " + _e("EtiquetteUniteDuree"))
		var rm: float = float(o.get("multiple_cooldowns", 0.0))
		if rm > 0.0:
			e = _ajout(e, rl, _n(rm) + " " + _e("EtiquetteRechargesMultiples" if rm >= 2.0 else "EtiquetteRechargeMultiple"))
	return e


# ================================================================ Document_Ressources
static func ressources() -> String:
	var doc := _document(9)
	var rl: String = _rl()
	for cle in ["EtiquetteImage", "EtiquetteNom", "EtiquetteCompetence", "EtiquetteMatieresPremieres", "EtiquetteValeur",
			"EtiquetteVitesseRecolte", "EtiquetteRegain"]:
		doc.case(_e(cle).to_upper(), true)
	doc.case(_e("EtiquetteParticularite").to_upper(), true, false)
	doc.case(_e("EtiquetteRessourceObjets").to_upper(), true, false)
	for i in range(VB.n_res()):
		var r: Dictionary = VB.res(i)
		doc.case("<img src=\"%s\" width=32 height=32>" % _image("Ressources", str(r.get("image", ""))))
		doc.case(str(r.get("name", "")))
		doc.case(str(r.get("skill_name", "")))
		var e: String = ""
		for m: Array in Alliages.matieres(i):
			e = _ajout(e, _sep(), str(VB.res(m[0]).get("name", "")) + ("(*" + _n(m[1]) + ")" if m[1] != 1.0 else ""))
		doc.case(e if e != "" else "-")
		doc.case(_n(float(r.get("sell_price", 0.0))))
		doc.case(_n(VB.csng(float(r.get("extract_speed", 1.0))) * 100.0) + " " + _e("EtiquettePourcent"))
		e = ""
		for d in [["gain_hp", "EtiquetteVie"], ["gain_energy", "EtiquetteEnergie"], ["gain_magic", "EtiquetteMagie"], ["gain_morale", "EtiquetteMoral"]]:
			var v: float = float(r.get(d[0], 0.0))
			if v > 0.0:
				e = _ajout(e, rl, "+ " + _n(v) + " " + _e(d[1]))
		doc.case(e if e != "" else "-")
		e = ""
		for t in GameDB.terrain_resources:
			if int(t.get("resource_type", -1)) == i:
				e = _ajout(e, rl, _e("EtiquetteRessourceOrigine") + " : " + str(t.get("name", "")))
		doc.case(e if e != "" else "-", false, false)
		e = ""
		for j in range(VB.n_obj()):
			if int(VB.dget(VB.obj(j).get("bonus_resource_skills", {}), i, 0)) > 0:
				e = _ajout(e, _sep(), str(VB.obj(j).get("name", "")))
		doc.case(e if e != "" else "-", false, false)
	_fin(doc)
	return _ecrire(_chemin("FichierDocumentRessources", "Doc_Resssources"), doc.texte)


# ================================================================ Document_Peuples
static func peuples() -> String:
	var doc := _document(4)
	for cle in ["EtiquetteNom", "EtiquetteForteresse", "EtiquetteCreatures", "EtiquetteIA"]:
		doc.case(_e(cle).to_upper(), true)
	for p in GameDB.peoples:
		doc.case(str(p.get("name", "")))
		doc.case(str(p.get("castle_name", "")))
		var monstres: Array = p.get("monsters", [])
		if monstres.is_empty():
			doc.case("")
			doc.case("")
			continue
		for j in range(monstres.size()):
			if j > 0:
				doc.case("")
				doc.case("")
			var ri: int = int(monstres[j].get("race_idx", 0))
			doc.case(_race_nom(ri, true))
			var ia: String = str(monstres[j].get("ia_file", ""))
			if ia == "":
				ia = str(VB.race(ri).get("ia_file", ""))
			doc.case("-" if ia == "" else ia)
	_fin(doc)
	return _ecrire(_chemin("FichierDocumentPeuples", "Doc_Peuples"), doc.texte)


# ================================================================ Document_Artworks
static func artworks() -> String:
	var ini := _ini()
	var rl: String = _rl()
	var t: String = ini.get_str("Documents", "PageDebut", "<HTML><BODY>") + "\r\n"
	var ligne := func(x: String = "", gras: bool = false) -> String:   # Afficher_Ligne
		return (ini.get_str("Documents", "TexteGrasDebut", "<B>") if gras else "") + x + rl \
			+ (ini.get_str("Documents", "TexteGrasFin", "</B>") if gras else "") + "\r\n"
	# VB quoted the Chr(34) calls themselves: the body tag is written as it stands
	t += ligne.call("<body bgcolor= & Chr(34) & #000000 & Chr(34) &  text= & Chr(34) & #A8B892 & Chr(34) & link= & Chr(34) & #FFCC99 & Chr(34) &  vlink= & Chr(34) & #CD853F & Chr(34) &  alink= & Chr(34) & #C0C0C0 & Chr(34) &  style= & Chr(34) & font-family: Arial & Chr(34) & >")
	t += ligne.call("<div align=center>")
	var fichiers: PackedStringArray = []
	for f in DirAccess.get_files_at("res://assets/images/Chargement"):
		if f.get_extension().to_lower() == "png":
			fichiers.append(f)
	fichiers.sort()
	for f in fichiers:
		t += ligne.call("<img src=\"%s\">" % _image("Chargement", f.get_basename()))
		t += ligne.call(f, true)
		t += ligne.call()
	t += ligne.call("</div>")
	t += ligne.call("</body>")
	t += ini.get_str("Documents", "PageFin", "</TABLE></BODY></HTML>") + "\r\n"
	return _ecrire(_chemin("FichierDocumentArtworks", "Doc_Artworks"), t)
