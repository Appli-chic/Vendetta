class_name FenetreNation
extends RefCounted
## The page "Nation" of the castle window (Strategie): what the player's nation
## wants, how it gets on with the others, and what it asks its emperor.

const Y_CONSEIL: float = 84.0
const Y_NATIONS: float = 178.0
const LIGNE: float = 26.0
const LIGNES_MAX: int = 7
const OUI := Rect2(150.0, 134.0, 74.0, 22.0)
const NON := Rect2(228.0, 134.0, 74.0, 22.0)

const BUTS: Dictionary = {
	"developper": ["Se développer", "Growing"], "armer": ["S'armer", "Arming"], "defendre": ["Se défendre", "Defending itself"],
	"attaquer": ["En expédition", "At war abroad"], "commercer": ["Commercer", "Trading"],
}
const CARACTERES: Dictionary = {
	"conquerante": ["conquérante", "conquering"], "pillarde": ["pillarde", "plundering"], "prudente": ["prudente", "careful"],
	"marchande": ["marchande", "trading"], "batisseuse": ["bâtisseuse", "building"],
}

static var _forces: Dictionary = {}   # fief -> strength, counted once a second
static var _forces_a: int = -1


static func possible(S: GameSimulation, p: VendettaCharacter) -> bool:
	return p.in_own_castle and Strategie.niveau(S, S.fiefs[p.fief_id]) > 0 and not S.fiefs[p.fief_id].cerveau.is_empty()


## Something to answer: only the emperor can
static func question(S: GameSimulation, p: VendettaCharacter) -> bool:
	var f: Fief = S.fiefs[p.fief_id]
	return f.emperor_id == p.id and (int(f.cerveau.get("prop", -1)) >= 0 or int(f.cerveau.get("dem", -1)) >= 0)


static func clic(F: VendettaWindows, lp: Vector2, p: VendettaCharacter) -> void:
	if question(F.sim, p) and (OUI.has_point(lp) or NON.has_point(lp)):
		F.sim.cmd_perso_conseil(p.id, OUI.has_point(lp))


static func survol(F: VendettaWindows, lp: Vector2, p: VendettaCharacter) -> void:
	if question(F.sim, p) and (OUI.has_point(lp) or NON.has_point(lp)):
		F._bld_hover_part = "oui" if OUI.has_point(lp) else "non"


static func _force(S: GameSimulation, i: int) -> float:
	@warning_ignore("integer_division")
	var t: int = S.duree_partie / maxi(1, S.speed_hz)
	if t != _forces_a:
		_forces_a = t
		_forces.clear()
	if not _forces.has(i):
		_forces[i] = Raids.force(Strategie._gens(S, S.fiefs[i]))
	return _forces[i]


## [text, colour]
static func relation(S: GameSimulation, f: Fief, x: Fief) -> Array:
	var en: bool = GameDB.lang_idx == 1
	if x.team_id == f.team_id:
		return ["Ally" if en else "Alliée", Color(0.62, 0.86, 0.46)]
	if not EvenementsMonde._debout(S, x.id):
		return ["Fallen" if en else "Déchue", ThemeFactory.COL_TEXT_DIM]
	if int(x.cerveau.get("cible", -1)) == f.id and int(x.cerveau["ph"]) in [1, 2]:
		return ["Attacks you" if en else "Vous attaque", Color(0.96, 0.36, 0.28)]
	if int(f.cerveau.get("cible", -1)) == x.id:
		return ["Your target" if en else "Votre cible", Color(0.96, 0.62, 0.28)]
	if Strategie.treve(S, f.id, x.id):
		@warning_ignore("integer_division")
		var s: int = (int(f.cerveau["tr"][str(x.id)]) - S.duree_partie) / maxi(1, S.speed_hz)
		@warning_ignore("integer_division")
		return [("Truce %d:%02d" if en else "Trêve %d:%02d") % [s / 60, s % 60], Color(0.55, 0.76, 0.96)]
	var r: float = maxf(Strategie.rancune(f, x.id), Strategie.rancune(x, f.id))
	if r > 1.0:
		return ["Hatred" if en else "Haine", Color(0.96, 0.42, 0.32)]
	if r > 0.3:
		return ["Tension" if en else "Tensions", Color(0.94, 0.72, 0.36)]
	return ["Rival" if en else "Rivale", ThemeFactory.COL_TEXT]


static func dessiner(F: VendettaWindows, ci: CanvasItem, font: Font, wp: Vector2, p: VendettaCharacter) -> void:
	var S: GameSimulation = F.sim
	var L: int = 1 if GameDB.lang_idx == 1 else 0
	var f: Fief = S.fiefs[p.fief_id]
	var c: Dictionary = f.cerveau
	F._texte_ombre(ci, font, wp + Vector2(12.0, 56.0), "%s : %s" % [["But", "Aim"][L], BUTS.get(c["but"], ["", ""])[L]], HORIZONTAL_ALIGNMENT_LEFT, 296.0, 13, Color(1.0, 0.94, 0.74))
	F._texte_ombre(ci, font, wp + Vector2(12.0, 72.0), (["Nation %s", "A %s nation"][L]) % CARACTERES.get(c["car"], ["", ""])[L], HORIZONTAL_ALIGNMENT_LEFT, 296.0, 10, ThemeFactory.COL_TEXT_DIM)
	var r := Rect2(wp + Vector2(10.0, Y_CONSEIL), Vector2(300.0, 78.0))
	var demande: bool = question(S, p)
	F._boite(ci, r, Color(0.06, 0.07, 0.11, 0.78), ThemeFactory.COL_GOLD if demande else Color(ThemeFactory.COL_GOLD_DIM, 0.40), 5)
	F._texte_ombre(ci, font, r.position + Vector2(10.0, 18.0), ["Conseil", "Council"][L], HORIZONTAL_ALIGNMENT_LEFT, 280.0, 11, ThemeFactory.COL_GOLD)
	var t: String = ""
	if demande:
		if int(c["dem"]) >= 0:
			t = ["%s vous demande une trêve", "%s asks you for a truce"][L] % Raids.nom(S, S.fiefs[int(c["dem"])])
		else:
			t = ([["Piller %s ?", "Plunder %s?"], ["Prendre le château de %s ?", "Take the castle of %s?"]][int(c["pg"])][L]) % Raids.nom(S, S.fiefs[int(c["prop"])])
		F._bouton(ci, font, Rect2(wp + OUI.position, OUI.size), ["Accepter", "Accept"][L], true, F._bld_hover_part == "oui")
		F._bouton(ci, font, Rect2(wp + NON.position, NON.size), ["Refuser", "Refuse"][L], true, F._bld_hover_part == "non")
	elif Strategie.en_guerre(f):
		t = [["Rassemblement contre %s", "Gathering against %s"], ["En marche vers %s", "Marching on %s"], ["À l'assaut de %s", "Assaulting %s"], ["Retour de chez %s", "Back from %s"]][int(c["ph"])][L] % Raids.nom(S, S.fiefs[int(c["cible"])])
		F._texte_ombre(ci, font, r.position + Vector2(10.0, 56.0), ["%d soldats sur %d", "%d soldiers of %d"][L] % [c["mem"].size(), int(c["eff"])], HORIZONTAL_ALIGNMENT_LEFT, 280.0, 10, ThemeFactory.COL_TEXT_DIM)
	elif Strategie.empereur_humain(S, f):
		t = ["Rien à décider pour l'instant", "Nothing to decide for now"][L]
	else:
		t = ["L'empereur décide des guerres et des trêves", "The emperor decides on wars and truces"][L]
	F._texte_ombre(ci, font, r.position + Vector2(10.0, 38.0), t, HORIZONTAL_ALIGNMENT_LEFT, 282.0, 12, ThemeFactory.COL_TEXT)
	F._texte_ombre(ci, font, wp + Vector2(12.0, Y_NATIONS), ["Les autres nations", "The other nations"][L], HORIZONTAL_ALIGNMENT_LEFT, 296.0, 11, Color(1.0, 0.94, 0.74))
	var autres: Array = S.fiefs.filter(func(x: Fief) -> bool: return not x.repaire and x.id != f.id)
	# those that matter most first
	autres.sort_custom(func(a: Fief, b: Fief) -> bool:
		var ra: float = Strategie.rancune(f, a.id) + Strategie.rancune(a, f.id)
		var rb: float = Strategie.rancune(f, b.id) + Strategie.rancune(b, f.id)
		return a.id < b.id if ra == rb else ra > rb)
	var moi: float = maxf(1.0, _force(S, f.id))
	for k in range(mini(autres.size(), LIGNES_MAX)):
		var x: Fief = autres[k]
		var o: Vector2 = wp + Vector2(10.0, Y_NATIONS + 8.0 + k * LIGNE)
		F._boite(ci, Rect2(o, Vector2(300.0, LIGNE - 3.0)), Color(0.06, 0.07, 0.11, 0.78), Color(ThemeFactory.COL_GOLD_DIM, 0.30), 4)
		F._texte_ombre(ci, font, o + Vector2(8.0, 15.0), Raids.nom(S, x), HORIZONTAL_ALIGNMENT_LEFT, 110.0, 11, ThemeFactory.COL_TEXT)
		var q: float = _force(S, x.id) / moi
		F._texte_ombre(ci, font, o + Vector2(122.0, 15.0), ["Plus forte", "Stronger"][L] if q > 1.2 else ["Plus faible", "Weaker"][L] if q < 0.8 else ["Force égale", "As strong"][L], HORIZONTAL_ALIGNMENT_LEFT, 80.0, 10, ThemeFactory.COL_TEXT_DIM)
		var rel: Array = relation(S, f, x)
		F._texte_ombre(ci, font, o + Vector2(200.0, 15.0), rel[0], HORIZONTAL_ALIGNMENT_RIGHT, 92.0, 11, rel[1])
