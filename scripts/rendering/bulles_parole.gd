class_name BullesParole
extends RefCounted
## What the characters say, in speech balloons over their heads (VB wrote bare
## white text on the map, everyone at once). A first character tells who speaks:
## CHAT, a player's own words; BAVARDAGE, a remark of Commentaires.ini. The
## remarks are rationed, on this screen only: the simulation goes on as before.
## The rest (campaign dialogues...) is always shown.

const CHAT: String = "\u0002"
const BAVARDAGE: String = "\u0003"
const LONGUEUR_CHAT: int = 120

const BAVARDS_MAX: int = 3             # remarks on the screen at once
const ENTRE_BAVARDS: float = 1.5       # seconds between two of them
const REPOS: float = 25.0              # before the same character makes another
const REPOS_HEROS: float = 6.0
const FRAICHEUR: float = 0.6           # a remark come into view later is not shown

const COL_PAPIER := Color(0.97, 0.94, 0.85)
const COL_BORD := Color(0.36, 0.27, 0.16)
const COL_BORD_CHAT := Color(0.80, 0.58, 0.16)
const COL_ENCRE := Color(0.17, 0.12, 0.08)
const COL_NOM := Color(0.60, 0.36, 0.04)

var _bulles: Array[Dictionary] = []
var _vues: Dictionary = {}             # character -> speech_time already dealt with
var _derniers: Dictionary = {}         # character -> its last remark
var _prochain: float = 0.0


## A player's words as they may be sent: one line, not too long
static func nettoyer(texte: String) -> String:
	var t: String = ""
	for i in range(mini(texte.length(), LONGUEUR_CHAT * 2)):
		var u: int = texte.unicode_at(i)
		t += char(u) if u >= 32 and u != 127 else " "
	return t.strip_edges().left(LONGUEUR_CHAT)


static func est_chat(texte: String) -> bool:
	return texte.begins_with(CHAT)


static func texte_seul(texte: String) -> String:
	return texte.substr(1) if texte.begins_with(CHAT) or texte.begins_with(BAVARDAGE) else texte


## Seconds a speech lasts
static func duree(texte: String) -> float:
	if texte.begins_with(CHAT):
		return clampf(3.0 + texte.length() * 0.07, 4.0, 10.0)
	if texte.begins_with(BAVARDAGE):
		return clampf(texte.length() * GameSimulation.cfg_commentaires_duree, 1.6, 5.0)
	return texte.length() * GameSimulation.cfg_commentaires_duree


## May this new speech be shown?
func admettre(c: VendettaCharacter, heros: bool, maintenant: float) -> bool:
	if est_chat(c.speech_text):
		return true
	if not GameSimulation.cfg_commentaires_afficher:
		return false
	if not c.speech_text.begins_with(BAVARDAGE):
		return true
	if maintenant - c.speech_time > FRAICHEUR or maintenant - float(_derniers.get(c.id, -1000.0)) < (REPOS_HEROS if heros else REPOS):
		return false
	if not heros:
		if not c.is_visible() or maintenant < _prochain:
			return false
		var n: int = 0
		for b in _bulles:
			if b["bavard"]:
				n += 1
			if b["texte"] == c.speech_text:
				return false
		if n >= BAVARDS_MAX:
			return false
		_prochain = maintenant + ENTRE_BAVARDS
	_derniers[c.id] = maintenant
	return true


func ajouter(c: VendettaCharacter, heros: bool, font: Font, maintenant: float) -> void:
	_bulles = _bulles.filter(func(b: Dictionary) -> bool: return b["id"] != c.id)
	var chat: bool = est_chat(c.speech_text)
	var texte: String = texte_seul(c.speech_text)
	var encre: Color = COL_ENCRE
	if not chat and texte.left(1) in ["&", "$"]:   # red, blue
		encre = Color(0.70, 0.08, 0.05) if texte.left(1) == "&" else Color(0.08, 0.22, 0.62)
		texte = texte.substr(1)
	var bavard: bool = c.speech_text.begins_with(BAVARDAGE)
	var taille: int = 10 if bavard else 12
	var lignes: PackedStringArray = VendettaMessages.couper(font, texte, 150.0 if bavard else 210.0, taille, "", chat)
	if lignes.is_empty():
		return
	var nom: String = c.name if chat else ""
	var l: float = font.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	for t in lignes:
		l = maxf(l, font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x)
	_bulles.append({"id": c.id, "gen": c.spawn_gen, "texte": c.speech_text, "lignes": lignes, "nom": nom, "encre": encre, "chat": chat,
		"bavard": bavard and not heros, "rang": 0 if chat else (1 if not bavard or heros else 2), "corps": taille,
		"taille": Vector2(ceilf(l) + 14.0, lignes.size() * (taille + 3.0) + 8.0 + (13.0 if chat else 0.0)),
		"debut": maintenant, "fin": c.speech_time + duree(c.speech_text)})


## On the interface's canvas: the text keeps its size whatever the zoom
func dessiner(hud: VendettaHUD, font: Font, sim: GameSimulation, renderer: WorldRenderer) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var vue: Rect2 = renderer.get_view_world_rect()
	for c in sim.characters:
		if c.speech_text == "" or not c.alive or float(_vues.get(c.id, -1.0)) == c.speech_time:
			continue
		if not vue.has_point(Vector2(c.x + c.width * 0.5, c.y)) or not renderer.voit_perso(c):
			continue
		_vues[c.id] = c.speech_time
		var heros: bool = c.id == sim.no_perso
		if admettre(c, heros, t):
			ajouter(c, heros, font, t)
	_nommer_amis(hud, font, sim, renderer, vue)
	if _bulles.is_empty():
		return
	_bulles = _bulles.filter(func(b: Dictionary) -> bool:
		var c: VendettaCharacter = sim.characters[b["id"]] if b["id"] < sim.characters.size() else null
		return t < b["fin"] and c != null and c.alive and c.spawn_gen == b["gen"] and renderer.voit_perso(c))
	_bulles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["rang"] < b["rang"] if a["rang"] != b["rang"] else (a["debut"] < b["debut"] if a["debut"] != b["debut"] else a["id"] < b["id"]))
	var places: Array[Rect2] = []
	for b in _bulles:
		var c: VendettaCharacter = sim.characters[b["id"]]
		var pointe: Vector2 = renderer.world_to_screen(renderer.position_affichee(c) + Vector2(c.width * 0.5, minf(0.0, c.height + 2.0 - renderer.taille_affichee(c).y))) - Vector2(0.0, 18.0 if sim.est_ami(c) else 3.0)
		var r := Rect2((pointe - Vector2(b["taille"].x * 0.5, b["taille"].y + 7.0)).round(), b["taille"])
		if not placer(r, places, b["bavard"]):
			b["fin"] = minf(b["fin"], t + 0.25)   # no room left: it gives way
			continue
		r = places.back()
		_dessiner_bulle(hud, font, b, r, pointe.round(), minf(1.0, minf((t - b["debut"]) / 0.12, (b["fin"] - t) / 0.3)))


## The other players' names, over their heads
func _nommer_amis(hud: VendettaHUD, font: Font, sim: GameSimulation, renderer: WorldRenderer, vue: Rect2) -> void:
	for i: int in sim.joueurs_reseau:
		var c: VendettaCharacter = sim.characters[i] if i < sim.characters.size() else null
		if c == null or not sim.est_ami(c) or not c.is_visible() or not vue.has_point(Vector2(c.x + c.width * 0.5, c.y)) or not renderer.voit_perso(c):
			continue
		var tete: Vector2 = renderer.world_to_screen(renderer.position_affichee(c) + Vector2(c.width * 0.5, minf(0.0, c.height + 2.0 - renderer.taille_affichee(c).y))).round()
		var l: float = font.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		hud._boite(Rect2(tete.x - l * 0.5 - 5.0, tete.y - 17.0, l + 10.0, 15.0), Color(0.03, 0.05, 0.04, 0.55), Color.TRANSPARENT, 4)
		hud._texte_ombre(font, Vector2(tete.x - l * 0.5, tete.y - 5.5), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, WorldRenderer.COL_AMI)


## Over the balloons already there; a remark climbs over one, not more
static func placer(r: Rect2, places: Array[Rect2], bavard: bool) -> bool:
	for essai in range(2 if bavard else 8):
		var gene: int = places.find_custom(func(q: Rect2) -> bool: return q.grow(2.0).intersects(r))
		if gene < 0:
			places.append(r)
			return true
		r.position.y = places[gene].position.y - r.size.y - 3.0
	if bavard:
		return false
	places.append(r)
	return true


func _dessiner_bulle(hud: VendettaHUD, font: Font, b: Dictionary, r: Rect2, pointe: Vector2, alpha: float) -> void:
	alpha = clampf(ceilf(alpha * 8.0) / 8.0, 0.0, 1.0)   # few steps: the boxes are kept per colour
	if alpha <= 0.0:
		return
	var papier := Color(COL_PAPIER, (0.97 if b["rang"] < 2 else 0.88) * alpha)
	var bord := Color(COL_BORD_CHAT if b["chat"] else COL_BORD, alpha)
	hud._boite(Rect2(r.position + Vector2(1.0, 2.0), r.size), Color(0.0, 0.0, 0.0, 0.28 * alpha), Color.TRANSPARENT, 6)
	hud._boite(r, papier, bord, 6)
	# the tail, open on the balloon; not when it was pushed far up
	if pointe.y - r.end.y < 30.0:
		var x: float = clampf(pointe.x, r.position.x + 12.0, r.end.x - 12.0)
		var bas: float = r.end.y - 1.0
		hud.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.0, bas), Vector2(x + 5.0, bas), Vector2(x, bas + 7.0)]), Color(COL_PAPIER, alpha))
		hud.draw_polyline(PackedVector2Array([Vector2(x - 5.0, bas), Vector2(x, bas + 7.0), Vector2(x + 5.0, bas)]), bord, 1.0, true)
	var corps: int = b["corps"]
	var y: float = r.position.y + 4.0
	if b["nom"] != "":
		hud.draw_string(font, Vector2(r.position.x + 7.0, y + 10.0), b["nom"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(COL_NOM, alpha))
		y += 13.0
	for ligne in b["lignes"]:
		hud.draw_string(font, Vector2(r.position.x + 7.0, y + corps), ligne, HORIZONTAL_ALIGNMENT_LEFT if b["chat"] else HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 14.0, corps, Color(b["encre"], alpha))
		y += corps + 3.0
