class_name GameHUD
extends CanvasLayer

signal retry_requested
signal main_menu_requested

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")
const BAR_FILL_SHADER: Shader = preload("res://assets/shaders/hud_bar_fill.gdshader")

const CARD_BASE_BORDER: Color = Color(0.32, 0.84, 0.92, 0.52)
const CARD_BASE_SHADOW: Color = Color(0.0, 0.03, 0.07, 0.48)
const PORTRAIT_BASE_BORDER: Color = Color(0.42, 0.90, 0.96, 0.76)

@onready var evolution_flash: ColorRect = $EvolutionFlash
@onready var top_panel: PanelContainer = $MarginContainer/TopPanel
@onready var portrait_frame: PanelContainer = $MarginContainer/TopPanel/MainRow/PortraitFrame
@onready var morph_portrait: TextureRect = $MarginContainer/TopPanel/MainRow/PortraitFrame/MorphPortrait
@onready var morph_name_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/HeaderRow/MorphNameLabel
@onready var hidden_badge: PanelContainer = $MarginContainer/TopPanel/MainRow/InfoVBox/HeaderRow/HiddenBadge
@onready var hidden_badge_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/HeaderRow/HiddenBadge/HiddenBadgeLabel
@onready var stage_badge: PanelContainer = $MarginContainer/TopPanel/MainRow/InfoVBox/HeaderRow/StageBadge
@onready var stage_badge_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/HeaderRow/StageBadge/StageBadgeLabel
@onready var evo_title_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/EvoHeaderRow/EvoTitleLabel
@onready var score_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/EvoHeaderRow/ScoreLabel
@onready var evolution_bar_track: Panel = $MarginContainer/TopPanel/MainRow/InfoVBox/EvolutionBarTrack
@onready var evolution_bar_fill: ColorRect = $MarginContainer/TopPanel/MainRow/InfoVBox/EvolutionBarTrack/EvolutionBarFill
@onready var dash_title_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/DashRow/DashTitle
@onready var dash_hint_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/DashRow/DashHint
@onready var dash_bar_track: Panel = $MarginContainer/TopPanel/MainRow/InfoVBox/DashRow/DashBarTrack
@onready var dash_bar_fill: ColorRect = $MarginContainer/TopPanel/MainRow/InfoVBox/DashRow/DashBarTrack/DashBarFill
@onready var prey_title_label: Label = $MarginContainer/TopPanel/MainRow/InfoVBox/PreyRow/PreyTitleLabel
@onready var prey_icons_container: HBoxContainer = $MarginContainer/TopPanel/MainRow/InfoVBox/PreyRow/PreyIconsContainer
@onready var evolution_banner_panel: PanelContainer = $EvolutionBannerPanel
@onready var evolution_banner: Label = $EvolutionBannerPanel/EvolutionBanner
@onready var shark_alert_panel: PanelContainer = $SharkAlertPanel
@onready var shark_arrow_left: Label = $SharkAlertPanel/AlertRow/ArrowLeftLabel
@onready var shark_icon: TextureRect = $SharkAlertPanel/AlertRow/SharkIcon
@onready var shark_alert_title: Label = $SharkAlertPanel/AlertRow/AlertTextVBox/AlertTitleLabel
@onready var shark_alert_subtitle: Label = $SharkAlertPanel/AlertRow/AlertTextVBox/AlertSubtitleLabel
@onready var shark_arrow_right: Label = $SharkAlertPanel/AlertRow/ArrowRightLabel
@onready var game_over_overlay: ColorRect = $GameOverOverlay
@onready var game_over_panel: PanelContainer = $GameOverOverlay/CenterContainer/Panel
@onready var game_over_title_label: Label = $GameOverOverlay/CenterContainer/Panel/VBox/TitleLabel
@onready var cause_label: Label = $GameOverOverlay/CenterContainer/Panel/VBox/CauseLabel
@onready var final_stats_label: Label = $GameOverOverlay/CenterContainer/Panel/VBox/FinalStatsLabel
@onready var retry_button: Button = $GameOverOverlay/CenterContainer/Panel/VBox/ButtonRow/RetryButton
@onready var main_menu_button: Button = $GameOverOverlay/CenterContainer/Panel/VBox/ButtonRow/MainMenuButton

var _card_style: StyleBoxFlat
var _portrait_style: StyleBoxFlat
var _badge_style: StyleBoxFlat
var _shark_alert_style: StyleBoxFlat
var _evo_bar_mat: ShaderMaterial
var _dash_bar_mat: ShaderMaterial

var _current_morph_name: String = "Ocellaris Clásico"
var _current_score: int = 0
var _current_stage: int = 1
var _max_stage: int = 10
var _prev_threshold: int = 0
var _displayed_evo_ratio: float = 0.0
var _target_evo_ratio: float = 0.0
var _dash_ratio: float = 1.0
var _evo_pulse: float = 0.0
var _dash_pulse: float = 0.0
var _pulse_time: float = 0.0
var _has_initialized_progress: bool = false
var _is_hidden: bool = false
var _banner_base_y: float = 26.0

var _banner_tween: Tween
var _evo_fill_tween: Tween
var _evo_flash_tween: Tween
var _dash_flash_tween: Tween
var _morph_fx_tween: Tween
var _flash_tween: Tween
var _hidden_tween: Tween
var _shark_alert_tween: Tween


func _ready() -> void:
	game_over_overlay.visible = false
	game_over_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hidden_badge.visible = false
	hidden_badge.modulate.a = 0.0
	evolution_banner_panel.visible = false
	evolution_banner_panel.modulate.a = 0.0
	shark_alert_panel.visible = false
	shark_alert_panel.modulate.a = 0.0
	_banner_base_y = evolution_banner_panel.position.y
	portrait_frame.pivot_offset = Vector2(32.0, 32.0)
	_apply_ocean_theme()
	_set_evolution_fill(0.0)
	_set_dash_fill(1.0)
	retry_button.pressed.connect(_on_retry_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)


func _process(delta: float) -> void:
	_pulse_time += delta

	var want_evo_pulse: float = 0.0
	if _target_evo_ratio >= 0.78 and _current_stage < _max_stage:
		want_evo_pulse = 0.45 + 0.45 * sin(_pulse_time * 5.2)
	var evo_rate: float = 1.0 - exp(-9.0 * delta)
	_evo_pulse = lerpf(_evo_pulse, want_evo_pulse, evo_rate)
	if _evo_bar_mat != null:
		_evo_bar_mat.set_shader_parameter("pulse_intensity", maxf(_evo_pulse, 0.0))

	var want_dash_pulse: float = 0.0
	if _dash_ratio >= 0.999:
		want_dash_pulse = 0.30 + 0.30 * sin(_pulse_time * 3.8)
	_dash_pulse = lerpf(_dash_pulse, want_dash_pulse, evo_rate)
	if _dash_bar_mat != null:
		_dash_bar_mat.set_shader_parameter("pulse_intensity", maxf(_dash_pulse, 0.0))

	if _card_style != null and (_morph_fx_tween == null or not _morph_fx_tween.is_running()):
		var target_border: Color = CARD_BASE_BORDER
		var target_shadow: Color = CARD_BASE_SHADOW
		if _is_hidden:
			var hide_wave: float = 0.5 + 0.5 * sin(_pulse_time * 3.4)
			target_border = Color(0.38, 0.96, 0.80, 0.80 + 0.14 * hide_wave)
			target_shadow = Color(0.08, 0.52, 0.44, 0.46 + 0.14 * hide_wave)
		_card_style.border_color = _card_style.border_color.lerp(target_border, evo_rate)
		_card_style.shadow_color = _card_style.shadow_color.lerp(target_shadow, evo_rate)

	if shark_alert_panel.visible and _shark_alert_style != null:
		var alert_pulse: float = 0.5 + 0.5 * sin(_pulse_time * 12.0)
		_shark_alert_style.border_color = Color(1.0, 0.34 + 0.24 * alert_pulse, 0.28, 0.72 + 0.26 * alert_pulse)
		shark_arrow_left.modulate.a = 0.55 + 0.45 * alert_pulse
		shark_arrow_right.modulate.a = 0.55 + 0.45 * alert_pulse


func set_hidden_state(hidden: bool) -> void:
	if _is_hidden == hidden and hidden_badge.visible == hidden:
		return
	_is_hidden = hidden
	if _hidden_tween != null and _hidden_tween.is_valid():
		_hidden_tween.kill()
	if hidden:
		hidden_badge.visible = true
		_hidden_tween = create_tween()
		_hidden_tween.tween_property(hidden_badge, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_hidden_tween = create_tween()
		_hidden_tween.tween_property(hidden_badge, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_hidden_tween.tween_callback(func() -> void: hidden_badge.visible = false)


func update_morph(new_morph: FishMorphData, max_stage: int, prey_list: Array[PreyData], show_banner: bool) -> void:
	if new_morph == null:
		return
	_current_morph_name = new_morph.display_name
	_max_stage = max_stage
	morph_portrait.texture = new_morph.texture
	morph_name_label.text = _current_morph_name
	stage_badge_label.text = "Etapa %d / %d" % [new_morph.stage, max_stage]

	var newly_unlocked_names: PackedStringArray = _rebuild_prey_icons(prey_list, new_morph.stage, show_banner)

	if show_banner and new_morph.stage > 1:
		_play_evolution_feedback(new_morph, max_stage, newly_unlocked_names)


func update_progress(total_score: int, next_threshold: int, stage: int, max_stage: int, thresholds: Array[int]) -> void:
	var prev_stage: int = _current_stage
	_current_score = total_score
	_current_stage = stage
	_max_stage = max_stage

	var stage_idx: int = clampi(stage - 2, -1, thresholds.size() - 1)
	_prev_threshold = thresholds[stage_idx] if stage_idx >= 0 else 0
	stage_badge_label.text = "Etapa %d / %d" % [stage, max_stage]

	var target_ratio: float = 1.0
	if next_threshold > 0:
		score_label.text = "%d / %d pts" % [total_score, next_threshold]
		var span: float = maxf(1.0, float(next_threshold - _prev_threshold))
		target_ratio = clampf(float(total_score - _prev_threshold) / span, 0.0, 1.0)
	else:
		score_label.text = "%d pts • MÁX" % total_score

	var ratio_changed: bool = not is_equal_approx(target_ratio, _target_evo_ratio)
	_target_evo_ratio = target_ratio

	if not _has_initialized_progress:
		_has_initialized_progress = true
		_set_evolution_fill(target_ratio)
		return

	if _evo_fill_tween != null and _evo_fill_tween.is_valid():
		_evo_fill_tween.kill()

	var stage_advanced: bool = stage > prev_stage
	if stage_advanced:
		_set_evolution_fill(0.0)
		_evo_fill_tween = create_tween()
		_evo_fill_tween.tween_method(_set_evolution_fill, 0.0, target_ratio, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_trigger_evo_bar_flash(0.90, 0.40)
	elif ratio_changed:
		_evo_fill_tween = create_tween()
		_evo_fill_tween.tween_method(_set_evolution_fill, _displayed_evo_ratio, target_ratio, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_trigger_evo_bar_flash(0.55, 0.26)


func update_dash(ready_ratio: float) -> void:
	var clamped: float = clampf(ready_ratio, 0.0, 1.0)
	var was_ready: bool = _dash_ratio >= 0.999
	var is_ready: bool = clamped >= 0.999
	_dash_ratio = clamped
	_set_dash_fill(clamped)

	dash_title_label.add_theme_color_override(
		"font_color",
		Color(0.42, 0.96, 1.0, 1.0) if is_ready else Color(0.58, 0.78, 0.86, 0.85)
	)

	if is_ready and not was_ready:
		if _dash_flash_tween != null and _dash_flash_tween.is_valid():
			_dash_flash_tween.kill()
		_set_dash_flash_boost(0.65)
		_dash_flash_tween = create_tween()
		_dash_flash_tween.tween_method(_set_dash_flash_boost, 0.65, 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_shark_warning(from_left: bool, duration: float, shark_texture: Texture2D) -> void:
	if _shark_alert_tween != null and _shark_alert_tween.is_valid():
		_shark_alert_tween.kill()

	if shark_texture != null:
		shark_icon.texture = shark_texture
	shark_icon.flip_h = from_left
	shark_arrow_left.visible = not from_left
	shark_arrow_right.visible = from_left
	shark_alert_subtitle.text = "Viene por izquierda" if from_left else "Viene por derecha"

	var panel_w: float = 236.0
	var margin_x: float = 18.0
	if from_left:
		shark_alert_panel.anchor_left = 0.0
		shark_alert_panel.anchor_right = 0.0
		shark_alert_panel.offset_left = margin_x
		shark_alert_panel.offset_right = margin_x + panel_w
	else:
		shark_alert_panel.anchor_left = 1.0
		shark_alert_panel.anchor_right = 1.0
		shark_alert_panel.offset_left = -(margin_x + panel_w)
		shark_alert_panel.offset_right = -margin_x

	shark_alert_panel.visible = true
	shark_alert_panel.modulate.a = 0.0
	var target_offset_l: float = shark_alert_panel.offset_left
	var target_offset_r: float = shark_alert_panel.offset_right
	var slide_delta: float = -16.0 if from_left else 16.0
	shark_alert_panel.offset_left = target_offset_l + slide_delta
	shark_alert_panel.offset_right = target_offset_r + slide_delta

	var fade_in: float = minf(0.24, duration * 0.22)
	var fade_out: float = minf(0.28, duration * 0.22)
	var hold_time: float = maxf(0.15, duration - fade_in - fade_out * 0.35)

	_shark_alert_tween = create_tween()
	_shark_alert_tween.set_parallel(true)
	_shark_alert_tween.tween_property(shark_alert_panel, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shark_alert_tween.tween_property(shark_alert_panel, "offset_left", target_offset_l, fade_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shark_alert_tween.tween_property(shark_alert_panel, "offset_right", target_offset_r, fade_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shark_alert_tween.set_parallel(false)
	_shark_alert_tween.tween_interval(hold_time)
	_shark_alert_tween.tween_property(shark_alert_panel, "modulate:a", 0.0, fade_out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_shark_alert_tween.tween_callback(func() -> void: shark_alert_panel.visible = false)


func show_game_over(killer_name: String) -> void:
	if _shark_alert_tween != null and _shark_alert_tween.is_valid():
		_shark_alert_tween.kill()
	shark_alert_panel.visible = false
	cause_label.text = "Te atrapó: %s" % killer_name
	final_stats_label.text = "Morfo alcanzado: %s (Etapa %d / %d)  •  Puntos: %d" % [_current_morph_name, _current_stage, _max_stage, _current_score]
	game_over_overlay.visible = true
	game_over_overlay.mouse_filter = Control.MOUSE_FILTER_STOP


func _apply_ocean_theme() -> void:
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.024, 0.102, 0.172, 0.74)
	_card_style.border_color = CARD_BASE_BORDER
	_card_style.set_border_width_all(2)
	_card_style.set_corner_radius_all(14)
	_card_style.shadow_size = 10
	_card_style.shadow_offset = Vector2(0.0, 3.0)
	_card_style.shadow_color = CARD_BASE_SHADOW
	_card_style.content_margin_left = 11.0
	_card_style.content_margin_top = 9.0
	_card_style.content_margin_right = 13.0
	_card_style.content_margin_bottom = 9.0
	top_panel.add_theme_stylebox_override("panel", _card_style)

	_portrait_style = StyleBoxFlat.new()
	_portrait_style.bg_color = Color(0.035, 0.165, 0.265, 0.88)
	_portrait_style.border_color = PORTRAIT_BASE_BORDER
	_portrait_style.set_border_width_all(2)
	_portrait_style.set_corner_radius_all(32)
	_portrait_style.shadow_size = 6
	_portrait_style.shadow_offset = Vector2(0.0, 2.0)
	_portrait_style.shadow_color = Color(0.10, 0.65, 0.80, 0.28)
	_portrait_style.set_content_margin_all(5.0)
	portrait_frame.add_theme_stylebox_override("panel", _portrait_style)

	_badge_style = StyleBoxFlat.new()
	_badge_style.bg_color = Color(0.08, 0.40, 0.52, 0.86)
	_badge_style.border_color = Color(0.50, 0.94, 0.98, 0.70)
	_badge_style.set_border_width_all(1)
	_badge_style.set_corner_radius_all(9)
	_badge_style.content_margin_left = 8.0
	_badge_style.content_margin_top = 2.0
	_badge_style.content_margin_right = 8.0
	_badge_style.content_margin_bottom = 2.0
	stage_badge.add_theme_stylebox_override("panel", _badge_style)

	var hidden_style: StyleBoxFlat = StyleBoxFlat.new()
	hidden_style.bg_color = Color(0.06, 0.36, 0.34, 0.88)
	hidden_style.border_color = Color(0.46, 0.98, 0.82, 0.86)
	hidden_style.set_border_width_all(1)
	hidden_style.set_corner_radius_all(9)
	hidden_style.content_margin_left = 6.0
	hidden_style.content_margin_top = 1.0
	hidden_style.content_margin_right = 6.0
	hidden_style.content_margin_bottom = 1.0
	hidden_badge.add_theme_stylebox_override("panel", hidden_style)
	hidden_badge_label.add_theme_color_override("font_color", Color(0.76, 1.0, 0.90, 1.0))

	evolution_bar_track.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	evolution_bar_track.add_theme_stylebox_override("panel", _make_track_style(5))
	dash_bar_track.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	dash_bar_track.add_theme_stylebox_override("panel", _make_track_style(4))

	_evo_bar_mat = ShaderMaterial.new()
	_evo_bar_mat.shader = BAR_FILL_SHADER
	_evo_bar_mat.set_shader_parameter("color_start", Color(0.094, 0.784, 0.886, 1.0))
	_evo_bar_mat.set_shader_parameter("color_mid", Color(0.267, 0.910, 0.769, 1.0))
	_evo_bar_mat.set_shader_parameter("color_end", Color(1.0, 0.616, 0.259, 1.0))
	_evo_bar_mat.set_shader_parameter("fill_ratio", 0.0)
	_evo_bar_mat.set_shader_parameter("pulse_intensity", 0.0)
	_evo_bar_mat.set_shader_parameter("flash_boost", 0.0)
	evolution_bar_fill.material = _evo_bar_mat

	_dash_bar_mat = ShaderMaterial.new()
	_dash_bar_mat.shader = BAR_FILL_SHADER
	_dash_bar_mat.set_shader_parameter("color_start", Color(0.055, 0.612, 0.753, 1.0))
	_dash_bar_mat.set_shader_parameter("color_mid", Color(0.157, 0.925, 0.980, 1.0))
	_dash_bar_mat.set_shader_parameter("color_end", Color(0.714, 1.0, 0.992, 1.0))
	_dash_bar_mat.set_shader_parameter("fill_ratio", 1.0)
	_dash_bar_mat.set_shader_parameter("pulse_intensity", 0.0)
	_dash_bar_mat.set_shader_parameter("flash_boost", 0.0)
	dash_bar_fill.material = _dash_bar_mat

	_apply_label_colors()

	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = Color(0.025, 0.130, 0.210, 0.86)
	banner_style.border_color = Color(0.45, 0.95, 1.0, 0.75)
	banner_style.set_border_width_all(2)
	banner_style.set_corner_radius_all(16)
	banner_style.shadow_size = 14
	banner_style.shadow_offset = Vector2(0.0, 4.0)
	banner_style.shadow_color = Color(0.0, 0.04, 0.08, 0.55)
	banner_style.content_margin_left = 22.0
	banner_style.content_margin_top = 12.0
	banner_style.content_margin_right = 22.0
	banner_style.content_margin_bottom = 12.0
	evolution_banner_panel.add_theme_stylebox_override("panel", banner_style)
	evolution_banner.add_theme_color_override("font_color", Color(0.92, 0.99, 1.0, 1.0))
	evolution_banner.add_theme_color_override("font_shadow_color", Color(0.0, 0.06, 0.12, 0.75))
	evolution_banner.add_theme_constant_override("shadow_offset_x", 0)
	evolution_banner.add_theme_constant_override("shadow_offset_y", 2)

	_shark_alert_style = StyleBoxFlat.new()
	_shark_alert_style.bg_color = Color(0.055, 0.075, 0.135, 0.86)
	_shark_alert_style.border_color = Color(1.0, 0.44, 0.34, 0.88)
	_shark_alert_style.set_border_width_all(2)
	_shark_alert_style.set_corner_radius_all(14)
	_shark_alert_style.shadow_size = 12
	_shark_alert_style.shadow_offset = Vector2(0.0, 3.0)
	_shark_alert_style.shadow_color = Color(0.16, 0.02, 0.04, 0.55)
	_shark_alert_style.content_margin_left = 12.0
	_shark_alert_style.content_margin_top = 8.0
	_shark_alert_style.content_margin_right = 12.0
	_shark_alert_style.content_margin_bottom = 8.0
	shark_alert_panel.add_theme_stylebox_override("panel", _shark_alert_style)
	shark_alert_title.add_theme_color_override("font_color", Color(1.0, 0.62, 0.48, 1.0))
	shark_alert_subtitle.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0, 0.94))
	shark_arrow_left.add_theme_color_override("font_color", Color(1.0, 0.52, 0.38, 1.0))
	shark_arrow_right.add_theme_color_override("font_color", Color(1.0, 0.52, 0.38, 1.0))
	shark_icon.modulate = Color(0.95, 0.98, 1.0, 0.96)

	var go_style: StyleBoxFlat = _card_style.duplicate() as StyleBoxFlat
	go_style.bg_color = Color(0.024, 0.095, 0.165, 0.90)
	go_style.set_corner_radius_all(20)
	go_style.content_margin_left = 28.0
	go_style.content_margin_top = 24.0
	go_style.content_margin_right = 28.0
	go_style.content_margin_bottom = 24.0
	game_over_panel.add_theme_stylebox_override("panel", go_style)
	game_over_title_label.add_theme_color_override("font_color", Color(1.0, 0.58, 0.44, 1.0))
	cause_label.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0, 1.0))
	final_stats_label.add_theme_color_override("font_color", Color(0.68, 0.88, 0.96, 0.95))

	_style_retry_button()


func _apply_label_colors() -> void:
	morph_name_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	morph_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.05, 0.10, 0.7))
	morph_name_label.add_theme_constant_override("shadow_offset_x", 0)
	morph_name_label.add_theme_constant_override("shadow_offset_y", 2)

	stage_badge_label.add_theme_color_override("font_color", Color(0.84, 0.98, 1.0, 1.0))
	evo_title_label.add_theme_color_override("font_color", Color(0.60, 0.84, 0.92, 0.90))
	score_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0, 0.96))
	dash_title_label.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0, 1.0))
	dash_hint_label.add_theme_color_override("font_color", Color(0.60, 0.84, 0.92, 0.85))
	prey_title_label.add_theme_color_override("font_color", Color(0.60, 0.84, 0.92, 0.90))


func _make_track_style(radius: int) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.015, 0.055, 0.10, 0.88)
	st.border_color = Color(0.24, 0.62, 0.74, 0.36)
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	return st


func _style_retry_button() -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.44, 0.58, 0.92)
	normal.border_color = Color(0.45, 0.92, 0.98, 0.82)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 18.0
	normal.content_margin_top = 8.0
	normal.content_margin_right = 18.0
	normal.content_margin_bottom = 8.0

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.11, 0.56, 0.72, 0.98)
	hover.border_color = Color(0.68, 0.98, 1.0, 1.0)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.05, 0.34, 0.46, 0.96)

	retry_button.add_theme_stylebox_override("normal", normal)
	retry_button.add_theme_stylebox_override("hover", hover)
	retry_button.add_theme_stylebox_override("focus", hover)
	retry_button.add_theme_stylebox_override("pressed", pressed)
	retry_button.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0, 1.0))
	OceanUIThemeType.style_secondary_button(main_menu_button)


func _rebuild_prey_icons(prey_list: Array[PreyData], current_stage: int, highlight_new: bool) -> PackedStringArray:
	for child: Node in prey_icons_container.get_children():
		child.queue_free()

	var newly_unlocked: PackedStringArray = PackedStringArray()
	for p: PreyData in prey_list:
		if p == null or p.min_player_stage > current_stage:
			continue

		var is_new: bool = highlight_new and p.min_player_stage == current_stage and current_stage > 1
		if p.min_player_stage == current_stage:
			newly_unlocked.append(p.prey_name)

		var chip: PanelContainer = PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = "%s (+%d pts)" % [p.prey_name, p.points]

		var chip_style: StyleBoxFlat = StyleBoxFlat.new()
		chip_style.bg_color = Color(0.10, 0.22, 0.26, 0.88) if is_new else Color(0.03, 0.14, 0.23, 0.78)
		chip_style.border_color = Color(1.0, 0.78, 0.36, 0.92) if is_new else Color(0.32, 0.80, 0.90, 0.45)
		chip_style.set_border_width_all(1)
		chip_style.set_corner_radius_all(7)
		chip_style.content_margin_left = 4.0
		chip_style.content_margin_top = 2.0
		chip_style.content_margin_right = 4.0
		chip_style.content_margin_bottom = 2.0
		chip.add_theme_stylebox_override("panel", chip_style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 1)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		chip.add_child(vbox)

		var icon: TextureRect = TextureRect.new()
		icon.texture = p.get_primary_texture()
		icon.custom_minimum_size = Vector2(28.0, 18.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(icon)

		var lbl: Label = Label.new()
		lbl.text = _short_prey_label(p.prey_name)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override(
			"font_color",
			Color(1.0, 0.92, 0.65, 1.0) if is_new else Color(0.84, 0.96, 1.0, 0.94)
		)
		vbox.add_child(lbl)

		prey_icons_container.add_child(chip)

		if is_new:
			chip.pivot_offset = Vector2(18.0, 14.0)
			chip.scale = Vector2(0.75, 0.75)
			var pop_tw: Tween = create_tween()
			pop_tw.tween_property(chip, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	return newly_unlocked


func _short_prey_label(full_name: String) -> String:
	match full_name:
		"Camarón Mysis":
			return "Mysis"
		"Gobio enano":
			return "Gobio"
		"Damisela chica":
			return "Damisela"
		_:
			return full_name


func _play_evolution_feedback(new_morph: FishMorphData, max_stage: int, newly_unlocked: PackedStringArray) -> void:
	if _morph_fx_tween != null and _morph_fx_tween.is_valid():
		_morph_fx_tween.kill()
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()

	portrait_frame.pivot_offset = portrait_frame.size * 0.5
	portrait_frame.scale = Vector2(1.16, 1.16)
	evolution_flash.color = Color(0.42, 0.94, 1.0, 0.0)
	_card_style.border_color = Color(0.65, 1.0, 1.0, 0.98)
	_card_style.shadow_color = Color(0.18, 0.85, 0.98, 0.55)
	_portrait_style.border_color = Color(0.78, 1.0, 1.0, 1.0)

	_flash_tween = create_tween()
	_flash_tween.tween_property(evolution_flash, "color:a", 0.14, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(evolution_flash, "color:a", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_morph_fx_tween = create_tween()
	_morph_fx_tween.set_parallel(true)
	_morph_fx_tween.tween_property(portrait_frame, "scale", Vector2.ONE, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_morph_fx_tween.tween_property(_card_style, "border_color", CARD_BASE_BORDER, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_morph_fx_tween.tween_property(_card_style, "shadow_color", CARD_BASE_SHADOW, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_morph_fx_tween.tween_property(_portrait_style, "border_color", PORTRAIT_BASE_BORDER, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var msg: String = "¡Etapa %d / %d: %s!" % [new_morph.stage, max_stage, _current_morph_name]
	if not newly_unlocked.is_empty():
		msg += "\n¡Nueva presa desbloqueada: %s!" % ", ".join(newly_unlocked)
	evolution_banner.text = msg

	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()

	evolution_banner_panel.visible = true
	evolution_banner_panel.modulate.a = 0.0
	evolution_banner_panel.position.y = _banner_base_y - 14.0

	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(evolution_banner_panel, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(evolution_banner_panel, "position:y", _banner_base_y, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_banner_tween.set_parallel(false)
	_banner_tween.tween_interval(2.0)
	_banner_tween.tween_property(evolution_banner_panel, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_banner_tween.tween_callback(func() -> void: evolution_banner_panel.visible = false)


func _set_evolution_fill(ratio: float) -> void:
	_displayed_evo_ratio = clampf(ratio, 0.0, 1.0)
	evolution_bar_fill.visible = _displayed_evo_ratio > 0.004
	evolution_bar_fill.anchor_right = _displayed_evo_ratio
	evolution_bar_fill.offset_left = 1.0
	evolution_bar_fill.offset_right = -_displayed_evo_ratio
	if _evo_bar_mat != null:
		_evo_bar_mat.set_shader_parameter("fill_ratio", _displayed_evo_ratio)


func _set_dash_fill(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	dash_bar_fill.visible = clamped > 0.004
	dash_bar_fill.anchor_right = clamped
	dash_bar_fill.offset_left = 1.0
	dash_bar_fill.offset_right = -clamped
	if _dash_bar_mat != null:
		_dash_bar_mat.set_shader_parameter("fill_ratio", clamped)


func _trigger_evo_bar_flash(peak: float, duration: float) -> void:
	if _evo_flash_tween != null and _evo_flash_tween.is_valid():
		_evo_flash_tween.kill()
	_set_evo_flash_boost(peak)
	_evo_flash_tween = create_tween()
	_evo_flash_tween.tween_method(_set_evo_flash_boost, peak, 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_evo_flash_boost(val: float) -> void:
	if _evo_bar_mat != null:
		_evo_bar_mat.set_shader_parameter("flash_boost", val)


func _set_dash_flash_boost(val: float) -> void:
	if _dash_bar_mat != null:
		_dash_bar_mat.set_shader_parameter("flash_boost", val)


func _on_retry_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	retry_requested.emit()


func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	main_menu_requested.emit()
