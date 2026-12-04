extends Node

## Gestor centralizado de audio (Autoload).
## Opera con carga segura: ignora archivos faltantes sin generar errores ni warnings.

const SETTINGS_PATH: String = "user://settings.cfg"
const LEGACY_SETTINGS_PATH: String = "user://audio_settings.cfg"
const SETTINGS_SECTION: String = "audio"
const AUDIO_BASE_DIR: String = "res://assets/audio/"
const SUPPORTED_EXTS: PackedStringArray = ["ogg", "wav", "mp3"]
const BUS_NAMES: Array[StringName] = [&"Master", &"Music", &"Ambience", &"SFX"]
const DEFAULT_VOLUMES: Dictionary = {
	&"Master": 1.0,
	&"Music": 0.65,
	&"Ambience": 0.60,
	&"SFX": 0.85,
}

const SFX_POOL_SIZE: int = 8
const LOWPASS_CUTOFF_OPEN_HZ: float = 20500.0
const LOWPASS_CUTOFF_PAUSED_HZ: float = 620.0
const LOWPASS_CUTOFF_HIDDEN_HZ: float = 720.0
const LOWPASS_CUTOFF_BOTH_HZ: float = 550.0
const FADE_SILENT_DB: float = -40.0

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next_index: int = 0

var _stream_cache: Dictionary = {}
var _bus_volumes: Dictionary = {}

var _current_music_name: String = ""
var _current_ambience_name: String = ""
var _music_stopping: bool = false
var _ambience_stopping: bool = false
var _music_tween: Tween
var _ambience_tween: Tween

var _is_paused_muffled: bool = false
var _is_hidden_muffled: bool = false
var _lowpass_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	load_settings()
	_reset_lowpass_filters()


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Music"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = &"Ambience"
	_ambience_player.finished.connect(_on_ambience_finished)
	add_child(_ambience_player)

	for i: int in range(SFX_POOL_SIZE):
		var sfx_player: AudioStreamPlayer = AudioStreamPlayer.new()
		sfx_player.name = "SfxPlayer_%d" % i
		sfx_player.bus = &"SFX"
		add_child(sfx_player)
		_sfx_pool.append(sfx_player)


func play_music(track_name: String, fade_duration: float = 0.8) -> void:
	_play_loop_channel(true, "music", track_name, fade_duration)


func stop_music(fade_duration: float = 0.6) -> void:
	_stop_loop_channel(true, fade_duration)


func play_ambience(track_name: String, fade_duration: float = 0.8) -> void:
	_play_loop_channel(false, "ambience", track_name, fade_duration)


func stop_ambience(fade_duration: float = 0.6) -> void:
	_stop_loop_channel(false, fade_duration)


func play_sfx(sfx_name: String, random_pitch: bool = false, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _load_audio_stream("sfx", sfx_name)
	if stream == null or _sfx_pool.is_empty():
		return

	var player: AudioStreamPlayer = _acquire_sfx_player()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(0.9, 1.15) if random_pitch else 1.0
	player.play()


func set_bus_volume(bus_name: StringName, linear_value: float, save_now: bool = true) -> void:
	var clamped: float = clampf(linear_value, 0.0, 1.0)
	_bus_volumes[bus_name] = clamped

	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx >= 0:
		if clamped <= 0.0001:
			AudioServer.set_bus_mute(bus_idx, true)
			AudioServer.set_bus_volume_db(bus_idx, -80.0)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clamped))

	if save_now:
		save_settings()


func get_bus_volume(bus_name: StringName) -> float:
	if _bus_volumes.has(bus_name):
		return float(_bus_volumes[bus_name])
	return float(DEFAULT_VOLUMES.get(bus_name, 1.0))


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	for bus_name: StringName in BUS_NAMES:
		var lower_key: String = String(bus_name).to_lower()
		cfg.set_value(SETTINGS_SECTION, lower_key, get_bus_volume(bus_name))
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(SETTINGS_PATH)
	if err != OK:
		err = cfg.load(LEGACY_SETTINGS_PATH)
	for bus_name: StringName in BUS_NAMES:
		var default_val: float = float(DEFAULT_VOLUMES.get(bus_name, 1.0))
		var val: float = default_val
		if err == OK:
			var lower_key: String = String(bus_name).to_lower()
			var legacy_key: String = String(bus_name)
			if cfg.has_section_key(SETTINGS_SECTION, lower_key):
				val = float(cfg.get_value(SETTINGS_SECTION, lower_key, default_val))
			elif cfg.has_section_key(SETTINGS_SECTION, legacy_key):
				val = float(cfg.get_value(SETTINGS_SECTION, legacy_key, default_val))
		set_bus_volume(bus_name, val, false)


func set_pause_muffled(muffled: bool) -> void:
	if _is_paused_muffled == muffled:
		return
	_is_paused_muffled = muffled
	_update_lowpass_filter()


func set_hidden_muffled(muffled: bool) -> void:
	if _is_hidden_muffled == muffled:
		return
	_is_hidden_muffled = muffled
	_update_lowpass_filter()


func _play_loop_channel(is_music: bool, subfolder: String, track_name: String, fade_duration: float) -> void:
	var player: AudioStreamPlayer = _music_player if is_music else _ambience_player
	var current_name: String = _current_music_name if is_music else _current_ambience_name
	var is_stopping: bool = _music_stopping if is_music else _ambience_stopping

	if current_name == track_name and player.playing and not is_stopping:
		return

	var stream: AudioStream = _load_audio_stream(subfolder, track_name)
	if stream == null:
		return

	_ensure_stream_loops(stream)

	if is_music:
		_current_music_name = track_name
		_music_stopping = false
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
	else:
		_current_ambience_name = track_name
		_ambience_stopping = false
		if _ambience_tween != null and _ambience_tween.is_valid():
			_ambience_tween.kill()

	var fade_in_sec: float = maxf(fade_duration, 0.0)
	if player.playing and fade_in_sec > 0.01:
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(player, "volume_db", FADE_SILENT_DB, minf(fade_in_sec * 0.45, 0.35)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(_start_stream_with_fade.bind(player, stream, fade_in_sec))
		if is_music:
			_music_tween = tw
		else:
			_ambience_tween = tw
	else:
		_start_stream_with_fade(player, stream, fade_in_sec)


func _start_stream_with_fade(player: AudioStreamPlayer, stream: AudioStream, fade_in_sec: float) -> void:
	player.stream = stream
	player.volume_db = FADE_SILENT_DB if fade_in_sec > 0.01 else 0.0
	player.play()
	if fade_in_sec > 0.01:
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(player, "volume_db", 0.0, fade_in_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if player == _music_player:
			_music_tween = tw
		else:
			_ambience_tween = tw


func _stop_loop_channel(is_music: bool, fade_duration: float) -> void:
	var player: AudioStreamPlayer = _music_player if is_music else _ambience_player
	if is_music:
		_current_music_name = ""
		_music_stopping = true
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
	else:
		_current_ambience_name = ""
		_ambience_stopping = true
		if _ambience_tween != null and _ambience_tween.is_valid():
			_ambience_tween.kill()

	if not player.playing:
		return

	if fade_duration <= 0.01:
		player.stop()
		return

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(player, "volume_db", FADE_SILENT_DB, fade_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		player.stop()
	)
	if is_music:
		_music_tween = tw
	else:
		_ambience_tween = tw


func _acquire_sfx_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _sfx_pool:
		if not player.playing:
			return player
	var chosen: AudioStreamPlayer = _sfx_pool[_sfx_next_index]
	_sfx_next_index = (_sfx_next_index + 1) % _sfx_pool.size()
	return chosen


func _load_audio_stream(subfolder: String, base_name: String) -> AudioStream:
	if base_name.is_empty():
		return null

	var cache_key: String = "%s/%s" % [subfolder, base_name]
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream

	var found_stream: AudioStream = null
	for ext: String in SUPPORTED_EXTS:
		var candidate_sub: String = "%s%s/%s.%s" % [AUDIO_BASE_DIR, subfolder, base_name, ext]
		if ResourceLoader.exists(candidate_sub):
			var res_sub: Resource = ResourceLoader.load(candidate_sub, "AudioStream")
			if res_sub is AudioStream:
				found_stream = res_sub as AudioStream
				break
		var candidate_root: String = "%s%s.%s" % [AUDIO_BASE_DIR, base_name, ext]
		if ResourceLoader.exists(candidate_root):
			var res_root: Resource = ResourceLoader.load(candidate_root, "AudioStream")
			if res_root is AudioStream:
				found_stream = res_root as AudioStream
				break

	_stream_cache[cache_key] = found_stream
	return found_stream


func _ensure_stream_loops(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		if wav.loop_end > wav.loop_begin:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD


func _reset_lowpass_filters() -> void:
	for bus_name: StringName in [&"Music", &"Ambience"]:
		var lp: AudioEffectLowPassFilter = _get_bus_lowpass(bus_name)
		if lp != null:
			lp.cutoff_hz = LOWPASS_CUTOFF_OPEN_HZ
		_set_bus_lowpass_enabled(bus_name, false)


func _update_lowpass_filter() -> void:
	if _lowpass_tween != null and _lowpass_tween.is_valid():
		_lowpass_tween.kill()

	var target_hz: float = LOWPASS_CUTOFF_OPEN_HZ
	var should_enable: bool = _is_paused_muffled or _is_hidden_muffled
	if _is_paused_muffled and _is_hidden_muffled:
		target_hz = LOWPASS_CUTOFF_BOTH_HZ
	elif _is_paused_muffled:
		target_hz = LOWPASS_CUTOFF_PAUSED_HZ
	elif _is_hidden_muffled:
		target_hz = LOWPASS_CUTOFF_HIDDEN_HZ

	var music_lp: AudioEffectLowPassFilter = _get_bus_lowpass(&"Music")
	var ambience_lp: AudioEffectLowPassFilter = _get_bus_lowpass(&"Ambience")
	if music_lp == null and ambience_lp == null:
		return

	if should_enable:
		_set_bus_lowpass_enabled(&"Music", true)
		_set_bus_lowpass_enabled(&"Ambience", true)

	_lowpass_tween = create_tween()
	_lowpass_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_lowpass_tween.set_parallel(true)
	if music_lp != null:
		_lowpass_tween.tween_property(music_lp, "cutoff_hz", target_hz, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if ambience_lp != null:
		_lowpass_tween.tween_property(ambience_lp, "cutoff_hz", target_hz, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if not should_enable:
		_lowpass_tween.set_parallel(false)
		_lowpass_tween.tween_callback(func() -> void:
			_set_bus_lowpass_enabled(&"Music", false)
			_set_bus_lowpass_enabled(&"Ambience", false)
		)


func _get_bus_lowpass(bus_name: StringName) -> AudioEffectLowPassFilter:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0 or AudioServer.get_bus_effect_count(bus_idx) == 0:
		return null
	return AudioServer.get_bus_effect(bus_idx, 0) as AudioEffectLowPassFilter


func _set_bus_lowpass_enabled(bus_name: StringName, enabled: bool) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx >= 0 and AudioServer.get_bus_effect_count(bus_idx) > 0:
		AudioServer.set_bus_effect_enabled(bus_idx, 0, enabled)


func _on_music_finished() -> void:
	if not _music_stopping and not _current_music_name.is_empty() and _music_player.stream != null:
		_music_player.play()


func _on_ambience_finished() -> void:
	if not _ambience_stopping and not _current_ambience_name.is_empty() and _ambience_player.stream != null:
		_ambience_player.play()
