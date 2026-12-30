class_name Treasure
extends RefCounted
## Faithful port of ClsJeuTresors.cls.

var id: int = 0
var x: int = 0                       # X
var y: int = 0                       # Y
var width: int = 26                  # AffTresor.Largeur (set by the simulation)
var height: int = 26                 # AffTresor.Hauteur
var fortune: float = 0.0             # Fortune
var image_idx: int = 0               # IndiceImage
var gold: float = 0.0                # Argent
var resources: PackedFloat64Array = PackedFloat64Array()
var objects: Array[int] = []         # Objets (Collection)
var active: bool = true
var ile: bool = false               # (not in VB) the secret of an island (Iles)


## Init
func init() -> void:
	gold = 0.0
	resources.resize(GameDB.resources.size())
	resources.fill(0.0)
	objects.clear()


func ajouter_objet(indice_objet: int) -> void:
	objects.append(indice_objet)
	set_fortune(fortune + float(VB.of(indice_objet, "sell_price", 0)))


## Rammasser_Tresor
func ramasser_tresor(perso: VendettaCharacter) -> void:
	perso.set_argent(perso.get_argent() + gold)
	for i in range(resources.size()):
		perso.set_ressource(i, perso.get_ressource(i) + resources[i])
	for o in objects:
		if Epiques.est(o) and perso.inventaire_plein():
			_faire_place(perso)
		perso.objet_ajouter_inventaire(o, true)


## A full bag loses what is picked up (VB); for an epic object the cheapest
## ordinary one is put on the ground instead
func _faire_place(perso: VendettaCharacter) -> void:
	var choix: int = -1
	for i in range(perso.inventory.size()):
		var o: int = int(perso.inventory[i]["obj_idx"])
		if int(perso.inventory[i]["count"]) == 1 and not Epiques.est(o) and not bool(VB.of(o, "inseparable", false)) \
				and (choix < 0 or int(VB.of(o, "sell_price", 0)) < int(VB.of(int(perso.inventory[choix]["obj_idx"]), "sell_price", 0))):
			choix = i
	if choix >= 0:
		var laisse: int = int(perso.inventory[choix]["obj_idx"])
		perso.objet_inventaire_detruire(choix)
		VB.sim.treasures[VB.sim.tresor_creer(int(perso.x), int(perso.y))].ajouter_objet(laisse)


func _calculer_indice_image() -> void:
	var tiers: Array = GameDB.treasure_tiers
	for i in range(tiers.size() - 1, -1, -1):
		if fortune >= float(tiers[i].get("min_value", 0)):
			image_idx = i
			return


func nombre_objets() -> int:
	return objects.size()


func nom() -> String:
	for o in objects:
		if Epiques.est(o):
			return str(VB.of(o, "name", ""))
	if ile:
		return "Island treasure" if GameDB.lang_idx == 1 else "Trésor de l'île"
	if image_idx >= 0 and image_idx < GameDB.treasure_tiers.size():
		return str(GameDB.treasure_tiers[image_idx].get("name", ""))
	return ""


## Vide
func is_empty() -> bool:
	var vide: bool = gold <= 1.0 and objects.size() < 1
	if vide:
		for v in resources:
			if v >= 1.0:
				return false
	return vide


func set_fortune(v: float) -> void:
	fortune = v
	_calculer_indice_image()


func get_argent() -> float:
	return gold


func set_argent(v: float) -> void:
	set_fortune(fortune + v - gold)
	gold = v


func get_ressource(i: int) -> float:
	if i >= 0 and i < resources.size():
		return resources[i]
	return 0.0


func set_ressource(i: int, v: float) -> void:
	if i < 0 or i >= resources.size():
		return
	set_fortune(fortune + (v - resources[i]) * float(VB.res(i).get("sell_price", 0.0)))
	resources[i] = v


func get_objet(i: int) -> int:
	return objects[i]


func get_visual_tier() -> int:
	return image_idx


func to_dict() -> Dictionary:
	return {"id": id, "x": x, "y": y, "fortune": fortune, "image_idx": image_idx,
		"gold": gold, "resources": Array(resources), "objects": objects.duplicate(), "ile": ile}


func from_dict(d: Dictionary) -> void:
	init()
	id = int(d.get("id", 0))
	x = int(d.get("x", 0))
	y = int(d.get("y", 0))
	gold = float(d.get("gold", 0.0))
	var ra: Array = d.get("resources", [])
	for i in range(mini(resources.size(), ra.size())):
		resources[i] = float(ra[i])
	for o in d.get("objects", []):
		objects.append(int(o))
	fortune = float(d.get("fortune", 0.0))
	image_idx = int(d.get("image_idx", 0))
	ile = bool(d.get("ile", false))
