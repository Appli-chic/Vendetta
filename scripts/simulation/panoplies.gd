class_name Panoplies
extends RefCounted
## (not in VB) What kind of weapon each one is, and what those led by the computer
## hold: the warriors of the camps have their weapons, a villager who is attacked
## takes the tool of their trade, an archer draws a blade when the enemy is upon
## them. It all follows from who they are and where they stand: nothing is saved
## nor sent, a client finds the same.

enum { POING, LAME, DAGUE, LOURDE, HACHE, MASSE, HAST, FAUX, BATON, ARC, ARBALETE, FUSIL, FRONDE, ORBE, BOUCLIER }
const A: String = "Apparences/Objets/Armes/"
const P: String = "Persos/Armes/"

const GENRES: Dictionary = {
	"arbalete a repetition": ARBALETE, "arbalete lourde": ARBALETE, "arbalete": ARBALETE, "arc a 3 cordes": ARC, "arc composite": ARC,
	"arc court": ARC, "arc elfique": ARC, "arc long": ARC, "arc renforce": ARC, "arquebuse": FUSIL, "baguette enchantee": BATON,
	"baton de mage": BATON, "baton de sorcier": BATON, "baton": BATON, "baton runique": BATON, "bombarde": FUSIL, "bouclier": BOUCLIER,
	"bouclier renforce": BOUCLIER, "brise cranes": MASSE, "broyeuse": LOURDE, "corne de licorne": DAGUE, "couteau": DAGUE,
	"daguedecristal": DAGUE, "dague": DAGUE, "dent de dragon": DAGUE, "ecu imperial": BOUCLIER, "ecu": BOUCLIER, "egaliseur": LOURDE,
	"epee a 2 mains": LOURDE, "epee a 2 mains sertie": LOURDE, "epee de glace": LAME, "epee": LAME, "epee runique": LAME,
	"fleau d armes": MASSE, "fleau": MASSE, "fronde": FRONDE, "glaive blanc": LAME, "gourdin cloute": MASSE, "gourdin": MASSE,
	"grand bouclier": BOUCLIER, "hache d armes": HACHE, "hache de bataille": HACHE, "hache": HACHE, "hallebarde d orichalque": HAST,
	"hallebarde": HAST, "lame astrale": LAME, "lance nacree": HAST, "maillet de forgeron": MASSE, "marteau de guerre": MASSE,
	"marteau": MASSE, "masse de feu": MASSE, "masse de pierre": MASSE, "masse": MASSE, "mousquet": FUSIL, "petit bouclier": BOUCLIER,
	"pioche": HACHE, "pique": HAST, "poignard affaiblissant": DAGUE, "poignard mortel": DAGUE, "razorback": HACHE, "sabre": LAME,
	"trident": HAST, "vouge": HAST, "eventail": DAGUE, "faux": FAUX, "flamberge": LOURDE, "grimoire": ORBE, "katana": LAME, "luth": MASSE,
	"stylet": DAGUE, "kriss d ecailles": DAGUE, "dague de l ombre": DAGUE, "crocs astraux": DAGUE, "couteaux de lancer": DAGUE, "shuriken": DAGUE,
	"chakram": DAGUE, "canon a main": FUSIL, "couleuvrine": FUSIL, "mortier astral": FUSIL, "rapiere": LAME, "faux de guerre": FAUX,
	"orbe de feu": ORBE, "orbe de givre": ORBE, "orbe sombre": ORBE, "sceptre": BATON,
}

## The warriors of the camps, by the folder of their sheet: weapon, then shield or second blade
const CAMPS: Dictionary = {
	"vikings": [A + "Hache.png", A + "Bouclier.png"], "pirates": [A + "Sabre.png"],
	"amazones": [A + "Lance nacree.png", A + "Bouclier renforce.png"], "assassins": [A + "Poignard mortel.png", A + "Poignard mortel.png"],
	"chevaliersnoirs": [A + "Epee a 2 mains.png"], "soldats": [A + "Epee.png", A + "Grand bouclier.png"],
	"chevaliers": [A + "Glaive blanc.png", A + "Ecu.png"], "capitaines": [A + "Glaive blanc.png", A + "Ecu imperial.png"],
	"generaux": [A + "Egaliseur.png"], "rebelles": [A + "Trident.png"], "paladins": [A + "Glaive blanc.png", A + "Ecu imperial.png"],
	"fusiliers": [A + "Arquebuse.png"], "savants": [A + "Mousquet.png"], "archimages": [A + "Baton de sorcier.png"],
	"magesruniques": [A + "Baton runique.png"], "acolytes": [A + "Baton de sorcier.png"],
}

## The tool of a trade, by the name of its script
const OUTILS: Dictionary = {
	"bucheron": A + "Hache.png", "mineur": A + "Pioche.png", "forgeron": A + "Marteau.png", "apprenti forgeron": A + "Marteau.png",
	"armurier": A + "Maillet de forgeron.png", "fondeur de fer": A + "Marteau.png", "fondeur d'acier": A + "Marteau.png",
	"fondeur d'or": A + "Maillet de forgeron.png", "fermier de ble": P + "Faux.png", "fermier d'orge": P + "Faux.png",
	"boucher": A + "Couteau.png", "tanneur": A + "Couteau.png", "cordonnier": A + "Couteau.png", "gantier": A + "Couteau.png",
	"tailleur": A + "Couteau.png", "bijoutier": A + "Marteau.png", "boulanger": A + "Gourdin.png", "tavernier": A + "Gourdin.png",
	"cidrier": A + "Gourdin.png", "aubergiste": A + "Gourdin.png", "domestique": A + "Gourdin.png", "berger": A + "Baton.png",
	"eleveur": A + "Baton.png", "mercenaire": A + "Gourdin.png", "artisan": A + "Marteau.png", "maitre artisan": A + "Marteau.png",
	"apprenti artisan": A + "Marteau.png", "artilleur": A + "Maillet de forgeron.png", "pecheur": A + "Trident.png",
	"chasseur": A + "Couteau.png", "papetier": A + "Baton.png", "copiste": P + "Grimoire.png", "enchanteur": A + "Baguette enchantee.png", "instructeur": A + "Rapiere.png",
	"parcheminier": P + "Grimoire.png", "alchimiste": A + "Baton.png", "apprenti alchimiste": A + "Baton.png",
	"magicien": A + "Baton de mage.png", "magicien offensif": A + "Baton de mage.png", "apprenti mage": A + "Baton de mage.png",
	"elementaliste offensif": A + "Baton de mage.png", "pyromage": P + "Orbe de feu.png", "etheraliste": P + "Orbe de givre.png",
	"necromancien": A + "Baton de sorcier.png", "necromancien offensif": A + "Baton de sorcier.png", "apprenti necro": A + "Baton de sorcier.png",
	"clerc": P + "Sceptre.png", "pretre": P + "Sceptre.png", "guerisseur": P + "Sceptre.png", "inquisiteur offensif": A + "Masse.png",
	"tecto-mage": A + "Baton runique.png", "apprenti tecto": A + "Baton runique.png",
}

const EFFETS: Dictionary = {LAME: 1, DAGUE: 1, LOURDE: 1, HACHE: 15, MASSE: 11, HAST: 8, FAUX: 15}   # in GameDB.effects
const CONTACT: float = 16.0            # px between them: too near for a bow
const PEUPLES: int = 12                # the playable races come first in GameDB.races

static var _genres: Dictionary = {}    # object -> kind
static var _dossiers: Dictionary = {}  # race -> folder of its sheet
static var _gens: Dictionary = {}      # race -> built like a human?
static var _camps: Dictionary = {}     # race -> what its camp holds, []: nothing
static var _metiers: Dictionary = {}   # script -> its name alone


static func dossier(race: int) -> String:
	if not _dossiers.has(race):
		var r: Dictionary = GameDB.races[race] if race >= 0 and race < GameDB.races.size() else {}
		var chemin: String = str(r.get("appearance_path_m", ""))
		if chemin == "" and not (r.get("appearance_dirs_m", []) as Array).is_empty():   # the dead that dress like the living
			chemin = str(r["appearance_dirs_m"][0])
		_dossiers[race] = chemin.replace("\\", "/").trim_suffix("/").get_file().to_lower()
	return _dossiers[race]


static func metier(c: VendettaCharacter) -> String:
	if not _metiers.has(c.ai_file):
		_metiers[c.ai_file] = c.ai_file.replace("\\", "/").get_file().get_basename().to_lower()
	return _metiers[c.ai_file]


## Built like a human, and fights like one
static func personne(c: VendettaCharacter) -> bool:
	var oui = _gens.get(c.race_idx)
	if oui == null:
		oui = (c.race_idx >= 0 and c.race_idx < PEUPLES) or CAMPS.has(dossier(c.race_idx)) or dossier(c.race_idx) in ["humainsm", "centauresm", "squelettes", "zombies"]
		_gens[c.race_idx] = oui
	return oui


## Bows, crossbows, guns and slings follow each other in the list of the kinds
static func _tire(objet: int) -> bool:
	var g: int = genre(objet)
	return g >= ARC and g <= FRONDE


static func genre_feuille(feuille: String) -> int:
	return GENRES.get(feuille.get_file().get_basename().to_lower(), POING)


## The kind of a weapon, POING: a spell held in the hand, or nothing
static func genre(objet: int) -> int:
	if objet < 0 or objet >= GameDB.objects.size():
		return POING
	if not _genres.has(objet):
		var o: Dictionary = GameDB.objects[objet]
		var g: int = POING
		if int(o.get("category", -1)) in [0, 1]:
			g = GENRES.get(str(o.get("image", "")).to_lower(), GENRES.get(str(o.get("appearance_file_m", "")).get_basename().to_lower(), POING))
		_genres[objet] = g
	return _genres[objet]


static func _cible(c: VendettaCharacter) -> Object:
	var S: GameSimulation = VB.sim
	if S == null:
		return null
	match c.action:
		VendettaCharacter.ACTION_ATTACK_CHAR:
			return S.get_character(c.target_char_id)
		VendettaCharacter.ACTION_ATTACK_HOUSE:
			return S.get_house(c.target_house_id)
		VendettaCharacter.ACTION_ATTACK_CASTLE:
			return S.get_castle(c.target_castle_id)
	return null


## How far the edges of two boxes are from each other
static func ecart(a: Object, b: Object) -> float:
	var dx: float = maxf(0.0, maxf(b.x - a.x - a.width, a.x - b.x - b.width))
	var dy: float = maxf(0.0, maxf(b.y - a.y - a.height, a.y - b.y - b.height))
	return Vector2(dx, dy).length()


## Somebody led by the computer, who shoots, with an enemy upon them: they strike
## with a blade instead. A hero does what their player decides
static func degaine(c: VendettaCharacter) -> bool:
	if c.projectile_race < 0 or c.joueur > 0 or c.is_projectile or c.action != VendettaCharacter.ACTION_ATTACK_CHAR or c.in_own_house or c.equipped.is_empty():
		return false
	if not _tire(c.equipped[0]) or not personne(c):
		return false
	var but: Object = _cible(c)
	return but != null and but != c and ecart(c, but) <= CONTACT


## The sheets of what they hold instead of what they have equipped, []: that
static func tenue(c: VendettaCharacter) -> Array:
	if c.joueur > 0 or c.equipped.is_empty():
		return []
	var camp = _camps.get(c.race_idx)
	if camp == null:
		camp = CAMPS.get(dossier(c.race_idx), [])
		_camps[c.race_idx] = camp
	if not camp.is_empty() and (not _tire(c.equipped[0]) or degaine(c)):   # they are known by their weapons
		return camp if genre_feuille(camp[0]) != FUSIL or not degaine(c) else [A + "Sabre.png"]
	if c.equipped[0] >= 0 or c.equipped[1] >= 0:
		if not degaine(c):
			if c.is_in_combat() and genre(c.equipped[0]) == POING and c.equipped[0] >= 0 and OUTILS.has(metier(c)):   # casts through their staff
				return [OUTILS[metier(c)]]
			return []
		match genre(c.equipped[0]):
			FUSIL:
				return [A + "Sabre.png"]
			ARBALETE:
				return [A + "Epee.png"]
		return [A + ("DagueDeCristal.png" if c.race_idx in [2, 3] else "Dague.png")]
	if c.is_in_combat() and c.race_idx < PEUPLES:
		var o: String = OUTILS.get(metier(c), "")
		return [o] if o != "" else []
	return []


## The effect of a blow of a weapon which is not the one they have equipped, -1: that one
static func effet(c: VendettaCharacter) -> int:
	var t: Array = tenue(c)
	if t.is_empty() or c.equipped[0] >= 0 and genre(c.equipped[0]) == POING:   # a spell keeps its own
		return -1
	return EFFETS.get(genre_feuille(t[0]), -1)


## [kind of the weapon, of what the other hand holds (-1: nothing)]
static func genres(c: VendettaCharacter) -> Array:
	var t: Array = tenue(c)
	if not t.is_empty():
		return [genre_feuille(t[0]), genre_feuille(t[1]) if t.size() > 1 else -1]
	var a: int = c.equipped[0] if c.equipped.size() > 0 else -1
	var b: int = c.equipped[1] if c.equipped.size() > 1 else -1
	var ga: int = genre(a)
	var gb: int = genre(b) if b >= 0 and b != a or b >= 0 and int(GameDB.objects[b].get("category", 0)) == 0 else -1
	if ga == BOUCLIER and gb != BOUCLIER:   # the shield was taken first
		return [maxi(gb, POING), BOUCLIER]
	return [ga, gb]
