class_name AIController
extends RefCounted
## Executes Fief AI, Villager .ia scripts, Monster AI, Auto-Equip,
## Army/Summon orders, and Player Army Commands (ModIA.bas, ModIA2.bas, ModCommandes.bas).

var _char_cursor: int = 0
var _fief_cursor: int = 0


func tick_ai(sim) -> void:
	# Process a slice of AI characters each fast tick (matching ModIA.bas staggered update)
	var total_chars: int = sim.characters.size()
	if total_chars > 0:
		var batch: int = clampi(total_chars / 5 + 2, 1, 30)
		for _n in range(batch):
			if _char_cursor >= total_chars:
				_char_cursor = 0
			var c: VendettaCharacter = sim.characters[_char_cursor]
			_char_cursor += 1
			_tick_character_ai(c, sim)

	# Process 1 fief per tick
	if not sim.fiefs.is_empty():
		if _fief_cursor >= sim.fiefs.size():
			_fief_cursor = 0
		_tick_fief_ai(sim.fiefs[_fief_cursor], sim)
		_fief_cursor += 1


func _tick_fief_ai(fief: Fief, sim) -> void:
	var castle: VendettaBuilding = sim.get_castle(fief.id)
	if castle == null or not castle.is_visible():
		return

	# Count citizens & dead
	var alive_cnt: int = 0
	var dead_cnt: int = 0
	var total_cnt: int = 0
	for c in sim.characters:
		if c.fief_id == fief.id and not c.is_summon and not c.is_projectile:
			total_cnt += 1
			if c.alive:
				alive_cnt += 1
			else:
				dead_cnt += 1
	fief.citizen_count = total_cnt
	fief.dead_count = dead_cnt

	# Advance age upgrade if active
	if fief.tick_age_upgrade():
		var age_name: String = str(GameDB.fief_ages[fief.age].get("name", "Age %d" % (fief.age + 1)))
		sim.emit_log("%s -> %s" % [fief.name, age_name])

	# Market resource balancing
	fief.tick_market_rebalance()

	# Castle repairs from treasury
	if castle.hp < float(castle.max_hp) and fief.gold >= 50.0:
		var spend: float = minf(fief.gold * 0.25, (float(castle.max_hp) - castle.hp) / Fief.HP_PER_GOLD)
		if spend >= 5.0:
			fief.gold -= spend
			castle.hp_regen_pool += spend * Fief.HP_PER_GOLD

	# Start Age Upgrade when fief has enough wealth & population
	if not fief.changing_age and fief.age < GameDB.num_official_ages - 1 and fief.people_idx == 0:
		var built_houses: int = 0
		for c in sim.characters:
			if c.fief_id == fief.id and not c.is_summon and c.id < sim.houses.size() and sim.houses[c.id].built:
				built_houses += 1
		var threshold_gold: float = 150.0 * float(fief.age + 1)
		if (fief.gold >= threshold_gold or built_houses >= maxi(2, alive_cnt / 3)) and alive_cnt > 0:
			fief.start_age_upgrade(castle, sim.age_speed_coef)


func _tick_character_ai(c: VendettaCharacter, sim) -> void:
	if c.is_projectile:
		return
	# Berserk behavior overrides normal idle AI
	if c.bonus_berserk > 0 and c.alive:
		if c.action != VendettaCharacter.ACTION_ATTACK_CHAR:
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 300.0)
			if enemy != null:
				c.go_attack_char(enemy.id)
		return

	if not c.is_ai:
		return

	if not c.alive:
		# Dead AI returns to own castle to resurrect
		if c.fief_id >= 0 and c.fief_id < sim.castles.size():
			var cs: VendettaBuilding = sim.castles[c.fief_id]
			if cs.is_visible() and not c.in_own_castle and c.action != VendettaCharacter.ACTION_ENTER_OWN_CASTLE and c.action != VendettaCharacter.ACTION_RESURRECT:
				if c.resurrection_lives == -1 or c.resurrection_lives > 0:
					c.go_enter_castle(cs, false)
		return

	# Auto-equip best gear
	_auto_equip(c)

	# Summons / Soldiers obey orders & attitudes
	if c.is_summon:
		_tick_soldier_ai(c, sim)
		return

	# Villager with .ia script
	if c.use_ai_script and not c.ai_script_name.is_empty():
		_tick_villager_script_ai(c, sim)
		return

	# Monster / wild NPC AI
	_tick_monster_ai(c, sim)


func _tick_villager_script_ai(c: VendettaCharacter, sim) -> void:
	# Handle critical survival needs first (eat/heal)
	if c.ai_eat and c.hp < float(c.bonus_max_hp) * 0.6:
		if not c.eat_for_stat(0):
			_try_buy_food_or_gather(c, sim)
	if c.ai_eat and c.energy < float(c.bonus_max_energy) * 0.35:
		c.eat_for_stat(1)
	if c.ai_eat and c.morale < float(c.bonus_max_morale) * 0.35:
		c.eat_for_stat(3)

	# Retaliate or flee if attacked and not pacific
	if not c.ai_pacific and c.is_idle():
		var threat: VendettaCharacter = _find_nearest_enemy(c, sim, 180.0)
		if threat != null:
			c.go_attack_char(threat.id)
			return

	# Only advance script when idle (or done with current sub-step)
	if not c.is_idle():
		return

	var scr: AIScript = AIScript.load_script(c.ai_script_name)
	if scr == null:
		_tick_monster_ai(c, sim)
		return

	var age_i: int = 0
	if c.fief_id >= 0 and c.fief_id < sim.fiefs.size():
		age_i = clampi(sim.fiefs[c.fief_id].age, 0, scr.ages.size() - 1)
	var steps: Array = scr.ages[age_i]
	if steps.is_empty():
		for fallback_a in range(age_i - 1, -1, -1):
			if not scr.ages[fallback_a].is_empty():
				steps = scr.ages[fallback_a]
				break

	for st in steps:
		var st_type: int = int(st["type"])
		var val: int = int(st["value"])
		var qty: int = int(st["qty"])
		match st_type:
			AIScript.StepType.RESOURCE:
				if c.get_resource(val) < float(qty):
					_acquire_resource(c, val, sim)
					return
			AIScript.StepType.BUILDING:
				var h: VendettaBuilding = sim.get_house(c.id)
				if h == null or not h.is_visible() or h.building_type != val:
					_ensure_building(c, val, sim)
					return
				elif not h.built:
					c.go_build_or_repair_house(h, false)
					return
			AIScript.StepType.OBJECT:
				if c.count_item_owned(val) < qty:
					_acquire_object(c, val, sim)
					return
			AIScript.StepType.WORK:
				_do_work_step(c, sim)
				return
			AIScript.StepType.PATROL:
				var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 320.0)
				if enemy != null:
					c.go_attack_char(enemy.id)
				else:
					_random_patrol_near_castle(c, sim)
				return
			AIScript.StepType.ATTACK_ENEMY:
				var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 1200.0)
				if enemy != null:
					c.go_attack_char(enemy.id)
				else:
					_random_patrol_near_castle(c, sim)
				return
			AIScript.StepType.ATTACK_CASTLE:
				var ecs: VendettaBuilding = _find_nearest_enemy_castle(c, sim)
				if ecs != null:
					c.go_attack_castle(ecs.fief_id)
				else:
					var eh: VendettaBuilding = _find_nearest_enemy_house(c, sim)
					if eh != null:
						c.go_attack_house(eh.id)
					else:
						var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 1200.0)
						if enemy != null:
							c.go_attack_char(enemy.id)
				return
			AIScript.StepType.CHANGE_MODE:
				match val:
					0: c.ai_pacific = true
					1: c.ai_pacific = false
					7: c.ai_protector = true
					8: c.ai_protector = false
					9: c.ai_egoist = true
					10: c.ai_egoist = false
					11: c.ai_equip_mode = 0
					12: c.ai_equip_mode = 1
					13: c.ai_equip_mode = 2
			AIScript.StepType.EARN_GOLD_BUILDING:
				if c.gold < float(qty):
					var h: VendettaBuilding = sim.get_house(c.id)
					if h == null or not h.is_visible() or h.building_type != val:
						_ensure_building(c, val, sim)
					elif not h.built:
						c.go_build_or_repair_house(h, false)
					else:
						_do_work_step(c, sim)
					return
			AIScript.StepType.EARN_GOLD_RESOURCE:
				if c.gold < float(qty):
					if c.get_resource(val) < c.max_resources() * 0.6:
						_acquire_resource(c, val, sim)
					else:
						_sell_resources_at_castle(c, val, sim)
					return


func _acquire_resource(c: VendettaCharacter, res_idx: int, sim) -> void:
	if res_idx < 0 or res_idx >= GameDB.resources.size():
		return
	var rd: Dictionary = GameDB.resources[res_idx]
	if bool(rd.get("harvestable", false)):
		var rn: ResourceNode = _find_nearest_resource(c, res_idx, sim)
		if rn != null:
			c.go_gather_resource(rn)
			return
	# Try buying from fief castle
	if c.fief_id >= 0 and c.fief_id < sim.fiefs.size():
		var fief: Fief = sim.fiefs[c.fief_id]
		var cs: VendettaBuilding = sim.get_castle(c.fief_id)
		if cs != null and cs.is_visible() and fief.get_resource(res_idx) >= 1.0 and c.gold >= 5.0:
			if c.in_own_castle:
				fief.buy_resource(res_idx, 5.0, c)
			else:
				c.go_enter_castle(cs, false)
			return
	# Gather any raw material if refined
	var raw_idx: int = int(rd.get("raw_material", -1))
	if raw_idx >= 0:
		_acquire_resource(c, raw_idx, sim)
	else:
		# Gather random nearby wood/herbs to sell for money
		var any_rn: ResourceNode = _find_nearest_resource(c, -1, sim)
		if any_rn != null:
			c.go_gather_resource(any_rn)


func _ensure_building(c: VendettaCharacter, b_type: int, sim) -> void:
	if b_type < 0 or b_type >= GameDB.buildings.size():
		return
	var bd: Dictionary = GameDB.buildings[b_type]
	var pr: Dictionary = bd.get("price_resources", {})
	for rk in pr.keys():
		var ri: int = int(rk)
		if c.get_resource(ri) < float(pr[rk]):
			_acquire_resource(c, ri, sim)
			return
	var price_g: float = float(bd.get("price_gold", 0))
	if c.gold < price_g:
		var any_rn: ResourceNode = _find_nearest_resource(c, -1, sim)
		if any_rn != null:
			c.go_gather_resource(any_rn)
		return
	var pos: Vector2i = find_building_spot_near_castle(c.fief_id, int(bd.get("width", 64)), int(bd.get("height", 64)), sim)
	if pos.x >= 0:
		sim.start_building_for_character(c, b_type, pos.x, pos.y)


func _acquire_object(c: VendettaCharacter, obj_idx: int, sim) -> void:
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return
	var o: Dictionary = GameDB.objects[obj_idx]
	# Check if an ally shop sells it
	for h in sim.houses:
		if h.is_visible() and h.built and h.team_id == c.team_id and h.is_factory:
			var co: Array = GameDB.buildings[h.building_type].get("crafted_objects", [])
			var slot: int = co.find(obj_idx)
			if slot >= 0 and slot < h.crafted_object_stock.size() and h.crafted_object_stock[slot] > 0:
				var buy_mult: float = float(GameDB.persos_cfg.get("buy_multiplier", 2.0))
				var price: float = c.bartered_price(float(o.get("sell_price", 10)) * buy_mult)
				if c.gold >= price or h.owner_id == c.id:
					if c.in_other_house and c.target_house_id == h.id or (h.owner_id == c.id and c.in_own_house):
						h.buy_crafted_object(slot, c)
						_auto_equip(c)
					else:
						c.go_enter_house(h, false)
					return
	# Fallback: earn money if needed
	var rn: ResourceNode = _find_nearest_resource(c, -1, sim)
	if rn != null and c.total_resources_held() < c.max_resources() * 0.7:
		c.go_gather_resource(rn)
	elif c.fief_id >= 0 and c.fief_id < sim.castles.size():
		_sell_all_resources_at_castle(c, sim)


func _do_work_step(c: VendettaCharacter, sim) -> void:
	var h: VendettaBuilding = sim.get_house(c.id)
	if h == null or not h.is_visible() or not h.built:
		return
	var bd: Dictionary = GameDB.buildings[h.building_type]
	if h.is_factory:
		# Craft highest-age affordable object
		var co: Array = bd.get("crafted_objects", [])
		if not h.craft_queue.is_empty():
			if c.in_own_house:
				c.action = VendettaCharacter.ACTION_CRAFT
			else:
				c.go_enter_house(h, true)
			return
		var best_slot: int = -1
		for s_i in range(co.size()):
			var oi: int = int(co[s_i])
			var o: Dictionary = GameDB.objects[oi]
			var can_make: bool = true
			var pr: Dictionary = o.get("price_resources", {})
			for rk in pr.keys():
				if c.get_resource(int(rk)) < float(pr[rk]):
					can_make = false
					break
			if can_make:
				best_slot = s_i
		if best_slot >= 0:
			c.start_craft_object(best_slot, h)
			if not c.in_own_house:
				c.go_enter_house(h, true)
				c.action = VendettaCharacter.ACTION_CRAFT
			return
		# Missing raw material -> acquire first needed resource
		if not co.is_empty():
			var oi: int = int(co[0])
			var pr: Dictionary = GameDB.objects[oi].get("price_resources", {})
			for rk in pr.keys():
				if c.get_resource(int(rk)) < float(pr[rk]):
					_acquire_resource(c, int(rk), sim)
					return
	elif h.is_shop:
		var r_fab: int = int(bd.get("crafted_resource", -1))
		if r_fab >= 0:
			if h.stock >= h.max_stock:
				# Sell stock at castle
				var fief: Fief = sim.fiefs[c.fief_id]
				var cs: VendettaBuilding = sim.get_castle(c.fief_id)
				if cs != null and cs.is_visible():
					if c.in_own_castle:
						var qty: float = minf(h.stock, c.max_resources() - c.get_resource(r_fab))
						h.stock -= qty
						c.add_resource(r_fab, qty)
						fief.sell_resource(r_fab, c.get_resource(r_fab), c)
					else:
						var take: float = minf(h.stock, c.max_resources() - c.get_resource(r_fab))
						if take >= 1.0:
							h.stock -= take
							c.add_resource(r_fab, take)
						c.go_enter_castle(cs, true)
				return
			var raw_idx: int = int(GameDB.resources[r_fab].get("raw_material", -1))
			if raw_idx >= 0 and c.get_resource(raw_idx) < 1.0:
				_acquire_resource(c, raw_idx, sim)
				return
			c.go_enter_house(h, true)
			return
	elif h.service_type > 0:
		c.go_enter_house(h, true)


func _sell_resources_at_castle(c: VendettaCharacter, res_idx: int, sim) -> void:
	if c.fief_id < 0 or c.fief_id >= sim.castles.size():
		return
	var cs: VendettaBuilding = sim.castles[c.fief_id]
	if not cs.is_visible():
		return
	if c.in_own_castle:
		sim.fiefs[c.fief_id].sell_resource(res_idx, c.get_resource(res_idx), c)
	else:
		c.go_enter_castle(cs, true)


func _sell_all_resources_at_castle(c: VendettaCharacter, sim) -> void:
	if c.fief_id < 0 or c.fief_id >= sim.castles.size():
		return
	var cs: VendettaBuilding = sim.castles[c.fief_id]
	if not cs.is_visible():
		return
	if c.in_own_castle:
		for ri in range(c.resources.size()):
			if c.get_resource(ri) >= 1.0:
				sim.fiefs[c.fief_id].sell_resource(ri, c.get_resource(ri), c)
	else:
		c.go_enter_castle(cs, true)


func _try_buy_food_or_gather(c: VendettaCharacter, sim) -> void:
	if c.fief_id < 0 or c.fief_id >= sim.fiefs.size():
		return
	var fief: Fief = sim.fiefs[c.fief_id]
	if c.gold >= 5.0 and fief.get_resource(0) >= 1.0 and c.in_own_castle:
		fief.buy_resource(0, 3.0, c)
		c.eat_for_stat(0)


func _tick_monster_ai(c: VendettaCharacter, sim) -> void:
	if not c.is_idle():
		return
	if not c.ai_pacific:
		var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 300.0)
		if enemy != null:
			c.go_attack_char(enemy.id)
			return
		if randf() < 0.15:
			var eh: VendettaBuilding = _find_nearest_enemy_house(c, sim, 300.0)
			if eh != null:
				c.go_attack_house(eh.id)
				return
	if randf() < 0.25:
		_random_patrol_near_castle(c, sim)


func _tick_soldier_ai(c: VendettaCharacter, sim) -> void:
	var master: VendettaCharacter = sim.get_character(c.master_id)
	match c.ai_order:
		1:  # Attack specific char
			var tc: VendettaCharacter = sim.get_character(c.ai_target_id)
			if tc != null and tc.is_attackable() and tc.team_id != c.team_id:
				if c.action != VendettaCharacter.ACTION_ATTACK_CHAR:
					c.go_attack_char(tc.id)
				return
			c.ai_order = 0
		2:  # Attack house
			var th: VendettaBuilding = sim.get_house(c.ai_target_id)
			if th != null and th.is_visible() and th.team_id != c.team_id:
				if c.action != VendettaCharacter.ACTION_ATTACK_HOUSE:
					c.go_attack_house(th.id)
				return
			c.ai_order = 0
		3:  # Attack castle
			var tcs: VendettaBuilding = sim.get_castle(c.ai_target_id)
			if tcs != null and tcs.is_visible() and tcs.team_id != c.team_id:
				if c.action != VendettaCharacter.ACTION_ATTACK_CASTLE:
					c.go_attack_castle(tcs.fief_id)
				return
			c.ai_order = 0
		4:  # Guard character
			var gc: VendettaCharacter = sim.get_character(c.ai_target_id)
			if gc != null and gc.alive:
				var enemy: VendettaCharacter = _find_nearest_enemy(gc, sim, 180.0)
				if enemy != null:
					c.go_attack_char(enemy.id)
				elif c.is_idle():
					var dist: float = Vector2(gc.x - c.x, gc.y - c.y).length()
					if dist > 64.0:
						c.go_to(gc.x + c.master_offset_x, gc.y + c.master_offset_y)
				return
			c.ai_order = 0

	if not c.is_idle():
		return

	# Attitude-based behavior
	match c.attitude:
		0:  # Cover master
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 200.0)
			if enemy != null:
				c.go_attack_char(enemy.id)
			elif master != null and master.alive:
				var tx: float = master.x + c.master_offset_x
				var ty: float = master.y + c.master_offset_y
				if Vector2(tx - c.x, ty - c.y).length() > 32.0:
					c.go_to(tx, ty)
		1:  # Defensive
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 160.0)
			if enemy != null:
				c.go_attack_char(enemy.id)
		2:  # Aggressive
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 420.0)
			if enemy != null:
				c.go_attack_char(enemy.id)
			else:
				var eh: VendettaBuilding = _find_nearest_enemy_house(c, sim, 420.0)
				if eh != null:
					c.go_attack_house(eh.id)
		3:  # Hold position
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, float(maxi(32, c.bonus_attack_range)))
			if enemy != null:
				c.go_attack_char(enemy.id)
		4:  # Patrol
			var enemy: VendettaCharacter = _find_nearest_enemy(c, sim, 240.0)
			if enemy != null:
				c.go_attack_char(enemy.id)
			elif master != null and master.alive:
				var ang: float = randf() * TAU
				c.go_to(master.x + cos(ang) * 90.0, master.y + sin(ang) * 90.0)


func _auto_equip(c: VendettaCharacter) -> void:
	if c.equip_level <= 0:
		return
	for i in range(c.inventory.size()):
		var oi: int = int(c.inventory[i]["obj_idx"])
		if oi < 0 or oi >= GameDB.objects.size():
			continue
		var o: Dictionary = GameDB.objects[oi]
		if bool(o.get("usable", false)):
			continue
		var cat: int = int(o.get("category", 0))
		var target_slot: int = 0 if cat in [0, 1] else (2 if cat == 2 else (3 if cat == 3 else (4 if cat == 4 else (5 if cat == 5 else (6 if cat in [6, 7] else (8 if cat == 8 else (9 if cat == 9 else 10)))))))
		if target_slot < c.equipped.size() and c.equipped[target_slot] < 0:
			c.equip_from_inventory(i, false)
			return


func _random_patrol_near_castle(c: VendettaCharacter, sim) -> void:
	var cx: float = c.x
	var cy: float = c.y
	if c.fief_id >= 0 and c.fief_id < sim.castles.size() and sim.castles[c.fief_id].is_visible():
		var cs: VendettaBuilding = sim.castles[c.fief_id]
		cx = float(cs.x) + float(cs.width) * 0.5
		cy = float(cs.y) + float(cs.height) * 0.5
	var tx: float = clampf(cx + randf_range(-280.0, 280.0), 16.0, float(sim.world.pixel_w - c.width - 16))
	var ty: float = clampf(cy + randf_range(-280.0, 280.0), 16.0, float(sim.world.pixel_h - c.height - 16))
	c.go_to(tx, ty)


func _find_nearest_enemy(c: VendettaCharacter, sim, max_dist: float) -> VendettaCharacter:
	var best: VendettaCharacter = null
	var best_d2: float = max_dist * max_dist
	for other in sim.characters:
		if other.id != c.id and other.team_id != c.team_id and other.is_attackable():
			var dx: float = other.x - c.x
			var dy: float = other.y - c.y
			var d2: float = dx * dx + dy * dy
			if d2 < best_d2:
				best_d2 = d2
				best = other
	return best


func _find_nearest_enemy_house(c: VendettaCharacter, sim, max_dist: float = 99999.0) -> VendettaBuilding:
	var best: VendettaBuilding = null
	var best_d2: float = max_dist * max_dist
	for h in sim.houses:
		if h.is_visible() and h.team_id != c.team_id:
			var dx: float = float(h.x) - c.x
			var dy: float = float(h.y) - c.y
			var d2: float = dx * dx + dy * dy
			if d2 < best_d2:
				best_d2 = d2
				best = h
	return best


func _find_nearest_enemy_castle(c: VendettaCharacter, sim) -> VendettaBuilding:
	var best: VendettaBuilding = null
	var best_d2: float = 1e12
	for cs in sim.castles:
		if cs.is_visible() and cs.team_id != c.team_id:
			var dx: float = float(cs.x) - c.x
			var dy: float = float(cs.y) - c.y
			var d2: float = dx * dx + dy * dy
			if d2 < best_d2:
				best_d2 = d2
				best = cs
	return best


func _find_nearest_resource(c: VendettaCharacter, res_idx: int, sim) -> ResourceNode:
	var best: ResourceNode = null
	var best_d2: float = 1e12
	for rn in sim.resources:
		if rn.qty > 0.0 and (res_idx < 0 or rn.resource_type == res_idx):
			var dx: float = float(rn.x) - c.x
			var dy: float = float(rn.y) - c.y
			var d2: float = dx * dx + dy * dy
			if d2 < best_d2:
				best_d2 = d2
				best = rn
	return best


static func find_building_spot_near_castle(fief_id: int, bw: int, bh: int, sim) -> Vector2i:
	var cx: int = sim.world.pixel_w / 2
	var cy: int = sim.world.pixel_h / 2
	if fief_id >= 0 and fief_id < sim.castles.size():
		var cs: VendettaBuilding = sim.castles[fief_id]
		cx = cs.x + cs.width / 2
		cy = cs.y + cs.height / 2

	for attempt in range(40):
		var radius: float = 96.0 + float(attempt) * 14.0
		var ang: float = randf() * TAU
		var px: int = clampi(int(float(cx) + cos(ang) * radius) - bw / 2, 16, sim.world.pixel_w - bw - 16)
		var py: int = clampi(int(float(cy) + sin(ang) * radius) - bh / 2, 16, sim.world.pixel_h - bh - 16)
		if sim.can_place_building(px, py, bw, bh):
			return Vector2i(px, py)
	return Vector2i(-1, -1)
