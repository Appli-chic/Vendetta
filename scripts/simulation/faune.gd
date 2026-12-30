class_name Faune
extends RefCounted
## Wild animals (not in the VB game), in the plains of the custom worlds. Rabbits
## and deer run away, a boar strikes back, wolves and bears attack who comes
## near. Killed, they give meat and leather. The villagers leave them alone and
## are left alone: only players, their soldiers and creatures hunt.
##
## Each herd is a fief like those of the lairs (`repaire`, already fallen),
## without a building: its castle only marks the place it lives around.
## Fief.animaux is its species, Fief.repaire_retour when it is whole again.

const VIANDE: int = 6                  # in GameDB.resources
const CUIR: int = 11

## race: in GameDB.races, or a key of NOUVELLES. nombre: animals in a herd.
## fuit: runs from people. force, vie: x those of its race; wolves and
## boars take some equipment, a bear a good one.
## vue: px, attacks who comes nearer. loin: px from the castles
const ESPECES: Array[Dictionary] = [
	{"nom": ["Lapin", "Rabbit"], "race": "lapin", "nombre": 3, "fuit": true, "vue": 0.0, "loin": 300.0, "viande": 1, "cuir": 0},
	{"nom": ["Cerf", "Deer"], "race": "cerf", "nombre": 2, "fuit": true, "vue": 0.0, "loin": 400.0, "viande": 3, "cuir": 1},
	{"nom": ["Sanglier", "Wild boar"], "race": "sanglier", "nombre": 2, "fuit": false, "vue": 0.0, "loin": 450.0, "viande": 3, "cuir": 1},
	{"nom": ["Loup", "Wolf"], "race": 18, "nombre": 2, "fuit": false, "vue": 120.0, "force": 0.6, "loin": 700.0, "viande": 1, "cuir": 2},
	{"nom": ["Ours", "Bear"], "race": 76, "nombre": 1, "fuit": false, "vue": 90.0, "force": 2.2, "vie": 2.0, "loin": 800.0, "viande": 8, "cuir": 5},
]
const LAPIN: int = 0
const CERF: int = 1
const SANGLIER: int = 2
const LOUP: int = 3
const OURS: int = 4
const ORDRE: Array[int] = [CERF, LAPIN, LOUP, SANGLIER, CERF, OURS, LAPIN, LOUP]   # species of the herds, again and again

## Races added after those of the game, made from the wolf's
const MODELE: int = 18
const NOUVELLES: Dictionary = {
	"lapin": {"noms": ["Lapin", "Lapins", "Rabbit", "Rabbits"], "texte": ["Il détale au moindre bruit.", "It bolts at the slightest noise."],
		"dossier": "Lapins", "coef_hp": 0.25, "coef_attack": 0.1, "coef_defense": 0.25, "speed": 4},
	"cerf": {"noms": ["Cerf", "Cerfs", "Deer", "Deer"], "texte": ["Il vit en harde dans les plaines.", "It lives in herds on the plains."],
		"dossier": "Cerfs", "coef_hp": 0.9, "coef_attack": 0.4, "coef_defense": 0.5, "speed": 4},
	"sanglier": {"noms": ["Sanglier", "Sangliers", "Wild boar", "Wild boars"], "texte": ["Paisible, tant qu'on ne le blesse pas.", "Peaceful, until it is wounded."],
		"dossier": "Sangliers", "coef_hp": 1.5, "coef_attack": 1.2, "coef_defense": 1.0, "speed": 4},
}
static var races: Dictionary = {}      # key of NOUVELLES -> number in GameDB.races

const CASES_PAR_HARDE: int = 4600      # of the map, for each herd
const HARDES_MAX: int = 12
const CASES_MIN: int = 10000           # no animals on smaller maps
const ECART: float = 420.0             # px between two herds, if possible
const TERRITOIRE: float = 150.0        # px round its place
const FUITE_MAX: float = 420.0         # px: a fleeing animal turns back
const POURSUITE: float = 380.0         # px: an angry one gives up
const PEUR: float = 60.0               # px: too near for those who flee
const ALERTE: float = 170.0            # px: when somebody hunts them
const BOND: float = 110.0              # px run at a time
const RETOUR: float = 8.0              # minutes before a hunted herd is whole again
const DISTANCE_HEROS: float = 700.0    # px: never before a player's eyes
const PORTEE_BUTIN: float = 60.0       # px: the hunter takes it at once, from further it lies on the ground
const NIVEAU_MAX: int = 4              # of wolves and bears, one more every 25 minutes


# ================================================================ data
static func creer() -> void:
	races = {}
	var l: int = 1 if GameDB.lang_idx == 1 else 0
	for cle: String in NOUVELLES:
		var d: Dictionary = NOUVELLES[cle]
		var r: Dictionary = GameDB.races[MODELE].duplicate(true)
		for c in d:
			if r.has(c):
				r[c] = d[c]
		r["name_m"] = d["noms"][l * 2]
		r["name_f"] = d["noms"][l * 2]
		r["name_m_plural"] = d["noms"][l * 2 + 1]
		r["name_f_plural"] = d["noms"][l * 2 + 1]
		r["description"] = d["texte"][l]
		r["appearance_path_m"] = "Monstres\\" + d["dossier"]
		r["appearance_path_f"] = r["appearance_path_m"]
		r["playable"] = false
		r["id"] = GameDB.races.size()
		races[cle] = r["id"]
		GameDB.races.append(r)


static func _race(espece: int) -> int:
	var r: Variant = ESPECES[espece]["race"]
	return int(r) if r is int else int(races[r])


static func est(S: GameSimulation, p: VendettaCharacter) -> bool:
	return p.fief_id >= 0 and p.fief_id < S.fiefs.size() and S.fiefs[p.fief_id].animaux >= 0 and not p.is_summon


# ================================================================ herds
static func nombre(W: WorldMap) -> int:
	var cases: int = W.width * W.height
	@warning_ignore("integer_division")
	return 0 if cases < CASES_MIN else clampi(cases / CASES_PAR_HARDE, 2, HARDES_MAX)


## Every 10 ticks, in the worlds with events
static func actualiser(S: GameSimulation) -> void:
	var hardes: Array[Fief] = []
	for f in S.fiefs:
		if f.animaux >= 0:
			hardes.append(f)
	if hardes.is_empty():
		for k in range(nombre(S.world)):
			_creer_harde(S, ORDRE[k % ORDRE.size()])
		return
	for f in hardes:
		var membres: Array[VendettaCharacter] = Repaires._membres(S, f)
		if membres.all(func(p: VendettaCharacter) -> bool: return p.alive):
			f.repaire_retour = 0
		elif f.repaire_retour == 0:
			f.repaire_retour = S.duree_partie + EvenementsMonde._ticks(S, RETOUR)
		elif S.duree_partie >= f.repaire_retour:
			var v := Vector2(S.castles[f.id].x, S.castles[f.id].y)
			if not membres.any(func(p: VendettaCharacter) -> bool: return p.alive):
				v = _place(S, f.animaux)   # another herd, elsewhere
			if v.x < 0.0 or _vu(S, v):
				f.repaire_retour = S.duree_partie + EvenementsMonde._ticks(S, 0.5)
			else:
				_lever(S, f, v)


static func _creer_harde(S: GameSimulation, espece: int) -> void:
	var v: Vector2 = _place(S, espece)
	if v.x < 0.0:
		return
	var f: Fief = S.fiefs[S.capacities.fief_ajouter_nouveau()]
	f.repaire = true          # no kingdom: victory, nations...
	f.repaire_vaincu = true   # and no lair either
	f.animaux = espece
	f.team_id = Repaires.EQUIPE_BASE + f.id
	f.citizen_count = int(ESPECES[espece]["nombre"])
	S.castles[f.id].width = 0
	S.castles[f.id].height = 0
	for _i in range(f.citizen_count):
		var p: VendettaCharacter = S.characters[S.capacities.perso_ajouter_nouveau()]
		p.fief_id = f.id
		p.team_id = f.team_id
	_lever(S, f, v)


## A herd whole again
static func _lever(S: GameSimulation, f: Fief, v: Vector2) -> void:
	var e: Dictionary = ESPECES[f.animaux]
	S.castles[f.id].x = int(v.x)
	S.castles[f.id].y = int(v.y)
	f.dead_count = 0
	f.repaire_retour = 0
	f.repaire_niveau = clampi(1 + int(EvenementsMonde.minutes(S) / 25.0), 1, NIVEAU_MAX) if float(e["vue"]) > 0.0 else 1
	for p in Repaires._membres(S, f):
		p.init(p.id)
		p.is_ai = true
		p.choose_ai = false
		p.ai_file = ""
		p.changer_race_personnage(_race(f.animaux))
		p.randomize_appearance()
		p.changer_race_personnage_equipement()
		p.berserk = 0
		p.resurrection_lives = 0
		p.max_hp = int(p.max_hp * float(e.get("vie", 1.0)))
		p.max_attack = int(p.max_attack * float(e.get("force", 1.0)))
		p.max_defense = int(p.max_defense * float(e.get("force", 1.0)))
		p.actualiser_bonus()
		var q: Vector2 = _pres_de(S, v, 60.0)
		p.x = int(q.x) - p.width / 2
		p.y = int(q.y) - p.height
		p.dir_x = int(p.x)
		p.dir_y = int(p.y)
		p.set_visible(true)
	Repaires._renforcer(S, f)
	f.name = str(e["nom"][1 if GameDB.lang_idx == 1 else 0])
	for p in Repaires._membres(S, f):
		p.name = f.name


static func _vu(S: GameSimulation, v: Vector2) -> bool:
	return S.characters.any(func(p: VendettaCharacter) -> bool: return p.joueur > 0 and v.distance_to(Vector2(p.x, p.y)) < DISTANCE_HEROS)


static func _libre(S: GameSimulation, v: Vector2) -> bool:
	return S.world.constructible(int(v.x) - 12, int(v.y) - 24, 24, 24)


## A meadow away from the castles, the lairs and the other herds; x < 0: none
static func _place(S: GameSimulation, espece: int) -> Vector2:
	var W: WorldMap = S.world
	var loin: float = minf(float(ESPECES[espece]["loin"]), W.diagonal * 0.16)
	var debut: bool = EvenementsMonde.minutes(S) < 1.0
	var mieux := Vector2(-1, -1)
	var ecart_mieux: float = -1.0
	for _e in range(120):
		var v := Vector2(80.0 + VB.rnd() * (W.width * W.tile_w - 160.0), 80.0 + VB.rnd() * (W.height * W.tile_h - 160.0))
		var t: int = W.terrain_type[floori(v.y / W.tile_h) * W.width + floori(v.x / W.tile_w)]
		if not (t == WorldMap.T_PLAINE or t == WorldMap.T_HERBES or (t == WorldMap.T_NEIGE and espece == LOUP)):
			continue
		if not W.constructible(int(v.x) - 48, int(v.y) - 48, 96, 96) or Iles.sur(W, v, 32.0) or (not debut and _vu(S, v)):
			continue
		var ecart: float = ECART
		var bon: bool = true
		for f in S.fiefs:
			var d: float = v.distance_to(Repaires._centre(S.castles[f.id]))
			if f.animaux >= 0:
				ecart = minf(ecart, d)
			elif S.castles[f.id].is_visible() and d < (Repaires.RAYON_GARDE + TERRITOIRE if f.repaire else loin):
				bon = false
				break
		if not bon:
			continue
		if ecart > ecart_mieux:
			ecart_mieux = ecart
			mieux = v
		if ecart >= ECART:
			break
	return mieux


## Dry and free ground around a point
static func _pres_de(S: GameSimulation, v: Vector2, rayon: float) -> Vector2:
	for _e in range(10):
		var q: Vector2 = v + Vector2.from_angle(VB.rnd() * TAU) * rayon * (0.3 + 0.7 * VB.rnd())
		if _libre(S, q):
			return q
	return v


# ================================================================ life
static func _pied(p: VendettaCharacter) -> Vector2:
	return Vector2(p.x + p.width * 0.5, p.y + p.height)


static func _aller(p: VendettaCharacter, v: Vector2) -> void:
	p.aller_a(int(v.x) - p.width / 2, int(v.y) - p.height, true)


static func ia(S: GameSimulation, p: VendettaCharacter) -> void:
	if not p.alive:
		return
	var e: Dictionary = ESPECES[S.fiefs[p.fief_id].animaux]
	var gite := Vector2(S.castles[p.fief_id].x, S.castles[p.fief_id].y)
	var moi: Vector2 = _pied(p)
	if bool(e["fuit"]):
		var menace: VendettaCharacter = S.get_character(p.target_char_id) if p.action == 300 else _menace(S, p, moi)
		if menace != null:
			if p.action != 1 or not p.moving:
				_fuir(S, p, moi, _pied(menace), gite)
			return
	elif p.action == 300:
		var t: VendettaCharacter = S.get_character(p.target_char_id)
		if t == null or not t.is_attackable() or moi.distance_to(gite) > POURSUITE:
			_aller(p, _pres_de(S, gite, TERRITOIRE * 0.5))
		return
	elif float(e["vue"]) > 0.0 and moi.distance_to(gite) < POURSUITE * 0.8:
		var cible: int = -1
		var distance: float = float(e["vue"])
		for q in S.characters:
			if q.team_id != p.team_id and q.is_attackable() and not q.get_volant() and Iles.combattant(S, q) and not Repaires._monstre(S, q):
				var d: float = moi.distance_to(_pied(q))
				if d < distance:
					distance = d
					cible = q.id
		if cible >= 0:
			p.attaquer_perso(cible)
			return
	if p.is_inactif() and VB.rnd() < 0.06:
		_aller(p, _pres_de(S, gite, TERRITOIRE))


## Somebody too near, or who is hunting it
static func _menace(S: GameSimulation, p: VendettaCharacter, moi: Vector2) -> VendettaCharacter:
	for q in S.characters:
		if q.team_id == p.team_id or not q.is_attackable() or q.is_projectile or Repaires._monstre(S, q):
			continue
		var d: float = moi.distance_to(_pied(q))
		if d < ALERTE and ((q.action == 300 and q.target_char_id == p.id) or (d < PEUR and Iles.combattant(S, q))):
			return q
	return null


## A dash away from the danger, over dry ground, not too far from its place
static func _fuir(S: GameSimulation, p: VendettaCharacter, moi: Vector2, danger: Vector2, gite: Vector2) -> void:
	var dos: float = (moi - danger).angle() if moi != danger else VB.rnd() * TAU
	var mieux := Vector2(-1, -1)
	var note_mieux: float = -INF
	for k in range(-3, 4):
		var v: Vector2 = moi + Vector2.from_angle(dos + k * 0.5 + VB.rnd() * 0.3) * BOND
		if not _libre(S, v) or not _libre(S, (v + moi) * 0.5):
			continue
		var note: float = v.distance_to(danger) - maxf(0.0, v.distance_to(gite) - FUITE_MAX) * 2.0
		if note > note_mieux:
			note_mieux = note
			mieux = v
	if mieux.x >= 0.0:
		_aller(p, mieux)
	else:
		p.action = 0
		p.moving = false


# ================================================================ the hunt
## Instead of the usual spoils. True when `def` was an animal
static func depecer(S: GameSimulation, att: VendettaCharacter, def: VendettaCharacter) -> bool:
	if not est(S, def):
		return false
	var e: Dictionary = ESPECES[S.fiefs[def.fief_id].animaux]
	var butin: Dictionary = {VIANDE: int(e["viande"]), CUIR: int(e["cuir"])}
	var au_sol: Treasure = null
	var k: int = 0
	for r: int in butin:
		if butin[r] <= 0:
			continue
		var place: int = 0
		if _pied(att).distance_to(_pied(def)) < PORTEE_BUTIN and not Repaires._monstre(S, att):
			place = clampi(int(att.get_max_ressources(r) - att.get_ressource(r)), 0, butin[r])
			att.set_ressource(r, att.get_ressource(r) + place)
		if place > 0:
			S.ajouter_texte(def.x + def.width / 2.0, def.y - 14 - 12 * k, "+%d %s" % [place, str(VB.res(r).get("name", ""))])
			k += 1
		if place < butin[r]:
			if au_sol == null:
				au_sol = S.treasures[S.tresor_creer(int(def.x + def.width / 2.0) - S.AFF_TRESOR_W / 2, int(def.y + def.height) - S.AFF_TRESOR_H)]
			au_sol.set_ressource(r, float(butin[r] - place))
	def.set_visible(false)
	return true
