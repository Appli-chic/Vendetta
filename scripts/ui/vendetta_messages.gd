class_name VendettaMessages
extends RefCounted
## Port of ClsJeuMessages.cls (+ the ClsIntMessage text drawing it uses).
##
## - actualiser_messages(): Actualiser_Messages, run once per game tick from
##   Interface.ActualiserLent; diffs the player against a snapshot taken when
##   the player number changes and queues "- Vous avez gagné ..." lines.
## - preparer_affichage(): the list handling of Afficher_Messages, every frame:
##   trim to NombreMaxMessages, remove the first line once it has been shown
##   Len(line) * Duree seconds, and keep Jeu's chrono as the first line.
## - draw(): the white text at (PositionX, PositionY + DecalageY * i), "#" or
##   Chr(13) breaking lines, a leading "&" / "$" switching to red / blue.

const CARACTERE_RETOUR_LIGNE: String = "#"
const INTERLIGNE_Y: float = 16.0

var sim: GameSimulation
var messages: Array[String] = []
var temps_dernier_message: float = 0.0

# Messages.ini [Messages]
var afficher: bool = true
var nombre_max_messages: int = 12
var afficher_conseil: bool = true
var afficher_vie: bool = true
var afficher_bestiaire: bool = true
var afficher_argent: bool = true
var afficher_ressources: bool = true
var afficher_objets: bool = true
var afficher_soldats: bool = true
var afficher_experience: bool = true
var afficher_empereur: bool = true
var duree: float = 0.16
var couleur: Color = Color.WHITE
var position_x: float = 60.0
var position_y: float = 30.0
var decalage_x: float = 0.0
var decalage_y: float = 16.0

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
	nombre_max_messages = int(_ini("nombremaxmessages", "12"))
	afficher_conseil = _option("AfficherConseil", true)
	afficher_vie = _option("AfficherVie", true)
	afficher_bestiaire = _option("AfficherBestiaire", true)
	afficher_argent = _option("AfficherArgent", true)
	afficher_ressources = _option("AfficherRessources", true)
	afficher_objets = _option("AfficherObjets", true)
	afficher_soldats = _option("AfficherSoldats", true)
	afficher_experience = _option("AfficherExperience", true)
	afficher_empereur = _option("AfficherEmpereur", true)
	duree = float(_ini("duree", "0.16"))
	couleur = _couleur_vb(_ini("couleur", "&HFFFFFF"))
	position_x = float(_ini("positionx", "60"))
	position_y = float(_ini("positiony", "30"))
	decalage_x = float(_ini("decalagex", "0"))
	decalage_y = float(_ini("decalagey", "16"))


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


static func _timer() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _chrono_actif() -> bool:
	return sim != null and sim.chrono_label != "" and sim.chrono > 0


## Ajouter_Message: a message of n lines also pushes n empty lines
func add_message(message: String) -> void:
	if messages.size() == 0 or (messages.size() == 1 and _chrono_actif()):
		temps_dernier_message = _timer()
	messages.append(message)
	var n: int = nombre_lignes(message)
	if n > 1:
		for _i in range(n):
			messages.append("")


static func nombre_lignes(chaine: String) -> int:
	return chaine.count(CARACTERE_RETOUR_LIGNE) + 1


## Effacer
func clear() -> void:
	messages.clear()


## Afficher_Conseil: one random tip of Info_Conseils.txt (first line = prefix,
## "#" lines are comments, a line starting with PrefixeConseil opens a tip,
## other lines continue it after a line break)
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
				conseils[conseils.size() - 1] += CARACTERE_RETOUR_LIGNE + temp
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


## List handling of Afficher_Messages (every displayed frame)
func preparer_affichage() -> void:
	if not afficher:
		return
	var temps: float = _timer()
	while messages.size() > nombre_max_messages:
		messages.remove_at(0)
		temps_dernier_message = temps
	var chrono: bool = _chrono_actif()
	if chrono and messages.size() > 0:
		messages.remove_at(0)
	if messages.size() > 0:
		if absf(temps - temps_dernier_message) > float(messages[0].length()) * duree:
			messages.remove_at(0)
			temps_dernier_message = temps
	if chrono:
		messages.insert(0, sim.chrono_label + sim.definir_chrono())


func effective_y(min_y: float = 0.0) -> float:
	return maxf(position_y, min_y)


func draw(canvas: CanvasItem, font: Font, min_y: float = 0.0) -> void:
	if not afficher:
		return
	var base_y: float = effective_y(min_y)
	for i in range(messages.size()):
		afficher_texte(canvas, font, Vector2(position_x + decalage_x * i, base_y + decalage_y * i), messages[i], couleur)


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
