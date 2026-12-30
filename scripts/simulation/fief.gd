class_name Fief
extends RefCounted
## Faithful port of ClsJeuFief.cls.

const QuantiteVieParArgent: float = 0.2
const VitesseTransaction: float = 0.02 / 4.0 / 4.0

var id: int = 0                      # Numero
var name: String = "Fief"            # Nom
var team_id: int = 1                 # NumeroEquipe
var people_idx: int = 0              # TypePeuple
var age: int = 0                     # Epoque
var changing_age: bool = false       # ChangerEpoque
var age_timer: int = 0               # TempsChangementEpoque (Long)
var age_timer_max: int = 0           # display only
var citizen_count: int = 0           # NombreCitoyens
var dead_count: int = 0              # NombreMorts
var emperor_id: int = -1             # Empereur
var gold: float = 0.0                # Argent
var resources: PackedFloat64Array = PackedFloat64Array()
var market_building_ids: Array[int] = []  # Marches (Collection)
# Not in VB: a monster lair (see Repaires)
var repaire: bool = false
var repaire_niveau: int = 0
var repaire_chef: int = -1           # character index of its boss
var repaire_vaincu: bool = false
var repaire_retour: int = 0          # duree_partie from which a fallen lair comes back elsewhere
var ile: int = -1                    # the guards of this treasure island (Iles), index in WorldMap.iles
var animaux: int = -1                # a herd of wild animals (Faune), index in ESPECES
var horde: bool = false              # the hidden fief of the world events (EvenementsMonde)
var convoi: Dictionary = {}           # a caravan on the way, or its bandits (Caravanes)
var convoi_route: Array[int] = []
var primes: Array[Dictionary] = []   # the bounty board of a kingdom with players (Primes)
# Not in VB: this kingdom's expedition against a lair (see Raids)
var raid_cible: int = -1             # fief index of the lair, -1: none
var raid_phase: int = 0
var raid_membres: Array[int] = []    # characters still in it
var raid_effectif: int = 0           # how many left home
var raid_x: int = 0                  # meeting point
var raid_y: int = 0
var raid_fin: int = 0                # duree_partie at which the phase ends
var cerveau: Dictionary = {}         # not in VB: what this nation wants and remembers (Strategie)


## Init
func init(i: int) -> void:
	id = i
	resources.resize(GameDB.resources.size())
	resources.fill(0.0)
	empereur_changer(-1)


func init_fief(p_id: int, p_people_idx: int, p_team: int, p_name: String = "") -> void:
	init(p_id)
	set_type_peuple(p_people_idx)
	team_id = p_team
	if p_name != "":
		name = p_name


func set_type_peuple(v: int) -> void:
	people_idx = v
	if v >= 0 and v < GameDB.peoples.size():
		name = str(GameDB.peoples[v].get("name", ""))


## 0..1 of the change to the next age (age_timer counts down). A save
## without age_timer_max uses the age's duration, as the status bar does.
func progression_epoque() -> float:
	if not changing_age:
		return 0.0
	var total: float = float(age_timer_max)
	if total <= 0.0 and age + 1 < GameDB.fief_ages.size():
		total = float(GameDB.fief_ages[age + 1].get("duration", 0)) * _age_coef()
	if total <= 0.0:
		return 0.0
	return clampf(1.0 - float(age_timer) / total, 0.0, 1.0)


## Changer_Epoque
func changer_epoque(chateau: VendettaBuilding) -> void:
	if not changing_age and age < GameDB.num_official_ages - 1:
		changing_age = true
		var bonus: int = int(GameDB.fief_ages[age + 1].get("castle_hp_bonus", 0))
		chateau.max_hp += bonus
		age_timer = VB.clng(float(GameDB.fief_ages[age + 1].get("duration", 0)) * _age_coef())
		age_timer_max = age_timer
		chateau.hp_regen_pool += bonus + 1


func _age_coef() -> float:
	var S = VB.sim
	if S != null:
		return float(S.age_speed_coef)
	return 1.0


## Transaction_Ressources
func transaction_ressources() -> void:
	if resources.count(0.0) == resources.size():
		return   # lairs, herds, markets: nothing to swap
	var imin: int = 0
	var imax: int = 0
	for i in range(resources.size()):
		if VB.vint(resources[i]) < VB.vint(resources[imin]) and int(VB.res(i).get("age", 0)) <= age and not Alliages.hors_echange(i):
			imin = i
	for i in range(resources.size()):
		if VB.vint(resources[i]) > VB.vint(resources[imax]) and not Alliages.hors_echange(i):   # the castle never swaps for them
			imax = i
	if resources.size() > 0 and absf(resources[imax] - resources[imin]) > 1.0:
		resources[imin] += VitesseTransaction * citizen_count
		resources[imax] -= VitesseTransaction * citizen_count


func tick_market_rebalance() -> void:
	transaction_ressources()


## Restaurer_Chateau (gives gold to the fief)
func restaurer_chateau(quantite: float, perso: VendettaCharacter, restaurer_max: bool = false) -> void:
	if restaurer_max or quantite > perso.get_argent():
		quantite = perso.get_argent()
	gold += quantite
	perso.set_argent(perso.get_argent() - quantite)


## Empereur_Changer
func empereur_changer(i: int, payer: bool = false) -> void:
	var S = VB.sim
	if i >= 0 and S != null:
		for j in range(S.characters.size()):
			var p: VendettaCharacter = S.characters[j]
			if p.fief_id == id:
				if i == j:
					p.set_empereur(true)
				elif p.emperor:
					p.set_empereur(false)
		if payer:
			S.characters[i].set_argent(S.characters[i].get_argent() - empereur_prix())
	emperor_id = i


func empereur_prix() -> int:
	if age >= 0 and age < GameDB.fief_ages.size():
		return int(GameDB.fief_ages[age].get("emperor_price", 0))
	return 0


## Restauration (every tick)
func restauration(chateau: VendettaBuilding) -> void:
	if chateau.get_vie() < chateau.max_hp:
		var q: float = chateau.max_hp - chateau.get_vie() + 1.0
		if q > gold * QuantiteVieParArgent:
			q = gold * QuantiteVieParArgent
		chateau.hp_regen_pool += q
		gold -= q / QuantiteVieParArgent
	if age < GameDB.num_official_ages - 1:
		age_timer -= 1
		if age_timer <= 0 and changing_age:
			age += 1
			changing_age = false


## Vendre
func vendre(indice_ressource: int, quantite: float, perso: VendettaCharacter, vendre_max: bool = false) -> void:
	if vendre_max or quantite > perso.get_ressource(indice_ressource):
		quantite = perso.get_ressource(indice_ressource)
	quantite = VB.vint(quantite)
	perso.set_ressource(indice_ressource, perso.get_ressource(indice_ressource) - quantite)
	resources[indice_ressource] += quantite
	perso.set_argent(perso.get_argent() + quantite * float(VB.res(indice_ressource).get("sell_price", 0.0)) * EvenementsMonde.coef_vente(VB.sim, id))


## Vendre_ObjetsSelectionnees
func vendre_objets_selectionnees(perso: VendettaCharacter) -> void:
	var S = VB.sim
	if perso.selected_gold > 0.0:
		restaurer_chateau(perso.selected_gold, perso)
	for i in range(GameDB.resources.size()):
		if perso.get_sel_res(i) > 0.0:
			vendre(i, perso.get_sel_res(i), perso)
	if perso.selected_obj_idx >= 0:
		if not bool(VB.of(perso.selected_obj_idx, "inseparable", false)):
			perso.objet_vendre_chateau(perso.selected_obj_idx, S.fiefs[perso.fief_id], false)
			perso.selected_obj_idx = -1
	perso.clear_selection()


## Acheter
func acheter(indice_ressource: int, quantite: float, perso: VendettaCharacter, acheter_max: bool = false) -> void:
	var coef: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0)) * EvenementsMonde.coef_achat(VB.sim, id)
	var pv: float = float(VB.res(indice_ressource).get("sell_price", 0.0))
	if acheter_max or perso.get_argent() < quantite * pv * coef:
		quantite = perso.get_argent() / (pv * coef) if pv * coef != 0.0 else INF
	if quantite > resources[indice_ressource]:
		quantite = resources[indice_ressource]
	if quantite > perso.get_max_ressources(indice_ressource) - VB.vint(perso.get_ressource(indice_ressource)):
		quantite = perso.get_max_ressources(indice_ressource) - VB.vint(perso.get_ressource(indice_ressource))
	quantite = VB.vint(quantite)
	perso.set_ressource(indice_ressource, perso.get_ressource(indice_ressource) + quantite)
	set_ressource(indice_ressource, get_ressource(indice_ressource) - quantite)
	perso.set_argent(perso.get_argent() - quantite * pv * coef)


func get_ressource(i: int) -> float:
	if i >= 0 and i < resources.size():
		return resources[i]
	return 0.0


func set_ressource(i: int, v: float) -> void:
	if i < 0 or i >= resources.size():
		return
	resources[i] = v
	if resources[i] < 0.0:
		resources[i] = 0.0


func get_resource(i: int) -> float:
	return get_ressource(i)


func set_resource(i: int, v: float) -> void:
	set_ressource(i, v)


func add_resource(i: int, d: float) -> void:
	set_ressource(i, get_ressource(i) + d)


## Marches_Actualiser
func marches_actualiser() -> void:
	var S = VB.sim
	for i in range(S.houses.size()):
		if S.houses[i].is_market and S.houses[i].built:
			if S.characters[i].team_id == team_id:
				marches_ajouter(i)


## Marches_Ajouter (VB adds the index once per same-team fief, to this fief only)
func marches_ajouter(indice: int) -> void:
	var S = VB.sim
	for f in S.fiefs:
		if f.team_id == team_id:
			market_building_ids.append(indice)


## Marches_Supprimer
func marches_supprimer(indice: int) -> void:
	var S = VB.sim
	for f in S.fiefs:
		if f.team_id == team_id:
			var k: int = f.market_building_ids.find(indice)
			if k >= 0:
				f.market_building_ids.remove_at(k)


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "team_id": team_id, "people_idx": people_idx, "age": age,
		"changing_age": changing_age, "age_timer": age_timer, "age_timer_max": age_timer_max,
		"citizen_count": citizen_count, "dead_count": dead_count, "emperor_id": emperor_id,
		"gold": gold, "resources": Array(resources), "markets": market_building_ids.duplicate(),
		"repaire": repaire, "horde": horde, "ile": ile, "animaux": animaux, "repaire_niveau": repaire_niveau,
		"repaire_chef": repaire_chef, "repaire_vaincu": repaire_vaincu, "repaire_retour": repaire_retour,
		"raid_cible": raid_cible, "raid_phase": raid_phase, "raid_membres": raid_membres.duplicate(),
		"raid_effectif": raid_effectif, "raid_x": raid_x, "raid_y": raid_y, "raid_fin": raid_fin, "primes": primes.duplicate(true),
		"cerveau": cerveau.duplicate(true), "convoi": convoi.duplicate(true), "convoi_route": convoi_route.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	id = int(d.get("id", 0))
	resources.resize(GameDB.resources.size())
	resources.fill(0.0)
	people_idx = int(d.get("people_idx", 0))
	name = str(d.get("name", ""))
	team_id = int(d.get("team_id", 1))
	age = int(d.get("age", 0))
	changing_age = bool(d.get("changing_age", false))
	age_timer = int(d.get("age_timer", 0))
	age_timer_max = int(d.get("age_timer_max", 0))
	citizen_count = int(d.get("citizen_count", 0))
	dead_count = int(d.get("dead_count", 0))
	emperor_id = int(d.get("emperor_id", -1))
	gold = float(d.get("gold", 0.0))
	repaire = bool(d.get("repaire", false))
	horde = bool(d.get("horde", false))
	ile = int(d.get("ile", -1))
	animaux = int(d.get("animaux", -1))
	repaire_niveau = int(d.get("repaire_niveau", 0))
	repaire_chef = int(d.get("repaire_chef", -1))
	repaire_vaincu = bool(d.get("repaire_vaincu", false))
	repaire_retour = int(d.get("repaire_retour", 0))
	raid_cible = int(d.get("raid_cible", -1))
	raid_phase = int(d.get("raid_phase", 0))
	raid_membres.clear()
	for v in d.get("raid_membres", []):
		raid_membres.append(int(v))
	raid_effectif = int(d.get("raid_effectif", 0))
	raid_x = int(d.get("raid_x", 0))
	raid_y = int(d.get("raid_y", 0))
	raid_fin = int(d.get("raid_fin", 0))
	primes = Primes.lire(d.get("primes", []))
	convoi = Caravanes.lire(d.get("convoi", {}))
	cerveau = Strategie.lire(d.get("cerveau", {}))
	convoi_route.clear()
	for v in d.get("convoi_route", []):
		convoi_route.append(int(v))
	var ra: Array = d.get("resources", [])
	for i in range(mini(resources.size(), ra.size())):
		resources[i] = float(ra[i])
	market_building_ids.clear()
	for v in d.get("markets", []):
		market_building_ids.append(int(v))
