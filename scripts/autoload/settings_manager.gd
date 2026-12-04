extends Node

## Gestor centralizado de preferencias de audio y pantalla (Autoload).
## Persiste automáticamente en user://settings.cfg mediante ConfigFile.

signal settings_changed

const SETTINGS_PATH: String = "user://settings.cfg"
const LEGACY_AUDIO_PATH: String = "user://audio_settings.cfg"
const AUDIO_SECTION: String = "audio"
const DISPLAY_SECTION: String = "display"

const BUS_NAMES: Array[StringName] = [&"Master", &"Music", &"Ambience", &"SFX"]
const BUS_KEYS: Dictionary = {
	&"Master": "master",
	&"Music": "music",
	&"Ambience": "ambience",
	&"SFX": "sfx",
}
const DEFAULT_VOLUMES: Dictionary = {
	&"Master": 1.0,
	&"Music": 0.65,
	&"Ambience": 0.60,
	&"SFX": 0.85,
}
const DEFAULT_FULLSCREEN: bool = false
const DEFAULT_VSYNC: bool = true

var _bus_volumes: Dictionary = {}
var _fullscreen: bool = DEFAULT_FULLSCREEN
var _vsync: bool = DEFAULT_VSYNC


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_all_settings()


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(SETTINGS_PATH)

	if err != OK:
		var legacy_cfg: ConfigFile = ConfigFile.new()
		var legacy_err: Error = legacy_cfg.load(LEGACY_AUDIO_PATH)
		for bus_name: StringName in BUS_NAMES:
			var def_vol: float = float(DEFAULT_VOLUMES.get(bus_name, 1.0))
			var loaded_vol: float = def_vol
			if legacy_err == OK:
				var legacy_key: String = String(bus_name)
				var lower_key: String = String(BUS_KEYS[bus_name])
				if legacy_cfg.has_section_key(AUDIO_SECTION, lower_key):
					loaded_vol = float(legacy_cfg.get_value(AUDIO_SECTION, lower_key, def_vol))
				elif legacy_cfg.has_section_key(AUDIO_SECTION, legacy_key):
					loaded_vol = float(legacy_cfg.get_value(AUDIO_SECTION, legacy_key, def_vol))
			_bus_volumes[bus_name] = clampf(loaded_vol, 0.0, 1.0)
		_fullscreen = DEFAULT_FULLSCREEN
		_vsync = DEFAULT_VSYNC
		save_settings()
		return

	for bus_name: StringName in BUS_NAMES:
		var key: String = String(BUS_KEYS[bus_name])
		var legacy_key: String = String(bus_name)
		var def_vol: float = float(DEFAULT_VOLUMES.get(bus_name, 1.0))
		var val: float = def_vol
		if cfg.has_section_key(AUDIO_SECTION, key):
			val = float(cfg.get_value(AUDIO_SECTION, key, def_vol))
		elif cfg.has_section_key(AUDIO_SECTION, legacy_key):
			val = float(cfg.get_value(AUDIO_SECTION, legacy_key, def_vol))
		_bus_volumes[bus_name] = clampf(val, 0.0, 1.0)

	_fullscreen = bool(cfg.get_value(DISPLAY_SECTION, "fullscreen", DEFAULT_FULLSCREEN))
	_vsync = bool(cfg.get_value(DISPLAY_SECTION, "vsync", DEFAULT_VSYNC))


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	for bus_name: StringName in BUS_NAMES:
		var key: String = String(BUS_KEYS[bus_name])
		cfg.set_value(AUDIO_SECTION, key, get_bus_volume(bus_name))
	cfg.set_value(DISPLAY_SECTION, "fullscreen", _fullscreen)
	cfg.set_value(DISPLAY_SECTION, "vsync", _vsync)
	cfg.save(SETTINGS_PATH)


func apply_all_settings() -> void:
	for bus_name: StringName in BUS_NAMES:
		_apply_bus_volume(bus_name, get_bus_volume(bus_name))
	_apply_fullscreen(_fullscreen)
	_apply_vsync(_vsync)
	settings_changed.emit()


func set_bus_volume(bus_name: StringName, linear_value: float, save_now: bool = true) -> void:
	var clamped: float = clampf(linear_value, 0.0, 1.0)
	_bus_volumes[bus_name] = clamped
	_apply_bus_volume(bus_name, clamped)
	if save_now:
		save_settings()
	settings_changed.emit()


func get_bus_volume(bus_name: StringName) -> float:
	if _bus_volumes.has(bus_name):
		return float(_bus_volumes[bus_name])
	return float(DEFAULT_VOLUMES.get(bus_name, 1.0))


func set_fullscreen(enabled: bool, save_now: bool = true) -> void:
	_fullscreen = enabled
	_apply_fullscreen(enabled)
	if save_now:
		save_settings()
	settings_changed.emit()


func is_fullscreen() -> bool:
	var cur_mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return (
		cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or cur_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


func set_vsync(enabled: bool, save_now: bool = true) -> void:
	_vsync = enabled
	_apply_vsync(enabled)
	if save_now:
		save_settings()
	settings_changed.emit()


func is_vsync_enabled() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED


func _apply_bus_volume(bus_name: StringName, linear_value: float) -> void:
	var clamped: float = clampf(linear_value, 0.0, 1.0)
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx >= 0:
		if clamped <= 0.0001:
			AudioServer.set_bus_mute(bus_idx, true)
			AudioServer.set_bus_volume_db(bus_idx, -80.0)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clamped))

	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("set_bus_volume"):
		audio_mgr.call("set_bus_volume", bus_name, clamped, false)


func _apply_fullscreen(enabled: bool) -> void:
	var cur_fs: bool = is_fullscreen()
	if enabled == cur_fs:
		return
	var target_mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(target_mode)


func _apply_vsync(enabled: bool) -> void:
	var target_vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != target_vsync:
		DisplayServer.window_set_vsync_mode(target_vsync)
