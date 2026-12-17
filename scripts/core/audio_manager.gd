class_name VendettaAudio
extends Node
## Faithful audio manager matching VB6 ClsPerMusique & ClsPerSon:
## - Single DirectSound-style stream player per WAV sound (no self-stacking/clipping)
## - Music & SFX buses routed through a Master limiter to prevent mix clipping
## - ClsPerMusique mood state machine with MusiqueFacultative (optional) & Boss protection
## - Clean static facade (VendettaAudio.*) and leak-free shutdown in _exit_tree()

static var instance: VendettaAudio = null

var music_enabled: bool = true
var sfx_enabled: bool = true
var music_volume_db: float = -6.0
var sfx_volume_db: float = -4.0

var _sfx_players_by_key: Dictionary = {}  # lower_filename -> AudioStreamPlayer
var _sfx_cache: Dictionary = {}           # lower_filename -> AudioStream
var _sfx_last_played: Dictionary = {}     # lower_filename -> msec (for UI click debounce)

var _music_player: AudioStreamPlayer
var _current_mood: String = ""
var _desired_mood: String = ""
var _last_track_path: String = ""

const CLICK_DEBOUNCE_MS: int = 45


func _enter_tree() -> void:
	instance = self


func _ready() -> void:
	_setup_audio_buses()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = music_volume_db
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)


func _exit_tree() -> void:
	_cleanup_audio()
	if instance == self:
		instance = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_cleanup_audio()


func _cleanup_audio() -> void:
	if _music_player != null:
		if _music_player.playing:
			_music_player.stop()
		_music_player.stream = null
	for p in _sfx_players_by_key.values():
		if p is AudioStreamPlayer:
			var ap: AudioStreamPlayer = p
			if ap.playing:
				ap.stop()
			ap.stream = null
	_sfx_players_by_key.clear()
	_sfx_cache.clear()
	_sfx_last_played.clear()


func _setup_audio_buses() -> void:
	var music_idx: int = AudioServer.get_bus_index("Music")
	if music_idx == -1:
		AudioServer.add_bus()
		music_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(music_idx, "Music")
		AudioServer.set_bus_send(music_idx, "Master")

	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx == -1:
		AudioServer.add_bus()
		sfx_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(sfx_idx, "SFX")
		AudioServer.set_bus_send(sfx_idx, "Master")

	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var has_limiter: bool = false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -0.5
			lim.threshold_db = -1.0
			AudioServer.add_bus_effect(master_idx, lim)


func _get_game_db() -> Node:
	var st: SceneTree = get_tree()
	if st != null and st.root != null:
		return st.root.get_node_or_null("GameDB")
	return null


static func get_singleton() -> VendettaAudio:
	if instance != null and is_instance_valid(instance):
		return instance
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var st: SceneTree = ml
		if st.root != null:
			var node: Node = st.root.get_node_or_null("AudioManager")
			if node is VendettaAudio:
				instance = node
				return instance
	return null


static func apply_settings(m_enabled: bool, s_enabled: bool, m_vol_db: float, s_vol_db: float) -> void:
	var mgr: VendettaAudio = get_singleton()
	if mgr != null:
		mgr._apply_settings(m_enabled, s_enabled, m_vol_db, s_vol_db)


static func play_sfx(filename: String, restart_if_playing: bool = false) -> void:
	var mgr: VendettaAudio = get_singleton()
	if mgr != null:
		mgr._play_sfx(filename, restart_if_playing)


static func play_effect_sfx(effect_idx: int) -> void:
	var mgr: VendettaAudio = get_singleton()
	if mgr != null:
		mgr._play_effect_sfx(effect_idx)


static func play_music_mood(mood: String, optional: bool = false, force_restart: bool = false) -> void:
	var mgr: VendettaAudio = get_singleton()
	if mgr != null:
		mgr._play_music_mood(mood, optional, force_restart)


static func stop_music() -> void:
	var mgr: VendettaAudio = get_singleton()
	if mgr != null:
		mgr._stop_music()


func _apply_settings(m_enabled: bool, s_enabled: bool, m_vol_db: float, s_vol_db: float) -> void:
	music_enabled = m_enabled
	sfx_enabled = s_enabled
	music_volume_db = m_vol_db
	sfx_volume_db = s_vol_db
	if _music_player != null:
		_music_player.volume_db = music_volume_db
		if not music_enabled:
			if _music_player.playing:
				_music_player.stop()
			_music_player.stream = null
			_current_mood = ""
		elif not _music_player.playing and not _desired_mood.is_empty():
			_play_music_mood(_desired_mood, false, true)
	for p in _sfx_players_by_key.values():
		if p is AudioStreamPlayer:
			var ap: AudioStreamPlayer = p
			ap.volume_db = sfx_volume_db
			if not sfx_enabled and ap.playing:
				ap.stop()


func _play_sfx(filename: String, restart_if_playing: bool = false) -> void:
	if not sfx_enabled or filename.is_empty():
		return
	var key: String = filename.get_file().to_lower()
	var player: AudioStreamPlayer = null
	if _sfx_players_by_key.has(key):
		player = _sfx_players_by_key[key] as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = "SFX"
		player.volume_db = sfx_volume_db
		add_child(player)
		_sfx_players_by_key[key] = player

	if player.playing:
		if not restart_if_playing:
			# DirectSound DSBPLAY_DEFAULT: do not restart or stack the same sound on itself
			return
		var now: int = Time.get_ticks_msec()
		if _sfx_last_played.has(key) and now - int(_sfx_last_played[key]) < CLICK_DEBOUNCE_MS:
			return
		_sfx_last_played[key] = now
	else:
		_sfx_last_played[key] = Time.get_ticks_msec()

	var stream: AudioStream = _get_sfx_stream(key)
	if stream == null:
		return
	player.volume_db = sfx_volume_db
	player.stream = stream
	player.play()


func _play_effect_sfx(effect_idx: int) -> void:
	if not sfx_enabled or effect_idx < 0:
		return
	var db: Node = _get_game_db()
	if db == null:
		return
	var effs_v: Variant = db.get("effects")
	if not (effs_v is Array):
		return
	var effs: Array = effs_v
	if effect_idx >= effs.size():
		return
	var eff_v: Variant = effs[effect_idx]
	if eff_v is Dictionary:
		var eff: Dictionary = eff_v
		var snd: String = str(eff.get("sound", ""))
		if not snd.is_empty():
			_play_sfx(snd, false)


func _get_sfx_stream(key: String) -> AudioStream:
	if _sfx_cache.has(key):
		return _sfx_cache[key] as AudioStream
	var db: Node = _get_game_db()
	if db == null:
		return null
	var res_path: String = str(db.call("resolve_sound", key))
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	var st: AudioStream = load(res_path) as AudioStream
	if st != null:
		_sfx_cache[key] = st
	return st


func _play_music_mood(mood: String, optional: bool = false, force_restart: bool = false) -> void:
	var mood_low: String = mood.to_lower()
	_desired_mood = mood_low
	# ClsPerMusique.cls:233-235 — Combat does not cancel Boss music
	if _current_mood == "boss" and mood_low == "combat":
		optional = true
	if not music_enabled:
		return
	var is_playing: bool = _music_player != null and _music_player.playing
	var should_switch: bool = force_restart or (not is_playing) or (mood_low != _current_mood and not optional)
	if not should_switch:
		return
	var db: Node = _get_game_db()
	if db == null:
		return
	var tracks_v: Variant = db.call("list_music", mood_low)
	if not (tracks_v is Array):
		return
	var tracks: Array = tracks_v
	if tracks.is_empty():
		return
	var chosen: String = str(tracks[randi() % tracks.size()])
	if tracks.size() > 1 and chosen == _last_track_path:
		chosen = str(tracks[(tracks.find(chosen) + 1) % tracks.size()])
	_current_mood = mood_low
	_play_music_file(chosen)


func _play_music_file(res_path: String) -> void:
	if not music_enabled or res_path.is_empty() or _music_player == null:
		return
	if not ResourceLoader.exists(res_path):
		return
	var st: AudioStream = load(res_path) as AudioStream
	if st == null:
		return
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = false
	_last_track_path = res_path
	_music_player.volume_db = music_volume_db
	_music_player.stream = st
	_music_player.play()


func _stop_music() -> void:
	_current_mood = ""
	_desired_mood = ""
	if _music_player != null:
		if _music_player.playing:
			_music_player.stop()
		_music_player.stream = null


func _on_music_finished() -> void:
	var next_mood: String = _desired_mood if not _desired_mood.is_empty() else _current_mood
	if music_enabled and not next_mood.is_empty():
		_play_music_mood(next_mood, false, true)
