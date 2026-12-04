class_name DistantFishSchools
extends Node2D

## Cardúmenes diminutos y azulados cruzando suavemente el fondo lejano para dar escala al océano.

@export var span_width: float = 1750.0
@export var min_y: float = 130.0
@export var max_y: float = 590.0
@export var school_count: int = 5

var _schools: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4096

	for i: int in range(school_count):
		var dir_x: float = 1.0 if i % 2 == 0 else -1.0
		var fish_offsets: Array[Vector2] = []
		var fish_scales: Array[float] = []
		var count: int = rng.randi_range(10, 16)
		for _j: int in range(count):
			fish_offsets.append(Vector2(rng.randf_range(-58.0, 58.0), rng.randf_range(-24.0, 24.0)))
			fish_scales.append(rng.randf_range(0.75, 1.25))

		_schools.append({
			"pos": Vector2(rng.randf_range(40.0, span_width - 40.0), rng.randf_range(min_y, max_y)),
			"dir_x": dir_x,
			"speed": rng.randf_range(18.0, 32.0),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.16, 0.28),
			"offsets": fish_offsets,
			"scales": fish_scales,
		})


func _process(delta: float) -> void:
	_time += delta
	for school: Dictionary in _schools:
		var pos: Vector2 = school["pos"] as Vector2
		var dir_x: float = float(school["dir_x"])
		var spd: float = float(school["speed"])
		var ph: float = float(school["phase"])

		pos.x += dir_x * spd * delta
		pos.y += sin(_time * 0.8 + ph) * 6.0 * delta

		if dir_x > 0.0 and pos.x > span_width + 120.0:
			pos.x = -120.0
		elif dir_x < 0.0 and pos.x < -120.0:
			pos.x = span_width + 120.0

		school["pos"] = pos

	queue_redraw()


func _draw() -> void:
	for school: Dictionary in _schools:
		var base_pos: Vector2 = school["pos"] as Vector2
		var dir_x: float = float(school["dir_x"])
		var alpha: float = float(school["alpha"])
		var ph: float = float(school["phase"])
		var offsets: Array = school["offsets"] as Array
		var scales: Array = school["scales"] as Array
		var col: Color = Color(0.20, 0.54, 0.70, alpha)

		for i: int in range(offsets.size()):
			var off: Vector2 = offsets[i] as Vector2
			var sc: float = float(scales[i])
			var wobble_y: float = sin(_time * 2.4 + ph + float(i) * 0.6) * 1.8
			var p: Vector2 = base_pos + Vector2(off.x, off.y + wobble_y)
			var len_x: float = 6.5 * sc * dir_x
			var h_y: float = 2.0 * sc

			var poly: PackedVector2Array = PackedVector2Array([
				p + Vector2(len_x, 0.0),
				p + Vector2(-len_x * 0.45, -h_y),
				p + Vector2(-len_x * 0.95, 0.0),
				p + Vector2(-len_x * 0.45, h_y),
			])
			draw_colored_polygon(poly, col)
			var tail: PackedVector2Array = PackedVector2Array([
				p + Vector2(-len_x * 0.85, 0.0),
				p + Vector2(-len_x * 1.35, -h_y * 1.1),
				p + Vector2(-len_x * 1.35, h_y * 1.1),
			])
			draw_colored_polygon(tail, col)
