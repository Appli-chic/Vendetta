class_name Replication
extends RefCounted
## Host-authoritative network play: the host runs the only GameSimulation;
## each client keeps a replica of it that never simulates. After every host
## tick, `Hote.delta` lists what changed since the previous one (per entity,
## the keys of its to_dict that differ), plus what the clients must replay
## (effects, floating texts, messages); `Client.appliquer` writes it into the
## replica. The deltas go over a reliable ordered channel, so each one builds
## on the previous one and no acknowledgement is needed.

## The entity lists, in the order they are applied (fiefs before the
## characters that read them)
const LISTES: Array[String] = ["fiefs", "castles", "houses", "characters", "resources", "treasures", "decors"]

## The long ones: their entities find by themselves what changed (changements)
## and write it (appliquer_changements); the short ones compare their to_dict
const RAPIDES: Array[String] = ["castles", "houses", "characters", "resources"]

## Simulation fields the clients mirror (not the per-player ones: no_perso,
## nopersos, victoire, interfaces stay local)
const SCALAIRES: Array[String] = ["duree_partie", "temp_vitesse", "heures", "minutes", "temp_en_cours", "chrono", "chrono_label",
	"paused", "speed_hz", "campagne", "victory_standard", "defeat_standard", "regles", "age_speed_coef",
	"difficulty", "objectives", "stats", "evenement", "pieges", "chutes", "sorts", "souffles", "joueurs_reseau"]

## Host signals the clients replay (world_sfx_requested is not one: a client
## plays an effect's sound from its own copy of the effect)
const SIGNAUX: Array[String] = ["log_message", "sfx_requested", "game_ended", "objectives_updated", "evenement_annonce"]


static func _creer(liste: String) -> Object:
	match liste:
		"fiefs": return Fief.new()
		"castles", "houses": return VendettaBuilding.new()
		"characters": return VendettaCharacter.new()
		"resources": return ResourceNode.new()
		"treasures": return Treasure.new()
		"decors": return Decor.new()
	return null


static func _scalaires(sim: GameSimulation) -> Dictionary:
	var d: Dictionary = {}
	for k in SCALAIRES:
		var v = sim.get(k)
		d[k] = v.duplicate(true) if (v is Array or v is Dictionary) else v
	return d


## The keys of `nouveau` whose value differs from `ancien` (Array and
## Dictionary compare by content)
static func _diff(ancien: Dictionary, nouveau: Dictionary) -> Dictionary:
	var ch: Dictionary = {}
	for k in nouveau:
		if not ancien.has(k) or typeof(ancien[k]) != typeof(nouveau[k]) or ancien[k] != nouveau[k]:
			ch[k] = nouveau[k]
	return ch


# ======================================================================= host
class Hote:
	extends RefCounted
	var sim: GameSimulation
	var _derniers: Dictionary = {}     # liste -> Array: what the clients hold (to_dict, or etat_reseau for RAPIDES)
	var _terrain: Array = []           # what the clients hold of the map
	var _scal: Dictionary = {}

	func _init(p_sim: GameSimulation) -> void:
		sim = p_sim
		sim.mode_reseau = GameSimulation.RESEAU_HOTE
		# each replayed signal has one argument
		for nom in SIGNAUX:
			var n: String = nom
			sim.connect(n, func(v) -> void:
				if not sim.son_personnel:
					sim.evenements_reseau.append(["sig", n, [v]]))

	## The whole world, for a client that joins (from_save_dict on its side);
	## the next delta builds on it
	func complet() -> Dictionary:
		var d: Dictionary = sim.to_save_dict()
		for nom in LISTES:
			var l: Array = []
			if RAPIDES.has(nom):
				for o in sim.get(nom):
					l.append(o.etat_reseau())
			else:
				for e in d[nom]:
					l.append((e as Dictionary).duplicate(true))
			_derniers[nom] = l
		# what is seen of the characters without being saved
		d["reseau"] = sim.characters.map(func(c: VendettaCharacter) -> Dictionary: return c.vu_reseau())
		_terrain = _etat_terrain().duplicate(true)
		_scal = Replication._scalaires(sim)
		d["scalaires"] = _scal.duplicate(true)
		sim.evenements_reseau.clear()
		return d

	func _etat_terrain() -> Array:
		var W: WorldMap = sim.world
		return [W.terrain_type, W.terrain_appearance, W.iles, W.width, W.height, W.world_preset_idx]

	## The entities of a long list, by themselves
	func _changements(objets: Array, etats: Array, mod: Dictionary, nouveaux: Dictionary) -> void:
		if etats.size() > objets.size():
			etats.resize(objets.size())
		for i in range(objets.size()):
			if i >= etats.size():
				var d: Dictionary = objets[i].to_dict()
				if objets[i] is VendettaCharacter:
					d.merge((objets[i] as VendettaCharacter).vu_reseau())
				nouveaux[i] = d.duplicate(true)
				etats.append(objets[i].etat_reseau())
			else:
				var ch: Dictionary = objets[i].changements(etats[i])
				if not ch.is_empty():
					mod[i] = ch

	## What changed since the last complet() / delta()
	func delta() -> Dictionary:
		VB.sim = sim   # entity code reads the running simulation through VB.sim
		var out: Dictionary = {"t": sim.duree_partie}
		var listes: Dictionary = {}
		for nom in LISTES:
			var objets: Array = sim.get(nom)
			var avant: Array = _derniers.get(nom, [])
			var n_avant: int = avant.size()
			var mod: Dictionary = {}
			var nouveaux: Dictionary = {}
			if RAPIDES.has(nom):
				_changements(objets, avant, mod, nouveaux)
				_derniers[nom] = avant
			else:
				var apres: Array = []
				for i in range(objets.size()):
					var d: Dictionary = objets[i].to_dict()
					apres.append(d)
					if i >= n_avant:
						nouveaux[i] = d.duplicate(true)
					else:
						var ch: Dictionary = Replication._diff(avant[i], d)
						if not ch.is_empty():
							mod[i] = ch.duplicate(true)
				_derniers[nom] = apres
			if not mod.is_empty() or not nouveaux.is_empty() or objets.size() != n_avant:
				listes[nom] = {"n": objets.size(), "m": mod, "f": nouveaux}
		if not listes.is_empty():
			out["l"] = listes
		var terrain: Array = _etat_terrain()
		if terrain != _terrain:
			out["w"] = sim.world.to_dict()
			_terrain = terrain.duplicate(true)
		var scal: Dictionary = Replication._scalaires(sim)
		var sch: Dictionary = Replication._diff(_scal, scal)
		if not sch.is_empty():
			out["g"] = sch
			_scal = scal
		if not sim.evenements_reseau.is_empty():
			out["e"] = sim.evenements_reseau.duplicate(true)
			sim.evenements_reseau.clear()
		return out


# ===================================================================== client
class Client:
	extends RefCounted
	var sim: GameSimulation
	var no_perso: int = 0               # this player's hero in the host's world
	var monde_modifie: bool = false     # the terrain changed: the renderer rebakes it
	var _complets: Dictionary = {}      # liste -> Array[Dictionary]: the host's last dicts

	func _init(p_sim: GameSimulation) -> void:
		sim = p_sim

	## The host's whole world; `heros`: this player's hero (character index)
	func initialiser(d: Dictionary, heros: int) -> bool:
		if not sim.from_save_dict(d, false):
			return false
		sim.mode_reseau = GameSimulation.RESEAU_CLIENT
		for nom in LISTES:
			var l: Array = []
			for e in d.get(nom, []):
				l.append((e as Dictionary).duplicate(true))
			_complets[nom] = l
		# from_save_dict hands the friends' heroes to the AI: here they are played
		for i in range(sim.characters.size()):
			sim.characters[i].is_ai = bool(d["characters"][i].get("is_ai", true))
			var vu: Dictionary = d["reseau"][i] if i < d.get("reseau", []).size() else {}
			(_complets["characters"][i] as Dictionary).merge(vu, true)
			sim.characters[i].appliquer_changements(vu, _complets["characters"][i])
		_appliquer_scalaires(d.get("scalaires", {}))
		no_perso = heros
		_definir_joueur()
		return true

	func _definir_joueur() -> void:
		sim.no_perso = clampi(no_perso, 0, maxi(0, sim.characters.size() - 1))
		sim.nopersos = [sim.no_perso]
		for c in sim.characters:
			c.is_player = c.id == sim.no_perso

	func _appliquer_scalaires(g: Dictionary) -> void:
		for k in g:
			if SCALAIRES.has(k):
				var cur = sim.get(k)
				if cur is Array:
					(cur as Array).assign(g[k])
				else:
					sim.set(k, g[k])

	## One host tick's changes
	func appliquer(delta: Dictionary) -> void:
		VB.sim = sim   # entity code reads the running simulation through VB.sim
		var listes: Dictionary = delta.get("l", {})
		for nom in LISTES:
			if listes.has(nom):
				_appliquer_liste(nom, listes[nom])
		if delta.has("w"):
			sim.world.from_dict(delta["w"])
			monde_modifie = true
		_appliquer_scalaires(delta.get("g", {}))
		_definir_joueur()
		for ev in delta.get("e", []):
			_rejouer(ev)

	func _appliquer_liste(nom: String, l: Dictionary) -> void:
		var objets: Array = sim.get(nom)
		var complets: Array = _complets.get(nom, [])
		var n: int = int(l.get("n", objets.size()))
		while objets.size() > n:
			objets.pop_back()
		while complets.size() > n:
			complets.pop_back()
		var nouveaux: Dictionary = l.get("f", {})
		var mod: Dictionary = l.get("m", {})
		for k in nouveaux:
			var i: int = int(k)
			var d: Dictionary = (nouveaux[k] as Dictionary).duplicate(true)
			while objets.size() <= i:
				var o: Object = Replication._creer(nom)
				objets.append(o)
				complets.append({})
				if nom == "characters":
					sim.effets_persos.append(VisualEffect.new())
				elif nom == "houses":
					sim.effets_maisons.append(VisualEffect.new())
			complets[i] = d
			if nom != "characters":
				objets[i].from_dict(d)
			else:
				(objets[i] as VendettaCharacter).appliquer_changements(d, d)
		for k in mod:
			var i: int = int(k)
			if i < 0 or i >= objets.size():
				continue
			var d: Dictionary = complets[i]
			d.merge(mod[k], true)
			if RAPIDES.has(nom):
				objets[i].appliquer_changements(mod[k], d)
			else:
				objets[i].from_dict(d)
		_complets[nom] = complets

	func _rejouer(ev: Array) -> void:
		match str(ev[0]):
			"fx":
				sim.activer_effet(int(ev[1]), float(ev[2]), float(ev[3]), int(ev[4]), int(ev[5]), bool(ev[6]))
			"txt":
				sim.floating_texts.append((ev[1] as Dictionary).duplicate())
			"son":   # one player's own: a purchase, a reward
				if int(ev[1]) == no_perso:
					sim.sfx_requested.emit(str(ev[2]))
			"sig":
				var args: Array = [str(ev[1])]
				args.append_array(ev[2])
				sim.callv("emit_signal", args)
