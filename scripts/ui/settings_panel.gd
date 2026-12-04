class_name SettingsPanel
extends PanelContainer

## Panel de Ajustes reutilizable (AudioServer + DisplayServer + VSync) persistido en user://settings.cfg.

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")

signal back_requested

@onready var title_label: Label = $VBox/TitleLabel
@onready var subtitle_label: Label = $VBox/SubtitleLabel

@onready var audio_section_panel: PanelContainer = $VBox/AudioSectionPanel
@onready var audio_header_label: Label = $VBox/AudioSectionPanel/AudioVBox/AudioHeaderLabel
@onready var master_name_label: Label = $VBox/AudioSectionPanel/AudioVBox/MasterRow/Label
@onready var master_slider: HSlider = $VBox/AudioSectionPanel/AudioVBox/MasterRow/Slider
@onready var master_value_label: Label = $VBox/AudioSectionPanel/AudioVBox/MasterRow/ValueLabel

@onready var music_name_label: Label = $VBox/AudioSectionPanel/AudioVBox/MusicRow/Label
@onready var music_slider: HSlider = $VBox/AudioSectionPanel/AudioVBox/MusicRow/Slider
@onready var music_value_label: Label = $VBox/AudioSectionPanel/AudioVBox/MusicRow/ValueLabel

@onready var ambience_name_label: Label = $VBox/AudioSectionPanel/AudioVBox/AmbienceRow/Label
@onready var ambience_slider: HSlider = $VBox/AudioSectionPanel/AudioVBox/AmbienceRow/Slider
@onready var ambience_value_label: Label = $VBox/AudioSectionPanel/AudioVBox/AmbienceRow/ValueLabel

@onready var sfx_name_label: Label = $VBox/AudioSectionPanel/AudioVBox/SfxRow/Label
@onready var sfx_slider: HSlider = $VBox/AudioSectionPanel/AudioVBox/SfxRow/Slider
@onready var sfx_value_label: Label = $VBox/AudioSectionPanel/AudioVBox/SfxRow/ValueLabel

@onready var display_section_panel: PanelContainer = $VBox/DisplaySectionPanel
@onready var display_header_label: Label = $VBox/DisplaySectionPanel/DisplayVBox/DisplayHeaderLabel
@onready var fullscreen_label: Label = $VBox/DisplaySectionPanel/DisplayVBox/FullscreenRow/Label
@onready var fullscreen_toggle: CheckButton = $VBox/DisplaySectionPanel/DisplayVBox/FullscreenRow/Toggle
@onready var vsync_label: Label = $VBox/DisplaySectionPanel/DisplayVBox/VsyncRow/Label
@onready var vsync_toggle: CheckButton = $VBox/DisplaySectionPanel/DisplayVBox/VsyncRow/Toggle

@onready var back_button: Button = $VBox/BackButton

var _audio_rows: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_audio_rows = [
		{"bus": &"Master", "slider": master_slider, "name": master_name_label, "val": master_value_label},
		{"bus": &"Music", "slider": music_slider, "name": music_name_label, "val": music_value_label},
		{"bus": &"Ambience", "slider": ambience_slider, "name": ambience_name_label, "val": ambience_value_label},
		{"bus": &"SFX", "slider": sfx_slider, "name": sfx_name_label, "val": sfx_value_label},
	]
	_apply_theme()
	_connect_controls()
	sync_from_settings()


func sync_from_settings() -> void:
	for row: Dictionary in _audio_rows:
		var slider: HSlider = row["slider"] as HSlider
		var bus_name: StringName = row["bus"] as StringName
		var val_lbl: Label = row["val"] as Label
		var vol: float = SettingsManager.get_bus_volume(bus_name)
		slider.set_value_no_signal(vol)
		val_lbl.text = "%d%%" % roundi(vol * 100.0)

	var fs_enabled: bool = SettingsManager.is_fullscreen()
	fullscreen_toggle.set_pressed_no_signal(fs_enabled)
	fullscreen_toggle.text = "Activada" if fs_enabled else "Desactivada"

	var vsync_enabled: bool = SettingsManager.is_vsync_enabled()
	vsync_toggle.set_pressed_no_signal(vsync_enabled)
	vsync_toggle.text = "Activado" if vsync_enabled else "Desactivado"


func focus_default() -> void:
	master_slider.grab_focus()


func _apply_theme() -> void:
	add_theme_stylebox_override("panel", OceanUIThemeType.make_panel_style(12, 26.0, 22.0, 0.82))
	audio_section_panel.add_theme_stylebox_override("panel", OceanUIThemeType.make_subpanel_style(12, 16.0, 12.0))
	display_section_panel.add_theme_stylebox_override("panel", OceanUIThemeType.make_subpanel_style(12, 16.0, 12.0))

	OceanUIThemeType.style_title_label(title_label)
	OceanUIThemeType.style_subtitle_label(subtitle_label)
	OceanUIThemeType.style_section_header(audio_header_label)
	OceanUIThemeType.style_section_header(display_header_label)

	for row: Dictionary in _audio_rows:
		var name_lbl: Label = row["name"] as Label
		var val_lbl: Label = row["val"] as Label
		var slider: HSlider = row["slider"] as HSlider
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
		name_lbl.add_theme_color_override("font_color", OceanUIThemeType.BODY_COLOR)
		val_lbl.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
		val_lbl.add_theme_color_override("font_color", OceanUIThemeType.VALUE_COLOR)
		OceanUIThemeType.style_slider(slider)

	fullscreen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fullscreen_label.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
	fullscreen_label.add_theme_color_override("font_color", OceanUIThemeType.BODY_COLOR)
	vsync_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vsync_label.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
	vsync_label.add_theme_color_override("font_color", OceanUIThemeType.BODY_COLOR)
	OceanUIThemeType.style_toggle_button(fullscreen_toggle)
	OceanUIThemeType.style_toggle_button(vsync_toggle)
	OceanUIThemeType.style_primary_button(back_button)


func _connect_controls() -> void:
	for row: Dictionary in _audio_rows:
		var slider: HSlider = row["slider"] as HSlider
		var bus_name: StringName = row["bus"] as StringName
		var val_lbl: Label = row["val"] as Label
		slider.value_changed.connect(_on_audio_slider_changed.bind(bus_name, val_lbl))
		slider.drag_ended.connect(_on_audio_slider_drag_ended.bind(bus_name))

	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	back_button.pressed.connect(_on_back_pressed)


func _on_audio_slider_changed(value: float, bus_name: StringName, val_lbl: Label) -> void:
	SettingsManager.set_bus_volume(bus_name, value, false)
	val_lbl.text = "%d%%" % roundi(value * 100.0)


func _on_audio_slider_drag_ended(_value_changed: bool, bus_name: StringName) -> void:
	SettingsManager.save_settings()
	if bus_name == &"SFX":
		AudioManager.play_sfx("ui_click")


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("ui_click")
	SettingsManager.set_fullscreen(toggled_on, true)
	fullscreen_toggle.text = "Activada" if toggled_on else "Desactivada"


func _on_vsync_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("ui_click")
	SettingsManager.set_vsync(toggled_on, true)
	vsync_toggle.text = "Activado" if toggled_on else "Desactivado"


func _on_back_pressed() -> void:
	SettingsManager.save_settings()
	AudioManager.play_sfx("ui_click")
	back_requested.emit()
