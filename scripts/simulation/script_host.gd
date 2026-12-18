class_name ScriptHost
extends RefCounted
## The objects ModScenario.Evenements_Lancer hands to MSScriptControl:
## Persos, Maisons, Chateaux, Fiefs (1-based collections built from index 0),
## Tresors, Jeu, Moteur, Interface (Interface(0)), Parametres, Commentaires,
## Musique and Langue. Members keep their VB names (case-insensitive) and the
## VB parameter types: Long/Integer arguments are rounded with CLng, and
## calling a method with too many arguments fails as it does through
## IDispatch (error 450), which stops the script run.

class Objet:
	var genre: String = ""
	var elements: Array = []

	func _init(p_genre: String, p_elements: Array = []) -> void:
		genre = p_genre
		elements = p_elements


var sim: GameSimulation
var moteur: VBScriptEngine
var _objets: Dictionary = {}


func _init(p_sim: GameSimulation) -> void:
	sim = p_sim
	for g in ["jeu", "moteur", "interface", "parametres", "commentaires", "musique", "langue", "tresors"]:
		_objets[g] = Objet.new(g)


func _interface() -> InterfaceJoueur:
	return sim.interfaces[0] if not sim.interfaces.is_empty() else null


func _err(msg: String) -> Variant:
	if moteur != null:
		moteur.erreur(msg)
	return null


func _l(v) -> int:
	return VBScriptEngine._clng(float(moteur._num(v))) if v != null else 0


func _d(v) -> float:
	return float(moteur._num(v)) if v != null else 0.0


func _b(v) -> bool:
	return moteur._vrai(v)


func _s(v) -> String:
	return VBScriptEngine.chaine(v)


func _nb_args(nom: String, args: Array, mini_args: int, maxi_args: int) -> bool:
	if args.size() < mini_args or args.size() > maxi_args:
		_err("Nombre d'arguments incorrect ou affectation de propriété incorrecte : '" + nom + "'")
		return false
	return true


func _arg(args: Array, i: int, defaut = null):
	return args[i] if i < args.size() and args[i] != null else defaut


# ====================================================================== globals
func vb_global(nom: String):
	match nom:
		"persos": return Objet.new("collection", sim.characters)
		"maisons": return Objet.new("collection", sim.houses)
		"chateaux": return Objet.new("collection", sim.castles)
		"fiefs": return Objet.new("collection", sim.fiefs)
	if _objets.has(nom):
		return _objets[nom]
	return VBScriptEngine.ABSENT


# ====================================================================== get
func vb_get(o, nom: String, args: Array):
	if o is Objet:
		match o.genre:
			"collection":
				if (nom == "" or nom == "item") and args.size() == 1:
					var i: int = _l(args[0])
					if i < 1 or i > o.elements.size():
						return _err("Argument ou appel de procédure incorrect")
					return o.elements[i - 1]
				if nom == "count":
					return o.elements.size()
			"tresors":
				if nom == "count":
					return sim.treasures.size()
			"jeu":
				return _jeu_get(nom, args)
			"interface":
				return _interface_get(nom, args)
			"parametres":
				return _parametres_get(nom, args)
			"langue":
				if nom == "definir_langue":
					return GameDB.lang_idx
	elif o is VendettaCharacter:
		return _perso_get(o, nom, args)
	elif o is VendettaBuilding:
		return _batiment_get(o, nom, args)
	elif o is Fief:
		return _fief_get(o, nom, args)
	elif o == null:
		return _err("Objet requis")
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== let
func vb_set(o, nom: String, args: Array, v) -> void:
	if o is VendettaCharacter:
		_perso_set(o, nom, args, v)
	elif o is VendettaBuilding:
		_batiment_set(o, nom, args, v)
	elif o is Objet and o.genre == "jeu":
		_jeu_set(nom, v)
	elif o is Objet and o.genre == "interface":
		_interface_set(nom, args, v)
	elif o == null:
		_err("Objet requis")
	else:
		_err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== call
func vb_call(o, nom: String, args: Array):
	if o is VendettaCharacter:
		return _perso_call(o, nom, args)
	if o is Objet:
		match o.genre:
			"jeu":
				if nom == "activer_effet_perso" and _nb_args(nom, args, 2, 2):
					var p = args[1]
					if p is VendettaCharacter:
						sim.activer_effet(_l(args[0]), p.x, p.y, p.width, p.height)
					return null
			"musique":
				if nom == "jouer_musique" and _nb_args(nom, args, 1, 2):
					sim.jouer_musique(_l(args[0]), _b(_arg(args, 1, false)))
					return null
			"interface":
				return _interface_call(nom, args)
	return vb_get(o, nom, args)


# ====================================================================== Persos (ClsJeuPerso)
func _perso_get(p: VendettaCharacter, nom: String, args: Array):
	match nom:
		"energie": return p.energy
		"maxenergie": return p.max_energy
		"ia": return p.is_ai
		"choisiria": return p.choose_ai
		"action": return p.action
		"positionx": return VB.clng(p.x)
		"positiony": return VB.clng(p.y)
		"directionx": return p.dir_x
		"directiony": return p.dir_y
		"largeur": return p.width
		"hauteur": return p.height
		"definir_commentaires": return p.speech_text
		"vivant": return p.is_alive()
		"fragspersos": return p.kills_chars
		"nom": return p.name
		"visible": return p.is_visible()
		"inactif": return p.is_inactif()
		"definir_argent": return p.gold
		"feminin": return p.female
		"objetselectionne": return p.selected_obj_idx
		"danssonchateau": return p.in_own_castle
		"danssamaison": return p.in_own_house
		"dansunemaison": return p.in_other_house
		"dansunchateau": return p.in_other_castle
		"indicemaison": return p.target_house_id
		"indiceperso": return p.target_char_id
		"etatfabricationobjet": return p.craft_progress
		"numeroequipe": return p.team_id
		"dureeressurection": return p.resurrection_timer
		"dureeimmobilisation": return p.stun_ticks
		"joueur": return p.joueur
		"longueurpas": return p.base_step
		"definir_ressources":
			if _nb_args(nom, args, 1, 1):
				var i: int = _l(args[0])
				return p.get_ressource(i) if i >= 0 else null
			return null
		"objet_nombretype":
			if _nb_args(nom, args, 1, 1):
				return p.objet_nombre_type(_l(args[0]))
			return null
		"objet_nombre_total":
			if _nb_args(nom, args, 0, 1):
				return p.objet_nombre_total(_b(_arg(args, 0, false)))
			return null
		"objet_equipes_actif":
			if _nb_args(nom, args, 1, 1):
				var e: int = _l(args[0])
				if e < 0 or e >= p.equipped.size():
					return _err("L'indice n'appartient pas à la sélection")
				return p._eq_actif(e)
			return null
		"objet_equipes_type":
			if _nb_args(nom, args, 1, 1):
				var e2: int = _l(args[0])
				if e2 < 0 or e2 >= p.equipped.size():
					return _err("L'indice n'appartient pas à la sélection")
				return p._eq_num(e2)
			return null
		"objet_inventaire_actif":
			if _nb_args(nom, args, 1, 1):
				var k: int = _l(args[0])
				if k < 0 or k >= p.inventory.size():
					return _err("L'indice n'appartient pas à la sélection")
				return p._inv_actif(k)
			return null
		"objet_inventaire_type":
			if _nb_args(nom, args, 1, 1):
				var k2: int = _l(args[0])
				if k2 < 0 or k2 >= p.inventory.size():
					return _err("L'indice n'appartient pas à la sélection")
				return int(p.inventory[k2]["obj_idx"])
			return null
	return _perso_call(p, nom, args)


func _perso_set(p: VendettaCharacter, nom: String, args: Array, v) -> void:
	match nom:
		"energie": p.energy = _d(v)
		"ia": p.is_ai = _b(v)
		"choisiria": p.choose_ai = _b(v)
		"positionx": p.x = float(_l(v))
		"positiony": p.y = float(_l(v))
		"definir_commentaires": p.set_commentaires(_s(v))
		"vivant": p.set_vivant(_b(v))
		"definir_argent": p.set_argent(_d(v))
		"objetselectionne": p.selected_obj_idx = _l(v)
		"danssonchateau": p.in_own_castle = _b(v)
		"danssamaison": p.in_own_house = _b(v)
		"dansunemaison": p.in_other_house = _b(v)
		"etatfabricationobjet": p.craft_progress = _d(v)
		"numeroequipe": p.team_id = _l(v)
		"dureeressurection": p.resurrection_timer = _d(v)
		"dureeimmobilisation": p.stun_ticks = _d(v)
		"longueurpas": p.base_step = _l(v)
		"definir_ressources":
			if _nb_args(nom, args, 1, 1):
				p.set_ressource(_l(args[0]), _d(v))
		_:
			_err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


func _perso_call(p: VendettaCharacter, nom: String, args: Array):
	match nom:
		"objet_inventaire_vider_tout":
			if _nb_args(nom, args, 0, 0):
				p.objet_inventaire_vider_tout()
			return null
		"objet_equipes_vider_tout":
			if _nb_args(nom, args, 0, 0):
				p.objet_equipes_vider_tout()
			return null
		"aller_a":
			if _nb_args(nom, args, 2, 3):
				p.aller_a(_l(args[0]), _l(args[1]), _b(_arg(args, 2, false)))
			return null
		"aller_donner":
			if _nb_args(nom, args, 1, 1):
				p.aller_donner(_l(args[0]))
			return null
		"arreter":
			if _nb_args(nom, args, 0, 0):
				p.arreter()
			return null
		"attaquer_perso":
			if _nb_args(nom, args, 1, 1):
				p.attaquer_perso(_l(args[0]))
			return null
		"ressources_prendre":
			if _nb_args(nom, args, 2, 4):
				p.ressources_prendre(_l(args[0]), _d(args[1]), _b(_arg(args, 2, false)), _b(_arg(args, 3, false)))
			return null
		"ressources_deposer_sol":
			if _nb_args(nom, args, 0, 1):
				p.ressources_deposer_sol(_l(_arg(args, 0, -1)))
			return null
		"objet_ajouter_inventaire":
			if _nb_args(nom, args, 3, 4):
				p.objet_ajouter_inventaire(_l(args[0]), _b(_arg(args, 3, false)))
			return null
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== Maisons / Chateaux (ClsJeuBatiment)
func _batiment_get(b: VendettaBuilding, nom: String, args: Array):
	match nom:
		"construit": return b.built
		"visible": return b.is_visible()
		"typebatiment": return b.building_type
		"positionx": return b.x
		"positiony": return b.y
		"largeur": return b.width
		"hauteur": return b.height
		"entreepositionx": return b.entry_x
		"entreepositiony": return b.entry_y
		"vie": return b.hp
		"maxvie": return b.max_hp
		"definir_stock": return b.stock
		"definir_nombre_objets_deposes": return b.nombre_objets_deposes()
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


func _batiment_set(b: VendettaBuilding, nom: String, _args: Array, v) -> void:
	match nom:
		"vie": b.hp = _d(v)
		"definir_stock": b.set_stock(_d(v))
		"construit": b.built = _b(v)
		_:
			_err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


func _fief_get(f: Fief, nom: String, _args: Array):
	match nom:
		"nombremorts": return f.dead_count
		"numeroequipe": return f.team_id
		"nom": return f.name
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== Jeu (ClsJeu)
func _jeu_get(nom: String, _args: Array):
	match nom:
		"victoirestandard": return sim.victory_standard
		"definir_victoire": return sim.victoire[0]
		"definir_defaite": return sim.defaite[0]
		"duree": return float(sim.duree_partie) / float(maxi(1, sim.speed_hz))
		"chrono": return sim.chrono
		"intitulechrono": return sim.chrono_label
		"definir_chrono": return sim.definir_chrono()
		"campagne": return sim.campagne
		"enpause": return sim.paused
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


func _jeu_set(nom: String, v) -> void:
	match nom:
		"victoirestandard": sim.victory_standard = _b(v)
		"definir_victoire": sim.definir_victoire(_b(v))
		"definir_defaite": sim.definir_defaite(_b(v))
		"chrono": sim.chrono = _l(v)
		"intitulechrono": sim.chrono_label = _s(v)
		_:
			_err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== Parametres (ClsJeuParam)
func _parametres_get(nom: String, args: Array):
	match nom:
		"coefficientachat":
			return float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
		"ressources_prixvente":
			if _nb_args(nom, args, 1, 1):
				return float(VB.dget(GameDB.resources, _l(args[0]), {}).get("sell_price", 0.0))
			return null
		"objet_prixressources":
			if _nb_args(nom, args, 2, 2):
				var pr: Dictionary = VB.dget(GameDB.objects, _l(args[0]), {}).get("price_resources", {})
				return int(pr.get(_l(args[1]), 0))
			return null
		"objet_prixvente":
			if _nb_args(nom, args, 1, 1):
				return int(VB.dget(GameDB.objects, _l(args[0]), {}).get("sell_price", 0))
			return null
		"objet_categorie":
			if _nb_args(nom, args, 1, 1):
				return int(VB.dget(GameDB.objects, _l(args[0]), {}).get("category", 0))
			return null
		"batiment_id":
			if _nb_args(nom, args, 1, 1):
				return str(VB.dget(GameDB.buildings, _l(args[0]), {}).get("id", ""))
			return null
		"nombreressources":
			return GameDB.resources.size()
		"nombreobjets":
			return GameDB.objects.size()
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


# ====================================================================== Interface (ClsInterface)
func _interface_get(nom: String, args: Array):
	var itf: InterfaceJoueur = _interface()
	if itf == null:
		return null
	match nom:
		"afficherboutonsconstruire": return itf.affiche("BoutonsConstruire")
		"afficherboutonsinfos": return itf.affiche("BoutonsInfos")
		"afficherboutonsdeplacement": return itf.affiche("BoutonsDeplacement")
		"afficherbarresstatut": return itf.affiche("BarresStatut")
		"affichage_pleinecran": return itf.affichage_plein_ecran
		"forcercurseursurboutonconstruire": return itf.forcer_curseur_sur_bouton_construire
		"definir_defilementobjetdecalagex": return itf.defilement_objets()
		"fenetres_visible":
			if _nb_args(nom, args, 1, 1):
				var i: int = _l(args[0])
				if i < 0 or i >= itf.fenetres_visibles.size():
					return _err("L'indice n'appartient pas à la sélection")
				return itf.fenetres_visibles[i]
			return null
		"definir_boutonmangervisible":
			if _nb_args(nom, args, 1, 1):
				return itf.element_visible("manger", _l(args[0]))
			return null
	# Definir_<element>PositionX / PositionY
	var elements: Dictionary = {
		"definir_boutonconstruireposition": "construire",
		"definir_boutoninfoposition": "info",
		"definir_boutonmangerposition": "manger",
		"definir_boutontransfertstockmaisonposition": "transfert_stock_maison",
		"definir_boutonfabriquerposition": "fabriquer",
		"definir_boutonsobjetsposition": "objets_maison",
		"definir_boutonsdefilementposition": "defilement",
		"definir_inventaireboutonsobjetsposition": "inventaire",
	}
	var axe: String = nom.right(1)
	var base: String = nom.left(nom.length() - 1)
	if (axe == "x" or axe == "y") and elements.has(base):
		var n_args: int = 2 if base == "definir_boutonsdefilementposition" else 1
		if not _nb_args(nom, args, n_args, n_args):
			return null
		var pos: Vector2i = itf.position_element(elements[base], _l(args[0]), _l(args[1]) if n_args == 2 else 0)
		return pos.x if axe == "x" else pos.y
	return _interface_call(nom, args)


func _interface_set(nom: String, _args: Array, v) -> void:
	var itf: InterfaceJoueur = _interface()
	if itf == null:
		return
	match nom:
		"afficherboutonsconstruire": itf.afficher["BoutonsConstruire"] = _b(v)
		"afficherboutonsinfos": itf.afficher["BoutonsInfos"] = _b(v)
		"afficherboutonsdeplacement": itf.afficher["BoutonsDeplacement"] = _b(v)
		"afficherbarresstatut": itf.afficher["BarresStatut"] = _b(v)
		"affichage_pleinecran": itf.affichage_plein_ecran = _b(v)
		"forcercurseursurboutonconstruire": itf.forcer_curseur_sur_bouton_construire = _b(v)
		_:
			_err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")


func _interface_call(nom: String, args: Array):
	var itf: InterfaceJoueur = _interface()
	if itf == null:
		return null
	match nom:
		"fermer_toutes_les_fenetres":
			if _nb_args(nom, args, 0, 0):
				itf.fermer_toutes_les_fenetres()
			return null
		"objectifs_ajouter":
			if _nb_args(nom, args, 1, 1):
				itf.objectifs_ajouter(_s(args[0]))
			return null
		"activer_effet_visuel":
			if _nb_args(nom, args, 3, 3):
				itf.activer_effet_visuel(_l(args[0]), _l(args[1]), _l(args[2]))
			return null
		"actionner_boutons_infos":
			if _nb_args(nom, args, 1, 1):
				itf.actionner_boutons_infos(_l(args[0]))
			return null
	return _err("Cet objet ne gère pas cette propriété ou cette méthode : '" + nom + "'")
