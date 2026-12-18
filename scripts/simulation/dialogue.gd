class_name Dialogue
extends RefCounted
## Faithful port of ModDialogue.bas (calls for help and orders given to soldiers).

const CHANCE_REPONDRE_AIDE: float = 3.0
const CHANCE_REPONDRE_ORDRE: float = 0.1
const INTERVAL_SOLDATS_X: int = 24
const INTERVAL_SOLDATS_Y: int = 24


func _msg(n: int, p: VendettaCharacter) -> String:
	return VB.sim.commentaire_message(n, p)


func _say_reset(p: VendettaCharacter, n: int) -> void:
	p.set_commentaires("")
	p.set_commentaires(_msg(n, p))


## Appeler_De_lAide
func appeler_de_laide(indice_perso: int) -> void:
	var S = VB.sim
	var victim: VendettaCharacter = S.characters[indice_perso]
	var pne: int = victim.team_id
	for i in range(S.characters.size()):
		var p: VendettaCharacter = S.characters[i]
		if p.team_id != pne or not p.is_ai:
			continue
		if p.ai_protector and p.soldiers_count > 4:
			match victim.action:
				300:
					if victim.is_ai:
						_say_reset(victim, 6)
					ordonner_chargez(i, 0, victim.target_char_id, false, false, false, true)
					p.set_commentaires(_msg(10, p))
				301:
					if victim.is_ai:
						_say_reset(victim, 7)
					ordonner_chargez(i, 1, victim.target_house_id, false, false, false, true)
					p.set_commentaires(_msg(10, p))
				302:
					if victim.is_ai:
						_say_reset(victim, 8)
					ordonner_chargez(i, 2, victim.target_castle_id, false, false, false, true)
					p.set_commentaires(_msg(10, p))
				_:
					for j in range(S.characters.size()):
						var pj: VendettaCharacter = S.characters[j]
						var r: float = VB.rnd()  # VB evaluates every operand (no short-circuit)
						if (pj.action == 300 and pj.target_char_id == indice_perso) \
								or (pj.action == 301 and pj.target_house_id == indice_perso and r < 0.5):
							if victim.is_ai:
								_say_reset(victim, 9)
							ordonner_chargez(i, 0, pj.id, false, false, false, true)
							p.set_commentaires(_msg(10, p))
							break
		elif not p.is_summon and not p.ai_pacific and not p.ai_egoist:
			if p.action < 102 and p.vitality == 1.0:
				if VB.rnd() < CHANCE_REPONDRE_AIDE / (S.fiefs[victim.fief_id].citizen_count + 1):
					match victim.action:
						300:
							if victim.is_ai:
								_say_reset(victim, 6)
							p.attaquer_perso(victim.target_char_id)
							p.set_commentaires(_msg(10, p))
						301:
							if victim.is_ai:
								_say_reset(victim, 7)
							p.attaquer_maison(victim.target_house_id)
							p.set_commentaires(_msg(10, p))
						302:
							if victim.is_ai:
								_say_reset(victim, 8)
							p.attaquer_chateau(victim.target_castle_id)
							p.set_commentaires(_msg(10, p))
						_:
							for j in range(S.characters.size()):
								var pj: VendettaCharacter = S.characters[j]
								var r: float = VB.rnd()
								if (pj.action == 300 and pj.target_char_id == indice_perso) \
										or (pj.action == 301 and pj.target_house_id == indice_perso and r < 0.5):
									if victim.is_ai:
										_say_reset(victim, 9)
									p.attaquer_perso(pj.id)
									p.set_commentaires(_msg(10, p))
									break


## Ordonner_Chargez
func ordonner_chargez(indice_perso: int, type_cible: int = -1, indice_cible: int = -1,
		ctrl: bool = false, shift: bool = false, _alt: bool = false, sans_commentaires: bool = false) -> void:
	var S = VB.sim
	var chef: VendettaCharacter = S.characters[indice_perso]
	if type_cible == -1:
		match chef.action:
			300:
				type_cible = 0
				if indice_cible == -1:
					indice_cible = chef.target_char_id
			301:
				type_cible = 1
				if indice_cible == -1:
					indice_cible = chef.target_house_id
			302:
				type_cible = 2
				if indice_cible == -1:
					indice_cible = chef.target_castle_id
	var nombre_max: int
	if shift:
		nombre_max = 10 if ctrl else 5
	else:
		nombre_max = 1 if ctrl else chef.soldiers_count
	var envoyes: int = 0
	for i in range(S.characters.size()):
		var p: VendettaCharacter = S.characters[i]
		if p.master_id == indice_perso and p.is_alive() and not p.is_in_combat() \
				and not p.incommandable and p.attitude == 0 and p.ai_order == 0 \
				and not p.choose_ai and p.action != 2 and p.action != 3:
			match type_cible:
				0:
					p.attaquer_perso(indice_cible)
					p.ai_order = 1
					p.ai_target_id = indice_cible
				1:
					p.attaquer_maison(indice_cible)
					p.ai_order = 2
					p.ai_target_id = indice_cible
				2:
					p.attaquer_chateau(indice_cible)
					p.ai_order = 3
					p.ai_target_id = indice_cible
				_:
					var c: VendettaCharacter = S.characters[p.master_id]
					p.aller_a(c.dir_x + p.master_offset_x, c.dir_y + p.master_offset_y)
					p.master_pos_x = p.x
					p.master_pos_y = p.y
			if VB.rnd() < CHANCE_REPONDRE_ORDRE and not sans_commentaires:
				p.set_commentaires(_msg(31, p))
			envoyes += 1
			if envoyes >= nombre_max:
				break
	if envoyes > 0 and not sans_commentaires:
		match type_cible:
			0: _say_reset(chef, 25 if envoyes == 1 else 26)
			1: _say_reset(chef, 27 if envoyes == 1 else 28)
			2: _say_reset(chef, 29 if envoyes == 1 else 30)
			_: _say_reset(chef, 23)


## Ordonner_Arret
func ordonner_arret(indice_perso: int, armee_selectionnee: bool = false, soldats: Array = []) -> void:
	var S = VB.sim
	var commentaire: bool = false
	if armee_selectionnee:
		for sid in soldats:
			S.cmd_perso_arreter(int(sid))
			S.cmd_perso_definir_ia_ordre(int(sid), 0)
		commentaire = true
	else:
		for i in range(S.characters.size()):
			var p: VendettaCharacter = S.characters[i]
			if p.master_id == indice_perso and p.is_alive() and not p.incommandable and not p.choose_ai:
				S.cmd_perso_arreter(i)
				S.cmd_perso_definir_ia_ordre(i, 0)
				commentaire = true
	if commentaire:
		var c: VendettaCharacter = S.characters[indice_perso]
		S.cmd_perso_definir_commentaires(c.id, "")
		S.cmd_perso_definir_commentaires(c.id, _msg(21, c))


## Ordonner_Formation
func ordonner_formation(indice_perso: int, changer_formation: bool = false, sans_commentaires: bool = false) -> void:
	var S = VB.sim
	var chef: VendettaCharacter = S.characters[indice_perso]
	if changer_formation:
		chef.changer_formation()
	var rangee: int = VB.clng(VB.vint(sqrt(chef.soldiers_count)) * 1.5)
	if rangee == 0:
		rangee = 1
	var x: int = 0
	var y: int = 0
	match chef.formation:
		0:
			rangee = VB.clng(rangee / 1.5)
			x = VB.clng(INTERVAL_SOLDATS_X * rangee / 2.0 - INTERVAL_SOLDATS_X / 2.0)
			y = VB.clng(INTERVAL_SOLDATS_Y * rangee / 2.0 + INTERVAL_SOLDATS_Y / 2.0)
		1, 2:
			x = VB.clng(INTERVAL_SOLDATS_X * rangee / 2.0 - INTERVAL_SOLDATS_X / 2.0)
			y = 0
		3, 4:
			x = 0
			y = VB.clng(INTERVAL_SOLDATS_Y * rangee / 2.0 - INTERVAL_SOLDATS_Y / 2.0)
	var j: int = 0
	var i: int = 0
	var n: int = S.characters.size()
	while i < n:
		var p: VendettaCharacter = S.characters[i]
		if p.master_id == indice_perso and p.is_alive() and p.ai_order == 0 \
				and p.attitude == 0 and not p.incommandable and not p.choose_ai:
			# VB: Mod with a zero divisor never happens since Rangee >= 1 here,
			# except after "Rangee / 1.5" rounds 1 to 1 (CLng(0.667) = 1).
			var first: bool = (j % rangee == 0) if rangee != 0 else true
			match chef.formation:
				0, 1:
					if first:
						y -= INTERVAL_SOLDATS_Y
						x -= INTERVAL_SOLDATS_X * (rangee - 1)
					else:
						x += INTERVAL_SOLDATS_X
				2:
					if first:
						y += INTERVAL_SOLDATS_Y
						x -= INTERVAL_SOLDATS_X * (rangee - 1)
					else:
						x += INTERVAL_SOLDATS_X
				3:
					if first:
						x -= INTERVAL_SOLDATS_X
						y -= INTERVAL_SOLDATS_Y * (rangee - 1)
					else:
						y += INTERVAL_SOLDATS_Y
				4:
					if first:
						x += INTERVAL_SOLDATS_X
						y -= INTERVAL_SOLDATS_Y * (rangee - 1)
					else:
						y += INTERVAL_SOLDATS_Y
			if x == 0 and y == 0:
				i -= 1  # same soldier takes the next slot (the leader's own spot is skipped)
			else:
				p.master_offset_x = x
				p.master_offset_y = y
				var c: VendettaCharacter = S.characters[p.master_id]
				if not c.is_in_combat():
					p.aller_a(c.dir_x + p.master_offset_x, c.dir_y + p.master_offset_y)
					p.master_pos_x = p.dir_x
					p.master_pos_y = p.dir_y
			j += 1
		i += 1
	if not sans_commentaires:
		if chef.moving:
			chef.set_commentaires(_msg(23, chef))
		else:
			chef.set_commentaires(_msg(22, chef))


## Ordonner_Activer_IA
func ordonner_activer_ia(indice_perso: int, ia: bool = true) -> void:
	var S = VB.sim
	if S.characters[indice_perso].soldiers_count > 0:
		for i in range(S.characters.size()):
			var p: VendettaCharacter = S.characters[i]
			if p.master_id == indice_perso and p.is_alive():
				if p.is_ai != ia:
					S.cmd_perso_definir_ia(i, ia)


## Ordonner_Deplacement
func ordonner_deplacement(perso: VendettaCharacter, soldats: Array, x: int, y: int) -> void:
	var S = VB.sim
	for sid in soldats:
		var p: VendettaCharacter = S.characters[int(sid)]
		S.cmd_perso_deplacer(p.id, x + p.master_offset_x, y + p.master_offset_y)
		S.cmd_perso_definir_chef_position(p.id, x + p.master_offset_x, y + p.master_offset_y)
		S.cmd_perso_definir_ia_ordre(p.id, 0)
		if VB.rnd() < CHANCE_REPONDRE_ORDRE and p.id != perso.id:
			S.cmd_perso_definir_commentaires(p.id, _msg(31, p))
	S.cmd_perso_definir_commentaires(perso.id, _msg(23, perso))


func _ordonner_attaque(perso: VendettaCharacter, soldats: Array, cible: int, kind: int) -> void:
	var S = VB.sim
	if cible < 0:
		return
	for sid in soldats:
		var k: int = int(sid)
		match kind:
			1: S.cmd_perso_attaquer_perso(k, cible)
			2: S.cmd_perso_attaquer_maison(k, cible)
			3: S.cmd_perso_attaquer_chateau(k, cible)
		S.cmd_perso_definir_ia_ordre(k, kind)
		S.cmd_perso_definir_ia_cible(k, cible)
		if VB.rnd() < CHANCE_REPONDRE_ORDRE and k != perso.id:
			S.cmd_perso_definir_commentaires(k, _msg(31, S.characters[k]))
	var base: int = 23 + kind * 2  # 25/27/29 single, 26/28/30 several
	S.cmd_perso_definir_commentaires(perso.id, _msg(base if soldats.size() == 1 else base + 1, perso))


## Ordonner_Attaquer_Perso
func ordonner_attaquer_perso(perso: VendettaCharacter, soldats: Array, cible: int) -> void:
	_ordonner_attaque(perso, soldats, cible, 1)


## Ordonner_Attaquer_Maison
func ordonner_attaquer_maison(perso: VendettaCharacter, soldats: Array, cible: int) -> void:
	_ordonner_attaque(perso, soldats, cible, 2)


## Ordonner_Attaquer_Chateau
func ordonner_attaquer_chateau(perso: VendettaCharacter, soldats: Array, cible: int) -> void:
	_ordonner_attaque(perso, soldats, cible, 3)


## Ordonner_Garder_Perso
func ordonner_garder_perso(perso: VendettaCharacter, soldats: Array, cible: int) -> void:
	var S = VB.sim
	if cible < 0:
		return
	var c: VendettaCharacter = S.characters[cible]
	for sid in soldats:
		var p: VendettaCharacter = S.characters[int(sid)]
		S.cmd_perso_definir_ia_ordre(p.id, 4)
		S.cmd_perso_definir_ia_cible(p.id, cible)
		# VB uses Largeur for the Y offset too.
		S.cmd_perso_deplacer(p.id, VB.clng(c.x + c.width / 2.0 - p.width / 2.0), VB.clng(c.y + c.width / 2.0 - p.height / 2.0))
	S.cmd_perso_definir_commentaires(perso.id, _msg(38 if soldats.size() == 1 else 39, perso))
