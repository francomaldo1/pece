class_name ReefEnvironment
extends Node2D

## Escenario submarino del Nivel 1 en múltiples capas Parallax2D + plano jugable:
## relieve orgánico escalonado, bosque denso de algas altas, columnas de burbujas,
## rayos de luz más vivos y superficie del agua ondulando en la zona superior.

const FAR_BACKDROP_SHADER: Shader = preload("res://assets/shaders/far_backdrop_blur.gdshader")
const MID_REEF_SHADER: Shader = preload("res://assets/shaders/mid_reef_seabed.gdshader")
const ROCK_CAUSTICS_SHADER: Shader = preload("res://assets/shaders/reef_rock_caustics.gdshader")
const SWAY_SHADER: Shader = preload("res://assets/shaders/underwater_sway.gdshader")
const SUN_RAYS_SHADER: Shader = preload("res://assets/shaders/sun_rays.gdshader")
const FOREGROUND_BLUR_SHADER: Shader = preload("res://assets/shaders/foreground_blur.gdshader")
const WATER_SURFACE_SHADER: Shader = preload("res://assets/shaders/water_surface.gdshader")
const BUBBLE_CLIP_SHADER: Shader = preload("res://assets/shaders/bubble_surface_clip.gdshader")

const TEX_BACKDROP: Texture2D = preload("res://assets/environment/reef_backdrop.png")
const TEX_ROCK_01: Texture2D = preload("res://assets/environment/rock_01.png")
const TEX_ROCK_02: Texture2D = preload("res://assets/environment/rock_02.png")
const TEX_CORAL_01: Texture2D = preload("res://assets/environment/coral_01.png")
const TEX_KELP_01: Texture2D = preload("res://assets/environment/kelp_01.png")
const TEX_KELP_02: Texture2D = preload("res://assets/environment/kelp_02.png")
const TEX_ANEMONE_01: Texture2D = preload("res://assets/environment/anemone_01.png")
const TEX_ANEMONE_02: Texture2D = preload("res://assets/environment/anemone_02.png")
const TEX_ANEMONE_03: Texture2D = preload("res://assets/environment/anemone_03.png")

const TEX_ROCK_01_N: Texture2D = preload("res://assets/environment/rock_01_normal.png")
const TEX_ROCK_02_N: Texture2D = preload("res://assets/environment/rock_02_normal.png")
const TEX_CORAL_01_N: Texture2D = preload("res://assets/environment/coral_01_normal.png")
const TEX_KELP_01_N: Texture2D = preload("res://assets/environment/kelp_01_normal.png")
const TEX_KELP_02_N: Texture2D = preload("res://assets/environment/kelp_02_normal.png")
const TEX_ANEMONE_01_N: Texture2D = preload("res://assets/environment/anemone_01_normal.png")
const TEX_ANEMONE_02_N: Texture2D = preload("res://assets/environment/anemone_02_normal.png")
const TEX_ANEMONE_03_N: Texture2D = preload("res://assets/environment/anemone_03_normal.png")

const MID_RECT_ORIGIN: Vector2 = Vector2(-120.0, 0.0)
const MID_RECT_SIZE: Vector2 = Vector2(2240.0, 1140.0)

@export_group("Sun Rays")
@export_range(0.0, 1.0, 0.01) var ray_intensity: float = 0.24:
	set(value):
		ray_intensity = value
		_sync_sun_rays_materials()
@export_range(0.0, 1.0, 0.02) var front_ray_ratio: float = 0.38:
	set(value):
		front_ray_ratio = value
		_sync_sun_rays_materials()
@export_range(0.0, 2.0, 0.01) var ray_speed: float = 0.22:
	set(value):
		ray_speed = value
		_sync_sun_rays_materials()
@export_range(-1.2, 1.2, 0.02) var ray_angle: float = 0.28:
	set(value):
		ray_angle = value
		_sync_sun_rays_materials()
@export_range(0.0, 1.5, 0.02) var ray_spread: float = 0.42:
	set(value):
		ray_spread = value
		_sync_sun_rays_materials()
@export var ray_color: Color = Color(0.42, 0.84, 0.88, 1.0):
	set(value):
		ray_color = value
		_sync_sun_rays_materials()
@export_range(0.2, 1.2, 0.02) var fade_depth: float = 0.82:
	set(value):
		fade_depth = value
		_sync_sun_rays_materials()

var _far_parallax: Parallax2D
var _back_reef_parallax: Parallax2D
var _mid_parallax: Parallax2D
var _playable_layer: Node2D
var _sun_rays_back_parallax: Parallax2D
var _sun_rays_front_parallax: Parallax2D
var _sun_rays_back_mat: ShaderMaterial
var _sun_rays_front_mat: ShaderMaterial
var _near_parallax: Parallax2D
var _ct_cache: Dictionary = {}


func _ready() -> void:
	_build_far_layer()
	_build_back_reef_layer()
	_build_mid_layer()
	_build_playable_layer()
	_build_water_surface()
	_build_sun_rays_layers()
	_build_near_layer()


func _build_far_layer() -> void:
	_far_parallax = Parallax2D.new()
	_far_parallax.name = "ParallaxFar"
	_far_parallax.scroll_scale = Vector2(0.18, 0.18)
	_far_parallax.z_index = -20
	add_child(_far_parallax)

	var backdrop: TextureRect = TextureRect.new()
	backdrop.name = "FarBackdrop"
	backdrop.texture = TEX_BACKDROP
	backdrop.position = Vector2(-80.0, -60.0)
	backdrop.size = Vector2(1680.0, 980.0)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.light_mask = 0
	var far_mat: ShaderMaterial = ShaderMaterial.new()
	far_mat.shader = FAR_BACKDROP_SHADER
	far_mat.set_shader_parameter("blur_radius", 2.2)
	far_mat.set_shader_parameter("tint_strength", 0.46)
	backdrop.material = far_mat
	_far_parallax.add_child(backdrop)

	var schools: DistantFishSchools = DistantFishSchools.new()
	schools.name = "DistantFishSchools"
	schools.light_mask = 0
	_far_parallax.add_child(schools)


func _build_back_reef_layer() -> void:
	_back_reef_parallax = Parallax2D.new()
	_back_reef_parallax.name = "ParallaxBackReef"
	_back_reef_parallax.scroll_scale = Vector2(0.36, 0.36)
	_back_reef_parallax.z_index = -14
	add_child(_back_reef_parallax)

	var rock_textures: Array[Texture2D] = [TEX_ROCK_01, TEX_ROCK_02]
	var flora_textures: Array[Texture2D] = [TEX_KELP_01, TEX_CORAL_01]

	# Siluetas de farallones altos en extremos y elevaciones medias lejanas
	var back_rocks: Array[Dictionary] = [
		{"x": 20.0, "var": 0, "scale": 0.64, "flip": false, "y": 845.0},
		{"x": 150.0, "var": 1, "scale": 0.56, "flip": true, "y": 720.0},
		{"x": 270.0, "var": 0, "scale": 0.48, "flip": true, "y": 875.0},
		{"x": 585.0, "var": 1, "scale": 0.58, "flip": false, "y": 830.0},
		{"x": 1105.0, "var": 0, "scale": 0.52, "flip": true, "y": 835.0},
		{"x": 1435.0, "var": 1, "scale": 0.60, "flip": false, "y": 840.0},
		{"x": 1575.0, "var": 0, "scale": 0.62, "flip": false, "y": 715.0},
		{"x": 1705.0, "var": 1, "scale": 0.66, "flip": true, "y": 825.0},
	]
	for i: int in range(back_rocks.size()):
		var spec: Dictionary = back_rocks[i]
		var r_idx: int = int(spec["var"])
		_add_reef_rock(
			_back_reef_parallax,
			"BackReefRock_%d" % i,
			rock_textures[r_idx],
			Vector2(float(spec["x"]), float(spec["y"])),
			float(spec["scale"]),
			bool(spec["flip"]),
			Color(0.24, 0.43, 0.59, 0.92),
			0.08,
			float(i) * 1.4
		)

	var back_flora: Array[Dictionary] = [
		{"x": 135.0, "kind": 0, "scale": Vector2(0.55, 0.95), "base_y": 755.0, "spd": 1.44, "vtx": 58.0, "phase": 0.7},
		{"x": 580.0, "kind": 1, "scale": Vector2(0.36, 0.36), "base_y": 805.0, "spd": 1.56, "vtx": 42.0, "phase": 2.318},
		{"x": 1110.0, "kind": 1, "scale": Vector2(-0.34, 0.34), "base_y": 815.0, "spd": 1.48, "vtx": 42.0, "phase": 3.936},
		{"x": 1530.0, "kind": 0, "scale": Vector2(0.65, 1.25), "base_y": 765.0, "spd": 1.66, "vtx": 58.0, "phase": 5.554},
		{"x": 1650.0, "kind": 0, "scale": Vector2(-0.70, 1.40), "base_y": 730.0, "spd": 1.75, "vtx": 58.0, "phase": 7.172},
	]
	for i: int in range(back_flora.size()):
		var spot: Dictionary = back_flora[i]
		var kind: int = int(spot["kind"])
		_add_swaying_prop(
			_back_reef_parallax,
			"BackReefFlora_%d" % i,
			flora_textures[kind],
			Vector2(float(spot["x"]), float(spot["base_y"])),
			spot["scale"] as Vector2,
			float(spot["spd"]),
			0.068,
			float(spot["phase"]),
			0.0,
			3.2,
			0.0,
			Color(0.22, 0.43, 0.59, 0.74),
			float(spot["vtx"])
		)


func _build_mid_layer() -> void:
	_mid_parallax = Parallax2D.new()
	_mid_parallax.name = "ParallaxMid"
	_mid_parallax.scroll_scale = Vector2(0.55, 0.55)
	_mid_parallax.z_index = -10
	add_child(_mid_parallax)

	var sand_rect: ColorRect = ColorRect.new()
	sand_rect.name = "SeabedSandRect"
	sand_rect.position = MID_RECT_ORIGIN
	sand_rect.size = MID_RECT_SIZE
	sand_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sand_mat: ShaderMaterial = ShaderMaterial.new()
	sand_mat.shader = MID_REEF_SHADER
	sand_rect.material = sand_mat
	_mid_parallax.add_child(sand_rect)

	var rock_textures: Array[Texture2D] = [TEX_ROCK_01, TEX_ROCK_02]
	var anemone_textures: Array[Texture2D] = [TEX_ANEMONE_01, TEX_ANEMONE_02, TEX_ANEMONE_03]

	# Terrazas traseras con escalonamiento pronunciado y valles abiertos
	var rear_rocks: Array[Dictionary] = [
		{"x": -35.0, "var": 1, "scale": 0.62, "flip": false, "y": 875.0},
		{"x": 140.0, "var": 0, "scale": 0.56, "flip": true, "y": 845.0},
		{"x": 300.0, "var": 1, "scale": 0.52, "flip": false, "y": 950.0},
		{"x": 755.0, "var": 0, "scale": 0.54, "flip": false, "y": 900.0},
		{"x": 910.0, "var": 1, "scale": 0.58, "flip": true, "y": 945.0},
		{"x": 1355.0, "var": 1, "scale": 0.56, "flip": false, "y": 905.0},
		{"x": 1500.0, "var": 0, "scale": 0.52, "flip": true, "y": 955.0},
		{"x": 1685.0, "var": 1, "scale": 0.62, "flip": false, "y": 885.0},
		{"x": 1885.0, "var": 0, "scale": 0.60, "flip": true, "y": 825.0},
		{"x": 2035.0, "var": 1, "scale": 0.64, "flip": true, "y": 890.0},
	]
	for i: int in range(rear_rocks.size()):
		var spec: Dictionary = rear_rocks[i]
		var r_idx: int = int(spec["var"])
		var tint: Color = Color(0.39, 0.57, 0.73, 1.0) if r_idx == 0 else Color(0.47, 0.60, 0.76, 1.0)
		_add_reef_rock(
			_mid_parallax,
			"RearRock_%d" % i,
			rock_textures[r_idx],
			Vector2(float(spec["x"]), float(spec["y"])),
			float(spec["scale"]),
			bool(spec["flip"]),
			tint,
			0.14,
			float(i) * 1.15
		)

	# Dosel trasero del bosque de algas altas (lado derecho de ParallaxMid)
	var mid_kelp_forest: Array[Dictionary] = [
		{"x": 1525.0, "scale_x": 0.56, "scale_y": 1.28, "base_y": 985.0, "spd": 1.54, "amp": 0.070, "freq": 3.0, "vtx": 66.0, "phase": 11.30},
		{"x": 1615.0, "scale_x": -0.62, "scale_y": 1.52, "base_y": 945.0, "spd": 1.72, "amp": 0.072, "freq": 3.2, "vtx": 70.0, "phase": 12.92},
		{"x": 1705.0, "scale_x": 0.66, "scale_y": 1.72, "base_y": 910.0, "spd": 1.48, "amp": 0.074, "freq": 2.9, "vtx": 74.0, "phase": 14.54},
		{"x": 1795.0, "scale_x": -0.68, "scale_y": 1.85, "base_y": 895.0, "spd": 1.82, "amp": 0.070, "freq": 3.3, "vtx": 76.0, "phase": 16.16},
		{"x": 1875.0, "scale_x": 0.64, "scale_y": 1.65, "base_y": 875.0, "spd": 1.64, "amp": 0.068, "freq": 3.1, "vtx": 72.0, "phase": 17.78},
		{"x": 1945.0, "scale_x": -0.60, "scale_y": 1.48, "base_y": 905.0, "spd": 1.92, "amp": 0.074, "freq": 3.4, "vtx": 68.0, "phase": 19.40},
		{"x": 2010.0, "scale_x": 0.58, "scale_y": 1.38, "base_y": 935.0, "spd": 1.58, "amp": 0.068, "freq": 3.0, "vtx": 64.0, "phase": 21.02},
	]
	for i: int in range(mid_kelp_forest.size()):
		var k: Dictionary = mid_kelp_forest[i]
		_add_swaying_prop(
			_mid_parallax,
			"MidKelpForest_%d" % i,
			TEX_KELP_01,
			Vector2(float(k["x"]), float(k["base_y"])),
			Vector2(float(k["scale_x"]), float(k["scale_y"])),
			float(k["spd"]),
			float(k["amp"]),
			float(k["phase"]),
			0.0,
			float(k["freq"]),
			0.0,
			Color(0.32, 0.58, 0.68, 0.84),
			float(k["vtx"])
		)

	# Matas variadas de kelp y gorgonias en el resto del arrecife
	var mid_flora: Array[Dictionary] = [
		{"x": 55.0, "tex": TEX_KELP_01, "scale": Vector2(0.56, 0.95), "base_y": 910.0, "spd": 1.62, "amp": 0.070, "freq": 3.2, "vtx": 62.0, "tint": Color(0.46, 0.68, 0.78, 0.90)},
		{"x": 225.0, "tex": TEX_CORAL_01, "scale": Vector2(0.40, 0.40), "base_y": 930.0, "spd": 1.55, "amp": 0.056, "freq": 3.8, "vtx": 44.0, "tint": Color(0.50, 0.62, 0.78, 0.88)},
		{"x": 510.0, "tex": TEX_KELP_02, "scale": Vector2(0.34, 0.34), "base_y": 1030.0, "spd": 1.88, "amp": 0.068, "freq": 3.8, "vtx": 66.0, "tint": Color(0.48, 0.72, 0.80, 0.88)},
		{"x": 830.0, "tex": TEX_KELP_01, "scale": Vector2(-0.52, 0.72), "base_y": 950.0, "spd": 1.74, "amp": 0.072, "freq": 3.5, "vtx": 62.0, "tint": Color(0.50, 0.72, 0.82, 0.90)},
		{"x": 1150.0, "tex": TEX_KELP_02, "scale": Vector2(-0.32, 0.32), "base_y": 1035.0, "spd": 2.05, "amp": 0.068, "freq": 4.0, "vtx": 66.0, "tint": Color(0.48, 0.72, 0.80, 0.88)},
		{"x": 1415.0, "tex": TEX_CORAL_01, "scale": Vector2(-0.42, 0.42), "base_y": 940.0, "spd": 1.60, "amp": 0.056, "freq": 3.8, "vtx": 44.0, "tint": Color(0.52, 0.64, 0.80, 0.90)},
	]
	for i: int in range(mid_flora.size()):
		var f: Dictionary = mid_flora[i]
		_add_swaying_prop(
			_mid_parallax,
			"MidFlora_%d" % i,
			f["tex"] as Texture2D,
			Vector2(float(f["x"]), float(f["base_y"])),
			f["scale"] as Vector2,
			float(f["spd"]),
			float(f["amp"]),
			23.1 + float(i) * 1.618,
			0.0,
			float(f["freq"]),
			0.0,
			f["tint"] as Color,
			float(f["vtx"])
		)

	# Fila frontal de rocas en ParallaxMid con relieves marcados (montículos y valles arenosos)
	var front_rocks: Array[Dictionary] = [
		{"x": -40.0, "var": 0, "scale": 0.58, "flip": false, "y": 995.0},
		{"x": 165.0, "var": 1, "scale": 0.62, "flip": false, "y": 965.0},
		{"x": 340.0, "var": 0, "scale": 0.52, "flip": true, "y": 1045.0},
		{"x": 745.0, "var": 1, "scale": 0.58, "flip": true, "y": 985.0},
		{"x": 915.0, "var": 0, "scale": 0.50, "flip": false, "y": 1025.0},
		{"x": 1335.0, "var": 0, "scale": 0.54, "flip": true, "y": 995.0},
		{"x": 1495.0, "var": 1, "scale": 0.56, "flip": false, "y": 1035.0},
		{"x": 1690.0, "var": 0, "scale": 0.60, "flip": false, "y": 975.0},
		{"x": 1895.0, "var": 1, "scale": 0.64, "flip": true, "y": 945.0},
		{"x": 2045.0, "var": 0, "scale": 0.58, "flip": true, "y": 985.0},
	]
	var rock_crests: Array[Vector2] = []
	for i: int in range(front_rocks.size()):
		var spec: Dictionary = front_rocks[i]
		var r_idx: int = int(spec["var"])
		var r_tex: Texture2D = rock_textures[r_idx]
		var sc: float = float(spec["scale"])
		var cy: float = float(spec["y"])
		var tint: Color = Color(0.55, 0.71, 0.85, 1.0) if r_idx == 0 else Color(0.64, 0.74, 0.88, 1.0)
		_add_reef_rock(
			_mid_parallax,
			"MidFrontRock_%d" % i,
			r_tex,
			Vector2(float(spec["x"]), cy),
			sc,
			bool(spec["flip"]),
			tint,
			0.24,
			float(i) * 0.95
		)
		var rock_h: float = r_tex.get_size().y * sc
		rock_crests.append(Vector2(float(spec["x"]), cy - rock_h * 0.42))

	# Anémonas asentadas sobre rocas a alturas variadas
	var mid_anemones: Array[Dictionary] = [
		{"rock_idx": 1, "var": 1, "scale": 0.42, "flip": false, "offset": Vector2(0.0, 22.0)},
		{"rock_idx": 3, "var": 0, "scale": 0.40, "flip": true, "offset": Vector2(6.0, 22.0)},
		{"rock_idx": 4, "var": 2, "scale": 0.37, "flip": false, "offset": Vector2(-4.0, 24.0)},
		{"rock_idx": 5, "var": 1, "scale": 0.40, "flip": true, "offset": Vector2(4.0, 22.0)},
		{"rock_idx": 7, "var": 2, "scale": 0.41, "flip": false, "offset": Vector2(0.0, 24.0)},
		{"rock_idx": 8, "var": 0, "scale": 0.43, "flip": true, "offset": Vector2(-6.0, 22.0)},
	]
	for i: int in range(mid_anemones.size()):
		var spot: Dictionary = mid_anemones[i]
		var crest: Vector2 = rock_crests[int(spot["rock_idx"])]
		var off: Vector2 = spot["offset"] as Vector2
		var sc: float = float(spot["scale"])
		var flip_h: bool = bool(spot["flip"])
		_add_swaying_prop(
			_mid_parallax,
			"MidAnemone_%d" % i,
			anemone_textures[int(spot["var"])],
			crest + off,
			Vector2(-sc if flip_h else sc, sc),
			1.55 + float(i % 3) * 0.18,
			0.064,
			34.7 + float(i) * 1.618,
			0.74,
			3.8,
			0.0,
			Color(0.72, 0.84, 0.94, 0.96),
			34.0
		)

	# 5 emisores de burbujas en grietas de ParallaxMid
	var mid_vents: Array[int] = [1, 3, 5, 7, 8]
	for i: int in range(mid_vents.size()):
		var crest: Vector2 = rock_crests[mid_vents[i]]
		var mode: int = i % 3
		_add_bubble_emitter(
			_mid_parallax,
			"MidRockBubbles_%d" % i,
			Vector2(crest.x + 14.0, crest.y + 20.0),
			10 + mode * 4,
			4.6 + float(mode) * 0.8,
			0.18 + float(mode) * 0.07,
			0.38 + float(mode) * 0.12,
			24.0 + float(mode) * 8.0,
			48.0 + float(mode) * 10.0,
			Rect2(-120.0, -900.0, 240.0, 950.0),
			0.45
		)

	# Nieve marina sutil en plano medio para dar paralaje de profundidad
	var mid_snow: GPUParticles2D = _create_marine_snow_emitter(
		"MidMarineSnow",
		Vector2(960.0, 560.0),
		140,
		Vector3(1120.0, 620.0, 0.0),
		Rect2(-1200.0, -700.0, 2400.0, 1400.0),
		0.14,
		0.32,
		0.26
	)
	_mid_parallax.add_child(mid_snow)


func _build_playable_layer() -> void:
	_playable_layer = Node2D.new()
	_playable_layer.name = "PlayableReefLayer"
	_playable_layer.z_index = -3
	add_child(_playable_layer)

	var rock_textures: Array[Texture2D] = [TEX_ROCK_01, TEX_ROCK_02]
	var anemone_textures: Array[Texture2D] = [TEX_ANEMONE_01, TEX_ANEMONE_02, TEX_ANEMONE_03]

	# Rocas en el plano jugable (1:1 con arena_bounds 2400x1400) creando relieve orgánico por zonas
	var playable_rocks: Array[Dictionary] = [
		{"x": 145.0, "var": 1, "scale": 0.62, "flip": false, "y": 1245.0},
		{"x": 285.0, "var": 0, "scale": 0.56, "flip": true, "y": 1315.0},
		{"x": 965.0, "var": 1, "scale": 0.52, "flip": false, "y": 1310.0},
		{"x": 1105.0, "var": 0, "scale": 0.44, "flip": true, "y": 1365.0},
		{"x": 1615.0, "var": 0, "scale": 0.52, "flip": false, "y": 1320.0},
		{"x": 1915.0, "var": 1, "scale": 0.56, "flip": true, "y": 1310.0},
		{"x": 2085.0, "var": 0, "scale": 0.62, "flip": false, "y": 1235.0},
		{"x": 2255.0, "var": 1, "scale": 0.68, "flip": true, "y": 1165.0},
		{"x": 2365.0, "var": 0, "scale": 0.64, "flip": false, "y": 1245.0},
	]
	var play_crests: Array[Vector2] = []
	for i: int in range(playable_rocks.size()):
		var spec: Dictionary = playable_rocks[i]
		var r_idx: int = int(spec["var"])
		var r_tex: Texture2D = rock_textures[r_idx]
		var sc: float = float(spec["scale"])
		var cy: float = float(spec["y"])
		var tint: Color = Color(0.68, 0.80, 0.90, 1.0) if r_idx == 0 else Color(0.74, 0.83, 0.92, 1.0)
		_add_reef_rock(
			_playable_layer,
			"PlayRock_%d" % i,
			r_tex,
			Vector2(float(spec["x"]), cy),
			sc,
			bool(spec["flip"]),
			tint,
			0.26,
			float(i) * 1.1
		)
		var rock_h: float = r_tex.get_size().y * sc
		play_crests.append(Vector2(float(spec["x"]), cy - rock_h * 0.42))

	# Bosque denso de algas altas a la derecha: nacen en las rocas y suben hasta casi la superficie
	var tall_kelp_forest: Array[Dictionary] = [
		{"x": 1845.0, "sx": 0.66, "sy": 1.65, "base_y": 1345.0, "spd": 1.56, "amp": 0.070, "freq": 2.9, "vtx": 64.0, "phase": 46.20},
		{"x": 1915.0, "sx": -0.74, "sy": 2.08, "base_y": 1275.0, "spd": 1.48, "amp": 0.072, "freq": 2.7, "vtx": 72.0, "phase": 47.82},
		{"x": 1985.0, "sx": 0.78, "sy": 2.25, "base_y": 1255.0, "spd": 1.78, "amp": 0.068, "freq": 2.8, "vtx": 74.0, "phase": 49.44},
		{"x": 2045.0, "sx": -0.72, "sy": 1.95, "base_y": 1215.0, "spd": 1.62, "amp": 0.074, "freq": 3.0, "vtx": 68.0, "phase": 51.06},
		{"x": 2105.0, "sx": 0.82, "sy": 2.32, "base_y": 1190.0, "spd": 1.72, "amp": 0.066, "freq": 2.6, "vtx": 76.0, "phase": 52.68},
		{"x": 2165.0, "sx": -0.76, "sy": 2.15, "base_y": 1165.0, "spd": 1.50, "amp": 0.070, "freq": 2.7, "vtx": 72.0, "phase": 54.30},
		{"x": 2225.0, "sx": 0.84, "sy": 2.28, "base_y": 1150.0, "spd": 1.90, "amp": 0.068, "freq": 2.8, "vtx": 74.0, "phase": 55.92},
		{"x": 2285.0, "sx": -0.78, "sy": 2.20, "base_y": 1140.0, "spd": 1.64, "amp": 0.072, "freq": 2.9, "vtx": 70.0, "phase": 57.54},
		{"x": 2345.0, "sx": 0.76, "sy": 2.05, "base_y": 1170.0, "spd": 1.84, "amp": 0.070, "freq": 3.1, "vtx": 66.0, "phase": 59.16},
		# Segmentos superiores para alcanzar el límite del agua (~y=55..135) sin deformación extrema
		{"x": 1995.0, "sx": -0.68, "sy": 1.48, "base_y": 730.0, "spd": 1.88, "amp": 0.078, "freq": 2.8, "vtx": 54.0, "phase": 60.78},
		{"x": 2115.0, "sx": 0.72, "sy": 1.56, "base_y": 715.0, "spd": 1.74, "amp": 0.080, "freq": 2.6, "vtx": 58.0, "phase": 62.40},
		{"x": 2245.0, "sx": -0.74, "sy": 1.62, "base_y": 695.0, "spd": 1.98, "amp": 0.076, "freq": 2.7, "vtx": 52.0, "phase": 64.02},
	]
	for i: int in range(tall_kelp_forest.size()):
		var k: Dictionary = tall_kelp_forest[i]
		_add_swaying_prop(
			_playable_layer,
			"ForestKelp_%d" % i,
			TEX_KELP_01,
			Vector2(float(k["x"]), float(k["base_y"])),
			Vector2(float(k["sx"]), float(k["sy"])),
			float(k["spd"]),
			float(k["amp"]),
			float(k["phase"]),
			0.0,
			float(k["freq"]),
			0.0,
			Color(0.46, 0.72, 0.78, 0.88),
			float(k["vtx"])
		)

	# Matas bajas/medianas de kelp dorado y algas repartidas en el bosque y promontorios
	var kelp_tufts: Array[Dictionary] = [
		{"x": 65.0, "tex": TEX_KELP_01, "sx": 0.66, "sy": 1.32, "base_y": 1185.0, "spd": 1.66, "amp": 0.072, "freq": 3.1, "vtx": 66.0},
		{"x": 155.0, "tex": TEX_KELP_01, "sx": -0.58, "sy": 1.08, "base_y": 1195.0, "spd": 1.84, "amp": 0.074, "freq": 3.4, "vtx": 62.0},
		{"x": 235.0, "tex": TEX_KELP_02, "sx": 0.44, "sy": 0.44, "base_y": 1245.0, "spd": 1.98, "amp": 0.068, "freq": 3.8, "vtx": 68.0},
		{"x": 935.0, "tex": TEX_KELP_01, "sx": 0.48, "sy": 0.68, "base_y": 1295.0, "spd": 1.76, "amp": 0.070, "freq": 3.6, "vtx": 60.0},
		{"x": 1035.0, "tex": TEX_KELP_02, "sx": -0.38, "sy": 0.38, "base_y": 1315.0, "spd": 2.12, "amp": 0.068, "freq": 4.0, "vtx": 70.0},
		{"x": 1565.0, "tex": TEX_KELP_01, "sx": -0.54, "sy": 0.88, "base_y": 1275.0, "spd": 1.72, "amp": 0.070, "freq": 3.4, "vtx": 64.0},
		{"x": 1885.0, "tex": TEX_KELP_02, "sx": 0.48, "sy": 0.48, "base_y": 1310.0, "spd": 1.92, "amp": 0.068, "freq": 3.7, "vtx": 68.0},
		{"x": 2015.0, "tex": TEX_KELP_02, "sx": -0.52, "sy": 0.52, "base_y": 1245.0, "spd": 1.62, "amp": 0.066, "freq": 3.8, "vtx": 64.0},
		{"x": 2150.0, "tex": TEX_KELP_02, "sx": 0.55, "sy": 0.55, "base_y": 1195.0, "spd": 2.04, "amp": 0.070, "freq": 3.9, "vtx": 72.0},
		{"x": 2315.0, "tex": TEX_KELP_02, "sx": -0.50, "sy": 0.50, "base_y": 1165.0, "spd": 1.80, "amp": 0.066, "freq": 3.8, "vtx": 66.0},
	]
	for i: int in range(kelp_tufts.size()):
		var t: Dictionary = kelp_tufts[i]
		_add_swaying_prop(
			_playable_layer,
			"KelpTuft_%d" % i,
			t["tex"] as Texture2D,
			Vector2(float(t["x"]), float(t["base_y"])),
			Vector2(float(t["sx"]), float(t["sy"])),
			float(t["spd"]),
			float(t["amp"]),
			66.8 + float(i) * 1.618,
			0.0,
			float(t["freq"]),
			0.0,
			Color(0.50, 0.76, 0.84, 0.90),
			float(t["vtx"])
		)

	# Gorgonias y anémonas reales en el plano jugable a distintas alturas
	var play_corals: Array[Dictionary] = [
		{"rock_idx": 1, "scale": 0.42, "flip": false, "offset": Vector2(18.0, 26.0)},
		{"rock_idx": 4, "scale": 0.38, "flip": true, "offset": Vector2(-14.0, 24.0)},
		{"rock_idx": 6, "scale": 0.45, "flip": false, "offset": Vector2(14.0, 26.0)},
	]
	for i: int in range(play_corals.size()):
		var c: Dictionary = play_corals[i]
		var crest: Vector2 = play_crests[int(c["rock_idx"])]
		var off: Vector2 = c["offset"] as Vector2
		var sc: float = float(c["scale"])
		var flip_h: bool = bool(c["flip"])
		_add_swaying_prop(
			_playable_layer,
			"PlayCoral_%d" % i,
			TEX_CORAL_01,
			crest + off,
			Vector2(-sc if flip_h else sc, sc),
			1.52 + float(i) * 0.13,
			0.056,
			84.4 + float(i) * 1.618,
			0.0,
			3.8,
			0.0,
			Color(0.66, 0.76, 0.88, 0.96),
			46.0
		)

	# Anémonas decorativas en el plano jugable
	var play_anemones: Array[Dictionary] = [
		{"rock_idx": 5, "var": 1, "scale": 0.42, "flip": false, "offset": Vector2(8.0, 22.0)},
		{"rock_idx": 7, "var": 0, "scale": 0.44, "flip": false, "offset": Vector2(-8.0, 22.0)},
	]
	for i: int in range(play_anemones.size()):
		var a: Dictionary = play_anemones[i]
		var crest: Vector2 = play_crests[int(a["rock_idx"])]
		var off: Vector2 = a["offset"] as Vector2
		var sc: float = float(a["scale"])
		var flip_h: bool = bool(a["flip"])
		_add_swaying_prop(
			_playable_layer,
			"PlayAnemone_%d" % i,
			anemone_textures[int(a["var"])],
			crest + off,
			Vector2(-sc if flip_h else sc, sc),
			1.65 + float(i) * 0.20,
			0.066,
			92.1 + float(i) * 1.618,
			0.76,
			3.8,
			0.0,
			Color(0.84, 0.92, 0.98, 1.0),
			34.0
		)

	# 3 anémonas seguras de escondite con tentáculos frontales opacos delante del jugador
	var hideout_spots: Array[Dictionary] = [
		{"pos": Vector2(205.0, 1165.0), "var": 0, "scale": 0.56, "flip": false},
		{"pos": Vector2(975.0, 1240.0), "var": 1, "scale": 0.58, "flip": true},
		{"pos": Vector2(2075.0, 1135.0), "var": 2, "scale": 0.58, "flip": false},
	]
	for i: int in range(hideout_spots.size()):
		var hs: Dictionary = hideout_spots[i]
		var sc: float = float(hs["scale"])
		var flip_h: bool = bool(hs["flip"])
		var hideout: AnemoneHideout = AnemoneHideout.new()
		hideout.name = "AnemoneHideout_%d" % i
		_playable_layer.add_child(hideout)
		hideout.setup(
			_get_env_canvas_texture(anemone_textures[int(hs["var"])], false),
			hs["pos"] as Vector2,
			Vector2(-sc if flip_h else sc, sc),
			115.0 + float(i) * 2.3
		)

	# 5 columnas de burbujas variadas subiendo desde grietas y anémonas del plano jugable
	var play_vents: Array[Dictionary] = [
		{"rock_idx": 0, "off": Vector2(46.0, 26.0), "amt": 18, "life": 6.5, "smin": 0.18, "smax": 0.38, "vmin": 34.0, "vmax": 64.0},
		{"rock_idx": 2, "off": Vector2(-18.0, 22.0), "amt": 14, "life": 7.5, "smin": 0.30, "smax": 0.72, "vmin": 44.0, "vmax": 78.0},
		{"rock_idx": 4, "off": Vector2(28.0, 20.0), "amt": 16, "life": 6.8, "smin": 0.22, "smax": 0.52, "vmin": 38.0, "vmax": 70.0},
		{"rock_idx": 6, "off": Vector2(-32.0, 24.0), "amt": 20, "life": 7.8, "smin": 0.26, "smax": 0.80, "vmin": 46.0, "vmax": 86.0},
		{"rock_idx": 7, "off": Vector2(24.0, 18.0), "amt": 15, "life": 6.2, "smin": 0.16, "smax": 0.42, "vmin": 36.0, "vmax": 68.0},
	]
	for i: int in range(play_vents.size()):
		var v: Dictionary = play_vents[i]
		var crest: Vector2 = play_crests[int(v["rock_idx"])]
		var off: Vector2 = v["off"] as Vector2
		_add_bubble_emitter(
			_playable_layer,
			"PlayRockBubbles_%d" % i,
			crest + off,
			int(v["amt"]),
			float(v["life"]),
			float(v["smin"]),
			float(v["smax"]),
			float(v["vmin"]),
			float(v["vmax"]),
			Rect2(-140.0, -1250.0, 280.0, 1300.0),
			0.58
		)


func _build_water_surface() -> void:
	var surface_holder: Node2D = Node2D.new()
	surface_holder.name = "WaterSurfaceLayer"
	surface_holder.z_index = 12
	add_child(surface_holder)

	var surface_rect: ColorRect = ColorRect.new()
	surface_rect.name = "WaterSurfaceRect"
	surface_rect.position = Vector2(-40.0, -24.0)
	surface_rect.size = Vector2(2480.0, 152.0)
	surface_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface_rect.light_mask = 0

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WATER_SURFACE_SHADER
	mat.set_shader_parameter("wave_speed", 1.1)
	mat.set_shader_parameter("intensity", 0.88)
	surface_rect.material = mat
	surface_holder.add_child(surface_rect)


func _build_sun_rays_layers() -> void:
	# Capa principal detrás del plano jugable y de los peces
	_sun_rays_back_parallax = Parallax2D.new()
	_sun_rays_back_parallax.name = "ParallaxSunRaysBack"
	_sun_rays_back_parallax.scroll_scale = Vector2(0.45, 0.28)
	_sun_rays_back_parallax.z_index = -6
	add_child(_sun_rays_back_parallax)

	var back_rect: ColorRect = ColorRect.new()
	back_rect.name = "SunRaysBack"
	back_rect.position = Vector2(-120.0, 0.0)
	back_rect.size = Vector2(2040.0, 960.0)
	back_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_rect.light_mask = 0
	_sun_rays_back_mat = ShaderMaterial.new()
	_sun_rays_back_mat.shader = SUN_RAYS_SHADER
	_sun_rays_back_mat.set_shader_parameter("phase_offset", 0.0)
	back_rect.material = _sun_rays_back_mat
	_sun_rays_back_parallax.add_child(back_rect)

	# Segunda pasada muy suave por delante del jugador (debajo de la superficie y del HUD)
	_sun_rays_front_parallax = Parallax2D.new()
	_sun_rays_front_parallax.name = "ParallaxSunRaysFront"
	_sun_rays_front_parallax.scroll_scale = Vector2(0.68, 0.36)
	_sun_rays_front_parallax.z_index = 10
	add_child(_sun_rays_front_parallax)

	var front_rect: ColorRect = ColorRect.new()
	front_rect.name = "SunRaysFront"
	front_rect.position = Vector2(-120.0, 0.0)
	front_rect.size = Vector2(2280.0, 1020.0)
	front_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front_rect.light_mask = 0
	_sun_rays_front_mat = ShaderMaterial.new()
	_sun_rays_front_mat.shader = SUN_RAYS_SHADER
	_sun_rays_front_mat.set_shader_parameter("phase_offset", 3.7)
	front_rect.material = _sun_rays_front_mat
	_sun_rays_front_parallax.add_child(front_rect)

	_sync_sun_rays_materials()


func _sync_sun_rays_materials() -> void:
	for mat: ShaderMaterial in [_sun_rays_back_mat, _sun_rays_front_mat]:
		if mat == null:
			continue
		var is_front: bool = (mat == _sun_rays_front_mat)
		mat.set_shader_parameter("ray_intensity", ray_intensity * (front_ray_ratio if is_front else 1.0))
		mat.set_shader_parameter("ray_speed", ray_speed)
		mat.set_shader_parameter("ray_angle", ray_angle)
		mat.set_shader_parameter("ray_spread", ray_spread)
		mat.set_shader_parameter("ray_color", ray_color)
		mat.set_shader_parameter("fade_depth", fade_depth)


func _build_near_layer() -> void:
	_near_parallax = Parallax2D.new()
	_near_parallax.name = "ParallaxNear"
	_near_parallax.scroll_scale = Vector2(1.15, 1.15)
	_near_parallax.z_index = 15
	add_child(_near_parallax)

	# Rocas muy oscuras y desenfocadas únicamente en esquinas inferiores
	var corner_spots: Array[Dictionary] = [
		{"x": 95.0, "y": 1496.0, "rock_var": 0, "scale": 0.48, "flip": false},
		{"x": 780.0, "y": 1514.0, "rock_var": 1, "scale": 0.44, "flip": true},
		{"x": 1820.0, "y": 1512.0, "rock_var": 0, "scale": 0.44, "flip": true},
		{"x": 2475.0, "y": 1494.0, "rock_var": 1, "scale": 0.50, "flip": false},
	]
	for i: int in range(corner_spots.size()):
		var spot: Dictionary = corner_spots[i]
		var sc: float = float(spot["scale"])
		var r_tex: Texture2D = TEX_ROCK_01 if int(spot["rock_var"]) == 0 else TEX_ROCK_02

		var rock: Sprite2D = Sprite2D.new()
		rock.name = "NearRock_%d" % i
		rock.texture = _get_env_canvas_texture(r_tex, true)
		rock.centered = true
		rock.position = Vector2(float(spot["x"]), float(spot["y"]) - 18.0)
		rock.scale = Vector2(-sc if bool(spot["flip"]) else sc, sc)

		var fg_mat: ShaderMaterial = ShaderMaterial.new()
		fg_mat.shader = FOREGROUND_BLUR_SHADER
		fg_mat.set_shader_parameter("blur_radius", 1.5)
		fg_mat.set_shader_parameter("tint_color", Color(0.11, 0.22, 0.30, 1.0))
		rock.modulate = Color.WHITE
		rock.material = fg_mat
		_near_parallax.add_child(rock)

	# Algas altas 100% opacas en primer plano para oclusión real delante del jugador
	var near_kelps: Array[Dictionary] = [
		{"x": 68.0, "sx": 0.85, "sy": 2.20, "base_y": 1530.0, "blur": 0.0, "tint": Color(0.14, 0.34, 0.38, 1.0), "spd": 1.45, "vtx": 64.0, "phase": 101.50},
		{"x": 2180.0, "sx": -0.88, "sy": 2.40, "base_y": 1540.0, "blur": 0.0, "tint": Color(0.14, 0.34, 0.38, 1.0), "spd": 1.62, "vtx": 70.0, "phase": 103.12},
		{"x": 2410.0, "sx": 0.96, "sy": 2.58, "base_y": 1535.0, "blur": 0.0, "tint": Color(0.13, 0.32, 0.36, 1.0), "spd": 1.74, "vtx": 74.0, "phase": 104.74},
		{"x": 2545.0, "sx": -1.04, "sy": 2.68, "base_y": 1525.0, "blur": 0.0, "tint": Color(0.12, 0.30, 0.34, 1.0), "spd": 1.82, "vtx": 76.0, "phase": 106.36},
	]
	for i: int in range(near_kelps.size()):
		var nk: Dictionary = near_kelps[i]
		_add_swaying_prop(
			_near_parallax,
			"NearTallKelp_%d" % i,
			TEX_KELP_01,
			Vector2(float(nk["x"]), float(nk["base_y"])),
			Vector2(float(nk["sx"]), float(nk["sy"])),
			float(nk["spd"]),
			0.072,
			float(nk["phase"]),
			0.0,
			2.9,
			float(nk["blur"]),
			nk["tint"] as Color,
			float(nk["vtx"])
		)

	# Nieve marina reforzada flotando lentamente por delante de toda la columna de agua
	var near_snow: GPUParticles2D = _create_marine_snow_emitter(
		"MarineSnow",
		Vector2(1280.0, 740.0),
		190,
		Vector3(1520.0, 860.0, 0.0),
		Rect2(-1600.0, -1000.0, 3200.0, 2000.0),
		0.18,
		0.45,
		0.40
	)
	_near_parallax.add_child(near_snow)


func _add_reef_rock(
	parent_node: Node2D,
	node_name: String,
	tex: Texture2D,
	center_pos: Vector2,
	prop_scale: float,
	flip_h: bool,
	tint: Color,
	caustic_intensity: float,
	phase: float
) -> void:
	var sp: Sprite2D = Sprite2D.new()
	sp.name = node_name
	sp.texture = _get_env_canvas_texture(tex, true)
	sp.centered = true
	sp.position = center_pos
	sp.scale = Vector2(-prop_scale if flip_h else prop_scale, prop_scale)

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = ROCK_CAUSTICS_SHADER
	mat.set_shader_parameter("underwater_tint", tint)
	mat.set_shader_parameter("caustic_intensity", caustic_intensity)
	mat.set_shader_parameter("world_phase", phase)
	sp.material = mat
	parent_node.add_child(sp)


func _add_swaying_prop(
	parent_node: Node2D,
	node_name: String,
	tex: Texture2D,
	base_pos: Vector2,
	prop_scale: Vector2,
	sway_speed: float,
	sway_strength: float,
	phase: float,
	tentacle_wave: float,
	sway_frequency: float,
	blur_radius: float,
	tint: Color,
	vertex_sway_px: float = 48.0
) -> void:
	if tex == null:
		return
	var sp: Sprite2D = Sprite2D.new()
	sp.name = node_name
	var is_matte: bool = (tex == TEX_CORAL_01)
	sp.texture = _get_env_canvas_texture(tex, is_matte)
	sp.centered = true
	var h: float = tex.get_size().y
	sp.position = Vector2(base_pos.x, base_pos.y - h * absf(prop_scale.y) * 0.45)
	sp.scale = prop_scale

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SWAY_SHADER
	mat.set_shader_parameter("sway_speed", sway_speed)
	mat.set_shader_parameter("sway_strength", sway_strength)
	mat.set_shader_parameter("sway_frequency", sway_frequency)
	mat.set_shader_parameter("vertex_sway_px", vertex_sway_px)
	mat.set_shader_parameter("phase_offset", phase)
	mat.set_shader_parameter("tentacle_wave", tentacle_wave)
	mat.set_shader_parameter("blur_radius", blur_radius)
	mat.set_shader_parameter("tint_color", tint)
	sp.material = mat
	parent_node.add_child(sp)


func _add_bubble_emitter(
	parent_node: Node2D,
	node_name: String,
	pos: Vector2,
	amount: int,
	lifetime: float,
	scale_min: float,
	scale_max: float,
	vel_min: float,
	vel_max: float,
	vis_rect: Rect2,
	alpha_val: float
) -> void:
	var emitter: GPUParticles2D = GPUParticles2D.new()
	emitter.name = node_name
	emitter.position = pos
	emitter.light_mask = 0
	emitter.texture = ReefPropsBuilder.create_bubble_texture(24)
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.randomness = 0.65
	emitter.preprocess = 3.0
	emitter.visibility_rect = vis_rect

	var mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 12.0
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 14.0
	mat.initial_velocity_min = vel_min
	mat.initial_velocity_max = vel_max
	mat.gravity = Vector3(2.0, -28.0, 0.0)
	mat.scale_min = scale_min
	mat.scale_max = scale_max
	mat.color = Color(0.86, 0.97, 1.0, alpha_val)
	emitter.process_material = mat

	var clip_mat: ShaderMaterial = ShaderMaterial.new()
	clip_mat.shader = BUBBLE_CLIP_SHADER
	clip_mat.set_shader_parameter("surface_y", 28.0)
	clip_mat.set_shader_parameter("fade_band", 18.0)
	emitter.material = clip_mat

	parent_node.add_child(emitter)


func _create_marine_snow_emitter(
	node_name: String,
	pos: Vector2,
	amount: int,
	box_extents: Vector3,
	vis_rect: Rect2,
	scale_min: float,
	scale_max: float,
	alpha_val: float
) -> GPUParticles2D:
	var snow: GPUParticles2D = GPUParticles2D.new()
	snow.name = node_name
	snow.position = pos
	snow.light_mask = 0
	snow.texture = ReefPropsBuilder.create_soft_circle_texture(
		10,
		Color(0.90, 0.97, 1.0, 0.62),
		Color(0.90, 0.97, 1.0, 0.0)
	)
	snow.amount = amount
	snow.lifetime = 8.5
	snow.preprocess = 4.5
	snow.randomness = 0.55
	snow.visibility_rect = vis_rect

	var snow_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	snow_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	snow_mat.emission_box_extents = box_extents
	snow_mat.direction = Vector3(0.15, 1.0, 0.0)
	snow_mat.spread = 38.0
	snow_mat.initial_velocity_min = 4.0
	snow_mat.initial_velocity_max = 13.0
	snow_mat.gravity = Vector3(1.5, 2.0, 0.0)
	snow_mat.scale_min = scale_min
	snow_mat.scale_max = scale_max
	snow_mat.color = Color(0.84, 0.95, 1.0, alpha_val)
	snow.process_material = snow_mat
	return snow


func _get_env_canvas_texture(diff: Texture2D, matte: bool) -> Texture2D:
	if diff == null:
		return null
	var normal_map: Dictionary = {
		TEX_ROCK_01: TEX_ROCK_01_N,
		TEX_ROCK_02: TEX_ROCK_02_N,
		TEX_CORAL_01: TEX_CORAL_01_N,
		TEX_KELP_01: TEX_KELP_01_N,
		TEX_KELP_02: TEX_KELP_02_N,
		TEX_ANEMONE_01: TEX_ANEMONE_01_N,
		TEX_ANEMONE_02: TEX_ANEMONE_02_N,
		TEX_ANEMONE_03: TEX_ANEMONE_03_N,
	}
	var norm_tex: Texture2D = normal_map.get(diff, null) as Texture2D
	if norm_tex == null:
		return diff

	var key: String = "%d_%s" % [diff.get_instance_id(), "matte" if matte else "wet"]
	if _ct_cache.has(key):
		return _ct_cache[key] as Texture2D

	var ct: CanvasTexture = CanvasTexture.new()
	ct.diffuse_texture = diff
	ct.normal_texture = norm_tex
	if matte:
		ct.specular_color = Color(0.0, 0.0, 0.0, 1.0)
		ct.specular_shininess = 1.0
	else:
		ct.specular_color = Color(0.18, 0.28, 0.32, 1.0)
		ct.specular_shininess = 0.25
	_ct_cache[key] = ct
	return ct
