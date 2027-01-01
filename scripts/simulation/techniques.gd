class_name Techniques
extends RefCounted
## What warriors, rogues and engineers can do besides striking (not in the VB
## game). As the spells of Grimoire, they are objects of Alliages.LISTE with an
## entry `magie`, cast from the bag and never spent, but they cost energy, not
## magic. Three more schools teach them: the hall of arms, the guild of shadows
## and the engineer's workshop.
##
## What lasts is in S.sorts with the rest: saved, and sent to the other players.

const SALLE: String = "SALLE"          # in GameDB.building_id_map
const OMBRES: String = "OMBRES"
const INGENIEUR: String = "INGENIEUR"
const ECOLES: Array[String] = [SALLE, OMBRES, INGENIEUR]
const IA_INSTRUCTEUR: String = "Instructeur.ia"   # a villager who keeps one of the three
const GENRES: Array[String] = ["charge", "cri", "tourbillon", "fracas", "rage", "souffle", "voile", "venin", "ombre", "fumee",
	"shurikens", "grace", "barricade", "tourelle"]
const TOURELLES_MAX: int = 3           # standing at once, per engineer: the oldest goes
const SURPRISE: float = 2.0            # x the strength of a blow out of the shadows
const PAS_CHARGE: float = 260.0        # px a second

## Turrets: races added after all the others. `tir`: their projectile, a key of
## JETS or a race of the game
const TOURELLES: Dictionary = {
	"arbalete": {"noms": ["Tourelle à arbalète", "Tourelles à arbalète", "Crossbow turret", "Crossbow turrets"], "tir": 84,
		"plus": {"attack": 40, "defense": 24, "armor": 5, "coef_hp": 5.0, "attack_range": 165}},
	"feu": {"noms": ["Tourelle lance-flammes", "Tourelles lance-flammes", "Flame turret", "Flame turrets"], "tir": "flamme",
		"plus": {"attack": 44, "defense": 28, "armor": 7, "coef_hp": 6.0, "attack_range": 92}},
	"canon": {"noms": ["Tourelle-canon", "Tourelles-canons", "Cannon turret", "Cannon turrets"], "tir": "boulet",
		"plus": {"attack": 54, "defense": 34, "armor": 10, "coef_hp": 8.0, "attack_range": 200}},
	"foudre": {"noms": ["Bobine de foudre", "Bobines de foudre", "Lightning coil", "Lightning coils"], "tir": "sphere",
		"plus": {"attack": 62, "defense": 38, "armor": 10, "coef_hp": 9.0, "attack_range": 185}},
	"pylone": {"noms": ["Pylône protecteur", "Pylônes protecteurs", "Guardian pylon", "Guardian pylons"], "tir": -1,
		"plus": {"attack": 1, "defense": 34, "armor": 10, "coef_hp": 9.0}},
}
const MODELE_TOURELLE: int = 30        # in GameDB.races, the stone golem
## Projectiles: model, then what differs. Drawn by TechniquesRendu
const JETS: Dictionary = {
	"couteau": [84, {"width": 12, "height": 12, "speed": 14}],
	"shuriken": [84, {"width": 12, "height": 12, "speed": 16}],
	"chakram": [84, {"width": 20, "height": 20, "speed": 13, "aoe_radius": 22}],
	"boulet": [85, {"width": 12, "height": 12, "speed": 13, "aoe_radius": 40, "attack_effect": 36}],
	"obus": [85, {"width": 14, "height": 14, "speed": 11, "aoe_radius": 58, "attack_effect": 18}],
	"flamme": [83, {"width": 20, "height": 20, "speed": 12, "aoe_radius": 24, "attack_resistance": 2, "attack_effect": 5}],
}

static var races: Dictionary = {}      # key of TOURELLES -> number in GameDB.races
static var jets: Dictionary = {}       # key of JETS -> number in GameDB.races


# ================================================================ data
## After every other race: a saved character keeps the number of its own
static func creer() -> void:
	races = {}
	jets = {}
	var l: int = 1 if GameDB.lang_idx == 1 else 0
	for cle: String in JETS:
		jets[cle] = _race(int(JETS[cle][0]), JETS[cle][1])
	for cle: String in TOURELLES:
		var d: Dictionary = TOURELLES[cle]
		var n: int = _race(MODELE_TOURELLE, d["plus"])
		var r: Dictionary = GameDB.races[n]
		r.merge({"speed": 0, "width": 26, "height": 28, "untiring": true, "playable": false, "start_resources": {}, "start_resources_arr": [],
			"name_m": d["noms"][l * 2], "name_f": d["noms"][l * 2], "name_m_plural": d["noms"][l * 2 + 1], "name_f_plural": d["noms"][l * 2 + 1],
			"description": "Built by an engineer, it does not last." if l == 1 else "Montée par un ingénieur, elle ne dure qu'un temps."}, true)
		r["projectile_race"] = d["tir"] if d["tir"] is int else (Phares.race_sphere if d["tir"] == "sphere" else jets[d["tir"]])
		races[cle] = n
	for o in range(Alliages.premier, GameDB.objects.size()):
		var od: Dictionary = GameDB.objects[o]
		if od.has("jet"):
			od["projectile_race"] = jets[od["jet"]]
			od["projectile_raw"] = str(jets[od["jet"]] + 1)


static func _race(modele: int, plus: Dictionary) -> int:
	var r: Dictionary = GameDB.races[modele].duplicate(true)
	r.merge(plus.duplicate(true), true)
	r["id"] = GameDB.races.size()
	r["playable"] = false
	GameDB.races.append(r)
	return r["id"]


static func est_ecole(type_batiment: int) -> bool:
	return type_batiment >= 0 and ECOLES.any(func(id: String) -> bool: return int(GameDB.building_id_map.get(id, -1)) == type_batiment)


static func est_tourelle(p: VendettaCharacter) -> bool:
	return p.is_summon and races.values().has(p.race_idx)


static func _effet_sur(q: VendettaCharacter, marque: String, duree: float, de: VendettaCharacter) -> void:
	q.effet_temp_ajouter(Grimoire.effets[marque], int(duree), int(duree), de.id)


# ================================================================ casting
## Before the energy is spent. False: nothing happens
static func utilisable(S: GameSimulation, p: VendettaCharacter, od: Dictionary) -> bool:
	var m: Dictionary = od["magie"]
	var ici: Vector2 = Grimoire._pieds(p)
	match str(m["genre"]):
		"cri", "fracas", "tourbillon", "shurikens":
			if p.is_ai and not Sorts._ennemi_proche(S, p):
				return false
			if Grimoire._ennemis(S, p.team_id, ici, float(m["rayon"])).is_empty():
				return Grimoire._dire(p, "Aucun ennemi à portée.", "No enemy within range.")
			return true
		"rage", "venin":
			return not Grimoire.a_effet(p, m["marque"]) and (not p.is_ai or Sorts._ennemi_proche(S, p))
		"souffle":
			if p.hp > p.get_max_vie() * (0.5 if p.is_ai else 0.95):
				return Grimoire._dire(p, "Je ne suis pas blessé.", "I am not wounded.")
			return true
		"voile":
			return not Grimoire._actif(S, "voile", p.id) and (not p.is_ai or p.is_in_combat() and p.hp < p.get_max_vie() * 0.7)
		"fumee":
			return not p.is_ai or Sorts._ennemi_proche(S, p)
		"barricade":
			return not p.is_ai or p.hp < p.get_max_vie() * 0.6 and Sorts._ennemi_proche(S, p)
		"tourelle":
			if S.world.water_offset_at(ici.x, ici.y).y > 0:
				return Grimoire._dire(p, "Le sol est trop mou ici.", "The ground is too soft here.")
			return not p.is_ai or Sorts._ennemi_proche(S, p)
	if Sorts.cible(S, p, Grimoire.portee(p, od)) == null:
		return Grimoire._dire(p, "Aucun ennemi à portée.", "No enemy within range.")
	return true


static func lancer(S: GameSimulation, p: VendettaCharacter, objet: int) -> void:
	var od: Dictionary = GameDB.objects[objet]
	var m: Dictionary = od["magie"]
	var ici: Vector2 = Grimoire._pieds(p)
	var genre: String = m["genre"]
	var rayon: float = float(m.get("rayon", 0))
	var duree: float = float(m.get("duree", 0))
	var moi: Dictionary = {"cible": p.id, "cible_gen": p.spawn_gen}
	match genre:
		"cri":   # they all turn to whoever shouts, who braces for it
			Grimoire._poser(S, p, objet, genre, ici, 0.9)
			_effet_sur(p, m["marque"], duree, p)
			for q: VendettaCharacter in Grimoire._ennemis(S, p.team_id, ici, rayon):
				if q.is_ai and not q.is_projectile:
					q.attaquer_perso(p.id)
		"rage", "venin":
			Grimoire._poser(S, p, objet, genre, ici, duree, moi)
			_effet_sur(p, m["marque"], duree, p)
			if genre == "venin":
				S.activer_effet(22, p.x, p.y, p.width, p.height)
		"souffle":
			Grimoire._poser(S, p, objet, genre, ici, 1.2, moi)
			Grimoire._soigner(S, p, (p.get_max_vie() - p.hp) * float(m["part"]))
			p.set_moral(p.get_max_moral())
		"tourbillon":
			Grimoire._poser(S, p, objet, genre, ici, duree, moi)
		"fracas":
			Grimoire._poser(S, p, objet, genre, ici, 1.0)
			for q: VendettaCharacter in Grimoire._ennemis(S, p.team_id, ici, rayon):
				if not q.get_volant():
					Grimoire._toucher(S, p, q, m, objet)
		"voile":
			Grimoire._poser(S, p, objet, genre, ici, duree, moi)
			p.voile_fin = S.duree_partie + Sorts._ticks(S, duree)
			_perdre_de_vue(S, p)
		"fumee":
			Grimoire._poser(S, p, objet, genre, ici, duree)
		"shurikens":
			var l: Array = Grimoire._ennemis(S, p.team_id, ici, rayon)
			l.sort_custom(func(a: VendettaCharacter, b: VendettaCharacter) -> bool: return Grimoire._pieds(a).distance_squared_to(ici) < Grimoire._pieds(b).distance_squared_to(ici))
			var points: Array = []
			for q: VendettaCharacter in l.slice(0, int(m["cibles"])):
				points.append_array([int(q.x + q.width * 0.5), int(q.y + q.height * 0.5)])
				Grimoire._toucher(S, p, q, m, objet)
			Grimoire._poser(S, p, objet, genre, Vector2(p.x + p.width * 0.5, p.y + p.height * 0.5), 0.5, {"points": points})
		"barricade":
			var q: VendettaCharacter = Sorts.cible(S, p, 420.0)
			var sens: Vector2 = Grimoire._sens(p, q)
			var milieu: Vector2 = ici + sens * float(m["devant"])
			var demi: Vector2 = sens.orthogonal() * float(m["longueur"]) * 0.5
			Grimoire._poser(S, p, objet, genre, milieu - demi, duree, {"x2": int(milieu.x + demi.x), "y2": int(milieu.y + demi.y)})
		"tourelle":
			_monter(S, p, objet)
		_:
			var q: VendettaCharacter = Sorts.cible(S, p, Grimoire.portee(p, od))
			if q == null:
				return
			match genre:
				"charge":
					Grimoire._poser(S, p, objet, genre, ici, 1.2, {"cible": q.id, "cible_gen": q.spawn_gen})
				"ombre":   # out of the shadow, behind them
					var dos: Vector2 = Grimoire._pieds(q) - Grimoire._sens(q, p) * (q.width * 0.5 + 12.0)
					Grimoire._poser(S, p, objet, genre, ici, 0.7, {"x2": int(dos.x), "y2": int(dos.y)})
					if S.world.speed_coef_at(dos.x, dos.y) > 0.0 and S.world.water_offset_at(dos.x, dos.y).y == 0:
						p.x = VB.clng(dos.x - p.width * 0.5)
						p.y = VB.clng(dos.y - p.height + 6.0)
						p.path_dir_x = -1
					Grimoire._toucher(S, p, q, m, objet)
					if q.is_alive():
						p.attaquer_perso(q.id)
				"grace":
					var coup: Dictionary = m.duplicate()
					if q.hp < q.get_max_vie() * float(m["seuil"]):
						coup["force"] = float(m["force"]) * float(m["fatal"])
					Grimoire._poser(S, p, objet, genre, Grimoire._pieds(q), 0.7)
					p.orienter_direction(int(q.x), int(q.y))
					Grimoire._toucher(S, p, q, coup, objet)


## Whoever was after them does not see them any more
static func _perdre_de_vue(S: GameSimulation, p: VendettaCharacter) -> void:
	for q: VendettaCharacter in S.characters:
		if q.team_id != p.team_id and not q.is_projectile and q.action == VendettaCharacter.ACTION_ATTACK_CHAR and q.target_char_id == p.id:
			q.arreter()


## The first blow out of the shadows is twice as strong, and shows who struck
static func surprise(S: GameSimulation, p: VendettaCharacter) -> float:
	if p == null or p.voile_fin <= S.duree_partie:
		return 1.0
	p.voile_fin = 0
	return SURPRISE


# ---------------------------------------------------------------- turrets
static func _monter(S: GameSimulation, p: VendettaCharacter, objet: int) -> void:
	var m: Dictionary = GameDB.objects[objet]["magie"]
	var siennes: Array = S.sorts.filter(func(z: Dictionary) -> bool: return z["genre"] == "tourelle" and int(z["auteur"]) == p.id)
	if siennes.size() >= TOURELLES_MAX:
		S.sorts.erase(siennes[0])
		finir(S, siennes[0])
	var k: int = S.capacities.creer_invocation(races[m["tourelle"]], 1.0, p.id, 33)
	if k < 0:
		return
	var t: VendettaCharacter = S.characters[k]
	var f: float = Grimoire._fort(p, objet, 100.0) / 100.0
	t.max_hp = int(t.max_hp * f)
	t.max_attack = int(t.max_attack * f)
	Auberge._en_forme(t)
	t.is_ai = false   # it follows nobody: _garder chooses its targets
	t.arreter()
	var la: Vector2 = Grimoire._pieds(p) + Grimoire._sens(p, Sorts.cible(S, p, 260.0)) * 24.0   # before them
	if S.world.speed_coef_at(la.x, la.y) <= 0.0 or S.world.water_offset_at(la.x, la.y).y > 0:
		la = Grimoire._pieds(p)
	t.x = VB.clng(la.x - t.width * 0.5)
	t.y = VB.clng(la.y - t.height + 2.0)
	t.dir_x = t.x
	t.dir_y = t.y
	Grimoire._poser(S, p, objet, "tourelle", Grimoire._pieds(t), float(m["duree"]), {"cible": t.id, "cible_gen": t.spawn_gen})


static func _garder(S: GameSimulation, z: Dictionary, t: VendettaCharacter, m: Dictionary) -> void:
	var ici: Vector2 = Grimoire._pieds(t)
	if m.has("marque"):   # the pylon shields those around
		for q: VendettaCharacter in Grimoire._allies(S, t.team_id, ici, float(m["rayon"])):
			_effet_sur(q, m["marque"], 2, q)
		return
	var p: float = t.get_portee_attaque()
	var c: VendettaCharacter = S.get_character(t.target_char_id) if t.action == VendettaCharacter.ACTION_ATTACK_CHAR else null
	if c != null and c.is_attackable() and c.team_id != int(z["equipe"]) and Grimoire._pieds(c).distance_to(ici) < p + c.width:
		return
	c = null
	var d: float = p
	for q: VendettaCharacter in Grimoire._ennemis(S, t.team_id, ici, p):
		if Grimoire._pieds(q).distance_to(ici) < d and (q.is_in_combat() or not Faune.est(S, q) and not Caravanes.est(S, q)):
			d = Grimoire._pieds(q).distance_to(ici)
			c = q
	if c != null:
		t.attaquer_perso(c.id)
	elif t.action != 0:
		t.arreter()


# ================================================================ every tick
## False: over before its time
static func agir(S: GameSimulation, z: Dictionary, age: int) -> bool:
	var hz: int = maxi(1, S.speed_hz)
	var objet: int = int(z["objet"])
	var m: Dictionary = GameDB.objects[objet]["magie"]
	var auteur: VendettaCharacter = S.characters[int(z["auteur"])]
	match str(z["genre"]):
		"charge":
			var q: VendettaCharacter = Grimoire._lui(S, z)
			if q == null or not auteur.is_alive() or not auteur.is_visible() or Sorts.retenu(S, auteur) or auteur.envol_fin > S.duree_partie:
				return false
			var vers: Vector2 = Grimoire._pieds(q) - Grimoire._pieds(auteur)
			var reste: float = vers.length() - (auteur.width + q.width) * 0.4
			var pas: Vector2 = vers.normalized() * minf(maxf(0.0, reste), PAS_CHARGE / hz)
			if S.world.speed_coef_at(Grimoire._pieds(auteur).x + pas.x, Grimoire._pieds(auteur).y + pas.y) > 0.0:
				auteur.x = VB.clng(auteur.x + pas.x)
				auteur.y = VB.clng(auteur.y + pas.y)
				auteur.path_dir_x = -1
			auteur.orienter_direction(int(q.x), int(q.y))
			if reste <= PAS_CHARGE / hz:
				S.activer_effet(11, q.x, q.y, q.width, q.height)
				Grimoire._toucher(S, auteur, q, m, objet)
				if q.is_alive():
					auteur.attaquer_perso(q.id)
				return false
		"tourbillon":
			if not auteur.is_alive() or not auteur.is_visible():
				return false
			if age % maxi(1, int(float(m["duree"]) * hz / int(m["tours"]))) == 0:
				for q: VendettaCharacter in Grimoire._ennemis(S, int(z["equipe"]), Grimoire._pieds(auteur), float(m["rayon"])):
					Grimoire._toucher(S, auteur, q, m, objet)
		"rage", "venin":
			return Grimoire._lui(S, z) != null and Grimoire.a_effet(auteur, m["marque"])
		"souffle":
			return Grimoire._lui(S, z) != null
		"voile":
			if Grimoire._lui(S, z) == null or auteur.voile_fin == 0:   # they struck
				return false
			auteur.voile_fin = int(z["fin"])
		"fumee":
			if age % maxi(1, hz / 2) == 1 % maxi(1, hz / 2):
				var ici := Vector2(z["x"], z["y"])
				for q: VendettaCharacter in Grimoire._ennemis(S, int(z["equipe"]), ici, float(m["rayon"])):
					_effet_sur(q, m["marque"], 2, auteur)
					if q.is_ai and q.is_in_combat() and not Sorts.trop_lourd(S, q) and age % hz == 1 % hz and VB.rnd() < 0.5:
						q.arreter()   # they lose sight of whom they were after
		"tourelle":
			var t: VendettaCharacter = Grimoire._lui(S, z)
			if t == null:
				return false
			t.x = int(z["x"]) - VB.clng(t.width * 0.5)   # nothing carries it away
			t.y = int(z["y"]) - t.height + 6
			if age % maxi(1, hz / 2) == 0:
				_garder(S, z, t, m)
	return true


static func finir(S: GameSimulation, z: Dictionary) -> void:
	match str(z["genre"]):
		"voile":
			S.characters[int(z["auteur"])].voile_fin = 0
		"tourelle":
			var t: VendettaCharacter = Grimoire._lui(S, z)
			if t != null:
				Grimoire._effet(S, 26 if GameDB.objects[int(z["objet"])]["magie"]["tourelle"] == "canon" else 45, Grimoire._pieds(t))
				t.set_vivant(false)


# ---------------------------------------------------------------- the cards
## More lines for Grimoire.fiche: what a turret is worth, what an effect changes
static func fiche(m: Dictionary, en: bool) -> Array:
	var l: Array = []
	if m.has("tourelle"):
		var r: Dictionary = GameDB.races[races[m["tourelle"]]]
		if int(r.get("attack_range", 0)) > 0:
			l.append(["Attack" if en else "Attaque", str(int(r["attack"]))])
			l.append(["Range" if en else "Portée", str(int(r["attack_range"]))])
		l.append(["Life" if en else "Vie", str(int(float(r["hp"]) * float(r["coef_hp"])))])
	if m.has("marque") and effets_de(m["marque"]) >= 0:
		var o: Dictionary = GameDB.objects[effets_de(m["marque"])]
		for c: Array in [["bonus_attack", "Attaque", "Attack"], ["bonus_defense", "Défense", "Defence"], ["bonus_armor", "Armure", "Armour"], ["bonus_speed", "Vitesse", "Speed"]]:
			if float(o.get(c[0], 0.0)) != 0.0:
				l.append([c[2] if en else c[1], "%+d" % int(o[c[0]])])
	return l


static func effets_de(marque: String) -> int:
	return int(Grimoire.effets.get(marque, -1))
