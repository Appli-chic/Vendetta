class_name CombatSystem
extends RefCounted
## Faithful port of ModCombat.bas and ModCapacitesSpe.bas:
## melee, ranged projectiles, AoE, crits, fumbles, resistances, trample,
## building sieges, looting, death/tombstones, and usable spells/items/summons.


func character_attack_character(attacker: VendettaCharacter, defender: VendettaCharacter, sim) -> void:
	if not attacker.alive or not defender.is_attackable():
		return
	if attacker.attack_cooldown > 0:
		return

	# Check and pay attack costs if any
	if not _pay_attack_costs(attacker):
		attacker.stop_action()
		return

	# Ranged weapon launches projectile(s) instead of instant melee
	if attacker.projectile_race >= 0 and not attacker.is_projectile:
		var atk_spent: float = _launch_projectiles_at_char(attacker, defender, sim)
		if atk_spent > 0.0:
			attacker.attack_cooldown = maxi(2, attacker.attack_cooldown_max)
			attacker.grant_combat_xp(atk_spent, 0.0, true)
		return

	# If AoE weapon, hit area
	if attacker.aoe_radius > 0 and not attacker.is_projectile:
		_attack_area_chars(attacker, defender.x + float(defender.width) * 0.5, defender.y + float(defender.height) * 0.5, float(attacker.aoe_radius), sim)
		attacker.attack_cooldown = maxi(2, attacker.attack_cooldown_max)
		return

	var atk_val: float = attacker.attack
	if attacker.is_projectile:
		var chef: VendettaCharacter = sim.get_character(attacker.master_id)
		if chef != null:
			atk_val = minf(atk_val, chef.attack)
	var def_val: float = defender.defense

	var fumble_ch: float = float(GameDB.combat_cfg.get("fumble_chance", 0.05))
	var crit_ch: float = float(GameDB.combat_cfg.get("crit_chance", 0.05))
	var crit_coef: float = float(GameDB.combat_cfg.get("crit_dmg_coef", 1.0))
	var coef_dmg: float = float(GameDB.combat_cfg.get("coef_dmg_char", 0.5))
	var fumble_loss: float = float(GameDB.combat_cfg.get("fumble_atk_loss", 20.0))

	var atk_spent: float = 0.0
	if randf() > fumble_ch or (attacker.kamikaze and not attacker.is_projectile):
		if attacker.bonus_attack_effect >= 0:
			sim.spawn_effect(attacker.bonus_attack_effect, defender.x, defender.y, defender.width, defender.height)
		defender.stun_ticks = int(GameDB.combat_cfg.get("stun_ticks", 0))

		var res_idx: int = clampi(attacker.bonus_attack_resistance, 0, defender.bonus_resistances.size() - 1)
		var res_mult: float = defender.bonus_resistances[res_idx]
		var dmg: float = 1.0
		var is_crit: bool = false

		atk_spent = minf(atk_val, defender.hp / maxf(0.05, coef_dmg) + def_val - 1.0)
		if atk_val > def_val:
			var crit_source: VendettaCharacter = sim.get_character(attacker.master_id) if attacker.is_projectile and sim.get_character(attacker.master_id) != null else attacker
			if randf() <= crit_ch:
				is_crit = true
				var crit_sk: float = float(crit_source.bonus_special_skills[2]) if crit_source.bonus_special_skills.size() > 2 else 20.0
				var base_spec: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
				dmg = (atk_val * (crit_sk / base_spec + crit_coef) - def_val) * coef_dmg * res_mult
				dmg = maxf(1.0, dmg)
				crit_source.gain_special_skill_xp(2, dmg)
				if crit_source.speech_enabled:
					crit_source.speech_text = GameDB.get_comment(2)
					crit_source.speech_timer = 25
			else:
				dmg = maxf(1.0, (atk_val - def_val) * coef_dmg * res_mult)
		else:
			dmg = 1.0

		dmg = minf(dmg, defender.hp)
		defender.hp -= dmg
		sim.spawn_floating_text(defender.x + float(defender.width) * 0.5, defender.y - 6.0, "-%d" % int(ceil(dmg)), is_crit, 0)

		var def_spent: float = minf(def_val, atk_val)
		defender.defense = maxf(0.0, def_val - atk_val)
		defender.grant_combat_xp(0.0, def_spent, false)

		if defender.hp <= 0.0:
			var killer: VendettaCharacter = sim.get_character(attacker.master_id) if attacker.is_summon and sim.get_character(attacker.master_id) != null and sim.get_character(attacker.master_id).alive else attacker
			kill_character(killer, defender, sim)
		else:
			# Weapon-inflicted temporary effects
			for eff_obj_idx in attacker.attack_cause_effects:
				if eff_obj_idx >= 0 and eff_obj_idx < GameDB.objects.size():
					var eo: Dictionary = GameDB.objects[eff_obj_idx]
					var e_res_idx: int = clampi(int(eo.get("attack_resistance", 0)), 0, defender.bonus_resistances.size() - 1)
					var d_res: float = defender.bonus_resistances[e_res_idx]
					if d_res > GameDB.res_min and randf() < d_res:
						var dur: int = int(eo.get("duration", 20))
						var owner_id: int = attacker.master_id if attacker.is_projectile else attacker.id
						defender.add_temp_effect(eff_obj_idx, dur, owner_id)
						var eff_nm: String = str(eo["effect_name_f"] if defender.female else eo["effect_name_m"])
						sim.spawn_floating_text(defender.x + float(defender.width) * 0.5, defender.y - 16.0, eff_nm, false, 3)

			# AI Counterattack
			if defender.is_ai and not defender.is_projectile:
				var retaliate_target: int = attacker.master_id if (attacker.is_projectile or (attacker.kamikaze and attacker.is_summon)) and attacker.master_id >= 0 else attacker.id
				if defender.action != VendettaCharacter.ACTION_ATTACK_CHAR:
					defender.go_attack_char(retaliate_target)
				if defender.hp < float(defender.bonus_max_hp) * 0.5 and defender.hp < attacker.hp and not defender.is_summon and not defender.ai_reckless and randf() > 0.85:
					if defender.id < sim.houses.size() and sim.houses[defender.id].built:
						defender.go_enter_house(sim.houses[defender.id], false)
					elif defender.fief_id >= 0 and defender.fief_id < sim.castles.size() and sim.castles[defender.fief_id].is_visible():
						defender.go_enter_castle(sim.castles[defender.fief_id], false)
	else:
		# Critical fumble
		atk_spent = minf(atk_val, fumble_loss)
		if attacker.speech_enabled:
			attacker.speech_text = GameDB.get_comment(3)
			attacker.speech_timer = 20

	var xp_receiver: VendettaCharacter = sim.get_character(attacker.master_id) if attacker.is_projectile and sim.get_character(attacker.master_id) != null else attacker
	xp_receiver.attack = maxf(0.0, xp_receiver.attack - atk_spent)
	xp_receiver.grant_combat_xp(atk_spent, 0.0, true)
	attacker.attack_cooldown = maxi(2, attacker.attack_cooldown_max)

	if attacker.kamikaze and not attacker.is_projectile:
		attacker.hp = 0.0
		kill_character(defender, attacker, sim)


func character_attack_building(attacker: VendettaCharacter, bldg: VendettaBuilding, sim) -> void:
	if not attacker.alive or not bldg.is_visible():
		return
	if attacker.attack_cooldown > 0:
		return
	if not _pay_attack_costs(attacker):
		attacker.stop_action()
		return

	if attacker.projectile_race >= 0 and not attacker.is_projectile:
		var atk_spent: float = _launch_projectiles_at_building(attacker, bldg, sim)
		if atk_spent > 0.0:
			attacker.attack_cooldown = maxi(2, attacker.attack_cooldown_max)
			attacker.grant_combat_xp(atk_spent, 0.0, true)
		return

	var max_bldg_dmg: float = float(GameDB.combat_cfg.get("max_dmg_bldg", 20.0))
	var destroy_sk: float = float(attacker.bonus_special_skills[1]) if attacker.bonus_special_skills.size() > 1 else 20.0
	var base_spec: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	var raw_dmg: float = minf(max_bldg_dmg * (destroy_sk / base_spec), attacker.attack * 0.5)
	var dmg: float = clampf(raw_dmg, 1.0, bldg.hp)
	bldg.set_hp(bldg.hp - dmg, sim)

	if attacker.bonus_attack_effect >= 0:
		sim.spawn_effect(attacker.bonus_attack_effect, float(bldg.x), float(bldg.y), bldg.width, bldg.height)
	sim.spawn_floating_text(float(bldg.x) + float(bldg.width) * 0.5, float(bldg.y), "-%d" % int(ceil(dmg)), false, 0)
	attacker.attack = maxf(0.0, attacker.attack - dmg * 1.5)
	attacker.gain_special_skill_xp(1, dmg)
	attacker.attack_cooldown = maxi(3, attacker.attack_cooldown_max)

	if bldg.hp > 0.0 and bldg.hp < float(bldg.max_hp) * 0.45 and randf() < 0.35:
		var fire_eff: int = int(GameDB.global_effects.get("house_fire", 3))
		sim.spawn_effect(fire_eff, float(bldg.x), float(bldg.y), bldg.width, bldg.height)

	if not bldg.is_visible():
		_destroy_building(attacker, bldg, sim)


func _destroy_building(attacker: VendettaCharacter, bldg: VendettaBuilding, sim) -> void:
	var eff_idx: int = int(GameDB.global_effects.get("castle_destroy" if bldg.is_castle else "house_destroy", 23))
	sim.spawn_effect(eff_idx, float(bldg.x), float(bldg.y), bldg.width, bldg.height)
	var credit: VendettaCharacter = sim.get_character(attacker.master_id) if attacker.is_summon and sim.get_character(attacker.master_id) != null else attacker
	if credit != null:
		credit.kills_buildings += 1
	sim.stats["buildings_destroyed"] = int(sim.stats.get("buildings_destroyed", 0)) + 1

	# Drop loot treasure (50% of building gold, stock, crafted objects)
	var c_gold: float = float(GameDB.combat_cfg.get("loot_gold_house", 0.5))
	var c_res: float = float(GameDB.combat_cfg.get("loot_res_house", 0.5))
	var c_obj: float = float(GameDB.combat_cfg.get("loot_obj_house", 0.5))
	var tr: Treasure = sim.create_treasure(float(bldg.x) + float(bldg.width) * 0.5 - 13.0, float(bldg.y) + float(bldg.height) * 0.5 - 13.0)
	tr.gold += bldg.gold * c_gold
	bldg.gold = 0.0
	if not bldg.is_castle and bldg.building_type >= 0 and bldg.building_type < GameDB.buildings.size():
		var r_fab: int = int(GameDB.buildings[bldg.building_type].get("crafted_resource", -1))
		if r_fab >= 0 and bldg.stock > 0.0:
			tr.add_resource(r_fab, bldg.stock * c_res)
			bldg.stock = 0.0
		var co: Array = GameDB.buildings[bldg.building_type].get("crafted_objects", [])
		for i in range(mini(co.size(), bldg.crafted_object_stock.size())):
			var cnt: int = bldg.crafted_object_stock[i]
			for _k in range(cnt):
				if randf() < c_obj:
					tr.add_item(int(co[i]), 1)
			bldg.crafted_object_stock[i] = 0
	if tr.is_empty():
		tr.active = false


func kill_character(killer: VendettaCharacter, victim: VendettaCharacter, sim) -> void:
	if not victim.alive:
		return
	victim.alive = false
	victim.hp = 0.0
	victim.stop_action()
	if victim.fief_id >= 0 and victim.fief_id < sim.fiefs.size() and not victim.is_summon and not victim.is_projectile:
		sim.fiefs[victim.fief_id].dead_count += 1

	# Clear non-permanent temp effects
	for i in range(victim.temp_effects.size() - 1, -1, -1):
		var oi: int = int(victim.temp_effects[i]["obj_idx"])
		if oi >= 0 and oi < GameDB.objects.size() and bool(GameDB.objects[oi].get("remove_on_death", true)):
			victim.temp_effects.remove_at(i)
	victim.recalculate_bonuses()

	# Death effect & Tombstone decor
	if victim.race_idx >= 0 and victim.race_idx < GameDB.races.size():
		var rd: Dictionary = GameDB.races[victim.race_idx]
		var deff: int = int(rd.get("death_effect", -1))
		if deff >= 0:
			sim.spawn_effect(deff, victim.x, victim.y, victim.width, victim.height)
		var tomb: int = int(rd.get("tomb_decor", -1))
		if tomb >= 0 and not victim.is_projectile:
			var dec := Decor.new()
			dec.init_decor(tomb, int(victim.x), int(victim.y + float(victim.height) - 18.0))
			sim.decors.append(dec)

	# Drop / loot victim possessions
	var c_gold: float = float(GameDB.combat_cfg.get("loot_gold_char", 0.25))
	var c_res: float = float(GameDB.combat_cfg.get("loot_res_char", 0.25))
	var c_obj: float = float(GameDB.combat_cfg.get("loot_obj_char", 0.25))
	var c_dest: float = float(GameDB.combat_cfg.get("loot_obj_destroy", 0.5))

	if not victim.is_projectile:
		var tr: Treasure = sim.create_treasure(victim.x + float(victim.width) * 0.5 - 13.0, victim.y + float(victim.height) * 0.5 - 13.0)
		var g_loot: float = floor(victim.gold * c_gold)
		if g_loot > 0.0:
			victim.gold -= g_loot
			tr.gold += g_loot
		for ri in range(victim.resources.size()):
			var r_loot: float = floor(victim.resources[ri] * c_res)
			if r_loot > 0.0:
				victim.add_resource(ri, -r_loot)
				tr.add_resource(ri, r_loot)
		for s in victim.inventory:
			var oi: int = int(s["obj_idx"])
			if oi >= 0 and not bool(GameDB.objects[oi].get("indestructible", false)) and randf() < c_obj:
				if randf() > c_dest:
					tr.add_item(oi, 1)
				s["count"] = int(s["count"]) - 1
				if int(s["count"]) <= 0:
					s["obj_idx"] = -1
					s["count"] = 0
		if tr.is_empty():
			tr.active = false

	# Credit killer
	if killer != null and killer.id != victim.id:
		killer.kills_chars += 1
		var b_idx: int = victim.race_idx
		if b_idx >= 0 and b_idx < GameDB.races.size():
			b_idx = int(GameDB.races[b_idx].get("bestiary_index", victim.race_idx))
		killer.bestiary[b_idx] = int(killer.bestiary.get(b_idx, 0)) + 1
		# Mercenary bounty guild reward
		if killer.id < sim.houses.size():
			var kh: VendettaBuilding = sim.houses[killer.id]
			if kh.service_type == 2 and kh.built:
				var bounty: float = float(victim.bonus_max_attack + victim.bonus_max_defense + victim.bonus_max_hp) * 0.3
				killer.gold += floor(bounty)
				killer.gain_service_skill_xp(1, bounty * 0.15)
				sim.spawn_floating_text(killer.x + 12.0, killer.y, "+%d$" % int(floor(bounty)), false, 2)

		# Emperor coup d'état
		if victim.emperor and victim.fief_id >= 0 and victim.fief_id < sim.fiefs.size():
			victim.emperor = false
			var fief: Fief = sim.fiefs[victim.fief_id]
			if killer.fief_id == victim.fief_id:
				fief.emperor_id = killer.id
				killer.emperor = true
			else:
				fief.emperor_id = -1

	if victim.is_player:
		sim.emit_log(GameDB.tr_ui("MessageMort", "Vous êtes mort ! Retournez au château."))

	# Resurrection timer
	victim.resurrection_timer = 100.0
	if not victim.is_projectile and victim.fief_id >= 0 and victim.fief_id < sim.castles.size():
		if victim.is_ai and sim.castles[victim.fief_id].is_visible() and (victim.resurrection_lives == -1 or victim.resurrection_lives > 0):
			victim.go_enter_castle(sim.castles[victim.fief_id], false)


# ---------- Projectiles & AoE & Trample ----------
func _launch_projectiles_at_char(attacker: VendettaCharacter, defender: VendettaCharacter, sim) -> float:
	var spent: float = minf(attacker.attack, defender.hp / maxf(0.05, float(GameDB.combat_cfg.get("coef_dmg_char", 0.5))) + defender.bonus_max_defense)
	if spent < 1.0:
		return 0.0
	var count: int = maxi(1, attacker.projectile_count)
	for i in range(count):
		var proj := VendettaCharacter.new()
		var pid: int = sim.next_temp_entity_id()
		proj.init_from_race(pid, attacker.projectile_race, false, attacker.fief_id, attacker.team_id)
		proj.is_projectile = true
		proj.is_summon = true
		proj.is_ai = false
		proj.master_id = attacker.id
		proj.attack = spent
		proj.bonus_max_attack = int(spent)
		proj.aoe_radius = attacker.aoe_radius
		proj.bonus_attack_effect = attacker.bonus_attack_effect
		proj.bonus_attack_resistance = attacker.bonus_attack_resistance
		proj.attack_cause_effects = attacker.attack_cause_effects.duplicate()
		proj.x = attacker.x + float(attacker.width) * 0.5 - float(proj.width) * 0.5
		proj.y = attacker.y + float(attacker.height) * 0.5 - float(proj.height) * 0.5
		proj.projectile_target_type = 0
		proj.go_attack_char(defender.id)
		if i > 0:
			proj.dir_x += randf_range(-16.0, 16.0)
			proj.dir_y += randf_range(-16.0, 16.0)
		sim.projectiles.append(proj)
	return spent


func _launch_projectiles_at_building(attacker: VendettaCharacter, bldg: VendettaBuilding, sim) -> float:
	var spent: float = minf(attacker.attack, 30.0)
	if spent < 1.0:
		return 0.0
	var proj := VendettaCharacter.new()
	proj.init_from_race(sim.next_temp_entity_id(), attacker.projectile_race, false, attacker.fief_id, attacker.team_id)
	proj.is_projectile = true
	proj.is_summon = true
	proj.is_ai = false
	proj.master_id = attacker.id
	proj.attack = spent
	proj.bonus_max_attack = int(spent)
	proj.bonus_attack_effect = attacker.bonus_attack_effect
	proj.x = attacker.x + float(attacker.width) * 0.5 - float(proj.width) * 0.5
	proj.y = attacker.y + float(attacker.height) * 0.5 - float(proj.height) * 0.5
	if bldg.is_castle:
		proj.projectile_target_type = 2
		proj.go_attack_castle(bldg.fief_id)
	else:
		proj.projectile_target_type = 1
		proj.go_attack_house(bldg.id)
	sim.projectiles.append(proj)
	return spent


func launch_projectile_to_point(attacker: VendettaCharacter, tx: float, ty: float, sim) -> void:
	if attacker.projectile_race < 0 or attacker.attack < 2.0:
		return
	var spent: float = minf(attacker.attack, 25.0)
	attacker.attack -= spent
	var proj := VendettaCharacter.new()
	proj.init_from_race(sim.next_temp_entity_id(), attacker.projectile_race, false, attacker.fief_id, attacker.team_id)
	proj.is_projectile = true
	proj.is_summon = true
	proj.is_ai = false
	proj.master_id = attacker.id
	proj.attack = spent
	proj.aoe_radius = attacker.aoe_radius
	proj.bonus_attack_effect = attacker.bonus_attack_effect
	proj.bonus_attack_resistance = attacker.bonus_attack_resistance
	proj.x = attacker.x + float(attacker.width) * 0.5 - float(proj.width) * 0.5
	proj.y = attacker.y + float(attacker.height) * 0.5 - float(proj.height) * 0.5
	proj.projectile_target_type = 3
	proj.go_to(tx, ty)
	sim.projectiles.append(proj)


func check_projectile_collision(proj: VendettaCharacter, sim) -> void:
	var px: float = proj.x + float(proj.width) * 0.5
	var py: float = proj.y + float(proj.height) * 0.5
	# Check enemies
	for c in sim.characters:
		if c.is_attackable() and c.team_id != proj.team_id:
			if px >= c.x and px <= c.x + float(c.width) and py >= c.y and py <= c.y + float(c.height):
				if proj.aoe_radius > 0:
					_attack_area_chars(proj, px, py, float(proj.aoe_radius), sim)
				else:
					character_attack_character(proj, c, sim)
				proj.alive = false
				return
	if proj.projectile_target_type == 1:
		var h: VendettaBuilding = sim.get_house(proj.target_house_id)
		if h != null and h.is_visible() and px >= float(h.x) and px <= float(h.x + h.width) and py >= float(h.y) and py <= float(h.y + h.height):
			character_attack_building(proj, h, sim)
			proj.alive = false
	elif proj.projectile_target_type == 2:
		var cs: VendettaBuilding = sim.get_castle(proj.target_castle_id)
		if cs != null and cs.is_visible() and px >= float(cs.x) and px <= float(cs.x + cs.width) and py >= float(cs.y) and py <= float(cs.y + cs.height):
			character_attack_building(proj, cs, sim)
			proj.alive = false
	elif proj.projectile_target_type == 3 and not proj.moving:
		if proj.aoe_radius > 0:
			_attack_area_chars(proj, px, py, float(proj.aoe_radius), sim)
		proj.alive = false


func _attack_area_chars(attacker: VendettaCharacter, cx: float, cy: float, radius: float, sim) -> void:
	if attacker.bonus_attack_effect >= 0:
		sim.spawn_effect(attacker.bonus_attack_effect, cx - 24.0, cy - 24.0, 48, 48)
	var r2: float = radius * radius
	var atk_val: float = attacker.attack
	var coef_dmg: float = float(GameDB.combat_cfg.get("coef_dmg_char", 0.5))
	for c in sim.characters:
		if c.is_attackable() and c.team_id != attacker.team_id:
			var dx: float = (c.x + float(c.width) * 0.5) - cx
			var dy: float = (c.y + float(c.height) * 0.5) - cy
			if dx * dx + dy * dy <= r2:
				var res_idx: int = clampi(attacker.bonus_attack_resistance, 0, c.bonus_resistances.size() - 1)
				var dmg: float = maxf(1.0, (atk_val - c.defense) * coef_dmg * c.bonus_resistances[res_idx])
				dmg = minf(dmg, c.hp)
				c.hp -= dmg
				sim.spawn_floating_text(c.x + float(c.width) * 0.5, c.y - 6.0, "-%d" % int(ceil(dmg)), false, 0)
				if c.hp <= 0.0:
					var killer: VendettaCharacter = sim.get_character(attacker.master_id) if attacker.is_projectile and sim.get_character(attacker.master_id) != null else attacker
					kill_character(killer, c, sim)


func check_trample(attacker: VendettaCharacter, sim) -> void:
	if attacker.trample <= 0:
		return
	for c in sim.characters:
		if c.is_attackable() and c.team_id != attacker.team_id:
			if c.x + float(c.width) >= attacker.x and c.x <= attacker.x + float(attacker.width) and c.y + float(c.height) >= attacker.y and c.y <= attacker.y + float(attacker.height):
				var dmg: float = minf(float(attacker.trample), c.hp)
				c.hp -= dmg
				sim.spawn_floating_text(c.x + float(c.width) * 0.5, c.y, "-%d" % int(ceil(dmg)), false, 0)
				if c.hp <= 0.0:
					kill_character(attacker, c, sim)


# ---------- Usable Objects & Spells (ModCapacitesSpe.bas) ----------
func use_object(user: VendettaCharacter, inv_slot: int, sim) -> bool:
	if inv_slot < 0 or inv_slot >= user.inventory.size():
		return false
	var obj_idx: int = int(user.inventory[inv_slot]["obj_idx"])
	if obj_idx < 0 or obj_idx >= GameDB.objects.size():
		return false
	var o: Dictionary = GameDB.objects[obj_idx]
	if not bool(o.get("usable", false)):
		return false
	if not user.alive and not bool(o.get("usable_dead", false)):
		return false
	if not user.is_cooldown_ready(obj_idx):
		return false

	# Check resource/stat costs
	var c_hp: float = float(o.get("cost_hp", 0.0))
	var c_en: float = float(o.get("cost_energy", 0.0))
	var c_mg: float = float(o.get("cost_magic", 0.0))
	var c_mo: float = float(o.get("cost_morale", 0.0))
	var c_go: int = int(o.get("cost_gold", 0))
	var c_ri: int = int(o.get("cost_res_idx", -1))
	var c_rq: float = float(o.get("cost_res_qty", 0.0))

	if user.hp <= c_hp and c_hp > 0.0: return false
	if user.energy < c_en: return false
	if user.magic < c_mg: return false
	if user.morale < c_mo: return false
	if user.gold < float(c_go): return false
	if c_ri >= 0 and user.get_resource(c_ri) < c_rq: return false

	# Pay costs
	user.hp -= c_hp
	user.energy -= c_en
	user.magic -= c_mg
	user.morale -= c_mo
	user.gold -= float(c_go)
	if c_ri >= 0:
		user.add_resource(c_ri, -c_rq)

	var sk_idx: int = clampi(int(o.get("skill_idx", 0)), 0, user.bonus_object_skills.size() - 1)
	var sk_lvl: int = user.bonus_object_skills[sk_idx]
	var eff_idx: int = int(o.get("attack_effect", -1))
	if eff_idx >= 0:
		sim.spawn_effect(eff_idx, user.x, user.y, user.width, user.height)

	var u_range: float = float(o.get("use_range", 0))
	var g_hp: float = user._scale_bonus(sk_lvl, float(o.get("gain_hp", 0.0)))
	var g_en: float = user._scale_bonus(sk_lvl, float(o.get("gain_energy", 0.0)))
	var g_mg: float = user._scale_bonus(sk_lvl, float(o.get("gain_magic", 0.0)))
	var g_mo: float = user._scale_bonus(sk_lvl, float(o.get("gain_morale", 0.0)))
	var res_cnt: int = int(o.get("resurrect_count", 0))
	var c_ally: int = int(o.get("create_obj_ally", -1))
	var c_enemy: int = int(o.get("create_obj_enemy", -1))
	var c_self: int = int(o.get("create_obj", -1))
	var dur: int = int(o.get("duration", 20))

	if u_range > 0.0:
		var scaled_rng: float = user._scale_range(sk_lvl, u_range)
		var r2: float = scaled_rng * scaled_rng
		var ux: float = user.x + float(user.width) * 0.5
		var uy: float = user.y + float(user.height) * 0.5
		var revived: int = 0
		for target in sim.characters:
			var dx: float = (target.x + float(target.width) * 0.5) - ux
			var dy: float = (target.y + float(target.height) * 0.5) - uy
			if dx * dx + dy * dy <= r2:
				if target.team_id == user.team_id:
					if target.alive:
						if g_hp > 0.0:
							target.hp = minf(float(target.bonus_max_hp), target.hp + g_hp)
							sim.spawn_floating_text(target.x + 12.0, target.y, "+%d" % int(round(g_hp)), false, 1)
						if g_en > 0.0: target.energy = minf(float(target.bonus_max_energy), target.energy + g_en)
						if g_mg > 0.0: target.magic = minf(float(target.bonus_max_magic), target.magic + g_mg)
						if g_mo > 0.0: target.morale = minf(float(target.bonus_max_morale), target.morale + g_mo)
						if c_ally >= 0:
							target.add_temp_effect(c_ally, dur, user.id)
					elif res_cnt > revived and not target.is_projectile:
						target.alive = true
						target.hp = float(target.bonus_max_hp)
						revived += 1
						sim.on_character_resurrected(target)
				elif target.is_attackable() and c_enemy >= 0:
					target.add_temp_effect(c_enemy, dur, user.id)
	else:
		# Self target
		if bool(o.get("self_resurrect", false)) and not user.alive:
			user.alive = true
			user.hp = float(user.bonus_max_hp)
			sim.on_character_resurrected(user)
		if g_hp > 0.0:
			user.hp = minf(float(user.bonus_max_hp), user.hp + g_hp)
			sim.spawn_floating_text(user.x + 12.0, user.y, "+%d" % int(round(g_hp)), false, 1)
		if g_en > 0.0: user.energy = minf(float(user.bonus_max_energy), user.energy + g_en)
		if g_mg > 0.0: user.magic = minf(float(user.bonus_max_magic), user.magic + g_mg)
		if g_mo > 0.0: user.morale = minf(float(user.bonus_max_morale), user.morale + g_mo)
		if c_self >= 0:
			user.add_temp_effect(c_self, dur, user.id)

	# Gold / Tax & Resources
	var g_gold: float = float(o.get("gain_gold", 0.0))
	if g_gold > 0.0:
		var mult: float = float(sim.fiefs[user.fief_id].citizen_count) if bool(o.get("tax", false)) and user.fief_id >= 0 and user.fief_id < sim.fiefs.size() else 1.0
		var earned: float = user._scale_bonus(sk_lvl, g_gold) * mult
		user.gold += earned
		sim.spawn_floating_text(user.x + 12.0, user.y, "+%d$" % int(round(earned)), false, 2)
	var g_res: Dictionary = o.get("gain_resources", {})
	for rk in g_res.keys():
		user.add_resource(int(rk), user._scale_bonus(sk_lvl, float(g_res[rk])))

	# Summoning
	var sum_race: int = int(o.get("summon_race", -1))
	if sum_race >= 0 and sum_race < GameDB.races.size():
		var qty_s: int = maxi(1, int(round(user._scale_bonus(sk_lvl, float(o.get("qty", 1.0))))))
		var qty_max: int = int(o.get("qty_max", 0))
		var ia_f: String = str(o.get("summon_ia", ""))
		sim.spawn_summons(user, sum_race, qty_s, qty_max, ia_f, eff_idx)

	# Experience, Cooldown, Single-Use
	var xp_gain: float = float(o.get("xp", 0.0))
	if xp_gain > 0.0:
		user.gain_object_skill_xp(sk_idx, xp_gain)
	if c_mg > 0.0:
		user.gain_stat_xp("magic", c_mg)
	var cd: int = int(o.get("cooldown", 0))
	if cd > 0:
		user.add_cooldown(obj_idx, cd)
	if bool(o.get("single_use", false)):
		user.remove_inventory_slot(inv_slot, 1)
	return true


func _pay_attack_costs(attacker: VendettaCharacter) -> bool:
	if attacker.cost_hp > 0.0 and attacker.hp <= attacker.cost_hp: return false
	if attacker.cost_energy > 0.0 and attacker.energy < attacker.cost_energy: return false
	if attacker.cost_magic > 0.0 and attacker.magic < attacker.cost_magic: return false
	if attacker.cost_morale > 0.0 and attacker.morale < attacker.cost_morale: return false
	if attacker.cost_gold > 0 and attacker.gold < float(attacker.cost_gold): return false
	if attacker.cost_res_idx >= 0 and attacker.get_resource(attacker.cost_res_idx) < attacker.cost_res_qty: return false

	attacker.hp -= attacker.cost_hp
	attacker.energy -= attacker.cost_energy
	attacker.magic -= attacker.cost_magic
	attacker.morale -= attacker.cost_morale
	attacker.gold -= float(attacker.cost_gold)
	if attacker.cost_res_idx >= 0:
		attacker.add_resource(attacker.cost_res_idx, -attacker.cost_res_qty)
	return true
