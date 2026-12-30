class_name Brouillard
extends RefCounted
## The fog of war (not in the VB game), an option of the custom worlds. What a
## kingdom sees: around its people, its buildings and those of its allies. What
## it saw once stays known (ground, resources, buildings as last seen), greyed.
## What nobody ever saw is black.
## One per kingdom. For a player it decides what is shown; for the computer's
## nations, whom and what they may attack (see Eclaireurs). Monsters, beasts and
## the undead have none.

const COTE: int = 32                   # px of a cell
const PAS: int = 3                     # ticks between two looks around
const PAS_IA: int = 10                 # ... of a kingdom without a player
const VUE_HABITANT: float = 300.0      # px, by day
const VUE_CHANTIER: float = 140.0
const VUE_BATIMENT: float = 260.0
const VUE_CHATEAU: float = 560.0
const VUE_TOUR: float = 520.0          # the defence tower
const VUE_TORCHE: float = 960.0        # farther than any other building
const VUE_PHARE: float = 1500.0
const _BLANC := Color(1.0, 1.0, 1.0, 1.0)

static var _disques: Dictionary = {}   # radius in cells -> Image, the mask of what is seen

var fief: int = 0
var largeur: int = 0                   # cells
var hauteur: int = 0
var vu: Image                          # LA8, opaque: seen now
var connu: Image                       # LA8, opaque: seen once
var pas: int = PAS
var version: int = 0                   # one more at each look (display)
var souvenirs: Dictionary = {}         # building (_cle) -> where it stood when last seen, [x, y]
var _vu: PackedByteArray
var _connu: PackedByteArray
var _batis: Image                      # what the buildings alone see
var _sources_bat: Array = []
var _poses: Dictionary = {}            # discs already added to `connu`
var _prochain: int = -1


# ================================================================ which
static func actif(S: GameSimulation) -> bool:
	return S != null and int(S.evenement.get("brouillard", 0)) > 0


## The fog of the player on this computer, null: everything is shown
static func du_joueur(S: GameSimulation) -> Brouillard:
	if not actif(S):
		return null
	var p: VendettaCharacter = S.get_player()
	return de(S, p.fief_id) if p != null else null


## The fog which binds a kingdom, null: it may know everything
static func pour(S: GameSimulation, f: int) -> Brouillard:
	return de(S, f) if actif(S) and f >= 0 and f < S.fiefs.size() and not S.fiefs[f].repaire else null


## Does the kingdom see this character, know where this building stands?
static func sait_perso(S: GameSimulation, f: int, q: VendettaCharacter) -> bool:
	var b: Brouillard = pour(S, f)
	return b == null or b.voit_perso(S, q)


static func sait_batiment(S: GameSimulation, f: int, h: VendettaBuilding) -> bool:
	var b: Brouillard = pour(S, f)
	return b == null or b.montre_batiment(S, h)


static func de(S: GameSimulation, f: int) -> Brouillard:
	if not S.brouillards.has(f):
		var b := Brouillard.new()
		b.fief = f
		b._dimensionner(S.world)
		S.brouillards[f] = b
		b.regarder(S)
	return S.brouillards[f]


## Every tick, the host's as a client's. A client only needs its player's
static func actualiser(S: GameSimulation) -> void:
	if not actif(S):
		return
	if S.mode_reseau == GameSimulation.RESEAU_CLIENT:
		var b: Brouillard = du_joueur(S)
		if b != null and b._a_revoir(S):
			b.regarder(S)
		return
	for i: int in S.nopersos:
		de(S, S.characters[i].fief_id).pas = PAS
	if S.duree_partie % 20 == 0 or S.brouillards.size() <= S.nopersos.size():
		for f in S.fiefs:
			if not f.repaire:
				de(S, f.id).pas = PAS_IA
		for p in S.characters:
			if (p.joueur > 0 or S.heros_distants.has(p.name)) and p.fief_id >= 0:
				de(S, p.fief_id).pas = PAS
		for i: int in S.nopersos:
			de(S, S.characters[i].fief_id).pas = PAS
	for f: int in S.brouillards:
		if S.brouillards[f]._a_revoir(S):
			S.brouillards[f].regarder(S)


func _a_revoir(S: GameSimulation) -> bool:
	return S.duree_partie >= _prochain or _prochain > S.duree_partie + pas


# ================================================================ questions
func _case(x: float, y: float) -> int:
	return (clampi(int(y) / COTE, 0, hauteur - 1) * largeur + clampi(int(x) / COTE, 0, largeur - 1)) * 2 + 1


func voit(x: float, y: float) -> bool:
	return _vu[_case(x, y)] > 0


func connait(x: float, y: float) -> bool:
	return _connu[_case(x, y)] > 0


func voit_perso(S: GameSimulation, p: VendettaCharacter) -> bool:
	return est_allie(S, p.fief_id) or voit(p.x + p.width * 0.5, p.y + p.height * 0.5)


## In sight, or still where it was when last seen
func montre_batiment(S: GameSimulation, h: VendettaBuilding) -> bool:
	if est_allie(S, h.fief_id if h.is_castle else S.characters[h.id].fief_id) or voit(h.x + h.width * 0.5, h.y + h.height * 0.5):
		return true
	var s: Variant = souvenirs.get(_cle(h))
	return s != null and int(s[0]) == h.x and int(s[1]) == h.y


## Everything the building would stand on is known
func connait_zone(r: Rect2) -> bool:
	for v: Vector2 in [r.position, r.position + Vector2(r.size.x, 0.0), r.position + Vector2(0.0, r.size.y), r.end, r.get_center()]:
		if not connait(v.x, v.y):
			return false
	return true


func est_allie(S: GameSimulation, f: int) -> bool:
	return f == fief or (f >= 0 and f < S.fiefs.size() and S.fiefs[f].team_id == S.fiefs[fief].team_id)


static func _cle(h: VendettaBuilding) -> int:
	return -1 - h.fief_id if h.is_castle else h.id


# ================================================================ sight
## px. The night shortens it, but not that of a tower with a fire
static func portee_batiment(S: GameSimulation, h: VendettaBuilding) -> float:
	var nuit: float = Nuit.COEF_VUE if Nuit.active(S) else 1.0
	if h.is_castle:
		return VUE_CHATEAU * nuit
	if not h.built:
		return VUE_CHANTIER
	if h.building_type == Phares.type_de(Phares.TORCHE):
		return VUE_TORCHE
	if h.building_type == Phares.type_de(Phares.PHARE):
		return VUE_PHARE
	return (VUE_TOUR if h.building_type == Phares.type_de(Phares.DEFENSE) else VUE_BATIMENT) * nuit


static func portee_perso(S: GameSimulation, p: VendettaCharacter) -> float:
	return Nuit.vue(S, p, Nuit.VUE_HEROS if _heros(p) and p.alive else VUE_HABITANT)


static func _heros(p: VendettaCharacter) -> bool:
	return p.joueur > 0 or p.is_player


func _dimensionner(W: WorldMap) -> void:
	largeur = maxi(1, ceili(float(W.width * W.tile_w) / COTE))
	hauteur = maxi(1, ceili(float(W.height * W.tile_h) / COTE))
	vu = Image.create(largeur, hauteur, false, Image.FORMAT_LA8)
	connu = Image.create(largeur, hauteur, false, Image.FORMAT_LA8)
	_batis = Image.create(largeur, hauteur, false, Image.FORMAT_LA8)
	_vu = vu.get_data()
	_connu = connu.get_data()


static func _disque(r: int) -> Image:
	if not _disques.has(r):
		var img := Image.create(2 * r + 1, 2 * r + 1, false, Image.FORMAT_LA8)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + y * y <= (r + 0.4) * (r + 0.4):
					img.set_pixel(x + r, y + r, _BLANC)
		_disques[r] = img
	return _disques[r]


func _poser(dans: Image, cx: int, cy: int, r: int) -> void:
	var d: Image = _disque(r)
	dans.blit_rect_mask(d, d, Rect2i(0, 0, 2 * r + 1, 2 * r + 1), Vector2i(cx - r, cy - r))


func _decouvrir(cx: int, cy: int, r: int) -> void:
	var cle: int = (cy * largeur + cx) * 128 + r
	if not _poses.has(cle):
		_poses[cle] = true
		_poser(connu, cx, cy, r)


func regarder(S: GameSimulation) -> void:
	# the computer's nations not all in the same tick
	_prochain = S.duree_partie + (PAS if pas == PAS else pas - (S.duree_partie + fief) % pas)
	var equipe: int = S.fiefs[fief].team_id
	var allies: PackedByteArray = PackedByteArray()
	for f in S.fiefs:
		allies.append(1 if f.team_id == equipe or f.id == fief else 0)
	# the buildings do not move: their part is kept while the list is the same
	var sources: Array = []
	for c in S.castles:
		if allies[c.fief_id] == 1 and c.is_visible():
			sources.append(_source(c.x + c.width * 0.5, c.y + c.height * 0.5, portee_batiment(S, c)))
	for i in range(S.houses.size()):
		var h: VendettaBuilding = S.houses[i]
		if h.is_visible() and allies[S.characters[i].fief_id] == 1:
			sources.append(_source(h.x + h.width * 0.5, h.y + h.height * 0.5, portee_batiment(S, h)))
	if sources != _sources_bat:
		_sources_bat = sources
		_batis.fill(Color(0.0, 0.0, 0.0, 0.0))
		for s: Vector3i in sources:
			_poser(_batis, s.x, s.y, s.z)
			_decouvrir(s.x, s.y, s.z)
	vu.copy_from(_batis)
	var poses: Dictionary = {}
	for p in S.characters:
		if allies[p.fief_id] == 0 or p.is_projectile:
			continue
		if not _heros(p) and (not p.alive or not p.is_visible()):   # a dead hero looks round as a ghost
			continue   # indoors: the building sees for them
		var s: Vector3i = _source(p.x + p.width * 0.5, p.y + p.height * 0.5, portee_perso(S, p))
		if poses.has(s):
			continue
		poses[s] = true
		_poser(vu, s.x, s.y, s.z)
		_decouvrir(s.x, s.y, s.z)
	for i: int in S.fiefs[fief].cerveau.get("app", []):   # what its merchants heard
		if i < S.castles.size() and S.castles[i].is_visible() and not souvenirs.has(-1 - i):
			var c: VendettaBuilding = S.castles[i]
			var s: Vector3i = _source(c.x + c.width * 0.5, c.y + c.height * 0.5, VUE_HABITANT)
			souvenirs[-1 - i] = [c.x, c.y]
			_decouvrir(s.x, s.y, s.z)
	_vu = vu.get_data()
	_connu = connu.get_data()
	_se_souvenir(S)
	version += 1


func _source(x: float, y: float, portee: float) -> Vector3i:
	return Vector3i(clampi(int(x) / COTE, 0, largeur - 1), clampi(int(y) / COTE, 0, hauteur - 1), maxi(1, roundi(portee / COTE)))


## The others' buildings in sight, and those which are no longer there
func _se_souvenir(S: GameSimulation) -> void:
	for c in S.castles:
		_noter(c)
	for h in S.houses:
		if h.hp > 0.0 or souvenirs.has(h.id):
			_noter(h)


func _noter(h: VendettaBuilding) -> void:
	if h.is_visible() and voit(h.x + h.width * 0.5, h.y + h.height * 0.5):
		souvenirs[_cle(h)] = [h.x, h.y]
	elif not h.is_visible():
		souvenirs.erase(_cle(h))


# ================================================================ save
static func sauver(S: GameSimulation) -> Array:
	var l: Array = []
	if actif(S):
		for f: int in S.brouillards:
			var b: Brouillard = S.brouillards[f]
			var bits := PackedByteArray()
			bits.resize(b.largeur * b.hauteur)
			for i in range(bits.size()):
				bits[i] = b._connu[i * 2 + 1]
			var memoire: Array = []
			for k: int in b.souvenirs:
				memoire.append([k, b.souvenirs[k][0], b.souvenirs[k][1]])
			l.append({"fief": f, "l": b.largeur, "h": b.hauteur, "batiments": memoire,
				"connu": Marshalls.raw_to_base64(bits.compress(FileAccess.COMPRESSION_ZSTD))})
	return l


static func charger(S: GameSimulation, l: Array, tout_connu: bool) -> void:
	S.brouillards.clear()
	if not actif(S):
		return
	for d: Dictionary in l:
		var b := Brouillard.new()
		b.fief = int(d.get("fief", 0))
		b._dimensionner(S.world)
		if int(d.get("l", 0)) != b.largeur or int(d.get("h", 0)) != b.hauteur or b.fief < 0 or b.fief >= S.fiefs.size():
			continue
		var bits: PackedByteArray = Marshalls.base64_to_raw(str(d.get("connu", ""))).decompress(b.largeur * b.hauteur, FileAccess.COMPRESSION_ZSTD)
		if bits.size() != b.largeur * b.hauteur:
			continue
		var donnees := PackedByteArray()
		donnees.resize(bits.size() * 2)
		for i in range(bits.size()):
			donnees[i * 2] = bits[i]
			donnees[i * 2 + 1] = bits[i]
		b.connu = Image.create_from_data(b.largeur, b.hauteur, false, Image.FORMAT_LA8, donnees)
		b._connu = donnees
		for m: Array in d.get("batiments", []):
			b.souvenirs[int(m[0])] = [int(m[1]), int(m[2])]
		S.brouillards[b.fief] = b
	# a world begun before the fog: they had seen it all
	if tout_connu:
		for f in S.fiefs:
			if f.repaire:
				continue
			var b: Brouillard = de(S, f.id)
			b.connu.fill(_BLANC)
			b._connu = b.connu.get_data()
			for c in S.castles + S.houses:
				if c.is_visible():
					b.souvenirs[_cle(c)] = [c.x, c.y]
	for f: int in S.brouillards:
		S.brouillards[f].regarder(S)
