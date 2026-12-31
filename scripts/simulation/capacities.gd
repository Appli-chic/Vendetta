class_name Capacities
extends RefCounted
## Faithful port of ModCapacitesSpe.bas (object use, summons, projectiles,
## area effects, resurrection, taxes) plus Perso_Ajouter_Nouveau / Fief_Ajouter_Nouveau.


## Gestion_Utilisation_Speciale
func gestion_utilisation_speciale() -> void:
	var S = VB.sim
	var j: int = S.characters.size() - 1
	for i in range(j + 1):
		var p: VendettaCharacter = S.characters[i]
		# VB: ".NumeroProjectileLance >= 0 And Not .ProjectileEnCours" is a bitwise Not
		# on an Integer: only ProjectileEnCours = -1 blocks the launch.
		if p.projectile_launched >= 0 and (~p.projectiles_in_flight) != 0:
			creer_invocation(p.projectile_launched, p.projectile_count, p.id, p.get_effet_attaque(), true)
			p.projectile_launched = -1
		if p.used_obj_idx >= 0:
			var o: int = p.used_obj_idx
			var od: Dictionary = VB.obj(o)
			var comp: int = int(od.get("skill_idx", 0))
			var lvl: int = p.get_niveau_comp_objets(comp)
			if od.has("piege") or od.has("sort") or od.has("magie"):
				if od.has("magie"):
					Grimoire.lancer(S, p, o)
				elif od.has("piege"):
					Sorts.poser(S, p, o)
				else:
					Sorts.lancer(S, p, o)
				p.used_obj_idx = -1
				continue
			if int(od.get("summon_race", -1)) >= 0:
				creer_invocation(int(od.get("summon_race", -1)),
					1.0 if od.has("gardien") else p.objet_equipe_invocation_sup(lvl, float(od.get("qty", 0.0))),
					i, int(od.get("attack_effect", -1)), false,
					VB.vint(p.objet_equipe_invocation_sup(lvl, float(od.get("qty_max", 0.0)))),
					str(od.get("summon_ia", "")))
			if int(od.get("use_range", 0)) > 0:
				effets_proches(p, int(od.get("create_obj_ally", -1)), int(od.get("create_obj_enemy", -1)),
					p.objet_equipe_portee_sup(lvl, float(od.get("use_range", 0))),
					p.objet_equipe_bonus_sup(lvl, float(od.get("gain_hp", 0.0))) * p.manger_ressources_coef(0),
					p.objet_equipe_bonus_sup(lvl, float(od.get("gain_energy", 0.0))) * p.manger_ressources_coef(1),
					p.objet_equipe_bonus_sup(lvl, float(od.get("gain_magic", 0.0))) * p.manger_ressources_coef(2),
					p.objet_equipe_bonus_sup(lvl, float(od.get("gain_morale", 0.0))) * p.manger_ressources_coef(3),
					int(od.get("resurrect_count", 0)),
					p.objet_equipe_bonus_sup(lvl, float(od.get("qty", 0.0))),
					int(od.get("attack_effect", -1)), lvl, int(od.get("attack_resistance", -1)))
				if od.has("soin"):   # not in VB: the healer too
					var soin: float = p.objet_equipe_bonus_sup(lvl, float(od["gain_hp"]))
					p.hp_regen_pool += soin
					S.ajouter_degat(p.x + p.width / 2.0, p.y, soin, 1)
					S.activer_effet(int(od.get("attack_effect", -1)), p.x, p.y, p.width, p.height)
			else:
				if bool(od.get("self_resurrect", false)):
					ressusciter_perso(i, int(od.get("attack_effect", -1)))
				var gv: float = p.objet_equipe_bonus_sup(lvl, float(od.get("gain_hp", 0.0))) * p.manger_ressources_coef(0)
				p.hp_regen_pool += gv
				if gv > 0.0:
					S.ajouter_degat(p.x + p.width / 2.0, p.y, gv, 1)
				p.energy_regen_pool += p.objet_equipe_bonus_sup(lvl, float(od.get("gain_energy", 0.0))) * p.manger_ressources_coef(1)
				p.magic_regen_pool += p.objet_equipe_bonus_sup(lvl, float(od.get("gain_magic", 0.0))) * p.manger_ressources_coef(2)
				p.morale_regen_pool += p.objet_equipe_bonus_sup(lvl, float(od.get("gain_morale", 0.0))) * p.manger_ressources_coef(3)
				if int(od.get("summon_race", -1)) < 0:
					S.activer_effet(int(od.get("attack_effect", -1)), p.x, p.y, p.width, p.height)
			if bool(od.get("tax", false)):
				prelever_impots(p, float(od.get("qty", 0.0)), int(od.get("attack_effect", -1)), p.objet_equipe_portee_sup(lvl, float(od.get("use_range", 0))))
			var r: float = p.get_resistance(int(od.get("attack_resistance", -1)))
			if r > GameDB.res_min:
				if VB.rnd() < r:
					effet_sur_perso(p, o, lvl, 0, i)
			p.used_obj_idx = -1


## Prelever_Impots
func prelever_impots(perso: VendettaCharacter, quantite: float, effet: int, portee: int) -> void:
	var S = VB.sim
	var total: int = 0
	var nf: int = perso.fief_id
	var no: int = perso.id
	for i in range(S.characters.size()):
		var p: VendettaCharacter = S.characters[i]
		if p.fief_id == nf and i != no:
			if p.is_alive():
				if portee >= S.combat.distance_persos(p, perso):
					var t: int = VB.clng(p.get_argent() * quantite)
					p.set_argent(p.get_argent() - t)
					total += t
					S.ajouter_degat(p.x + p.width / 2.0, p.y, -t, 2)
			var h: VendettaBuilding = S.houses[i]
			if h.is_visible():
				if h.gold >= 1.0 / quantite:
					if portee >= sqrt(pow(h.x - perso.x, 2.0) + pow(h.y - perso.y, 2.0)):
						var t2: int = VB.clng(h.gold * quantite)
						h.gold -= t2
						total += t2
						S.ajouter_degat(h.x + h.width / 2.0, h.y, -t2, 2)
	perso.set_argent(perso.get_argent() + total)
	S.activer_effet(effet, perso.x, perso.y, perso.width, perso.height)
	S.ajouter_degat(perso.x + perso.width / 2.0, perso.y, total, 2, true)


## Creer_Invocation
func creer_invocation(numero_invocation: int, quantite: float, numero_chef: int, effet_visuel: int,
		projectile: bool = false, quantite_max: int = 0, fichier_ia: String = "") -> int:
	var S = VB.sim
	var chef: VendettaCharacter = S.characters[numero_chef]
	var n: int = _quantite_invocations_aleatoire(quantite)
	var k: int = -1
	var tx: float = 0.0
	var ty: float = 0.0
	var l: int = 0
	for i in range(n):
		k = 0
		if quantite_max > 1:
			for j in range(S.characters.size()):
				var pj: VendettaCharacter = S.characters[j]
				if pj.master_id == numero_chef and pj.race_idx == numero_invocation:
					k += 1
					if k >= quantite_max:
						pj.set_vivant(false)
						break
		k = -1
		for j in range(S.characters.size()):
			var pj2: VendettaCharacter = S.characters[j]
			if pj2.is_summon and not pj2.is_alive() and not S.houses[j].is_visible():
				k = j
				break
		if k == -1:
			k = perso_ajouter_nouveau()
		else:
			S.characters[k].init(k)
		var p: VendettaCharacter = S.characters[k]
		p.fief_id = chef.fief_id
		p.team_id = chef.team_id
		p.is_projectile = projectile
		p.changer_race_personnage(numero_invocation)
		p.changer_race_personnage_equipement()
		p.is_ai = not projectile
		if fichier_ia == "":
			p.choose_ai = false
		else:
			p.choose_ai = true
			p.ai_file = fichier_ia
			p.ai_number = S.ai.charger_ia(p.ai_file)
			S.ai.ia_init_perso(k)
		p.ai_order = 0
		p.master_id = numero_chef
		if projectile:
			p.max_attack = VB.clng(chef.get_max_attaque())
			p.special_skills[1] = chef.get_niveau_comp_speciales(1)
			for e in chef.attack_cause_effects:
				var c: int = int(VB.of(e, "skill_idx", 0))
				if c >= 0 and c < p.object_skills.size():
					p.object_skills[c] = chef.get_niveau_comp_objets(c)
		p.actualiser_bonus()
		p.set_vivant(true)
		p.energy = p.get_max_energie()
		p.magic = p.get_max_magie()
		p.morale = p.get_max_moral()
		p.randomize_appearance()
		if p.is_projectile:
			chef.projectiles_in_flight += 1
			p.x = VB.clng(chef.x + chef.width / 2.0 - p.width / 2.0)
			p.y = VB.clng(chef.y + chef.height / 2.0 - p.height / 2.0)
			var pa: float = chef.get_portee_attaque()
			if i == 0:
				match chef.action:
					300:
						var tc: VendettaCharacter = S.characters[chef.target_char_id]
						tx = VB.clng(tc.x + tc.width / 2.0)
						ty = VB.clng(tc.y + tc.height / 2.0)
						p.projectile_target_type = 0
					301:
						var th: VendettaBuilding = S.houses[chef.target_house_id]
						tx = VB.clng(th.x + th.width / 2.0)
						ty = VB.clng(th.y + th.height / 2.0)
						p.projectile_target_type = 1
					302:
						var tcs: VendettaBuilding = S.castles[chef.target_castle_id]
						tx = VB.clng(tcs.x + tcs.width / 2.0)
						ty = VB.clng(tcs.y + tcs.height / 2.0)
						p.projectile_target_type = 2
					_:
						tx = chef.target_ground_x
						ty = chef.target_ground_y
						chef.action = 1
						p.projectile_target_type = chef.projectile_target_type
				l = VB.clng(sqrt(pow(tx - p.x, 2.0) + pow(ty - p.y, 2.0)))
				if l == 0:
					l = 1
				p.aller_a(VB.clng(pa * 2.0 / l * (tx - p.x) + p.x), VB.clng(pa * 2.0 / l * (ty - p.y) + p.y))
			else:
				match chef.action:
					300: p.projectile_target_type = 0
					301: p.projectile_target_type = 1
					302: p.projectile_target_type = 2
					_: p.projectile_target_type = chef.projectile_target_type
				var off: int = i * 32 if i % 2 == 0 else -i * 32
				p.aller_a(VB.clng(pa * 2.0 / l * (tx - p.x) + p.x + off), VB.clng(pa * 2.0 / l * (ty - p.y) + p.y + off))
		else:
			var m: int = VB.vint(i / 8.0) + 1
			match i % 8:
				0: p.master_offset_x = chef.width * m; p.master_offset_y = 0
				1: p.master_offset_x = -chef.width * m; p.master_offset_y = 0
				2: p.master_offset_x = 0; p.master_offset_y = chef.height * m
				3: p.master_offset_x = 0; p.master_offset_y = -chef.height * m
				4: p.master_offset_x = -chef.width * m; p.master_offset_y = -chef.height * m
				5: p.master_offset_x = chef.width * m; p.master_offset_y = -chef.height * m
				6: p.master_offset_x = -chef.width * m; p.master_offset_y = chef.height * m
				7: p.master_offset_x = chef.width * m; p.master_offset_y = chef.height * m
			p.x = chef.x + p.master_offset_x
			p.y = chef.y + p.master_offset_y
			match chef.action:
				300: p.attaquer_perso(chef.target_char_id)
				301: p.attaquer_maison(chef.target_house_id)
				302: p.attaquer_chateau(chef.target_castle_id)
				_: p.aller_a(chef.dir_x + p.master_offset_x, chef.dir_y + p.master_offset_y)
			if effet_visuel >= 0 and not projectile:
				S.activer_effet(effet_visuel, p.x, p.y, p.width, p.height)
			p.set_commentaires(S.commentaire_message(33, p))
	if not projectile:
		S.dialogue.ordonner_formation(numero_chef, -1, true)
	return k


func _quantite_invocations_aleatoire(q: float) -> int:
	var i: int = VB.vint(q)
	return i + (1 if VB.rnd() < q - i else 0)


## Perso_Ajouter_Nouveau
func perso_ajouter_nouveau(player_id: int = 0) -> int:
	var S = VB.sim
	var i: int = S.characters.size()
	var p := VendettaCharacter.new()
	S.characters.append(p)
	var h := VendettaBuilding.new()
	h.id = i
	h.numero = i
	S.houses.append(h)
	p.init(i)
	S.ai.nombre_ias(S.characters.size())
	p.joueur = player_id
	if S.confrontation and player_id > 0:
		p.x = VB.clng(VB.rnd() * (S.world.width * S.world.tile_w - p.width))
		p.y = VB.clng(VB.rnd() * (S.world.height * S.world.tile_h - p.height))
		p.fief_id = fief_ajouter_nouveau()
		p.team_id = i
		S.fiefs[p.fief_id].team_id = i
		S.fiefs[p.fief_id].age = GameDB.num_official_ages - 1
	return i


## Fief_Ajouter_Nouveau
func fief_ajouter_nouveau() -> int:
	var S = VB.sim
	var nf: int = S.fiefs.size()
	var f := Fief.new()
	S.fiefs.append(f)
	f.init(nf)
	var c := VendettaBuilding.new()
	c.is_castle = true
	c.id = nf
	c.fief_id = nf
	c.max_hp = 1
	S.castles.append(c)
	return nf


## Effets_Proches
func effets_proches(lanceur: VendettaCharacter, objet_ami: int, objet_ennemi: int, zone: int,
		gain_vie: float, gain_energie: float, gain_magie: float, gain_moral: float,
		resurrection: int, quantite: int, effet_visuel: int, niveau: int, resistance: int) -> void:
	var S = VB.sim
	if quantite < 1:
		quantite = 1
	var deja: Array[int] = []
	var ami: bool = false
	for _n in range(quantite):
		var cible: int = -1
		var dist: float = sqrt(pow(S.world.width * S.world.tile_w, 2.0) + pow(S.world.height * S.world.tile_h, 2.0))
		for i in range(S.characters.size()):
			var p: VendettaCharacter = S.characters[i]
			var alive: bool = p.is_alive()
			var same: bool = lanceur.team_id == p.team_id
			var ok: bool = (objet_ami >= 0 and alive and same) \
				or (objet_ennemi >= 0 and alive and not same) \
				or (same and ((p.get_vie() < p.get_max_vie() and alive and resurrection == 0) or (not alive and resurrection > 0 and not p.is_summon)))
			if i != lanceur.id and ok:
				if p.is_attackable():
					var d: float = sqrt(pow(lanceur.x - p.x, 2.0) + pow(lanceur.y - p.y, 2.0))
					if dist > d:
						var r: float = p.get_resistance(resistance)
						if r > GameDB.res_min:
							if VB.rnd() < r:
								if not deja.has(i):
									cible = i
									dist = d
									ami = lanceur.team_id == p.team_id
		if cible >= 0 and dist < zone:
			var c: VendettaCharacter = S.characters[cible]
			if not c.is_alive() and resurrection > 0:
				ressusciter_perso(cible, effet_visuel)
			if gain_vie + gain_energie + gain_magie + gain_moral > 0.0:
				c.hp_regen_pool += gain_vie
				if gain_vie > 0.0:
					S.ajouter_degat(c.x + c.width / 2.0, c.y, gain_vie, 1)
				c.energy_regen_pool += gain_energie
				c.magic_regen_pool += gain_magie
				c.morale_regen_pool += gain_moral
			if ami:
				effet_sur_perso(c, objet_ami, niveau, 1, lanceur.id)
			else:
				effet_sur_perso(c, objet_ennemi, niveau, 2, lanceur.id)
			deja.append(cible)
			if effet_visuel >= 0:
				S.activer_effet(effet_visuel, c.x, c.y, c.width, c.height)
		else:
			break


## Effet_Sur_Perso
func effet_sur_perso(perso: VendettaCharacter, objet: int, niveau: int, indice: int, no_lanceur: int) -> void:
	if objet > -1:
		var od: Dictionary = VB.obj(objet)
		var t: int = -1
		match indice:
			0: t = int(od.get("create_obj", -1))
			1: t = int(od.get("create_obj_ally", -1))
			2: t = int(od.get("create_obj_enemy", -1))
		if t > -1:
			var dur: int = int(od.get("duration", 0))
			if dur != 0:
				var d: int = -1 if dur == -1 else VB.clng(perso.objet_equipe_gain_sup(niveau, dur))
				perso.effet_temp_ajouter(t, d, -1, no_lanceur)
			else:
				var q: float = float(od.get("qty", 0.0))
				if q > 1.0:
					for _k in range(VB.clng(q)):
						perso.objet_ajouter_inventaire(t, true)
				else:
					perso.objet_ajouter_inventaire(t, true)


## Ressusciter_Perso
func ressusciter_perso(i: int, effet_visuel: int) -> void:
	var S = VB.sim
	var p: VendettaCharacter = S.characters[i]
	p.set_vivant(true)
	p.hp = p.get_max_vie() * 0.05
	p.hp_regen_pool = p.get_max_vie() * (1.0 - 0.05)
	if effet_visuel >= 0:
		S.activer_effet(effet_visuel, p.x, p.y, p.width, p.height)
