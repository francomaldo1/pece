class_name OceanUITheme
extends RefCounted

## Utilidades compartidas de estilo visual oceánico (cristal oscuro azulado #071c2e al 82%,
## fondo abisal #04121f, acentos #38bdf8 / #22d3ee, tipografía #f0f9ff / #94d2eb y juice Tween).

const ABYSS_BG: Color = Color(0.015686, 0.070588, 0.121569, 0.80)
const GLASS_BG: Color = Color(0.027451, 0.109804, 0.180392, 0.82)
const GLASS_SUB_BG: Color = Color(0.015686, 0.070588, 0.121569, 0.76)
const ABYSS_GRADIENT_COLOR: Color = Color(0.015686, 0.070588, 0.121569, 0.82)

const CYAN_ACCENT: Color = Color(0.219608, 0.741176, 0.972549, 1.0)
const CYAN_HIGHLIGHT: Color = Color(0.133333, 0.827451, 0.933333, 1.0)
const GLASS_BORDER: Color = Color(0.219608, 0.741176, 0.972549, 0.45)
const SUBPANEL_BORDER: Color = Color(0.219608, 0.741176, 0.972549, 0.32)
const PANEL_SHADOW: Color = Color(0.0, 0.024, 0.06, 0.62)

const TITLE_COLOR: Color = Color(0.941176, 0.976471, 1.0, 1.0)
const TITLE_SHADOW: Color = Color(0.015686, 0.070588, 0.121569, 0.90)
const TITLE_GLOW: Color = Color(0.219608, 0.741176, 0.972549, 0.34)
const SUBTITLE_COLOR: Color = Color(0.580392, 0.823529, 0.921569, 0.96)
const HEADER_COLOR: Color = Color(0.219608, 0.741176, 0.972549, 0.94)
const BODY_COLOR: Color = Color(0.90, 0.96, 1.0, 0.96)
const VALUE_COLOR: Color = Color(0.580392, 0.86, 0.98, 0.98)

const FONT_FAMILIES: PackedStringArray = ["Segoe UI", "Montserrat", "Trebuchet MS", "Arial"]

static var _font_bold: SystemFont
static var _font_semibold: SystemFont
static var _font_regular: SystemFont
static var _grabber_tex: ImageTexture
static var _grabber_hi_tex: ImageTexture
static var _lock_tex: ImageTexture


static func get_bold_font() -> SystemFont:
	if _font_bold == null:
		_font_bold = _create_system_font(800)
	return _font_bold


static func get_semibold_font() -> SystemFont:
	if _font_semibold == null:
		_font_semibold = _create_system_font(600)
	return _font_semibold


static func get_regular_font() -> SystemFont:
	if _font_regular == null:
		_font_regular = _create_system_font(400)
	return _font_regular


static func _create_system_font(weight: int) -> SystemFont:
	var f: SystemFont = SystemFont.new()
	f.font_names = FONT_FAMILIES
	f.font_weight = weight
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return f


static func make_panel_style(
	corner_radius: int = 12,
	pad_x: float = 24.0,
	pad_y: float = 22.0,
	bg_alpha: float = 0.82
) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(GLASS_BG.r, GLASS_BG.g, GLASS_BG.b, bg_alpha)
	st.border_color = GLASS_BORDER
	st.set_border_width_all(1)
	st.set_corner_radius_all(corner_radius)
	st.shadow_size = 18
	st.shadow_offset = Vector2(0.0, 8.0)
	st.shadow_color = PANEL_SHADOW
	st.content_margin_left = pad_x
	st.content_margin_top = pad_y
	st.content_margin_right = pad_x
	st.content_margin_bottom = pad_y
	return st


static func make_subpanel_style(
	corner_radius: int = 12,
	pad_x: float = 16.0,
	pad_y: float = 12.0
) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = GLASS_SUB_BG
	st.border_color = SUBPANEL_BORDER
	st.set_border_width_all(1)
	st.set_corner_radius_all(corner_radius)
	st.content_margin_left = pad_x
	st.content_margin_top = pad_y
	st.content_margin_right = pad_x
	st.content_margin_bottom = pad_y
	return st


static func make_card_style(unlocked: bool, accent: Color) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = GLASS_BG if unlocked else Color(ABYSS_BG.r, ABYSS_BG.g, ABYSS_BG.b, 0.80)
	st.border_color = Color(accent.r, accent.g, accent.b, 0.60) if unlocked else Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.25)
	st.set_border_width_all(1)
	st.set_corner_radius_all(12)
	st.shadow_size = 14 if unlocked else 6
	st.shadow_offset = Vector2(0.0, 4.0)
	st.shadow_color = Color(0.0, 0.025, 0.065, 0.56)
	st.content_margin_left = 18.0
	st.content_margin_top = 16.0
	st.content_margin_right = 18.0
	st.content_margin_bottom = 16.0
	return st


static func make_badge_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 8.0
	st.content_margin_top = 3.0
	st.content_margin_right = 8.0
	st.content_margin_bottom = 3.0
	return st


static func make_menu_button_style(bg: Color, border: Color, corner_radius: int = 10) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(corner_radius)
	st.shadow_size = 10
	st.shadow_offset = Vector2(0.0, 3.0)
	st.shadow_color = Color(0.0, 0.02, 0.05, 0.36)
	st.content_margin_left = 24.0
	st.content_margin_top = 12.0
	st.content_margin_right = 24.0
	st.content_margin_bottom = 12.0
	return st


static func style_title_label(lbl: Label, is_hero: bool = false) -> void:
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", get_bold_font())
	lbl.add_theme_color_override("font_color", TITLE_COLOR)
	lbl.add_theme_color_override("font_shadow_color", TITLE_SHADOW)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.add_theme_constant_override("shadow_outline_size", 10 if is_hero else 5)
	if is_hero:
		lbl.add_theme_color_override("font_outline_color", TITLE_GLOW)
		lbl.add_theme_constant_override("outline_size", 3)


static func style_subtitle_label(lbl: Label) -> void:
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", get_regular_font())
	lbl.add_theme_color_override("font_color", SUBTITLE_COLOR)


static func style_section_header(lbl: Label) -> void:
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", get_semibold_font())
	lbl.add_theme_color_override("font_color", HEADER_COLOR)


static func style_primary_button(btn: Button) -> void:
	attach_button_juice(
		btn,
		Color(0.055, 0.34, 0.48, 0.90),
		Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.85),
		Color(0.085, 0.45, 0.62, 0.98),
		Color(CYAN_HIGHLIGHT.r, CYAN_HIGHLIGHT.g, CYAN_HIGHLIGHT.b, 1.0),
		Color(0.04, 0.25, 0.37, 0.98)
	)


static func style_secondary_button(btn: Button) -> void:
	attach_button_juice(
		btn,
		Color(0.027451, 0.145, 0.235, 0.84),
		Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.45),
		Color(0.055, 0.25, 0.38, 0.95),
		Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.92),
		Color(0.02, 0.11, 0.19, 0.96)
	)


static func style_danger_button(btn: Button) -> void:
	attach_button_juice(
		btn,
		Color(0.11, 0.08, 0.15, 0.84),
		Color(0.92, 0.44, 0.40, 0.50),
		Color(0.21, 0.12, 0.18, 0.95),
		Color(1.0, 0.58, 0.50, 0.92),
		Color(0.08, 0.06, 0.11, 0.96)
	)


static func style_disabled_button(btn: Button) -> void:
	var dis: StyleBoxFlat = StyleBoxFlat.new()
	dis.bg_color = Color(0.019608, 0.062745, 0.105882, 0.72)
	dis.border_color = Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.20)
	dis.set_border_width_all(1)
	dis.set_corner_radius_all(10)
	dis.content_margin_left = 24.0
	dis.content_margin_top = 12.0
	dis.content_margin_right = 24.0
	dis.content_margin_bottom = 12.0
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
	btn.add_theme_font_override("font", get_semibold_font())
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("normal", dis)
	btn.add_theme_color_override("font_disabled_color", Color(0.52, 0.68, 0.78, 0.72))


static func attach_button_juice(
	btn: Button,
	bg: Color,
	border: Color,
	hover_bg: Color,
	hover_border: Color,
	pressed_bg: Color
) -> void:
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var base_shadow: Color = Color(0.0, 0.02, 0.05, 0.36)
	var hover_shadow: Color = Color(hover_border.r, hover_border.g, hover_border.b, 0.26)

	var live_style: StyleBoxFlat = StyleBoxFlat.new()
	live_style.bg_color = bg
	live_style.border_color = border
	live_style.set_border_width_all(1)
	live_style.set_corner_radius_all(10)
	live_style.shadow_size = 10
	live_style.shadow_offset = Vector2(0.0, 3.0)
	live_style.shadow_color = base_shadow
	live_style.content_margin_left = 24.0
	live_style.content_margin_top = 12.0
	live_style.content_margin_right = 24.0
	live_style.content_margin_bottom = 12.0

	var pressed: StyleBoxFlat = live_style.duplicate() as StyleBoxFlat
	pressed.bg_color = pressed_bg
	pressed.border_color = hover_border

	btn.add_theme_font_override("font", get_semibold_font())
	btn.add_theme_stylebox_override("normal", live_style)
	btn.add_theme_stylebox_override("hover", live_style)
	btn.add_theme_stylebox_override("focus", live_style)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", TITLE_COLOR)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.82, 0.96, 1.0, 1.0))

	if btn.has_meta(&"_ocean_juice_bound"):
		return
	btn.set_meta(&"_ocean_juice_bound", true)

	var cb: Callable = func() -> void:
		if not is_instance_valid(btn) or btn.is_queued_for_deletion():
			return
		var prev: Tween = btn.get_meta(&"_ocean_hover_tween", null) as Tween
		if prev != null and prev.is_valid():
			prev.kill()
		var active: bool = btn.is_hovered() or btn.has_focus()
		var tw: Tween = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(live_style, "bg_color", hover_bg if active else bg, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(live_style, "border_color", hover_border if active else border, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(live_style, "shadow_color", hover_shadow if active else base_shadow, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		btn.set_meta(&"_ocean_hover_tween", tw)

	btn.mouse_entered.connect(cb)
	btn.mouse_exited.connect(cb)
	btn.focus_entered.connect(cb)
	btn.focus_exited.connect(cb)


static func apply_button_style(
	btn: Button,
	bg: Color,
	border: Color,
	hover_bg: Color,
	hover_border: Color,
	pressed_bg: Color
) -> void:
	attach_button_juice(btn, bg, border, hover_bg, hover_border, pressed_bg)


static func style_slider(slider: HSlider) -> void:
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var track_style: StyleBoxFlat = StyleBoxFlat.new()
	track_style.bg_color = Color(ABYSS_BG.r, ABYSS_BG.g, ABYSS_BG.b, 0.94)
	track_style.border_color = Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.36)
	track_style.set_border_width_all(1)
	track_style.set_corner_radius_all(4)
	track_style.content_margin_top = 4.0
	track_style.content_margin_bottom = 4.0

	var fill_style: StyleBoxFlat = StyleBoxFlat.new()
	fill_style.bg_color = Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.92)
	fill_style.set_corner_radius_all(4)
	fill_style.content_margin_top = 4.0
	fill_style.content_margin_bottom = 4.0

	var fill_hi_style: StyleBoxFlat = fill_style.duplicate() as StyleBoxFlat
	fill_hi_style.bg_color = CYAN_HIGHLIGHT

	if _grabber_tex == null:
		_grabber_tex = _create_grabber_texture(Color(0.90, 0.98, 1.0, 1.0), CYAN_ACCENT)
	if _grabber_hi_tex == null:
		_grabber_hi_tex = _create_grabber_texture(Color.WHITE, CYAN_HIGHLIGHT)

	slider.add_theme_stylebox_override("slider", track_style)
	slider.add_theme_stylebox_override("grabber_area", fill_style)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi_style)
	slider.add_theme_icon_override("grabber", _grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", _grabber_hi_tex)


static func style_toggle_button(btn: CheckButton) -> void:
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.027451, 0.12549, 0.211765, 0.84)
	normal.border_color = GLASS_BORDER
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 14.0
	normal.content_margin_top = 6.0
	normal.content_margin_right = 14.0
	normal.content_margin_bottom = 6.0

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.054902, 0.235294, 0.360784, 0.94)
	hover.border_color = Color(CYAN_ACCENT.r, CYAN_ACCENT.g, CYAN_ACCENT.b, 0.92)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.058824, 0.317647, 0.458824, 0.95)
	pressed.border_color = CYAN_HIGHLIGHT

	btn.add_theme_font_override("font", get_semibold_font())
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("hover_pressed", hover)
	btn.add_theme_color_override("font_color", TITLE_COLOR)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(0.58, 0.95, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_pressed_color", Color.WHITE)


static func create_lock_icon_texture() -> ImageTexture:
	if _lock_tex != null:
		return _lock_tex

	var size_px: int = 36
	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var col_body: Color = Color(0.48, 0.78, 0.90, 0.92)
	var col_shackle: Color = Color(0.62, 0.88, 0.96, 0.92)
	var col_hole: Color = Color(0.02, 0.08, 0.14, 0.96)

	var cx: float = 18.0
	for y: int in range(size_px):
		for x: int in range(size_px):
			var px: float = float(x) + 0.5
			var py: float = float(y) + 0.5

			var arc_cy: float = 13.5
			if py <= 16.0:
				var d_arc: float = Vector2(px, py).distance_to(Vector2(cx, arc_cy))
				var in_ring: bool = d_arc >= 4.4 and d_arc <= 7.4 and py <= arc_cy
				var in_legs: bool = py >= arc_cy and py <= 16.5 and (absf(px - (cx - 5.9)) <= 1.5 or absf(px - (cx + 5.9)) <= 1.5)
				if in_ring or in_legs:
					img.set_pixel(x, y, col_shackle)

			if px >= 8.0 and px <= 28.0 and py >= 16.0 and py <= 31.0:
				var dx_corner: float = maxf(0.0, maxf(11.0 - px, px - 25.0))
				var dy_corner: float = maxf(0.0, maxf(19.0 - py, py - 28.0))
				if Vector2(dx_corner, dy_corner).length() <= 3.0:
					var is_keyhole_top: bool = Vector2(px, py).distance_to(Vector2(cx, 22.0)) <= 2.1
					var is_keyhole_slot: bool = absf(px - cx) <= 1.1 and py >= 22.0 and py <= 26.8
					img.set_pixel(x, y, col_hole if (is_keyhole_top or is_keyhole_slot) else col_body)

	_lock_tex = ImageTexture.create_from_image(img)
	return _lock_tex


static func _create_grabber_texture(core_col: Color, rim_col: Color) -> ImageTexture:
	var size_px: int = 14
	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: Vector2 = Vector2(float(size_px) * 0.5, float(size_px) * 0.5)
	var radius: float = 5.6
	for y: int in range(size_px):
		for x: int in range(size_px):
			var d: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center) / radius
			if d > 1.0:
				continue
			var aa: float = clampf((1.0 - d) / 0.18, 0.0, 1.0)
			var col: Color = core_col.lerp(rim_col, smoothstep(0.45, 0.88, d))
			img.set_pixel(x, y, Color(col.r, col.g, col.b, aa))
	return ImageTexture.create_from_image(img)
