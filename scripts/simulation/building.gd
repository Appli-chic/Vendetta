class_name VendettaBuilding
extends RefCounted
## Faithful port of ClsJeuBatiment.cls. Used for houses (Maisons, index-aligned
## with characters) and castles (Chateaux, index-aligned with fiefs).

const CoefDepartVie: float = 0.09
const VitesseRecuperationVie: float = 0.1
const CoefRecyclage: float = 0.5

var id: int = 0                      # Numero (houses: owner index; castles: 0 in VB)
var numero: int = 0                  # raw VB Numero (castles keep 0)
var is_castle: bool = false
var fief_id: int = 0                 # castles: index in Fiefs
var x: int = 0                       # PositionX
var y: int = 0                       # PositionY
var width: int = 64                  # Largeur
var height: int = 64                 # Hauteur
var entry_x: int = 0                 # EntreePositionX
var entry_y: int = 0                 # EntreePositionY
var built: bool = false              # Construit
var under_construction: bool = false # EnConstruction
var hp: float = 0.0                  # Vie
var hp_regen_pool: float = 0.0       # RecuperationVie
var par_ia: bool = false             # not in VB: built by the "mode auto" of a hero, which may replace it
var eteinte: bool = false            # not in VB: the rain put its fire out (Saisons)
var max_hp: int = 0                  # MaxVie
var gold: float = 0.0                # Argent
var stock: float = 0.0               # Stock
var max_stock: float = 0.0           # MaxStock
var stock_cuir: float = 0.0          # not in VB: the leather of a hunter's cabin (Chasse)
var crafted_object_stock: Array[float] = [0.0]  # StockObjets
var house_inventory: Array[int] = [] # ObjetsInventaire (-1 = empty)
var is_shop: bool = false            # Magasin
var is_factory: bool = false         # Fabrique
var service_type: int = 0            # Service
var is_market: bool = false          # Marche
var anim_frame: int = 0              # NumeroAnimation
var building_type: int = 0           # TypeBatiment
var can_shoot: bool = false          # Tir

var owner_id: int:
	get:
		return id

## Kept for UI compatibility (VB has no craft queue: crafting is Perso.IndiceObjet).
var craft_queue: Array[int] = []


func _init() -> void:
	var n: int = int(GameDB.persos_cfg.get("house_inv_slots", 32))
	house_inventory.resize(n)
	house_inventory.fill(-1)


func _S():
	return VB.sim


## Creer
func creer(px: int, py: int, batiment: int, indice_perso: int) -> void:
	var S = VB.sim
	var perso: VendettaCharacter = S.characters[indice_perso]
	var bd: Dictionary = VB.bat(batiment)
	var spec0: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	if int(bd.get("create_owner", -1)) >= 0 and not perso.is_summon:
		var i: int = S.capacities.creer_invocation(int(bd.get("create_owner", -1)), 1, numero, -1)
		S.houses[i].creer(px, py, batiment, i)
	else:
		if built:
			demolir(perso, true)
		x = px
		y = py
		set_type_batiment(batiment)
		stock_cuir = 0.0
		can_shoot = bool(bd.get("can_shoot", false))
		built = false
		par_ia = false
		max_hp = VB.clng(((perso.special_skills[0] - spec0) / spec0 * 0.5 + 1.0) * int(bd.get("max_hp", 0)))
		hp = max_hp * CoefDepartVie
		gold = 0.0
		stock = 0.0
		max_stock = VB.vint(float(bd.get("max_stock", 0.0)) * perso.get_niveau_comp_speciales(0) / spec0)
		house_inventory.fill(-1)
		perso.craft_progress = 0.0
		perso.set_visible(true)
		perso.rentrer_maison(self)
	if not perso.is_summon:
		perso.set_argent(perso.get_argent() - float(bd.get("price_gold", 0)))
		var pr: Dictionary = bd.get("price_resources", {})
		for i in range(GameDB.resources.size()):
			perso.set_ressource(i, perso.get_ressource(i) - float(VB.dget(pr, i, 0)))


## Definir_TypeBatiment (Let)
func set_type_batiment(batiment: int) -> void:
	var bd: Dictionary = VB.bat(batiment)
	width = int(bd.get("width", 0))
	height = int(bd.get("height", 0))
	entry_x = int(bd.get("entry_x", 0))
	entry_y = int(bd.get("entry_y", 0))
	building_type = batiment
	is_shop = bool(bd.get("is_shop", false))
	is_factory = bool(bd.get("is_factory", false))
	service_type = int(bd.get("service", 0))
	is_market = bool(bd.get("is_market", false))
	var n: int = 1
	if is_factory:
		n = maxi(1, (bd.get("crafted_objects", []) as Array).size())
	if crafted_object_stock.size() != n:
		crafted_object_stock.resize(n)
		crafted_object_stock.fill(0.0)


## Restauration
func restauration() -> void:
	if hp_regen_pool >= VitesseRecuperationVie:
		set_vie(hp + VitesseRecuperationVie)
		hp_regen_pool -= VitesseRecuperationVie
	else:
		hp_regen_pool = 0.0


## Demolir
func demolir(perso: VendettaCharacter, maison_principale: bool = false) -> void:
	var S = VB.sim
	var ih: int = perso.target_house_id
	var occ: VendettaCharacter = S.characters[ih] if ih >= 0 and ih < S.characters.size() else null
	if perso.in_other_house and occ != null and occ.master_id == perso.id and not maison_principale:
		S.houses[ih].demolir(occ)
		if occ.is_alive():
			S.combat.perso_tuer_perso(perso, occ)
			occ.set_vivant(false)
	elif max_hp > 0:
		var bd: Dictionary = VB.bat(building_type)
		perso.set_argent(perso.get_argent() + float(bd.get("price_gold", 0)) * CoefRecyclage * hp / max_hp)
		var pr: Dictionary = bd.get("price_resources", {})
		for i in range(GameDB.resources.size()):
			var p: float = float(VB.dget(pr, i, 0))
			if p > 0.0:
				perso.set_ressource(i, perso.get_ressource(i) + p * CoefRecyclage * hp / max_hp)
		if perso.in_own_house:
			perso.in_own_house = false
			perso.action = 0
		S.combat.perso_demolir_batiment(perso, self)
		set_vie(0.0)
	for i in range(crafted_object_stock.size()):
		crafted_object_stock[i] = 0.0


func transfert_argent_prendre(quantite: float, perso: VendettaCharacter, transfert_max: bool = false) -> void:
	if transfert_max or quantite > gold:
		quantite = gold
	perso.set_argent(perso.get_argent() + quantite)
	gold -= quantite


func transfert_argent_deposer(quantite: float, perso: VendettaCharacter, transfert_max: bool = false) -> void:
	if transfert_max or quantite > perso.get_argent():
		quantite = perso.get_argent()
	perso.set_argent(perso.get_argent() - quantite)
	gold += quantite


func _res_fab() -> int:
	return int(VB.bat(building_type).get("crafted_resource", -1))


func transfert_stock_prendre(quantite: float, perso: VendettaCharacter, transfert_max: bool = false) -> void:
	var r: int = _res_fab()
	if transfert_max or quantite > stock:
		quantite = stock
	if quantite > perso.get_max_ressources(r) - VB.vint(perso.get_ressource(r)):
		quantite = perso.get_max_ressources(r) - VB.vint(perso.get_ressource(r))
	quantite = VB.vint(quantite)
	perso.set_ressource(r, perso.get_ressource(r) + quantite)
	stock -= quantite


func transfert_stock_deposer(quantite: float, perso: VendettaCharacter, transfert_max: bool = false) -> void:
	var r: int = _res_fab()
	if transfert_max or quantite > perso.get_ressource(r):
		quantite = perso.get_ressource(r)
	if quantite > max_stock - stock:
		quantite = max_stock - stock
	quantite = VB.vint(quantite)
	perso.set_ressource(r, perso.get_ressource(r) - quantite)
	stock += quantite


## Acheter (buy the produced resource)
func acheter(quantite: float, perso: VendettaCharacter, acheter_max: bool = false) -> void:
	var S = VB.sim
	var r: int = _res_fab()
	var coef: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
	var pu: int = perso.prix_marchandee(float(VB.res(r).get("sell_price", 0.0)) * coef)
	if acheter_max or perso.get_argent() < quantite * pu:
		quantite = perso.get_argent() / pu if pu != 0 else INF
	if quantite > stock:
		quantite = stock
	if quantite > perso.get_max_ressources(r) - VB.vint(perso.get_ressource(r)):
		quantite = perso.get_max_ressources(r) - VB.vint(perso.get_ressource(r))
	quantite = VB.vint(quantite)
	perso.set_ressource(r, perso.get_ressource(r) + quantite)
	stock -= quantite
	var prix: int = VB.clng(quantite * pu)
	perso.set_argent(perso.get_argent() - prix)
	gold += prix
	S.ajouter_degat(x + width / 2.0, y, prix, 2)
	perso.gestion_niveau_comp_speciale(3, prix)


func service_utilisable(perso: VendettaCharacter) -> bool:
	return not (service_type == 1 and perso.is_alive()) \
		and (perso.get_argent() >= perso.prix_marchandee(float(VB.srv(service_type).get("price", 0.0))) or perso.id == numero) \
		and stock >= 1.0


## Service_Utiliser
func service_utiliser(perso: VendettaCharacter, score: float = 0.0, experience: bool = false) -> void:
	var S = VB.sim
	var sd: Dictionary = VB.srv(service_type)
	match service_type:
		1:
			perso.set_vivant(true)
			perso.hp = float(sd.get("coefficient", 0.0)) * perso.get_max_vie()
			stock -= 1.0
		2:
			gold += score
			if experience:
				perso.gestion_niveau_prime(score)
			S.ajouter_degat(x + width / 2.0, y, score, 2)
	if perso.id != numero:
		var prix: int = perso.prix_marchandee(float(sd.get("price", 0.0)))
		perso.set_argent(perso.get_argent() - prix)
		gold += prix
		S.ajouter_degat(x + width / 2.0, y, prix, 2)
		perso.gestion_niveau_comp_speciale(3, prix)
	if int(sd.get("effect", -1)) >= 0:
		S.activer_effet(int(sd.get("effect", -1)), x, y, width, height)


func is_visible() -> bool:
	return hp > 0.0


## Definir_Vie (Get)
func get_vie() -> float:
	if hp + hp_regen_pool > max_hp:
		return float(max_hp)
	return hp + hp_regen_pool


func effective_hp() -> float:
	return get_vie()


## Definir_Vie (Let)
func set_vie(valeur: float) -> void:
	var S = VB.sim
	hp = valeur
	var bd: Dictionary = VB.bat(building_type)
	if hp >= max_hp:
		hp = float(max_hp)
		under_construction = false
		if not built:
			built = true
			if is_market and S != null:
				S.fiefs[S.characters[numero].fief_id].marches_ajouter(numero)
			if int(bd.get("gain_object", -1)) >= 0 and S != null:
				S.characters[numero].objet_ajouter_inventaire(int(bd.get("gain_object", -1)), true)
	elif hp <= 0.0:
		under_construction = false
		hp_regen_pool = 0.0
		if built:
			built = false
			if is_market and S != null:
				S.fiefs[S.characters[numero].fief_id].marches_supprimer(numero)
		if int(bd.get("lose_object", -1)) >= 0 and S != null:
			S.characters[numero].objet_supprimer(int(bd.get("lose_object", -1)))
	else:
		under_construction = true


func set_hp(val: float, _sim = null) -> void:
	set_vie(val)


## Etat
func get_visual_state() -> int:
	var stages: int = int(VB.bat(building_type).get("build_stages", 0))
	if built:
		if (is_shop or is_factory or (service_type != 0 and max_stock > 0.0)) and stock < 1.0:
			return stages - 1
		return stages
	return VB.vint(hp / max_hp * stages) if max_hp != 0 else 0


func step_animation() -> void:
	anim_frame += 1
	if anim_frame > int(VB.bat(building_type).get("anim_frames", 1)) - 1:
		anim_frame = 0


func get_stock() -> float:
	return stock


func set_stock(v: float) -> void:
	stock = v
	if stock > max_stock:
		stock = max_stock


func get_stock_objets(i: int) -> float:
	if i >= 0 and i < crafted_object_stock.size():
		return crafted_object_stock[i]
	return 0.0


func set_stock_objets(i: int, v: float) -> void:
	# a house saved before its trade had more objects
	if is_factory and i >= crafted_object_stock.size() and i < (VB.bat(building_type).get("crafted_objects", []) as Array).size():
		crafted_object_stock.resize(i + 1)
	if i < 0 or i >= crafted_object_stock.size():
		return
	stock = stock + v - crafted_object_stock[i]
	crafted_object_stock[i] = v


## Definir_Nombre_Stock_Objet (factories: NombreObjetsFabriques - 1, else 0)
func nombre_stock_objet() -> int:
	return crafted_object_stock.size() - 1


func nombre_objets_deposes() -> int:
	var n: int = 0
	for v in house_inventory:
		if v >= 0:
			n += 1
	return n


func entry_world_pos(char_w: int, char_h: int) -> Vector2:
	return Vector2(
		VB.clng(x + width / 2.0 - char_w / 2.0 + entry_x),
		VB.clng(y + height / 2.0 - char_h / 2.0 + entry_y))


# -------- castle setup (ModGenererMonde.Placer_Chateaux)
func init_as_castle(p_fief_id: int, p_people_idx: int, _p_team_id: int, px: int, py: int, start_age: int) -> void:
	is_castle = true
	id = p_fief_id
	numero = 0
	fief_id = p_fief_id
	building_type = 0
	x = px
	y = py
	var ppl: Dictionary = GameDB.peoples[p_people_idx] if p_people_idx >= 0 and p_people_idx < GameDB.peoples.size() else {}
	max_hp = int(ppl.get("castle_max_hp", 0))
	width = int(ppl.get("castle_w", 0))
	height = int(ppl.get("castle_h", 0))
	entry_x = int(ppl.get("castle_entry_x", 0))
	entry_y = int(ppl.get("castle_entry_y", 0))
	for j in range(0, start_age + 1):
		if j < GameDB.fief_ages.size():
			max_hp += int(GameDB.fief_ages[j].get("castle_hp_bonus", 0))
	set_vie(float(max_hp))


func setup_type(b_type: int, p_owner_id: int, _p_fief_id: int, _p_team_id: int, px: int, py: int) -> void:
	id = p_owner_id
	numero = p_owner_id
	x = px
	y = py
	set_type_batiment(b_type)


# -------- house inventory helpers (ints, like VB)
func add_house_inventory(obj_idx: int) -> bool:
	for i in range(house_inventory.size()):
		if house_inventory[i] == -1:
			house_inventory[i] = obj_idx
			return true
	return false


func remove_house_inventory(slot_idx: int, _qty: int = 1) -> int:
	if slot_idx < 0 or slot_idx >= house_inventory.size():
		return -1
	var oi: int = house_inventory[slot_idx]
	house_inventory[slot_idx] = -1
	return oi


func to_dict() -> Dictionary:
	return {
		"id": id, "numero": numero, "is_castle": is_castle, "fief_id": fief_id,
		"building_type": building_type, "x": x, "y": y, "width": width, "height": height,
		"entry_x": entry_x, "entry_y": entry_y, "hp": hp, "max_hp": max_hp,
		"hp_regen_pool": hp_regen_pool, "built": built, "under_construction": under_construction,
		"stock": stock, "max_stock": max_stock, "gold": gold, "can_shoot": can_shoot,
		"crafted_object_stock": crafted_object_stock.duplicate(),
		"house_inventory": house_inventory.duplicate(),
		"anim_frame": anim_frame, "eteinte": eteinte, "par_ia": par_ia, "stock_cuir": stock_cuir,
	}


func from_dict(d: Dictionary) -> void:
	id = int(d.get("id", 0))
	numero = int(d.get("numero", id))
	is_castle = bool(d.get("is_castle", false))
	fief_id = int(d.get("fief_id", 0))
	if not is_castle:
		set_type_batiment(int(d.get("building_type", 0)))
	building_type = int(d.get("building_type", 0))
	x = int(d.get("x", 0)); y = int(d.get("y", 0))
	width = int(d.get("width", width)); height = int(d.get("height", height))
	entry_x = int(d.get("entry_x", entry_x)); entry_y = int(d.get("entry_y", entry_y))
	hp = float(d.get("hp", 0.0)); max_hp = int(d.get("max_hp", 0))
	hp_regen_pool = float(d.get("hp_regen_pool", 0.0))
	built = bool(d.get("built", false)); under_construction = bool(d.get("under_construction", false))
	stock = float(d.get("stock", 0.0)); max_stock = float(d.get("max_stock", 0.0))
	gold = float(d.get("gold", 0.0)); can_shoot = bool(d.get("can_shoot", false))
	anim_frame = int(d.get("anim_frame", 0))
	eteinte = bool(d.get("eteinte", false))
	par_ia = bool(d.get("par_ia", false))
	stock_cuir = float(d.get("stock_cuir", 0.0))
	var cs: Array = d.get("crafted_object_stock", [])
	if not cs.is_empty():
		crafted_object_stock.resize(cs.size())
		for i in range(cs.size()):
			crafted_object_stock[i] = float(cs[i])
	var hi: Array = d.get("house_inventory", [])
	for i in range(mini(house_inventory.size(), hi.size())):
		house_inventory[i] = int(hi[i]["obj_idx"]) if hi[i] is Dictionary else int(hi[i])


# ================================================================= network
# As VendettaCharacter.changements: the fields of to_dict, compared in one go
const _CLES_RESEAU: Array[String] = [
	"id", "numero", "is_castle", "fief_id", "building_type", "x", "y", "width", "height", "entry_x", "entry_y", "hp",
	"max_hp", "hp_regen_pool", "built", "under_construction", "stock", "max_stock", "gold", "can_shoot", "anim_frame",
	"eteinte", "par_ia", "stock_cuir",
	"crafted_object_stock", "house_inventory",
]


func _valeurs_reseau() -> Array:
	return [
		id, numero, is_castle, fief_id, building_type, x, y, width, height, entry_x, entry_y, hp, max_hp, hp_regen_pool,
		built, under_construction, stock, max_stock, gold, can_shoot, anim_frame, eteinte, par_ia, stock_cuir,
		crafted_object_stock, house_inventory,
	]


func etat_reseau() -> Array:
	return _valeurs_reseau().duplicate(true)


## The keys of to_dict that changed since `etat`, which is brought up to date
func changements(etat: Array) -> Dictionary:
	var ch: Dictionary = {}
	var v: Array = _valeurs_reseau()
	if v != etat:
		for i in range(v.size()):
			if v[i] != etat[i]:
				etat[i] = v[i].duplicate() if v[i] is Array else v[i]
				ch[_CLES_RESEAU[i]] = v[i].duplicate() if v[i] is Array else v[i]
	return ch


## Client: nothing else follows from these
const _CLES_SIMPLES: Dictionary = {
	"anim_frame": true, "stock": true, "gold": true, "hp": true, "hp_regen_pool": true, "eteinte": true, "stock_cuir": true,
}


func appliquer_changements(ch: Dictionary, d: Dictionary) -> void:
	if _CLES_SIMPLES.has_all(ch.keys()):
		for k: String in ch:
			set(k, ch[k])
	else:
		from_dict(d)
