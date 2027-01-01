class_name Sorts
extends RefCounted
## Spells and traps that hinder more than they kill (not in the VB game): frost
## that slows, a tornado that carries people into the air, traps hidden on the
## ground. They are alloy objects (Alliages.LISTE); this is what they do.

## Their projectiles, races added after those of the game: `cause` is the
## effect left on whoever is hit ("givre" or "envol", keys of Alliages.LISTE)
const PROJECTILES: Dictionary = {
	"givre": {"width": 18, "height": 18, "speed": 12, "cause": "givre", "attack_effect": 39, "attack_resistance": 3},
	"grand_givre": {"width": 30, "height": 30, "speed": 10, "cause": "givre", "attack_effect": 39, "attack_resistance": 3, "aoe_radius": 44},
	"tornade": {"width": 34, "height": 40, "speed": 9, "cause": "envol", "attack_effect": 13, "attack_resistance": -1, "aoe_radius": 36},
}
## The guardian of the imperial era, a race of its own: characteristics that
## differ from those of its model, the crystal golem
const GARDIEN: Dictionary = {"attack": 130, "defense": 50, "armor": 20, "coef_hp": 18.0, "speed": 4}
const MODELE_GARDIEN: int = 70
const CHUTE: float = 0.7               # seconds a star or a meteor is seen falling
const MODELE: int = 89                 # in GameDB.races, the frost orb

const ENVOL: float = 3.0               # seconds in the air
const ENVOL_MAX: float = 4.5           # with much skill
const REPIT: float = 6.0               # ... before a tornado can carry them again
const TROP_GRAND: int = 60             # px: no wind lifts something that large
const HAUTEUR: float = 30.0            # px, how high

const PIEGES_MAX: int = 4              # on the ground, per person: the oldest goes
const PIEGE_DUREE: float = 300.0       # seconds before it rots away
const PIEGE_ARMEMENT: float = 1.5      # ... before it can close
const PIEGE_FERME: float = 3.0         # ... it stays there once closed
const PIEGE_TAILLE: int = 24
const PIEGE_ECART: float = 20.0        # px between two of the same side
const PIEGE_REPERE: float = 56.0       # px from which a hero makes out one of the enemy's
const IA_PORTEE: float = 200.0         # px, an enemy close enough for the AI to lay one
const IA_RESERVE: int = 2              # traps an AI carries
const IA_BOURSE: float = 1.5           # x the price they must own to buy one
const IA_MAGES: Array[String] = ["Magicien.ia", "Magicien offensif.ia", "Pyromage.ia", "Necromancien.ia",
	"Necromancien offensif.ia", "Elementaliste offensif.ia", "Clerc.ia"]

## Who buys the spells marked `ia`
const IA_METIERS: Dictionary = {
	"mage": IA_MAGES,
	"soin": ["Clerc.ia", "Pretre.ia", "Guerisseur.ia"],
	"necro": ["Necromancien.ia", "Necromancien offensif.ia"],
	"tecto": ["Tecto-mage.ia", "Elementaliste offensif.ia"],
	"invocateur": ["Tecto-mage.ia", "Magicien.ia", "Elementaliste offensif.ia", "Necromancien offensif.ia"],
	"gardien": ["Tecto-mage.ia", "Magicien.ia", "Magicien offensif.ia", "Elementaliste offensif.ia"],
	"guerrier": ["Barbare offensif.ia", "Chevalier offensif.ia", "Chevalier de l'ordre.ia", "Chevalier du chaos.ia", "Commandant offensif.ia",
		"Paladin offensif.ia", "Brise-mur offensif.ia", "Mercenaire.ia", "Cavalier.ia"],
	"garde": ["Porte-bouclier.ia", "Paladin offensif.ia", "Chevalier de l'ordre.ia", "Commandant offensif.ia", "Milicien.ia"],
	"ombre": ["Assassin offensif.ia", "Arbaletrier offensif.ia"],
	"ingenieur": ["Artilleur.ia", "Defenseur.ia", "Milicien.ia", "Mercenaire.ia"],
}

static var races: Dictionary = {}      # key of PROJECTILES -> number in GameDB.races
static var effets: Dictionary = {}     # "givre", "envol" -> number in GameDB.objects


# ================================================================ data
## After the objects of Alliages
static func creer() -> void:
	races = {}
	effets = {}
	for o in range(Alliages.premier, GameDB.objects.size()):
		for cle in ["givre", "envol"]:
			if GameDB.objects[o].has(cle):
				effets[cle] = o
	for cle: String in PROJECTILES:
		var r: Dictionary = GameDB.races[MODELE].duplicate(true)
		for c in PROJECTILES[cle]:
			r[c] = PROJECTILES[cle][c]
		r["id"] = GameDB.races.size()
		r["attack_cause_effect"] = effets[PROJECTILES[cle]["cause"]]
		races[cle] = r["id"]
		GameDB.races.append(r)
	var g: Dictionary = GameDB.races[MODELE_GARDIEN].duplicate(true)
	g.merge(GARDIEN, true)
	g["id"] = GameDB.races.size()
	races["gardien"] = g["id"]
	GameDB.races.append(g)
	for o in range(Alliages.premier, GameDB.objects.size()):
		var od: Dictionary = GameDB.objects[o]
		var race: String = "gardien" if od.has("gardien") else str(od.get("sort", {}).get("projectile", ""))
		if race != "":
			for c in ["name_m", "name_f", "name_m_plural", "name_f_plural"]:
				GameDB.races[races[race]][c] = od["name"]
		if od.has("gardien"):
			od["summon_race"] = races[race]
			od["summon_raw"] = str(races[race] + 1)


static func _ticks(S: GameSimulation, secondes: float) -> int:
	return int(secondes * maxi(1, S.speed_hz))


static func givre(p: VendettaCharacter) -> bool:
	for e in p.temp_effects:
		if int(e["obj_idx"]) == int(effets.get("givre", -2)):
			return true
	return false


# ================================================================ casting
## Whom a spell goes to: the opponent, else whoever is attacking them, else for
## a player the nearest enemy. null: nobody within `portee`
static func cible(S: GameSimulation, p: VendettaCharacter, portee: float) -> VendettaCharacter:
	var mieux: VendettaCharacter = null
	var mieux_note: float = INF
	for q in S.characters:
		if q.team_id == p.team_id or q.is_projectile or not q.is_attackable():
			continue
		var d: float = _pieds(q).distance_to(_pieds(p))
		if d > portee:
			continue
		if p.action == VendettaCharacter.ACTION_ATTACK_CHAR and p.target_char_id == q.id:
			return q
		if q.action == VendettaCharacter.ACTION_ATTACK_CHAR and q.target_char_id == p.id:
			d -= 100000.0
		elif p.is_ai:
			continue
		if d < mieux_note:
			mieux_note = d
			mieux = q
	return mieux


static func _portee(p: VendettaCharacter, od: Dictionary) -> float:
	return p.objet_equipe_portee_sup(p.get_niveau_comp_objets(int(od["skill_idx"])), float(od["sort"]["portee"]))


## The strength is that of the spell and of the caster's skill: neither their
## weapon nor how tired their arm is counts
static func lancer(S: GameSimulation, p: VendettaCharacter, objet: int) -> void:
	var od: Dictionary = GameDB.objects[objet]
	var sort: Dictionary = od["sort"]
	var q: VendettaCharacter = cible(S, p, _portee(p, od) + 32.0)
	if q == null:
		return
	if sort.has("pluie"):
		_faire_tomber(S, p, objet, q)
		return
	var avant: Array = [p.action, p.target_ground_x, p.target_ground_y]
	var k: int = S.capacities.creer_invocation(races[sort["projectile"]], 1, p.id, -1, true)
	p.action = avant[0]
	p.target_ground_x = avant[1]
	p.target_ground_y = avant[2]
	if k < 0:
		return
	var t: VendettaCharacter = S.characters[k]
	var comp: int = int(od["skill_idx"])
	t.object_skills[comp] = p.get_niveau_comp_objets(comp)
	t.force_sort = maxi(1, p.objet_equipe_bonus_sup(p.get_niveau_comp_objets(comp), float(sort["force"])))
	t.max_attack = t.force_sort
	t.actualiser_bonus()
	t.attack = t.force_sort
	t.projectile_target_type = 0
	t.target_char_id = q.id
	var vers := Vector2(q.x + q.width * 0.5 - p.x - p.width * 0.5, q.y + q.height * 0.5 - p.y - p.height * 0.5)
	if vers.length() < 1.0:
		vers = Vector2.DOWN
	vers = vers.normalized() * _portee(p, od) * 1.4
	t.aller_a(VB.clng(t.x + vers.x), VB.clng(t.y + vers.y))
	p.orienter_direction(int(q.x), int(q.y))


# ================================================================ what falls from the sky
static func _faire_tomber(S: GameSimulation, p: VendettaCharacter, objet: int, q: VendettaCharacter) -> void:
	var pluie: Dictionary = GameDB.objects[objet]["sort"]["pluie"]
	for k in range(int(pluie["coups"])):
		var ici: Vector2 = _pieds(q)
		if k > 0:   # the first one for the opponent, the others around
			ici += Vector2.from_angle(VB.rnd() * TAU) * sqrt(VB.rnd()) * float(pluie["rayon"])
		S.chutes.append({"x": int(ici.x), "y": int(ici.y), "objet": objet, "auteur": p.id, "equipe": p.team_id,
			"impact": S.duree_partie + _ticks(S, float(pluie["attente"]) + k * float(pluie.get("intervalle", 0.0)))})
	p.orienter_direction(int(q.x), int(q.y))


## Every tick: what reaches the ground
static func actualiser_chutes(S: GameSimulation) -> void:
	for k in range(S.chutes.size() - 1, -1, -1):
		var t: Dictionary = S.chutes[k]
		if S.duree_partie < int(t["impact"]):
			continue
		S.chutes.remove_at(k)
		var sort: Dictionary = GameDB.objects[int(t["objet"])]["sort"]
		var ici := Vector2(t["x"], t["y"])
		S.activer_effet(int(sort["pluie"]["effet"]), ici.x - 16.0, ici.y - 24.0, 32, 32)
		for p in S.characters:
			if p.team_id != int(t["equipe"]) and p.is_attackable() and not p.is_projectile \
					and _pieds(p).distance_to(ici) < float(sort["pluie"]["souffle"]):
				_blesser(S, S.characters[int(t["auteur"])], p, sort, int(t["objet"]))


# ================================================================ the tornado
static func trop_lourd(S: GameSimulation, p: VendettaCharacter) -> bool:
	return p.immobile or p.is_projectile or p.unattackable or p.width >= TROP_GRAND or p.height >= TROP_GRAND \
		or (p.fief_id >= 0 and p.fief_id < S.fiefs.size() and S.fiefs[p.fief_id].repaire_chef == p.id)


## False when the wind has no hold on them
static func soulever(S: GameSimulation, p: VendettaCharacter, _effet: int) -> bool:
	if not p.is_alive() or not p.is_visible() or trop_lourd(S, p) or S.duree_partie < p.envol_fin + _ticks(S, REPIT):
		return false
	p.envol_debut = S.duree_partie
	p.envol_fin = S.duree_partie + _ticks(S, ENVOL)
	p.projectile_launched = -1   # the blow they were about to strike is lost
	return true


## One tick in the air, in place of their turn: they spin
static func en_l_air(S: GameSimulation, p: VendettaCharacter) -> void:
	p.facing = [3, 1, 4, 2][(S.duree_partie / 2) % 4]
	p.step_len_tmp = 0


## 0 on the ground, 1 at the highest. `fraction`: of the tick being drawn
static func hauteur(S: GameSimulation, p: VendettaCharacter, fraction: float = 0.0) -> float:
	if p.envol_fin <= S.duree_partie or not p.alive:
		return 0.0
	var t: float = float(S.duree_partie - p.envol_debut) + fraction
	var reste: float = float(p.envol_fin - S.duree_partie) - fraction
	var vite: float = maxf(1.0, 0.4 * S.speed_hz)
	return smoothstep(0.0, 1.0, clampf(minf(t, reste) / vite, 0.0, 1.0))


# ================================================================ traps
static func retenu(S: GameSimulation, p: VendettaCharacter) -> bool:
	return S != null and p.entrave_fin > S.duree_partie


## Before an object is used (and spent)
static func utilisable(S: GameSimulation, p: VendettaCharacter, od: Dictionary) -> bool:
	if S == null:
		return true
	if p.envol_fin > S.duree_partie:
		return false
	if od.has("magie"):
		return Grimoire.utilisable(S, p, od)
	if od.has("sort"):
		if not p.is_alive() or not p.is_visible():
			return false
		if cible(S, p, _portee(p, od)) == null:
			if not p.is_ai:
				p.set_commentaires("No enemy within range." if GameDB.lang_idx == 1 else "Aucun ennemi à portée.")
			return false
		return true
	if od.has("gardien"):
		if S.characters.any(func(q: VendettaCharacter) -> bool: return q.master_id == p.id and q.race_idx == races["gardien"] and q.is_alive()):
			if not p.is_ai:
				p.set_commentaires("My guardian is already here." if GameDB.lang_idx == 1 else "Mon gardien est déjà là.")
			return false
		return p.is_visible() and (not p.is_ai or _ennemi_proche(S, p))
	if od.has("soin"):   # a computer player waits for somebody to be wounded
		return not p.is_ai or S.characters.any(func(q: VendettaCharacter) -> bool:
			return q.team_id == p.team_id and q.is_attackable() and q.hp < q.get_max_vie() * 0.6 and _pieds(q).distance_to(_pieds(p)) < float(od["use_range"]))
	if not od.has("piege"):
		return true
	if not p.is_alive() or not p.is_visible() or p.get_volant():
		return false
	var ici: Vector2 = _pieds(p)
	if S.world.water_offset_at(ici.x, ici.y).y > 0:
		return false
	for t: Dictionary in S.pieges:
		if int(t["equipe"]) == p.team_id and int(t["ferme"]) == 0 and ici.distance_to(Vector2(t["x"], t["y"])) < PIEGE_ECART:
			return false
	return not p.is_ai or _ennemi_proche(S, p)


static func _pieds(p: VendettaCharacter) -> Vector2:
	return Vector2(p.x + p.width * 0.5, p.y + p.height - 6.0)


## A computer player keeps its traps for somebody it is fighting
static func _ennemi_proche(S: GameSimulation, p: VendettaCharacter) -> bool:
	for q in S.characters:
		if q.team_id != p.team_id and q.is_attackable() and not q.get_volant() \
				and absf(q.x - p.x) < IA_PORTEE and absf(q.y - p.y) < IA_PORTEE \
				and ((q.action == VendettaCharacter.ACTION_ATTACK_CHAR and q.target_char_id == p.id) \
					or (p.action == VendettaCharacter.ACTION_ATTACK_CHAR and p.target_char_id == q.id)):
			return true
	return false


static func poser(S: GameSimulation, p: VendettaCharacter, objet: int) -> void:
	var a_lui: Array = S.pieges.filter(func(t: Dictionary) -> bool: return int(t["auteur"]) == p.id and int(t["ferme"]) == 0)
	if a_lui.size() >= PIEGES_MAX:
		S.pieges.erase(a_lui[0])
	var ici: Vector2 = _pieds(p)
	S.pieges.append({"x": int(ici.x), "y": int(ici.y), "objet": objet, "auteur": p.id, "equipe": p.team_id,
		"pose": S.duree_partie, "ferme": 0})


static func charger(S: GameSimulation, pieges: Array, chutes: Array) -> void:
	S.pieges = _relire(S, pieges, "piege", ["x", "y", "objet", "auteur", "equipe", "pose", "ferme"])
	S.chutes = _relire(S, chutes, "sort", ["x", "y", "objet", "auteur", "equipe", "impact"])


static func _relire(S: GameSimulation, liste: Array, genre: String, cles: Array) -> Array:
	var lus: Array = []
	for t in liste:
		if t is Dictionary and Alliages.est(int(t.get("objet", -1))) and GameDB.objects[int(t["objet"])].has(genre):
			var d: Dictionary = {}
			for k in cles:
				d[k] = int(t.get(k, 0))
			if d["auteur"] >= 0 and d["auteur"] < S.characters.size():
				lus.append(d)
	return lus


## Every tick: who walks on one?
static func actualiser_pieges(S: GameSimulation) -> void:
	var maintenant: int = S.duree_partie
	for k in range(S.pieges.size() - 1, -1, -1):
		var t: Dictionary = S.pieges[k]
		if int(t["ferme"]) > 0:
			if maintenant > int(t["ferme"]) + _ticks(S, PIEGE_FERME):
				S.pieges.remove_at(k)
			continue
		if maintenant > int(t["pose"]) + _ticks(S, PIEGE_DUREE):
			S.pieges.remove_at(k)
			continue
		if maintenant < int(t["pose"]) + _ticks(S, PIEGE_ARMEMENT):
			continue
		for p in S.characters:
			if p.team_id != int(t["equipe"]) and absf(p.x + p.width * 0.5 - t["x"]) < (p.width + PIEGE_TAILLE) * 0.4 \
					and absf(p.y + p.height - 6.0 - t["y"]) < PIEGE_TAILLE * 0.6 \
					and p.is_attackable() and not p.is_projectile and not p.get_volant() and p.envol_fin <= maintenant:
				t["ferme"] = maintenant
				_declencher(S, t, p)
				break


static func _declencher(S: GameSimulation, t: Dictionary, p: VendettaCharacter) -> void:
	var piege: Dictionary = GameDB.objects[int(t["objet"])]["piege"]
	var rayon: float = float(piege.get("rayon", 0))
	var ici := Vector2(t["x"], t["y"])
	S.activer_effet(int(piege.get("effet", 39 if piege.get("givre", false) else 11)), ici.x - PIEGE_TAILLE / 2.0, ici.y - PIEGE_TAILLE / 2.0, PIEGE_TAILLE, PIEGE_TAILLE)
	var touches: Array = [p]
	if rayon > 0.0:
		touches = S.characters.filter(func(q: VendettaCharacter) -> bool:
			return q == p or (q.team_id != int(t["equipe"]) and q.is_attackable() and not q.is_projectile and _pieds(q).distance_to(ici) < rayon))
	var auteur: VendettaCharacter = S.characters[int(t["auteur"])]
	for q: VendettaCharacter in touches:
		_blesser(S, auteur, q, piege, int(t["objet"]))


## The same sums as a blow (CombatSystem.perso_attaquer_perso), by nobody there.
## `coup`: the entry `piege` or `sort` of the object
static func _blesser(S: GameSimulation, auteur: VendettaCharacter, p: VendettaCharacter, coup: Dictionary, objet: int) -> void:
	if not coup.has("image") and not S.sorts.is_empty() and Grimoire.renvoyer(S, auteur, p):   # not a trap
		var lanceur: VendettaCharacter = auteur
		auteur = p
		p = lanceur
		if not p.is_attackable():
			return
	var force: float = auteur.objet_equipe_bonus_sup(auteur.get_niveau_comp_objets(int(GameDB.objects[objet]["skill_idx"])), float(coup["force"]))
	var degats: float = minf(p.hp, maxf(1.0, (force - p.defense) * float(GameDB.combat_cfg.get("coef_dmg_char", 1.0)) * p.get_resistance(int(coup.get("resistance", -1)))))
	degats = Grimoire.amortir(S, p, degats)
	if auteur.voile_fin > 0 and not coup.has("image"):
		auteur.voile_fin = 0   # they have shown themselves
	S.ajouter_degat(p.x + p.width / 2.0, p.y, degats)
	p.set_defense(p.defense - force)
	p.set_vie(p.hp - degats)
	if not p.is_alive():
		auteur.set_bestiaire(p.race_idx, auteur.get_bestiaire(p.race_idx) + 1)
		auteur.kills_chars += 1
		S.combat.perso_tuer_perso(auteur, p)
		return
	var retient: float = float(coup.get("retient", 0.0))
	if retient > 0.0 and not trop_lourd(S, p):
		p.entrave_fin = maxi(p.entrave_fin, S.duree_partie + _ticks(S, retient))
	if coup.get("envol", false):
		soulever(S, p, effets["envol"])
	if coup.has("pluie") and p.is_ai and not p.is_in_combat() and auteur.is_attackable():
		p.attaquer_perso(auteur.id)   # a caster is seen; whoever laid a trap is not
	if coup.get("givre", false):
		var e: int = effets["givre"]
		p.effet_temp_ajouter(e, int(GameDB.objects[e]["duration"]), int(GameDB.objects[e]["duration"]), auteur.id)
		S.ajouter_texte(p.x + p.width / 2.0, p.y, GameDB.get_object_effect_name(e, p.female))


## A shot sent back to who fired it, with the strength it had
static func frapper(S: GameSimulation, auteur: VendettaCharacter, p: VendettaCharacter, force: float) -> void:
	if not p.is_attackable():
		return
	var degats: float = Grimoire.amortir(S, p, minf(p.hp, maxf(1.0, (force - p.defense) * float(GameDB.combat_cfg.get("coef_dmg_char", 1.0)))))
	S.ajouter_degat(p.x + p.width / 2.0, p.y, degats)
	p.set_defense(p.defense - force)
	p.set_vie(p.hp - degats)
	if not p.is_alive():
		auteur.kills_chars += 1
		S.combat.perso_tuer_perso(auteur, p)


# ================================================================ the computer's purchases
## What somebody already equipped still likes to buy, -1: nothing.
## Now and then only: looking through the shops takes time
static func a_acheter(S: GameSimulation, p: VendettaCharacter) -> int:
	if p.is_summon or p.inventaire_plein() or (S.duree_partie / 300 + p.id) % 4 != 0:
		return -1
	var en_poche: int = 0
	for o in range(Alliages.premier, GameDB.objects.size()):
		if GameDB.objects[o].has("piege"):
			en_poche += p.objet_nombre_type(o)
	var metier: String = p.ia_par_defaut() if p.ia_par_defaut() != "" else p.ai_file
	for o in range(GameDB.objects.size() - 1, Alliages.premier - 1, -1):
		var od: Dictionary = GameDB.objects[o]
		var voulu: bool = false
		if od.has("piege"):
			voulu = en_poche < IA_RESERVE
		elif od.has("ia") or od.has("sort"):   # one of each: they keep it for good
			voulu = (IA_METIERS[od.get("ia", "mage")] as Array).has(metier) and p.objet_nombre_type(o) == 0
		if voulu and Alliages.peut_payer(p, o, IA_BOURSE) and Alliages.en_vente(S, p, o):
			return o
	return -1
