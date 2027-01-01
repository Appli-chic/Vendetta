class_name Souffles
extends RefCounted
## (not in VB) What a monster does besides its blows, now and then: a dragon
## breathes, a golem strikes the ground, a storm throws lightning. It comes with a
## blow, which is what its target feels; those of the same side who stand in it
## take PART of its strength. Decided by the simulation, and mirrored by the clients
## (S.souffles), which only draw it (SoufflesRendu).

const CONE: int = 0      # from its mouth, towards its target
const CHOC: int = 1      # out of the ground, round its target
const CHAINE: int = 2    # from its target to those near it
const COUP: int = 3      # a second blow, on its target
const TOUR: int = 4      # all round itself
const LIGNE: int = 5     # through its target, straight on
const JET: int = 6       # thrown at its target
const SOIN: int = 7      # somebody of its side
const GARDE: int = 8     # behind its shield
const CRI: int = 9       # heard by all those around

const PART: float = 0.45
const REPOS: float = 5.0          # seconds from one to the next
const DELAI: float = 0.35         # ... from the blow to the harm
const DUREE: float = 1.3
const OUVERTURE: float = 0.5      # radians each side
const RAYON_CHOC: float = 58.0
const RAYON_CHAINE: float = 95.0
const RACINES: float = 1.2        # seconds they hold
const SONNE: float = 0.6          # ... somebody stunned

## Folder of its sheet -> [what, how, how far, its mouth or its hands seen in
## profile: px forwards from the middle, px above the feet]
const LISTE: Dictionary = {
	"dragonsverts": ["venin", CONE, 150.0, Vector2(97, 69)], "dragonsbleus": ["gel", CONE, 160.0, Vector2(103, 73)],
	"dragonsanciens": ["feu", CONE, 185.0, Vector2(122, 87)], "dragonsvolants": ["feu", CONE, 140.0, Vector2(89, 61)],
	"bebesdragons": ["feu", CONE, 90.0, Vector2(27, 26)], "squelettesdragons": ["ame", CONE, 165.0, Vector2(104, 79)],
	"elementauxdefeu": ["feu", CONE, 90.0, Vector2(32, 32)], "elementauxdefeumajeur": ["feu", CONE, 125.0, Vector2(50, 46)],
	"elementauxdeau": ["vague", CONE, 95.0, Vector2(32, 32)], "elementauxdeaumajeur": ["vague", CONE, 130.0, Vector2(50, 46)],
	"elementauxdair": ["foudre", CHAINE, 90.0, Vector2(38, 35)], "elementauxdairmajeur": ["foudre", CHAINE, 120.0, Vector2(58, 52)],
	"elementauxdeterre": ["pierre", CHOC, 70.0, Vector2.ZERO], "elementauxdeterremajeur": ["pierre", CHOC, 95.0, Vector2.ZERO],
	"elementauxdemort": ["ame", CONE, 100.0, Vector2(38, 39)], "tempetes": ["foudre", CHAINE, 170.0, Vector2(82, 76)],
	"golemsdepierre": ["pierre", CHOC, 85.0, Vector2.ZERO], "golemsdecristal": ["cristal", CHOC, 85.0, Vector2.ZERO],
	"golemsdefer": ["fer", CHOC, 85.0, Vector2.ZERO], "golemsdacier": ["fer", CHOC, 85.0, Vector2.ZERO],
	"golemsdor": ["or", CHOC, 85.0, Vector2.ZERO], "gardiensastraux": ["astral", CHOC, 90.0, Vector2.ZERO],
	"treants": ["racine", CHOC, 95.0, Vector2.ZERO], "dryades": ["racine", CHOC, 75.0, Vector2.ZERO],
	"minotaures": ["pierre", CHOC, 70.0, Vector2.ZERO], "hommessinges": ["pierre", CHOC, 60.0, Vector2.ZERO],
	"porcotaures": ["pierre", CHOC, 60.0, Vector2.ZERO], "ours": ["pierre", CHOC, 60.0, Vector2.ZERO],
	"phenix": ["feu", CONE, 120.0, Vector2(33, 68)], "flammeroles": ["feu", CONE, 70.0, Vector2(12, 21)],
	"chasseursdames": ["ame", CONE, 90.0, Vector2(26, 34)], "spectres": ["ame", CONE, 90.0, Vector2(26, 34)],
	"fantomes": ["ame", CONE, 75.0, Vector2(20, 28)], "anges": ["lumiere", CONE, 95.0, Vector2(24, 36)],
	"arcanges": ["lumiere", CONE, 120.0, Vector2(31, 42)], "licornes": ["lumiere", CONE, 85.0, Vector2(30, 40)],
	"vampires": ["sang", CONE, 75.0, Vector2(12, 32)], "succubes": ["sang", CONE, 75.0, Vector2(13, 34)],
	"demons": ["feu", CONE, 95.0, Vector2(35, 43)], "demonsmajeurs": ["feu", CONE, 125.0, Vector2(46, 57)],
	"archdemons": ["feu", CONE, 140.0, Vector2(48, 60)], "demonsroi": ["feu", CONE, 140.0, Vector2(56, 69)],
	"horreurs": ["venin", CONE, 110.0, Vector2(16, 27)], "crapautaures": ["venin", CONE, 75.0, Vector2(20, 30)],
	"robots": ["foudre", CHAINE, 110.0, Vector2(38, 43)],
}

## What else they can do: name -> [what (its picture), how, how far, part of its
## strength, the gesture (Gestes), the weapon taken for it or ""]
const ARTS: Dictionary = {
	# ---- of a beast
	"morsure": ["crocs", COUP, 20.0, 0.45, "morsure", ""], "griffes": ["griffes", COUP, 20.0, 0.45, "griffes", ""],
	"bond": ["griffes", COUP, 70.0, 0.4, "bond", ""], "pique": ["griffes", COUP, 80.0, 0.4, "pique", ""],
	"charge": ["elan", LIGNE, 85.0, 0.45, "charge", ""], "queue": ["queue", TOUR, 34.0, 0.4, "queue", ""],
	"tournoie": ["lames", TOUR, 26.0, 0.4, "tourne", ""], "secousse": ["pierre", CHOC, 60.0, 0.4, "fracas", ""],
	"hurlement": ["cri", CRI, 110.0, 0.0, "cri", ""], "rocher": ["rocher", JET, 170.0, 0.5, "lancer", ""],
	"os": ["os", JET, 130.0, 0.35, "lancer", ""], "crachat": ["venin", JET, 110.0, 0.4, "cri", ""],
	"trait_feu": ["feu", JET, 150.0, 0.5, "incante", ""], "trait_gel": ["gel", JET, 150.0, 0.4, "incante", ""],
	"trait_foudre": ["foudre", CHAINE, 130.0, 0.4, "incante", ""], "trait_ame": ["ame", JET, 150.0, 0.45, "incante", ""],
	"trait_eau": ["vague", JET, 140.0, 0.45, "incante", ""], "rayon": ["lumiere", JET, 150.0, 0.45, "incante", ""],
	"drain": ["sang", CONE, 80.0, 0.4, "incante", ""], "pointes": ["pierre", CHOC, 130.0, 0.4, "incante", ""],
	"cristaux": ["cristal", CHOC, 130.0, 0.4, "incante", ""], "ronces": ["racine", CHOC, 130.0, 0.35, "incante", ""],
	# ---- of a warrior
	"moulinet": ["lames", TOUR, 24.0, 0.4, "moulinet", ""], "tourbillon": ["lames", TOUR, 30.0, 0.45, "tourbillon", ""],
	"rafale": ["entailles", COUP, 22.0, 0.45, "rafale", ""], "feinte": ["entailles", COUP, 22.0, 0.35, "estoc", ""],
	"fendoir": ["pierre", CHOC, 34.0, 0.4, "fendoir", ""], "percee": ["elan", LIGNE, 60.0, 0.45, "percee", ""],
	"assaut": ["entailles", COUP, 70.0, 0.4, "percee", ""], "plomb": ["balle", JET, 0.0, 0.5, "tir", ""],
	"heurt": ["heurt", COUP, 22.0, 0.25, "heurt", ""], "parade": ["garde", GARDE, 60.0, 0.0, "parade", ""],
	"ralliement": ["ralliement", CRI, 130.0, 0.0, "ralliement", ""], "soin": ["lumiere", SOIN, 130.0, 0.9, "incante", ""],
	"volee": ["fleches", JET, 0.0, 0.35, "volee", ""], "fleche_feu": ["fleche_feu", JET, 0.0, 0.45, "tir", ""],
	"carreau": ["carreau", JET, 0.0, 0.5, "tir", ""], "mitraille": ["mitraille", CONE, 100.0, 0.45, "tir", ""],
	"crosse": ["heurt", COUP, 22.0, 0.3, "heurt", ""],
	"lancer_dague": ["dague", JET, 120.0, 0.35, "lancer", "Apparences/Objets/Armes/Dague.png"],
	"lancer_hache": ["hache", JET, 130.0, 0.45, "lancer", "Apparences/Objets/Armes/Hache.png"],
	"javelot": ["javelot", JET, 140.0, 0.45, "lancer", "Apparences/Objets/Armes/Pique.png"],
	"pierre": ["caillou", JET, 120.0, 0.25, "lancer", ""], "fiole": ["venin", JET, 120.0, 0.4, "lancer", ""],
	"pistolet": ["balle", JET, 140.0, 0.45, "tir", "Apparences/Objets/Armes/Mousquet.png"],
	"arbalete": ["carreau", JET, 150.0, 0.4, "tir", "Apparences/Objets/Armes/Arbalete.png"],
	# ---- of a people
	"coup_tete": ["heurt", COUP, 18.0, 0.35, "tete", ""], "sable": ["poussiere", CONE, 55.0, 0.15, "lancer", ""],
	"poudre": ["lumiere", CONE, 65.0, 0.35, "incante", ""], "haleine": ["feu", CONE, 70.0, 0.4, "haleine", ""],
}
## More than what LISTE gives them, by the folder of their sheet
const CREATURES: Dictionary = {
	"dragonsverts": ["queue", "morsure", "secousse"], "dragonsbleus": ["queue", "morsure", "cristaux"], "dragonsanciens": ["queue", "morsure", "hurlement", "secousse"],
	"dragonsvolants": ["pique", "morsure"], "bebesdragons": ["morsure", "bond"], "squelettesdragons": ["queue", "morsure", "os"],
	"elementauxdefeu": ["trait_feu", "tournoie"], "elementauxdefeumajeur": ["trait_feu", "tournoie", "secousse"],
	"elementauxdeau": ["trait_eau", "tournoie"], "elementauxdeaumajeur": ["trait_eau", "tournoie", "trait_gel"],
	"elementauxdair": ["tournoie"], "elementauxdairmajeur": ["tournoie", "pique"],
	"elementauxdeterre": ["rocher", "tournoie"], "elementauxdeterremajeur": ["rocher", "tournoie", "charge"],
	"elementauxdemort": ["trait_ame", "griffes"], "tempetes": ["tournoie"],
	"golemsdepierre": ["rocher", "tournoie"], "golemsdecristal": ["tournoie", "cristaux"], "golemsdefer": ["charge", "tournoie"],
	"golemsdacier": ["tournoie", "charge"], "golemsdor": ["tournoie", "rocher"], "gardiensastraux": ["tournoie", "rayon"],
	"treants": ["queue", "ronces"], "dryades": ["ronces", "poudre"], "minotaures": ["charge", "tournoie", "hurlement"],
	"hommessinges": ["rocher", "bond", "hurlement"], "porcotaures": ["charge", "moulinet"], "ours": ["griffes", "morsure", "hurlement"],
	"phenix": ["pique", "trait_feu"], "flammeroles": ["trait_feu"], "chasseursdames": ["tournoie", "trait_ame"],
	"spectres": ["trait_ame", "griffes"], "fantomes": ["trait_ame"], "anges": ["rayon", "tournoie"], "arcanges": ["rayon", "tournoie", "pique"],
	"licornes": ["charge", "rayon"], "vampires": ["morsure", "bond", "trait_ame"], "succubes": ["griffes", "queue", "trait_feu"],
	"demons": ["griffes", "trait_feu", "charge"], "demonsmajeurs": ["griffes", "secousse", "hurlement"],
	"archdemons": ["secousse", "trait_feu", "queue", "hurlement"], "demonsroi": ["secousse", "trait_ame", "tournoie", "hurlement"],
	"horreurs": ["griffes", "crachat", "hurlement"], "crapautaures": ["crachat", "bond"], "robots": ["tournoie", "charge"],
	"automates": ["tournoie"], "squelettes": ["os", "coup_tete"], "zombies": ["morsure", "crachat"], "familiers": ["trait_feu", "pique"],
	"loups": ["morsure", "bond", "hurlement"], "loupsspectraux": ["bond", "trait_ame", "hurlement"], "chiens": ["morsure"],
	"tigres": ["griffes", "bond"], "tigresblancs": ["griffes", "bond", "hurlement"], "lions": ["hurlement", "bond", "griffes"],
	"chats": ["griffes"], "renards": ["morsure", "bond"], "rats": ["morsure"], "chauvessouris": ["pique", "morsure"],
	"sangliers": ["charge"], "beliers": ["charge"], "cerfs": ["charge"], "chevaux": ["charge"], "vaches": ["charge"],
	# the warriors of the camps
	"vikings": ["lancer_hache", "moulinet", "ralliement", "heurt"], "pirates": ["pistolet", "moulinet", "sable", "feinte"],
	"amazones": ["javelot", "percee", "heurt"], "assassins": ["rafale", "lancer_dague", "assaut"],
	"chevaliersnoirs": ["fendoir", "tourbillon", "trait_ame"], "soldats": ["heurt", "arbalete", "parade", "feinte"],
	"chevaliers": ["heurt", "parade", "moulinet"], "cavaliers": ["charge", "ralliement"], "capitaines": ["ralliement", "feinte", "parade", "arbalete"],
	"generaux": ["ralliement", "tourbillon", "fendoir", "pistolet"], "rebelles": ["percee", "pierre", "moulinet"],
	"paladins": ["heurt", "rayon", "soin", "parade"], "fusiliers": ["mitraille", "crosse"], "savants": ["fiole", "trait_foudre", "crosse"],
	"archimages": ["trait_feu", "trait_gel", "trait_foudre", "pointes"], "magesruniques": ["cristaux", "trait_foudre", "trait_gel"],
	"acolytes": ["trait_ame", "trait_feu", "drain"], "centauresm": ["charge", "moulinet"],
}
## Of the people of the kingdoms: by their weapon, by their trade, by their blood
const PAR_ARME: Array = [[], ["feinte", "moulinet"], ["rafale", "lancer_dague"], ["tourbillon", "fendoir"], ["fendoir", "moulinet"], ["fendoir"],
	["percee", "moulinet"], ["tourbillon"], [], ["volee", "fleche_feu"], ["carreau", "volee"], ["mitraille", "plomb"], ["pierre"], [], []]
const PAR_METIER: Dictionary = {
	"pyromage": ["trait_feu", "haleine"], "magicien": ["trait_foudre", "trait_gel", "trait_feu"], "magicien offensif": ["trait_foudre", "trait_gel", "trait_feu"],
	"elementaliste offensif": ["trait_gel", "trait_foudre", "pointes"], "apprenti mage": ["trait_gel"], "etheraliste": ["trait_gel"],
	"necromancien": ["trait_ame", "drain"], "necromancien offensif": ["trait_ame", "drain"], "apprenti necro": ["trait_ame"],
	"clerc": ["soin", "rayon"], "pretre": ["soin", "rayon"], "guerisseur": ["soin"], "inquisiteur offensif": ["rayon", "ralliement"],
	"tecto-mage": ["pointes", "cristaux"], "apprenti tecto": ["pointes"], "paladin offensif": ["rayon", "soin"],
	"chevalier de l'ordre": ["rayon"], "chevalier du chaos": ["trait_ame"], "commandant offensif": ["ralliement"], "empereur": ["ralliement"],
	"barbare offensif": ["ralliement"], "assassin offensif": ["assaut"], "alchimiste": ["fiole"], "apprenti alchimiste": ["fiole"], "savant": ["fiole"],
}
const PAR_PEUPLE: Dictionary = {1: "coup_tete", 4: "secousse", 5: "sable", 6: "bond", 7: "poudre", 8: "haleine", 9: "griffes", 10: "trait_ame", 11: "rayon"}
const MAGIE: Array[String] = ["trait_feu", "trait_gel", "trait_foudre", "trait_ame", "rayon", "drain", "pointes", "cristaux", "soin", "haleine", "poudre"]
const COUT_MAGIE: float = 4.0       # of a spell, for the people of the kingdoms
const REPOS_GENS: float = 6.0
const REPOS_CIVIL: float = 10.0     # neither a soldier nor a mage
const BRAS := Vector2(12.0, 17.0)   # where a spell leaves the hand of somebody

static var _par_race: Dictionary = {}   # race -> its entry in LISTE, or []
static var _repertoires: Dictionary = {}
static var _dossiers: Dictionary = {}


## What this one can do, []: nothing. Not for heroes nor for whom a player plays
static func don(c: VendettaCharacter) -> Array:
	if c.joueur > 0 or c.is_projectile or c.kamikaze or Techniques.est_tourelle(c) or c.race_idx < 0 or c.race_idx >= GameDB.races.size():
		return []
	if not _par_race.has(c.race_idx):
		_par_race[c.race_idx] = LISTE.get(dossier(c), [])
	return _par_race[c.race_idx]


## The folder of the sheet it is drawn with
static func dossier(c: VendettaCharacter) -> String:
	if not _dossiers.has(c.race_idx):
		var dossier: String = Panoplies.dossier(c.race_idx)
		if not Grimoire.races.is_empty():   # those drawn with a sheet which is not their race's
			for cle: String in Grimoire.CREATURES:
				if c.race_idx == int(Grimoire.races.get(cle, -1)):
					dossier = {"treant": "treants", "phenix": "phenix", "loup_spectral": "loupsspectraux"}.get(cle, dossier)
		if c.race_idx == int(Sorts.races.get("gardien", -1)):
			dossier = "gardiensastraux"
		_dossiers[c.race_idx] = dossier
	return _dossiers[c.race_idx]


## Everything somebody led by the computer can do besides plain blows: names of
## ARTS, "" for the entry of LISTE. It suits what they are and what they hold
static func repertoire(c: VendettaCharacter) -> Array:
	if c.joueur > 0 or c.is_projectile or c.kamikaze or Techniques.est_tourelle(c) or c.race_idx < 0 or c.race_idx >= GameDB.races.size() or VB.sim != null and Faune.est(VB.sim, c) and dossier(c) in ["lapins", "cerfs"]:
		return []
	var gens: bool = Panoplies.personne(c) and not Panoplies.CAMPS.has(dossier(c))
	var tenus: Array = Panoplies.genres(c) if gens else []
	var cle: Array = [c.race_idx, tenus, Panoplies.metier(c) if gens else ""]
	if not _repertoires.has(cle):
		var l: Array = []
		if not don(c).is_empty():
			l.append("")
		if gens:
			if tenus[1] > Panoplies.POING and tenus[1] < Panoplies.ARC:
				l.append("rafale")
			for a in PAR_ARME[tenus[0]]:
				if not a in l:
					l.append(a)
			if tenus[1] == Panoplies.BOUCLIER:
				l.append_array(["heurt", "parade"])
			for a in PAR_METIER.get(Panoplies.metier(c), []):
				if not a in l:
					l.append(a)
			var sang: String = PAR_PEUPLE.get(c.race_idx, "")
			if sang != "" and not sang in l:
				l.append(sang)
		for a in CREATURES.get(dossier(c), []):
			l.append(a)
		_repertoires[cle] = l
	return _repertoires[cle]


## [what, how, how far, its mouth or its hands] of what is under way
static func quoi(c: VendettaCharacter, z: Dictionary) -> Array:
	var art: String = z.get("art", "")
	if art == "":
		return don(c)
	var a: Array = ARTS.get(art, [])
	if a.is_empty():
		return []
	var d: Array = don(c)
	return [a[0], a[1], _portee(c, a), d[3] if not d.is_empty() and d[3] != Vector2.ZERO else BRAS if c.width <= 40 else Vector2(c.width * 0.5, c.height * 0.8)]


static func _portee(c: VendettaCharacter, a: Array) -> float:
	return float(a[2]) if float(a[2]) > 0.0 else c.get_portee_attaque() + 20.0   # that of their bow


## Can they do it now, `loin` px from its target?
static func _faisable(S: GameSimulation, c: VendettaCharacter, art: String, but: Object, loin: float, centre: float) -> bool:
	if art == "":
		return centre <= float(don(c)[2]) + but.width * 0.5
	var a: Array = ARTS[art]
	if art in MAGIE and c.race_idx < Panoplies.PEUPLES and c.magic < COUT_MAGIE:
		return false
	match int(a[1]):
		SOIN:
			return _blesse(S, c) != null
		GARDE:
			return c.hp < c.get_max_vie() * 0.75 and loin < Panoplies.CONTACT * 2.0
		CRI:
			return loin < float(a[2])
		JET:
			return loin <= _portee(c, a) and (loin > 24.0 or a[4] == "incante" or a[4] == "cri")
		COUP, TOUR, LIGNE:
			return but is VendettaCharacter and loin <= (_portee(c, a) if a[4] in ["bond", "pique", "charge", "percee"] else 24.0)
	return loin <= _portee(c, a)


## The most wounded of its side nearby
static func _blesse(S: GameSimulation, c: VendettaCharacter) -> VendettaCharacter:
	var mieux: VendettaCharacter = null
	var pire: float = 0.7
	for p in S.characters:
		if p.team_id == c.team_id and not p.is_projectile and p.is_attackable() and p.is_visible() and _milieu(p).distance_to(_milieu(c)) < 130.0:
			var k: float = p.hp / maxf(1.0, p.get_max_vie())
			if k < pire:
				pire = k
				mieux = p
	return mieux


## On its way to its target: what can be thrown or breathed from there
static func approcher(S: GameSimulation, c: VendettaCharacter, but: Object) -> void:
	if S.duree_partie >= c.souffle_pret and but != c and c.is_visible() and Panoplies.ecart(c, but) < 190.0:
		porter(S, c, but, true)


static func _milieu(o: Object) -> Vector2:
	return Vector2(o.x + o.width * 0.5, o.y + o.height * 0.5)


## Somebody strikes `but`, or comes at it (`loin`): is it time for more than a blow?
static func porter(S: GameSimulation, c: VendettaCharacter, but: Object, loin: bool = false) -> void:
	if but == null or but == c or c.joueur > 0:
		return
	var maintenant: int = S.duree_partie
	if maintenant < c.souffle_pret:
		return
	var l: Array = repertoire(c)
	if l.is_empty():
		c.souffle_pret = maintenant + 40
		return
	var gens: bool = Panoplies.personne(c)
	var repos: int = int((REPOS if not gens else REPOS_CIVIL if c.race_idx < Panoplies.PEUPLES and c.equipped[0] < 0 and not PAR_METIER.has(Panoplies.metier(c)) else REPOS_GENS) * maxi(1, S.speed_hz))
	if c.souffle_pret == 0 or maintenant - c.souffle_pret > repos * 4:   # the fight begins with plain blows
		c.souffle_pret = maintenant + repos / 2
		c.arts_faits = 0
		return
	var ecart: float = Panoplies.ecart(c, but)
	var centre: float = _milieu(but).distance_to(_milieu(c))
	var art: String = "-"
	for k in range(l.size()):   # each in its turn
		var a: String = l[(c.arts_faits + (c.id if gens else 0) + k) % l.size()]
		if loin and a != "" and not int(ARTS[a][1]) in [CONE, CHOC, CHAINE, JET, LIGNE] and not a in ["bond", "pique", "assaut"]:
			continue
		if loin and a == "" and int(don(c)[1]) == CHOC:
			continue
		if _faisable(S, c, a, but, ecart, centre):
			art = a
			c.arts_faits += k + 1
			break
	if art == "-":
		if not loin:
			c.souffle_pret = maintenant + repos / 3
		else:
			c.souffle_pret = maintenant + 3
		return
	c.souffle_pret = maintenant + repos + (c.id * 7) % maxi(1, repos / 3)
	var genre: int = int(don(c)[1]) if art == "" else int(ARTS[art][1])
	if art in MAGIE and c.race_idx < Panoplies.PEUPLES:
		c.set_magie(c.magic - COUT_MAGIE)
	var equipe: int = -1
	if but is VendettaCharacter:
		equipe = but.team_id
	elif c.action == VendettaCharacter.ACTION_ATTACK_HOUSE and S.get_character(c.target_house_id) != null:
		equipe = S.get_character(c.target_house_id).team_id
	elif c.action == VendettaCharacter.ACTION_ATTACK_CASTLE and c.target_castle_id >= 0 and c.target_castle_id < S.fiefs.size():
		equipe = S.fiefs[c.target_castle_id].team_id
	if genre == SOIN:
		but = _blesse(S, c)
	var ici: Vector2 = _milieu(but)
	S.souffles.append({"type": don(c)[0] if art == "" else ARTS[art][0], "art": art, "loin": 1 if loin else 0, "x": int(ici.x), "y": int(but.y + but.height), "auteur": c.id, "gen": c.spawn_gen, "equipe": equipe,
		"cible": but.id if but is VendettaCharacter else -1, "debut": maintenant,
		"coup": maintenant + maxi(1, int(DELAI * S.speed_hz)), "fin": maintenant + maxi(2, int(DUREE * S.speed_hz))})


## What is left of a blow for `p`, who may stand behind their shield
static func parer(S: GameSimulation, p: VendettaCharacter, degats: float) -> float:
	for z: Dictionary in S.souffles:
		if z["type"] == "garde" and int(z["auteur"]) == p.id and int(z["gen"]) == p.spawn_gen:
			return degats * 0.4
	return degats


## Who breathes, null: dead, or somebody else has taken their place in the list
static func auteur(S: GameSimulation, z: Dictionary) -> VendettaCharacter:
	var c: VendettaCharacter = S.get_character(int(z["auteur"]))
	return c if c != null and c.is_alive() and c.spawn_gen == int(z["gen"]) else null


## Every tick there is one
static func actualiser(S: GameSimulation) -> void:
	for i in range(S.souffles.size() - 1, -1, -1):
		var z: Dictionary = S.souffles[i]
		var c: VendettaCharacter = auteur(S, z)
		if S.duree_partie >= int(z["fin"]) or c == null:
			S.souffles.remove_at(i)
		elif S.duree_partie == int(z["coup"]):
			_frapper(S, c, z)


## Those of its target's side who stand in it, its target aside
static func touches(S: GameSimulation, c: VendettaCharacter, z: Dictionary) -> Array:
	var d: Array = quoi(c, z)
	if d.is_empty() or int(d[1]) in [COUP, SOIN, GARDE] or int(d[1]) == JET and z["type"] != "fleches":
		return []
	var de: Vector2 = _milieu(c)
	var la := Vector2(z["x"], z["y"])
	var sens: Vector2 = la - de
	var l: Array = S.characters.filter(func(p: VendettaCharacter) -> bool:
		if p.team_id != int(z["equipe"]) or p.team_id == c.team_id or p.id == int(z["cible"]) or p.is_projectile or not p.is_attackable() or not p.is_visible():
			return false
		var ou: Vector2 = _milieu(p)
		match int(d[1]):
			CONE:
				return ou.distance_to(de) < float(d[2]) and absf(sens.angle_to(ou - de)) < OUVERTURE
			CHOC:
				return ou.distance_to(la) < (RAYON_CHOC if z["art"] != "fendoir" else 34.0)
			TOUR:
				return Panoplies.ecart(c, p) < float(d[2])
			CRI:
				return ou.distance_to(de) < float(d[2])
			LIGNE:
				return Geometry2D.get_closest_point_to_segment(ou, de, de + sens.normalized() * float(d[2])).distance_to(ou) < 18.0
		return ou.distance_to(la) < RAYON_CHAINE)
	if int(d[1]) in [CHAINE, JET] and l.size() > 3:   # the nearest
		l.sort_custom(func(a: VendettaCharacter, b: VendettaCharacter) -> bool:
			var x: float = _milieu(a).distance_squared_to(la)
			var y: float = _milieu(b).distance_squared_to(la)
			return x < y if x != y else a.id < b.id)
		l.resize(3)
	return l


static func _frapper(S: GameSimulation, c: VendettaCharacter, z: Dictionary) -> void:
	var chef: VendettaCharacter = S.get_character(c.master_id) if c.is_summon else null
	var tueur: VendettaCharacter = chef if chef != null and chef.is_alive() else c
	var art: Array = ARTS.get(z["art"], [])
	var genre: int = int(quoi(c, z)[1])
	var force: float = c.get_max_attaque() * (PART if art.is_empty() else float(art[3]))
	var but: VendettaCharacter = S.get_character(int(z["cible"])) if int(z["cible"]) >= 0 else null
	match genre:
		GARDE:
			return
		SOIN:
			if but != null and but.is_alive():
				Grimoire._soigner(S, but, force)
			return
		CRI:
			var amis: bool = z["type"] == "ralliement"
			for p: VendettaCharacter in (S.characters.filter(func(q: VendettaCharacter) -> bool: return q.team_id == c.team_id and q.is_in_combat() and q.is_attackable() and _milieu(q).distance_to(_milieu(c)) < 130.0) if amis else touches(S, c, z) + ([but] if but != null and but.is_attackable() else [])):
				p.set_attaque(p.attack + p.get_max_attaque() * 0.4 if amis else p.attack * 0.6)
			return
	var l: Array = touches(S, c, z)
	if but != null and but.is_attackable() and (int(z["loin"]) == 1 or genre in [COUP, JET, LIGNE]):   # the blow it came with was not that one
		Sorts.frapper(S, tueur, but, force)
	for p: VendettaCharacter in l:
		Sorts.frapper(S, tueur, p, force)
		if p.is_alive() and p.is_ai and p.joueur == 0 and not p.is_in_combat() and c.is_attackable():
			p.attaquer_perso(c.id)
	if but != null and but.is_attackable():
		l.append(but)
	match str(z["type"]):
		"gel":
			var e: int = int(Sorts.effets.get("givre", -1))
			for p: VendettaCharacter in l:
				if e >= 0 and p.is_alive():
					p.effet_temp_ajouter(e, int(GameDB.objects[e]["duration"]), int(GameDB.objects[e]["duration"]), tueur.id)
		"racine":
			for p: VendettaCharacter in l:
				if p.is_alive() and not p.get_volant() and not Sorts.trop_lourd(S, p):
					p.entrave_fin = maxi(p.entrave_fin, S.duree_partie + int(RACINES * S.speed_hz))
		"heurt", "carreau":
			for p: VendettaCharacter in l:
				if p.is_alive() and not Sorts.trop_lourd(S, p):
					p.entrave_fin = maxi(p.entrave_fin, S.duree_partie + int(SONNE * S.speed_hz))
		"poussiere":
			for p: VendettaCharacter in l:
				p.set_attaque(p.attack * 0.5)
		"sang":
			c.set_vie(minf(c.get_max_vie(), c.hp + force * 0.5))
