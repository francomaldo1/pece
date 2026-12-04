class_name PauseMenu
extends CanvasLayer

## Menú de pausa en partida (process_mode = PROCESS_MODE_ALWAYS) con acceso a Ajustes y Menú Principal.

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")
const SettingsPanelType = preload("res://scripts/ui/settings_panel.gd")
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"

signal restart_requested
signal main_menu_requested

@onready var pause_root: Control = $PauseRoot
@onready var backdrop_dimmer: ColorRect = $PauseRoot/BackdropDimmer
@onready var pause_panel: PanelContainer = $PauseRoot/CenterContainer/PausePanel
@onready var title_label: Label = $PauseRoot/CenterContainer/PausePanel/VBox/TitleLabel
@onready var subtitle_label: Label = $PauseRoot/CenterContainer/PausePanel/VBox/SubtitleLabel
@onready var resume_button: Button = $PauseRoot/CenterContainer/PausePanel/VBox/ResumeButton
@onready var restart_button: Button = $PauseRoot/CenterContainer/PausePanel/VBox/RestartButton
@onready var settings_button: Button = $PauseRoot/CenterContainer/PausePanel/VBox/SettingsButton
@onready var main_menu_button: Button = $PauseRoot/CenterContainer/PausePanel/VBox/MainMenuButton
@onready var settings_panel: SettingsPanelType = $PauseRoot/CenterContainer/SettingsPanel

var can_pause: bool = true
var is_open: bool = false

var _open_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS

	pause_root.visible = false
	pause_root.modulate.a = 0.0
	pause_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_panel.visible = true
	pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_panel.visible = false
	settings_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_apply_ocean_theme()

	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	settings_panel.back_requested.connect(_on_settings_back_requested)


func _unhandled_input(event: InputEvent) -> void:
	var is_esc_press: bool = event.is_action_pressed("ui_cancel")
	if not is_esc_press and event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		is_esc_press = key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE

	if not is_esc_press:
		return
	if not can_pause and not is_open:
		return

	if is_open and settings_panel.visible:
		AudioManager.play_sfx("ui_click")
		SettingsManager.save_settings()
		_show_pause_main_panel()
	else:
		toggle_pause()

	get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	set_paused(not is_open)


func set_paused(paused: bool) -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()

	is_open = paused
	Engine.time_scale = 1.0
	get_tree().paused = paused
	AudioManager.set_pause_muffled(paused)

	if paused:
		pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		pause_panel.visible = true
		pause_panel.modulate.a = 1.0
		settings_panel.visible = false
		settings_panel.modulate.a = 0.0
		pause_root.visible = true
		pause_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pause_root.modulate.a = 0.0
		pause_panel.pivot_offset = (pause_panel.size if pause_panel.size.x > 1.0 else pause_panel.custom_minimum_size) * 0.5
		pause_panel.scale = Vector2(0.95, 0.95)

		_open_tween = create_tween()
		_open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_open_tween.set_parallel(true)
		_open_tween.tween_property(pause_root, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(pause_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		resume_button.grab_focus()
	else:
		SettingsManager.save_settings()
		pause_root.visible = false
		pause_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pause_root.modulate.a = 0.0
		pause_panel.visible = true
		pause_panel.modulate.a = 1.0
		settings_panel.visible = false
		settings_panel.modulate.a = 0.0


func _apply_ocean_theme() -> void:
	pause_panel.add_theme_stylebox_override("panel", OceanUIThemeType.make_panel_style(12, 26.0, 24.0, 0.82))
	OceanUIThemeType.style_title_label(title_label)
	OceanUIThemeType.style_subtitle_label(subtitle_label)
	OceanUIThemeType.style_primary_button(resume_button)
	OceanUIThemeType.style_secondary_button(restart_button)
	OceanUIThemeType.style_secondary_button(settings_button)
	OceanUIThemeType.style_danger_button(main_menu_button)


func _show_pause_main_panel() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	pause_panel.visible = true
	pause_panel.modulate.a = 0.0
	pause_panel.scale = Vector2(0.97, 0.97)
	pause_panel.pivot_offset = (pause_panel.size if pause_panel.size.x > 1.0 else pause_panel.custom_minimum_size) * 0.5

	_open_tween = create_tween()
	_open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_open_tween.set_parallel(true)
	_open_tween.tween_property(pause_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(pause_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if settings_panel.visible:
		_open_tween.tween_property(settings_panel, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_open_tween.set_parallel(false)
	_open_tween.tween_callback(func() -> void: settings_panel.visible = false)
	resume_button.grab_focus()


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	set_paused(false)


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	set_paused(false)
	get_tree().paused = false
	Engine.time_scale = 1.0
	if restart_requested.get_connections().is_empty():
		get_tree().reload_current_scene()
	else:
		restart_requested.emit()


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_panel.sync_from_settings()
	settings_panel.visible = true
	settings_panel.modulate.a = 0.0
	settings_panel.scale = Vector2(0.97, 0.97)
	var st_size: Vector2 = settings_panel.size if settings_panel.size.x > 1.0 else settings_panel.custom_minimum_size
	settings_panel.pivot_offset = st_size * 0.5

	_open_tween = create_tween()
	_open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_open_tween.set_parallel(true)
	_open_tween.tween_property(settings_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(settings_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(pause_panel, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_open_tween.set_parallel(false)
	_open_tween.tween_callback(func() -> void: pause_panel.visible = false)
	settings_panel.focus_default()


func _on_settings_back_requested() -> void:
	_show_pause_main_panel()


func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	set_paused(false)
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_pause_muffled(false)
	AudioManager.set_hidden_muffled(false)
	if main_menu_requested.get_connections().is_empty():
		get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	else:
		main_menu_requested.emit()
