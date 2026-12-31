class_name SessionReseau
extends Node
## A network game without a server (autoload "Reseau"): one player hosts
## with ENet, up to three friends join by address or from the LAN list. The
## host runs the simulation; Replication carries the world to the clients
## and their orders back. The node has its own MultiplayerAPI, so two
## sessions can run in one process (tests).

signal joueurs_changes()          # the lobby's player list changed
signal chargement_annonce(p: float)   # client: the host prepares the game (0..1)
signal monde_recu()               # client: the host started, the replica is ready
signal avant_delta()              # client: a host tick is about to be applied
signal apres_delta()              # client: it was applied
signal etat(texte: String)        # a status line for the lobby
signal termine(raison: String)    # the session ended (left, host gone, failure)

const PORT_DEFAUT: int = 24642
const PORT_DECOUVERTE: int = 24643
const JOUEURS_MAX: int = 4
const SIGNATURE_LAN: String = "VENDETTA1"

var api: SceneMultiplayer
var peer: ENetMultiplayerPeer
var est_hote: bool = false
var actif: bool = false
var port: int = PORT_DEFAUT
## Host: peer id -> {"nom", "heros" (its hero file), "perso" (character index, -1 before the start)}
var joueurs: Dictionary = {}
## Everyone: the lobby's names, host first
var noms: Array[String] = []
var heros_local: Dictionary = {}
var hote: Replication.Hote
var client: Replication.Client
var _a_envoyer: Array = []

# The start: the host waits until every friend has loaded the world, then all
# begin at once. What comes for a friend who is still loading waits its turn.
var parti: bool = false            # host: the game goes on
var lance: bool = false            # client: the host gave the start
var en_chargement: bool = false    # client: a thread reads the replica
var _file: Array = []              # client: [is a whole world, bytes, hero]
var _temps_chargement: float = 0.0

# LAN discovery: the host announces itself, the lobby lists what it hears
var _annonce: PacketPeerUDP
var _ecoute: PacketPeerUDP
var _temps_annonce: float = 0.0
var parties_lan: Dictionary = {}   # "ip:port" -> {"nom", "ip", "port", "vu" (s)}

# UPnP (the host's router opens the port by itself when it can)
var _upnp: UPNP
var _fil_upnp: Thread


func _ready() -> void:
	api = SceneMultiplayer.new()
	get_tree().set_multiplayer(api, get_path())
	api.peer_connected.connect(_pair_connecte)
	api.peer_disconnected.connect(_pair_deconnecte)
	api.connected_to_server.connect(_connecte)
	api.connection_failed.connect(func() -> void: _fin("Connexion impossible"))
	api.server_disconnected.connect(func() -> void: _fin("L'hôte a quitté la partie"))


func est_client() -> bool:
	return actif and not est_hote


# ------------------------------------------------------------------ session
## Host a game; `heros`: the host's hero file (to_persistent_dict)
func heberger(heros: Dictionary, p_port: int = PORT_DEFAUT, ouvrir_routeur: bool = true) -> Error:
	fermer()
	peer = ENetMultiplayerPeer.new()
	var e: Error = peer.create_server(p_port, JOUEURS_MAX - 1)
	if e != OK:
		peer = null
		return e
	api.multiplayer_peer = peer
	est_hote = true
	actif = true
	port = p_port
	heros_local = heros
	joueurs = {1: {"nom": str(heros.get("name", "")), "heros": heros, "perso": -1}}
	_diffuser_liste()
	_annonce = PacketPeerUDP.new()
	_annonce.set_broadcast_enabled(true)
	_annonce.set_dest_address("255.255.255.255", PORT_DECOUVERTE)
	if ouvrir_routeur:
		_ouvrir_routeur()
	etat.emit("Partie hébergée sur le port %d" % port)
	return OK


## Join the game hosted at `adresse`
func rejoindre(adresse: String, heros: Dictionary, p_port: int = PORT_DEFAUT) -> Error:
	fermer()
	peer = ENetMultiplayerPeer.new()
	var e: Error = peer.create_client(adresse, p_port)
	if e != OK:
		peer = null
		return e
	api.multiplayer_peer = peer
	est_hote = false
	actif = true
	port = p_port
	heros_local = heros
	etat.emit("Connexion à %s:%d..." % [adresse, p_port])
	return OK


func fermer() -> void:
	sauver_heros_local()
	if peer != null:
		peer.close()
	api.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer = null
	actif = false
	est_hote = false
	joueurs.clear()
	noms.clear()
	hote = null
	client = null
	parti = false
	lance = false
	en_chargement = false
	_file.clear()
	_a_envoyer.clear()
	_annonce = null
	_fermer_routeur()


func _fin(raison: String) -> void:
	var etait_actif: bool = actif
	fermer()
	if etait_actif:
		termine.emit(raison)


func _connecte() -> void:
	_presenter.rpc_id(1, var_to_bytes(heros_local))


func _pair_connecte(_id: int) -> void:
	pass   # the client presents itself (_presenter) once connected


func _pair_deconnecte(id: int) -> void:
	if not est_hote or not joueurs.has(id):
		return
	var j: Dictionary = joueurs[id]
	joueurs.erase(id)
	# Its hero plays on by itself (VB's "mode auto") until it comes back
	if hote != null and int(j["perso"]) >= 0 and int(j["perso"]) < hote.sim.characters.size():
		hote.sim.characters[int(j["perso"])].is_ai = true
	etat.emit("%s a quitté la partie" % str(j["nom"]))
	_diffuser_liste()


## Client -> host: who joins, with their hero file
@rpc("any_peer", "reliable")
func _presenter(octets: PackedByteArray) -> void:
	if not est_hote:
		return
	var id: int = api.get_remote_sender_id()
	var h = bytes_to_var(octets)
	if not (h is Dictionary) or joueurs.size() >= JOUEURS_MAX:
		peer.disconnect_peer(id)
		return
	joueurs[id] = {"nom": str(h.get("name", "?")), "heros": h, "perso": -1}
	etat.emit("%s a rejoint la partie" % str(h.get("name", "?")))
	_diffuser_liste()
	if hote != null:
		_envoyer_monde(id)   # the game is on: they join it at once


func _diffuser_liste() -> void:
	var l: Array[String] = []
	for id in _ids_ordonnes():
		l.append(str(joueurs[id]["nom"]))
	noms = l
	if peer != null and api.get_peers().size() > 0:
		_liste_joueurs.rpc(l)
	joueurs_changes.emit()


func _ids_ordonnes() -> Array:
	var ids: Array = joueurs.keys()
	ids.sort()
	return ids


@rpc("authority", "reliable")
func _liste_joueurs(l: Array) -> void:
	noms.assign(l)
	joueurs_changes.emit()


# ------------------------------------------------------------------ host side
## The friends' hero files, for the game the host starts (in its team)
func heros_invites(equipe: int) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for id in _ids_ordonnes():
		if id != 1:
			var h: Dictionary = (joueurs[id]["heros"] as Dictionary).duplicate(true)
			h["equipe"] = equipe
			l.append(h)
	return l


## The host's game has started: each friend gets the world and their hero
func commencer(sim: GameSimulation) -> void:
	if not est_hote:
		return
	hote = Replication.Hote.new(sim)
	_noter_joueurs()
	for id in _ids_ordonnes():
		if id != 1:
			_envoyer_monde(id)


## Who is played by someone, for the rings, the names and the map
func _noter_joueurs() -> void:
	var l: Array = [hote.sim.no_perso]
	for id in _ids_ordonnes():
		if id != 1 and int(joueurs[id]["perso"]) >= 0:
			l.append(int(joueurs[id]["perso"]))
	if hote.sim.joueurs_reseau != l:
		hote.sim.joueurs_reseau = l


## Host: how far its loading is, for the friends' loading screens
func annoncer_chargement(p: float) -> void:
	if est_hote and peer != null and not api.get_peers().is_empty():
		_preparation.rpc(p)


@rpc("authority", "reliable")
func _preparation(p: float) -> void:
	if client == null:
		chargement_annonce.emit(p)


## Host: the friends who are still loading
func attendus() -> Array[String]:
	var l: Array[String] = []
	for id in _ids_ordonnes():
		if id != 1 and int(joueurs[id]["perso"]) >= 0 and not joueurs[id].get("pret", false):
			l.append(str(joueurs[id]["nom"]))
	return l


## Host: everyone begins (a friend who is late begins once ready)
func lancer() -> void:
	parti = true
	for id in _ids_ordonnes():
		if id != 1 and joueurs[id].get("pret", false):
			_lancer.rpc_id(id)


@rpc("authority", "reliable")
func _lancer() -> void:
	lance = true


## Client: the world is loaded; what came meanwhile is applied
func pret() -> void:
	en_chargement = false
	var file: Array = _file
	_file = []
	for e in file:
		if e[0]:
			_recevoir_monde(e[1], e[2])
		else:
			_recevoir_delta(e[1])
	if peer != null:
		_signaler_pret.rpc_id(1)
	else:
		lance = true


@rpc("any_peer", "reliable")
func _signaler_pret() -> void:
	var id: int = api.get_remote_sender_id()
	if est_hote and joueurs.has(id):
		joueurs[id]["pret"] = true
		if parti:
			_lancer.rpc_id(id)


func _envoyer_monde(id: int) -> void:
	var sim: GameSimulation = hote.sim
	var nom: String = str(joueurs[id]["nom"])
	var perso: int = _trouver_heros(sim, nom)
	if perso < 0:
		# not in this world (a loaded one they were not in, or joining late):
		# their hero takes a free place in the host's team
		perso = placer_heros(sim, joueurs[id]["heros"])
	joueurs[id]["perso"] = perso
	if perso < 0:
		_refuser.rpc_id(id, "Pas de place pour %s dans la partie de l'hôte" % nom)
		return
	sim.characters[perso].is_ai = false   # back from "mode auto"
	if not sim.heros_distants.has(nom):
		sim.heros_distants.append(nom)
	_noter_joueurs()
	# complet() resets the deltas: every client gets the same stream again
	var monde: PackedByteArray = _compresser(hote.complet())
	for autre in _ids_ordonnes():
		if autre != 1 and (autre == id or int(joueurs[autre]["perso"]) >= 0):
			_recevoir_monde.rpc_id(autre, monde, int(joueurs[autre]["perso"]))


## The character playing this hero: the host's world placed the friend's
## hero file there (a player slot of that name)
static func _trouver_heros(sim: GameSimulation, nom: String) -> int:
	for c in sim.characters:
		if c.name == nom and c.joueur == GameSimulation.PLAYER_ID and c.id != sim.no_perso:
			return c.id
	for c in sim.characters:
		if c.name == nom and c.id != sim.no_perso:
			return c.id
	return -1


## A friend's hero file in the host's team, in place of one of its AI
## characters (as _charger_heros places selected heroes); -1 when the team is full
static func placer_heros(sim: GameSimulation, heros: Dictionary) -> int:
	var hote_perso: VendettaCharacter = sim.get_player()
	var equipe: int = hote_perso.team_id if hote_perso != null else 1
	for p in sim.characters:
		if p.joueur == 0 and p.team_id == equipe and not p.is_projectile and p.master_id < 0 and p.id != sim.no_perso:
			p.joueur = GameSimulation.PLAYER_ID
			p.init_carac()
			sim.charger_sauvegarde_perso(heros, p)
			sim.charger_sauvegarde_tresor(heros, p)
			p.team_id = equipe
			p.actualiser_bonus()
			return p.id
	return -1


## After each host tick
func diffuser_tick() -> void:
	if hote == null or not est_hote or api.get_peers().is_empty():
		return
	_noter_joueurs()
	_recevoir_delta.rpc(_compresser(hote.delta()))


## Client -> host: orders for its hero and its soldiers / summons
@rpc("any_peer", "reliable")
func _recevoir_commandes(octets: PackedByteArray) -> void:
	if not est_hote or hote == null:
		return
	var id: int = api.get_remote_sender_id()
	if not joueurs.has(id):
		return
	var cmds = bytes_to_var(octets)
	if cmds is Array and commandes_permises(hote.sim, int(joueurs[id]["perso"]), cmds):
		hote.sim.ajouter_commandes_reseau(cmds)


## Second halves of paired orders: their index is a flag, not a character
const _SUITES: Array[int] = [GameSimulation.C_ORDONNER_CHARGEZ2, GameSimulation.C_CREER_MAISON_TYPE,
	GameSimulation.C_ATTAQUER_TERRAIN_CIBLE, GameSimulation.C_TROUVER_PERSO_ENNEMI2,
	GameSimulation.C_TROUVER_MAISON_ENNEMI2, GameSimulation.C_TROUVER_CHATEAU_ENNEMI2]


## Every order acts on the player's hero or on a character it leads
static func commandes_permises(sim: GameSimulation, perso: int, cmds: Array) -> bool:
	if perso < 0:
		return false
	for cmd in cmds:
		if not (cmd is Dictionary) or not cmd.has("c") or not cmd.has("i"):
			return false
		if _SUITES.has(int(cmd["c"])):
			continue
		var i: int = int(cmd["i"])
		if i == perso:
			continue
		if i < 0 or i >= sim.characters.size() or sim.characters[i].master_id != perso:
			return false
	return true


# ------------------------------------------------------------------ client side
@rpc("authority", "reliable")
func _recevoir_monde(octets: PackedByteArray, perso: int) -> void:
	if en_chargement:
		_file.append([true, octets, perso])
		return
	var d = _decompresser(octets)
	if not (d is Dictionary):
		return
	var premiere: bool = client == null
	if premiere:
		client = Replication.Client.new(GameSimulation.new())
		client.sim.commande_reseau.connect(func(cmd: Dictionary) -> void: _a_envoyer.append(cmd))
	if not client.initialiser(d, perso):
		_fin("Le monde reçu est invalide")
		return
	if premiere:
		monde_recu.emit()


@rpc("authority", "reliable")
func _refuser(raison: String) -> void:
	_fin(raison)


@rpc("authority", "reliable")
func _recevoir_delta(octets: PackedByteArray) -> void:
	if client == null:
		return
	if en_chargement:
		_file.append([false, octets])
		return
	var d = _decompresser(octets)
	if d is Dictionary:
		avant_delta.emit()
		client.appliquer(d)
		apres_delta.emit()


## Client: this player's hero file, from the replica (their progress is kept
## on their own computer, as the periodic hero save does in a solo game)
func sauver_heros_local() -> void:
	if client == null or not est_client():
		return
	var p: VendettaCharacter = client.sim.get_player()
	if p != null and p.name == str(heros_local.get("name", "")) and SaveManager.has_character(p.name):
		SaveManager.save_character_progress(p.to_persistent_dict())


var _temps_sauvegarde: float = 0.0


func _process(delta: float) -> void:
	if est_client() and client != null and GameSimulation.cfg_sav_periodique:
		_temps_sauvegarde += delta
		if _temps_sauvegarde > GameSimulation.cfg_periode_sav:
			_temps_sauvegarde = 0.0
			sauver_heros_local()
	if est_client() and not _a_envoyer.is_empty() and peer != null \
			and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		# one batch per frame: paired orders stay together
		_recevoir_commandes.rpc_id(1, var_to_bytes(_a_envoyer))
		_a_envoyer.clear()
	if est_hote and Chargement.actif:
		_temps_chargement -= delta
		if _temps_chargement <= 0.0:
			_temps_chargement = 0.25
			annoncer_chargement(Chargement.progression)
	_lan(delta)


# ------------------------------------------------------------------ helpers
static func _compresser(v) -> PackedByteArray:
	var brut: PackedByteArray = var_to_bytes(v)
	var out := PackedByteArray()
	out.resize(4)
	out.encode_u32(0, brut.size())
	out.append_array(brut.compress(FileAccess.COMPRESSION_ZSTD))
	return out


static func _decompresser(octets: PackedByteArray):
	if octets.size() < 4:
		return null
	var taille: int = octets.decode_u32(0)
	return bytes_to_var(octets.slice(4).decompress(taille, FileAccess.COMPRESSION_ZSTD))


# ------------------------------------------------------------------ LAN list
## Start / stop listening for hosts on the local network (the lobby's list)
func ecouter_lan(oui: bool) -> void:
	if oui and _ecoute == null:
		_ecoute = PacketPeerUDP.new()
		if _ecoute.bind(PORT_DECOUVERTE) != OK:
			_ecoute = null
	elif not oui:
		_ecoute = null
		parties_lan.clear()


func _lan(delta: float) -> void:
	if _annonce != null and est_hote:
		_temps_annonce -= delta
		if _temps_annonce <= 0.0:
			_temps_annonce = 1.0
			var nom: String = noms[0] if not noms.is_empty() else "?"
			_annonce.put_packet(("%s|%s|%d|%d" % [SIGNATURE_LAN, nom, port, joueurs.size()]).to_utf8_buffer())
	if _ecoute != null:
		var change: bool = false
		while _ecoute.get_available_packet_count() > 0:
			var parts: PackedStringArray = _ecoute.get_packet().get_string_from_utf8().split("|")
			var ip: String = _ecoute.get_packet_ip()
			if parts.size() >= 4 and parts[0] == SIGNATURE_LAN:
				var cle: String = "%s:%s" % [ip, parts[2]]
				change = change or not parties_lan.has(cle)
				parties_lan[cle] = {"nom": parts[1], "ip": ip, "port": int(parts[2]), "joueurs": int(parts[3]), "vu": 0.0}
		for cle in parties_lan.keys():
			parties_lan[cle]["vu"] = float(parties_lan[cle]["vu"]) + delta
			if float(parties_lan[cle]["vu"]) > 4.0:
				parties_lan.erase(cle)
				change = true
		if change:
			joueurs_changes.emit()


# ------------------------------------------------------------------ UPnP
func _ouvrir_routeur() -> void:
	_fil_upnp = Thread.new()
	_fil_upnp.start(func() -> void:
		var u := UPNP.new()
		var texte: String
		if u.discover() == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway() \
				and u.add_port_mapping(port, port, "Vendetta", "UDP") == UPNP.UPNP_RESULT_SUCCESS:
			_upnp = u
			texte = "Routeur : port %d ouvert, adresse Internet %s" % [port, u.query_external_address()]
		else:
			texte = "Routeur : port non ouvert automatiquement (réseau local, ou ouvrez le port %d en UDP)" % port
		call_deferred("emit_signal", "etat", texte))


func _fermer_routeur() -> void:
	if _fil_upnp != null:
		_fil_upnp.wait_to_finish()
		_fil_upnp = null
	if _upnp != null:
		_upnp.delete_port_mapping(port, "UDP")
		_upnp = null


func _exit_tree() -> void:
	fermer()
