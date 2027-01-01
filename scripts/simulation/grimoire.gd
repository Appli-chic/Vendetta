class_name Grimoire
extends RefCounted
## The spells of the four schools (not in the VB game): healing, blessings, the
## elements, the dead and the creatures called. They are objects of
## Alliages.LISTE with an entry `magie`; this is what they do. All are cast from
## the bag as often as the magic allows, and never spent.
##
## Production: the scriptorium turns leather, crystals and herbs into enchanted
## vellum, and each school makes its own spells out of vellum and other things.
##
## What lasts is in S.sorts, one dictionary of whole numbers each (saved, and
## sent to the other players): `genre`, where, `objet`, `auteur`, `equipe`, from
## `debut` to `fin` (S.duree_partie). GrimoireRendu draws it.

const VELIN: int = 34                  # in GameDB.resources
const SCRIPTORIUM: String = "SCRIPTORIUM"   # in GameDB.building_id_map
const ECOLES: Array[String] = ["SANCTUAIRE", "ACADEMIE", "OSSUAIRE", "INVOCATEURS"]
const IA_COPISTE: String = "Copiste.ia"
const IA_ENCHANTEUR: String = "Enchanteur.ia"
const VILLAGE_MIN: int = 16            # villagers with a trade, to spare a copyist and an enchanter
const VILLAGE_PAR: int = 20            # ... and one more enchanter for each that many

const EFFETS: Array[String] = ["galvanise", "maudit", "ebranle"]   # `marque` of the lasting effects in Alliages.LISTE
const TOUJOURS: int = 1 << 30          # `fin` of what ends otherwise
const CORPS_DUREE: float = 60.0        # seconds the fallen are remembered
const CORPS_MAX: int = 40
const MUR_EPAIS: float = 11.0          # px on each side of the middle of a wall
const LIEN_MAX: float = 420.0          # px: farther apart, a bond protects no more
const PRES_FORET: float = 160.0        # px
const CENDRES: float = 3.0             # seconds before the phoenix rises again

## Who is called, races added after all the others: model, then what differs
const CREATURES: Dictionary = {
	"leve": {"modele": 22, "noms": ["Relevé", "Relevés", "Risen", "Risen"], "texte": ["Un mort du champ de bataille, debout pour un moment.", "One of the fallen, on their feet for a while."],
		"plus": {"attack": 26, "defense": 16, "coef_hp": 1.25, "speed": 3}},
	"loup_spectral": {"modele": 18, "noms": ["Loup spectral", "Loups spectraux", "Spectral wolf", "Spectral wolves"], "texte": ["Rapide et silencieux, il ne lâche pas sa proie.", "Quick and silent, it never lets go of its prey."],
		"plus": {"attack": 28, "defense": 14, "coef_hp": 1.1, "speed": 7, "untiring": true}},
	"treant": {"modele": 30, "noms": ["Tréant", "Tréants", "Treant", "Treants"], "texte": ["Un arbre éveillé, lent et solide. Il craint le feu.", "An awakened tree, slow and sturdy. It fears fire."],
		"plus": {"attack": 62, "defense": 34, "armor": 8, "coef_hp": 7.0, "speed": 2, "width": 40, "height": 52, "attack_effect": 53, "start_resources": {}, "start_resources_arr": []}},
	"phenix": {"modele": 62, "noms": ["Phénix", "Phénix", "Phoenix", "Phoenixes"], "texte": ["Il brûle ce qu'il survole et renaît une fois de ses cendres.", "It burns what it flies over and rises once from its ashes."],
		"plus": {"attack": 46, "defense": 30, "coef_hp": 4.0, "speed": 6, "width": 40, "height": 40, "attack_effect": 30, "attack_resistance": 2, "untiring": true}},
}
const FEU: int = 2                     # in GameDB.resistances

static var races: Dictionary = {}      # key of CREATURES -> number in GameDB.races
static var effets: Dictionary = {}     # key of EFFETS -> number in GameDB.objects


# ================================================================ data
## After every other race: a saved character keeps the number of its own
static func creer() -> void:
	races = {}
	effets = {}
	var l: int = 1 if GameDB.lang_idx == 1 else 0
	for cle: String in CREATURES:
		var d: Dictionary = CREATURES[cle]
		var r: Dictionary = GameDB.races[int(d["modele"])].duplicate(true)
		r.merge((d["plus"] as Dictionary).duplicate(true), true)
		r["name_m"] = d["noms"][l * 2]
		r["name_f"] = r["name_m"]
		r["name_m_plural"] = d["noms"][l * 2 + 1]
		r["name_f_plural"] = r["name_m_plural"]
		r["description"] = d["texte"][l]
		r["playable"] = false
		r["id"] = GameDB.races.size()
		races[cle] = r["id"]
		GameDB.races.append(r)
	GameDB.races[races["treant"]]["resistances"][FEU] = 2.0
	GameDB.races[races["phenix"]]["resistances"][FEU] = 0.2
	for o in range(Alliages.premier, GameDB.objects.size()):
		var od: Dictionary = GameDB.objects[o]
		if od.has("marque"):
			effets[od["marque"]] = o
		if od.has("magie") and od["magie"].has("race"):   # its card says what it calls
			od["summon_race"] = races[od["magie"]["race"]]
			od["summon_raw"] = str(int(od["summon_race"]) + 1)
			od["qty"] = float(od["magie"].get("nombre", 1))


static func est_ecole(type_batiment: int) -> bool:
	return Techniques.est_ecole(type_batiment) or type_batiment >= 0 and ECOLES.any(func(id: String) -> bool: return int(GameDB.building_id_map.get(id, -1)) == type_batiment)


static func est_scriptorium(type_batiment: int) -> bool:
	return type_batiment >= 0 and type_batiment == int(GameDB.building_id_map.get(SCRIPTORIUM, -1))


static func recruter(S: GameSimulation) -> void:
	Chasse.engager_villageois(S, IA_COPISTE, VILLAGE_MIN)
	Chasse.engager_villageois(S, IA_ENCHANTEUR, VILLAGE_MIN, VILLAGE_PAR)
	Chasse.engager_villageois(S, Techniques.IA_INSTRUCTEUR, VILLAGE_MIN, VILLAGE_PAR)


## The school an enchanter's script asks for: each of a village has another, and
## the villages do not all begin with the same one
static func maison_voulue(S: GameSimulation, p: VendettaCharacter, type_batiment: int) -> int:
	if not p.ai_file in [IA_ENCHANTEUR, Techniques.IA_INSTRUCTEUR] or p.joueur > 0 or not est_ecole(type_batiment):
		return type_batiment
	if not Alliages.actifs:
		return Alliages.METIER_DE_SECOURS
	var rang: int = p.fief_id
	for q in S.characters:
		if q.id >= p.id:
			break
		if q.fief_id == p.fief_id and q.ai_file == p.ai_file:
			rang += 1
	var ecoles: Array[String] = ECOLES if p.ai_file == IA_ENCHANTEUR else Techniques.ECOLES
	var ouvertes: Array = ecoles.map(func(id: String) -> int: return int(GameDB.building_id_map[id])).filter(func(b: int) -> bool:
		return int(GameDB.buildings[b]["age"]) - 1 <= S.fiefs[p.fief_id].age)
	return ouvertes[rang % ouvertes.size()] if not ouvertes.is_empty() else type_batiment


# ================================================================ tools
static func _ticks(S: GameSimulation, secondes: float) -> int:
	return Sorts._ticks(S, secondes)


static func _pieds(p: VendettaCharacter) -> Vector2:
	return Sorts._pieds(p)


static func _niveau(p: VendettaCharacter, objet: int) -> int:
	return p.get_niveau_comp_objets(int(GameDB.objects[objet]["skill_idx"]))


## A strength, a number of life points: more with the caster's skill
static func _fort(p: VendettaCharacter, objet: int, v: float) -> int:
	return p.objet_equipe_bonus_sup(_niveau(p, objet), v)


static func portee(p: VendettaCharacter, od: Dictionary) -> float:
	return p.objet_equipe_portee_sup(p.get_niveau_comp_objets(int(od["skill_idx"])), float(od["magie"].get("portee", 0)))


static func _ennemis(S: GameSimulation, equipe: int, ici: Vector2, rayon: float) -> Array:
	return S.characters.filter(func(q: VendettaCharacter) -> bool:
		return q.team_id != equipe and not q.is_projectile and q.is_attackable() and _pieds(q).distance_to(ici) < rayon)


static func _allies(S: GameSimulation, equipe: int, ici: Vector2, rayon: float) -> Array:
	return S.characters.filter(func(q: VendettaCharacter) -> bool:
		return q.team_id == equipe and not q.is_projectile and q.is_attackable() and _pieds(q).distance_to(ici) < rayon)


static func _actif(S: GameSimulation, genre: String, cible: int) -> bool:
	return S.sorts.any(func(z: Dictionary) -> bool: return z["genre"] == genre and int(z.get("cible", -1)) == cible and int(z["fin"]) > S.duree_partie)


static func _poser(S: GameSimulation, p: VendettaCharacter, objet: int, genre: String, ici: Vector2, duree: float, plus: Dictionary = {}) -> Dictionary:
	var z: Dictionary = {"genre": genre, "x": int(ici.x), "y": int(ici.y), "objet": objet, "auteur": p.id, "equipe": p.team_id,
		"debut": S.duree_partie, "fin": S.duree_partie + _ticks(S, duree) if duree > 0.0 else TOUJOURS}
	z.merge(plus)
	S.sorts.append(z)
	return z


static func _effet(S: GameSimulation, effet: int, ici: Vector2, taille: int = 32) -> void:
	S.activer_effet(effet, ici.x - taille / 2.0, ici.y - taille * 0.75, taille, taille)


static func _soigner(S: GameSimulation, p: VendettaCharacter, pv: float) -> void:
	if p.hp < p.get_max_vie() and not maudit(p):
		p.set_vie(minf(p.get_max_vie(), p.hp + pv))
		S.ajouter_degat(p.x + p.width / 2.0, p.y, pv, 1)


static func maudit(p: VendettaCharacter) -> bool:
	return a_effet(p, "maudit")


static func a_effet(p: VendettaCharacter, marque: String) -> bool:
	var o: int = int(effets.get(marque, -2))
	return p.temp_effects.any(func(e: Dictionary) -> bool: return int(e["obj_idx"]) == o)


## The same person as when the spell was cast: a dead creature's place is taken again
static func _lui(S: GameSimulation, z: Dictionary, qui: String = "cible") -> VendettaCharacter:
	var p: VendettaCharacter = S.get_character(int(z.get(qui, -1)))
	return p if p != null and p.is_alive() and p.spawn_gen == int(z.get(qui + "_gen", p.spawn_gen)) else null


## The way they look, or towards somebody
static func _sens(p: VendettaCharacter, q: VendettaCharacter) -> Vector2:
	if q != null and _pieds(q).distance_to(_pieds(p)) > 1.0:
		return (_pieds(q) - _pieds(p)).normalized()
	return [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][clampi(p.facing, 0, 4)]


## The effects an enemy left on them
static func _maux(S: GameSimulation, p: VendettaCharacter) -> Array:
	return p.temp_effects.filter(func(e: Dictionary) -> bool:
		var q: VendettaCharacter = S.get_character(int(e["owner_id"]))
		return q != null and q.team_id != p.team_id)


static func _compagnon(S: GameSimulation, p: VendettaCharacter, race: String) -> bool:
	return S.characters.any(func(q: VendettaCharacter) -> bool: return q.master_id == p.id and q.race_idx == races[race] and q.is_alive()) \
		or S.sorts.any(func(z: Dictionary) -> bool: return z["genre"] == "cendres" and int(z["auteur"]) == p.id and GameDB.objects[int(z["objet"])]["magie"].get("race", "") == race)


static func _pres_foret(S: GameSimulation, ici: Vector2) -> bool:
	if Foret.actives(S) and Foret.pres(S.world, ici, int(PRES_FORET / S.world.tile_w)):
		return true
	return S.resources.any(func(r: ResourceNode) -> bool:
		return r.qty > 0.0 and (r.appearance == 1 or r.appearance == 2) and ici.distance_to(Vector2(r.x + 16.0, r.y + 24.0)) < PRES_FORET)


# ================================================================ the fallen
static func noter_mort(S: GameSimulation, p: VendettaCharacter) -> void:
	if not Alliages.actifs or p.is_summon or p.is_projectile:
		return
	S.corps.append({"x": int(p.x + p.width * 0.5), "y": int(p.y + p.height - 6.0), "tick": S.duree_partie})
	if S.corps.size() > CORPS_MAX:
		S.corps.remove_at(0)


static func _corps(S: GameSimulation, ici: Vector2, rayon: float) -> Array:
	S.corps = S.corps.filter(func(c: Dictionary) -> bool: return S.duree_partie - int(c["tick"]) < _ticks(S, CORPS_DUREE))
	var l: Array = S.corps.filter(func(c: Dictionary) -> bool: return ici.distance_to(Vector2(c["x"], c["y"])) < rayon)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ici.distance_squared_to(Vector2(a["x"], a["y"])) < ici.distance_squared_to(Vector2(b["x"], b["y"])))
	return l


## The body with the most enemies round it, {}: none
static func _corps_a_enflammer(S: GameSimulation, p: VendettaCharacter, od: Dictionary) -> Dictionary:
	var mieux: Dictionary = {}
	var n: int = 0
	for c: Dictionary in _corps(S, _pieds(p), portee(p, od)):
		var k: int = _ennemis(S, p.team_id, Vector2(c["x"], c["y"]), float(od["magie"]["rayon"])).size()
		if k > n:
			n = k
			mieux = c
	return mieux


# ================================================================ casting
static func _dire(p: VendettaCharacter, fr: String, en: String) -> bool:
	if not p.is_ai:
		p.set_commentaires(en if GameDB.lang_idx == 1 else fr)
	return false


## Before the magic is spent. False: nothing happens
static func utilisable(S: GameSimulation, p: VendettaCharacter, od: Dictionary) -> bool:
	if not p.is_alive() or not p.is_visible():
		return false
	var m: Dictionary = od["magie"]
	var ici: Vector2 = _pieds(p)
	var rayon: float = float(m.get("rayon", 0))
	if m["genre"] in Techniques.GENRES:
		return Techniques.utilisable(S, p, od)
	match str(m["genre"]):
		"cercle":
			return not p.is_ai or _allies(S, p.team_id, ici, rayon).any(func(q: VendettaCharacter) -> bool: return q.hp < q.get_max_vie() * 0.6)
		"purification":
			if _allies(S, p.team_id, ici, rayon).any(func(q: VendettaCharacter) -> bool: return Sorts.retenu(S, q) or not _maux(S, q).is_empty()):
				return true
			return _dire(p, "Personne n'en a besoin.", "Nobody needs it.")
		"lien":
			if _actif(S, "lien", p.id):
				return false
			if _ami_proche(S, p, portee(p, od)) == null:
				return _dire(p, "Aucun allié à portée.", "No ally within range.")
			return not p.is_ai or p.is_in_combat()
		"bouclier", "miroir":
			return not _actif(S, m["genre"], p.id) and (not p.is_ai or Sorts._ennemi_proche(S, p))
		"etendard":
			return not p.is_ai or Sorts._ennemi_proche(S, p)
		"mur_feu":
			return not p.is_ai or Sorts.cible(S, p, portee(p, od)) != null
		"mur_glace":   # a computer player hides behind it
			return not p.is_ai or (p.hp < p.get_max_vie() * 0.5 and Sorts.cible(S, p, portee(p, od)) != null)
		"seisme":
			if not _ennemis(S, p.team_id, ici, rayon).is_empty() or not _batiments(S, p.team_id, ici, rayon).is_empty():
				return true
			return _dire(p, "Aucun ennemi à portée.", "No enemy within range.")
		"releve":
			if _corps(S, ici, rayon).is_empty():
				return _dire(p, "Personne n'est tombé ici.", "Nobody has fallen here.")
			return not p.is_ai or Sorts._ennemi_proche(S, p)
		"cadavre":
			if _corps_a_enflammer(S, p, od).is_empty():
				return _dire(p, "Aucun mort près d'un ennemi.", "No body near an enemy.")
			return true
		"invocation":
			if _compagnon(S, p, m["race"]):
				return _dire(p, "Mon compagnon est déjà là.", "My companion is already here.")
			if m.get("foret", false) and not _pres_foret(S, ici):
				return _dire(p, "Il faut être près d'un arbre.", "I must be near a tree.")
			return not p.is_ai or Sorts._ennemi_proche(S, p)
	if Sorts.cible(S, p, portee(p, od)) == null:
		return _dire(p, "Aucun ennemi à portée.", "No enemy within range.")
	return true


static func _ami_proche(S: GameSimulation, p: VendettaCharacter, rayon: float) -> VendettaCharacter:
	var mieux: VendettaCharacter = null
	for q: VendettaCharacter in _allies(S, p.team_id, _pieds(p), rayon):
		if q != p and not _actif(S, "lien", q.id) and (mieux == null or _pieds(q).distance_to(_pieds(p)) < _pieds(mieux).distance_to(_pieds(p))):
			mieux = q
	return mieux


static func lancer(S: GameSimulation, p: VendettaCharacter, objet: int) -> void:
	var od: Dictionary = GameDB.objects[objet]
	var m: Dictionary = od["magie"]
	var ici: Vector2 = _pieds(p)
	var genre: String = m["genre"]
	var duree: float = float(m.get("duree", 0))
	var rayon: float = float(m.get("rayon", 0))
	if genre in Techniques.GENRES:
		Techniques.lancer(S, p, objet)
		return
	match genre:
		"cercle", "etendard":
			_poser(S, p, objet, genre, ici, duree)
			_effet(S, 16 if genre == "cercle" else 32, ici)
		"purification":
			for q: VendettaCharacter in _allies(S, p.team_id, ici, rayon):
				q.entrave_fin = 0
				for e: Dictionary in _maux(S, q):
					q.effet_temp_effacer(q.temp_effects.find(e))
				_soigner(S, q, _fort(p, objet, float(m["soin"])))
			_poser(S, p, objet, genre, ici, 1.2)
		"lien":
			var ami: VendettaCharacter = _ami_proche(S, p, portee(p, od))
			if ami != null:
				_poser(S, p, objet, genre, ici, duree, {"cible": p.id, "cible_gen": p.spawn_gen, "ami": ami.id, "ami_gen": ami.spawn_gen})
				_effet(S, 24, _pieds(ami))
		"bouclier":
			_poser(S, p, objet, genre, ici, duree, {"cible": p.id, "cible_gen": p.spawn_gen, "reste": _fort(p, objet, float(m["absorbe"]))})
			_effet(S, 24, ici)
		"miroir":
			_poser(S, p, objet, genre, ici, duree, {"cible": p.id, "cible_gen": p.spawn_gen})
			_effet(S, 24, ici)
		"mur_feu", "mur_glace":
			var q: VendettaCharacter = Sorts.cible(S, p, portee(p, od))
			var sens: Vector2 = _sens(p, q if q != null else Sorts.cible(S, p, portee(p, od) * 2.5))   # towards those who come
			var loin: float = float(m["devant"])
			if q != null:   # the flames under them, the ice before them
				loin = _pieds(q).distance_to(ici) if genre == "mur_feu" else clampf(_pieds(q).distance_to(ici) - 26.0, 24.0, loin)
			var milieu: Vector2 = ici + sens * loin
			var demi: Vector2 = sens.orthogonal() * float(m["longueur"]) * 0.5
			_poser(S, p, objet, genre, milieu - demi, duree, {"x2": int(milieu.x + demi.x), "y2": int(milieu.y + demi.y)})
			_effet(S, 3 if genre == "mur_feu" else 39, milieu, 48)
		"seisme":
			_seisme(S, p, objet, ici)
		"releve":
			_relever(S, p, objet, ici)
		"cadavre":
			var c: Dictionary = _corps_a_enflammer(S, p, od)
			if not c.is_empty():
				S.corps.erase(c)
				_exploser(S, p, objet, Vector2(c["x"], c["y"]), rayon, "cadavre")
		"invocation":
			for _k in range(int(m.get("nombre", 1))):
				var t: VendettaCharacter = _appeler(S, p, objet)
				if m["race"] == "phenix" and t != null:
					_poser(S, p, objet, "phenix", ici, 0.0, {"cible": t.id, "cible_gen": t.spawn_gen, "vies": 1})
		_:
			var q: VendettaCharacter = Sorts.cible(S, p, portee(p, od))
			if q != null:
				_viser(S, p, objet, q)


## The spells thrown at somebody
static func _viser(S: GameSimulation, p: VendettaCharacter, objet: int, q: VendettaCharacter) -> void:
	var m: Dictionary = GameDB.objects[objet]["magie"]
	var la: Vector2 = _pieds(q)
	p.orienter_direction(int(q.x), int(q.y))
	p.moving = false
	match str(m["genre"]):
		"malediction":
			if renvoyer(S, p, q):
				_poser(S, q, objet, "malediction", _pieds(p), float(m["duree"]), {"cible": p.id, "cible_gen": p.spawn_gen})
				p.effet_temp_ajouter(effets["maudit"], int(m["duree"]), int(m["duree"]), q.id)
				return
			q.effet_temp_ajouter(effets["maudit"], int(m["duree"]), int(m["duree"]), p.id)
			q.hp_regen_pool = 0.0
			_poser(S, p, objet, "malediction", la, float(m["duree"]), {"cible": q.id, "cible_gen": q.spawn_gen})
			_effet(S, 20, la)
			_riposter(p, q)
		"eclair":
			_eclair(S, p, objet, q)
		"racines":
			_poser(S, p, objet, "racines", la, float(m["retient"]))
			for c: VendettaCharacter in _ennemis(S, p.team_id, la, float(m["rayon"])):
				if not c.get_volant():
					_toucher(S, p, c, m, objet)
		"blizzard", "trou_noir":
			_poser(S, p, objet, m["genre"], la, float(m["duree"]))
		"drain":
			var avant: float = q.hp
			_poser(S, p, objet, "drain", Vector2(p.x + p.width * 0.5, p.y + p.height * 0.5), 1.2, {"x2": int(q.x + q.width * 0.5), "y2": int(q.y + q.height * 0.5)})
			_toucher(S, p, q, m, objet)
			if q.hp < avant:
				_soigner(S, p, (avant - maxf(0.0, q.hp)) * float(m["rend"]))


static func _riposter(p: VendettaCharacter, q: VendettaCharacter) -> void:
	if q.is_alive() and q.is_ai and not q.is_in_combat() and p.is_attackable():
		q.attaquer_perso(p.id)


## Damage of a spell, which a mirror may send back
static func _toucher(S: GameSimulation, p: VendettaCharacter, q: VendettaCharacter, m: Dictionary, objet: int) -> void:
	Sorts._blesser(S, p, q, m, objet)
	_riposter(p, q)


static func _eclair(S: GameSimulation, p: VendettaCharacter, objet: int, premier: VendettaCharacter) -> void:
	var m: Dictionary = (GameDB.objects[objet]["magie"] as Dictionary).duplicate()
	var touches: Array = [premier]
	var points: Array = [int(p.x + p.width * 0.5), int(p.y + p.height * 0.3)]
	var q: VendettaCharacter = premier
	while q != null:
		var la: Vector2 = _pieds(q)
		points.append_array([int(q.x + q.width * 0.5), int(q.y + q.height * 0.5)])
		var mouille: bool = S.world.water_offset_at(la.x, la.y).y > 0 and not q.get_volant()
		S.activer_effet(28, q.x, q.y, q.width, q.height)
		_toucher(S, p, q, m, objet)
		m["force"] = float(m["force"]) * 0.88
		q = null
		if touches.size() < int(m["sauts"]):   # the nearest one not yet struck, farther through the water
			var d: float = float(m["saut"]) * (2.0 if mouille else 1.0)
			for c: VendettaCharacter in _ennemis(S, p.team_id, la, d):
				if not touches.has(c) and _pieds(c).distance_to(la) < d:
					d = _pieds(c).distance_to(la)
					q = c
			touches.append(q)
	_poser(S, p, objet, "eclair", _pieds(premier), 0.6, {"points": points})


static func _exploser(S: GameSimulation, p: VendettaCharacter, objet: int, ici: Vector2, rayon: float, genre: String) -> void:
	_effet(S, 23 if genre == "implosion" else 26, ici, 48)
	_poser(S, p, objet, genre, ici, 0.7)
	for q: VendettaCharacter in _ennemis(S, p.team_id, ici, rayon):
		_toucher(S, p, q, GameDB.objects[objet]["magie"], objet)


# ---------------------------------------------------------------- the earthquake
## [building, kingdom of a castle or -1, owner's number] of the enemy's within reach
static func _batiments(S: GameSimulation, equipe: int, ici: Vector2, rayon: float) -> Array:
	var l: Array = []
	for i in range(S.houses.size()):
		if S.houses[i].is_visible() and S.characters[i].team_id != equipe and _bord(S.houses[i], ici) < rayon:
			l.append([S.houses[i], -1, i])
	for i in range(S.castles.size()):
		if S.castles[i].is_visible() and S.fiefs[i].team_id != equipe and S.fiefs[i].animaux < 0 and _bord(S.castles[i], ici) < rayon:
			l.append([S.castles[i], i, -1])
	return l


static func _bord(h: VendettaBuilding, ici: Vector2) -> float:
	return ici.distance_to(ici.clamp(Vector2(h.x, h.y), Vector2(h.x + h.width, h.y + h.height)))


static func _seisme(S: GameSimulation, p: VendettaCharacter, objet: int, ici: Vector2) -> void:
	var m: Dictionary = GameDB.objects[objet]["magie"]
	_poser(S, p, objet, "seisme", ici, 1.5)
	for q: VendettaCharacter in _ennemis(S, p.team_id, ici, float(m["rayon"])):
		if not q.get_volant():
			_toucher(S, p, q, m, objet)
			if q.is_alive():
				q.effet_temp_ajouter(effets["ebranle"], int(m["duree"]), int(m["duree"]), p.id)
	var bras: float = p.attack   # a building is struck as by the caster's arm, which does not tire
	for b: Array in _batiments(S, p.team_id, ici, float(m["rayon"])):
		var avant: float = b[0].hp
		var textes: int = S.floating_texts.size()
		for _k in range(int(m["coups"])):
			if b[0].is_visible():
				p.attack = _fort(p, objet, float(m["force"]))
				S.combat.perso_attaquer_batiment(p, b[0], S.characters[b[2]] if b[2] >= 0 else p, b[1])
		if S.floating_texts.size() > textes:   # one figure for all the blows
			S.floating_texts.resize(textes)
			S.ajouter_degat(b[0].x + b[0].width / 2.0, b[0].y, avant - maxf(0.0, b[0].hp))
	p.attack = bras


# ---------------------------------------------------------------- creatures
static func _appeler(S: GameSimulation, p: VendettaCharacter, objet: int) -> VendettaCharacter:
	var race: String = GameDB.objects[objet]["magie"]["race"]
	var k: int = S.capacities.creer_invocation(races[race], 1.0, p.id, {"treant": 22, "phenix": 21, "leve": 20}.get(race, 45))
	if k < 0:
		return null
	var t: VendettaCharacter = S.characters[k]
	var f: float = _fort(p, objet, 100.0) / 100.0
	t.max_hp = int(t.max_hp * f)
	t.max_attack = int(t.max_attack * f)
	Auberge._en_forme(t)
	return t


static func _relever(S: GameSimulation, p: VendettaCharacter, objet: int, ici: Vector2) -> void:
	var m: Dictionary = GameDB.objects[objet]["magie"]
	var gens: Array = []
	for c: Dictionary in _corps(S, ici, float(m["rayon"])).slice(0, int(m["nombre"])):
		S.corps.erase(c)
		var t: VendettaCharacter = _appeler(S, p, objet)
		if t != null:
			t.x = c["x"] - t.width / 2.0
			t.y = c["y"] - t.height + 6.0
			_effet(S, 20, Vector2(c["x"], c["y"]))
			gens.append_array([t.id, t.spawn_gen])
	_poser(S, p, objet, "releve", ici, float(m["duree"]), {"gens": gens})


# ================================================================ every tick
static func actualiser(S: GameSimulation) -> void:
	var t: int = S.duree_partie
	for z: Dictionary in S.sorts.duplicate():
		var fini: bool = t >= int(z["fin"])
		if fini or not _agir(S, z, t - int(z["debut"])):
			S.sorts.erase(z)
			_finir(S, z, fini)


## False: over before its time
static func _agir(S: GameSimulation, z: Dictionary, age: int) -> bool:
	var hz: int = maxi(1, S.speed_hz)
	var seconde: bool = age > 0 and age % hz == 0
	var objet: int = int(z["objet"])
	var m: Dictionary = GameDB.objects[objet]["magie"]
	var ici := Vector2(z["x"], z["y"])
	var auteur: VendettaCharacter = S.characters[int(z["auteur"])]
	var equipe: int = int(z["equipe"])
	if z["genre"] in Techniques.GENRES:
		return Techniques.agir(S, z, age)
	match str(z["genre"]):
		"cercle":
			if seconde:
				for q: VendettaCharacter in _allies(S, equipe, ici, float(m["rayon"])):
					_soigner(S, q, _fort(auteur, objet, float(m["soin"])))
		"etendard":
			if (age - 1) % hz == 0:
				for q: VendettaCharacter in _allies(S, equipe, ici, float(m["rayon"])):
					q.set_moral(minf(q.get_max_moral(), q.morale + 1.0))
					q.effet_temp_ajouter(effets["galvanise"], 2, 2, q.id)   # theirs: two banners do not add up
		"lien":
			return _lui(S, z) != null and _lui(S, z, "ami") != null
		"bouclier", "miroir":
			return _lui(S, z) != null
		"malediction":
			var q: VendettaCharacter = _lui(S, z)
			if q == null or not maudit(q):   # purified
				return false
			q.hp_regen_pool = 0.0
		"mur_feu":
			if age % maxi(1, hz / 2) == 0:
				var fin_mur := Vector2(z["x2"], z["y2"])
				for q: VendettaCharacter in _ennemis(S, equipe, (ici + fin_mur) * 0.5, ici.distance_to(fin_mur)):
					if not q.get_volant() and _pieds(q).distance_to(Geometry2D.get_closest_point_to_segment(_pieds(q), ici, fin_mur)) < MUR_EPAIS + 6.0:
						_toucher(S, auteur, q, m, objet)
		"blizzard":
			if seconde:
				for q: VendettaCharacter in _ennemis(S, equipe, ici, float(m["rayon"])):
					# the cold first slows, then holds those who stay
					var gele: bool = Sorts.givre(q) and (age / hz) % 3 == 0
					var coup: Dictionary = m.duplicate()
					coup["givre"] = not Sorts.givre(q)   # said once, not every second
					_toucher(S, auteur, q, coup, objet)
					if gele and q.is_alive() and not Sorts.trop_lourd(S, q):
						q.entrave_fin = maxi(q.entrave_fin, S.duree_partie + _ticks(S, float(m["gele"])))
		"trou_noir":
			for q: VendettaCharacter in _ennemis(S, equipe, ici, float(m["rayon"])):
				var vers: Vector2 = ici - _pieds(q)
				if not Sorts.trop_lourd(S, q) and vers.length() > 6.0:
					var pas: Vector2 = vers.normalized() * minf(vers.length(), float(m["aspire"]) / hz)
					q.x = VB.clng(q.x + pas.x)
					q.y = VB.clng(q.y + pas.y)
					q.path_dir_x = -1   # their way is to be searched again from there
		"phenix":
			var q: VendettaCharacter = _lui(S, z)
			if q == null:
				return false
			if age % hz == 0:
				for c: VendettaCharacter in _ennemis(S, equipe, _pieds(q), float(m["rayon"])):
					_toucher(S, auteur, c, m, objet)
	return true


static func _finir(S: GameSimulation, z: Dictionary, a_terme: bool) -> void:
	var objet: int = int(z["objet"])
	var auteur: VendettaCharacter = S.characters[int(z["auteur"])]
	var ici := Vector2(z["x"], z["y"])
	if z["genre"] in Techniques.GENRES:
		Techniques.finir(S, z)
		return
	match str(z["genre"]):
		"trou_noir":
			_exploser(S, auteur, objet, ici, float(GameDB.objects[objet]["magie"]["rayon"]) * 0.7, "implosion")
		"mur_glace":
			_effet(S, 39, (ici + Vector2(z["x2"], z["y2"])) * 0.5, 48)
		"releve":
			var gens: Array = z["gens"]
			for k in range(0, gens.size(), 2):
				var t: VendettaCharacter = S.get_character(int(gens[k]))
				if t != null and t.spawn_gen == int(gens[k + 1]) and t.is_alive():
					_effet(S, 20, _pieds(t))
					t.set_vivant(false)
		"phenix":
			if not a_terme and int(z["vies"]) > 0:
				var mort: VendettaCharacter = S.get_character(int(z["cible"]))   # its ashes, where it fell
				_poser(S, auteur, objet, "cendres", Vector2(mort.x + mort.width * 0.5, mort.y + mort.height) if mort != null else ici, CENDRES)
		"cendres":
			var t: VendettaCharacter = _appeler(S, auteur, objet) if auteur.is_alive() else null
			if t != null:
				t.x = ici.x - t.width * 0.5
				t.y = ici.y - t.height
				_effet(S, 21, ici, 48)
				_poser(S, auteur, objet, "phenix", ici, 0.0, {"cible": t.id, "cible_gen": t.spawn_gen, "vies": 0})


# ================================================================ protections
## What is left of a blow for `p`: the rune shield takes it, the bond shares it
static func amortir(S: GameSimulation, p: VendettaCharacter, degats: float) -> float:
	if not S.souffles.is_empty():
		degats = Souffles.parer(S, p, degats)
	if S.sorts.is_empty() or degats <= 0.0:
		return degats
	for z: Dictionary in S.sorts:
		if z["genre"] == "bouclier" and int(z["cible"]) == p.id and int(z["reste"]) > 0:
			var pris: float = minf(degats, float(z["reste"]))
			z["reste"] = int(z["reste"]) - ceili(pris)
			if int(z["reste"]) <= 0:
				z["fin"] = S.duree_partie
			degats -= pris
	for z: Dictionary in S.sorts:
		if z["genre"] == "lien" and degats > 0.0 and (int(z["cible"]) == p.id or int(z["ami"]) == p.id):
			var autre: VendettaCharacter = _lui(S, z, "ami" if int(z["cible"]) == p.id else "cible")
			if autre != null and _pieds(autre).distance_to(_pieds(p)) < LIEN_MAX:
				var part: float = minf(degats * 0.5, autre.hp - 1.0)   # a bond wounds, it does not kill
				if part > 0.0:
					autre.set_vie(autre.hp - part)
					S.ajouter_degat(autre.x + autre.width / 2.0, autre.y, part)
					degats -= part
	return degats


## `q` holds a mirror up: the spell or the shot of `p` goes back. It breaks
static func renvoyer(S: GameSimulation, _p: VendettaCharacter, q: VendettaCharacter) -> bool:
	for z: Dictionary in S.sorts:
		if z["genre"] == "miroir" and int(z["cible"]) == q.id and int(z["fin"]) > S.duree_partie:
			z["fin"] = S.duree_partie
			_effet(S, 24, _pieds(q))
			S.ajouter_texte(q.x + q.width / 2.0, q.y, "Sent back!" if GameDB.lang_idx == 1 else "Renvoyé !")
			return true
	return false


# ================================================================ the wall of ice
static func murs(S: GameSimulation) -> Array:
	return S.sorts.filter(func(z: Dictionary) -> bool: return z["genre"] == "mur_glace" or z["genre"] == "barricade")


## Nobody walks through: after their step from `de`, they go round
## the end of the wall that makes the shortest way
static func buter(p: VendettaCharacter, de: Vector2, l: Array) -> void:
	if p.is_projectile or not p.alive or p.get_volant() or not p.is_visible():
		return
	var pied := Vector2(p.width * 0.5, p.height - 6.0)
	for z: Dictionary in l:
		if z["genre"] == "barricade" and int(z["equipe"]) == p.team_id:   # it has a gate for those
			continue
		var a := Vector2(z["x"], z["y"])
		var b := Vector2(z["x2"], z["y2"])
		var avant: Vector2 = de + pied
		var ici: Vector2 = Vector2(p.x, p.y) + pied
		if avant == ici:
			continue
		var but := Vector2(p.dir_x, p.dir_y) + pied
		var u: Vector2 = (b - a).normalized() * MUR_EPAIS * 0.5
		var pres: bool = ici.distance_to(Geometry2D.get_closest_point_to_segment(ici, a, b)) < MUR_EPAIS
		# stopped while the wall (a little longer than it is) hides where they go
		if not (pres and Geometry2D.segment_intersects_segment(avant, but, a - u, b + u) != null) and Geometry2D.segment_intersects_segment(avant, ici, a, b) == null:
			continue
		var par_a: bool = avant.distance_to(a) + a.distance_to(but) < avant.distance_to(b) + b.distance_to(but)
		var coin: Vector2 = a - u * 2.0 if par_a else b + u * 2.0
		var pas: Vector2 = avant.move_toward(coin, avant.distance_to(ici)) - avant
		if Geometry2D.segment_intersects_segment(avant, avant + pas, a, b) != null:
			pas = Vector2.ZERO
		p.x = VB.clng(de.x + pas.x)
		p.y = VB.clng(de.y + pas.y)


# ================================================================ saves
static func charger(S: GameSimulation, l: Array) -> void:
	S.sorts = []
	for z in l:
		if not z is Dictionary or not Alliages.est(int(z.get("objet", -1))) or not GameDB.objects[int(z["objet"])].has("magie"):
			continue
		var d: Dictionary = {}
		for k in z:   # numbers come back from a file as floats
			d[k] = z[k] if z[k] is String else ((z[k] as Array).map(func(v) -> int: return int(v)) if z[k] is Array else int(z[k]))
		if S.get_character(int(d.get("auteur", -1))) != null:
			S.sorts.append(d)


# ================================================================ cards
## What a spell does, in figures: [label, value]
static func fiche(od: Dictionary) -> Array:
	var en: bool = GameDB.lang_idx == 1
	var m: Dictionary = od.get("magie", od.get("sort", {}))
	var l: Array = []
	for c: Array in [["force", "Puissance", "Power"], ["coups", "Coups sur les bâtiments", "Blows on buildings"], ["soin", "Soin", "Healing"],
			["absorbe", "Dégâts absorbés", "Damage absorbed"], ["sauts", "Cibles", "Targets"], ["portee", "Portée", "Range"],
			["rayon", "Rayon", "Radius"], ["longueur", "Longueur", "Length"], ["retient", "Immobilise (s)", "Holds (s)"], ["duree", "Durée (s)", "Duration (s)"]]:
		if float(m.get(c[0], 0)) > 0.0:
			l.append([c[2] if en else c[1], String.num(float(m[c[0]]), 1).trim_suffix(".0")])
	l.append_array(Techniques.fiche(m, en))
	return l
