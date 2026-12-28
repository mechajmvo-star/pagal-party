extends Node

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _voice_players: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _last_voice_ms: int = 0
var _current_track: String = ""
var _music_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _voice_cache: Dictionary = {}
var _sfx_idx: int = 0
var _unlocked: bool = false

const SFX_PATHS := {
	"slap": "res://assets/audio/sfx_slap.wav",
	"slip": "res://assets/audio/sfx_slip.wav",
	"fall": "res://assets/audio/sfx_fall.wav",
	"explosion": "res://assets/audio/sfx_explosion.wav",
	"chicken": "res://assets/audio/sfx_chicken.wav",
	"laugh": "res://assets/audio/sfx_laugh.wav",
	"jump": "res://assets/audio/sfx_jump.wav",
	"coin": "res://assets/audio/sfx_coin.wav",
	"victory": "res://assets/audio/sfx_victory.wav",
	"tick": "res://assets/audio/sfx_tick.wav",
	"grab": "res://assets/audio/sfx_grab.wav",
	"throw": "res://assets/audio/sfx_throw.wav",
	"click": "res://assets/audio/sfx_click.wav",
}

const VOICE_PATHS := {
	"pagal": "res://assets/audio/vo_pagal.ogg",
	"khatra": "res://assets/audio/vo_khatra.ogg",
	"aiyo": "res://assets/audio/vo_aiyo.ogg",
	"winner": "res://assets/audio/vo_winner.ogg",
	"aiyoo": "res://assets/audio/vo_aiyoo.ogg",
	"kya_pagal": "res://assets/audio/vo_kya_pagal.ogg",
	"bhag_bhag": "res://assets/audio/vo_bhag_bhag.ogg",
	"babal": "res://assets/audio/vo_babal.ogg",
	"dhoka_bhayo": "res://assets/audio/vo_dhoka_bhayo.ogg",
	"oho": "res://assets/audio/vo_oho.ogg",
	"hait": "res://assets/audio/vo_hait.ogg",
	"bachau": "res://assets/audio/vo_bachau.ogg",
}

const VOICE_CALLOUTS := {
	"pagal": "PAGAL PARTY!",
	"khatra": "KHATRA!",
	"aiyo": "AIYOO!",
	"winner": "BABAL WINNER!",
	"aiyoo": "AIYOO!",
	"kya_pagal": "KYA PAGAL!",
	"bhag_bhag": "BHAG BHAG!",
	"babal": "BABAL!",
	"dhoka_bhayo": "DHOKA BHAYO!",
	"oho": "OHO!",
	"hait": "HAIT!",
	"bachau": "BACHAU!",
}

const EVENT_VOICES := {
	"slap_hit": ["kya_pagal", "oho", "khatra", "babal"],
	"slap_victim": ["aiyoo", "hait", "dhoka_bhayo"],
	"slip": ["aiyoo", "hait", "dhoka_bhayo"],
	"explosion": ["dhoka_bhayo", "aiyoo", "kya_pagal"],
	"bomb_pass": ["bhag_bhag", "bachau", "hait"],
	"grab": ["bachau", "aiyoo", "hait"],
	"throw": ["oho", "babal", "khatra"],
	"ko": ["dhoka_bhayo", "aiyoo", "kya_pagal"],
	"win": ["babal", "winner"],
	"emote": ["kya_pagal", "babal", "oho", "hait"],
	"start": ["pagal", "kya_pagal"],
}

const MUSIC_PATHS := {
	"menu": "res://assets/audio/music_menu.mp3",
	"party": "res://assets/audio/music_party.mp3",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.autoplay = false
	add_child(_music_player)
	_music_player.finished.connect(_on_music_finished)

	for i in range(2):
		var vp := AudioStreamPlayer.new()
		vp.autoplay = false
		add_child(vp)
		_voice_players.append(vp)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.autoplay = false
		add_child(p)
		_sfx_players.append(p)

	apply_volumes()


func _input(event: InputEvent) -> void:
	if not _unlocked and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey):
		if event.is_pressed():
			_unlocked = true
			if _current_track != "" and _music_player != null and not _music_player.playing:
				_music_player.play()


func apply_volumes() -> void:
	var m_vol: float = GameState.music_volume if GameState != null else 0.65
	var s_vol: float = GameState.sfx_volume if GameState != null else 0.85
	if _music_player != null:
		_music_player.volume_db = linear_to_db(maxf(m_vol * 0.40, 0.0001)) if m_vol > 0.01 else -80.0
	for vp in _voice_players:
		vp.volume_db = linear_to_db(maxf(s_vol * 1.15, 0.0001)) if s_vol > 0.01 else -80.0
	for p in _sfx_players:
		p.volume_db = linear_to_db(maxf(s_vol * 0.85, 0.0001)) if s_vol > 0.01 else -80.0


func play_music(track_name: String) -> void:
	if not MUSIC_PATHS.has(track_name):
		return
	if _current_track == track_name and _music_player.playing:
		return
	_current_track = track_name
	call_deferred("_start_music_deferred", track_name)


func _start_music_deferred(track_name: String) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or _current_track != track_name:
		return
	var stream: AudioStream = _music_cache.get(track_name, null)
	if stream == null:
		var path: String = MUSIC_PATHS[track_name]
		if ResourceLoader.exists(path):
			stream = load(path)
			_music_cache[track_name] = stream
	if stream != null:
		_music_player.stream = stream
		apply_volumes()
		_music_player.play()


func _on_music_finished() -> void:
	if is_inside_tree() and _current_track != "" and _music_player.stream != null:
		_music_player.play()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.08) -> void:
	if GameState.sfx_volume <= 0.01:
		return
	if not SFX_PATHS.has(sfx_name):
		return
	var stream: AudioStream = _sfx_cache.get(sfx_name, null)
	if stream == null:
		var path: String = SFX_PATHS[sfx_name]
		if ResourceLoader.exists(path):
			stream = load(path)
			_sfx_cache[sfx_name] = stream
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()


func play_voice(voice_name: String, force: bool = false) -> String:
	var callout: String = str(VOICE_CALLOUTS.get(voice_name, "AIYOO!"))
	if GameState.sfx_volume <= 0.01:
		return callout
	if not VOICE_PATHS.has(voice_name):
		return callout
	var now_ms := Time.get_ticks_msec()
	if not force and (now_ms - _last_voice_ms) < 550:
		return callout
	var stream: AudioStream = _voice_cache.get(voice_name, null)
	if stream == null:
		var path: String = VOICE_PATHS[voice_name]
		if ResourceLoader.exists(path):
			stream = load(path)
			_voice_cache[voice_name] = stream
	if stream == null:
		return callout
	_last_voice_ms = now_ms
	var vp: AudioStreamPlayer = _voice_players[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voice_players.size()
	vp.stream = stream
	vp.pitch_scale = randf_range(0.96, 1.07)
	vp.play()
	return callout


func play_comedy_voice(event_type: String, force: bool = false) -> String:
	var pool: Array = EVENT_VOICES.get(event_type, ["aiyoo"])
	var chosen: String = str(pool[randi() % pool.size()])
	return play_voice(chosen, force)
