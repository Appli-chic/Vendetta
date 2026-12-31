class_name AIController
extends RefCounted
## Faithful port of ModIA.bas + ModIA2.bas (character / fief AI, obstacle queries,
## house placement and the .ia scripted villagers).
##
## VB evaluates every operand of And/Or. Where an operand has side effects
## (the incremental searches Trouver_Maison_Proche / Trouver_Tresor_Proche) it is
## evaluated first into a local so the state machine advances exactly as in VB.

const NIVEAU_IA: int = 1
const VITESSE_IA: float = 0.01
const VITESSE_RECHERCHE_IA: float = 0.6
const NOMBRE_RECHERCHES_EMPLACEMENT_MAISON: int = 10
const VITESSE_EQUIPEMENT: int = 1
const VITESSE_EQUIPEMENT_COMBAT: int = 5
const CHANCE_REPARER_MAISON: float = 0.1
const DISTANCE_PALIER_RECHERCHE_PERSO: float = 48.0
const DISTANCE_PALIER_RECHERCHE_MAISON: float = 96.0
const DISTANCE_ADVERSAIRE_MIN: float = 64.0
const DISTANCE_ADVERSAIRE_MAX: float = 640.0
const DISTANCE_TRESOR_MAX: float = 724.0
const QUANTITE_MAX_TRANSFERT: int = 10
const MATIERE_PREMIERE_MIN: int = 1
const ARGENT_SEUIL_PAUVRE: int = 300
const ARGENT_SEUIL_RICHE: int = 500
const INDICE_HERBE: int = 0
const INDICE_FRUIT: int = 1
const INDICE_BOIS: int = 2
const INDICE_PIERRE: int = 12
const IA_EMPEREUR: String = "Empereur.ia"
const AFF_RES_W: int = 32       # AffRessources.Largeur
const AFF_RES_H: int = 32
const AFF_TRESOR_W: int = 26    # AffTresor.Largeur
const AFF_TRESOR_H: int = 26

var distance_obstacle: Array[int] = []        # DistanceObstacle (per fief)
var indice_obstacle: int = 0                  # IndiceObstacle
var distance_ressource: Array[int] = []
var distance_tresor: Array[int] = []
var distance_maison: Array[int] = []
var distance_adversaire: Array[int] = []
var distance_maison_ennemi: Array[int] = []
var distance_chateau_ennemi: Array[int] = []
var indice_perso: int = 0                     # IndicePerso (round-robin cursor)
var indice_maison: Array[int] = []
var indice_adversaire: Array[int] = []
var indice_maison_ennemi: Array[int] = []
var indice_chateau_ennemi: Array[int] = []
var angle_patrouille: Array[float] = []
var indice_objet: int = 0                     # IndiceObjet (shared by every perso)
var batiment_a_construire: Array[int] = []
var ressource_a_fabriquer: Array[int] = []
var objet_a_fabriquer: Array[int] = []
var quantite_a_fabriquer: Array[int] = []
var quitter_batiment: Array[bool] = []
var batiment_niveau_max: int = 0
var lperso: int = -1
var nombre_ia_par_tour: int = 1
var nombre_recherche_par_tour: int = 1
var nombre_batiments_de_niveau: Array[int] = []
# ModIA module-level X / Y / Z (shared scratch, also read by ObstacleChateau).
var _x: int = 0
var _y: int = 0
var _z: int = 0


# ================================================================ helpers
func _S():
	return VB.sim


func _p(i: int) -> VendettaCharacter:
	return VB.sim.characters[i]


func _h(i: int) -> VendettaBuilding:
	return VB.sim.houses[i]


func _c(i: int) -> VendettaBuilding:
	return VB.sim.castles[i]


func _f(i: int) -> Fief:
	return VB.sim.fiefs[i]


func _msg(n: int, p: VendettaCharacter) -> String:
	return VB.sim.commentaire_message(n, p)


func _bat(t: int) -> Dictionary:
	return VB.bat(t)


func _bat_rf(t: int) -> int:  # Batiment_RessourceFabrique
	return int(_bat(t).get("crafted_resource", -1))


func _bat_n_obj(t: int) -> int:  # Batiment_NombreObjetsFabriques
	return (_bat(t).get("crafted_objects", []) as Array).size()


func _bat_obj(t: int, k: int) -> int:  # Batiment_ObjetFabrique
	var a: Array = _bat(t).get("crafted_objects", [])
	return int(a[k]) if k >= 0 and k < a.size() else -1


func _bat_prix_res(t: int, j: int) -> float:  # Batiment_PrixRessource
	return float(VB.dget(_bat(t).get("price_resources", {}), j, 0))


func _obj_prix_res(o: int, j: int) -> float:  # Objet_PrixRessources
	return float(VB.dget(VB.of(o, "price_resources", {}), j, 0))


func _res_recoltable(r: int) -> bool:
	return bool(VB.res(r).get("harvestable", false))


func _res_mp(r: int) -> int:  # Ressources_TypeMatierePremiere
	return int(VB.res(r).get("raw_material", -1))


## Batiment_TypeMatierePremiere: re-drawn at random on every call for factories.
## perso: who looks for it. An alloy needs several: the one they lack the most.
func _bat_mp(t: int, perso: int = -1) -> int:
	var b: Dictionary = _bat(t)
	if Chasse.est_cabane(t):
		return -1   # its meat is hunted
	if perso >= 0 and Alliages.actifs:
		var voulu: int = Alliages.matiere_voulue(_S(), _p(perso), t)
		if voulu >= 0:
			return voulu
	if bool(b.get("is_factory", false)):
		var temp: int = -1
		var out: int = -1
		var nr: int = VB.n_res()
		var no: int = _bat_n_obj(t)
		var done: bool = false
		for i in range(nr):
			for j in range(no):
				if _obj_prix_res(_bat_obj(t, j), i) > 0.0:
					temp = i
					if VB.rnd() > 0.5:
						out = i
						done = true
						break
			if done:
				break
		if temp >= 0 and out == -1:
			out = temp
		return out
	elif int(b.get("service", 0)) != 0:
		return int(VB.srv(int(b.get("service", 0))).get("raw_material", -1))
	elif int(b.get("crafted_resource", -1)) >= 0:
		return _res_mp(int(b.get("crafted_resource", -1)))
	return -1


func _inv_type(p: VendettaCharacter, j: int) -> int:
	if j >= 0 and j < p.inventory.size():
		return int(p.inventory[j]["obj_idx"])
	return -1


func _n_inv(p: VendettaCharacter) -> int:
	return p.inventory.size()


func _dist(x1: float, y1: float, x2: float, y2: float) -> float:
	return sqrt(pow(x1 - x2, 2.0) + pow(y1 - y2, 2.0))


func _dist_p(a: VendettaCharacter, b: VendettaCharacter) -> float:
	return _dist(a.x, a.y, b.x, b.y)


func _monde_px_w() -> int:
	return VB.sim.world.width * VB.sim.world.tile_w


func _monde_px_h() -> int:
	return VB.sim.world.height * VB.sim.world.tile_h


func _marches(nf: int) -> Array[int]:
	return _f(nf).market_building_ids


# ================================================================ init
## IA_Init
func ia_init() -> void:
	var S = _S()
	distance_obstacle.resize(S.fiefs.size())
	distance_obstacle.fill(0)
	nombre_ias(S.characters.size())
	if S.characters.size() > 0:
		var n_inv: int = _n_inv(S.characters[0])
		indice_objet = VB.clng(VB.rnd() * n_inv)
		if indice_objet == n_inv:
			indice_objet = 0
	for i in range(lperso):  # VB: For i = 0 To LPerso - 1
		ia_init_perso(i)
		angle_patrouille[i] = VB.rnd() * 6.28
	batiment_niveau_max = 0
	for i in range(GameDB.buildings.size()):
		if int(_bat(i).get("level", 0)) > batiment_niveau_max:
			batiment_niveau_max = int(_bat(i).get("level", 0))
	nombre_batiments_de_niveau.resize(batiment_niveau_max + 2)
	nombre_batiments_de_niveau.fill(0)
	for j in range(nombre_batiments_de_niveau.size()):
		for i in range(GameDB.buildings.size()):
			if int(_bat(i).get("level", 0)) == j:
				nombre_batiments_de_niveau[j] += 1


## IA_InitPerso
func ia_init_perso(i: int) -> void:
	distance_maison[i] = VB.clng(DISTANCE_PALIER_RECHERCHE_MAISON)
	batiment_a_construire[i] = -1
	ressource_a_fabriquer[i] = -1
	objet_a_fabriquer[i] = -1
	quantite_a_fabriquer[i] = 0


## Nombre_IAs (Let)
func nombre_ias(valeur: int) -> void:
	lperso = valeur - 1
	var n: int = maxi(lperso + 1, 0)
	for a in [distance_ressource, distance_tresor, distance_maison, distance_adversaire,
			distance_maison_ennemi, distance_chateau_ennemi, indice_maison, indice_adversaire,
			indice_maison_ennemi, indice_chateau_ennemi, batiment_a_construire,
			ressource_a_fabriquer, objet_a_fabriquer, quantite_a_fabriquer]:
		a.resize(n)
	angle_patrouille.resize(n)
	quitter_batiment.resize(n)
	if lperso >= 0:
		angle_patrouille[lperso] = VB.rnd() * 6.28
	nombre_ia_par_tour = VB.clng(lperso * VITESSE_IA)
	if nombre_ia_par_tour == 0:
		nombre_ia_par_tour = 1
	nombre_recherche_par_tour = VB.clng(lperso * VITESSE_RECHERCHE_IA)
	if nombre_recherche_par_tour == 0:
		nombre_recherche_par_tour = 1
	# Fiefs added at run time (Fief_Ajouter_Nouveau) extend DistanceObstacle.
	if distance_obstacle.size() < VB.sim.fiefs.size():
		distance_obstacle.resize(VB.sim.fiefs.size())


# ================================================================ main entry points
## Comportement_IA
func comportement_ia() -> void:
	for _j in range(nombre_ia_par_tour + 1):
		indice_perso += 1
		if indice_perso > lperso:
			indice_perso = 0
		comportement_ia_persos(indice_perso)


## Comportement_IA_Persos
func comportement_ia_persos(i: int, simple: bool = false) -> void:
	var S = _S()
	if i < 0 or i >= S.characters.size():
		return
	var p: VendettaCharacter = _p(i)
	if not p.is_ai or p.envol_fin > S.duree_partie:   # carried by a tornado
		return
	if p.choose_ai_script:
		# VBScript personas (IAScripts\*.txt run through MSScriptControl) are not
		# supported by this port; such personas stay idle.
		return
	if not p.is_summon and p.fief_id >= 0 and p.fief_id < S.fiefs.size() and S.fiefs[p.fief_id].repaire:
		if S.fiefs[p.fief_id].horde:
			EvenementsMonde.ia(S, p)
		elif S.fiefs[p.fief_id].animaux >= 0:
			Faune.ia(S, p)
		elif not S.fiefs[p.fief_id].convoi.is_empty():
			pass   # led all together: Caravanes.actualiser
		else:
			Repaires.ia_garde(S, p)
		return
	if p.is_alive():
		ia_equiper(i)
		if p.get_ia_berserk() > 0:
			pass
		elif Tactique.ia(S, p) or Raids.ia_membre(S, p) or Caravanes.ia_membre(S, p) or Strategie.ia_membre(S, p) or Eclaireurs.ia_membre(S, p):
			pass
		elif p.choose_ai or p.ia_par_defaut() != "":
			if not Nuit.ia(S, p) and not Chasse.ia(S, p):
				comportement_ia2(i, simple)
		else:
			if p.is_summon:
				ia_recuperation_carac_simple(i)
				if p.is_inactif():
					if p.ai_order > 0:
						match p.ai_order:
							1:
								if not p.is_in_combat():
									var t: VendettaCharacter = _p(p.ai_target_id)
									if t.is_attackable() and t.team_id != p.team_id and Brouillard.sait_perso(S, p.fief_id, t):
										p.attaquer_perso(p.ai_target_id)
									else:
										p.ai_order = 0
							2:
								if not p.is_in_combat():
									if _h(p.ai_target_id).is_visible() and _p(p.ai_target_id).team_id != p.team_id:
										p.attaquer_maison(p.ai_target_id)
									else:
										p.ai_order = 0
							3:
								if not p.is_in_combat():
									if _c(p.ai_target_id).is_visible():
										p.attaquer_chateau(p.ai_target_id)
									else:
										p.ai_order = 0
							4:
								if not p.is_in_combat():
									ia_garder_perso(i)
					elif p.get_ia_berserk() == 0:
						_ia_comportement_soldats(i)
			else:
				ia_recuperer_equipement_monstre(i)
				_ia_comportement_monstre(i)
	else:
		ia_mort_equiper(i)
		if p.is_summon:
			if _h(p.id).is_visible() and _p(p.master_id).is_alive():
				if not p.in_own_house:
					ia_rentrer_maison(i)
		else:
			var hm: VendettaBuilding = _h(p.target_house_id) if p.target_house_id >= 0 and p.target_house_id < S.houses.size() else null
			if (p.in_other_house or p.in_own_house) and hm != null and hm.built and hm.service_utilisable(p):
				hm.service_utiliser(p)
				_ia_sortir_batiment(i)
			elif p.action != 1 and p.action != 201:
				var trouve: bool = trouver_maison_proche(p, i, 0, 0, 1)
				if trouve and not _ia_argent_besoin(i):
					if _x >= 0:
						ia_aller_maison(i, _x)
				elif _c(p.fief_id).is_visible() and not p.in_own_castle:
					ia_rentrer_chateau(i, false)


## Comportement_IA_Fiefs
func comportement_ia_fiefs() -> void:
	var S = _S()
	for j in range(S.fiefs.size()):
		_f(j).transaction_ressources()
		_f(j).restauration(_c(j))
		_c(j).restauration()


func _ia_comportement_monstre(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	ia_poursuivre_fuyard(i)
	if p.is_inactif():
		ia_recuperation_carac_simple(i)
		if p.is_inactif():
			ia_agressif(i)
	elif VB.rnd() > 0.99:
		p.arreter()


# ================================================================ moves
## IA_Aller_Tresor
func ia_aller_tresor(i: int, indice: int) -> void:
	_p(i).aller_tresor(_S().treasures[indice], indice, AFF_TRESOR_W, AFF_TRESOR_H)
	quitter_batiment[i] = true


## IA_Rentrer_Maison
func ia_rentrer_maison(i: int) -> void:
	_p(i).rentrer_maison(_h(i))
	quitter_batiment[i] = false


## IA_Aller_Maison
func ia_aller_maison(i: int, indice: int) -> void:
	if i == indice:
		ia_rentrer_maison(i)
	else:
		_p(i).aller_maison(_h(indice), VB.rnd() < CHANCE_REPARER_MAISON)
		quitter_batiment[i] = false


## IA_Rentrer_Chateau
func ia_rentrer_chateau(i: int, chercher_ressources: bool) -> void:
	var p: VendettaCharacter = _p(i)
	var distance: int = VB.clng(_S().world.diagonal)
	var nf: int = p.fief_id
	if chercher_ressources:
		var l: int = 0
		for k in _marches(nf):
			var d: float = _dist(p.x, p.y, _h(k).x, _h(k).y)
			if d < distance:
				distance = VB.clng(d)
				l = k
		if distance < _dist(p.x, p.y, _c(nf).x, _c(nf).y) or not _c(nf).is_visible():
			p.aller_maison(_h(l), VB.rnd() < CHANCE_REPARER_MAISON)
		else:
			p.rentrer_chateau(_c(nf))
	else:
		p.rentrer_chateau(_c(nf))
	quitter_batiment[i] = false


func _ia_sortir_batiment(i: int) -> void:
	quitter_batiment[i] = true


## IA_Stock_Exedentaire: the bitwise "rf > 1 And rf" index makes the first test
## always true in VB (resources are never negative).
func _ia_stock_exedentaire(i: int) -> bool:
	var rf: int = _bat_rf(_h(i).building_type)
	var idx: int = rf if rf > 1 else 0
	return _p(i).get_ressource(idx) >= 0.0 or (_h(i).get_stock() > _h(i).max_stock - 1 and _h(i).is_shop)


func _ia_argent_besoin(i: int) -> bool:
	return _p(i).get_argent() < ARGENT_SEUIL_PAUVRE * (_f(_p(i).fief_id).age + 1)


func _ia_argent_riche(i: int) -> bool:
	return _p(i).get_argent() > ARGENT_SEUIL_RICHE * (_f(_p(i).fief_id).age + 1)


## IA_Deplacement_Aleatoire
func ia_deplacement_aleatoire(i: int) -> void:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	var tw: int = S.world.tile_w
	var th: int = S.world.tile_h
	var nx: int = _monde_px_w() - p.width
	var ny: int = _monde_px_h() - p.height
	var x: int = 0
	var y: int = 0
	if p.get_volant():
		x = VB.clng(p.x + (VB.rnd() * 128 - 64) * tw)
		y = VB.clng(p.y + (VB.rnd() * 96 - 48) * th)
		x = 0 if x < 0 else (nx if x > nx else x)
		y = 0 if y < 0 else (ny if y > ny else y)
	else:
		var hh: int = p.height - th
		var relance: int = 0
		while true:
			x = VB.clng(p.x + (VB.rnd() * 128 - 64) * tw)
			y = VB.clng(p.y + (VB.rnd() * 96 - 48) * th)
			x = 0 if x < 0 else (nx if x > nx else x)
			y = 0 if y < 0 else (ny if y > ny else y)
			relance += 1
			if p.get_volant() or S.world.coef_vitesse_simple(x, y + hh) >= 1.0 or relance > 40:
				break
	p.aller_a(x, y)


## IA_Recuperer_Equipement_Monstre
func ia_recuperer_equipement_monstre(i: int) -> void:
	if _p(i).in_own_castle and not quitter_batiment[i]:
		_ia_restaurer_chateau(i)
		quitter_batiment[i] = true


## IA_Agressif
func ia_agressif(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var r: float = VB.rnd()
	if p.ai_pacific:
		if r < 0.1:
			if p.is_summon:
				var c: VendettaCharacter = _p(p.master_id)
				p.aller_a(c.dir_x + p.master_offset_x, c.dir_y + p.master_offset_y)
			else:
				ia_rentrer_chateau(i, false)
		elif r < 0.2:
			ia_deplacement_aleatoire(i)
	else:
		var res: Array
		if r < 0.05:
			res = _ia_attaquer_chateau(i)
			if res[0] and Tactique.niveau(_S(), p) == 0:   # else a matter for expeditions
				p.attaquer_chateau(res[1])
		elif r < 0.1:
			if p.is_summon:
				var c2: VendettaCharacter = _p(p.master_id)
				p.aller_a(c2.dir_x + p.master_offset_x, c2.dir_y + p.master_offset_y)
			else:
				ia_rentrer_chateau(i, false)
		elif r < 0.2:
			ia_deplacement_aleatoire(i)
		elif r < 0.4:
			res = _ia_attaquer_maison(i)
			if res[0] and Tactique.ose(_S(), p, Vector2(_h(res[1]).x, _h(res[1]).y)):
				p.attaquer_maison(res[1])
		else:
			res = _ia_attaquer_perso(i)
			if res[0] and Tactique.ose(_S(), p, Vector2(_p(res[1]).x, _p(res[1]).y)):
				p.attaquer_perso(res[1])


func _ia_comportement_soldats(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	match p.attitude:
		0:
			if not p.is_in_combat():
				var c: VendettaCharacter = _p(p.master_id)
				p.aller_a(c.dir_x + p.master_offset_x, c.dir_y + p.master_offset_y)
		1:
			if not p.is_in_combat():
				p.aller_a(p.master_pos_x, p.master_pos_y)
		2:
			var j: int = trouver_ennemi(i, p.master_pos_x, p.master_pos_y)
			if j >= 0:
				if _dist(p.master_pos_x, p.master_pos_y, _p(j).x, _p(j).y) <= 384.0:
					p.attaquer_perso(j)
				else:
					p.aller_a(p.master_pos_x, p.master_pos_y)
			else:
				p.aller_a(p.master_pos_x, p.master_pos_y)
		3:
			if not p.is_in_combat():
				var j2: int = trouver_ennemi(i)
				if j2 >= 0:
					if _dist_p(p, _p(j2)) <= Nuit.vue(_S(), p, DISTANCE_ADVERSAIRE_MAX):
						p.attaquer_perso(j2)
		4:
			ia_comportement_berserk(i)


## IA_Garder_Perso
func ia_garder_perso(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if not p.is_in_combat():
		if _p(p.ai_target_id).is_alive():
			var res: Array = _ia_attaquer_assaillant_perso(i, p.ai_target_id)
			if res[0]:
				p.attaquer_perso(res[1])
			else:
				_ia_patrouiller_cercle(i, _p(p.ai_target_id), 128)
		else:
			p.ai_order = 0


## IA_ComportementBerserk
func ia_comportement_berserk(i: int) -> void:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	if not (not p.is_in_combat() or p.step_len == 0):
		return
	match p.get_ia_berserk():
		0, 1:
			ia_trouver_ennemi(i)
			if not p.is_in_combat():
				ia_trouver_chateau_ennemi(i)
				if not p.is_in_combat():
					ia_trouver_maison_ennemi(i)
					if not p.is_in_combat() and p.kamikaze:
						p.set_vivant(false)
					if not p.moving:
						ia_deplacement_aleatoire(i)
		2:
			if not p.is_in_combat():
				var j: int = trouver_ennemi(i)
				if j >= 0:
					if _dist_p(_p(p.master_id), _p(j)) < 384.0:
						p.attaquer_perso(j)
					else:
						_ia_patrouiller_cercle(i, _p(p.master_id), 128)
				else:
					_ia_patrouiller_cercle(i, _p(p.master_id), 128)
		3:
			if _ia_trouver_allie(i, false, true):
				if not p.moving:
					if bool(VB.race(p.race_idx).get("auto_resurrection", false)):
						S.capacities.ressusciter_perso(p.target_char_id, p.get_effet_attaque())
					if p.kamikaze:
						p.set_vivant(false)
			else:
				_ia_patrouiller_cercle(i, _p(p.master_id), 128)
		4:
			if p.master_id > -1:
				if _p(p.master_id).is_alive():
					if p.get_argent() > 0:
						p.selected_gold = p.get_argent()
						p.ressources_prendre_tout()
						p.objet_prendre_premier()
						p.aller_donner(p.master_id)
			if not p.moving:
				ia_trouver_tresor(i)
			if not p.moving:
				ia_deplacement_aleatoire(i)
		5:
			if p.is_inactif():
				if p.get_vie() < p.get_max_vie():
					if p.ai_eat:
						p.recuperer_auto_vie()
						if not p.is_in_combat() and p.is_inactif():
							_ia_ramasser_herbe(i)
			if p.is_inactif() and p.get_ressource(p.cost_res_idx) < p.cost_res_qty:
				if _ia_argent_besoin(i):
					ia_chercher_ressource(i, p.cost_res_idx)
				else:
					if trouver_maison_proche(p, i, p.cost_res_idx, 0, 0):
						if _x >= 0:
							ia_aller_maison(i, _x)
					else:
						ia_chercher_ressource(i, p.cost_res_idx)
			if p.is_inactif():
				if _h(i).is_visible():
					if not p.in_own_house:
						p.rentrer_maison(_h(i))
					else:
						if p._eq_actif(0):
							if int(VB.of(p._eq_num(0), "bonus_range", 0)) == 0:
								ia_equiper(i)
						else:
							ia_equiper(i)
						if p.attack == p.get_max_attaque() and p.projectiles_in_flight == 0:
							_ia_lancer_projectile(i)
							if p.is_inactif() and _h(i).get_vie() < _h(i).max_hp:
								p.rentrer_maison(_h(i))
				else:
					ia_trouver_ennemi(i)
					if not p.is_in_combat():
						ia_trouver_chateau_ennemi(i)
						if not p.is_in_combat():
							ia_trouver_maison_ennemi(i)
							if not p.is_in_combat() and p.kamikaze:
								p.set_vivant(false)
							if not p.is_in_combat():
								ia_deplacement_aleatoire(i)
		6:
			if p.is_inactif() and p.get_ressource(p.cost_res_idx) < p.cost_res_qty:
				ia_chercher_ressource(i, p.cost_res_idx)
				ia_chercher_ressource(i, p.cost_res_idx)
			if p.is_inactif():
				if p.get_vie() < p.get_max_vie():
					if p.ai_eat:
						p.recuperer_auto_vie()
						if not p.is_in_combat() and p.is_inactif():
							_ia_ramasser_herbe(i)
				elif not _h(i).is_visible():
					p.set_vivant(false)
				elif _h(i).get_vie() < _h(i).max_hp:
					if VB.rnd() < 0.01:
						p.rentrer_maison(_h(i))
				elif p.in_own_castle or p.in_other_house:
					var j2: int = VB.vint(_dist(_h(p.id).x, _h(p.id).y, p.x, p.y) / 12.0)
					p.set_argent(p.get_argent() + j2)
					S.ajouter_degat(p.x + p.width / 2.0, p.y, j2, 2)
					var c: VendettaCharacter = _p(p.master_id)
					if c.is_alive():
						c.set_argent(c.get_argent() + j2)
						S.ajouter_degat(c.x + c.width / 2.0, c.y, j2, 2)
					p.rentrer_maison(_h(i))
				elif p.in_own_house:
					if VB.rnd() < 0.005:
						var mk: Array[int] = _marches(p.fief_id)
						var r: float = VB.rnd()
						if _c(p.fief_id).is_visible() and r <= 1.0 / (mk.size() + 1):
							p.rentrer_chateau(_c(p.fief_id))
						elif mk.size() > 0:
							var jj: int = VB.vint(VB.rnd() * mk.size())
							if mk[jj] != i:
								p.aller_maison(_h(mk[jj]), VB.rnd() < CHANCE_REPARER_MAISON)
				elif not p.in_own_house:
					p.rentrer_maison(_h(i))


func _ia_patrouiller_cercle(numero_ia: int, protege: VendettaCharacter, rayon: int) -> void:
	var p: VendettaCharacter = _p(numero_ia)
	var a: float = angle_patrouille[numero_ia]
	p.aller_a(VB.clng(cos(a) * rayon - p.width / 2.0 + protege.x + protege.width / 2.0),
		VB.clng(sin(a) * rayon - p.height / 2.0 + protege.y + protege.height / 2.0))
	if p.bonus_move != 0:  # VB raises "Division by zero" otherwise
		angle_patrouille[numero_ia] = a + 6.28 * rayon / p.bonus_move * 2.0
	if angle_patrouille[numero_ia] > 6.28:
		angle_patrouille[numero_ia] -= 6.28


func _ia_lancer_projectile(numero_ia: int) -> void:
	var i: int = trouver_ennemi(numero_ia)
	if i > -1:
		var t: VendettaCharacter = _p(i)
		var p: VendettaCharacter = _p(numero_ia)
		if _dist_p(t, p) <= p.get_portee_attaque() * 2.0:
			p.attaquer_terrain(VB.clng(t.x + t.width / 2.0), VB.clng(t.y + t.height / 2.0), 0)


# ================================================================ incremental searches
func _ia_attaquer_perso(n: int) -> Array:
	var S: GameSimulation = _S()
	var lb: int = S.characters.size() - 1
	var me: VendettaCharacter = _p(n)
	for _i in range(nombre_recherche_par_tour + 1):
		if indice_adversaire[n] > lb:
			indice_adversaire[n] = 0
			distance_adversaire[n] = VB.clng(distance_adversaire[n] + DISTANCE_PALIER_RECHERCHE_PERSO)
			if distance_adversaire[n] > Nuit.vue(S, me, DISTANCE_ADVERSAIRE_MAX):
				distance_adversaire[n] = VB.clng(DISTANCE_ADVERSAIRE_MIN)
		var t: VendettaCharacter = S.characters[indice_adversaire[n]]
		if t.team_id != me.team_id and t.is_attackable() and distance_adversaire[n] > _dist(me.x, me.y, t.x, t.y) and not Repaires.ignore(S, me, t.fief_id) and Brouillard.sait_perso(S, me.fief_id, t) and _a_portee(me, t.x, t.y, _dist(me.x, me.y, t.x, t.y), distance_adversaire[n]):
			return [true, indice_adversaire[n]]
		indice_adversaire[n] += 1
	return [false, -1]


func _ia_attaquer_assaillant_perso(n: int, cible: int) -> Array:
	var S = _S()
	var lb: int = S.characters.size() - 1
	for _i in range(nombre_recherche_par_tour + 1):
		if indice_adversaire[n] > lb:
			indice_adversaire[n] = 0
		var a: VendettaCharacter = _p(indice_adversaire[n])
		var c: VendettaCharacter = _p(cible)
		if (a.action == 300 and a.target_char_id == cible) \
				or (a.action == 301 and a.target_house_id == cible) \
				or (a.action == 302 and c.in_own_castle and a.target_castle_id == c.fief_id):
			return [true, indice_adversaire[n]]
		indice_adversaire[n] += 1
	return [false, -1]


func _ia_attaquer_maison(n: int) -> Array:
	var S = _S()
	var me: VendettaCharacter = _p(n)
	var lb: int = S.houses.size() - 1
	for _i in range(nombre_recherche_par_tour + 1):
		if indice_maison_ennemi[n] > lb:
			indice_maison_ennemi[n] = 0
			distance_maison_ennemi[n] = VB.clng(distance_maison_ennemi[n] + DISTANCE_PALIER_RECHERCHE_MAISON)
			if distance_maison_ennemi[n] > Nuit.vue(S, me, DISTANCE_ADVERSAIRE_MAX):
				distance_maison_ennemi[n] = VB.clng(DISTANCE_ADVERSAIRE_MIN)
		var k: int = indice_maison_ennemi[n]
		var h: VendettaBuilding = _h(k)
		if distance_maison_ennemi[n] > _dist(me.x, me.y, h.x, h.y) and _p(k).team_id != me.team_id and h.is_visible() and not Repaires.ignore(S, me, _p(k).fief_id) and Brouillard.sait_batiment(S, me.fief_id, h) and _a_portee(me, h.x, h.y, _dist(me.x, me.y, h.x, h.y), distance_maison_ennemi[n]):
			return [true, k]
		indice_maison_ennemi[n] += 1
	return [false, -1]


func _ia_attaquer_chateau(n: int) -> Array:
	var S = _S()
	var me: VendettaCharacter = _p(n)
	var u: int = S.castles.size() - 1
	var found: bool = false
	var indice: int = -1
	var i: int = 0
	var cw: int = int(GameDB.peoples[0].get("castle_w", 0)) if GameDB.peoples.size() > 0 else 0
	while i <= nombre_recherche_par_tour:
		if indice_chateau_ennemi[n] > u:
			indice_chateau_ennemi[n] = 0
			distance_chateau_ennemi[n] += cw * 2
			if distance_chateau_ennemi[n] > Nuit.vue(S, me, DISTANCE_ADVERSAIRE_MAX):
				distance_chateau_ennemi[n] = VB.clng(DISTANCE_ADVERSAIRE_MIN)
		var k: int = indice_chateau_ennemi[n]
		var c: VendettaBuilding = _c(k)
		if distance_chateau_ennemi[n] > _dist(me.x, me.y, c.x, c.y) and _f(k).team_id != me.team_id and c.is_visible() and not Repaires.ignore(S, me, k) and Brouillard.sait_batiment(S, me.fief_id, c):
			found = true
			indice = k
			i = nombre_recherche_par_tour
		indice_chateau_ennemi[n] += 1
		i += 1
	return [found, indice]


# ================================================================ target finders
## IA_Trouver_Ennemi
func ia_trouver_ennemi(i: int, envoyer_soldats: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	var k: int = trouver_ennemi(i)
	if k >= 0:
		if envoyer_soldats:
			_S().dialogue.ordonner_chargez(i, 0, k, ctrl, shift, alt)
		else:
			_p(i).attaquer_perso(k)


## Trouver_Ennemi
func trouver_ennemi(i: int, x: int = -1, y: int = -1) -> int:
	var S = _S()
	if x == -1 and y == -1:
		x = _p(i).x
		y = _p(i).y
	var equipe: int = _p(i).team_id
	var brume: Brouillard = Brouillard.pour(S, _p(i).fief_id)
	var out: int = -1
	var distance: int = VB.clng(S.world.diagonal * DETOUR)
	for j in range(S.characters.size()):
		var q: VendettaCharacter = _p(j)
		if q.team_id != equipe and q.is_attackable() and not Repaires.ignore(S, _p(i), q.fief_id):
			var td: int = VB.clng(_dist(x, y, q.x, q.y))
			if distance > td and (brume == null or brume.voit_perso(S, q)):
				td = VB.clng(_chemin_vers(_p(i), q.x, q.y, td, distance))
				if distance > td:
					distance = td
					out = j
	return out


func _ia_trouver_allie(i: int, vivant: bool = true, mort: bool = false) -> bool:
	var k: int = _trouver_allie(i, vivant, mort)
	var p: VendettaCharacter = _p(i)
	if k >= 0:
		var a: VendettaCharacter = _p(k)
		if absi(p.x - a.x) < p.width and absi(p.y - a.y) < p.height:
			p.moving = false
		else:
			p.aller_a(a.x, a.y)
			p.moving = true
		p.target_char_id = k
		return true
	return false


func _trouver_allie(i: int, vivant: bool = true, mort: bool = false) -> int:
	var S = _S()
	var equipe: int = _p(i).team_id
	var out: int = -1
	var distance: int = VB.clng(S.world.diagonal)
	for j in range(S.characters.size()):
		var q: VendettaCharacter = _p(j)
		if q.team_id == equipe and not q.is_summon:
			if not vivant or q.is_alive():
				if not (mort and q.is_alive()):
					var td: int = VB.clng(_dist_p(_p(i), q))
					if distance > td:
						distance = td
						out = j
	return out


## IA_Trouver_MaisonEnnemi
func ia_trouver_maison_ennemi(i: int, envoyer_soldats: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	var k: int = trouver_maison_ennemi(i)
	if k >= 0:
		if envoyer_soldats:
			_S().dialogue.ordonner_chargez(i, 1, k, ctrl, shift, alt)
		else:
			_p(i).attaquer_maison(k)


## Trouver_MaisonEnnemi
func trouver_maison_ennemi(i: int) -> int:
	var S = _S()
	var out: int = -1
	var distance: int = _monde_px_w() + _monde_px_h()
	var p: VendettaCharacter = _p(i)
	for j in range(S.houses.size()):
		var h: VendettaBuilding = _h(j)
		var d: float = _dist(p.x, p.y, h.x, h.y)
		if _p(j).team_id != p.team_id and h.is_visible() and distance > d and Brouillard.sait_batiment(S, p.fief_id, h):
			distance = VB.clng(d)
			out = j
	return out


## IA_Trouver_ChateauEnnemi
func ia_trouver_chateau_ennemi(i: int, envoyer_soldats: bool = false, ctrl: bool = false, shift: bool = false, alt: bool = false) -> void:
	var k: int = trouver_chateau_ennemi(i)
	if k >= 0:
		if envoyer_soldats:
			_S().dialogue.ordonner_chargez(i, 2, k, ctrl, shift, alt)
		else:
			_p(i).attaquer_chateau(k)


## Trouver_ChateauEnnemi
func trouver_chateau_ennemi(i: int) -> int:
	var S = _S()
	var out: int = -1
	var distance: int = _monde_px_w() + _monde_px_h()
	var p: VendettaCharacter = _p(i)
	for j in range(S.castles.size()):
		var c: VendettaBuilding = _c(j)
		var d: float = _dist(p.x, p.y, c.x, c.y)
		if p.team_id != _f(j).team_id and c.is_visible() and distance > d and not Repaires.ignore(S, p, j) and Brouillard.sait_batiment(S, p.fief_id, c):
			distance = VB.clng(d)
			out = j
	return out


## IA_Poursuivre_Fuyard
func ia_poursuivre_fuyard(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var t: VendettaCharacter = _p(p.target_char_id)
	if (p.action == 301 or p.action == 302) and t.is_attackable() and p.team_id != t.team_id:
		p.attaquer_perso(p.target_char_id)
		p.set_commentaires(_msg(16, p))


# ================================================================ needs
## IA_Recuperation_Carac
func ia_recuperation_carac(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if p.ai_eat:
		p.recuperer_auto_vie()
		p.recuperer_auto_energie()
		p.recuperer_auto_magie()
		p.recuperer_auto_moral()
		if p.in_other_house:
			var hm: VendettaBuilding = _h(p.target_house_id)
			if hm.is_shop:
				if bool(VB.res(_bat_rf(hm.building_type)).get("edible", false)):
					hm.acheter(5, p)
					return
		elif not p.in_other_house:
			if p.is_inactif():
				if p.get_vie() < p.get_max_vie():
					if _ia_argent_besoin(i):
						_ia_ramasser_herbe(i)
						return
					elif trouver_maison_proche(p, i, 0, 1, 0):
						if _x >= 0:
							ia_aller_maison(i, _x)
							return
						else:
							_ia_ramasser_herbe(i)
							return
				if p.get_energie() < p.get_max_energie() * 0.5:
					if _ia_argent_besoin(i):
						_ia_cueillir_fruits(i)
						return
					elif trouver_maison_proche(p, i, 0, 2, 0):
						if _x >= 0:
							ia_aller_maison(i, _x)
							return
					else:
						_ia_cueillir_fruits(i)
						return
				if p.get_magie() < p.get_max_magie() * 0.5:
					if not _ia_argent_besoin(i):
						if trouver_maison_proche(p, i, 0, 3, 0):
							if _x >= 0:
								ia_aller_maison(i, _x)
								return
				if p.get_moral() < p.get_max_moral() * 0.5:
					if not _ia_argent_besoin(i):
						if trouver_maison_proche(p, i, 0, 4, 0):
							if _x >= 0:
								ia_aller_maison(i, _x)
								return
			if p.cost_res_idx >= 0:
				if p.get_ressource(p.cost_res_idx) < p.cost_res_qty:
					if _ia_argent_besoin(i):
						ia_chercher_ressource(i, p.cost_res_idx)
						return
					else:
						if trouver_maison_proche(p, i, p.cost_res_idx, 0, 0):
							if _x >= 0:
								ia_aller_maison(i, _x)
								return
						else:
							ia_chercher_ressource(i, p.cost_res_idx)
							return
	if p.is_inactif() and p.equip_level > 0:
		if _trouver_tresor_proche(p, i):
			if _x >= 0:  # VB: "X > 0" on a 1-based collection
				ia_aller_tresor(i, _x)
				return


## IA_Recuperation_CaracSimple
func ia_recuperation_carac_simple(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if p.ai_eat:
		p.recuperer_auto_vie()
		p.recuperer_auto_energie()
		p.recuperer_auto_magie()
		p.recuperer_auto_moral()
		if p.is_inactif():
			if p.get_vie() < p.get_max_vie():
				_ia_ramasser_herbe(i)
				return
			if p.get_energie() < p.get_max_energie() * 0.5:
				_ia_cueillir_fruits(i)
				return
		if p.cost_res_idx >= 0:
			if p.get_ressource(p.cost_res_idx) < p.cost_res_qty:
				ia_chercher_ressource(i, p.cost_res_idx)
				return


## IA_Depenser_Argent
func ia_depenser_argent(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var cond: bool = p.is_inactif() and not p.in_other_house and p.get_vie() == p.get_max_vie() \
		and p.get_energie() >= p.get_max_energie() * 0.5 and p.get_moral() >= p.get_max_moral() * 0.5 \
		and _ia_argent_riche(i) and not p._inv_actif(_n_inv(p) - 1)
	var trouve: bool = trouver_maison_proche(p, i, 0, 5, 0)  # always evaluated in VB
	if cond and trouve:
		if _x >= 0:
			ia_aller_maison(i, _x)


func _ia_ramasser_herbe(i: int) -> void:
	if INDICE_HERBE >= 0:
		ia_chercher_ressource(i, INDICE_HERBE)


func _ia_cueillir_fruits(i: int) -> void:
	if INDICE_FRUIT >= 0:
		ia_chercher_ressource(i, INDICE_FRUIT)


func _ia_couper_arbre(i: int) -> void:
	if INDICE_BOIS >= 0:
		ia_chercher_ressource(i, INDICE_BOIS)


func _ia_chercher_pierre(i: int) -> void:
	if INDICE_PIERRE >= 0:
		ia_chercher_ressource(i, INDICE_PIERRE)


## IA_ChercherMatieresPremiere
func ia_chercher_matieres_premiere(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	var t: int = h.building_type
	var mp1: int = _bat_mp(t, i)
	var mp2: int = _bat_mp(t, i)
	if (p.is_inactif() or p.action == 202) and not p.in_other_house and h.built \
			and (p.get_ressource(mp1) < MATIERE_PREMIERE_MIN or Alliages.est_materiau(mp1)) and mp2 >= 0:
		var mp: int = _bat_mp(t, i)
		if _res_recoltable(mp):
			ia_chercher_ressource(i, _bat_mp(t, i))
		elif (Alliages.est_materiau(mp) or Alliages.est_atelier(t)) and _f(p.fief_id).get_ressource(mp) >= 1.0 and _c(p.fief_id).is_visible():
			if not p.in_own_castle:   # once there, ia_travail buys: going in again would never end
				ia_rentrer_chateau(i, true)
		else:
			if p.get_argent() > 1:
				if trouver_maison_proche(p, i, _bat_mp(t, i), 0, 0):
					if _x >= 0:
						ia_aller_maison(i, _x)
				elif (quitter_batiment[i] and not p.action == 201
						and _f(p.fief_id).get_ressource(_bat_mp(t, i)) > MATIERE_PREMIERE_MIN
						and _c(p.fief_id).is_visible()) or _marches(p.fief_id).size() > 0:
					ia_rentrer_chateau(i, true)


func _ia_chercher_ressource_pour_construire(i: int) -> void:
	if batiment_a_construire[i] >= 0:
		for j in range(VB.n_res()):
			if _res_recoltable(j) and _p(i).get_ressource(j) < _bat_prix_res(batiment_a_construire[i], j):
				ia_chercher_ressource(i, j)
				break


## IA_Chercher_Ressource
func ia_chercher_ressource(i: int, type_ressource: int) -> void:
	ia_trouver_ressource(i, int(VB.res(type_ressource).get("terrain_res_type", -1)))


## IA_Trouver_Ressource
func ia_trouver_ressource(i: int, type_ressource: int) -> void:
	var S = _S()
	if S.resources.is_empty():
		return
	var p: VendettaCharacter = _p(i)
	var distance: int = (_monde_px_w() + _monde_px_h()) * int(DETOUR)
	if type_ressource == Peche.BANC and not Peche.il_y_en_a(S):
		return   # VB would send them to the first deposit
	var idx: int = 0
	for j in range(S.resources.size()):
		var r: ResourceNode = S.resources[j]
		if r.appearance != type_ressource:
			continue
		var d: float = _chemin_vers(p, r.x, r.y, _dist(p.x, p.y, r.x, r.y), distance)
		if distance > d:
			distance = VB.clng(d)
			idx = j
	p.aller_ressource(S.resources[idx], idx, AFF_RES_W, AFF_RES_H)


func _ia_acheter_ressources_pour_manger(i: int) -> void:
	if _ia_argent_besoin(i):
		return
	var p: VendettaCharacter = _p(i)
	var f: Fief = _f(p.fief_id)
	var nr: int = VB.n_res()
	for spec in [["get_moral", "get_max_moral", "gain_morale"], ["get_vie", "get_max_vie", "gain_hp"],
			["get_energie", "get_max_energie", "gain_energy"], ["get_magie", "get_max_magie", "gain_magic"]]:
		if float(p.call(spec[0])) < float(p.call(spec[1])):
			for j in range(nr - 1, -1, -1):
				if float(VB.res(j).get(spec[2], 0.0)) > 0.0:
					if not _res_recoltable(j):
						if j == Auberge.REPAS or (Peche.est_poisson(j) and f.get_ressource(j) < 1.0):
							continue   # too dear, no fish: the VB foods
						f.acheter(j, 0, p, true)
						return


func _ia_acheter_ressources_pour_travailler(i: int) -> void:
	var h: VendettaBuilding = _h(i)
	var mtb: int = h.building_type
	var p: VendettaCharacter = _p(i)
	if h.is_visible():
		if Alliages.actifs and Alliages.acheter_au_chateau(_f(p.fief_id), p, mtb):
			return
		if bool(_bat(mtb).get("is_factory", false)):
			for j in range(VB.n_res()):
				if Alliages.hors_echange(j):
					continue
				if not _res_recoltable(j):
					for k in range(_bat_n_obj(mtb)):
						if _obj_prix_res(_bat_obj(mtb, k), j) > 0.0:
							_f(p.fief_id).acheter(j, 0, p, true)
							break
		else:
			var mp: int = _bat_mp(mtb, i)
			if mp >= 0:
				var mp2: int = _bat_mp(mtb, i)
				if not _res_recoltable(mp2):
					_f(p.fief_id).acheter(_bat_mp(mtb, i), 0, p, true)


func _ia_acheter_ressources_pour_construire(i: int) -> void:
	var b: int = batiment_a_construire[i]
	if b >= 0:
		var p: VendettaCharacter = _p(i)
		for j in range(VB.n_res()):
			if _bat_prix_res(b, j) > p.get_ressource(j) and j != _bat_rf(_h(i).building_type) and not _res_recoltable(j):
				_f(p.fief_id).acheter(j, QUANTITE_MAX_TRANSFERT * VB.rnd(), p)


# ================================================================ equipment
func _equiper_un(p: VendettaCharacter, par_niveau: bool) -> void:
	var o: int = _inv_type(p, indice_objet)
	var od: Dictionary = VB.obj(o)
	if bool(od.get("usable", false)):
		if bool(od.get("single_use", false)):
			if p.is_in_combat():
				p.objet_equiper(indice_objet)
		else:
			p.objet_equiper(indice_objet)
		return
	var cat: int = int(od.get("category", 0))
	var slot: int = 0 if cat == 0 or cat == 1 else cat
	match cat:
		0:
			if not p._eq_actif(0) or not p._eq_actif(1):
				p.objet_equiper(indice_objet)
				return
		1:
			if not p._eq_actif(0):
				p.objet_equiper(indice_objet)
				return
			var hm: VendettaBuilding = _h(p.target_house_id)
			if p.in_other_house or (p.in_own_house and bool(_bat(hm.building_type).get("can_shoot", false))
					and int(od.get("bonus_range", 0)) > int(VB.of(p._eq_num(0), "bonus_range", 0))):
				p.objet_equiper(indice_objet)
				return
		_:
			if not p._eq_actif(cat):
				p.objet_equiper(indice_objet)
				return
	var eq_o: int = p._eq_num(slot)
	if par_niveau:
		var n1: int = p.get_niveau_comp_objets(int(od.get("skill_idx", 0)))
		var n2: int = p.get_niveau_comp_objets(int(VB.of(eq_o, "skill_idx", 0)))
		if n1 > n2:
			p.objet_equiper(indice_objet)
		elif n1 == n2:
			if int(od.get("sell_price", 0)) > int(VB.of(eq_o, "sell_price", 0)):
				p.objet_equiper(indice_objet)
	else:
		if int(od.get("sell_price", 0)) > int(VB.of(eq_o, "sell_price", 0)):
			p.objet_equiper(indice_objet)


## IA_Equiper
func ia_equiper(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if p.equip_level != 1 and p.equip_level != 2:
		return
	var n: int = VITESSE_EQUIPEMENT_COMBAT if p.is_in_combat() else VITESSE_EQUIPEMENT
	for _j in range(n + 1):
		if p._inv_actif(indice_objet):
			_equiper_un(p, p.equip_level == 2)
		indice_objet += 1
		if indice_objet > _n_inv(p) - 1:
			indice_objet = 0


## IA_Mort_Equiper
func ia_mort_equiper(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if p.equip_level > 0:
		for _j in range(VITESSE_EQUIPEMENT + 1):
			if p._inv_actif(indice_objet):
				if bool(VB.of(_inv_type(p, indice_objet), "usable_dead", false)):
					p.objet_equiper(indice_objet)
			indice_objet += 1
			if indice_objet > _n_inv(p) - 1:
				indice_objet = 0


# ================================================================ buildings
## Nombre_Total_Batiments (VB tests Persos(0).NumeroFief for every house)
func _nombre_total_batiments(numero_fief: int) -> int:
	var n: int = 0
	for _i in range(_S().houses.size()):
		if _p(0).fief_id == numero_fief:
			n += 1
	return n


func _nombre_batiments(type_batiment: int, numero_fief: int) -> int:
	var n: int = 0
	if type_batiment >= 0:
		for i in range(_S().houses.size()):
			if _h(i).building_type == type_batiment and _p(i).fief_id == numero_fief:
				n += 1
	return n


func _niveau(t: int) -> int:
	return int(_bat(t).get("level", 0))


## Choisir_Batiment
func choisir_batiment(numero_perso: int, numero_fief: int, niveau: int = -1) -> int:
	var nb: int = GameDB.buildings.size()
	var out: int = -1
	var p: VendettaCharacter = _p(numero_perso)
	var mt: int = _h(numero_perso).building_type
	var peche: bool = Peche.a_portee(_S(), numero_fief)
	if niveau == -1:
		niveau = 0
		var i: int = VB.vint(VB.rnd() * batiment_niveau_max) + 1
		var fin: int = _niveau(mt) + 1
		while i >= fin:
			if out == -1:
				out = choisir_batiment(numero_perso, numero_fief, i)
				if p.peut_construire_maison(out):
					i = 0
				else:
					out = -1
			i -= 1
	if _nombre_batiments(mt, numero_fief) > 1:
		for i in range(nb):
			if _nombre_batiments(i, numero_fief) == 0 and _niveau(i) < _niveau(mt) and (not Peche.est_pecherie(i) or peche) and not Alliages.a_part(i) and not Chasse.est_cabane(i):
				out = i
				break
	if out == -1:
		var k: int = 0
		for i in range(nb):
			if _niveau(i) == niveau and (not Peche.est_pecherie(i) or peche) and not Alliages.a_part(i) and not Chasse.est_cabane(i):
				k += 1
		k = VB.vint(VB.rnd() * k)
		var j: int = 0
		for i in range(nb):
			if _niveau(i) == niveau and (not Peche.est_pecherie(i) or peche) and not Alliages.a_part(i) and not Chasse.est_cabane(i):
				if j == k:
					out = i
					break
				j += 1
	elif int(_bat(out).get("age", 0)) - 1 > _f(numero_fief).age and p.peut_construire_maison(out) and not _h(numero_perso).is_visible():
		out = choisir_batiment(numero_perso, numero_fief, 0)
	return out


func _trouver_ressource_proche(perso: VendettaCharacter, n: int, type_ressource: int) -> bool:
	var S = _S()
	distance_ressource[n] = VB.clng(distance_ressource[n] + AFF_RES_W * VB.rnd() * 10)
	for i in range(S.resources.size()):
		var r: ResourceNode = S.resources[i]
		if r.resource_type == type_ressource and distance_ressource[n] >= _dist(perso.x, perso.y, r.x, r.y) and _a_portee(perso, r.x, r.y, _dist(perso.x, perso.y, r.x, r.y), distance_ressource[n]):
			_x = i
			distance_ressource[n] = 0
			return true
	return false


func _trouver_tresor_proche(perso: VendettaCharacter, n: int) -> bool:
	var S = _S()
	distance_tresor[n] = VB.clng(distance_tresor[n] + AFF_TRESOR_W * VB.rnd() * 10)
	if distance_tresor[n] > DISTANCE_TRESOR_MAX:
		distance_tresor[n] = 0
	else:
		for i in range(S.treasures.size()):
			var t: Treasure = S.treasures[i]
			if not t.ile and distance_tresor[n] >= _dist(perso.x, perso.y, t.x, t.y) and _a_portee(perso, t.x, t.y, _dist(perso.x, perso.y, t.x, t.y), distance_tresor[n]):
				_x = i
				distance_tresor[n] = 0
				return true
	return false


## IA_Trouver_Tresor
func ia_trouver_tresor(i: int) -> void:
	var S = _S()
	if S.treasures.size() > 0:
		var p: VendettaCharacter = _p(i)
		var distance: int = (_monde_px_w() + _monde_px_h()) * int(DETOUR)
		var idx: int = -1
		for j in range(S.treasures.size()):
			var t: Treasure = S.treasures[j]
			var d: float = _dist(p.x, p.y, t.x, t.y)
			if t.ile and (d > DISTANCE_TRESOR_MAX or Iles.gardee(S, Vector2(t.x, t.y))):
				continue   # its island keeps the secret
			d = _chemin_vers(p, t.x, t.y, d, distance)
			if distance > d:
				distance = VB.clng(d)
				idx = j
		if idx >= 0:
			p.aller_tresor(S.treasures[idx], idx, AFF_TRESOR_W, AFF_TRESOR_H)


## Trouver_Maison_Proche: result index in _x (VB ByRef X); -1 when not found.
func trouver_maison_proche(perso: VendettaCharacter, n: int, type_ressource: int, type_besoin: int, type_service: int) -> bool:
	var S: GameSimulation = _S()
	var mon_fief: int = _p(n).fief_id
	var out: bool = false
	_x = -1
	var ub: int = S.houses.size() - 1
	var i: int = 0
	while i <= nombre_recherche_par_tour:
		if indice_maison[n] > ub:
			distance_maison[n] = VB.clng(distance_maison[n] + DISTANCE_PALIER_RECHERCHE_MAISON)
			indice_maison[n] = 0
		var k: int = indice_maison[n]
		var h: VendettaBuilding = S.houses[k]
		var dm: int = distance_maison[n]
		var near: bool = absi(perso.x - h.x) < dm and absi(perso.y - h.y) < dm
		var same_fief: bool = S.characters[k].fief_id == mon_fief
		if not out and not (same_fief and near):
			pass   # every case below asks for both
		elif type_service > 0:
			out = h.service_type == type_service and h.built and h.get_stock() >= 1 and same_fief and near
		elif type_besoin == 5:
			out = h.is_factory and h.built and h.get_stock() >= 1 and same_fief and near
		elif h.is_shop or h.is_factory:
			if type_ressource == 0:
				var pbm: int = _bat_rf(h.building_type)
				if pbm >= 0 and pbm != Auberge.REPAS and type_besoin < 5 and h.built and h.get_stock() >= 1 and same_fief and near:
					var rd: Dictionary = VB.res(pbm)
					match type_besoin:
						1:
							if float(rd.get("gain_hp", 0.0)) > 0.0: out = true
						2:
							if float(rd.get("gain_energy", 0.0)) > 0.0: out = true
						3:
							if float(rd.get("gain_magic", 0.0)) > 0.0: out = true
						4:
							if float(rd.get("gain_morale", 0.0)) > 0.0: out = true
			elif _bat_rf(h.building_type) == type_ressource and h.built and h.get_stock() >= 1 and same_fief and near \
					and dm >= _dist(perso.x, perso.y, h.x, h.y):
				out = true
		if out:
			_x = k
			distance_maison[n] = VB.clng(DISTANCE_PALIER_RECHERCHE_MAISON)
			i = ub
		indice_maison[n] += 1
		i += 1
	return out


## Beyond a range, the way is about DETOUR times as long as it looks: such a goal
## is only better when nothing nearer is on this side (`mieux`: the best so far)
const DETOUR: float = 3.0

## The same for who looks for the nearest of all: beyond a range it counts for more
func _chemin_vers(p: VendettaCharacter, x: float, y: float, d: float, mieux: float) -> float:
	return d if d >= mieux or p.get_volant() or not _S().world.separes(p.x, p.y, x, y) else d * DETOUR


func _a_portee(p: VendettaCharacter, x: float, y: float, d: float, mieux: float) -> bool:
	return d * DETOUR < mieux or p.get_volant() or not _S().world.separes(p.x, p.y, x, y)


## Trouver_Emplacement_Maison -> [found, x, y]
func trouver_emplacement_maison(numero_joueur: int, type_maison: int) -> Array:
	var S = _S()
	var p: VendettaCharacter = _p(numero_joueur)
	var nf: int = p.fief_id
	if distance_obstacle.size() <= nf:
		distance_obstacle.resize(nf + 1)
	var bw: int = int(_bat(type_maison).get("width", 0))
	var bh: int = int(_bat(type_maison).get("height", 0))
	var tw: int = S.world.tile_w
	var th: int = S.world.tile_h
	if Peche.est_pecherie(type_maison):
		var rive: Array = Peche.emplacement(S, numero_joueur, bw, bh)
		if rive[0]:
			return rive
	var x: int = _h(numero_joueur).x
	var y: int = _h(numero_joueur).y
	if batissable(numero_joueur, type_maison, x, y, true):
		distance_obstacle[nf] = _c(nf).width
		return [true, x, y]
	var ancre := Vector2(p.x, p.y) if p.is_summon or not _c(nf).is_visible() else Vector2(_c(nf).x + _c(nf).width * 0.5, _c(nf).y + _c(nf).height)   # a village stays on its side of the mountains
	for _i in range(NOMBRE_RECHERCHES_EMPLACEMENT_MAISON + 1):
		distance_obstacle[nf] += tw
		var d: int = distance_obstacle[nf]
		var mk: Array[int] = _marches(nf)
		if p.is_summon:
			if _h(p.master_id).is_visible():
				var hm: VendettaBuilding = _h(p.master_id)
				x = VB.clng(hm.x + VB.rnd() * (d * 2 + hm.width) - d)
				y = VB.clng(hm.y + VB.rnd() * (d * 2 + hm.height) - d)
			else:
				var c: VendettaCharacter = _p(p.master_id)
				x = VB.clng(c.x + VB.rnd() * (d * 2 + c.width) - d)
				y = VB.clng(c.y + VB.rnd() * (d * 2 + c.height) - d)
		else:
			var r: float = VB.rnd()
			var cv: bool = _c(nf).is_visible()
			if (cv and r <= 1.0 / (mk.size() + 1)) or (not cv and mk.size() == 0):
				var cs: VendettaBuilding = _c(nf)
				x = VB.clng(cs.x + VB.rnd() * (d * 2 + cs.width) - d)
				y = VB.clng(cs.y + VB.rnd() * (d * 2 + cs.height) - d)
			else:
				var j: int = mk[VB.vint(VB.rnd() * mk.size())]
				var hj: VendettaBuilding = _h(j)
				x = VB.clng(hj.x + VB.rnd() * (d * 2 + hj.width) - d)
				y = VB.clng(hj.y + VB.rnd() * (d * 2 + hj.height) - d)
		if x < 0:
			x = VB.clng(VB.rnd() * tw)
		elif x > _monde_px_w() - bw:
			x = VB.clng(_monde_px_w() - bw - VB.rnd() * tw)
		if y < 0:
			y = VB.clng(VB.rnd() * tw)
		elif y > _monde_px_h() - bh:
			y = VB.clng(_monde_px_h() - bh - VB.rnd() * th)
		if batissable(numero_joueur, type_maison, x, y, true) and not S.world.separes(ancre.x, ancre.y, x + bw * 0.5, y + bh * 0.5):
			distance_obstacle[nf] = _c(nf).width
			return [true, x, y]
	return [false, x, y]


## IA_Travail
func ia_travail(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	if not p.is_inactif():
		return
	var h: VendettaBuilding = _h(i)
	var hm: VendettaBuilding = _h(p.target_house_id) if p.target_house_id >= 0 and p.target_house_id < _S().houses.size() else h
	if p.in_other_house and not quitter_batiment[i]:
		if hm.is_shop:
			if _bat_rf(hm.building_type) == _bat_mp(h.building_type, i):
				if Alliages.est_materiau(_bat_rf(hm.building_type)) or Alliages.est_atelier(h.building_type):
					hm.acheter(Alliages.quantite_boutique(p, h.building_type, _bat_rf(hm.building_type)), p)   # gold must be left for the other materials
				else:
					hm.acheter(0, p, true)
			else:
				hm.acheter(VB.vint(QUANTITE_MAX_TRANSFERT * VB.rnd()), p)
		elif hm.is_factory:
			_z = VB.vint(VB.rnd() * _bat_n_obj(hm.building_type))
			if hm.get_stock_objets(_z) > 0 and not p.objet_posseder(_bat_obj(hm.building_type, _z)):
				p.objet_acheter_maison(_z, hm)
		else:
			if hm.service_utilisable(p):
				hm.service_utiliser(p)
		_ia_sortir_batiment(i)
	elif p.in_own_house and not quitter_batiment[i]:
		ia_travailler_maison(i)
	elif ((p.in_other_castle or p.in_own_castle) and not quitter_batiment[i]) or (p.in_other_house and hm.is_market):
		ia_transaction_chateau(i)
		_ia_sortir_batiment(i)
	elif _ia_argent_besoin(i) and h.gold >= 1:
		ia_rentrer_maison(i)
	elif h.service_type == 2:
		if p.hp == p.get_vie():
			ia_agressif(i)
			ia_agressif(i)
			ia_agressif(i)
			if p.is_inactif():
				if h.gold > 0:
					ia_rentrer_maison(i)
	elif p.get_ressource(_bat_rf(h.building_type)) > MATIERE_PREMIERE_MIN and h.get_stock() < h.max_stock \
			and (_bat_rf(h.building_type) >= 0 or h.is_factory or h.service_type > 0):
		ia_rentrer_maison(i)
	else:
		var a: bool = _ia_stock_exedentaire(i)
		var b: bool = _ia_argent_besoin(i)
		var mp1: int = _bat_mp(h.building_type, i)
		var mp2: int = _bat_mp(h.building_type, i)
		var mp3: int = _bat_mp(h.building_type, i)
		var c: bool = p.get_ressource(mp1) <= 1 and mp2 >= 0
		var d: bool = _f(p.fief_id).get_ressource(mp3) >= 1
		var e: bool = _c(p.fief_id).is_visible() or _marches(p.fief_id).size() > 0
		if a or ((b or (c and d)) and e):
			if p.in_own_castle:
				ia_rentrer_maison(i)
			else:
				ia_rentrer_chateau(i, true)
		else:
			ia_agressif(i)


## IA_Travailler_Maison
func ia_travailler_maison(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	var t: int = h.building_type
	var age: int = _f(p.fief_id).age
	h.transfert_argent_prendre(0, p, true)
	if h.is_factory:
		var n: int = _bat_n_obj(t)
		var guard: int = 0
		while true:
			_z = VB.vint(VB.rnd() * n)
			guard += 1
			if int(VB.of(_bat_obj(t, _z), "age", 0)) - 1 <= age or guard > 100000:
				break
		_x = 0
		while _x <= n - 1:
			if h.get_stock_objets(_x) == 0 and p.peut_construire_objet(_x, h) and int(VB.of(_bat_obj(t, _x), "age", 0)) - 1 <= age:
				_z = _x
				break
			_x += 1
		if Alliages.actifs:
			_z = Alliages.a_fabriquer(p, h, age, _z)
		if p.peut_construire_objet(_z, h) and h.get_stock() < h.max_stock:
			p.creer_objet(_z, h)
		else:
			if _ia_argent_besoin(i) or h.get_stock() == h.max_stock:
				_x = 0
				while _x <= n - 1:
					if h.get_stock_objets(_x) >= 1:
						p.objet_ramasser_maison(_x, h)
						break
					_x += 1
			ia_rentrer_chateau(i, true)
	else:
		if h.is_shop and (h.get_stock() <= 1 or not _ia_argent_besoin(i)):
			if h.get_stock() == h.max_stock:
				ia_rentrer_chateau(i, true)
			else:
				h.transfert_stock_deposer(0.5 * p.get_ressource(_bat_rf(t)), p)
				ia_rentrer_chateau(i, true)
		else:
			ia_rentrer_chateau(i, true)


## IA_Transaction_Chateau
func ia_transaction_chateau(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	var vendus: int = 0
	if not h.is_shop or _ia_argent_besoin(i) or h.get_stock() >= h.max_stock - 1:
		if h.is_factory:
			var n: int = _bat_n_obj(h.building_type)
			_x = 0
			while _x <= _n_inv(p) - 1:
				if p._inv_actif(_x):
					_y = 0
					while _y <= n - 1:
						if _inv_type(p, _x) == _bat_obj(h.building_type, _y):
							p.objet_vendre_chateau(_x, _f(p.target_castle_id))
							vendus += 1
						_y += 1
				_x += 1
			if vendus == 0:
				if h.gold == 0 and h.get_stock() == 0 and not Grimoire.est_ecole(h.building_type):   # they come to buy their first vellum
					h.demolir(p)
		elif _bat_rf(h.building_type) >= 0:
			_f(p.fief_id).vendre(_bat_rf(h.building_type), 0, p, true)
	_ia_devenir_empereur(i)
	_ia_acheter_ressources_pour_manger(i)
	_ia_acheter_ressources_pour_travailler(i)
	if not _ia_argent_besoin(i):
		_ia_acheter_ressources_pour_construire(i)
	_ia_restaurer_chateau(i)
	_ia_sortir_batiment(i)


func _ia_restaurer_chateau(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var c: VendettaBuilding = _c(p.fief_id)
	if c.is_visible():
		if c.get_vie() < c.max_hp:
			var a: float = p.get_argent()
			_f(p.fief_id).restaurer_chateau(VB.vint(a - (a * c.get_vie() / c.max_hp)) + 1, p)


func _ia_devenir_empereur(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var nf: int = p.fief_id
	var f: Fief = _f(nf)
	if not _c(nf).is_visible() or f.emperor_id >= 0:
		return
	if p.get_argent() >= f.empereur_prix():
		f.empereur_changer(i, true)
	elif p.get_argent() + p.ressources_total_prix() + p.objets_total_prix() >= f.empereur_prix():
		var j: int = 0
		while true:
			f.vendre(j, 0, p, true)
			j += 1
			if j == p.resources.size() or p.get_argent() >= f.empereur_prix():
				break
		if p.get_argent() >= f.empereur_prix():
			f.empereur_changer(i, true)
		else:
			j = 0
			while true:
				if p._inv_actif(j):
					p.objet_vendre_chateau(j, f, true)
				j += 1
				if j == _n_inv(p) or p.get_argent() >= f.empereur_prix():
					break
			if p.get_argent() >= f.empereur_prix():
				f.empereur_changer(i, true)
			else:
				j = 0
				while true:
					if p._eq_actif(j):
						p.objet_ranger(j)
						p.objet_vendre_chateau(0, f, true)
					j += 1
					if j == p.equipped.size() or p.get_argent() >= f.empereur_prix():
						break


## IA_Vente_Surplus_Objets
func ia_vente_surplus_objets(i: int) -> void:
	var p: VendettaCharacter = _p(i)
	var hm_market: bool = p.in_other_house and _h(p.target_house_id).is_market
	if (p.in_own_castle or p.in_other_castle) or hm_market:
		for j in range(_n_inv(p) - 1, -1, -1):
			if p._inv_actif(j):
				var o: int = _inv_type(p, j)
				var cat: int = int(VB.of(o, "category", 0))
				var nt: int = p.objet_nombre_type(o)
				if not bool(VB.of(o, "single_use", false)) and ((nt > 1 and cat != 0) or (nt > 2 and cat == 0)):
					p.objet_vendre_chateau(j, _f(p.fief_id))


# ================================================================ obstacles
## Obstacle (indices are 0-based for treasures and decors in this port)
const MARGE_OBSTACLE: int = 64
const MARGE_IMAGE: int = 120     # the tallest creature, from its body

func obstacle(numero_joueur: int, x: int, y: int, largeur: int = 0, hauteur: int = 0, memoriser: bool = false) -> int:
	var S: GameSimulation = _S()
	var res: int = 0
	var pne: int = S.characters[numero_joueur].team_id
	# Read for everybody and everything, hundreds of times when a house looks
	# for its place: what is clearly elsewhere is left without a call. The
	# margin covers est_superpose, which takes widths for heights, and for the
	# mouse the picture of a creature, larger than its body
	var marge: int = MARGE_OBSTACLE if largeur > 1 else MARGE_IMAGE
	var image: int = -1
	var cote: int = maxi(largeur, hauteur)
	var gauche: int = x - marge
	var droite: int = x + largeur + marge
	var haut: int = y - marge
	var bas: int = y + cote + marge
	for i in range(S.characters.size()):
		var q: VendettaCharacter = S.characters[i]
		if q.team_id == pne or q.x > droite or q.y > bas or q.x + q.width < gauche or q.y + q.height < haut:
			continue
		if est_superpose(x, y, q.x, q.y, largeur, hauteur, q.width, q.height):
			if q.team_id != pne and q.is_attackable():
				if i != numero_joueur:
					res = 9
					if memoriser:
						indice_obstacle = i
					break
		elif image < 0 and i != numero_joueur and q.is_attackable() and Repaires.touche_image(S, q, x, y, largeur, hauteur):
			image = i
	if res == 0 and image >= 0:   # nobody's body there, only a picture
		res = 9
		if memoriser:
			indice_obstacle = image
	if res == 0 and S.treasures.size() > 0:
		for i in range(S.treasures.size()):
			var t: Treasure = S.treasures[i]
			if est_superpose(x, y, t.x, t.y, largeur, hauteur, AFF_TRESOR_W, AFF_TRESOR_H):
				res = 13
				if memoriser:
					indice_obstacle = i
				break
	if res == 0:
		for i in range(S.castles.size()):
			var c: VendettaBuilding = S.castles[i]
			if c.x > droite or c.y > bas or c.x + c.width < gauche or c.y + maxi(c.width, c.height) < haut:
				continue
			if est_superpose(x, y, c.x, c.y, largeur, hauteur, c.width, c.height) and c.is_visible():
				if _f(i).team_id == pne:
					if i == _p(numero_joueur).fief_id:
						res = 6
					else:
						res = 8
						if memoriser:
							indice_obstacle = i
				else:
					res = 11
					if memoriser:
						indice_obstacle = i
				break
	if res == 0:
		for i in range(S.houses.size()):
			var h: VendettaBuilding = S.houses[i]
			if h.x > droite or h.y > bas or h.x + h.width < gauche or h.y + maxi(h.width, h.height) < haut:
				continue
			if h.is_visible() and est_superpose(x, y, h.x, h.y, largeur, hauteur, h.width, h.height):
				if i == numero_joueur:
					res = 5 if (h.built and h.get_vie() == h.max_hp) else 4
				else:
					res = 7 if _p(i).team_id == pne else 10
				if memoriser:
					indice_obstacle = i
				break
	if res == 0:
		for i in range(S.resources.size()):
			var r: ResourceNode = S.resources[i]
			if r.x > droite or r.y > bas or r.x + AFF_RES_W < gauche or r.y + AFF_RES_H < haut:
				continue
			if est_superpose(x, y, r.x, r.y, largeur, hauteur, AFF_RES_W, AFF_RES_H):
				res = 1
				if memoriser:
					indice_obstacle = i
				break
	if res == 0:
		for i in range(S.decors.size()):
			var dc: Decor = S.decors[i]
			if dc.x > droite or dc.y > bas or dc.x + dc.width < gauche or dc.y + maxi(dc.width, dc.height) < haut:
				continue
			if est_superpose(x, y, dc.x, dc.y, largeur, hauteur, dc.width, dc.height):
				res = 16
				if memoriser:
					indice_obstacle = i
				break
	if res == 0:
		if not S.world.constructible(x, y, largeur, hauteur):
			res = 999
	return res


## Not VB, where anybody or anything in the way forbade to build: only the
## ground (mountains, water), castles, markets, lairs, decors and the houses of
## others do. People, animals and what lies on the ground do not, nor does the
## builder's own house when the new one takes its place (a tower does not).
## `gisements`: keep off the deposits too, for the computer choosing a place
func batissable(np: int, type_maison: int, x: int, y: int, gisements: bool = false) -> bool:
	var S: GameSimulation = _S()
	var bd: Dictionary = _bat(type_maison)
	var l: int = int(bd.get("width", 0))
	var h: int = int(bd.get("height", 0))
	if not S.world.constructible(x, y, l, h):
		return false
	var remplace: bool = int(bd.get("create_owner", -1)) < 0 or S.characters[np].is_summon
	for c: VendettaBuilding in S.castles:
		if c.is_visible() and est_superpose(x, y, c.x, c.y, l, h, c.width, c.height):
			return false
	for i in range(S.houses.size()):
		var m: VendettaBuilding = S.houses[i]
		if m.is_visible() and not (i == np and remplace) and est_superpose(x, y, m.x, m.y, l, h, m.width, m.height):
			return false
	for d: Decor in S.decors:
		if est_superpose(x, y, d.x, d.y, l, h, d.width, d.height):
			return false
	if gisements:
		if not Lieux.autour(S.world, Vector2(x + l * 0.5, y + h * 0.5), 60.0).is_empty():
			return false
		for r: ResourceNode in S.resources:
			if est_superpose(x, y, r.x, r.y, l, h, AFF_RES_W, AFF_RES_H):
				return false
	return true


## ObstacleMort
func obstacle_mort(numero_joueur: int, x: int, y: int, largeur: int = 0, hauteur: int = 0, memoriser: bool = false) -> int:
	var S = _S()
	var res: int = 0
	var pne: int = _p(numero_joueur).team_id
	for i in range(S.castles.size()):
		var c: VendettaBuilding = _c(i)
		if est_superpose(x, y, c.x, c.y, largeur, hauteur, c.width, c.height) and c.is_visible():
			if i == _p(numero_joueur).fief_id:
				res = 6
			if memoriser:
				indice_obstacle = i
			break
	if res == 0:
		for i in range(S.houses.size()):
			var h: VendettaBuilding = _h(i)
			if h.is_visible() and est_superpose(x, y, h.x, h.y, largeur, hauteur, h.width, h.height):
				if i == numero_joueur:
					if h.built and h.service_type == 1:
						res = 5
				else:
					if _p(i).team_id == pne and h.built and h.service_type == 1:
						res = 12
				if memoriser:
					indice_obstacle = i
				break
	if res == 0:
		for i in range(S.decors.size()):
			var dc: Decor = S.decors[i]
			if est_superpose(x, y, dc.x, dc.y, largeur, hauteur, dc.width, dc.height):
				if dc.name != "":
					res = 16
					if memoriser:
						indice_obstacle = i
					break
	return res


## ObstacleAmi
func obstacle_ami(numero_joueur: int, x: int, y: int) -> int:
	var S = _S()
	var pne: int = _p(numero_joueur).team_id
	for i in range(S.characters.size()):
		var q: VendettaCharacter = _p(i)
		if est_superpose(x, y, q.x, q.y, 0, 0, q.width, q.height):
			if q.team_id == pne and q.is_attackable() and i != numero_joueur:
				indice_obstacle = i
				return 1
	for i in range(S.houses.size()):
		var h: VendettaBuilding = _h(i)
		if h.is_visible() and _p(i).team_id == pne and i != numero_joueur \
				and est_superpose(x, y, h.x, h.y, 0, 0, h.width, h.height):
			indice_obstacle = i
			return 2
	for i in range(S.castles.size()):
		var c: VendettaBuilding = _c(i)
		if c.is_visible() and est_superpose(x, y, c.x, c.y, 0, 0, c.width, c.height):
			if i == _p(numero_joueur).fief_id:
				indice_obstacle = i
				return 3
			elif _f(i).team_id == pne:
				indice_obstacle = i
				return 4
			return 0
	return 0


## ObstacleEnnemi
func obstacle_ennemi(perso: VendettaCharacter, x: int, y: int, largeur: int = 0, hauteur: int = 0) -> bool:
	var S = _S()
	var pne: int = perso.team_id
	for i in range(S.characters.size()):
		var q: VendettaCharacter = _p(i)
		if est_superpose(x, y, q.x, q.y, largeur, hauteur, q.width, q.height) or Repaires.touche_image(S, q, x, y, largeur, hauteur):
			if q.team_id != pne and q.is_attackable():
				indice_obstacle = i
				return true
	return false


## Est_Superpose (keeps VB's use of the widths in the containment Y tests)
func est_superpose(x1: int, y1: int, x2: int, y2: int, l1: int = 0, h1: int = 0, l2: int = 0, h2: int = 0) -> bool:
	if l1 == 0 and h1 == 0:
		return x1 >= x2 and x1 <= x2 + l2 and y1 >= y2 and y1 <= y2 + h2
	var a: bool = ((x1 <= x2 and x2 <= x1 + l1) or (x1 <= x2 + l2 and x2 + l2 <= x1 + l1)) \
		and ((y1 <= y2 and y2 <= y1 + h1) or (y1 <= y2 + h2 and y2 + h2 <= y1 + h1))
	var b: bool = ((x2 <= x1 and x1 <= x2 + l2) or (x2 <= x1 + l1 and x1 + l1 <= x2 + l2)) \
		and ((y2 <= y1 and y1 <= y2 + h2) or (y2 <= y1 + h1 and y1 + h1 <= y2 + h2))
	var c: bool = x1 >= x2 and x1 + l1 <= x2 + l2 and y1 >= y2 and y1 + l1 <= y2 + l2
	var d: bool = x2 >= x1 and x2 + l2 <= x1 + l1 and y2 >= y1 and y2 + l2 <= y1 + l1
	var e: bool = (x1 < x2 and x1 + l1 > x2 + l2 and y2 < y1 and y1 + h1 < y2 + h2) \
		or (x2 < x1 and x2 + l2 > x1 + l1 and y1 < y2 and y2 + h2 < y1 + h1)
	return a or b or c or d or e


## ObstacleChateau (VB reads the module-level X/Y for the terrain test)
func obstacle_chateau(_numero_joueur: int, px: int, py: int, largeur: int, hauteur: int) -> bool:
	var S = _S()
	var res: bool = S.world.constructible(_x, _y, largeur, hauteur)
	for i in range(S.castles.size()):
		var c: VendettaBuilding = _c(i)
		if est_superpose(px, py, c.x, c.y, largeur, hauteur, c.width, c.height) and c.is_visible():
			res = true
			break
	return res


# ================================================================ ModIA2 (.ia scripted villagers)
var _x2: int = 0
var _y2: int = 0


## Charger_IA
func charger_ia(fichier: String) -> int:
	return AIScript.charger_ia(fichier)


## Comportement_IA2
func comportement_ia2(i: int, simple: bool = false) -> void:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	ia_poursuivre_fuyard(i)
	if p.action != 3 and p.action != 500:
		ia_recuperation_carac(i)
	if p.is_in_combat() or p.action in [2, 3, 102, 205, 500, 600]:
		return
	# A hero on its race's IA: nobody chose this trade, it must not cost the
	# player the objects, nor the house unless this IA built it
	var heros: bool = p.ia_par_defaut() != ""
	var garde: bool = heros and h.is_visible() and not h.par_ia
	if not heros:
		ia_vente_surplus_objets(i)
	if garde and batiment_a_construire[i] >= 0 and batiment_a_construire[i] != h.building_type:
		batiment_a_construire[i] = -1
		ressource_a_fabriquer[i] = -1
		objet_a_fabriquer[i] = -1
		ia_chercher_matieres_premiere(i)
		ia_travail(i)
		return
	var t: int = h.building_type
	if h.is_visible() and h.hp < h.max_hp:
		ia_rentrer_maison(i)
	elif batiment_a_construire[i] >= 0 and (t != batiment_a_construire[i] or not h.is_visible()):
		if p.peut_construire_maison(batiment_a_construire[i]):
			if _ia_changer_maison(i):
				if not simple:
					var r: Array = trouver_emplacement_maison(i, batiment_a_construire[i])
					_x2 = r[1]
					_y2 = r[2]
					if r[0]:
						h.creer(_x2, _y2, batiment_a_construire[i], i)
						h.par_ia = heros
		else:
			for j in range(VB.n_res()):
				if p.get_ressource(j) < _bat_prix_res(batiment_a_construire[i], j):
					_ia2_chercher_matieres_premiere(i, j, _bat_prix_res(batiment_a_construire[i], j))
					break
	elif _cond_ressource_maison(p, h):
		if p.get_ressource(_bat_mp(t, i)) <= 1:
			ia_chercher_ressource(i, _bat_mp(t, i))
		else:
			ia_rentrer_maison(i)
	elif ressource_a_fabriquer[i] >= 0:
		var raf: int = ressource_a_fabriquer[i]
		if p.get_ressource(raf) < quantite_a_fabriquer[i]:
			if _res_recoltable(raf):
				ia_chercher_ressource(i, raf)
			else:
				if h.is_visible() and _bat_rf(t) == raf:
					if not p.in_own_house:
						ia_rentrer_maison(i)
					elif _bat_mp(t, i) >= 0:
						if p.get_ressource(_bat_mp(t, i)) < 1:
							_ia2_chercher_matieres_premiere(i, _bat_mp(t, i), float(GameDB.persos_cfg.get("max_resources", 0)))
				elif p.action != 202 and p.action != 203:
					_ia2_chercher_matieres_premiere(i, raf, quantite_a_fabriquer[i])
		else:
			ressource_a_fabriquer[i] = -1
	elif objet_a_fabriquer[i] >= 0:
		if not p.action == 500:
			var oaf: int = objet_a_fabriquer[i]
			if p.objet_nombre_type(oaf) < quantite_a_fabriquer[i]:
				if h.is_visible():
					if not p.in_own_house:
						_ia2_chercher_objet(i, oaf, quantite_a_fabriquer[i])
						if p.is_inactif():
							ia_rentrer_maison(i)
					elif h.is_factory:
						for j in range(_bat_n_obj(t)):
							if _bat_obj(t, j) == oaf:
								if h.get_stock_objets(j) == 0:
									if p.peut_construire_objet(j, h):
										p.creer_objet(j, h)
									else:
										_ia2_chercher_objet(i, oaf, quantite_a_fabriquer[i])
								else:
									p.objet_ramasser_maison(j, h)
									objet_a_fabriquer[i] = -1
								break
					elif garde:
						objet_a_fabriquer[i] = -1
					elif _ia_changer_maison(i):
						h.demolir(p)
						comportement_ia2(i)
						batiment_a_construire[i] = -1
				else:
					_ia2_chercher_objet(i, oaf, quantite_a_fabriquer[i])
	else:
		_ia2_etapes(i)


func _cond_ressource_maison(p: VendettaCharacter, h: VendettaBuilding) -> bool:
	var t: int = h.building_type
	var rf: int = _bat_rf(t)
	var a: bool = h.is_visible() and rf >= 0 and p.get_ressource(rf) < p.get_max_ressources(rf)
	var mp1: int = _bat_mp(t, p.id)
	var mp2: int = _bat_mp(t, p.id)
	var mp3: int = _bat_mp(t, p.id)
	var rec: bool = false if mp1 == -1 else _res_recoltable(0 if mp2 == -1 else mp3)
	return a and rec


func _ia2_etapes(i: int) -> void:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	var numero_ia: int = charger_ia(IA_EMPEREUR) if p.emperor else p.ai_number
	if p.ia_par_defaut() != "":
		numero_ia = charger_ia(p.ia_par_defaut())
	var scr: AIScript = AIScript.get_ia(numero_ia)
	if scr == null:
		return
	var ep: int = _f(p.fief_id).age
	var garde: bool = p.ia_par_defaut() != "" and h.is_visible() and not h.par_ia   # the player's own house stays
	for j in range(scr.nombre_etapes(ep)):
		var st: Dictionary = scr.etape(ep, j)
		var val: int = int(st["value"])
		var qty: int = int(st["qty"])
		if int(st["type"]) in [1, 8]:
			val = Alliages.maison_voulue(S, p, Chasse.maison_voulue(S, Peche.maison_voulue(S, p.fief_id, Grimoire.maison_voulue(S, p, val))))
		elif int(st["type"]) == 2 and qty == 1 and Alliages.actifs:
			val = Alliages.mieux(S, p, val)
		if int(st["type"]) in [3, 4, 5, 6] and Alliages.actifs:   # equipped: something more before going on
			var extra: int = Sorts.a_acheter(S, p)
			if extra >= 0:
				_ia2_chercher_objet(i, extra, 1)
				return
		match int(st["type"]):
			0:
				if p.get_ressource(val) < qty:
					_ia2_chercher_matieres_premiere(i, val, qty)
					return
			1:
				if h.building_type != val and not garde:
					if batiment_a_construire[i] != val:
						_ia2_choisir_maison(i, val)
						return
			2:
				if p.objet_nombre_type(val) < qty:
					_ia2_chercher_objet(i, val, qty)
					return
			3:
				if h.is_visible():
					if _c(p.fief_id).is_visible() or _marches(p.fief_id).size() > 0:
						if scr.batiment_defini(ep) or garde:
							ia_chercher_matieres_premiere(i)
							ia_travail(i)
						else:
							batiment_a_construire[i] = choisir_batiment(i, p.fief_id, _niveau(h.building_type) + 1)
							if batiment_a_construire[i] >= 0:
								if int(_bat(batiment_a_construire[i]).get("age", 0)) - 1 > _f(p.fief_id).age:
									batiment_a_construire[i] = h.building_type
									ia_chercher_matieres_premiere(i)
									ia_travail(i)
							else:
								ia_chercher_matieres_premiere(i)
								ia_travail(i)
					else:
						ia_agressif(i)
				else:
					batiment_a_construire[i] = choisir_batiment(i, p.fief_id)
				return
			4:
				ia_agressif(i)
				ia_agressif(i)
				ia_agressif(i)
				return
			5, 6 when Tactique.niveau(S, p) > 0:   # wars are for the whole nation (Strategie): it stands guard
				ia_agressif(i)
				ia_agressif(i)
				ia_agressif(i)
				return
			5:
				if S.victoire.size() > 0 and S.victoire[0]:
					ia_agressif(i)
				elif not p.is_in_combat() and p.get_attaque() == p.get_max_attaque():
					ia_trouver_ennemi(i, false, false, false, false)
					if p.soldiers_count > 0:
						S.dialogue.ordonner_chargez(i)
					if not p.is_in_combat():
						ia_agressif(i)
				return
			6:
				if S.victoire.size() > 0 and S.victoire[0]:
					ia_agressif(i)
				elif not p.is_in_combat() and p.get_attaque() == p.get_max_attaque():
					ia_trouver_chateau_ennemi(i, false, false, false, false)
					if p.soldiers_count > 0:
						S.dialogue.ordonner_chargez(i)
					if not p.is_in_combat() and p.get_attaque() == p.get_max_attaque():
						ia_trouver_ennemi(i, false, false, false, false)
						if p.soldiers_count > 0:
							S.dialogue.ordonner_chargez(i)
						if not p.is_in_combat():
							ia_agressif(i)
				return
			7:
				match val:
					0: p.ai_pacific = true
					1: p.ai_pacific = false
					2:
						if _ia_donner(i, true, true, true): return
					3:
						if _ia_donner(i, true, false, false): return
					4:
						if _ia_donner(i, false, true, false): return
					5:
						if _ia_donner(i, false, false, true): return
					6:
						if _ia_invoquer(i): return
					7: p.ai_protector = true
					8: p.ai_protector = false
					9: p.ai_egoist = true
					10: p.ai_egoist = false
					11: p.equip_level = 0
					12: p.equip_level = 1
					13: p.equip_level = 2
			8:
				if p.get_argent() < qty:
					if h.is_visible() and (h.building_type == val or garde):
						if _c(p.fief_id).is_visible() or _marches(p.fief_id).size() > 0:
							ia_travail(i)
						else:
							ia_agressif(i)
					else:
						_ia2_choisir_maison(i, val)
					return
			9:
				if p.get_argent() < qty:
					if _c(p.fief_id).is_visible() or _marches(p.fief_id).size() > 0:
						if p.get_ressource(val) < p.get_max_ressources(val):
							ia_chercher_ressource(i, val)
						elif (p.in_other_castle or p.in_own_castle) or (p.in_other_house and _h(p.target_house_id).is_market):
							_f(p.fief_id).vendre(val, 0, p, true)
						else:
							ia_rentrer_chateau(i, true)
					else:
						ia_agressif(i)
					return


func _ia2_chercher_matieres_premiere(i: int, type_ressource: int, quantite: float) -> void:
	var p: VendettaCharacter = _p(i)
	if _res_recoltable(type_ressource):
		ia_chercher_ressource(i, type_ressource)
		ressource_a_fabriquer[i] = type_ressource
		quantite_a_fabriquer[i] = VB.clng(quantite)
		return
	if p.get_argent() > quantite * float(VB.res(type_ressource).get("sell_price", 0)):
		if p.action != 201 and p.action != 202 and not (p.in_other_house or p.in_own_castle or p.in_other_castle):
			if trouver_maison_proche(p, i, type_ressource, 0, 0):
				if _x >= 0:
					ia_aller_maison(i, _x)
				ressource_a_fabriquer[i] = type_ressource
				quantite_a_fabriquer[i] = VB.clng(quantite)
			elif _f(p.fief_id).get_ressource(_bat_mp(_h(i).building_type, i)) > quantite \
					and (_c(p.fief_id).is_visible() or _marches(p.fief_id).size() > 0):
				ia_rentrer_chateau(i, true)
				ressource_a_fabriquer[i] = type_ressource
				quantite_a_fabriquer[i] = VB.clng(quantite)
			else:
				ia2_fabriquer_ressource(i, type_ressource, quantite)
		else:
			var hm: VendettaBuilding = _h(p.target_house_id)
			if p.in_other_house and hm.is_shop:
				if hm.get_stock() >= 1:
					hm.acheter(quantite - p.get_ressource(type_ressource), p)
					ressource_a_fabriquer[i] = -1
				else:
					p.in_other_house = false
					_ia2_chercher_matieres_premiere(i, type_ressource, quantite)
			elif (p.in_other_castle or p.in_own_castle or (p.in_other_house and hm.is_market)) \
					and _f(p.fief_id).get_ressource(type_ressource) >= quantite:
				_f(p.fief_id).acheter(type_ressource, quantite - p.get_ressource(type_ressource), p)
				ressource_a_fabriquer[i] = -1
			else:
				ia2_fabriquer_ressource(i, type_ressource, quantite)
	else:
		ia2_fabriquer_ressource(i, type_ressource, quantite)


## IA2_Fabriquer_Ressource
func ia2_fabriquer_ressource(i: int, type_ressource: int, quantite: float) -> void:
	var p: VendettaCharacter = _p(i)
	var guard: int = 0
	while _res_mp(type_ressource) >= 0 and p.get_ressource(_res_mp(type_ressource)) < quantite and guard < 1000:
		type_ressource = _res_mp(type_ressource)
		guard += 1
	if _res_recoltable(type_ressource):
		ia_chercher_ressource(i, type_ressource)
	else:
		for j in range(GameDB.buildings.size()):
			if _bat_rf(j) == type_ressource:
				batiment_a_construire[i] = j
				break
	ressource_a_fabriquer[i] = type_ressource
	quantite_a_fabriquer[i] = VB.clng(quantite)


func _ia2_chercher_objet(i: int, type_objet: int, quantite: float) -> void:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	if p.action == 201:
		return
	if Alliages.est(type_objet) and not Alliages.en_vente(S, p, type_objet):
		objet_a_fabriquer[i] = -1   # sold to somebody else: nobody changes trade for it
		return
	var decision: bool = false
	if p.get_argent() >= int(VB.of(type_objet, "sell_price", 0)):
		for j in range(S.houses.size()):
			var hj: VendettaBuilding = _h(j)
			if hj.is_factory and _p(j).team_id == p.team_id:
				var found: bool = false
				for k in range(_bat_n_obj(hj.building_type)):
					if _bat_obj(hj.building_type, k) == type_objet and hj.get_stock_objets(k) >= quantite:
						if i == j and p.in_own_house:
							p.objet_ramasser_maison(k, hj)
							objet_a_fabriquer[i] = -1
						else:
							if p.in_other_house and p.target_house_id == j:
								p.objet_acheter_maison(k, hj)
								objet_a_fabriquer[i] = -1
							else:
								ia_aller_maison(i, j)
						decision = true
						found = true
						break
				if found:
					break
	var h: VendettaBuilding = _h(i)
	if not decision:
		if h.is_factory and h.get_stock() > 0:
			for j in range(h.nombre_stock_objet()):
				if h.get_stock_objets(j) > 0 and _bat_obj(h.building_type, j) == type_objet:
					ia_rentrer_maison(i)
					decision = true
	if not decision:
		objet_a_fabriquer[i] = type_objet
		quantite_a_fabriquer[i] = VB.clng(quantite)
		for j in range(VB.n_res()):
			if p.get_ressource(j) < _obj_prix_res(type_objet, j):
				_ia2_chercher_matieres_premiere(i, j, _obj_prix_res(type_objet, j))
				decision = true
				break
	if not decision:
		for j in range(GameDB.buildings.size()):
			if bool(_bat(j).get("is_factory", false)):
				var found2: bool = false
				for k in range(_bat_n_obj(j)):
					if _bat_obj(j, k) == type_objet:
						batiment_a_construire[i] = j
						objet_a_fabriquer[i] = type_objet
						quantite_a_fabriquer[i] = VB.clng(quantite)
						found2 = true
						break
				if found2:
					break


func _ia2_choisir_maison(i: int, type_batiment: int) -> void:
	var p: VendettaCharacter = _p(i)
	var b: Dictionary = _bat(type_batiment)
	var max_res: float = float(GameDB.persos_cfg.get("max_resources", 0))
	ressource_a_fabriquer[i] = -1
	if bool(b.get("is_factory", false)):
		var done: bool = false
		for j in range(VB.n_res()):
			if int(VB.res(j).get("age", 0)) <= _f(p.fief_id).age and not Alliages.hors_echange(j):
				for k in range(_bat_n_obj(type_batiment)):
					if _obj_prix_res(_bat_obj(type_batiment, k), j) > 0.0 and p.get_ressource(j) < max_res:
						ia2_fabriquer_ressource(i, j, max_res)
						done = true
						break
			if done:
				break
	elif int(b.get("service", 0)) != 0:
		var j2: int = int(VB.srv(int(b.get("service", 0))).get("raw_material", -1))
		if j2 >= 0 and p.get_ressource(j2) < p.get_max_ressources(j2):
			ia2_fabriquer_ressource(i, j2, p.get_max_ressources(j2))
	elif int(b.get("crafted_resource", -1)) >= 0:
		var j3: int = _res_mp(int(b.get("crafted_resource", -1)))
		if j3 >= 0 and p.get_ressource(j3) < p.get_max_ressources(j3) and not Alliages.est_atelier(type_batiment) and not Chasse.est_cabane(type_batiment):
			ia2_fabriquer_ressource(i, j3, p.get_max_ressources(j3))
	if ressource_a_fabriquer[i] == -1:
		batiment_a_construire[i] = type_batiment


func _ia_changer_maison(i: int) -> bool:
	var p: VendettaCharacter = _p(i)
	var h: VendettaBuilding = _h(i)
	if h.is_visible():
		if h.gold > 0 or (h.get_stock() > 0 and h.service_type == 0):
			if p.in_own_house:
				h.transfert_argent_prendre(0, p, true)
				if h.is_shop:
					h.transfert_stock_prendre(0, p, true)
				elif h.is_factory:
					for j in range(_bat_n_obj(h.building_type)):
						while h.get_stock_objets(j) >= 1 and not p.inventaire_plein():
							p.objet_ramasser_maison(j, h)
				return true
			else:
				ia_rentrer_maison(i)
				return false
		return true
	return true


## IA_Donner. VB declares IndiceCible As Boolean: storing an index turns it
## into True (-1) unless the index is 0, and "IndiceCible > -1" then only holds
## for False (0). Gifts therefore only ever go to Persos(0), as in the original.
func _ia_donner(i: int, donner_argent: bool = false, donner_ressources: bool = false, donner_objet: bool = false) -> bool:
	var S = _S()
	var p: VendettaCharacter = _p(i)
	var cible_b: int = -1  # Boolean: -1 = True, 0 = False
	if p.is_summon:
		var c: VendettaCharacter = _p(p.master_id)
		if c.is_alive() and _dist_p(c, p) <= 1024.0 and (c.is_visible() or c.in_own_house):
			cible_b = 0 if p.master_id == 0 else -1
	else:
		for _j in range(lperso + 1):
			var k: int = VB.vint(VB.rnd() * lperso)
			if S.combat.perso_allie(p, _p(k)):
				cible_b = 0 if k == 0 else -1
	if cible_b <= -1:
		return false
	var cible: int = 0
	var out: bool = false
	if donner_argent:
		if p.get_argent() >= 1:
			p.selected_gold = p.get_argent()
			out = true
	if donner_ressources:
		for j in range(VB.n_res()):
			if p.get_ressource(j) >= 1:
				if _p(cible).get_max_ressources(j) - _p(cible).get_ressource(j) > 1:
					p.ressources_prendre_tout()
					out = true
					break
	if donner_objet:
		if p.objet_nombre_total(true) >= 1:
			if not _p(cible).inventaire_plein():
				p.objet_prendre_premier()
				out = true
	if out:
		p.aller_donner(cible)
	return out


func _ia_invoquer(i: int) -> bool:
	var p: VendettaCharacter = _p(i)
	for j in range(_n_inv(p)):
		if p._inv_actif(j):
			if int(VB.of(_inv_type(p, j), "summon_race", -1)) >= 0:
				p.objet_equiper(j)
				if p.used_obj_idx >= 0:
					return true
	return false


# ================================================================ compatibility helpers
## Used by the scenario loader / tests: free spot for a building near a castle.
static func find_building_spot_near_castle(fief_id: int, w: int, h: int, sim) -> Vector2i:
	var c: VendettaBuilding = sim.castles[fief_id]
	for r in range(1, 40):
		for _k in range(24):
			var x: int = VB.clng(c.x + VB.rnd() * (r * 32 * 2 + c.width) - r * 32)
			var y: int = VB.clng(c.y + VB.rnd() * (r * 32 * 2 + c.height) - r * 32)
			if sim.world.constructible(x, y, w, h):
				var free: bool = true
				for b in sim.castles + sim.houses:
					if b.is_visible() and sim.ai.est_superpose(x, y, b.x, b.y, w, h, b.width, b.height):
						free = false
						break
				if free:
					return Vector2i(x, y)
	return Vector2i(c.x, c.y)
