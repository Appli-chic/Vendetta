class_name CampaignScripts
extends RefCounted
## Faithful GDScript ports of Vendetta's 4 campaign .scr missions (FR & EN).

var mission_id: String = ""  # "init1", "init2", "init3", "aurora"
var _stage: int = 0


func setup_mission(mission_name: String, sim) -> void:
	var low: String = mission_name.to_lower()
	_stage = 0
	if "ressources" in low or "resources" in low:
		mission_id = "init1"
		_start_init1(sim)
	elif "equipement" in low or "equipment" in low:
		mission_id = "init2"
		_start_init2(sim)
	elif "combat" in low:
		mission_id = "init3"
		_start_init3(sim)
	elif "aurora" in low or "crepuscule" in low:
		mission_id = "aurora"
		_start_aurora(sim)
	else:
		mission_id = ""


func tick(sim) -> void:
	match mission_id:
		"init1": _tick_init1(sim)
		"init2": _tick_init2(sim)
		"init3": _tick_init3(sim)
		"aurora": _tick_aurora(sim)


# ---------- Initiation 1: Resources ----------
func _start_init1(sim) -> void:
	sim.victory_standard = false
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		for i in range(p.inventory.size()):
			p.inventory[i] = {"obj_idx": -1, "count": 0, "hotkey": 0}
		p.equipped.fill(-1)
		p.recalculate_bonuses()
		p.energy = float(p.bonus_max_energy) * 0.45
	if sim.characters.size() > 1:
		sim.characters[1].is_ai = false


func _tick_init1(sim) -> void:
	if sim.victory or sim.defeat:
		return
	var p: VendettaCharacter = sim.get_player()
	var kitty: VendettaCharacter = sim.get_character(1)
	if p == null or kitty == null:
		return
	var en: bool = GameDB.lang_idx == 1

	if not p.alive:
		sim.trigger_defeat(en if false else "")
		return

	if p.action == VendettaCharacter.ACTION_ATTACK_CHAR:
		kitty.speech_text = "LEAVE this animal alone! This isn't the combat tutorial!" if en else "LAISSEZ cet animal tranquille ! Ce n'est pas l'initiation au combat !"
		kitty.speech_timer = 40
		return

	# Win condition: ate bread & energy >= 50%
	if p.get_resource(8) >= 1.0 or _stage >= 4:
		if p.energy < float(p.bonus_max_energy) * 0.5:
			_stage = 4
			sim.set_objectives(["- Eat bread (Resources window or click Energy bar)." if en else "- Manger du pain (fenêtre Ressources ou clic sur la barre Énergie)."])
			kitty.speech_text = "Open Resources (R) or click your Energy bar to eat bread!" if en else "Mangez votre pain depuis la fenêtre Ressources (R) ou en cliquant sur votre barre d'Énergie !"
			kitty.speech_timer = 30
		else:
			if p.kills_chars == 0:
				kitty.speech_text = "Well done! You restored your stamina. Tutorial complete!" if en else "Bien, vous avez récupéré votre énergie. Initiation terminée !"
			else:
				kitty.speech_text = "You survived, though those poor animals..." if en else "Vous avez réussi, mais pauvres animaux..."
			kitty.speech_timer = 80
			sim.set_objectives([])
			sim.trigger_victory()
		return

	var h_p: VendettaBuilding = sim.get_house(0)
	var has_sawmill: bool = h_p != null and h_p.is_visible() and h_p.building_type == 2
	var has_bakery: bool = h_p != null and h_p.is_visible() and h_p.building_type == 6
	var has_farm: bool = h_p != null and h_p.is_visible() and h_p.building_type == 0

	if has_bakery:
		if p.get_resource(7) < 1.0:
			sim.set_objectives(["- Build a wheat farm (or gather wheat)." if en else "- Construire une ferme de blé pour récolter du blé."])
			kitty.speech_text = "You need wheat! Build a Wheat Farm to grow wheat." if en else "Il vous faut du blé ! Construisez une Ferme de blé."
		else:
			sim.set_objectives(["- Click your Bakery to bake bread." if en else "- Cliquer sur votre Boulangerie pour fabriquer du pain."])
			kitty.speech_text = "Click your Bakery to turn wheat into BREAD." if en else "Cliquez sur votre Boulangerie pour transformer le blé en PAIN."
		kitty.speech_timer = 30
	elif has_farm:
		if p.get_resource(7) < 1.0:
			sim.set_objectives(["- Work in your Wheat Farm to produce wheat." if en else "- Travailler dans votre Ferme de blé."])
			kitty.speech_text = "Click your Wheat Farm to produce wheat!" if en else "Cliquez sur votre Ferme de blé pour produire du blé !"
		else:
			sim.set_objectives(["- Build a Bakery (needs 4 Planks)." if en else "- Construire une Boulangerie (4 Planches)."])
			kitty.speech_text = "Great! Now build a Bakery!" if en else "Parfait ! Construisez maintenant une Boulangerie !"
		kitty.speech_timer = 30
	elif has_sawmill:
		if p.get_resource(3) >= 4.0:
			sim.set_objectives(["- Build a Bakery or Wheat Farm." if en else "- Construire une Ferme de blé ou une Boulangerie."])
			kitty.speech_text = "You have 4 planks! Build a Wheat Farm or Bakery." if en else "Parfait, vous avez assez de planches ! Bâtissez une Ferme de blé ou une Boulangerie."
		elif p.get_resource(2) < 1.0:
			sim.set_objectives(["- Chop more wood from the tree." if en else "- Couper du bois sur l'arbre."])
			kitty.speech_text = "Chop more wood from the tree!" if en else "Coupez encore du bois sur l'arbre !"
		else:
			sim.set_objectives(["- Enter your Sawmill to saw planks." if en else "- Fabriquer des planches dans votre Scierie."])
			kitty.speech_text = "Click your Sawmill to saw wood into PLANKS." if en else "Cliquez sur votre Scierie pour scier le bois en PLANCHES."
		kitty.speech_timer = 30
	else:
		if p.get_resource(2) >= 8.0:
			sim.set_objectives(["- Open Build menu and place a Sawmill." if en else "- Construire une Scierie."])
			kitty.speech_text = "Great! Open the Build panel and construct a SAWMILL." if en else "Bien ! Ouvrez le menu Construire et bâtissez une SCIERIE."
		else:
			sim.set_objectives(["- Click the tree to chop 8 Wood." if en else "- Cliquer sur l'arbre pour couper 8 Bois."])
			kitty.speech_text = "Hello! Click the tree to gather 8 Wood." if en else "Bonjour ! Cliquez sur l'arbre pour couper 8 Bois."
		kitty.speech_timer = 30


# ---------- Initiation 2: Equipment ----------
func _start_init2(sim) -> void:
	sim.victory_standard = false
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		for i in range(p.inventory.size()):
			p.inventory[i] = {"obj_idx": -1, "count": 0, "hotkey": 0}
		p.equipped.fill(-1)
		p.recalculate_bonuses()
		p.gold = 250.0
	if sim.characters.size() > 1:
		sim.characters[1].is_ai = false
	if sim.houses.size() > 1:
		sim.houses[1].stock = 8.0
		if not sim.houses[1].crafted_object_stock.is_empty():
			sim.houses[1].crafted_object_stock[0] = 2
	if not sim.castles.is_empty():
		sim.castles[0].hp = 0.0
		sim.castles[0].built = false


func _tick_init2(sim) -> void:
	if sim.victory or sim.defeat:
		return
	var p: VendettaCharacter = sim.get_player()
	var guide: VendettaCharacter = sim.get_character(1)
	if p == null or guide == null:
		return
	var wheel_price: float = float(GameDB.objects[96].get("sell_price", 150)) if GameDB.objects.size() > 96 else 150.0
	if p.gold >= wheel_price and p.count_item_owned(96) == 0 and sim.elapsed_seconds > 2.0:
		guide.speech_text = "Bravo ! Vous maîtrisez l'achat, la fabrication et la vente d'équipement !"
		guide.speech_timer = 80
		sim.set_objectives([])
		sim.trigger_victory()
		return
	if p.count_item_owned(96) > 0:
		if not sim.castles.is_empty() and not sim.castles[0].is_visible():
			sim.castles[0].hp = float(sim.castles[0].max_hp)
			sim.castles[0].built = true
		sim.set_objectives(["- Équiper ou vendre votre Brouette au château."])
		guide.speech_text = "Vous avez une Brouette ! Allez au château pour la vendre."
	else:
		sim.set_objectives(["- Acheter du cuir/bois ou fabriquer une Brouette dans votre Atelier."])
		guide.speech_text = "Fabriquez une Brouette dans votre Atelier ou achetez-en une !"
	guide.speech_timer = 30


# ---------- Initiation 3: Combat ----------
func _start_init3(sim) -> void:
	sim.victory_standard = false
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		for i in range(p.inventory.size()):
			p.inventory[i] = {"obj_idx": -1, "count": 0, "hotkey": 0}
		p.equipped.fill(-1)
		for oi in [59, 13, 38, 58, 15, 39]:
			if oi < GameDB.objects.size():
				p.add_inventory_item(oi, 1)
		p.recalculate_bonuses()
	for ci in range(1, mini(14, sim.characters.size())):
		sim.characters[ci].is_ai = false
		if ci >= 4:
			sim.characters[ci].alive = false
	sim.set_objectives(["- Équipez une arme et battez les automates !"])


func _tick_init3(sim) -> void:
	if sim.victory or sim.defeat:
		return
	var p: VendettaCharacter = sim.get_player()
	var ally: VendettaCharacter = sim.get_character(1)
	if p == null:
		return
	if not p.alive:
		sim.trigger_defeat("")
		return
	var total_frags: int = p.kills_chars + (ally.kills_chars if ally != null else 0)
	if total_frags >= 12:
		if ally != null:
			ally.speech_text = "Bravo, vous avez vaincu tous vos adversaires !"
			ally.speech_timer = 80
		sim.set_objectives([])
		sim.trigger_victory()
		return

	# Activate waves progressively as player equips and fights
	if _stage == 0 and (p.equipped[0] >= 0 or p.equipped[1] >= 0):
		_stage = 1
		if sim.characters.size() > 3:
			sim.characters[3].team_id = 2
			sim.characters[3].is_ai = true
			sim.characters[3].go_attack_char(p.id)
		sim.set_objectives(["- Battez le premier automate !"])
	elif _stage == 1 and total_frags >= 1:
		_stage = 2
		for ci in range(4, mini(14, sim.characters.size())):
			var e: VendettaCharacter = sim.characters[ci]
			e.alive = true
			e.hp = float(e.bonus_max_hp)
			e.team_id = 2
			e.is_ai = true
			e.go_attack_char(p.id)
		if ally != null:
			ally.is_ai = true
		sim.set_objectives(["- Vaincre toute la vague d'automates (%d/12) !" % total_frags])
	elif _stage == 2:
		sim.set_objectives(["- Vaincre toute la vague d'automates (%d/12) !" % total_frags])


# ---------- Le crépuscule d'Aurora ----------
func _start_aurora(sim) -> void:
	sim.victory_standard = false
	for ci in range(100, sim.characters.size()):
		var c: VendettaCharacter = sim.characters[ci]
		c.is_ai = false
		c.alive = false
		c.stop_action()
	var p: VendettaCharacter = sim.get_player()
	if p != null:
		p.in_own_castle = false
	for ci in range(1, mini(100, sim.characters.size())):
		sim.characters[ci].is_ai = false


func _tick_aurora(sim) -> void:
	if sim.victory or sim.defeat:
		return
	if not sim.castles.is_empty() and not sim.castles[0].is_visible():
		sim.trigger_defeat("")
		return

	var p: VendettaCharacter = sim.get_player()
	var guide: VendettaCharacter = sim.get_character(1)
	if _stage == 0:
		if sim.elapsed_seconds > 18.0:
			_stage = 1
			sim.chrono_ticks = 6000
			sim.chrono_label = "Arrivée des morts-vivants : "
			if p != null:
				p.speech_text = "Dans ce cas, nous leur ferons face ici ! Ce château sera notre meilleure protection."
				p.speech_timer = 50
			for ci in range(1, mini(100, sim.characters.size())):
				sim.characters[ci].is_ai = true
			sim.set_objectives(["- Préparez vos défenses avant l'assaut mort-vivant !"])
		elif sim.elapsed_seconds > 12.0 and guide != null:
			guide.speech_text = "Impossible de fuir, nous sommes cernés ! Ils seront là dans 10 minutes."
			guide.speech_timer = 40
		elif sim.elapsed_seconds > 6.0 and p != null:
			p.speech_text = "Des centaines ?!? Préparons-nous à évacuer ou défendre !"
			p.speech_timer = 40
		elif guide != null and guide.speech_timer <= 0:
			guide.speech_text = "Alerte %s ! Des centaines de morts-vivants approchent !" % (p.name if p != null else "")
			guide.speech_timer = 40
	elif _stage == 1:
		if sim.chrono_ticks > 0:
			sim.chrono_ticks -= 1
		else:
			_stage = 2
			sim.chrono_ticks = 320
			sim.chrono_label = ""
			sim.victory_standard = true
			sim.set_objectives(["- Défendre le château d'Aurora !"])
			for ci in range(100, sim.characters.size()):
				var sk: VendettaCharacter = sim.characters[ci]
				sk.alive = true
				sk.hp = float(sk.bonus_max_hp)
			if p != null:
				p.speech_text = "L'armée des morts arrive ! Aux armes !"
				p.speech_timer = 40
	elif _stage == 2:
		if sim.chrono_ticks > 0:
			sim.chrono_ticks -= 1
		else:
			_stage = 3
			for ci in range(100, sim.characters.size()):
				sim.characters[ci].is_ai = true
			if p != null:
				p.speech_text = "Préparez-vous au combat !!!"
				p.speech_timer = 40
	elif _stage == 3:
		if sim.fiefs.size() > 1 and sim.fiefs[1].dead_count > 400:
			sim.set_objectives(["- Éliminer les derniers squelettes !"])
