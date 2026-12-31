class_name Choregraphie
extends RefCounted
## (not in VB) How each kind of weapon is swung and how each kind of creature
## throws itself at its prey, as key poses. Nothing but numbers: Gestes says when,
## AppearanceComposer draws.

const REPOS: float = 999.0     # the angle of the weapon as it is carried

## Of people. name -> [seconds, from when to when the blade leaves a trail, keys].
## A key: when (0 to 1), the angle of the weapon from the line to the target
## (degrees, > 0: past it), how far the weapon goes towards the target, how high,
## then the body: towards the target, up, leaning (degrees).
const GESTES: Dictionary = {
	"taillade": [0.40, 0.0, 0.42, [[0.0, -125, -2, 3, -2, 0, -5], [0.32, 55, 3, 0, 6, 0, 9], [0.55, 70, 3, 0, 6, 0, 8], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"revers": [0.40, 0.0, 0.42, [[0.0, 115, -2, 0, -2, 0, -5], [0.34, -65, 3, 1, 6, 0, 7], [0.55, -80, 2, 1, 5, 0, 6], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"estoc": [0.42, 0.0, 0.3, [[0.0, -6, -7, 1, -3, 0, -7], [0.26, 0, 8, 0, 8, 0, 11], [0.52, 0, 7, 0, 7, 0, 10], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"tranche": [0.46, 0.0, 0.36, [[0.0, -170, -1, 6, -2, 4, -8], [0.28, 28, 4, -2, 7, 0, 13], [0.6, 34, 4, -3, 7, 0, 12], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"remonte": [0.42, 0.0, 0.42, [[0.0, 125, -1, -3, -1, -1, 7], [0.36, -70, 3, 5, 6, 3, -5], [0.58, -90, 2, 5, 5, 1, -4], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"fauche": [0.52, 0.0, 0.5, [[0.0, -160, -2, 0, -3, 0, -9], [0.42, 95, 4, -1, 6, 0, 10], [0.6, 115, 3, -1, 6, 0, 8], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"pique": [0.44, 0.0, 0.7, [[0.0, -4, -5, 1, -2, 0, -4], [0.18, 0, 7, 1, 6, 0, 9], [0.36, 8, -3, -1, 3, 0, 2], [0.56, 6, 8, -2, 8, 0, 11], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"long": [0.48, 0.0, 0.3, [[0.0, -3, -10, 0, -4, 0, -8], [0.26, 0, 11, 0, 6, 0, 10], [0.55, 0, 9, 0, 6, 0, 9], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"coup_baton": [0.44, 0.0, 0.42, [[0.0, -95, -1, 3, -2, 0, -5], [0.34, 40, 3, 0, 5, 0, 8], [0.55, 45, 3, 0, 5, 0, 7], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"bout_baton": [0.42, 0.0, 0.0, [[0.0, 172, -5, 1, -2, 0, -4], [0.3, 180, 7, 1, 6, 0, 8], [0.52, 180, 6, 1, 6, 0, 7], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	# bare hands: the body does it all
	"direct": [0.32, 0.0, 0.0, [[0.0, REPOS, 0, 0, -3, 0, -7], [0.3, REPOS, 0, 0, 9, 0, 9], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"une_deux": [0.46, 0.0, 0.0, [[0.0, REPOS, 0, 0, -2, 0, -5], [0.18, REPOS, 0, 0, 7, 0, 9], [0.38, REPOS, 0, 0, 2, 0, -6], [0.58, REPOS, 0, 0, 9, 0, 11], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"coup_pied": [0.44, 0.0, 0.0, [[0.0, REPOS, 0, 0, -2, 0, 6], [0.3, REPOS, 0, 0, 8, 4, -16], [0.5, REPOS, 0, 0, 8, 3, -14], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"tete": [0.44, 0.0, 0.0, [[0.0, REPOS, 0, 0, -5, 0, -16], [0.28, REPOS, 0, 0, 10, 1, 24], [0.5, REPOS, 0, 0, 9, 0, 20], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"agrippe": [0.7, 0.0, 0.0, [[0.0, REPOS, 0, 0, -3, 0, -12], [0.3, REPOS, 0, 0, 9, 0, 20], [0.5, REPOS, 0, 0, 7, 0, 9], [0.7, REPOS, 0, 0, 9, 0, 17], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"titube": [0.6, 0.0, 0.0, [[0.0, REPOS, 0, 0, -2, 1, 11], [0.25, REPOS, 0, 0, 3, 0, -12], [0.5, REPOS, 0, 0, 8, 0, 16], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	# shooting: it kicks back, then they lower it
	"tir": [0.55, 0.0, 0.0, [[0.0, 0, 4, 1, 0, 0, 0], [0.12, -7, -1, 2, -3, 0, -6], [0.4, 0, 3, 1, -1, 0, -2], [0.75, 0, 3, 1, 0, 0, 0], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"tir_cloche": [0.6, 0.0, 0.0, [[0.0, -32, 3, 3, -1, 0, -9], [0.15, -38, 0, 3, -2, 0, -11], [0.6, -28, 2, 2, -1, 0, -6], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"tir_genou": [0.6, 0.0, 0.0, [[0.0, 4, 4, -2, 0, -3, 3], [0.14, -4, -1, -1, -2, -3, -2], [0.65, 2, 3, -2, 0, -3, 2], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"volee": [0.8, 0.0, 0.0, [[0.0, -18, 3, 1, 0, 0, 0], [0.1, -22, -1, 1, -2, 0, -4], [0.28, 0, 4, 1, 0, 0, 0], [0.38, -5, -1, 1, -2, 0, -4], [0.56, 16, 4, 1, 0, 0, 0], [0.66, 12, -1, 1, -2, 0, -4], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"fronde": [0.55, 0.0, 0.0, [[0.0, -560, 0, 8, -2, 0, -6], [0.45, -20, 5, 5, 5, 0, 9], [0.65, 10, 5, 2, 5, 0, 8], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"lancer": [0.5, 0.0, 0.0, [[0.0, -135, -5, 6, -4, 0, -12], [0.3, 15, 7, 3, 6, 0, 12], [0.55, 40, 5, -1, 5, 0, 9], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	# magic: the weapon points at the sky, at the target, or strikes the ground
	"incante": [0.8, 0.0, 0.0, [[0.0, -92, 0, 4, 0, 0, -3], [0.28, -90, 0, 9, 0, 3, -5], [0.42, -12, 7, 4, 4, 0, 7], [0.72, -8, 6, 4, 3, 0, 5], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"incante_ciel": [0.85, 0.0, 0.0, [[0.0, REPOS, 0, 0, 0, -1, 3], [0.25, -90, 0, 10, 0, 4, -6], [0.7, -90, 0, 11, 0, 4, -6], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"incante_sol": [0.8, 0.0, 0.0, [[0.0, -90, 0, 8, 0, 3, -4], [0.3, -90, 2, -3, 1, -3, 8], [0.7, -90, 2, -3, 1, -3, 7], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"haleine": [1.0, 0.0, 0.0, [[0.0, REPOS, 0, 0, -3, 1, -14], [0.16, REPOS, 0, 0, 3, 0, 12], [0.7, REPOS, 0, 0, 3, 0, 14], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	# more than a blow (Souffles.ARTS)
	"moulinet": [0.7, 0.0, 0.8, [[0.0, -120, 0, 1, 0, 0, -4], [0.75, 480, 4, 1, 3, 1, 5], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"tourbillon": [0.85, 0.0, 0.85, [[0.0, -100, 2, 0, 0, 0, -6], [0.82, 710, 5, 0, 4, 2, 6], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"rafale": [0.75, 0.0, 0.85, [[0.0, -90, -2, 2, 0, 0, -4], [0.15, 60, 3, 0, 6, 0, 8], [0.3, -70, 2, 2, 4, 0, 2], [0.45, 70, 4, 0, 7, 0, 9], [0.6, -80, 0, 2, 4, 0, -2], [0.78, 40, 6, 0, 9, 0, 12], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"fendoir": [0.85, 0.25, 0.5, [[0.0, REPOS, 0, 0, -2, -2, 0], [0.28, -175, -1, 9, 0, 10, -9], [0.42, 45, 5, -5, 9, 0, 17], [0.75, 48, 5, -5, 9, 0, 15], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"percee": [0.65, 0.0, 0.0, [[0.0, 0, -10, 0, -8, 0, -10], [0.3, 0, 12, 0, 20, 0, 13], [0.6, 0, 11, 0, 20, 0, 12], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"heurt": [0.5, 0.0, 0.0, [[0.0, -150, -2, 1, -5, 0, -9], [0.28, -140, -2, 1, 12, 0, 13], [0.55, -140, -2, 1, 11, 0, 11], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"parade": [1.3, 0.0, 0.0, [[0.0, REPOS, 0, 0, 0, 0, 0], [0.12, -140, -3, 1, -2, -2, 4], [0.85, -140, -3, 1, -2, -2, 4], [1.0, REPOS, 0, 0, 0, 0, 0]]],
	"ralliement": [1.0, 0.0, 0.0, [[0.0, REPOS, 0, 0, 0, -1, 0], [0.2, -90, 0, 8, 0, 4, -6], [0.35, -75, 0, 6, 0, 0, -4], [0.5, -100, 0, 9, 0, 4, -6], [0.75, -90, 0, 7, 0, 0, -5], [1.0, REPOS, 0, 0, 0, 0, 0]]],
}

## The plain blows of each kind of weapon (Panoplies), one after the other
const PAR_GENRE: Array = [
	["direct", "une_deux", "coup_pied"], ["taillade", "revers", "estoc", "remonte"], ["pique", "revers", "estoc", "taillade"],
	["tranche", "fauche", "remonte"], ["tranche", "fauche", "taillade"], ["tranche", "taillade", "remonte"], ["long", "fauche", "pique", "long"],
	["fauche", "remonte"], ["coup_baton", "bout_baton", "coup_baton"], ["tir", "tir_cloche", "tir"], ["tir", "tir_genou"], ["tir", "tir_genou"],
	["fronde"], ["incante"], ["heurt"],
]

## Of creatures. name -> [seconds, keys: when, towards the target, up, leaning,
## the poses of its attack sheet (Gestes), how it turns: 0 no, 1 round, 2 its back
## then its front]
const CORPS: Dictionary = {
	"mord": [0.5, [[0.0, -3, 0, -4], [0.2, 10, 0, 7], [0.5, 9, 0, 5], [1.0, 0, 0, 0]], [[0.0, 1], [0.12, 2], [0.6, 1], [0.8, -1]], 0],
	"morsure": [0.8, [[0.0, -6, 0, -7], [0.14, 14, 1, 9], [0.28, 12, 0, -5], [0.4, 13, 0, 11], [0.52, 12, 0, -5], [0.66, 12, 0, 8], [1.0, 0, 0, 0]], [[0.0, 0], [0.08, 1], [0.13, 2], [0.8, 1], [0.9, -1]], 0],
	"griffes": [0.75, [[0.0, -2, 0, -6], [0.16, 8, 0, 9], [0.34, 3, 1, -9], [0.5, 11, 0, 11], [0.7, 9, 0, 5], [1.0, 0, 0, 0]], [[0.0, 0], [0.08, 1], [0.15, 2], [0.32, 0], [0.42, 1], [0.48, 2], [0.75, 1], [0.86, -1]], 0],
	"patte": [0.45, [[0.0, -2, 1, -6], [0.22, 8, 0, 8], [0.55, 6, 0, 5], [1.0, 0, 0, 0]], [[0.0, 0], [0.08, 1], [0.18, 2], [0.62, 1], [0.8, -1]], 0],
	"bond": [0.75, [[0.0, -8, -1, -8], [0.22, 2, 13, -13], [0.42, 18, 2, 14], [0.62, 16, 0, 9], [1.0, 0, 0, 0]], [[0.0, 0], [0.3, 1], [0.4, 2], [0.72, 1], [0.84, -1]], 0],
	"pique": [0.9, [[0.0, -6, 8, -10], [0.3, -4, 26, -17], [0.48, 18, 0, 24], [0.62, 14, 4, 10], [1.0, 0, 0, 0]], [[0.0, 0], [0.38, 1], [0.46, 2], [0.68, 1], [0.8, -1]], 0],
	"charge": [0.9, [[0.0, -6, 0, 3], [0.28, -15, 0, 7], [0.42, 24, 1, 13], [0.6, 22, 0, 9], [1.0, 0, 0, 0]], [[0.0, 1], [0.36, 2], [0.7, 1], [0.8, -1]], 0],
	"corne": [0.5, [[0.0, -7, 0, 9], [0.28, 11, 0, 11], [0.42, 11, 3, -8], [1.0, 0, 0, 0]], [[0.0, 2], [0.32, 1], [0.44, 0], [0.7, -1]], 0],
	"cabre": [0.65, [[0.0, -2, 3, -15], [0.35, 2, 6, -20], [0.5, 9, 0, 12], [0.68, 8, 0, 8], [1.0, 0, 0, 0]], [[0.0, 0], [0.42, 1], [0.48, 2], [0.75, 1], [0.86, -1]], 0],
	"queue": [0.85, [[0.0, 0, 0, 0], [0.2, -5, 0, -5], [0.5, 7, 0, 7], [0.75, 3, 0, 0], [1.0, 0, 0, 0]], [[0.0, 1], [0.2, 2], [0.75, 1], [0.88, -1]], 2],
	"tourne": [0.85, [[0.0, 0, 0, 0], [0.4, 5, 3, 0], [0.8, 6, 1, 0], [1.0, 0, 0, 0]], [[0.0, 1], [0.1, 2], [0.85, 1]], 1],
	"fracas": [1.05, [[0.0, 0, 0, -4], [0.24, 0, 9, -8], [0.33, 3, 0, 9], [0.8, 3, 0, 6], [1.0, 0, 0, 0]], [[0.0, 0], [0.25, 1], [0.31, 2], [0.88, 1]], 0],
	"poings": [0.55, [[0.0, -1, 2, -6], [0.2, 5, 0, 7], [0.6, 4, 0, 5], [1.0, 0, 0, 0]], [[0.0, 0], [0.1, 1], [0.18, 2], [0.65, 1], [0.8, -1]], 0],
	"uppercut": [0.55, [[0.0, 0, -1, 9], [0.28, 8, 5, -10], [0.55, 6, 2, -6], [1.0, 0, 0, 0]], [[0.0, 2], [0.18, 1], [0.27, 0], [0.7, 1], [0.84, -1]], 0],
	"pietine": [0.7, [[0.0, 0, 4, -5], [0.18, 2, 0, 5], [0.4, 3, 5, -5], [0.58, 5, 0, 7], [1.0, 0, 0, 0]], [[0.0, 0], [0.16, 2], [0.36, 0], [0.55, 2], [0.8, 1], [0.9, -1]], 0],
	"titube": [0.7, [[0.0, -2, 0, -9], [0.35, 8, 0, 14], [0.55, 9, 0, 7], [0.7, 8, 0, 12], [1.0, 0, 0, 0]], [[0.0, 0], [0.2, 1], [0.34, 2], [0.76, 1], [0.9, -1]], 0],
	"frole": [0.6, [[0.0, -6, 3, -7], [0.35, 14, 4, 9], [0.6, 9, 7, 0], [1.0, 0, 0, 0]], [[0.0, 0], [0.18, 1], [0.3, 2], [0.6, 1], [0.8, -1]], 0],
	"cri": [1.05, [[0.0, -2, 0, -6], [0.2, 2, 1, 5], [0.7, 2, 1, 5], [1.0, 0, 0, 0]], [[0.0, 3], [0.16, 4], [0.27, 5], [0.38, 4], [0.49, 5], [0.6, 4], [0.71, 5], [0.86, 3]], 0],
	"incante": [0.95, [[0.0, 0, 2, -4], [0.3, 0, 5, -7], [0.42, 5, 0, 7], [0.75, 4, 0, 4], [1.0, 0, 0, 0]], [[0.0, 3], [0.2, 0], [0.38, 1], [0.42, 4], [0.58, 5], [0.7, 4], [0.86, -1]], 0],
	"lancer": [0.8, [[0.0, -5, 0, -10], [0.28, -6, 2, -13], [0.4, 8, 0, 11], [0.65, 6, 0, 6], [1.0, 0, 0, 0]], [[0.0, 0], [0.32, 1], [0.4, 2], [0.72, 1], [0.86, -1]], 0],
}

## The plain blows of each family
const FAMILLES: Dictionary = {
	"fauve": ["griffes", "mord", "patte", "bond"], "canin": ["mord", "bond", "morsure"], "petit": ["mord", "bond"],
	"cornu": ["corne", "charge", "corne"], "equide": ["cabre", "corne"], "ours": ["patte", "griffes", "mord", "poings"],
	"dragon": ["mord", "patte", "morsure", "griffes"], "volant": ["frole", "pique", "mord"], "golem": ["poings", "uppercut", "pietine", "poings"],
	"brute": ["poings", "corne", "uppercut", "patte"], "esprit": ["frole", "tourne", "patte"], "mort": ["titube", "patte", "titube", "mord"],
	"demon": ["griffes", "uppercut", "patte", "corne"], "arbre": ["poings", "queue", "pietine"], "machine": ["poings", "tourne", "uppercut"],
	"spectre": ["frole", "griffes", "tourne"], "": ["patte", "mord", "poings"],
}
const FAMILLE: Dictionary = {
	"tigres": "fauve", "tigresblancs": "fauve", "lions": "fauve", "chats": "fauve", "loups": "canin", "loupsspectraux": "canin", "chiens": "canin",
	"renards": "canin", "rats": "petit", "poules": "petit", "lapins": "petit", "beliers": "cornu", "vaches": "cornu", "cerfs": "cornu", "sangliers": "cornu",
	"licornes": "equide", "chevaux": "equide", "mules": "equide", "cavaliers": "equide", "centauresm": "equide", "ours": "ours",
	"dragonsverts": "dragon", "dragonsbleus": "dragon", "dragonsanciens": "dragon", "squelettesdragons": "dragon", "bebesdragons": "canin",
	"dragonsvolants": "volant", "phenix": "volant", "chauvessouris": "volant", "familiers": "volant", "anges": "volant", "arcanges": "volant",
	"golemsdepierre": "golem", "golemsdecristal": "golem", "golemsdefer": "golem", "golemsdacier": "golem", "golemsdor": "golem",
	"gardiensastraux": "golem", "elementauxdeterre": "golem", "elementauxdeterremajeur": "golem", "hommessinges": "golem", "excavateur": "machine",
	"minotaures": "brute", "porcotaures": "brute", "crapautaures": "brute", "elementauxdefeu": "esprit", "elementauxdefeumajeur": "esprit",
	"elementauxdeau": "esprit", "elementauxdeaumajeur": "esprit", "elementauxdair": "esprit", "elementauxdairmajeur": "esprit", "tempetes": "esprit",
	"flammeroles": "esprit", "elementauxdemort": "spectre", "spectres": "spectre", "fantomes": "spectre", "chasseursdames": "spectre",
	"vampires": "demon", "succubes": "demon", "demons": "demon", "demonsmajeurs": "demon", "archdemons": "demon", "demonsroi": "demon", "horreurs": "demon",
	"squelettes": "mort", "zombies": "mort", "treants": "arbre", "dryades": "arbre", "robots": "machine", "automates": "machine",
}


static func est_gens(nom: String) -> bool:
	return GESTES.has(nom)


## The plain blow number `n` of somebody
static func coup(c: VendettaCharacter, n: int) -> String:
	if Panoplies.personne(c):
		var g: int = Panoplies.genres(c)[0]
		var l: Array = PAR_GENRE[g] if g != Panoplies.POING or not Souffles.dossier(c) in ["zombies", "squelettes"] else ["agrippe", "titube", "tete"]   # the dead do not box
		return l[(n + c.id) % l.size()]
	var f: Array = FAMILLES[FAMILLE.get(Souffles.dossier(c), "")]
	return f[(n + c.id) % f.size()]


## Which way the weapon turns in its first cut: 1, -1, 0: it does not
static func sens(nom: String) -> int:
	if not GESTES.has(nom):
		return 0
	var l: Array = GESTES[nom][3]
	for i in range(l.size() - 1):
		if l[i][1] != REPOS and l[i + 1][1] != REPOS and absf(l[i + 1][1] - l[i][1]) > 60.0:
			return signi(int(l[i + 1][1] - l[i][1]))
	return 0


static func duree(nom: String, gens: bool) -> float:
	return GESTES[nom][0] if gens else CORPS[nom][0]


## The values at `k` between two keys, the first left out
static func cles(l: Array, k: float) -> Array:
	var i: int = 0
	while i < l.size() - 2 and l[i + 1][0] <= k:
		i += 1
	var a: Array = l[i]
	var b: Array = l[i + 1]
	var t: float = smoothstep(0.0, 1.0, clampf((k - a[0]) / maxf(0.001, b[0] - a[0]), 0.0, 1.0))
	var v: Array = []
	for j in range(1, a.size()):
		v.append(lerpf(a[j], b[j], t) if a[j] != REPOS and b[j] != REPOS else REPOS)
	if a.size() == 7 and v[0] == REPOS:   # towards or from the angle it is carried at: whoever draws knows it
		v[0] = [a[1], b[1], t]
	return v


static func pose(nom: String, k: float) -> int:
	var p: int = -1
	for e: Array in CORPS[nom][2]:
		if k >= e[0]:
			p = e[1]
	return p
