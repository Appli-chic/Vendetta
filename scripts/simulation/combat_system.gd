class_name CombatSystem
extends RefCounted
## Faithful port of ModCombat.bas.

const ImpactRalentissement: bool = true
const AffTresorLargeur: int = 26
const AffTresorHauteur: int = 26


func _cfg(k: String) -> float:
	return float(GameDB.combat_cfg.get(k, 0.0))


func _msg(n: int, p: VendettaCharacter) -> String:
	return VB.sim.commentaire_message(n, p)


## Perso_Lancer_Projectile_Perso
func perso_lancer_projectile_perso(att: VendettaCharacter, def: VendettaCharacter) -> float:
	var t: float = (def.hp + 1.0) / _cfg("coef_dmg_char") + def.get_max_defense()
	if t > att.get_attaque():
		t = att.get_attaque()
	if t >= 1.0:
		att.set_attaque(att.get_attaque() - t)
		return t
	return 0.0


## Perso_Attaquer_Perso
func perso_attaquer_perso(att: VendettaCharacter, def: VendettaCharacter, experience: bool = true) -> void:
	var S = VB.sim
	var cdp: float = _cfg("coef_dmg_char")
	var spec0: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	var chef: VendettaCharacter = S.get_character(att.master_id)
	var attaque: float = att.attack
	if att.is_projectile and chef != null and attaque > chef.attack and att.force_sort == 0:
		attaque = chef.attack
	if att.is_projectile and chef != null and not S.sorts.is_empty() and Grimoire.renvoyer(S, chef, def):
		Sorts.frapper(S, def, chef, attaque)
		return
	attaque *= Techniques.surprise(S, chef if att.is_projectile and chef != null else att)
	attaque *= Nuit.coef_attaque(S, chef if att.is_projectile and chef != null else att)
	attaque *= Auberge.coef(S, chef if att.is_projectile and chef != null else att) / Auberge.coef(S, def)
	var defense: float = def.defense
	var coup_detat: bool = false
	var temp: float = 0.0
	var temp2: float = 0.0
	if VB.rnd() > _cfg("fumble_chance") or (att.kamikaze and not att.is_projectile):
		if def.emperor and att.fief_id == def.fief_id:
			coup_detat = true
		S.activer_effet(att.get_effet_attaque(), def.x, def.y, def.width, def.height)
		def.stun_ticks = float(GameDB.combat_cfg.get("stun_ticks", 0))
		if ImpactRalentissement:
			def.step_len = 0
		temp = def.hp / cdp + def.defense - 1.0
		var res_def: float = def.get_resistance(att.get_attaque_resistance())
		if attaque > defense:
			if VB.rnd() > _cfg("crit_chance"):
				temp2 = (attaque - defense) * cdp * res_def
				if temp2 > def.hp:
					temp2 = def.hp
				temp2 = Grimoire.amortir(S, def, temp2)
				def.set_vie(def.hp - temp2)
				S.ajouter_degat(def.x + def.width / 2.0, def.y, temp2)
			else:
				var lvl: float
				if att.is_projectile and chef != null:
					lvl = chef.get_niveau_comp_speciales(2)
				else:
					lvl = att.get_niveau_comp_speciales(2)
				temp2 = (attaque * (lvl / spec0 + _cfg("crit_dmg_coef")) - defense) * cdp * res_def
				if temp2 > def.hp:
					temp2 = def.hp
				temp2 = Grimoire.amortir(S, def, temp2)
				def.set_vie(def.hp - temp2)
				S.ajouter_degat(def.x + def.width / 2.0, def.y, temp2, 0, true)
				var who: VendettaCharacter = chef if (att.is_projectile and chef != null) else att
				who.set_commentaires(_msg(2, who))
				if experience:
					who.gestion_niveau_comp_speciale(2, temp2)
			def.gestion_niveau_resistances(att.get_attaque_resistance(), temp2)
		else:
			def.set_vie(def.hp - 1.0)
			S.ajouter_degat(def.x + def.width / 2.0, def.y, 1.0)
		def.set_defense(defense - attaque)
		if not def.is_alive():
			var dchef: VendettaCharacter = S.get_character(def.master_id)
			if def.is_summon and dchef != null:
				if not att.ai_pacific and att.vitality == 1.0 and dchef.is_alive():
					if att.is_ai:
						att.attaquer_perso(def.master_id)
						att.set_commentaires(_msg(44, att))
					if dchef.soldiers_count > 0:
						if dchef.is_ai:
							S.dialogue.ordonner_chargez(def.master_id, 0, att.id, VB.rnd() > 0.5, VB.rnd() > 0.5, VB.rnd() > 0.8)
			if att.is_summon and chef != null:
				if att.kamikaze or att.is_projectile:
					chef.set_bestiaire(def.race_idx, chef.get_bestiaire(def.race_idx) + 1)
					var ch: VendettaBuilding = S.houses[att.master_id]
					if ch.service_type == 2 and ch.built:
						var srv0: float = float(GameDB.persos_cfg.get("start_service_lvl", 20))
						ch.service_utiliser(chef, (def.get_max_attaque() + def.get_max_defense() + def.get_max_vie()) \
							* float(VB.srv(2).get("coefficient", 0.0)) \
							* (chef.get_niveau_comp_services(2 - 1) + srv0) / srv0, true)
				else:
					att.set_bestiaire(def.race_idx, att.get_bestiaire(def.race_idx) + 1)
				if chef.is_alive():
					perso_tuer_perso(chef, def, coup_detat)
				else:
					perso_tuer_perso(att, def, coup_detat)
				chef.kills_chars += 1
			else:
				perso_tuer_perso(att, def, coup_detat)
				att.set_bestiaire(def.race_idx, att.get_bestiaire(def.race_idx) + 1)
				att.kills_chars += 1
				var ah: VendettaBuilding = S.houses[att.id]
				if ah.service_type == 2 and ah.built:
					var srv0b: float = float(GameDB.persos_cfg.get("start_service_lvl", 20))
					ah.service_utiliser(att, (def.get_max_attaque() + def.get_max_defense() + def.get_max_vie()) \
						* float(VB.srv(2).get("coefficient", 0.0)) \
						* ((att.get_niveau_comp_services(2 - 1) - srv0b + 1.0) / srv0b / 10.0 + 1.0), true)
		else:
			var n_eff: int = att.attack_cause_effects.size()
			for i in range(n_eff):
				var e: int = att.attack_cause_effects[i]
				var r: float = def.get_resistance(int(VB.of(e, "attack_resistance", -1)))
				if r > GameDB.res_min:
					if VB.rnd() < r and not (bool(VB.of(e, "envol", false)) and not Sorts.soulever(S, def, e)):
						var dur: int = int(VB.of(e, "duration", 0))
						var d2: int = -1
						if dur != -1:
							d2 = VB.clng(att.objet_equipe_gain_sup(att.get_niveau_comp_objets(int(VB.of(e, "skill_idx", 0))), dur))
						def.effet_temp_ajouter(e, d2, d2, att.master_id if att.is_projectile else att.id)
						S.ajouter_texte(def.x + def.width / 2.0, def.y - 9 * i, GameDB.get_object_effect_name(e, def.female))
			if def.is_ai:
				var cible_tc: VendettaCharacter = S.get_character(def.target_char_id)
				if def.action == 300:
					var src: VendettaCharacter = chef if (((att.kamikaze and att.is_summon) or att.is_projectile) and chef != null) else att
					if cible_tc != null and absf(src.x - def.x) + absf(src.y - def.y) < absf(cible_tc.x - def.x) + absf(cible_tc.y - def.y):
						def.attaquer_perso(src.id)
				else:
					if (att.kamikaze and att.is_summon) or att.is_projectile:
						def.attaquer_perso(att.master_id)
					else:
						def.attaquer_perso(att.id)
				if def.hp < def.get_max_vie() / 2.0 and def.hp < att.hp and not def.is_summon and VB.rnd() > 0.2:
					S.dialogue.appeler_de_laide(def.id)
					if def.step_len >= att.step_len and def.hp < att.hp and VB.rnd() > 0.9 and not def.ai_reckless:
						if S.houses[def.id].built:
							def.rentrer_maison(S.houses[def.id])
						elif S.castles[def.fief_id].is_visible():
							def.rentrer_chateau(S.castles[def.fief_id])
						else:
							S.ai.ia_deplacement_aleatoire(def.id)
						att.set_commentaires(_msg(13, att))
			elif def.is_inactif() or def.action == 2:
				if att.kamikaze and att.is_summon:
					def.attaquer_perso(att.master_id)
				else:
					def.attaquer_perso(att.id)
	else:
		var who2: VendettaCharacter = chef if (att.is_projectile and chef != null) else att
		who2.set_commentaires(_msg(3, who2))
		temp = _cfg("fumble_atk_loss")
	if att.is_projectile and chef != null and att.force_sort == 0:
		if experience:
			chef.set_attaque(chef.get_attaque() - temp)
		else:
			chef.attack = chef.get_attaque() - temp
	elif experience:
		att.set_attaque(att.get_attaque() - temp)
	else:
		att.attack = att.get_attaque() - temp


## Perso_Tuer_Perso
func perso_tuer_perso(att: VendettaCharacter, def: VendettaCharacter, coup_detat: bool = false) -> void:
	var S = VB.sim
	Grimoire.noter_mort(S, def)
	Primes.tuer(S, att, def)
	Caravanes.tuer(S, att, def)
	if Faune.depecer(S, att, def):
		return
	var tc: VendettaCharacter = S.get_character(def.target_char_id)
	if tc != null and tc.team_id == att.team_id and def.target_char_id != att.id and def.action == 300:
		tc.set_commentaires("")
		tc.set_commentaires(_msg(14, tc))
	var pille: bool = def.x + def.width >= att.x and def.y + def.height >= att.y \
		and def.x <= att.x + att.width and def.y <= att.y + att.height
	var it: int = -1
	if not pille:
		it = S.tresor_creer(VB.clng(def.x + def.width / 2.0 - AffTresorLargeur / 2.0), VB.clng(def.y + def.height / 2.0 - AffTresorHauteur / 2.0))
	var cg: float = _cfg("loot_gold_char")
	if pille:
		att.set_argent(att.get_argent() + def.get_argent() * cg)
	else:
		S.treasures[it].set_argent(S.treasures[it].get_argent() + def.get_argent() * cg)
	def.set_argent(def.get_argent() * (1.0 - cg))
	var cr: float = _cfg("loot_res_char")
	for i in range(GameDB.resources.size()):
		if pille:
			att.set_ressource(i, att.get_ressource(i) + def.get_ressource(i) * cr)
		else:
			S.treasures[it].set_ressource(i, S.treasures[it].get_ressource(i) + def.get_ressource(i) * cr)
		def.set_ressource(i, def.get_ressource(i) * (1.0 - cr))
	var co: float = _cfg("loot_obj_char")
	var cd: float = _cfg("loot_obj_destroy")
	for i in range(def.equipped.size()):
		if def.equipped[i] >= 0:
			var oi: int = def.equipped[i]
			if VB.rnd() < co and not bool(VB.of(oi, "indestructible", false)):
				if VB.rnd() > cd or Epiques.est(oi):   # an epic object is never destroyed
					if pille:
						att.objet_ajouter_inventaire(oi, true)
					else:
						S.treasures[it].ajouter_objet(oi)
				def.objet_equipes_detruire(i)
	for i in range(def.inventory.size()):
		var oi2: int = int(def.inventory[i]["obj_idx"])
		if oi2 >= 0:
			if VB.rnd() < co and not bool(VB.of(oi2, "indestructible", false)):
				if VB.rnd() > cd or Epiques.est(oi2):
					if pille:
						att.objet_ajouter_inventaire(oi2, true)
					else:
						S.treasures[it].ajouter_objet(oi2)
				def.objet_inventaire_detruire(i)
	if coup_detat:
		S.fiefs[att.fief_id].empereur_changer(att.id)
		att.attaquer_allies(false)
	if not pille:
		if S.treasures[it].is_empty():
			S.tresor_effacer(it)
		else:
			S.tresors_verifier(it)
	var tomb: int = int(VB.race(def.race_idx).get("tomb_decor", -1))
	if tomb >= 0:
		var lbl: String = "&" + def.name + " (" + GameDB.tr_ui("EtiquetteNiveau", "Niveau") + " " + str(VB.vint(def.niveau())) + ")" \
			+ (GameDB.tr_ui("EtiquetteTombeFeminin", " tuée par ") if def.female else GameDB.tr_ui("EtiquetteTombeMasculin", " tué par ")) + att.name
		S.decor_creer(tomb, int(def.x), int(def.y), lbl)


## Perso_Attaquer_Batiment
func perso_attaquer_batiment(att: VendettaCharacter, bat: VendettaBuilding, def: VendettaCharacter, no_chateau: int = -1) -> void:
	var S = VB.sim
	var spec0: float = float(GameDB.persos_cfg.get("start_special_lvl", 20))
	var chef: VendettaCharacter = S.get_character(att.master_id)
	var attaque: float = chef.attack if (att.is_projectile and chef != null and att.force_sort == 0) else att.attack
	var temp: float = bat.hp
	if temp > _cfg("max_dmg_bldg") and (not att.kamikaze or att.is_projectile):
		temp = _cfg("max_dmg_bldg")
	if temp > attaque:
		temp = attaque
	elif temp < 1.0:
		temp = 1.0
	var temp2: float = temp * _cfg("coef_dmg_bldg") * att.get_niveau_comp_speciales(1) / spec0
	bat.set_vie(bat.hp - temp2)
	Saisons.rallumer(S, bat)
	S.ajouter_degat(bat.x + bat.width / 4.0 + VB.rnd() * bat.width / 2.0, bat.y, temp2)
	if att.is_projectile and chef != null and att.force_sort == 0:
		chef.attack = chef.attack - temp
		chef.gestion_niveau_comp_speciale(1, temp)
	else:
		att.attack = att.attack - temp
		att.gestion_niveau_comp_speciale(1, temp)
	if not bat.is_visible():
		att.arreter()
		bat.under_construction = false
		if no_chateau >= 0:
			S.activer_effet(int(GameDB.global_effects.get("castle_destroy", -1)), bat.x, bat.y, bat.width, bat.height)
			for p in S.characters:
				if p.is_alive() and p.fief_id == no_chateau and VB.rnd() > 0.6:
					p.set_commentaires("")
					p.set_commentaires(_msg(12, p))
			if att.is_summon and chef != null:
				chef.kills_castles += 1
			else:
				att.kills_castles += 1
		else:
			if att.is_summon and chef != null:
				perso_piller_batiment(chef, bat)
				chef.kills_buildings += 1
			else:
				perso_piller_batiment(att, bat)
				att.kills_buildings += 1
			def.set_commentaires("")
			def.set_commentaires(_msg(5, def))
			S.activer_effet(int(GameDB.global_effects.get("house_destroy", -1)), bat.x, bat.y, bat.width, bat.height)
			if att.is_ai and def.in_own_house and VB.rnd() < 0.9:
				att.attaquer_perso(bat.numero)
	else:
		if no_chateau >= 0:
			S.activer_effet(att.get_effet_attaque(), VB.clng(bat.x + VB.rnd() * bat.width / 2.0 - bat.width / 4.0), VB.clng(bat.y + VB.rnd() * bat.height / 2.0 - bat.height / 4.0), bat.width, bat.height)
			for p in S.characters:
				if p.is_alive() and p.fief_id == no_chateau and not p.is_summon and not p.ai_egoist:
					if p.is_ai and VB.rnd() > 0.92:
						if att.kamikaze and att.is_summon:
							p.attaquer_perso(att.master_id)
						else:
							p.attaquer_perso(att.id)
					if VB.rnd() > 0.9:
						p.set_commentaires(_msg(11, p))
			if VB.rnd() > 0.9:
				S.dialogue.appeler_de_laide(att.id)
		else:
			S.activer_effet(att.get_effet_attaque(), VB.clng(bat.x + VB.rnd() * bat.width - bat.width / 2.0), VB.clng(bat.y + VB.rnd() * bat.height - bat.height / 2.0), bat.width, bat.height, true)
			if def.is_alive() and def.is_ai and not def.is_summon:
				if def.action != 300 and VB.rnd() > 0.75:
					def.attaquer_perso(att.id)
			if bat.get_vie() < bat.max_hp / 2.0 and VB.rnd() > 0.65:
				S.dialogue.appeler_de_laide(def.id)
			def.set_commentaires(_msg(4, def))


## Perso_Attaquer_Surface
func perso_attaquer_surface(att: VendettaCharacter, px: float, py: float, rayon: int, _joueur: bool, no_chateau: int = -1) -> void:
	var S = VB.sim
	var init_att: float = att.attack
	var att_min: float = 0.0
	# a projectile strikes with the strength of its thrower: whole for each one hit
	var chef: VendettaCharacter = S.get_character(att.master_id) if att.is_projectile and att.force_sort == 0 else null
	var force: float = chef.attack if chef != null else 0.0
	var reste: float = force
	var n: int = S.characters.size()
	# round who strikes (VB); round the target for a spell that jumps from it to the others
	var ici := Vector2(px, py) if not att.is_projectile and Alliages.est(att._eq_num(0)) else Vector2(att.x, att.y)
	for i in range(n):
		var p: VendettaCharacter = S.characters[i]
		if p.team_id != att.team_id and p.is_attackable() \
				and (rayon > sqrt(pow(p.x - ici.x, 2.0) + pow(p.y - ici.y, 2.0)) or (_touche(att, p) if att.is_projectile else i == att.target_char_id)):
			perso_attaquer_perso(att, p, false)
			if att_min > att.attack:
				att_min = att.attack
			att.attack = init_att
			if chef != null:
				reste = minf(reste, chef.attack)
				chef.attack = force
	for i in range(S.houses.size()):
		var h: VendettaBuilding = S.houses[i]
		if S.characters[i].team_id != att.team_id and h.is_visible() \
				and (rayon > sqrt(pow((h.x + h.width / 2.0) - ici.x, 2.0) + pow((h.y + h.width / 2.0) - ici.y, 2.0)) or (_touche(att, h) if att.is_projectile else i == att.target_house_id)):
			perso_attaquer_batiment(att, h, S.characters[i])
			if att_min > att.attack:
				att_min = att.attack
			att.attack = init_att
			if chef != null:
				reste = minf(reste, chef.attack)
				chef.attack = force
	for i in range(S.castles.size()):
		var c: VendettaBuilding = S.castles[i]
		if S.fiefs[i].team_id != att.team_id and c.is_visible() \
				and (rayon > sqrt(pow(c.x - ici.x, 2.0) + pow(c.y - ici.y, 2.0)) or (_touche(att, c) if att.is_projectile else i == att.target_castle_id)):
			perso_attaquer_batiment(att, c, S.characters[att.target_char_id], no_chateau)
			if att_min > att.attack:
				att_min = att.attack
			att.attack = init_att
			if chef != null:
				reste = minf(reste, chef.attack)
				chef.attack = force
	att.set_attaque(att_min)
	if chef != null:
		chef.set_attaque(reste)


## A projectile may burst on someone else than its target: it strikes what it
## touches, not a target still far away. By the outline: a dragon is wide.
func _touche(att: VendettaCharacter, cible) -> bool:
	return Rect2(att.x, att.y, att.width, att.height).grow(8.0).intersects(Rect2(cible.x, cible.y, cible.width, cible.height))


## Perso_Piller_Batiment
func perso_piller_batiment(att: VendettaCharacter, bat: VendettaBuilding) -> void:
	var S = VB.sim
	var it: int = S.tresor_creer(VB.clng(bat.x + bat.width / 2.0 - AffTresorLargeur / 2.0), VB.clng(bat.y + bat.width / 2.0 - AffTresorLargeur / 2.0))
	var tr: Treasure = S.treasures[it]
	tr.set_argent(tr.get_argent() + bat.gold * _cfg("loot_gold_house"))
	var rf: int = int(VB.bat(bat.building_type).get("crafted_resource", -1))
	if bat.is_shop and rf > 0 and bat.get_stock() > 0.0:
		tr.set_ressource(rf, tr.get_ressource(rf) + bat.get_stock() * _cfg("loot_res_house"))
	if bat.is_factory and bat.get_stock() > 0.0:
		var co: Array = VB.bat(bat.building_type).get("crafted_objects", [])
		for i in range(bat.nombre_stock_objet()):
			if bat.get_stock_objets(i) > 0.0:
				for _j in range(VB.clng(bat.get_stock_objets(i) - 1.0) + 1):
					if _cfg("loot_obj_house") > VB.rnd():
						tr.ajouter_objet(int(co[i]))
	if tr.is_empty():
		S.tresor_effacer(it)
	else:
		S.tresors_verifier(it)


## Perso_Demolir_Batiment
func perso_demolir_batiment(att: VendettaCharacter, bat: VendettaBuilding) -> void:
	var S = VB.sim
	var pille: bool = bat.x + bat.width >= att.x and bat.y + bat.height >= att.y \
		and bat.x <= att.x + att.width and bat.y <= att.y + att.height
	var it: int = -1
	if not pille:
		it = S.tresor_creer(VB.clng(bat.x + bat.width / 2.0 - AffTresorLargeur / 2.0), VB.clng(bat.y + bat.width / 2.0 - AffTresorLargeur / 2.0))
	if pille:
		att.set_argent(att.get_argent() + bat.gold)
	else:
		S.treasures[it].set_argent(S.treasures[it].get_argent() + bat.gold)
	var rf: int = int(VB.bat(bat.building_type).get("crafted_resource", -1))
	if bat.is_shop and rf > 0 and bat.get_stock() > 0.0:
		if pille:
			att.set_ressource(rf, att.get_ressource(rf) + bat.get_stock())
		else:
			S.treasures[it].set_ressource(rf, S.treasures[it].get_ressource(rf) + bat.get_stock())
	if bat.is_factory and bat.get_stock() > 0.0:
		var co: Array = VB.bat(bat.building_type).get("crafted_objects", [])
		for i in range(bat.nombre_stock_objet() + 1):
			if bat.get_stock_objets(i) > 0.0:
				for _j in range(VB.clng(bat.get_stock_objets(i) - 1.0) + 1):
					if pille:
						att.objet_ramasser_maison(i, bat)
					else:
						S.treasures[it].ajouter_objet(int(co[i]))
	for i in range(bat.house_inventory.size()):
		if bat.house_inventory[i] > -1:
			if pille:
				att.objet_ajouter_inventaire(bat.house_inventory[i], true)
			else:
				S.treasures[it].ajouter_objet(bat.house_inventory[i])
	if not pille:
		if S.treasures[it].is_empty():
			S.tresor_effacer(it)


## Perso_Pietinement
func perso_pietinement(perso: VendettaCharacter) -> void:
	var S = VB.sim
	var px: int = int(perso.x)
	var py: int = int(perso.y)
	var w: int = perso.width
	var h: int = perso.height
	var pne: int = perso.team_id
	for i in range(S.characters.size()):
		if perso.attack < perso.trample:
			perso.set_attaque(perso.trample)
		var o: VendettaCharacter = S.characters[i]
		if o.team_id != pne and o.is_attackable():
			if S.ai.est_superpose(px, py, int(o.x), int(o.y), w, h, o.width, o.height):
				if perso.trample > o.trample:
					perso_attaquer_perso(perso, o, false)
	for i in range(S.houses.size()):
		if perso.attack < perso.trample:
			perso.set_attaque(perso.trample)
		var hb: VendettaBuilding = S.houses[i]
		if S.characters[i].team_id != pne and hb.is_visible():
			if S.ai.est_superpose(px, py, hb.x, hb.y, w, h, hb.width, hb.height):
				perso_attaquer_batiment(perso, hb, S.characters[i])
	for i in range(S.castles.size()):
		var c: VendettaBuilding = S.castles[i]
		if S.ai.est_superpose(px, py, c.x, c.y, w, h, c.width, c.height):
			if c.is_visible() and S.fiefs[i].team_id != pne:
				perso_attaquer_batiment(perso, c, S.characters[perso.target_char_id], i)


## Perso_Hostile
func perso_hostile(perso: VendettaCharacter) -> void:
	var S = VB.sim
	var j: int = 0
	for f in S.fiefs:
		if f.team_id > j:
			j = f.team_id
	var nf: int = S.capacities.fief_ajouter_nouveau()
	var src: Fief = S.fiefs[perso.fief_id]
	var nfief: Fief = S.fiefs[nf]
	nfief.team_id = j + 1
	nfief.set_type_peuple(src.people_idx)
	nfief.name = perso.name
	nfief.age = src.age
	nfief.changing_age = src.changing_age
	nfief.age_timer = src.age_timer
	nfief.citizen_count = 1
	nfief.dead_count = 0 if perso.is_alive() else 1
	src.citizen_count -= 1
	src.dead_count -= 0 if perso.is_alive() else 1
	perso.fief_id = nf
	perso.team_id = nfief.team_id
	perso.arreter()
	for p in S.characters:
		if p.master_id == perso.id:
			p.fief_id = nf
			p.team_id = nfief.team_id
			if p.ai_order == 4:
				p.ai_order = 0
	perso.in_other_house = false
	perso.in_own_castle = false
	perso.in_other_castle = false


func perso_allie(p1: VendettaCharacter, p2: VendettaCharacter) -> bool:
	return p1.team_id == p2.team_id


func distance_persos(p1: VendettaCharacter, p2: VendettaCharacter) -> float:
	return sqrt(pow(p1.x - p2.x, 2.0) + pow(p1.y - p2.y, 2.0))


func distance_positions(x1: float, y1: float, x2: float, y2: float) -> float:
	return sqrt(pow(x1 - x2, 2.0) + pow(y1 - y2, 2.0))


# ---------------------------------------------------------------- UI/test helpers
func use_object(user: VendettaCharacter, inv_slot: int, _sim = null) -> bool:
	return user.equip_from_inventory(inv_slot)


func character_attack_character(a: VendettaCharacter, d: VendettaCharacter, _sim = null) -> void:
	perso_attaquer_perso(a, d)


func character_attack_building(a: VendettaCharacter, b: VendettaBuilding, _sim = null) -> void:
	var S = VB.sim
	if b.is_castle:
		perso_attaquer_batiment(a, b, S.characters[a.target_char_id], b.fief_id)
	else:
		perso_attaquer_batiment(a, b, S.characters[b.numero])


func kill_character(killer: VendettaCharacter, victim: VendettaCharacter, _sim = null) -> void:
	victim.set_vie(0.0)
	perso_tuer_perso(killer, victim)
