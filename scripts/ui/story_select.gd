class_name StorySelect
extends PanelContainer

## Mapa Oceánico Interactivo para Modo Historia (carta batimétrica izquierda + ficha inspector derecha).

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")
const LevelDataType = preload("res://scripts/resources/level_data.gd")
const OceanMapCanvasType = preload("res://scripts/ui/ocean_map_canvas.gd")

signal level_selected(level_data: LevelDataType)
signal back_requested

@export var levels: Array[LevelDataType] = []

@onready var title_label: Label = $MainVBox/HeaderRow/HeaderTitles/TitleLabel
@onready var subtitle_label: Label = $MainVBox/HeaderRow/HeaderTitles/SubtitleLabel
@onready var header_tag_label: Label = $MainVBox/HeaderRow/HeaderTagLabel

@onready var map_panel: PanelContainer = $MainVBox/ContentSplit/MapPanel
@onready var map_area: Control = $MainVBox/ContentSplit/MapPanel/MapArea
@onready var map_canvas: OceanMapCanvasType = $MainVBox/ContentSplit/MapPanel/MapArea/MapCanvas
@onready var map_nodes_layer: Control = $MainVBox/ContentSplit/MapPanel/MapArea/MapNodesLayer

@onready var inspector_panel: PanelContainer = $MainVBox/ContentSplit/InspectorPanel
@onready var inspector_content: VBoxContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent
@onready var level_num_badge: PanelContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TopBadgeRow/LevelNumBadge
@onready var level_num_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TopBadgeRow/LevelNumBadge/LevelNumLabel
@onready var status_badge: PanelContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TopBadgeRow/StatusBadge
@onready var status_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TopBadgeRow/StatusBadge/StatusLabel
@onready var preview_frame: PanelContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/HeroRow/PreviewFrame
@onready var preview_texture: TextureRect = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/HeroRow/PreviewFrame/PreviewTexture
@onready var level_title_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/HeroRow/HeroTitleVBox/LevelTitleLabel
@onready var level_depth_tag: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/HeroRow/HeroTitleVBox/LevelDepthTag
@onready var description_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/DescriptionLabel

@onready var traits_header_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsHeaderLabel
@onready var traits_panel: PanelContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel
@onready var depth_key_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DepthKeyLabel
@onready var depth_value_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DepthValueLabel
@onready var species_key_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/SpeciesKeyLabel
@onready var species_value_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/SpeciesValueLabel
@onready var biome_key_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/BiomeKeyLabel
@onready var biome_value_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/BiomeValueLabel
@onready var difficulty_key_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DifficultyKeyLabel
@onready var diff_bar_1: Panel = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DifficultyRow/DiffBar1
@onready var diff_bar_2: Panel = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DifficultyRow/DiffBar2
@onready var diff_bar_3: Panel = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DifficultyRow/DiffBar3
@onready var difficulty_text_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/TraitsPanel/TraitsGrid/DifficultyRow/DifficultyTextLabel

@onready var predators_header_label: Label = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/PredatorsHeaderLabel
@onready var predators_flow: HFlowContainer = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/PredatorsFlow
@onready var play_button: Button = $MainVBox/ContentSplit/InspectorPanel/InspectorContent/PlayButton
@onready var back_button: Button = $MainVBox/FooterRow/BackButton
@onready var footer_hint_label: Label = $MainVBox/FooterRow/FooterHintLabel

var _map_nodes: Array[Dictionary] = []
var _selected_index: int = 0
var _pulse_tween: Tween
var _inspector_tween: Tween
var _play_hover_tween: Tween

var _play_active_normal: StyleBoxFlat
var _play_active_pressed: StyleBoxFlat
var _play_disabled_style: StyleBoxFlat

const PLAY_BASE_BG: Color = Color(0.055, 0.34, 0.48, 0.92)
const PLAY_BASE_BORDER: Color = Color(0.219608, 0.741176, 0.972549, 0.88)
const PLAY_HOVER_BG: Color = Color(0.085, 0.46, 0.63, 0.98)
const PLAY_HOVER_BORDER: Color = Color(0.133333, 0.827451, 0.933333, 1.0)
const PLAY_BASE_SHADOW: Color = Color(0.0, 0.02, 0.05, 0.36)
const PLAY_HOVER_SHADOW: Color = Color(0.133333, 0.827451, 0.933333, 0.28)


func _ready() -> void:
	_apply_theme()
	_setup_play_button()

	back_button.pressed.connect(_on_back_pressed)
	play_button.pressed.connect(_on_play_pressed)
	map_area.resized.connect(_layout_map_nodes)
	visibility_changed.connect(_on_visibility_changed)

	_rebuild_map_nodes()
	if not levels.is_empty():
		_select_level(0, true)
	call_deferred(&"_layout_map_nodes")


func set_levels(new_levels: Array[LevelDataType]) -> void:
	levels = new_levels
	_selected_index = 0
	if is_node_ready():
		_rebuild_map_nodes()
		if not levels.is_empty():
			_select_level(0, true)
		call_deferred(&"_layout_map_nodes")


func focus_default() -> void:
	if not levels.is_empty():
		_select_level(0, true)
		call_deferred(&"_layout_map_nodes")
	if not _map_nodes.is_empty():
		var first_btn: Button = _map_nodes[0]["button"] as Button
		if first_btn != null and is_instance_valid(first_btn):
			first_btn.grab_focus()
			return
	back_button.grab_focus()


func _apply_theme() -> void:
	# Contenedor exterior muy translúcido para que el océano 3D vivo siga visible detrás de la carta
	add_theme_stylebox_override("panel", OceanUIThemeType.make_panel_style(12, 22.0, 18.0, 0.24))

	var map_style: StyleBoxFlat = OceanUIThemeType.make_panel_style(12, 0.0, 0.0, 0.14)
	map_style.border_color = Color(0.219608, 0.741176, 0.972549, 0.40)
	map_style.shadow_size = 8
	map_panel.add_theme_stylebox_override("panel", map_style)

	inspector_panel.add_theme_stylebox_override("panel", OceanUIThemeType.make_panel_style(12, 20.0, 18.0, 0.84))
	preview_frame.add_theme_stylebox_override("panel", OceanUIThemeType.make_subpanel_style(10, 8.0, 6.0))
	traits_panel.add_theme_stylebox_override("panel", OceanUIThemeType.make_subpanel_style(10, 14.0, 10.0))

	OceanUIThemeType.style_title_label(title_label)
	OceanUIThemeType.style_subtitle_label(subtitle_label)
	OceanUIThemeType.style_section_header(header_tag_label)
	header_tag_label.add_theme_color_override("font_color", Color(0.580392, 0.823529, 0.921569, 0.88))

	OceanUIThemeType.style_title_label(level_title_label)
	OceanUIThemeType.style_subtitle_label(level_depth_tag)
	OceanUIThemeType.style_section_header(traits_header_label)
	OceanUIThemeType.style_section_header(predators_header_label)

	description_label.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
	description_label.add_theme_color_override("font_color", OceanUIThemeType.BODY_COLOR)

	for key_lbl: Label in [depth_key_label, species_key_label, biome_key_label, difficulty_key_label]:
		key_lbl.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
		key_lbl.add_theme_color_override("font_color", OceanUIThemeType.SUBTITLE_COLOR)

	for val_lbl: Label in [depth_value_label, species_value_label, biome_value_label]:
		val_lbl.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
		val_lbl.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR)

	difficulty_text_label.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	footer_hint_label.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
	footer_hint_label.add_theme_color_override("font_color", Color(0.580392, 0.823529, 0.921569, 0.78))

	OceanUIThemeType.style_secondary_button(back_button)


func _setup_play_button() -> void:
	_play_active_normal = StyleBoxFlat.new()
	_play_active_normal.bg_color = PLAY_BASE_BG
	_play_active_normal.border_color = PLAY_BASE_BORDER
	_play_active_normal.set_border_width_all(1)
	_play_active_normal.set_corner_radius_all(10)
	_play_active_normal.shadow_size = 10
	_play_active_normal.shadow_offset = Vector2(0.0, 3.0)
	_play_active_normal.shadow_color = PLAY_BASE_SHADOW
	_play_active_normal.content_margin_left = 24.0
	_play_active_normal.content_margin_top = 12.0
	_play_active_normal.content_margin_right = 24.0
	_play_active_normal.content_margin_bottom = 12.0

	_play_active_pressed = _play_active_normal.duplicate() as StyleBoxFlat
	_play_active_pressed.bg_color = Color(0.04, 0.25, 0.37, 0.98)
	_play_active_pressed.border_color = PLAY_HOVER_BORDER

	_play_disabled_style = StyleBoxFlat.new()
	_play_disabled_style.bg_color = Color(0.019608, 0.062745, 0.105882, 0.72)
	_play_disabled_style.border_color = Color(0.219608, 0.741176, 0.972549, 0.20)
	_play_disabled_style.set_border_width_all(1)
	_play_disabled_style.set_corner_radius_all(10)
	_play_disabled_style.content_margin_left = 24.0
	_play_disabled_style.content_margin_top = 12.0
	_play_disabled_style.content_margin_right = 24.0
	_play_disabled_style.content_margin_bottom = 12.0

	play_button.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	play_button.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR)
	play_button.add_theme_color_override("font_hover_color", Color.WHITE)
	play_button.add_theme_color_override("font_focus_color", Color.WHITE)
	play_button.add_theme_color_override("font_pressed_color", Color(0.82, 0.96, 1.0, 1.0))
	play_button.add_theme_color_override("font_disabled_color", Color(0.52, 0.68, 0.78, 0.72))

	play_button.mouse_entered.connect(_on_play_button_hover)
	play_button.mouse_exited.connect(_on_play_button_hover)
	play_button.focus_entered.connect(_on_play_button_hover)
	play_button.focus_exited.connect(_on_play_button_hover)


func _on_play_button_hover() -> void:
	if play_button.disabled:
		return
	if _play_hover_tween != null and _play_hover_tween.is_valid():
		_play_hover_tween.kill()
	var active: bool = play_button.is_hovered() or play_button.has_focus()
	_play_hover_tween = create_tween()
	_play_hover_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_play_hover_tween.set_parallel(true)
	_play_hover_tween.tween_property(_play_active_normal, "bg_color", PLAY_HOVER_BG if active else PLAY_BASE_BG, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_hover_tween.tween_property(_play_active_normal, "border_color", PLAY_HOVER_BORDER if active else PLAY_BASE_BORDER, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_hover_tween.tween_property(_play_active_normal, "shadow_color", PLAY_HOVER_SHADOW if active else PLAY_BASE_SHADOW, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _apply_play_button_state(is_playable: bool) -> void:
	if _play_hover_tween != null and _play_hover_tween.is_valid():
		_play_hover_tween.kill()

	if is_playable:
		play_button.disabled = false
		play_button.focus_mode = Control.FOCUS_ALL
		play_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		play_button.text = "Jugar"
		_play_active_normal.bg_color = PLAY_BASE_BG
		_play_active_normal.border_color = PLAY_BASE_BORDER
		_play_active_normal.shadow_color = PLAY_BASE_SHADOW
		play_button.add_theme_stylebox_override("normal", _play_active_normal)
		play_button.add_theme_stylebox_override("hover", _play_active_normal)
		play_button.add_theme_stylebox_override("focus", _play_active_normal)
		play_button.add_theme_stylebox_override("pressed", _play_active_pressed)
		play_button.add_theme_stylebox_override("disabled", _play_disabled_style)
	else:
		play_button.disabled = true
		play_button.focus_mode = Control.FOCUS_NONE
		play_button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		play_button.text = "Próximamente"
		play_button.add_theme_stylebox_override("normal", _play_disabled_style)
		play_button.add_theme_stylebox_override("hover", _play_disabled_style)
		play_button.add_theme_stylebox_override("focus", _play_disabled_style)
		play_button.add_theme_stylebox_override("pressed", _play_disabled_style)
		play_button.add_theme_stylebox_override("disabled", _play_disabled_style)


func _rebuild_map_nodes() -> void:
	_map_nodes.clear()
	for child: Node in map_nodes_layer.get_children():
		map_nodes_layer.remove_child(child)
		child.queue_free()

	for i: int in range(levels.size()):
		var level: LevelDataType = levels[i]
		if level == null:
			continue
		var entry: Dictionary = _create_map_node_widget(level, i)
		_map_nodes.append(entry)


func _create_map_node_widget(level: LevelDataType, index: int) -> Dictionary:
	var is_playable: bool = level.unlocked and not level.scene_path.is_empty()

	var root_ctrl: Control = Control.new()
	root_ctrl.name = "MapLevelNode_%d" % level.level_number
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_nodes_layer.add_child(root_ctrl)

	# Aro exterior pulsante animado con Tween cuando el nodo está seleccionado
	var pulse_ring: Panel = Panel.new()
	pulse_ring.name = "PulseRing"
	pulse_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pulse_ring.position = Vector2(-38.0, -38.0)
	pulse_ring.size = Vector2(76.0, 76.0)
	pulse_ring.pivot_offset = Vector2(38.0, 38.0)
	pulse_ring.visible = false
	var pulse_style: StyleBoxFlat = StyleBoxFlat.new()
	pulse_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	pulse_style.border_color = OceanUIThemeType.CYAN_HIGHLIGHT
	pulse_style.set_border_width_all(2)
	pulse_style.set_corner_radius_all(38)
	pulse_ring.add_theme_stylebox_override("panel", pulse_style)
	root_ctrl.add_child(pulse_ring)

	# Anillo fijo celeste brillante para indicar la selección activa
	var selected_ring: Panel = Panel.new()
	selected_ring.name = "SelectedRing"
	selected_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_ring.position = Vector2(-37.0, -37.0)
	selected_ring.size = Vector2(74.0, 74.0)
	selected_ring.visible = false
	var sel_style: StyleBoxFlat = StyleBoxFlat.new()
	sel_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sel_style.border_color = OceanUIThemeType.CYAN_ACCENT
	sel_style.set_border_width_all(3)
	sel_style.set_corner_radius_all(37)
	sel_style.shadow_size = 14
	sel_style.shadow_color = Color(0.133333, 0.827451, 0.933333, 0.45)
	selected_ring.add_theme_stylebox_override("panel", sel_style)
	root_ctrl.add_child(selected_ring)

	# Botón circular interactivo del nodo
	var base_bg: Color = Color(0.039216, 0.192157, 0.305882, 0.92) if is_playable else Color(0.015686, 0.07451, 0.129412, 0.88)
	var base_border: Color = Color(level.accent_color.r, level.accent_color.g, level.accent_color.b, 0.78) if is_playable else Color(0.219608, 0.741176, 0.972549, 0.32)
	var circle_style: StyleBoxFlat = StyleBoxFlat.new()
	circle_style.bg_color = base_bg
	circle_style.border_color = base_border
	circle_style.set_border_width_all(2)
	circle_style.set_corner_radius_all(32)
	circle_style.shadow_size = 12
	circle_style.shadow_offset = Vector2(0.0, 4.0)
	circle_style.shadow_color = Color(0.0, 0.02, 0.06, 0.56)

	var circle_pressed: StyleBoxFlat = circle_style.duplicate() as StyleBoxFlat
	circle_pressed.bg_color = base_bg.lightened(0.08)

	var node_btn: Button = Button.new()
	node_btn.name = "NodeButton"
	node_btn.position = Vector2(-32.0, -32.0)
	node_btn.size = Vector2(64.0, 64.0)
	node_btn.pivot_offset = Vector2(32.0, 32.0)
	node_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	node_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node_btn.focus_mode = Control.FOCUS_ALL
	node_btn.add_theme_stylebox_override("normal", circle_style)
	node_btn.add_theme_stylebox_override("hover", circle_style)
	node_btn.add_theme_stylebox_override("focus", circle_style)
	node_btn.add_theme_stylebox_override("pressed", circle_pressed)
	root_ctrl.add_child(node_btn)

	# Ícono del pez (si desbloqueado) o candado (si bloqueado)
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.name = "IconRect"
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.anchor_left = 0.0
	icon_rect.anchor_top = 0.0
	icon_rect.anchor_right = 1.0
	icon_rect.anchor_bottom = 1.0
	icon_rect.offset_left = 10.0
	icon_rect.offset_top = 10.0
	icon_rect.offset_right = -10.0
	icon_rect.offset_bottom = -10.0
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_playable and level.preview_texture != null:
		icon_rect.texture = level.preview_texture
		icon_rect.flip_h = true
	else:
		icon_rect.texture = OceanUIThemeType.create_lock_icon_texture()
		icon_rect.modulate = Color(0.84, 0.94, 1.0, 0.88)
	node_btn.add_child(icon_rect)

	# Insignia pequeña con número de nivel
	var num_pill: PanelContainer = PanelContainer.new()
	num_pill.name = "NumPill"
	num_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_pill.position = Vector2(42.0, -4.0)
	num_pill.custom_minimum_size = Vector2(22.0, 22.0)
	var pill_style: StyleBoxFlat = StyleBoxFlat.new()
	pill_style.bg_color = Color(0.055, 0.34, 0.48, 0.96) if is_playable else Color(0.02, 0.10, 0.18, 0.96)
	pill_style.border_color = OceanUIThemeType.CYAN_HIGHLIGHT if is_playable else Color(0.219608, 0.741176, 0.972549, 0.45)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(11)
	pill_style.content_margin_left = 4.0
	pill_style.content_margin_right = 4.0
	pill_style.content_margin_top = 1.0
	pill_style.content_margin_bottom = 1.0
	num_pill.add_theme_stylebox_override("panel", pill_style)
	node_btn.add_child(num_pill)

	var pill_lbl: Label = Label.new()
	pill_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_lbl.text = "%d" % level.level_number
	pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill_lbl.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	pill_lbl.add_theme_font_size_override("font_size", 10)
	pill_lbl.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR)
	num_pill.add_child(pill_lbl)

	# Etiqueta inferior con nombre y profundidad
	var caption_vbox: VBoxContainer = VBoxContainer.new()
	caption_vbox.name = "CaptionVBox"
	caption_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_vbox.position = Vector2(-94.0, 42.0)
	caption_vbox.size = Vector2(188.0, 38.0)
	caption_vbox.add_theme_constant_override("separation", 1)
	root_ctrl.add_child(caption_vbox)

	var name_lbl: Label = Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.text = level.title
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR if is_playable else Color(0.76, 0.88, 0.96, 0.90))
	name_lbl.add_theme_color_override("font_shadow_color", Color(0.015686, 0.070588, 0.121569, 0.95))
	name_lbl.add_theme_constant_override("shadow_offset_x", 0)
	name_lbl.add_theme_constant_override("shadow_offset_y", 2)
	caption_vbox.add_child(name_lbl)

	var depth_lbl: Label = Label.new()
	depth_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	depth_lbl.text = level.depth_range if not level.depth_range.is_empty() else "Profundidad desconocida"
	depth_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	depth_lbl.add_theme_font_override("font", OceanUIThemeType.get_regular_font())
	depth_lbl.add_theme_font_size_override("font_size", 11)
	depth_lbl.add_theme_color_override("font_color", OceanUIThemeType.SUBTITLE_COLOR)
	depth_lbl.add_theme_color_override("font_shadow_color", Color(0.015686, 0.070588, 0.121569, 0.90))
	depth_lbl.add_theme_constant_override("shadow_offset_x", 0)
	depth_lbl.add_theme_constant_override("shadow_offset_y", 1)
	caption_vbox.add_child(depth_lbl)

	node_btn.pressed.connect(_on_map_node_pressed.bind(index))
	node_btn.mouse_entered.connect(_on_map_node_mouse_entered.bind(index))
	node_btn.mouse_exited.connect(_on_map_node_hover.bind(index))
	node_btn.focus_entered.connect(_on_map_node_hover.bind(index))
	node_btn.focus_exited.connect(_on_map_node_hover.bind(index))

	return {
		"root": root_ctrl,
		"button": node_btn,
		"style": circle_style,
		"pulse_ring": pulse_ring,
		"selected_ring": selected_ring,
		"name_lbl": name_lbl,
		"base_bg": base_bg,
		"base_border": base_border,
		"is_playable": is_playable,
		"tween": null,
	}


func _on_map_node_mouse_entered(index: int) -> void:
	for i: int in range(_map_nodes.size()):
		if i != index:
			var other_btn: Button = _map_nodes[i]["button"] as Button
			if other_btn != null and other_btn.has_focus():
				other_btn.release_focus()
	_on_map_node_hover(index)


func _on_map_node_hover(index: int) -> void:
	if index < 0 or index >= _map_nodes.size():
		return
	var entry: Dictionary = _map_nodes[index]
	var btn: Button = entry["button"] as Button
	if btn == null or not is_instance_valid(btn):
		return

	var prev_tw: Tween = entry["tween"] as Tween
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	var is_selected: bool = (index == _selected_index)
	var is_hovered: bool = btn.is_hovered() or btn.has_focus()
	var style: StyleBoxFlat = entry["style"] as StyleBoxFlat
	var base_bg: Color = entry["base_bg"] as Color
	var base_border: Color = entry["base_border"] as Color

	var target_scale: Vector2 = Vector2(1.09, 1.09) if is_hovered else Vector2.ONE
	var target_bg: Color = base_bg.lightened(0.10) if is_hovered else base_bg
	var target_border: Color = OceanUIThemeType.CYAN_HIGHLIGHT if (is_hovered or is_selected) else base_border

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(btn, "scale", target_scale, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(style, "bg_color", target_bg, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(style, "border_color", target_border, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	entry["tween"] = tw


func _layout_map_nodes() -> void:
	var points: Array[Vector2] = []
	var unlocked_flags: Array[bool] = []

	for i: int in range(mini(_map_nodes.size(), levels.size())):
		var level: LevelDataType = levels[i]
		var entry: Dictionary = _map_nodes[i]
		var root_ctrl: Control = entry["root"] as Control
		var pos: Vector2 = map_canvas.compute_node_pixel_pos(level.map_anchor)
		root_ctrl.position = pos
		points.append(pos)
		unlocked_flags.append(level.unlocked and not level.scene_path.is_empty())

	map_canvas.set_route_data(points, unlocked_flags, _selected_index)


func _select_level(index: int, immediate: bool = false) -> void:
	if levels.is_empty():
		return
	_selected_index = clampi(index, 0, levels.size() - 1)
	var level: LevelDataType = levels[_selected_index]
	if level == null:
		return

	_update_node_selection_visuals()
	_layout_map_nodes()
	_restart_pulse_tween()

	if _inspector_tween != null and _inspector_tween.is_valid():
		_inspector_tween.kill()

	if immediate:
		_populate_inspector(level)
		inspector_content.modulate.a = 1.0
	else:
		_inspector_tween = create_tween()
		_inspector_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_inspector_tween.tween_property(inspector_content, "modulate:a", 0.0, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_inspector_tween.tween_callback(func() -> void: _populate_inspector(level))
		_inspector_tween.tween_property(inspector_content, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _update_node_selection_visuals() -> void:
	for i: int in range(_map_nodes.size()):
		var entry: Dictionary = _map_nodes[i]
		var selected_ring: Panel = entry["selected_ring"] as Panel
		var pulse_ring: Panel = entry["pulse_ring"] as Panel
		var style: StyleBoxFlat = entry["style"] as StyleBoxFlat
		var name_lbl: Label = entry["name_lbl"] as Label
		var is_sel: bool = (i == _selected_index)
		var is_playable: bool = bool(entry["is_playable"])

		selected_ring.visible = is_sel
		pulse_ring.visible = is_sel
		style.border_color = OceanUIThemeType.CYAN_HIGHLIGHT if is_sel else (entry["base_border"] as Color)
		name_lbl.add_theme_color_override(
			"font_color",
			OceanUIThemeType.CYAN_HIGHLIGHT if is_sel else (OceanUIThemeType.TITLE_COLOR if is_playable else Color(0.76, 0.88, 0.96, 0.90))
		)


func _restart_pulse_tween() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if not is_visible_in_tree():
		return
	if _selected_index < 0 or _selected_index >= _map_nodes.size():
		return

	var pulse_ring: Panel = _map_nodes[_selected_index]["pulse_ring"] as Panel
	if pulse_ring == null or not is_instance_valid(pulse_ring):
		return

	pulse_ring.visible = true
	pulse_ring.scale = Vector2(0.96, 0.96)
	pulse_ring.modulate.a = 0.85

	_pulse_tween = create_tween()
	_pulse_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_pulse_tween.set_loops()
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(pulse_ring, "scale", Vector2(1.42, 1.42), 1.45).from(Vector2(0.96, 0.96)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(pulse_ring, "modulate:a", 0.0, 1.45).from(0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse_tween.set_parallel(false)
	_pulse_tween.tween_interval(0.15)


func _populate_inspector(level: LevelDataType) -> void:
	var is_playable: bool = level.unlocked and not level.scene_path.is_empty()

	var num_bg: Color = Color(level.accent_color.r * 0.25, level.accent_color.g * 0.42, level.accent_color.b * 0.52, 0.90)
	var num_border: Color = Color(level.accent_color.r, level.accent_color.g, level.accent_color.b, 0.78) if is_playable else Color(0.219608, 0.741176, 0.972549, 0.34)
	level_num_badge.add_theme_stylebox_override("panel", OceanUIThemeType.make_badge_style(num_bg, num_border))
	level_num_label.text = "NIVEL %d" % level.level_number
	level_num_label.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	level_num_label.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR)

	var status_bg: Color = Color(0.06, 0.36, 0.34, 0.88) if is_playable else Color(0.03, 0.09, 0.15, 0.88)
	var status_border: Color = Color(0.42, 0.96, 0.82, 0.84) if is_playable else Color(0.219608, 0.741176, 0.972549, 0.28)
	status_badge.add_theme_stylebox_override("panel", OceanUIThemeType.make_badge_style(status_bg, status_border))
	status_label.text = "DISPONIBLE" if is_playable else "BLOQUEADO"
	status_label.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	status_label.add_theme_color_override(
		"font_color",
		Color(0.76, 1.0, 0.90, 1.0) if is_playable else OceanUIThemeType.SUBTITLE_COLOR
	)

	if is_playable and level.preview_texture != null:
		preview_texture.texture = level.preview_texture
		preview_texture.flip_h = true
		preview_texture.modulate = Color.WHITE
	else:
		preview_texture.texture = OceanUIThemeType.create_lock_icon_texture()
		preview_texture.flip_h = false
		preview_texture.modulate = Color(0.84, 0.94, 1.0, 0.88)

	level_title_label.text = level.title
	var depth_txt: String = level.depth_range if not level.depth_range.is_empty() else "—"
	level_depth_tag.text = "Profundidad · %s" % depth_txt
	description_label.text = level.description

	depth_value_label.text = depth_txt
	species_value_label.text = level.playable_species if not level.playable_species.is_empty() else "Por descubrir"
	biome_value_label.text = level.biome_trait if not level.biome_trait.is_empty() else "—"

	_update_difficulty_bars(level.difficulty)
	_populate_predator_pills(level.predators, is_playable)
	_apply_play_button_state(is_playable)


func _update_difficulty_bars(difficulty_val: int) -> void:
	var clamped_diff: int = clampi(difficulty_val, 1, 3)
	var active_col: Color = OceanUIThemeType.CYAN_HIGHLIGHT
	var label_txt: String = "Baja"
	if clamped_diff == 2:
		active_col = Color(0.96, 0.72, 0.24, 1.0)
		label_txt = "Media"
	elif clamped_diff == 3:
		active_col = Color(0.98, 0.44, 0.52, 1.0)
		label_txt = "Alta"

	var bars: Array[Panel] = [diff_bar_1, diff_bar_2, diff_bar_3]
	for i: int in range(bars.size()):
		var bar: Panel = bars[i]
		var lit: bool = i < clamped_diff
		var bar_style: StyleBoxFlat = StyleBoxFlat.new()
		bar_style.bg_color = active_col if lit else Color(0.03, 0.11, 0.18, 0.90)
		bar_style.border_color = active_col.lightened(0.2) if lit else Color(0.219608, 0.741176, 0.972549, 0.25)
		bar_style.set_border_width_all(1)
		bar_style.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("panel", bar_style)

	difficulty_text_label.text = label_txt
	difficulty_text_label.add_theme_color_override("font_color", active_col)


func _populate_predator_pills(predator_names: PackedStringArray, is_playable: bool) -> void:
	for child: Node in predators_flow.get_children():
		predators_flow.remove_child(child)
		child.queue_free()

	var items: PackedStringArray = predator_names if not predator_names.is_empty() else PackedStringArray(["???"])
	for raw_name: String in items:
		var is_unknown: bool = (raw_name == "???" or not is_playable)
		var pill: PanelContainer = PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_col: Color = Color(0.03, 0.10, 0.17, 0.86) if is_unknown else Color(0.18, 0.08, 0.14, 0.84)
		var border_col: Color = Color(0.219608, 0.741176, 0.972549, 0.30) if is_unknown else Color(0.96, 0.46, 0.44, 0.56)
		var pill_style: StyleBoxFlat = OceanUIThemeType.make_badge_style(bg_col, border_col)
		pill_style.content_margin_left = 10.0
		pill_style.content_margin_right = 10.0
		pill_style.content_margin_top = 4.0
		pill_style.content_margin_bottom = 4.0
		pill.add_theme_stylebox_override("panel", pill_style)

		var lbl: Label = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = raw_name
		lbl.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override(
			"font_color",
			OceanUIThemeType.SUBTITLE_COLOR if is_unknown else Color(1.0, 0.88, 0.86, 1.0)
		)
		pill.add_child(lbl)
		predators_flow.add_child(pill)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		call_deferred(&"_layout_map_nodes")
		_restart_pulse_tween()
	elif _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()


func _on_map_node_pressed(index: int) -> void:
	AudioManager.play_sfx("ui_click")
	_select_level(index, false)


func _on_play_pressed() -> void:
	if _selected_index < 0 or _selected_index >= levels.size():
		return
	var level: LevelDataType = levels[_selected_index]
	if level == null or not level.unlocked or level.scene_path.is_empty():
		return
	AudioManager.play_sfx("ui_click")
	level_selected.emit(level)


func _on_back_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	back_requested.emit()
