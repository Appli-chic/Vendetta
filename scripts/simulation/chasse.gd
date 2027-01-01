class_name Chasse
extends RefCounted
## The hunter's cabin (not in the VB game), in the custom worlds with wild
## animals. A shop that sells meat, and leather from a second stock
## (VendettaBuilding.stock_cuir). Its owner gets near the game without being
## noticed and wastes nothing of it; at home, their snares catch a little.
## The villager who runs it hunts rabbits and deer, never the last two of a herd.

const CABANE: String = "CHASSE"        # in GameDB.building_id_map
const IA_CHASSEUR: String = "Chasseur.ia"
const VILLAGE_MIN: int = 3             # villagers with a trade, to spare one
const VILLAGEOIS_PAR_CHASSEUR: int = 30
const PAR_VILLAGE_MAX: int = 3
const METIER_DE_SECOURS: int = 5       # butcher, where no animal lives

const APPROCHE: float = 45.0           # px: a hunter is not noticed from further
const PORTEE_BUTIN: float = 160.0      # px: gathers their game from there, bow hunters too
const COEF_VIANDE: float = 1.5
const COEF_CUIR: float = 2.0
const COLLETS: float = 0.2             # x the speed of a butcher
const CUIR_PAR_VIANDE: float = 0.15    # what the snares give with it
const MAX_CUIR: float = 20.0

const TERRAIN: float = 1500.0          # px from the cabin: the villager's hunting ground
const RESERVE: int = 2                 # animals left alive in a herd
const SAC_VIANDE: float = 8.0          # home with that much
const SAC_CUIR: float = 4.0


static func est_cabane(type_batiment: int) -> bool:
	return type_batiment >= 0 and type_batiment == int(GameDB.building_id_map.get(CABANE, -1))


static func possible(S: GameSimulation) -> bool:
	return S != null and not S.evenement.is_empty() and Faune.nombre(S.world) > 0


static func chasseur(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.id < 0 or p.id >= S.houses.size():
		return false
	var h: VendettaBuilding = S.houses[p.id]
	return est_cabane(h.building_type) and h.built and h.is_visible()


## The house an IA script asks for
static func maison_voulue(S: GameSimulation, type_batiment: int) -> int:
	return METIER_DE_SECOURS if est_cabane(type_batiment) and not possible(S) else type_batiment


## The hunters of each village, before the first tick (the events do not exist yet)
static func recruter(S: GameSimulation) -> void:
	if Faune.nombre(S.world) > 0:
		engager_villageois(S, IA_CHASSEUR, VILLAGE_MIN, VILLAGEOIS_PAR_CHASSEUR)


## Once a minute: a village left without any hunter (a save from before them)
## gives the trade to one of its people, who changes house by themselves
static func actualiser(S: GameSimulation) -> void:
	if S.duree_partie % EvenementsMonde._ticks(S, 1.0) >= 10 or not possible(S):
		return
	for p in engager_villageois(S, IA_CHASSEUR, VILLAGE_MIN):
		p.ai_number = S.ai.charger_ia(p.ai_file)
		S.ai.ia_init_perso(p.id)


## Gives `ia_voulue` to villagers of each big enough village: one, and one more
## for each `par` people (3 at most). The masters and the other new trades keep
## theirs; those without a house go first. Returns the villagers changed.
static func engager_villageois(S: GameSimulation, ia_voulue: String, mini_gens: int, par: int = 0) -> Array[VendettaCharacter]:
	var out: Array[VendettaCharacter] = []
	var dernier: int = S.characters.size() - 1   # VB never prepares the AI of the last character
	for f in range(S.fiefs.size()):
		if S.fiefs[f].repaire:
			continue
		var gens: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
			return p.fief_id == f and p.joueur == 0 and not p.is_summon and not S.nopersos.has(p.id) and p.choose_ai)
		if gens.size() < mini_gens:
			continue
		@warning_ignore("integer_division")
		var voulus: int = 1 if par <= 0 else mini(1 + gens.size() / par, PAR_VILLAGE_MAX)
		voulus -= gens.filter(func(p: VendettaCharacter) -> bool: return p.ai_file == ia_voulue and p.id != dernier).size()
		var libres: Array = gens.filter(func(p: VendettaCharacter) -> bool:
			return p.id != dernier and not p.ai_file in [Alliages.IA_MAITRE, Peche.IA_PECHEUR, IA_CHASSEUR, Auberge.IA_AUBERGISTE, Grimoire.IA_COPISTE, Grimoire.IA_ENCHANTEUR, Techniques.IA_INSTRUCTEUR])
		var sans_toit: Array = libres.filter(func(p: VendettaCharacter) -> bool: return not S.houses[p.id].is_visible())
		for p: VendettaCharacter in sans_toit + libres.filter(func(q: VendettaCharacter) -> bool: return not sans_toit.has(q)):
			if voulus <= 0:
				break
			p.ai_file = ia_voulue
			out.append(p)
			voulus -= 1
	return out


# ================================================================ the villager
## True when the hunt decides for this character, false: its usual AI
static func ia(S: GameSimulation, p: VendettaCharacter) -> bool:
	if p.is_summon or not chasseur(S, p) or not possible(S):
		return false
	var h: VendettaBuilding = S.houses[p.id]
	if h.hp < h.max_hp:
		return false
	if p.action == 300:
		var t: VendettaCharacter = S.get_character(p.target_char_id)
		if t == null or not gibier(S, t):
			return false   # somebody attacked them
		if not t.alive or _distance(h, t) > TERRAIN * 1.2 or p.get_vie() < p.get_max_vie() * 0.3:
			p.arreter()
		return true
	if not p.is_inactif() or p.in_other_house:
		return false
	if p.get_ressource(Faune.VIANDE) >= SAC_VIANDE or p.get_ressource(Faune.CUIR) >= SAC_CUIR:
		if p.in_own_castle:
			for r: int in [Faune.VIANDE, Faune.CUIR]:
				S.fiefs[p.fief_id].vendre(r, 0.0, p, true)
			return false
		if not p.in_own_house:
			S.ai.ia_rentrer_maison(p.id)
			return true
		deposer(p, h)
		if p.get_ressource(Faune.VIANDE) >= SAC_VIANDE or p.get_ressource(Faune.CUIR) >= SAC_CUIR:   # the shop is full
			S.ai.ia_rentrer_chateau(p.id, false)
			return true
	if p.get_vie() < p.get_max_vie() * 0.6 or p.get_energie() < p.get_max_energie() * 0.5 or p.get_moral() < p.get_max_moral() * 0.4:
		return false
	var cible: int = _proie(S, p, h)
	if cible < 0:
		return false
	p.attaquer_perso(cible)
	return true


## A wild animal of those who flee
static func gibier(S: GameSimulation, q: VendettaCharacter) -> bool:
	return Faune.est(S, q) and bool(Faune.ESPECES[S.fiefs[q.fief_id].animaux]["fuit"])


static func _distance(h: VendettaBuilding, q: VendettaCharacter) -> float:
	return Vector2(h.x, h.y).distance_to(Vector2(q.x, q.y))


static func _proie(S: GameSimulation, p: VendettaCharacter, h: VendettaBuilding) -> int:
	var vivants: Dictionary = {}   # herd -> animals left
	for f in S.fiefs:
		if f.animaux >= 0 and bool(Faune.ESPECES[f.animaux]["fuit"]):
			vivants[f.id] = f.citizen_count - f.dead_count
	var out: int = -1
	var d_min: float = INF
	for q in S.characters:
		if int(vivants.get(q.fief_id, 0)) > RESERVE and q.is_attackable() and _distance(h, q) < TERRAIN:
			var d: float = Vector2(p.x, p.y).distance_to(Vector2(q.x, q.y))
			if d < d_min:
				d_min = d
				out = q.id
	return out


# ================================================================ the shop
static func deposer(p: VendettaCharacter, h: VendettaBuilding) -> void:
	h.transfert_stock_deposer(p.get_ressource(Faune.VIANDE), p)
	var c: float = floorf(minf(p.get_ressource(Faune.CUIR), MAX_CUIR - h.stock_cuir))
	if c > 0.0:
		p.set_ressource(Faune.CUIR, p.get_ressource(Faune.CUIR) - c)
		h.stock_cuir += c


static func prix_cuir(p: VendettaCharacter) -> int:
	return p.prix_marchandee(float(VB.res(Faune.CUIR).get("sell_price", 0.0)) * float(GameDB.persos_cfg.get("buy_multiplier", 2.0)))


## Leather out of the stock: free for the owner, bought by the others
static func prendre_cuir(S: GameSimulation, p: VendettaCharacter, h: VendettaBuilding, quantite: float) -> void:
	if not p.alive or not est_cabane(h.building_type) or not h.built or not Auberge.dedans(p, h):
		return
	var a_moi: bool = h.id == p.id
	var pu: int = 0 if a_moi else prix_cuir(p)
	var n: float = minf(minf(quantite, h.stock_cuir), p.get_max_ressources(Faune.CUIR) - p.get_ressource(Faune.CUIR))
	if pu > 0:
		n = minf(n, p.get_argent() / pu)
	n = floorf(n)
	if n < 1.0:
		return
	h.stock_cuir -= n
	p.set_ressource(Faune.CUIR, p.get_ressource(Faune.CUIR) + n)
	if not a_moi:
		p.set_argent(p.get_argent() - n * pu)
		h.gold += n * pu
		S.ajouter_degat(h.x + h.width / 2.0, h.y, n * pu, 2)
