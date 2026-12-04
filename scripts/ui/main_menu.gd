class_name MainMenu
extends Control

## Menú Principal asimétrico con acuario 3D en tiempo real, botones animados con Tween
## y transiciones suaves hacia Modo Historia y Ajustes.

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")
const LevelDataType = preload("res://scripts/resources/level_data.gd")
const StorySelectType = preload("res://scripts/ui/story_select.gd")
const SettingsPanelType = preload("res://scripts/ui/settings_panel.gd")

const FISH_3D_SCENE: PackedScene = preload("res://scenes/fish/fish_3d_viewport.tscn")
const SWAY_SHADER: Shader = preload("res://assets/shaders/underwater_sway.gdshader")
const BUBBLE_CLIP_SHADER: Shader = preload("res://assets/shaders/bubble_surface_clip.gdshader")

const TEX_ROCK_01: Texture2D = preload("res://assets/environment/rock_01.png")
const TEX_ROCK_02: Texture2D = preload("res://assets/environment/rock_02.png")
const TEX_KELP_01: Texture2D = preload("res://assets/environment/kelp_01.png")
const TEX_KELP_02: Texture2D = preload("res://assets/environment/kelp_02.png")
const TEX_CORAL_01: Texture2D = preload("res://assets/environment/coral_01.png")

const TEX_CLOWNFISH_01: Texture2D = preload("res://assets/fish/clownfish/clownfish_01.png")
const TEX_LIONFISH_01: Texture2D = preload("res://assets/predators/lionfish.png")
const TEX_NAPOLEON: Texture2D = preload("res://assets/predators/napoleon.png")
const TEX_SHARK: Texture2D = preload("res://assets/predators/blacktip_shark.png")

enum MenuView {
	MAIN,
	STORY,
	SETTINGS,
}

@export var game_title: String = "PECES"
@export var game_subtitle: String = "Sobreviví, crecé y evolucioná en el arrecife"

@onready var ambient_world: Node2D = $AmbientWorld
@onready var left_hero_margin: MarginContainer = $LeftHeroMargin
@onready var eyebrow_label: Label = $LeftHeroMargin/HeroVBox/EyebrowLabel
@onready var title_label: Label = $LeftHeroMargin/HeroVBox/TitleLabel
@onready var subtitle_label: Label = $LeftHeroMargin/HeroVBox/SubtitleLabel
@onready var accent_rule: ColorRect = $LeftHeroMargin/HeroVBox/AccentRule
@onready var story_button: Button = $LeftHeroMargin/HeroVBox/ButtonsVBox/StorySlot/StoryButton
@onready var settings_button: Button = $LeftHeroMargin/HeroVBox/ButtonsVBox/SettingsSlot/SettingsButton
@onready var quit_button: Button = $LeftHeroMargin/HeroVBox/ButtonsVBox/QuitSlot/QuitButton
@onready var subview_dimmer: ColorRect = $SubViewDimmer
@onready var story_select: StorySelectType = $OverlayCenter/StorySelect
@onready var settings_panel: SettingsPanelType = $OverlayCenter/SettingsPanel

var _current_view: int = MenuView.MAIN
var _view_tween: Tween
var _button_configs: Dictionary = {}
var _aquarium_fish: Array[Dictionary] = []
var _god_ray_shafts: Array[Dictionary] = []
var _edge_props: Array[Dictionary] = []
var _bubble_specs: Array[Dictionary] = []
var _schools_layer: Node2D
var _god_rays_layer: Node2D
var _aquarium_layer: Node2D
var _reef_edges_layer: Node2D
var _particles_layer: Node2D
var _marine_snow: GPUParticles2D
var _distant_schools: DistantFishSchools
var _beam_tex: ImageTexture
var _elapsed: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_pause_muffled(false)
	AudioManager.set_hidden_muffled(false)
	AudioManager.play_ambience("underwater_loop")
	AudioManager.play_music("reef_theme")

	title_label.text = game_title
	subtitle_label.text = game_subtitle
	subview_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_apply_ocean_theme()
	_setup_animated_buttons()
	_connect_signals()
	_show_view(MenuView.MAIN, true)
	_build_ambient_marine_life()


func _process(delta: float) -> void:
	_elapsed += delta
	_update_god_rays()
	_update_3d_aquarium(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _current_view == MenuView.MAIN:
		return

	var is_esc: bool = event.is_action_pressed("ui_cancel")
	if not is_esc and event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		is_esc = key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE

	if is_esc:
		AudioManager.play_sfx("ui_click")
		if _current_view == MenuView.SETTINGS:
			SettingsManager.save_settings()
		_show_view(MenuView.MAIN)
		get_viewport().set_input_as_handled()


func _apply_ocean_theme() -> void:
	eyebrow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_label.add_theme_font_override("font", OceanUIThemeType.get_semibold_font())
	eyebrow_label.add_theme_color_override("font_color", Color(0.219608, 0.741176, 0.972549, 0.92))
	OceanUIThemeType.style_title_label(title_label, true)
	OceanUIThemeType.style_subtitle_label(subtitle_label)
	accent_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_rule.color = Color(0.219608, 0.741176, 0.972549, 0.78)


func _setup_animated_buttons() -> void:
	_setup_single_menu_button(
		story_button,
		true,
		Color(0.055, 0.30, 0.43, 0.88),
		Color(0.219608, 0.741176, 0.972549, 0.82),
		Color(0.085, 0.43, 0.59, 0.96),
		Color(0.133333, 0.827451, 0.933333, 1.0),
		Color(0.133333, 0.827451, 0.933333, 1.0),
		0.60
	)
	_setup_single_menu_button(
		settings_button,
		false,
		Color(0.027451, 0.12549, 0.211765, 0.74),
		Color(0.219608, 0.741176, 0.972549, 0.38),
		Color(0.054902, 0.235294, 0.360784, 0.92),
		Color(0.219608, 0.741176, 0.972549, 0.95),
		Color(0.219608, 0.741176, 0.972549, 1.0),
		0.0
	)
	_setup_single_menu_button(
		quit_button,
		false,
		Color(0.024, 0.110, 0.188, 0.70),
		Color(0.219608, 0.741176, 0.972549, 0.32),
		Color(0.068, 0.20, 0.31, 0.90),
		Color(0.133333, 0.827451, 0.933333, 0.88),
		Color(0.133333, 0.827451, 0.933333, 1.0),
		0.0
	)


func _setup_single_menu_button(
	btn: Button,
	is_primary: bool,
	base_bg: Color,
	base_border: Color,
	hover_bg: Color,
	hover_border: Color,
	indicator_col: Color,
	rest_indicator_alpha: float
) -> void:
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_style: StyleBoxFlat = OceanUIThemeType.make_menu_button_style(base_bg, base_border, 10)
	normal_style.content_margin_left = 26.0
	normal_style.content_margin_right = 24.0
	normal_style.content_margin_top = 12.0
	normal_style.content_margin_bottom = 12.0

	var pressed_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = hover_bg.darkened(0.20)
	pressed_style.border_color = hover_border

	btn.add_theme_font_override(
		"font",
		OceanUIThemeType.get_semibold_font() if is_primary else OceanUIThemeType.get_regular_font()
	)
	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", normal_style)
	btn.add_theme_stylebox_override("focus", normal_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_color_override("font_color", OceanUIThemeType.TITLE_COLOR if is_primary else Color(0.90, 0.96, 1.0, 0.95))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.82, 0.96, 1.0, 1.0))

	var indicator: Panel = Panel.new()
	indicator.name = "IndicatorBar"
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicator.anchor_left = 0.0
	indicator.anchor_right = 0.0
	indicator.anchor_top = 0.0
	indicator.anchor_bottom = 1.0
	indicator.offset_left = 6.0
	indicator.offset_right = 10.0
	indicator.offset_top = 11.0
	indicator.offset_bottom = -11.0
	var btn_h: float = maxf(btn.size.y, btn.offset_bottom - btn.offset_top)
	indicator.pivot_offset = Vector2(2.0, maxf((btn_h - 22.0) * 0.5, 8.0))

	var ind_style: StyleBoxFlat = StyleBoxFlat.new()
	ind_style.bg_color = indicator_col
	ind_style.set_corner_radius_all(3)
	ind_style.shadow_color = Color(indicator_col.r, indicator_col.g, indicator_col.b, 0.72)
	ind_style.shadow_size = 8
	indicator.add_theme_stylebox_override("panel", ind_style)
	indicator.modulate.a = rest_indicator_alpha
	indicator.scale.y = 0.68 if rest_indicator_alpha > 0.0 else 0.30
	btn.add_child(indicator)

	_button_configs[btn] = {
		"style": normal_style,
		"indicator": indicator,
		"base_bg": base_bg,
		"base_border": base_border,
		"hover_bg": hover_bg,
		"hover_border": hover_border,
		"rest_alpha": rest_indicator_alpha,
		"tween": null,
	}

	btn.mouse_entered.connect(_on_menu_button_mouse_entered.bind(btn))
	btn.mouse_exited.connect(_on_menu_button_hover.bind(btn))
	btn.focus_entered.connect(_on_menu_button_hover.bind(btn))
	btn.focus_exited.connect(_on_menu_button_hover.bind(btn))


func _on_menu_button_mouse_entered(btn: Button) -> void:
	for other_key: Variant in _button_configs.keys():
		var other_btn: Button = other_key as Button
		if other_btn != null and other_btn != btn and other_btn.has_focus():
			other_btn.release_focus()
	_on_menu_button_hover(btn)


func _on_menu_button_hover(btn: Button) -> void:
	if not _button_configs.has(btn):
		return
	var active: bool = btn.is_hovered() or btn.has_focus()
	var cfg: Dictionary = _button_configs[btn] as Dictionary
	var prev_tw: Tween = cfg["tween"] as Tween
	if prev_tw != null and prev_tw.is_valid():
		prev_tw.kill()

	var style: StyleBoxFlat = cfg["style"] as StyleBoxFlat
	var indicator: Panel = cfg["indicator"] as Panel
	var rest_alpha: float = float(cfg["rest_alpha"])

	var target_x: float = 10.0 if active else 0.0
	var target_bg: Color = (cfg["hover_bg"] as Color) if active else (cfg["base_bg"] as Color)
	var target_border: Color = (cfg["hover_border"] as Color) if active else (cfg["base_border"] as Color)
	var target_ind_alpha: float = 1.0 if active else rest_alpha
	var target_ind_sy: float = 1.0 if active else (0.68 if rest_alpha > 0.0 else 0.30)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "position:x", target_x, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(style, "bg_color", target_bg, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(style, "border_color", target_border, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(indicator, "modulate:a", target_ind_alpha, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(indicator, "scale:y", target_ind_sy, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	cfg["tween"] = tw


func _release_all_menu_focus() -> void:
	for key: Variant in _button_configs.keys():
		var btn: Button = key as Button
		if btn != null and btn.has_focus():
			btn.release_focus()


func _connect_signals() -> void:
	story_button.pressed.connect(_on_story_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	story_select.level_selected.connect(_on_level_selected)
	story_select.back_requested.connect(_on_subview_back_requested)
	settings_panel.back_requested.connect(_on_subview_back_requested)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_on_viewport_size_changed)


func _show_view(target: int, immediate: bool = false) -> void:
	_current_view = target
	if _view_tween != null and _view_tween.is_valid():
		_view_tween.kill()

	var showing_main: bool = (target == MenuView.MAIN)
	var modal_ctrl: Control = null
	if target == MenuView.STORY:
		modal_ctrl = story_select
	elif target == MenuView.SETTINGS:
		settings_panel.sync_from_settings()
		modal_ctrl = settings_panel

	if immediate:
		left_hero_margin.visible = showing_main
		left_hero_margin.modulate.a = 1.0 if showing_main else 0.0
		subview_dimmer.visible = not showing_main
		subview_dimmer.modulate.a = 0.0 if showing_main else 1.0
		story_select.visible = (target == MenuView.STORY)
		story_select.modulate.a = 1.0 if target == MenuView.STORY else 0.0
		story_select.mouse_filter = Control.MOUSE_FILTER_STOP if target == MenuView.STORY else Control.MOUSE_FILTER_IGNORE
		settings_panel.visible = (target == MenuView.SETTINGS)
		settings_panel.modulate.a = 1.0 if target == MenuView.SETTINGS else 0.0
		settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP if target == MenuView.SETTINGS else Control.MOUSE_FILTER_IGNORE
		_release_all_menu_focus()
	else:
		_view_tween = create_tween()
		_view_tween.set_parallel(true)

		if showing_main:
			_release_all_menu_focus()
			story_select.mouse_filter = Control.MOUSE_FILTER_IGNORE
			settings_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			left_hero_margin.visible = true
			left_hero_margin.modulate.a = 0.0
			_view_tween.tween_property(left_hero_margin, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_view_tween.tween_property(subview_dimmer, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if story_select.visible:
				_view_tween.tween_property(story_select, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			if settings_panel.visible:
				_view_tween.tween_property(settings_panel, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_view_tween.set_parallel(false)
			_view_tween.tween_callback(func() -> void:
				subview_dimmer.visible = false
				story_select.visible = false
				settings_panel.visible = false
			)
		else:
			subview_dimmer.visible = true
			subview_dimmer.modulate.a = 0.0
			story_select.visible = (modal_ctrl == story_select)
			story_select.mouse_filter = Control.MOUSE_FILTER_STOP if modal_ctrl == story_select else Control.MOUSE_FILTER_IGNORE
			settings_panel.visible = (modal_ctrl == settings_panel)
			settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP if modal_ctrl == settings_panel else Control.MOUSE_FILTER_IGNORE
			if modal_ctrl != null:
				modal_ctrl.modulate.a = 0.0
				modal_ctrl.scale = Vector2(0.97, 0.97)
				var base_size: Vector2 = modal_ctrl.size if modal_ctrl.size.x > 1.0 else modal_ctrl.custom_minimum_size
				modal_ctrl.pivot_offset = base_size * 0.5
				_view_tween.tween_property(modal_ctrl, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				_view_tween.tween_property(modal_ctrl, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_view_tween.tween_property(subview_dimmer, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_view_tween.tween_property(left_hero_margin, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_view_tween.set_parallel(false)
			_view_tween.tween_callback(func() -> void:
				left_hero_margin.visible = false
			)

	if target == MenuView.STORY:
		story_select.focus_default()
	elif target == MenuView.SETTINGS:
		settings_panel.focus_default()


func _build_ambient_marine_life() -> void:
	var view_size: Vector2 = _get_view_size()

	# Capas ordenadas en árbol con z_index = 0 para respetar siempre el orden sobre la UI
	_schools_layer = _create_ambient_layer("SchoolsLayer")
	_god_rays_layer = _create_ambient_layer("GodRaysLayer")
	_aquarium_layer = _create_ambient_layer("AquariumLayer")
	_reef_edges_layer = _create_ambient_layer("ReefEdgesLayer")
	_particles_layer = _create_ambient_layer("ParticlesLayer")

	# 1. Cardúmenes lejanos en el horizonte
	_distant_schools = DistantFishSchools.new()
	_distant_schools.name = "DistantFishSchools"
	_distant_schools.span_width = maxf(view_size.x, 1280.0)
	_distant_schools.min_y = 110.0
	_distant_schools.max_y = view_size.y * 0.72
	_distant_schools.school_count = 6
	_schools_layer.add_child(_distant_schools)

	# 2. Haces de luz diagonales desde la superficie con vaivén lento
	_build_god_ray_shafts(view_size)

	# 3. Acuario 3D en tiempo real (solo visual, sin colisiones ni IA)
	_build_3d_aquarium(view_size)

	# 4. Rocas, kelp y corales en los bordes con balanceo suave
	_build_reef_edges(view_size)

	# 5. Burbujas lentas y partículas marinas en suspensión
	_build_bubbles_and_snow(view_size)


func _create_ambient_layer(layer_name: String) -> Node2D:
	var layer: Node2D = Node2D.new()
	layer.name = layer_name
	ambient_world.add_child(layer)
	return layer


func _build_god_ray_shafts(view_size: Vector2) -> void:
	if _beam_tex == null:
		_beam_tex = _create_god_ray_texture()

	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var shaft_defs: Array[Dictionary] = [
		{"x_ratio": 0.44, "width": 250.0, "angle": 18.0, "sway_amp": 2.1, "speed": 0.24, "alpha": 0.16, "phase": 0.4},
		{"x_ratio": 0.66, "width": 310.0, "angle": 16.5, "sway_amp": 1.8, "speed": 0.19, "alpha": 0.19, "phase": 2.2},
		{"x_ratio": 0.87, "width": 230.0, "angle": 19.5, "sway_amp": 2.4, "speed": 0.27, "alpha": 0.14, "phase": 4.1},
	]
	for i: int in range(shaft_defs.size()):
		var sd: Dictionary = shaft_defs[i]
		var sp: Sprite2D = Sprite2D.new()
		sp.name = "GodRayShaft_%d" % i
		sp.texture = _beam_tex
		sp.centered = false
		sp.offset = Vector2(-64.0, 0.0)
		sp.material = add_mat
		var base_a: float = float(sd["alpha"])
		sp.modulate = Color(0.54, 0.92, 1.0, base_a)
		sp.position = Vector2(view_size.x * float(sd["x_ratio"]), -28.0)
		sp.scale = Vector2(float(sd["width"]) / 128.0, (view_size.y * 1.18) / 256.0)
		sp.rotation = deg_to_rad(float(sd["angle"]))
		_god_rays_layer.add_child(sp)
		_god_ray_shafts.append({
			"node": sp,
			"x_ratio": float(sd["x_ratio"]),
			"width": float(sd["width"]),
			"angle": float(sd["angle"]),
			"sway_amp": float(sd["sway_amp"]),
			"speed": float(sd["speed"]),
			"alpha": base_a,
			"phase": float(sd["phase"]),
		})


func _build_3d_aquarium(view_size: Vector2) -> void:
	var fish_specs: Array[Dictionary] = [
		{
			"name": "AquariumShark3D",
			"model": "res://assets/models/blacktip_shark.glb",
			"tex": TEX_SHARK,
			"mode": Fish3DViewport.TextureMode.HYBRID,
			"uv_scale": Vector2(0.97, 0.86),
			"uv_offset": Vector2(0.03, -0.06),
			"width": 250.0,
			"vp_size": Vector2i(384, 384),
			"tint": Color(0.38, 0.60, 0.76, 0.78),
			"x_ratio": 0.58,
			"y_ratio": 0.25,
			"min_x_ratio": -0.18,
			"max_x_ratio": 1.18,
			"dir": 1.0,
			"speed": 60.0,
			"turn_dur": 0.65,
			"wrap_offscreen": true,
			"swim_amp": 0.14,
			"swim_freq": 4.4,
			"fin_amp": 0.014,
			"turn_bend": 0.32,
			"bob_amp": 10.0,
		},
		{
			"name": "AquariumNapoleon3D",
			"model": "res://assets/models/napoleon.glb",
			"tex": TEX_NAPOLEON,
			"mode": Fish3DViewport.TextureMode.HYBRID,
			"uv_scale": Vector2.ONE,
			"uv_offset": Vector2.ZERO,
			"width": 204.0,
			"vp_size": Vector2i(384, 384),
			"tint": Color(0.68, 0.86, 0.96, 0.90),
			"x_ratio": 0.84,
			"y_ratio": 0.72,
			"min_x_ratio": -0.15,
			"max_x_ratio": 1.15,
			"dir": -1.0,
			"speed": 38.0,
			"turn_dur": 0.70,
			"wrap_offscreen": true,
			"swim_amp": 0.15,
			"swim_freq": 3.4,
			"fin_amp": 0.022,
			"turn_bend": 0.28,
			"bob_amp": 12.0,
		},
		{
			"name": "AquariumLionfish3D",
			"model": "res://assets/models/lionfish.glb",
			"tex": TEX_LIONFISH_01,
			"mode": Fish3DViewport.TextureMode.HYBRID,
			"uv_scale": Vector2.ONE,
			"uv_offset": Vector2.ZERO,
			"width": 166.0,
			"vp_size": Vector2i(384, 384),
			"tint": Color(0.90, 0.96, 1.0, 0.96),
			"x_ratio": 0.67,
			"y_ratio": 0.56,
			"min_x_ratio": 0.42,
			"max_x_ratio": 0.92,
			"dir": -1.0,
			"speed": 30.0,
			"turn_dur": 0.75,
			"wrap_offscreen": false,
			"swim_amp": 0.09,
			"swim_freq": 3.9,
			"fin_amp": 0.032,
			"turn_bend": 0.22,
			"bob_amp": 14.0,
		},
		{
			"name": "AquariumClownfish3D",
			"model": "res://assets/models/clownfish_07.glb",
			"tex": TEX_CLOWNFISH_01,
			"mode": Fish3DViewport.TextureMode.PNG_ONLY,
			"uv_scale": Vector2.ONE,
			"uv_offset": Vector2.ZERO,
			"width": 114.0,
			"vp_size": Vector2i(384, 384),
			"tint": Color.WHITE,
			"x_ratio": 0.75,
			"y_ratio": 0.39,
			"min_x_ratio": 0.44,
			"max_x_ratio": 0.90,
			"dir": 1.0,
			"speed": 52.0,
			"turn_dur": 0.52,
			"wrap_offscreen": false,
			"swim_amp": 0.14,
			"swim_freq": 5.5,
			"fin_amp": 0.028,
			"turn_bend": 0.34,
			"bob_amp": 16.0,
		},
	]

	for i: int in range(fish_specs.size()):
		var spec: Dictionary = fish_specs[i]
		var vp: Fish3DViewport = FISH_3D_SCENE.instantiate() as Fish3DViewport
		vp.name = str(spec["name"])
		vp.auto_load_on_ready = false
		vp.position = Vector2(view_size.x * float(spec["x_ratio"]), view_size.y * float(spec["y_ratio"]))
		_aquarium_layer.add_child(vp)

		var sv: SubViewport = vp.get_sub_viewport()
		if sv != null:
			sv.gui_disable_input = true

		var mode_val: Fish3DViewport.TextureMode = clampi(int(spec["mode"]), 0, 2) as Fish3DViewport.TextureMode
		vp.configure_3d_species(
			str(spec["model"]),
			mode_val,
			spec["tex"] as Texture2D,
			float(spec["width"]),
			spec["vp_size"] as Vector2i,
			SubViewport.UPDATE_WHEN_VISIBLE,
			0.85,
			float(spec["turn_bend"]),
			5.0,
			spec["uv_scale"] as Vector2,
			spec["uv_offset"] as Vector2
		)
		vp.set_active(true)
		vp.set_tint(spec["tint"] as Color)

		var start_dir: float = float(spec["dir"])
		var start_turn: float = 1.0 if start_dir > 0.0 else 0.0
		vp.set_turn_state(start_turn, 0.0, start_dir, 1.0)
		var swim_ph: float = randf_range(0.0, TAU)
		vp.set_swim_state(
			swim_ph,
			swim_ph * 1.35,
			float(spec["swim_amp"]),
			float(spec["swim_freq"]),
			float(spec["fin_amp"]),
			0.55
		)

		_aquarium_fish.append({
			"vp": vp,
			"target_dir": start_dir,
			"turn_progress": start_turn,
			"target_turn": start_turn,
			"turn_dir": start_dir,
			"turn_dur": float(spec["turn_dur"]),
			"wrap_offscreen": bool(spec["wrap_offscreen"]),
			"min_x_ratio": float(spec["min_x_ratio"]),
			"max_x_ratio": float(spec["max_x_ratio"]),
			"y_ratio": float(spec["y_ratio"]),
			"speed": float(spec["speed"]),
			"swim_amp": float(spec["swim_amp"]),
			"swim_freq": float(spec["swim_freq"]),
			"fin_amp": float(spec["fin_amp"]),
			"swim_phase": swim_ph,
			"bob_phase": randf_range(0.0, TAU),
			"bob_amp": float(spec["bob_amp"]),
		})


func _build_reef_edges(view_size: Vector2) -> void:
	var rock_defs: Array[Dictionary] = [
		{"x_ratio": 0.05, "y_off": 55.0, "tex": TEX_ROCK_01, "scale": Vector2(0.56, 0.56), "tint": Color(0.18, 0.34, 0.46, 0.85)},
		{"x_ratio": 0.94, "y_off": 48.0, "tex": TEX_ROCK_02, "scale": Vector2(-0.62, 0.62), "tint": Color(0.20, 0.38, 0.50, 0.86)},
	]
	for i: int in range(rock_defs.size()):
		var rd: Dictionary = rock_defs[i]
		var tex: Texture2D = rd["tex"] as Texture2D
		var sp: Sprite2D = Sprite2D.new()
		sp.name = "EdgeRock_%d" % i
		sp.texture = tex
		sp.centered = false
		sp.offset = Vector2(-tex.get_size().x * 0.5, -tex.get_size().y)
		sp.scale = rd["scale"] as Vector2
		sp.modulate = rd["tint"] as Color
		sp.position = Vector2(view_size.x * float(rd["x_ratio"]), view_size.y + float(rd["y_off"]))
		_reef_edges_layer.add_child(sp)
		_edge_props.append({"node": sp, "x_ratio": float(rd["x_ratio"]), "y_off": float(rd["y_off"])})

	var flora_defs: Array[Dictionary] = [
		{"x_ratio": 0.03, "y_off": 24.0, "tex": TEX_KELP_01, "scale": Vector2(0.64, 1.12), "tint": Color(0.16, 0.42, 0.48, 0.72), "spd": 1.18, "px": 38.0, "ph": 0.3},
		{"x_ratio": 0.11, "y_off": 22.0, "tex": TEX_KELP_02, "scale": Vector2(0.50, 0.82), "tint": Color(0.14, 0.36, 0.44, 0.62), "spd": 1.32, "px": 28.0, "ph": 1.6},
		{"x_ratio": 0.80, "y_off": 18.0, "tex": TEX_CORAL_01, "scale": Vector2(0.46, 0.46), "tint": Color(0.28, 0.48, 0.58, 0.72), "spd": 1.05, "px": 16.0, "ph": 2.9},
		{"x_ratio": 0.89, "y_off": 22.0, "tex": TEX_KELP_02, "scale": Vector2(-0.56, 0.92), "tint": Color(0.16, 0.40, 0.48, 0.68), "spd": 1.24, "px": 32.0, "ph": 4.2},
		{"x_ratio": 0.96, "y_off": 24.0, "tex": TEX_KELP_01, "scale": Vector2(-0.68, 1.18), "tint": Color(0.18, 0.44, 0.50, 0.78), "spd": 1.12, "px": 42.0, "ph": 5.3},
	]
	for i: int in range(flora_defs.size()):
		var fd: Dictionary = flora_defs[i]
		var tex: Texture2D = fd["tex"] as Texture2D
		var sp: Sprite2D = Sprite2D.new()
		sp.name = "EdgeKelp_%d" % i
		sp.texture = tex
		sp.centered = false
		sp.offset = Vector2(-tex.get_size().x * 0.5, -tex.get_size().y)
		sp.scale = fd["scale"] as Vector2
		sp.position = Vector2(view_size.x * float(fd["x_ratio"]), view_size.y + float(fd["y_off"]))

		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SWAY_SHADER
		mat.set_shader_parameter("sway_speed", float(fd["spd"]))
		mat.set_shader_parameter("vertex_sway_px", float(fd["px"]))
		mat.set_shader_parameter("phase_offset", float(fd["ph"]))
		mat.set_shader_parameter("blur_radius", 0.8)
		mat.set_shader_parameter("tint_color", fd["tint"] as Color)
		sp.material = mat
		_reef_edges_layer.add_child(sp)
		_edge_props.append({"node": sp, "x_ratio": float(fd["x_ratio"]), "y_off": float(fd["y_off"])})


func _build_bubbles_and_snow(view_size: Vector2) -> void:
	var bubble_ratios: Array[float] = [0.09, 0.46, 0.72, 0.92]
	for i: int in range(bubble_ratios.size()):
		var x_ratio: float = bubble_ratios[i]
		var emitter: GPUParticles2D = GPUParticles2D.new()
		emitter.name = "MenuBubbles_%d" % i
		emitter.position = Vector2(view_size.x * x_ratio, view_size.y + 12.0)
		emitter.texture = ReefPropsBuilder.create_bubble_texture(24)
		emitter.amount = 14
		emitter.lifetime = 11.0
		emitter.preprocess = 5.0
		emitter.randomness = 0.65

		var pmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pmat.emission_sphere_radius = 16.0
		pmat.direction = Vector3(0.0, -1.0, 0.0)
		pmat.spread = 12.0
		pmat.initial_velocity_min = 24.0
		pmat.initial_velocity_max = 52.0
		pmat.gravity = Vector3(1.5, -16.0, 0.0)
		pmat.scale_min = 0.22
		pmat.scale_max = 0.54
		pmat.color = Color(0.86, 0.97, 1.0, 0.36)
		emitter.process_material = pmat

		var clip_mat: ShaderMaterial = ShaderMaterial.new()
		clip_mat.shader = BUBBLE_CLIP_SHADER
		clip_mat.set_shader_parameter("surface_y", 28.0)
		clip_mat.set_shader_parameter("fade_band", 18.0)
		emitter.material = clip_mat
		_particles_layer.add_child(emitter)
		_bubble_specs.append({"node": emitter, "x_ratio": x_ratio})

	_marine_snow = GPUParticles2D.new()
	_marine_snow.name = "MenuMarineSnow"
	_marine_snow.position = view_size * 0.5
	_marine_snow.texture = ReefPropsBuilder.create_soft_circle_texture(
		10,
		Color(0.90, 0.97, 1.0, 0.44),
		Color(0.90, 0.97, 1.0, 0.0)
	)
	_marine_snow.amount = 38
	_marine_snow.lifetime = 9.0
	_marine_snow.preprocess = 4.0
	_marine_snow.randomness = 0.6

	var snow_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	snow_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	snow_mat.emission_box_extents = Vector3(view_size.x * 0.55, view_size.y * 0.5, 1.0)
	snow_mat.direction = Vector3(0.14, 1.0, 0.0)
	snow_mat.spread = 36.0
	snow_mat.initial_velocity_min = 4.0
	snow_mat.initial_velocity_max = 11.0
	snow_mat.gravity = Vector3(1.5, 2.0, 0.0)
	snow_mat.scale_min = 0.24
	snow_mat.scale_max = 0.68
	_marine_snow.process_material = snow_mat
	_particles_layer.add_child(_marine_snow)


func _update_god_rays() -> void:
	for s: Dictionary in _god_ray_shafts:
		var sp: Sprite2D = s["node"] as Sprite2D
		var spd: float = float(s["speed"])
		var ph: float = float(s["phase"])
		var sway_deg: float = sin(_elapsed * spd + ph) * float(s["sway_amp"])
		sp.rotation = deg_to_rad(float(s["angle"]) + sway_deg)
		var pulse_a: float = float(s["alpha"]) * (0.82 + 0.18 * sin(_elapsed * (spd * 1.4) + ph))
		sp.modulate.a = pulse_a


func _update_3d_aquarium(delta: float) -> void:
	var view_size: Vector2 = _get_view_size()
	for f: Dictionary in _aquarium_fish:
		var vp: Fish3DViewport = f["vp"] as Fish3DViewport
		var target_dir: float = float(f["target_dir"])
		var turn_prog: float = float(f["turn_progress"])
		var target_turn: float = float(f["target_turn"])
		var turn_dur: float = maxf(float(f["turn_dur"]), 0.15)
		var wrap_off: bool = bool(f["wrap_offscreen"])
		var spd: float = float(f["speed"])
		var min_x: float = view_size.x * float(f["min_x_ratio"])
		var max_x: float = view_size.x * float(f["max_x_ratio"])

		if wrap_off:
			if target_dir > 0.0 and vp.position.x > max_x:
				target_dir = -1.0
				target_turn = 0.0
				turn_prog = 0.0
			elif target_dir < 0.0 and vp.position.x < min_x:
				target_dir = 1.0
				target_turn = 1.0
				turn_prog = 1.0
		else:
			if target_dir > 0.0 and vp.position.x >= max_x:
				target_dir = -1.0
				target_turn = 0.0
				f["turn_dir"] = -1.0
			elif target_dir < 0.0 and vp.position.x <= min_x:
				target_dir = 1.0
				target_turn = 1.0
				f["turn_dir"] = 1.0

		if absf(turn_prog - target_turn) > 0.001:
			turn_prog = move_toward(turn_prog, target_turn, delta / turn_dur)
		else:
			turn_prog = target_turn

		var eased: float = smoothstep(0.0, 1.0, turn_prog)
		var turn_intensity: float = sin(eased * PI)
		var vx: float = -cos(eased * PI) * spd
		vp.position.x += vx * delta

		var bob_ph: float = float(f["bob_phase"])
		var bob_y: float = sin(_elapsed * 0.95 + bob_ph) * float(f["bob_amp"])
		vp.position.y = view_size.y * float(f["y_ratio"]) + bob_y
		vp.rotation = cos(_elapsed * 0.95 + bob_ph) * -0.045 * cos(eased * PI)

		var swim_amp: float = float(f["swim_amp"]) + 0.05 * turn_intensity
		var swim_freq: float = float(f["swim_freq"])
		var swim_ph: float = fmod(float(f["swim_phase"]) + (swim_freq * 0.85 + 2.2 * turn_intensity) * delta, TAU * 64.0)
		var fin_ph: float = fmod(swim_ph * 1.35, TAU * 64.0)

		f["target_dir"] = target_dir
		f["turn_progress"] = turn_prog
		f["target_turn"] = target_turn
		f["swim_phase"] = swim_ph

		vp.set_turn_state(turn_prog, turn_intensity, float(f["turn_dir"]), 1.0)
		vp.set_swim_state(
			swim_ph,
			fin_ph,
			swim_amp,
			swim_freq,
			float(f["fin_amp"]) + 0.01 * turn_intensity,
			clampf(absf(vx) / maxf(spd, 1.0), 0.15, 0.85)
		)


func _create_god_ray_texture() -> ImageTexture:
	var w: int = 128
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for y: int in range(h):
		var v: float = float(y) / float(h - 1)
		var v_fade: float = smoothstep(0.0, 0.14, v) * pow(1.0 - v, 1.45)
		for x: int in range(w):
			var u: float = (float(x) / float(w - 1)) * 2.0 - 1.0
			var h_beam: float = exp(-u * u * 4.2)
			var shimmer: float = 0.88 + 0.12 * cos(u * 9.0)
			var a: float = clampf(h_beam * v_fade * shimmer, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))

	return ImageTexture.create_from_image(img)


func _get_view_size() -> Vector2:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return vp_size


func _on_viewport_size_changed() -> void:
	var view_size: Vector2 = _get_view_size()
	if _distant_schools != null:
		_distant_schools.span_width = maxf(view_size.x, 1280.0)
		_distant_schools.max_y = view_size.y * 0.72
	for s: Dictionary in _god_ray_shafts:
		var sp: Sprite2D = s["node"] as Sprite2D
		sp.position = Vector2(view_size.x * float(s["x_ratio"]), -28.0)
		sp.scale = Vector2(float(s["width"]) / 128.0, (view_size.y * 1.18) / 256.0)
	for ep: Dictionary in _edge_props:
		var sp: Sprite2D = ep["node"] as Sprite2D
		sp.position = Vector2(view_size.x * float(ep["x_ratio"]), view_size.y + float(ep["y_off"]))
	for bspec: Dictionary in _bubble_specs:
		var em: GPUParticles2D = bspec["node"] as GPUParticles2D
		em.position = Vector2(view_size.x * float(bspec["x_ratio"]), view_size.y + 12.0)
	if _marine_snow != null:
		_marine_snow.position = view_size * 0.5
		var pmat: ParticleProcessMaterial = _marine_snow.process_material as ParticleProcessMaterial
		if pmat != null:
			pmat.emission_box_extents = Vector3(view_size.x * 0.55, view_size.y * 0.5, 1.0)


func _on_story_pressed() -> void:
	if _current_view != MenuView.MAIN:
		return
	AudioManager.play_sfx("ui_click")
	_show_view(MenuView.STORY)


func _on_settings_pressed() -> void:
	if _current_view != MenuView.MAIN:
		return
	AudioManager.play_sfx("ui_click")
	_show_view(MenuView.SETTINGS)


func _on_subview_back_requested() -> void:
	_show_view(MenuView.MAIN)


func _on_level_selected(level: LevelDataType) -> void:
	if level == null or not level.unlocked or level.scene_path.is_empty():
		return
	if not ResourceLoader.exists(level.scene_path):
		return
	_cleanup_before_scene_change()
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_pause_muffled(false)
	AudioManager.set_hidden_muffled(false)
	get_tree().change_scene_to_file(level.scene_path)


func _cleanup_before_scene_change() -> void:
	set_process(false)
	if _view_tween != null and _view_tween.is_valid():
		_view_tween.kill()
	for cfg_val: Variant in _button_configs.values():
		var cfg: Dictionary = cfg_val as Dictionary
		var tw: Tween = cfg.get("tween", null) as Tween
		if tw != null and tw.is_valid():
			tw.kill()
	for f: Dictionary in _aquarium_fish:
		var vp: Fish3DViewport = f.get("vp", null) as Fish3DViewport
		if vp != null and is_instance_valid(vp):
			vp.set_active(false)


func _on_quit_pressed() -> void:
	if _current_view != MenuView.MAIN:
		return
	AudioManager.play_sfx("ui_click")
	SettingsManager.save_settings()
	get_tree().quit()
