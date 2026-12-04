class_name OceanMapCanvas
extends Control

## Lienzo decorativo para la carta náutica de Modo Historia:
## dibuja zonas de profundidad, detalles batimétricos y la ruta curva discontinua sin capturar input.

const OceanUIThemeType = preload("res://scripts/ui/ocean_ui_theme.gd")

const DEPTH_MARKS: Array[Dictionary] = [
	{"ratio": 0.08, "label": "0m", "dashed": true},
	{"ratio": 0.34, "label": "50m", "dashed": false},
	{"ratio": 0.60, "label": "150m", "dashed": false},
	{"ratio": 0.85, "label": "300m+", "dashed": false},
]

const INNER_LEFT_PAD: float = 68.0
const INNER_RIGHT_PAD: float = 48.0
const INNER_TOP_PAD: float = 36.0
const INNER_BOTTOM_PAD: float = 78.0

var _node_points: Array[Vector2] = []
var _node_unlocked: Array[bool] = []
var _selected_index: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_route_data(points: Array[Vector2], unlocked_flags: Array[bool], selected_index: int) -> void:
	_node_points = points.duplicate()
	_node_unlocked = unlocked_flags.duplicate()
	_selected_index = selected_index
	queue_redraw()


func compute_node_pixel_pos(anchor: Vector2) -> Vector2:
	var usable_w: float = maxf(size.x - INNER_LEFT_PAD - INNER_RIGHT_PAD, 1.0)
	var usable_h: float = maxf(size.y - INNER_TOP_PAD - INNER_BOTTOM_PAD, 1.0)
	return Vector2(
		INNER_LEFT_PAD + clampf(anchor.x, 0.0, 1.0) * usable_w,
		INNER_TOP_PAD + clampf(anchor.y, 0.0, 1.0) * usable_h
	)


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return

	_draw_depth_zones()
	_draw_bathymetric_grid()
	_draw_depth_lines()
	_draw_compass_and_frame()
	_draw_route_curves()


func _draw_depth_zones() -> void:
	var y_top_mid: float = size.y * 0.34
	var y_mid_deep: float = size.y * 0.64
	draw_rect(Rect2(0.0, 0.0, size.x, y_top_mid), Color(0.04, 0.24, 0.36, 0.03), true)
	draw_rect(Rect2(0.0, y_top_mid, size.x, y_mid_deep - y_top_mid), Color(0.02, 0.11, 0.20, 0.07), true)
	draw_rect(Rect2(0.0, y_mid_deep, size.x, size.y - y_mid_deep), Color(0.01, 0.05, 0.11, 0.12), true)


func _draw_bathymetric_grid() -> void:
	var meridian_col: Color = Color(0.219608, 0.741176, 0.972549, 0.055)
	for i: int in range(1, 5):
		var x: float = size.x * (float(i) / 5.0)
		draw_line(Vector2(x, 14.0), Vector2(x, size.y - 14.0), meridian_col, 1.0)

	var contour_col: Color = Color(0.219608, 0.741176, 0.972549, 0.07)
	for band: int in range(3):
		var base_y: float = size.y * (0.22 + float(band) * 0.27)
		var pts: PackedVector2Array = PackedVector2Array()
		for step: int in range(25):
			var t: float = float(step) / 24.0
			var x: float = lerpf(16.0, size.x - 16.0, t)
			var wave: float = sin(t * TAU * 1.35 + float(band) * 1.7) * 12.0
			pts.append(Vector2(x, base_y + wave))
		draw_polyline(pts, contour_col, 1.0, true)


func _draw_depth_lines() -> void:
	var font_lbl: Font = OceanUIThemeType.get_semibold_font()
	var line_col: Color = Color(0.219608, 0.741176, 0.972549, 0.15)
	var tick_col: Color = Color(0.219608, 0.741176, 0.972549, 0.34)
	var text_col: Color = Color(0.580392, 0.823529, 0.921569, 0.68)

	for mark: Dictionary in DEPTH_MARKS:
		var y: float = size.y * float(mark["ratio"])
		var label_txt: String = str(mark["label"])
		var is_dashed: bool = bool(mark["dashed"])

		draw_line(Vector2(10.0, y), Vector2(18.0, y), tick_col, 1.5)
		if is_dashed:
			_draw_dashed_polyline(
				PackedVector2Array([Vector2(56.0, y), Vector2(size.x - 14.0, y)]),
				7.0,
				6.0,
				Color(0.219608, 0.741176, 0.972549, 0.22),
				1.2
			)
		else:
			draw_line(Vector2(56.0, y), Vector2(size.x - 14.0, y), line_col, 1.0)

		draw_string(font_lbl, Vector2(20.0, y + 3.5), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_col)


func _draw_compass_and_frame() -> void:
	var tick_col: Color = Color(0.219608, 0.741176, 0.972549, 0.24)
	var w: float = size.x
	var h: float = size.y
	var pad: float = 10.0
	var arm: float = 14.0

	draw_line(Vector2(pad, pad), Vector2(pad + arm, pad), tick_col, 1.5)
	draw_line(Vector2(pad, pad), Vector2(pad, pad + arm), tick_col, 1.5)
	draw_line(Vector2(w - pad, h - pad), Vector2(w - pad - arm, h - pad), tick_col, 1.5)
	draw_line(Vector2(w - pad, h - pad), Vector2(w - pad, h - pad - arm), tick_col, 1.5)

	var center: Vector2 = Vector2(w - 40.0, 42.0)
	var radius: float = 16.0
	draw_arc(center, radius, 0.0, TAU, 32, Color(0.219608, 0.741176, 0.972549, 0.24), 1.2, true)
	draw_arc(center, radius * 0.52, 0.0, TAU, 24, Color(0.219608, 0.741176, 0.972549, 0.14), 1.0, true)
	draw_line(center - Vector2(radius + 3.0, 0.0), center + Vector2(radius + 3.0, 0.0), Color(0.580392, 0.823529, 0.921569, 0.22), 1.0)
	draw_line(center - Vector2(0.0, radius + 3.0), center + Vector2(0.0, radius + 3.0), Color(0.580392, 0.823529, 0.921569, 0.22), 1.0)

	var north_arrow: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius - 1.0),
		center + Vector2(3.5, -4.0),
		center + Vector2(0.0, -6.5),
		center + Vector2(-3.5, -4.0),
	])
	draw_colored_polygon(north_arrow, Color(0.133333, 0.827451, 0.933333, 0.42))

	var font_lbl: Font = OceanUIThemeType.get_semibold_font()
	draw_string(font_lbl, Vector2(center.x - 4.0, center.y - radius - 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.580392, 0.823529, 0.921569, 0.56))
	draw_string(font_lbl, Vector2(w - 190.0, 26.0), "CARTA BATIMÉTRICA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.580392, 0.823529, 0.921569, 0.40))


func _draw_route_curves() -> void:
	if _node_points.size() < 2:
		return

	for i: int in range(_node_points.size() - 1):
		var p0: Vector2 = _node_points[i]
		var p1: Vector2 = _node_points[i + 1]
		var delta_p: Vector2 = p1 - p0
		var c1: Vector2 = p0 + Vector2(delta_p.x * 0.48, delta_p.y * 0.10)
		var c2: Vector2 = p1 - Vector2(delta_p.x * 0.12, delta_p.y * 0.52)

		var samples: PackedVector2Array = _sample_cubic_bezier(p0, c1, c2, p1, 36)
		var seg_unlocked: bool = i < _node_unlocked.size() and _node_unlocked[i]
		var is_touching_selected: bool = (i == _selected_index or i + 1 == _selected_index)

		var glow_alpha: float = 0.13 if is_touching_selected else 0.08
		var dash_alpha: float = 0.66 if seg_unlocked else (0.42 if is_touching_selected else 0.28)
		var glow_col: Color = Color(0.219608, 0.741176, 0.972549, glow_alpha)
		var dash_col: Color = Color(0.219608, 0.741176, 0.972549, dash_alpha)

		draw_polyline(samples, glow_col, 6.0, true)
		_draw_dashed_polyline(samples, 8.0, 7.0, dash_col, 2.2)

		var mid_pt: Vector2 = _eval_cubic_bezier(p0, c1, c2, p1, 0.5)
		draw_circle(mid_pt, 2.6, Color(0.133333, 0.827451, 0.933333, dash_alpha))


func _sample_cubic_bezier(p0: Vector2, c1: Vector2, c2: Vector2, p1: Vector2, steps: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for s: int in range(steps + 1):
		var t: float = float(s) / float(steps)
		pts.append(_eval_cubic_bezier(p0, c1, c2, p1, t))
	return pts


func _eval_cubic_bezier(p0: Vector2, c1: Vector2, c2: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	var tt: float = t * t
	var uu: float = u * u
	return (uu * u) * p0 + (3.0 * uu * t) * c1 + (3.0 * u * tt) * c2 + (tt * t) * p1


func _draw_dashed_polyline(
	pts: PackedVector2Array,
	dash_len: float,
	gap_len: float,
	col: Color,
	width: float
) -> void:
	if pts.size() < 2:
		return

	var drawing_dash: bool = true
	var remaining: float = dash_len

	for idx: int in range(pts.size() - 1):
		var seg_start: Vector2 = pts[idx]
		var seg_end: Vector2 = pts[idx + 1]
		var seg_vec: Vector2 = seg_end - seg_start
		var seg_len: float = seg_vec.length()
		if seg_len <= 0.0001:
			continue

		var dir: Vector2 = seg_vec / seg_len
		var walked: float = 0.0
		while walked < seg_len:
			var step_len: float = minf(remaining, seg_len - walked)
			var a: Vector2 = seg_start + dir * walked
			var b: Vector2 = a + dir * step_len
			if drawing_dash:
				draw_line(a, b, col, width, true)
			walked += step_len
			remaining -= step_len
			if remaining <= 0.0001:
				drawing_dash = not drawing_dash
				remaining = dash_len if drawing_dash else gap_len
