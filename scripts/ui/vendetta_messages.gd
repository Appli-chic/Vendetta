class_name VendettaMessages
extends RefCounted
## Port of ClsJeuMessages.cls (+ the ClsIntMessage text drawing it uses).
##
## - actualiser_messages(): Actualiser_Messages, run once per game tick from
##   Interface.ActualiserLent; diffs the player against a snapshot taken when
##   the player number changes and queues "- Vous avez gagné ..." lines.
## Not as in VB, where white lines floated over the map for a few seconds: a
## small console over the status bars keeps the last HISTORIQUE messages.
## - dessiner(): the console; "#" or a line break splits a message, a leading
##   "&" / "$" makes it red / blue. Jeu's chrono stays pinned at its top.
## - molette(), presser(), glisser(): scrolling. New messages keep the console
##   at its end, unless the player is reading older ones.

const CARACTERE_RETOUR_LIGNE: String = "#"
const INTERLIGNE_Y: float = 16.0

# ---- The console
const HISTORIQUE: int = 200            # messages
const LARGEUR: float = 330.0
const LIGNES: int = 7                  # in sight
const TAILLE: int = 10
const INTERLIGNE: float = 13.0
const MARGE: float = 6.0
const BARRE: float = 5.0               # width of the scroll bar
const PAS_MOLETTE: int = 2
const COL_FOND := Color(0.04, 0.05, 0.08)
const COL_NORMAL := Color(0.86, 0.87, 0.85)
const COL_NIVEAU := Color(0.98, 0.83, 0.42)
const COL_ALERTE := Color(1.0, 0.45, 0.40)
const COL_CHAT := Color(1.0, 1.0, 1.0)
const COL_NOM := Color(0.45, 0.90, 0.62)
const HAUTEUR_SAISIE: float = 19.0
const COL_BLEU := Color(0.55, 0.75, 1.0)

var sim: GameSimulation
var messages: Array[String] = []

var _lignes: Array = []                # [text, colour, name of who speaks], the messages cut to the width
var _nombre: Array[int] = []           # lines of each message
var _coupes: int = 0                   # messages already cut
var _recul: int = 0                    # lines scrolled up from the end
var _prise: float = -1.0               # the scroll bar is held: where, from its top

# Messages.ini [Messages]
var afficher: bool = true
var afficher_conseil: bool = true
var afficher_vie: bool = true
var afficher_bestiaire: bool = true
var afficher_argent: bool = true
var afficher_ressources: bool = true
var afficher_objets: bool = true
var afficher_soldats: bool = true
var afficher_experience: bool = true
var afficher_empereur: bool = true

# Snapshot of the followed player
var _numero: int = -1
var _vivant: bool = false
var _argent: float = 0.0
var _ressources: Array[float] = []
var _objets: Array[int] = []
var _bestiaire: Array[int] = []
var _soldats: int = 0
var _max_vie: int = 0
var _max_energie: int = 0
var _max_magie: int = 0
var _max_moral: int = 0
var _max_attaque: int = 0
var _max_defense: int = 0
var _niv_speciales: Array[int] = []
var _niv_ressources: Array[int] = []
var _niv_services: Array[int] = []
var _niv_objets: Array[int] = []
var _empereur: int = -1


func _init() -> void:
	afficher = _option("Afficher", true)
	afficher_conseil = _option("AfficherConseil", true)
	afficher_vie = _option("AfficherVie", true)
	afficher_bestiaire = _option("AfficherBestiaire", true)
	afficher_argent = _option("AfficherArgent", true)
	afficher_ressources = _option("AfficherRessources", true)
	afficher_objets = _option("AfficherObjets", true)
	afficher_soldats = _option("AfficherSoldats", true)
	afficher_experience = _option("AfficherExperience", true)
	afficher_empereur = _option("AfficherEmpereur", true)


static func _ini(cle: String, defaut: String) -> String:
	return str(GameDB.messages_strings.get(cle, defaut))


## Messages.ini flag (the options window values are laid over the file)
func _option(nom: String, defaut: bool) -> bool:
	return float(_ini(nom.to_lower(), "1" if defaut else "0")) != 0.0


## VB colour literal (&HBBGGRR) to Color
static func _couleur_vb(s: String) -> Color:
	var t: String = s.strip_edges().to_upper()
	var n: int = t.substr(2).hex_to_int() if t.begins_with("&H") else int(t)
	return Color8(n & 0xFF, (n >> 8) & 0xFF, (n >> 16) & 0xFF)


func _chrono_actif() -> bool:
	return sim != null and sim.chrono_label != "" and sim.chrono > 0


## Ajouter_Message
func add_message(message: String) -> void:
	if message == "" or not (afficher or BullesParole.est_chat(message)):
		return   # the options hide the messages, not what the players write
	messages.append(message)
	if messages.size() > HISTORIQUE:
		messages.remove_at(0)
		if _coupes > 0:
			_coupes -= 1
			_lignes = _lignes.slice(_nombre.pop_front())


## Effacer
func clear() -> void:
	messages.clear()
	_lignes.clear()
	_nombre.clear()
	_coupes = 0
	_recul = 0


## Afficher_Conseil: one random tip of Info_Conseils.txt (first line = prefix,
## "#" lines are comments, a line starting with PrefixeConseil opens a tip,
## other lines continue it)
func show_tip() -> void:
	if not afficher_conseil:
		return
	var chemin: String = GameDB.DONNEES_DIR + GameDB.lang_dir + _ini("fichierconseil", "Info_Conseils.txt")
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		return
	var lignes: PackedStringArray = f.get_as_text().split("\n")
	if lignes.is_empty():
		return
	var prefixe: String = lignes[0].trim_suffix("\r")
	var prefixe_conseil: String = _ini("prefixeconseil", "-")
	var conseils: Array[String] = []
	for k in range(1, lignes.size()):
		var temp: String = lignes[k].trim_suffix("\r")
		if temp.left(1) != "#" and temp.length() > 0:
			if temp.left(1) == prefixe_conseil:
				conseils.append(temp)
			elif not conseils.is_empty():
				conseils[conseils.size() - 1] += " " + temp   # the console cuts the lines itself
	if conseils.is_empty():
		return
	# Temp = Rnd * (i - 1): Conseils(Val(Temp)) rounds the index
	var indice: int = clampi(VB.clng(VB.rnd() * float(conseils.size() - 1)), 0, conseils.size() - 1)
	add_message(prefixe + " " + conseils[indice])


## Ajouter_Message_SauvegardeMonde
func ajouter_message_sauvegarde_monde() -> void:
	add_message(_ini("messagesauvegardemonde", ""))


## The next Actualiser_Messages takes a new snapshot (player changed)
func reset_tracking(s: GameSimulation) -> void:
	sim = s
	_numero = -1


## Actualiser_Messages (once per game tick)
func actualiser_messages(p: VendettaCharacter) -> void:
	if not afficher or p == null or sim == null:
		return
	var fief: Fief = sim.fiefs[p.fief_id] if p.fief_id >= 0 and p.fief_id < sim.fiefs.size() else null
	if _numero != p.id:
		_prendre_instantane(p, fief)
		return
	var pref_msg: String = _ini("prefixemessage", "-") + " "
	var pref_exp: String = _ini("prefixeexperience", "+") + " "
	var gain: String = _ini("messagegain", "Vous avez gagné") + " "
	var perte: String = _ini("messageperte", "Vous avez perdu") + " "
	var message: String = ""

	if afficher_vie and p.alive == (not _vivant):
		add_message(pref_msg + _ini("messagevivant" if p.alive else "messagemort", ""))
		_vivant = p.alive

	if afficher_bestiaire:
		for i in range(_bestiaire.size()):
			var b: int = int(p.bestiary.get(i, 0))
			if b - _bestiaire[i] >= 1:
				var d: int = b - _bestiaire[i]
				var race: Dictionary = GameDB.races[i] if i < GameDB.races.size() else {}
				var nom: String = str(race.get("name_m_plural" if d > 1 else "name_m", ""))
				add_message(pref_msg + _ini("messagebestiaire", "Vous avez vaincu") + " " + str(d) + " " + nom.to_lower() + ".")
			_bestiaire[i] = b

	if afficher_soldats:
		var msg_soldat: String = " " + _ini("messagesoldat", "soldat.")
		var msg_soldats: String = " " + _ini("messagesoldats", "soldats.")
		if p.soldiers_count - _soldats >= 1:
			var d: int = p.soldiers_count - _soldats
			add_message(pref_msg + gain + str(d) + (msg_soldat if d == 1 else msg_soldats))
		elif _soldats - p.soldiers_count >= 1:
			var d: int = _soldats - p.soldiers_count
			add_message(pref_msg + perte + str(d) + (msg_soldat if d == 1 else msg_soldats))
		_soldats = p.soldiers_count

	if afficher_argent:
		var msg_argent: String = " " + _ini("messageargent", "pièces d'argent.")
		var generation: float = p.gen_gold if p.alive else 0.0
		if p.gold - _argent - generation >= 1.0:
			add_message(pref_msg + gain + str(VB.vint(p.gold - _argent - generation)) + msg_argent)
		elif _argent + generation - p.gold >= 1.0:
			add_message(pref_msg + perte + str(VB.vint(_argent - p.gold + generation)) + msg_argent)
		_argent = p.gold

	if afficher_ressources:
		var n_res: int = _ressources.size()
		for i in range(n_res):
			var d: float = p.get_ressource(i) - _ressources[i] - _generation_ressource(p, i)
			if d >= 1.0 and i != p.current_resource:
				message = (gain if message == "" else message + ", ") + str(VB.vint(d)) + " " + _nom_ressource(i).to_lower()
		if message != "":
			add_message(pref_msg + message + ".")
			message = ""
		for i in range(n_res):
			if _ressources[i] - p.get_ressource(i) - _generation_ressource(p, i) >= 1.0:
				var exclue: bool = false
				if p.current_resource >= 0:
					exclue = Alliages.matieres(p.current_resource).any(func(m: Array) -> bool: return m[0] == i)
				if not exclue:
					message = (perte if message == "" else message + ", ") + str(VB.vint(_ressources[i] - p.get_ressource(i) + _generation_ressource(p, i))) + " " + _nom_ressource(i).to_lower()
			_ressources[i] = p.get_ressource(i)
		if message != "":
			add_message(pref_msg + message + ".")
			message = ""

	if afficher_objets:
		var n_obj: int = _objets.size()
		for i in range(n_obj):
			var d: int = p.objet_nombre_type(i) - _objets[i] + (1 if p.selected_obj_idx == i else 0)
			if d >= 1:
				message = (gain if message == "" else message + ", ") + str(d) + " " + _nom_objet(i, d >= 2)
		if message != "":
			add_message(pref_msg + message + ".")
			message = ""
		for i in range(n_obj):
			var nb: int = p.objet_nombre_type(i)
			if _objets[i] - nb - (1 if p.selected_obj_idx == i else 0) >= 1:
				# the lost count leaves the selected object out, as in VB
				message = (perte if message == "" else message + ", ") + str(_objets[i] - nb) + " " + _nom_objet(i, _objets[i] - nb >= 2)
			_objets[i] = nb + (1 if p.selected_obj_idx == i else 0)
		if message != "":
			add_message(pref_msg + message + ".")
			message = ""

	if afficher_experience:
		var pref_gain: String = pref_exp + gain
		if p.max_hp - _max_vie >= 1:
			add_message(pref_gain + str(p.max_hp - _max_vie) + " " + _ini("messagevie", ""))
		_max_vie = p.max_hp
		if p.max_energy - _max_energie >= 1:
			add_message(pref_gain + str(p.max_energy - _max_energie) + " " + _ini("messageenergie", ""))
		_max_energie = p.max_energy
		if p.max_magic - _max_magie >= 1:
			add_message(pref_gain + str(p.max_magic - _max_magie) + " " + _ini("messagemagie", ""))
		_max_magie = p.max_magic
		if p.max_morale - _max_moral >= 1:
			add_message(pref_gain + str(p.max_morale - _max_moral) + " " + _ini("messagemoral", ""))
		_max_moral = p.max_morale
		if p.max_attack - _max_attaque >= 1:
			add_message(pref_gain + str(p.max_attack - _max_attaque) + " " + _ini("messageattaque", ""))
		_max_attaque = p.max_attack
		if p.max_defense - _max_defense >= 1:
			add_message(pref_gain + str(p.max_defense - _max_defense) + " " + _ini("messagedefense", ""))
		_max_defense = p.max_defense
		var competence: String = " " + _ini("messagecompetence", "niveau à la compétence") + " "
		for i in range(_niv_speciales.size()):
			var n: int = _niv(p.lvl_special_skills, i)
			if n - _niv_speciales[i] >= 1:
				add_message(pref_gain + str(n - _niv_speciales[i]) + competence + _texte(GameDB.special_skills, i).to_lower() + ".")
			_niv_speciales[i] = n
		for i in range(_niv_ressources.size()):
			var n: int = _niv(p.resource_skills, i)
			if n - _niv_ressources[i] >= 1:
				add_message(pref_gain + str(n - _niv_ressources[i]) + competence + str(GameDB.resources[i].get("skill_name", "")).to_lower() + ".")
			_niv_ressources[i] = n
		for i in range(_niv_services.size()):
			var n: int = _niv(p.lvl_service_skills, i)
			if n - _niv_services[i] >= 1:
				var srv: Dictionary = GameDB.services[i + 1] if i + 1 < GameDB.services.size() else {}
				add_message(pref_gain + str(n - _niv_services[i]) + competence + str(srv.get("skill_name", "")).to_lower() + ".")
			_niv_services[i] = n
		for i in range(_niv_objets.size()):
			var n: int = _niv(p.lvl_object_skills, i)
			if n - _niv_objets[i] >= 1:
				var co: Dictionary = GameDB.object_skills[i] if i < GameDB.object_skills.size() else {}
				add_message(pref_gain + str(n - _niv_objets[i]) + competence + str(co.get("name", "")).to_lower() + ".")
			_niv_objets[i] = n

	if afficher_empereur and fief != null and _empereur != fief.emperor_id:
		if fief.emperor_id == -1:
			var e: VendettaCharacter = sim.characters[_empereur] if _empereur >= 0 and _empereur < sim.characters.size() else null
			if e != null:
				add_message(pref_msg + (_titre_empereur(fief, e.female) + " " + e.name + _ini("messageempereurmortf" if e.female else "messageempereurmortm", "")).to_upper())
		elif fief.emperor_id < sim.characters.size():
			var e: VendettaCharacter = sim.characters[fief.emperor_id]
			add_message(pref_msg + (e.name + _ini("messageempereurvief" if e.female else "messageempereurviem", "") + _titre_empereur(fief, e.female)).to_upper())
		_empereur = fief.emperor_id


func _prendre_instantane(p: VendettaCharacter, fief: Fief) -> void:
	_numero = p.id
	_vivant = p.alive
	_argent = p.gold
	_ressources.clear()
	for i in range(GameDB.resources.size()):
		_ressources.append(p.get_ressource(i))
	_bestiaire.clear()
	for i in range(GameDB.races.size()):
		_bestiaire.append(int(p.bestiary.get(i, 0)))
	_soldats = p.soldiers_count
	_max_vie = p.max_hp
	_max_energie = p.max_energy
	_max_magie = p.max_magic
	_max_moral = p.max_morale
	_max_attaque = p.max_attack
	_max_defense = p.max_defense
	_niv_speciales.clear()
	for i in range(GameDB.special_skills.size()):
		_niv_speciales.append(_niv(p.lvl_special_skills, i))
	_niv_ressources.clear()
	for i in range(GameDB.resources.size()):
		_niv_ressources.append(_niv(p.resource_skills, i))
	# VB counts one per active inventory slot here (not the stack size) and
	# leaves the selected object out: the next tick reports the difference
	_objets.clear()
	_objets.resize(GameDB.objects.size())
	_objets.fill(0)
	for o in p.equipped:
		if o >= 0 and o < _objets.size():
			_objets[o] += 1
	for s in p.inventory:
		var o: int = int(s["obj_idx"])
		if o >= 0 and o < _objets.size() and int(s["count"]) > 0:
			_objets[o] += 1
	_niv_services.clear()
	for i in range(maxi(0, GameDB.services.size() - 1)):
		_niv_services.append(_niv(p.lvl_service_skills, i))
	_niv_objets.clear()
	for i in range(GameDB.object_skills.size()):
		_niv_objets.append(_niv(p.lvl_object_skills, i))
	_empereur = fief.emperor_id if fief != null else -1


static func _niv(a, i: int) -> int:
	return int(a[i]) if i < a.size() else 0


static func _texte(a: Array, i: int) -> String:
	return str(a[i]) if i < a.size() else ""


static func _generation_ressource(p: VendettaCharacter, i: int) -> float:
	if not p.alive or i >= p.gen_resources.size():
		return 0.0
	return p.gen_resources[i]


static func _nom_ressource(i: int) -> String:
	return str(GameDB.resources[i].get("name", ""))


static func _nom_objet(i: int, pluriel: bool) -> String:
	var o: Dictionary = GameDB.objects[i]
	return str(o.get("name_plural", "") if pluriel else o.get("name", ""))


func _titre_empereur(fief: Fief, feminin: bool) -> String:
	var age: Dictionary = GameDB.fief_ages[clampi(fief.age, 0, GameDB.fief_ages.size() - 1)]
	return str(age["emperor_title_f"] if feminin else age["emperor_title_m"])


# ================================================================ the console
## Where it is: its lower left corner is given
static func cadre(bas: Vector2, avec_saisie: bool = false) -> Rect2:
	var h: float = LIGNES * INTERLIGNE + MARGE * 2.0 + (HAUTEUR_SAISIE if avec_saisie else 0.0)
	return Rect2(bas.x, bas.y - h, LARGEUR, h)


## The line to write in, at the bottom of the console
static func saisie(r: Rect2) -> Rect2:
	return Rect2(r.position.x, r.end.y - HAUTEUR_SAISIE, r.size.x, HAUTEUR_SAISIE)


static func zone_lignes(r: Rect2, avec_saisie: bool) -> Rect2:
	return r.grow_side(SIDE_BOTTOM, -HAUTEUR_SAISIE) if avec_saisie else r


static func _style(message: String) -> Array:
	match message.left(1):
		"&": return [message.substr(1), COL_ALERTE]
		"$": return [message.substr(1), COL_BLEU]
		"+": return [message, COL_NIVEAU]
	return [message, COL_NORMAL]


const PLACE: float = LARGEUR - MARGE * 2.0 - BARRE - 3.0

## A message cut to a width, what follows its first line set back by `retrait`;
## brut: as it was typed ("#" is no line break)
static func couper(font: Font, message: String, place: float = PLACE, taille: int = TAILLE, retrait: String = "  ", brut: bool = false) -> PackedStringArray:
	var out := PackedStringArray()
	if not brut:
		message = message.replace("\r\n", "\n").replace("\r", "\n").replace(CARACTERE_RETOUR_LIGNE, "\n")
	for morceau: String in message.split("\n", false):
		var ligne: String = "" if out.is_empty() else retrait
		var vide: bool = true
		for mot: String in morceau.strip_edges().split(" ", false):
			var essai: String = ligne + ("" if vide else " ") + mot
			if not vide and font.get_string_size(essai, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > place:
				out.append(ligne)
				essai = retrait + mot
			while font.get_string_size(essai, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > place:   # an endless word
				var n: int = essai.length() - 1
				while n > retrait.length() + 1 and font.get_string_size(essai.left(n), HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > place:
					n -= 1
				out.append(essai.left(n))
				essai = retrait + essai.substr(n)
			ligne = essai
			vide = false
		if not vide:
			out.append(ligne)
	return out


func _couper_nouveaux(font: Font) -> void:
	while _coupes < messages.size():
		var m: String = messages[_coupes]
		var l: PackedStringArray
		if BullesParole.est_chat(m):   # CHAT name CHAT text
			var nom: String = m.get_slice(BullesParole.CHAT, 1) + " :"
			l = couper(font, nom + " " + m.get_slice(BullesParole.CHAT, 2), PLACE, TAILLE, "  ", true)
			for k in range(l.size()):
				_lignes.append([l[k], COL_CHAT, nom if k == 0 and l[0].begins_with(nom) else ""])
		else:
			var st: Array = _style(m)
			l = couper(font, st[0])
			for ligne in l:
				_lignes.append([ligne, st[1], ""])
		_nombre.append(l.size())
		_coupes += 1
		if _recul > 0:
			_recul += l.size()   # what is being read stays in place
	_recul = clampi(_recul, 0, _recul_max())


func _en_vue() -> int:
	return LIGNES - (1 if _chrono_actif() else 0)


func _recul_max() -> int:
	return maxi(0, _lignes.size() - _en_vue())


func visible_a_l_ecran() -> bool:
	return not messages.is_empty() or (afficher and _chrono_actif())


## sens 1: towards the older ones
func molette(sens: int) -> void:
	_recul = clampi(_recul + sens * PAS_MOLETTE, 0, _recul_max())


func _rainure(r: Rect2) -> Rect2:
	return Rect2(r.end.x - BARRE - 3.0, r.position.y + 4.0, BARRE, r.size.y - 8.0)


func _curseur(r: Rect2) -> Rect2:
	var g: Rect2 = _rainure(r)
	var h: float = maxf(14.0, g.size.y * _en_vue() / maxf(1.0, _lignes.size()))
	return Rect2(g.position.x, g.position.y + (g.size.y - h) * (1.0 - float(_recul) / maxi(1, _recul_max())), BARRE, h)


## The left button goes down on the console
func presser(r: Rect2, pos: Vector2) -> void:
	if _recul_max() == 0 or pos.x < _rainure(r).position.x - 4.0:
		return
	var c: Rect2 = _curseur(r)
	_prise = pos.y - c.position.y if pos.y >= c.position.y and pos.y <= c.end.y else c.size.y * 0.5
	glisser(r, pos)


func glisser(r: Rect2, pos: Vector2) -> void:
	if _prise < 0.0:
		return
	var g: Rect2 = _rainure(r)
	var course: float = maxf(1.0, g.size.y - _curseur(r).size.y)
	_recul = clampi(roundi((1.0 - (pos.y - _prise - g.position.y) / course) * _recul_max()), 0, _recul_max())


func lacher() -> void:
	_prise = -1.0


func tenue() -> bool:
	return _prise >= 0.0


## avec_saisie: with the line to write in; ij: the player is writing
func dessiner(canvas: CanvasItem, font: Font, r: Rect2, survol: bool, avec_saisie: bool = false, ij: InterfaceJoueur = null) -> void:
	_couper_nouveaux(font)
	var vif: bool = survol or tenue() or ij != null
	canvas.draw_rect(r, Color(COL_FOND, 0.85 if vif else 0.62), true)
	canvas.draw_rect(r, Color(ThemeFactory.COL_GOLD_DIM, 0.85 if vif else 0.5), false, 1.0)
	if avec_saisie:
		_dessiner_saisie(canvas, font, saisie(r), ij)
		r = zone_lignes(r, true)
	var y: float = r.position.y + MARGE + TAILLE
	if _chrono_actif():
		canvas.draw_string(font, Vector2(r.position.x + MARGE, y), sim.chrono_label.strip_edges() + " " + sim.definir_chrono(), HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, ThemeFactory.COL_GOLD)
		y += INTERLIGNE
	var fin: int = _lignes.size() - _recul
	var debut: int = maxi(0, fin - _en_vue())
	y += (_en_vue() - (fin - debut)) * INTERLIGNE   # few messages: at the bottom
	for i in range(debut, fin):
		canvas.draw_string(font, Vector2(r.position.x + MARGE, y), _lignes[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, _lignes[i][1])
		if _lignes[i][2] != "":
			canvas.draw_string(font, Vector2(r.position.x + MARGE, y), _lignes[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, COL_NOM)
		y += INTERLIGNE
	if _recul_max() > 0:
		canvas.draw_rect(_rainure(r), Color(1.0, 1.0, 1.0, 0.07), true)
		canvas.draw_rect(_curseur(r), Color(ThemeFactory.COL_GOLD, 0.9 if vif else 0.5), true)


func _dessiner_saisie(canvas: CanvasItem, font: Font, z: Rect2, ij: InterfaceJoueur) -> void:
	canvas.draw_rect(z.grow(-2.0), Color(0.0, 0.0, 0.0, 0.55 if ij != null else 0.25), true)
	canvas.draw_line(z.position, Vector2(z.end.x, z.position.y), Color(ThemeFactory.COL_GOLD_DIM, 0.6))
	var pos := Vector2(z.position.x + MARGE, z.position.y + 13.0)
	if ij == null:
		canvas.draw_string(font, pos, "Click here or press < to talk to everyone" if GameDB.lang_idx == 1 else "Cliquez ici ou touche < pour écrire à tous",
			HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, Color(COL_NORMAL, 0.5))
		return
	canvas.draw_rect(z.grow(-1.0), ThemeFactory.COL_GOLD, false, 1.0)
	var place: float = z.size.x - MARGE * 2.0 - 4.0
	var avant: String = ij.dialogue_texte1   # its end stays in sight
	while font.get_string_size(avant, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE).x > place:
		avant = avant.substr(1)
	var x: float = font.get_string_size(avant, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE).x
	canvas.draw_string(font, pos, avant, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, COL_CHAT)
	var apres: String = ij.dialogue_texte2
	while apres != "" and x + font.get_string_size(apres, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE).x > place:
		apres = apres.left(-1)
	canvas.draw_string(font, pos + Vector2(x + 2.0, 0.0), apres, HORIZONTAL_ALIGNMENT_LEFT, -1, TAILLE, COL_CHAT)
	if Time.get_ticks_msec() % 1000 < 600:
		canvas.draw_rect(Rect2(pos.x + x, pos.y - 9.0, 1.0, 11.0), ThemeFactory.COL_GOLD, true)


## ClsIntMessage.Afficher: (x, y) is the top-left of the first line
static func afficher_texte(canvas: CanvasItem, font: Font, pos: Vector2, message: String, c: Color) -> void:
	if message == "":
		return
	var base: Color = c
	match message.left(1):
		"&":
			message = message.substr(1)
			c = Color8(255, 0, 0)
		"$":
			message = message.substr(1)
			c = Color8(0, 0, 255)
	var coupure: int = message.find("\r")
	if coupure < 0:
		coupure = message.find("\n")  # GameDB stores the ini "#" as "\n"
	if coupure < 0:
		coupure = message.find(CARACTERE_RETOUR_LIGNE)
	var ligne: String = message if coupure < 0 else message.left(coupure)
	canvas.draw_string(font, pos + Vector2(0.0, 12.0), ligne, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
	if coupure >= 0:
		afficher_texte(canvas, font, pos + Vector2(0.0, INTERLIGNE_Y), message.substr(coupure + 1), base)
