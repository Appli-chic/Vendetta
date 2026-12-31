class_name Tenues
extends RefCounted
## The ready-made heroes of each race ("Fixée"): a sheet with their whole outfit, in
## Persos/<folder>, and the weapon they hold until their player equips one

const PERSONNAGES: Dictionary = {   # folder/file -> [French name, English name, what they hold]
	"humainsm/paladin.png": ["Paladin", "Paladin", ["Apparences/Objets/Armes/Glaive blanc.png", "Apparences/Objets/Armes/Ecu imperial.png"]],
	"humainsm/chevalier noir.png": ["Chevalier noir", "Black knight", ["Apparences/Objets/Armes/Epee a 2 mains sertie.png"]],
	"humainsm/roi.png": ["Roi", "King", ["Apparences/Objets/Armes/Egaliseur.png"]],
	"humainsm/archimage.png": ["Archimage", "Archmage", ["Apparences/Objets/Armes/Baton runique.png"]],
	"humainsm/necromancien.png": ["Nécromancien", "Necromancer", ["Persos/Armes/Faux.png"]],
	"humainsm/ronin.png": ["Rônin", "Ronin", ["Persos/Armes/Katana.png"]],
	"humainsm/assassin.png": ["Assassin", "Assassin", ["Apparences/Objets/Armes/Poignard mortel.png", "Apparences/Objets/Armes/Dague.png"]],
	"humainsm/rodeur.png": ["Rôdeur", "Ranger", ["Apparences/Objets/Armes/Arc long.png"]],
	"humainsm/pirate.png": ["Pirate", "Pirate", ["Apparences/Objets/Armes/Sabre.png"]],
	"humainsm/barbare.png": ["Barbare", "Barbarian", ["Apparences/Objets/Armes/Hache.png"]],
	"humainsm/barde.png": ["Barde", "Bard", ["Persos/Armes/Luth.png"]],
	"humainsm/chasseur de demons.png": ["Chasseur de démons", "Demon hunter", ["Apparences/Objets/Armes/Arbalete a repetition.png"]],
	"humainsf/valkyrie.png": ["Valkyrie", "Valkyrie", ["Apparences/Objets/Armes/Lance nacree.png"]],
	"humainsf/paladine.png": ["Paladine", "Paladin", ["Apparences/Objets/Armes/Glaive blanc.png", "Apparences/Objets/Armes/Ecu.png"]],
	"humainsf/sorciere.png": ["Sorcière", "Witch", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"humainsf/pretresse.png": ["Prêtresse", "Priestess", ["Apparences/Objets/Armes/Baton de mage.png"]],
	"humainsf/reine.png": ["Reine", "Queen", ["Persos/Armes/Sceptre.png"]],
	"humainsf/mousquetaire.png": ["Mousquetaire", "Musketeer", ["Apparences/Objets/Armes/Epee.png", "Apparences/Objets/Armes/Dague.png"]],
	"humainsf/samourai.png": ["Samouraï", "Samurai", ["Persos/Armes/Katana.png"]],
	"humainsf/voleuse.png": ["Voleuse", "Thief", ["Apparences/Objets/Armes/Dague.png", "Apparences/Objets/Armes/Couteau.png"]],
	"humainsf/archere.png": ["Archère", "Archer", ["Apparences/Objets/Armes/Arc composite.png"]],
	"humainsf/dame noire.png": ["Dame noire", "Dark lady", ["Apparences/Objets/Armes/Epee runique.png"]],
	"humainsf/danseuse des lames.png": ["Danseuse des lames", "Blade dancer", ["Apparences/Objets/Armes/Sabre.png", "Apparences/Objets/Armes/Sabre.png"]],
	"humainsf/pyromancienne.png": ["Pyromancienne", "Pyromancer", ["Persos/Armes/Orbe de feu.png"]],
	"elfesm/prince elfe.png": ["Prince elfe", "Elven prince", ["Apparences/Objets/Armes/Lame astrale.png"]],
	"elfesm/archer royal.png": ["Archer royal", "Royal archer", ["Apparences/Objets/Armes/Arc elfique.png"]],
	"elfesm/druide.png": ["Druide", "Druid", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"elfesm/mage lunaire.png": ["Mage lunaire", "Moon mage", ["Apparences/Objets/Armes/Baton runique.png"]],
	"elfesm/elfe noir.png": ["Elfe noir", "Dark elf", ["Apparences/Objets/Armes/Poignard mortel.png", "Apparences/Objets/Armes/Poignard mortel.png"]],
	"elfesm/danselame.png": ["Danselame", "Bladedancer", ["Persos/Armes/Katana.png", "Persos/Armes/Katana.png"]],
	"elfesm/sentinelle.png": ["Sentinelle", "Sentinel", ["Apparences/Objets/Armes/Hallebarde.png", "Apparences/Objets/Armes/Grand bouclier.png"]],
	"elfesm/rodeur des brumes.png": ["Rôdeur des brumes", "Mist ranger", ["Apparences/Objets/Armes/Arc renforce.png"]],
	"elfesm/erudit.png": ["Érudit", "Scholar", ["Persos/Armes/Grimoire.png"]],
	"elfesm/voyageur.png": ["Voyageur", "Traveller", ["Apparences/Objets/Armes/Baton.png"]],
	"elfesf/reine des bois.png": ["Reine des bois", "Queen of the woods", ["Persos/Armes/Sceptre.png"]],
	"elfesf/archere sylvestre.png": ["Archère sylvestre", "Wood archer", ["Apparences/Objets/Armes/Arc elfique.png"]],
	"elfesf/druidesse.png": ["Druidesse", "Druidess", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"elfesf/pretresse lunaire.png": ["Prêtresse lunaire", "Moon priestess", ["Apparences/Objets/Armes/Baton de mage.png"]],
	"elfesf/elfe noire.png": ["Elfe noire", "Dark elf", ["Apparences/Objets/Armes/Epee runique.png"]],
	"elfesf/danselame.png": ["Danselame", "Bladedancer", ["Persos/Armes/Katana.png", "Persos/Armes/Katana.png"]],
	"elfesf/garde argentee.png": ["Garde argentée", "Silver guard", ["Apparences/Objets/Armes/Lance nacree.png", "Apparences/Objets/Armes/Grand bouclier.png"]],
	"elfesf/enchanteresse.png": ["Enchanteresse", "Enchantress", ["Apparences/Objets/Armes/Baguette enchantee.png"]],
	"elfesf/eclaireuse.png": ["Éclaireuse", "Scout", ["Apparences/Objets/Armes/Dague.png", "Apparences/Objets/Armes/Couteau.png"]],
	"elfesf/givresorciere.png": ["Givresorcière", "Frost witch", ["Persos/Armes/Orbe de givre.png"]],
	"nainsm/roi sous la montagne.png": ["Roi sous la montagne", "King under the mountain", ["Apparences/Objets/Armes/Marteau de guerre.png"]],
	"nainsm/garde de fer.png": ["Garde de fer", "Iron guard", ["Apparences/Objets/Armes/Hache d armes.png", "Apparences/Objets/Armes/Ecu.png"]],
	"nainsm/berserker.png": ["Berserker", "Berserker", ["Apparences/Objets/Armes/Hache de bataille.png"]],
	"nainsm/forgeron.png": ["Forgeron", "Blacksmith", ["Apparences/Objets/Armes/Maillet de forgeron.png"]],
	"nainsm/mineur.png": ["Mineur", "Miner", ["Apparences/Objets/Armes/Pioche.png"]],
	"nainsm/runiste.png": ["Runiste", "Runesmith", ["Apparences/Objets/Armes/Baton runique.png"]],
	"nainsm/arquebusier.png": ["Arquebusier", "Gunner", ["Apparences/Objets/Armes/Arquebuse.png"]],
	"nainsm/viking.png": ["Viking", "Viking", ["Apparences/Objets/Armes/Hache.png", "Apparences/Objets/Armes/Bouclier.png"]],
	"nainsf/reine naine.png": ["Reine naine", "Dwarf queen", ["Persos/Armes/Sceptre.png"]],
	"nainsf/guerriere au bouclier.png": ["Guerrière au bouclier", "Shieldmaiden", ["Apparences/Objets/Armes/Epee.png", "Apparences/Objets/Armes/Bouclier renforce.png"]],
	"nainsf/forgeronne.png": ["Forgeronne", "Blacksmith", ["Apparences/Objets/Armes/Marteau de guerre.png"]],
	"nainsf/runiste.png": ["Runiste", "Runesmith", ["Apparences/Objets/Armes/Baton runique.png"]],
	"nainsf/berserkere.png": ["Berserkère", "Berserker", ["Apparences/Objets/Armes/Hache de bataille.png"]],
	"nainsf/arbaletriere.png": ["Arbalétrière", "Crossbow woman", ["Apparences/Objets/Armes/Arbalete lourde.png"]],
	"nainsf/brasseuse.png": ["Brasseuse", "Brewer", ["Apparences/Objets/Armes/Masse.png"]],
	"nainsf/exploratrice.png": ["Exploratrice", "Explorer", ["Apparences/Objets/Armes/Pioche.png"]],
	"colossesm/gladiateur.png": ["Gladiateur", "Gladiator", ["Apparences/Objets/Armes/Trident.png", "Apparences/Objets/Armes/Bouclier.png"]],
	"colossesm/seigneur de guerre.png": ["Seigneur de guerre", "Warlord", ["Apparences/Objets/Armes/Broyeuse.png"]],
	"colossesm/barbare du nord.png": ["Barbare du nord", "Northern barbarian", ["Apparences/Objets/Armes/Hache de bataille.png"]],
	"colossesm/garde royal.png": ["Garde royal", "Royal guard", ["Apparences/Objets/Armes/Hallebarde.png", "Apparences/Objets/Armes/Grand bouclier.png"]],
	"colossesm/chaman.png": ["Chaman", "Shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"colossesm/briseur de siege.png": ["Briseur de siège", "Siege breaker", ["Apparences/Objets/Armes/Masse de pierre.png"]],
	"colossesm/moine de pierre.png": ["Moine de pierre", "Stone monk", ["Apparences/Objets/Armes/Baton.png"]],
	"colossesm/titan dore.png": ["Titan doré", "Golden titan", ["Apparences/Objets/Armes/Epee a 2 mains sertie.png"]],
	"colossesf/amazone.png": ["Amazone", "Amazon", ["Apparences/Objets/Armes/Lance nacree.png", "Apparences/Objets/Armes/Bouclier.png"]],
	"colossesf/guerriere du nord.png": ["Guerrière du nord", "Northern warrior", ["Apparences/Objets/Armes/Hache de bataille.png"]],
	"colossesf/gardienne.png": ["Gardienne", "Warden", ["Apparences/Objets/Armes/Masse.png", "Apparences/Objets/Armes/Ecu imperial.png"]],
	"colossesf/gladiatrice.png": ["Gladiatrice", "Gladiator", ["Apparences/Objets/Armes/Sabre.png", "Apparences/Objets/Armes/Sabre.png"]],
	"colossesf/chamane.png": ["Chamane", "Shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"colossesf/imperatrice.png": ["Impératrice", "Empress", ["Persos/Armes/Sceptre.png"]],
	"colossesf/forgeronne.png": ["Forgeronne", "Blacksmith", ["Apparences/Objets/Armes/Maillet de forgeron.png"]],
	"colossesf/ravageuse.png": ["Ravageuse", "Ravager", ["Apparences/Objets/Armes/Broyeuse.png"]],
	"felinsm/ninja.png": ["Ninja", "Ninja", ["Persos/Armes/Katana.png", "Apparences/Objets/Armes/Dague.png"]],
	"felinsm/samourai tigre.png": ["Samouraï tigre", "Tiger samurai", ["Persos/Armes/Katana.png"]],
	"felinsm/corsaire.png": ["Corsaire", "Corsair", ["Apparences/Objets/Armes/Sabre.png"]],
	"felinsm/prince du desert.png": ["Prince du désert", "Desert prince", ["Apparences/Objets/Armes/Sabre.png"]],
	"felinsm/moine.png": ["Moine", "Monk", ["Apparences/Objets/Armes/Baton.png"]],
	"felinsm/chasseur.png": ["Chasseur", "Hunter", ["Apparences/Objets/Armes/Arc long.png"]],
	"felinsm/roi lion.png": ["Roi lion", "Lion king", ["Apparences/Objets/Armes/Egaliseur.png"]],
	"felinsm/mage des sables.png": ["Mage des sables", "Sand mage", ["Persos/Armes/Orbe de feu.png"]],
	"felinsf/kunoichi.png": ["Kunoichi", "Kunoichi", ["Apparences/Objets/Armes/Dague.png", "Apparences/Objets/Armes/Dague.png"]],
	"felinsf/danseuse du desert.png": ["Danseuse du désert", "Desert dancer", ["Persos/Armes/Eventail.png", "Persos/Armes/Eventail.png"]],
	"felinsf/chasseresse.png": ["Chasseresse", "Huntress", ["Apparences/Objets/Armes/Arc composite.png"]],
	"felinsf/dame de jade.png": ["Dame de jade", "Jade lady", ["Persos/Armes/Eventail.png"]],
	"felinsf/capitaine.png": ["Capitaine", "Captain", ["Apparences/Objets/Armes/Sabre.png"]],
	"felinsf/garde panthere.png": ["Garde panthère", "Panther guard", ["Apparences/Objets/Armes/Hallebarde.png"]],
	"felinsf/magicienne.png": ["Magicienne", "Magician", ["Apparences/Objets/Armes/Baton de mage.png"]],
	"felinsf/cambrioleuse.png": ["Cambrioleuse", "Cat burglar", ["Apparences/Objets/Armes/Couteau.png", "Apparences/Objets/Armes/Couteau.png"]],
	"garousm/alpha.png": ["Alpha", "Alpha", ["Apparences/Objets/Armes/Epee a 2 mains.png"]],
	"garousm/loup blanc.png": ["Loup blanc", "White wolf", ["Apparences/Objets/Armes/Epee de glace.png"]],
	"garousm/ronin loup.png": ["Rônin loup", "Wolf ronin", ["Persos/Armes/Katana.png"]],
	"garousm/chaman lune.png": ["Chaman lune", "Moon shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"garousm/loup de guerre.png": ["Loup de guerre", "War wolf", ["Apparences/Objets/Armes/Hache d armes.png", "Apparences/Objets/Armes/Ecu imperial.png"]],
	"garousm/chasseur sauvage.png": ["Chasseur sauvage", "Wild hunter", ["Apparences/Objets/Armes/Arc long.png"]],
	"garousm/loup noir.png": ["Loup noir", "Black wolf", ["Persos/Armes/Faux.png"]],
	"garousm/sauvage.png": ["Sauvage", "Savage", ["Apparences/Objets/Armes/Gourdin cloute.png"]],
	"garousf/louve alpha.png": ["Louve alpha", "Alpha she-wolf", ["Apparences/Objets/Armes/Epee.png", "Apparences/Objets/Armes/Ecu.png"]],
	"garousf/renarde.png": ["Renarde", "Vixen", ["Persos/Armes/Eventail.png"]],
	"garousf/louve des neiges.png": ["Louve des neiges", "Snow she-wolf", ["Persos/Armes/Orbe de givre.png"]],
	"garousf/chasseresse.png": ["Chasseresse", "Huntress", ["Apparences/Objets/Armes/Arc composite.png"]],
	"garousf/renarde noire.png": ["Renarde noire", "Black vixen", ["Apparences/Objets/Armes/Baguette enchantee.png"]],
	"garousf/louve sanguinaire.png": ["Louve sanguinaire", "Blood she-wolf", ["Apparences/Objets/Armes/Hache de bataille.png"]],
	"garousf/chamane.png": ["Chamane", "Shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"garousf/voyageuse.png": ["Voyageuse", "Wanderer", ["Apparences/Objets/Armes/Dague.png", "Apparences/Objets/Armes/Dague.png"]],
	"kobolds/chef de meute.png": ["Chef de meute", "Pack leader", ["Apparences/Objets/Armes/Epee.png", "Apparences/Objets/Armes/Bouclier.png"]],
	"kobolds/chevalier.png": ["Chevalier", "Knight", ["Apparences/Objets/Armes/Pique.png", "Apparences/Objets/Armes/Ecu.png"]],
	"kobolds/ombre-lame.png": ["Ombre-lame", "Shadowblade", ["Apparences/Objets/Armes/Poignard mortel.png", "Apparences/Objets/Armes/Poignard mortel.png"]],
	"kobolds/mage bleu.png": ["Mage bleu", "Blue mage", ["Apparences/Objets/Armes/Baton de mage.png"]],
	"kobolds/trappeur.png": ["Trappeur", "Trapper", ["Apparences/Objets/Armes/Arc court.png"]],
	"kobolds/renard ruse.png": ["Renard rusé", "Sly fox", ["Apparences/Objets/Armes/Epee.png"]],
	"kobolds/chaman os.png": ["Chaman aux os", "Bone shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"kobolds/pillard.png": ["Pillard", "Raider", ["Apparences/Objets/Armes/Fleau d armes.png", "Apparences/Objets/Armes/Petit bouclier.png"]],
	"drakes/chevalier dragon.png": ["Chevalier dragon", "Dragon knight", ["Apparences/Objets/Armes/Lance nacree.png", "Apparences/Objets/Armes/Ecu imperial.png"]],
	"drakes/seigneur dore.png": ["Seigneur doré", "Golden lord", ["Apparences/Objets/Armes/Epee a 2 mains sertie.png"]],
	"drakes/sorcier de braise.png": ["Sorcier de braise", "Ember sorcerer", ["Persos/Armes/Orbe de feu.png"]],
	"drakes/ronin ecaille.png": ["Rônin écaillé", "Scaled ronin", ["Persos/Armes/Katana.png"]],
	"drakes/gardien azur.png": ["Gardien azur", "Azure guardian", ["Apparences/Objets/Armes/Hallebarde.png"]],
	"drakes/chaman des marais.png": ["Chaman des marais", "Swamp shaman", ["Apparences/Objets/Armes/Baton de sorcier.png"]],
	"drakes/drake noir.png": ["Drake noir", "Black drake", ["Persos/Armes/Flamberge.png"]],
	"drakes/moine blanc.png": ["Moine blanc", "White monk", ["Apparences/Objets/Armes/Baton.png"]],
	"ombres/mage noir.png": ["Mage noir", "Black mage", ["Apparences/Objets/Armes/Baton de mage.png"]],
	"ombres/faucheur.png": ["Faucheur", "Reaper", ["Persos/Armes/Faux.png"]],
	"ombres/chevalier maudit.png": ["Chevalier maudit", "Cursed knight", ["Apparences/Objets/Armes/Epee runique.png"]],
	"ombres/pretre du vide.png": ["Prêtre du vide", "Void priest", ["Persos/Armes/Orbe sombre.png"]],
	"ombres/spectre rouge.png": ["Spectre rouge", "Red wraith", ["Persos/Armes/Orbe de feu.png"]],
	"ombres/roi maudit.png": ["Roi maudit", "Cursed king", ["Apparences/Objets/Armes/Epee a 2 mains.png"]],
	"ombres/ombre-lame.png": ["Ombre-lame", "Shadowblade", ["Apparences/Objets/Armes/Poignard mortel.png", "Apparences/Objets/Armes/Poignard mortel.png"]],
	"ombres/archiviste.png": ["Archiviste", "Archivist", ["Persos/Armes/Grimoire.png"]],
	"fees/reine des fees.png": ["Reine des fées", "Fairy queen", ["Persos/Armes/Sceptre.png"]],
	"fees/fee des glaces.png": ["Fée des glaces", "Ice fairy", ["Persos/Armes/Orbe de givre.png"]],
	"fees/fee des fleurs.png": ["Fée des fleurs", "Flower fairy", ["Apparences/Objets/Armes/Baguette enchantee.png"]],
	"fees/fee sylvestre.png": ["Fée sylvestre", "Wood fairy", ["Apparences/Objets/Armes/Arc court.png"]],
	"fees/fee de feu.png": ["Fée de feu", "Fire fairy", ["Persos/Armes/Orbe de feu.png"]],
	"fees/fee de la nuit.png": ["Fée de la nuit", "Night fairy", ["Apparences/Objets/Armes/Baguette enchantee.png"]],
	"fees/fee guerriere.png": ["Fée guerrière", "Warrior fairy", ["Apparences/Objets/Armes/Epee.png"]],
	"fees/fee noire.png": ["Fée noire", "Dark fairy", ["Apparences/Objets/Armes/DagueDeCristal.png"]],
}


## The name shown for a sheet: its file name when it is not one of them
static func nom(dossier: String, fichier: String) -> String:
	var p: Array = PERSONNAGES.get(_cle(dossier, fichier), [])
	return fichier.get_basename() if p.is_empty() else str(p[1 if GameDB.lang_idx == 1 else 0])


## The sheets of what they hold: the weapon, then the shield or the second blade
static func armes(dossier: String, fichier: String) -> Array:
	var p: Array = PERSONNAGES.get(_cle(dossier, fichier), [])
	return [] if p.is_empty() else p[2]


static func est_bouclier(feuille: String) -> bool:
	var f: String = feuille.get_file().to_lower()
	return f.contains("bouclier") or f.contains("ecu")


## The sheet of a hero saved when the files had other names: always the same one of
## those that are left
static func moderne(fichier: String, fichiers: Array[String]) -> String:
	if fichiers.is_empty() or fichier == "" or fichier in fichiers:
		return fichier
	return fichiers[fichier.hash() % fichiers.size()]


static func _cle(dossier: String, fichier: String) -> String:
	return dossier.replace("\\", "/").trim_suffix("/").get_file().to_lower() + "/" + fichier.to_lower()
