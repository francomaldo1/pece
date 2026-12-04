class_name PreyFish
extends Area2D

const SWIM_WOBBLE_SHADER: Shader = preload("res://assets/shaders/swim_wobble.gdshader")

@onready var visual_pivot: Node2D = $VisualPivot
@onready var fish_mesh: MeshInstance2D = $VisualPivot/FishMesh
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var prey_data: PreyData
var min_player_stage: int = 1
var points: int = 10
var prey_name: String = "Presa"
var is_consumed: bool = false

var _base_speed: float = 80.0
var _behavior: String = "drift"
var _dir_x: float = -1.0
var _velocity: Vector2 = Vector2.ZERO
var _turn_progress: float = 0.0
var _target_turn: float = 0.0
var _turn_intensity: float = 0.0
var _turn_whip_boost: float = 0.0
var _turn_duration: float = 0.20
var _turn_dir: float = 1.0
var _turn_bend_sign: float = 1.0
var _swim_phase: float = 0.0
var _fin_phase: float = 0.0
var _current_swim_speed: float = 7.0
var _current_swim_amp: float = 0.036
var _current_fin_amp: float = 0.014
var _time_acc: float = 0.0
var _bob_freq: float = 1.8
var _bob_amp: float = 24.0
var _dart_timer: float = 0.0
var _dart_burst: float = 0.0
var _is_fleeing: bool = false
var _school_phase: float = 0.0
var _target_player: PlayerFish
var _arena_bounds: Rect2 = Rect2(0.0, 0.0, 2400.0, 1400.0)
var _swim_material: ShaderMaterial
var _turn_tween: Tween


func _ready() -> void:
	if fish_mesh.mesh != null:
		fish_mesh.mesh = fish_mesh.mesh.duplicate()
	_time_acc = randf_range(0.0, TAU)
	_swim_phase = randf_range(0.0, TAU)
	_fin_phase = randf_range(0.0, TAU)
	_bob_freq = randf_range(1.4, 2.5)
	_bob_amp = randf_range(16.0, 32.0)
	_dart_timer = randf_range(0.6, 1.8)

	_swim_material = ShaderMaterial.new()
	_swim_material.shader = SWIM_WOBBLE_SHADER
	_swim_material.set_shader_parameter("phase_offset", randf_range(0.0, TAU))
	_swim_material.set_shader_parameter("swim_phase", _swim_phase)
	_swim_material.set_shader_parameter("fin_phase", _fin_phase)
	_swim_material.set_shader_parameter("swim_amplitude", _current_swim_amp)
	_swim_material.set_shader_parameter("fin_amplitude", _current_fin_amp)
	_swim_material.set_shader_parameter("swim_frequency", 6.5)
	_swim_material.set_shader_parameter("turn_intensity", 0.0)
	_swim_material.set_shader_parameter("turn_lag", 0.58)
	fish_mesh.material = _swim_material


func setup(
	data: PreyData,
	start_dir_x: float,
	player_ref: PlayerFish,
	bounds: Rect2,
	school_phase_offset: float = 0.0
) -> void:
	prey_data = data
	min_player_stage = data.min_player_stage
	points = data.points
	prey_name = data.prey_name
	_base_speed = data.speed
	_behavior = data.behavior
	_dir_x = -1.0 if start_dir_x < 0.0 else 1.0
	_target_turn = 0.0 if _dir_x < 0.0 else 1.0
	_turn_progress = _target_turn
	_turn_intensity = 0.0
	_turn_whip_boost = 0.0
	_turn_dir = 1.0 if _target_turn > 0.5 else -1.0
	_turn_bend_sign = 1.0
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	var width_ref: float = data.target_visual_width if data.target_visual_width > 0.0 else 72.0
	var size_t: float = clampf((width_ref - 42.0) / 88.0, 0.0, 1.0)
	_turn_duration = lerpf(0.18, 0.22, size_t)
	_school_phase = school_phase_offset
	_target_player = player_ref
	_arena_bounds = bounds

	var tex: Texture2D = data.get_random_texture()
	if tex != null and not data.texture_faces_left:
		tex = ProceduralMarineTextures.flip_texture_left(tex)
	fish_mesh.texture = tex
	var tex_size: Vector2 = tex.get_size() if tex != null else Vector2(128.0, 72.0)
	if fish_mesh.mesh is QuadMesh:
		(fish_mesh.mesh as QuadMesh).size = tex_size
	var norm_scale: float = data.visual_scale
	if data.target_visual_width > 0.0 and tex_size.x > 1.0:
		norm_scale = data.target_visual_width / tex_size.x
		var max_h: float = data.target_visual_width * 1.35
		if tex_size.y * norm_scale > max_h and tex_size.y > 1.0:
			norm_scale = max_h / tex_size.y
	fish_mesh.scale = Vector2(norm_scale, -norm_scale)
	visual_pivot.scale = Vector2.ONE
	_velocity = Vector2(_dir_x * _base_speed, 0.0)

	if collision_shape.shape is CircleShape2D:
		var circle: CircleShape2D = collision_shape.shape.duplicate() as CircleShape2D
		circle.radius = data.collision_radius
		collision_shape.shape = circle

	if _swim_material != null:
		_swim_material.set_shader_parameter("mesh_size", tex_size)
		_apply_turn_shader_params()

	visual_pivot.modulate = Color.WHITE


func _physics_process(delta: float) -> void:
	if is_consumed:
		return

	_time_acc += delta
	_is_fleeing = false
	var desired_vel: Vector2 = _compute_behavior_velocity(delta)

	var can_be_eaten: bool = _target_player != null and is_instance_valid(_target_player) and _target_player.is_alive and _target_player.current_stage >= min_player_stage
	if can_be_eaten:
		var to_player: Vector2 = _target_player.global_position - global_position
		var dist: float = to_player.length()
		var flee_dist: float = 155.0 if _behavior != "drift" else 95.0
		if dist < flee_dist and dist > 0.01:
			desired_vel = (-to_player / dist) * (_base_speed * 1.45)
			_is_fleeing = true

	_velocity = _velocity.lerp(desired_vel, 1.0 - exp(-4.8 * delta))
	global_position += _velocity * delta
	global_position.y = clampf(global_position.y, _arena_bounds.position.y + 42.0, _arena_bounds.end.y - 42.0)

	var horiz_deadzone: float = minf(26.0, maxf(_base_speed * 0.35, 14.0))
	if absf(_velocity.x) > horiz_deadzone and absf(_velocity.x) > absf(_velocity.y) * 0.22:
		if _velocity.x > 0.0 and _target_turn < 0.5:
			_start_turn(true)
		elif _velocity.x < 0.0 and _target_turn > 0.5:
			_start_turn(false)

	var eased: float = smoothstep(0.0, 1.0, _turn_progress)
	var smooth_facing: float = cos(eased * PI)
	var vertical_ratio: float = clampf(_velocity.y / maxf(_base_speed, 1.0), -1.0, 1.0)
	var turn_bank: float = deg_to_rad(8.0) * _turn_intensity * _turn_bend_sign * _turn_dir
	var target_pitch: float = -vertical_ratio * deg_to_rad(20.0) * smooth_facing + turn_bank
	visual_pivot.rotation = lerp_angle(visual_pivot.rotation, target_pitch, 1.0 - exp(-7.0 * delta))

	var despawn_rect: Rect2 = _arena_bounds.grow(280.0)
	if not despawn_rect.has_point(global_position):
		queue_free()


func _compute_behavior_velocity(delta: float) -> Vector2:
	match _behavior:
		"drift":
			var drift_x: float = _dir_x * _base_speed + sin(_time_acc * 0.9) * 14.0
			var drift_y: float = sin(_time_acc * _bob_freq) * _bob_amp
			return Vector2(drift_x, drift_y)
		"dart":
			_dart_timer -= delta
			if _dart_timer <= 0.0:
				_dart_timer = randf_range(1.2, 2.3)
				_dart_burst = 0.35
			if _dart_burst > 0.0:
				_dart_burst = maxf(0.0, _dart_burst - delta)
				return Vector2(_dir_x * _base_speed * 1.9, sin(_time_acc * 4.5) * 38.0)
			return Vector2(_dir_x * _base_speed * 0.65, sin(_time_acc * _bob_freq) * (_bob_amp * 0.6))
		"school":
			var wave_y: float = sin(_time_acc * 2.1 + _school_phase) * 34.0
			return Vector2(_dir_x * _base_speed, wave_y)
		_:
			return Vector2(_dir_x * _base_speed, sin(_time_acc * _bob_freq) * _bob_amp)


func _process(delta: float) -> void:
	if is_consumed or _swim_material == null:
		return

	_turn_whip_boost = lerpf(_turn_whip_boost, 0.0, 1.0 - exp(-8.0 * delta))
	var whip_impulse: float = maxf(_turn_intensity, _turn_whip_boost)

	var fast_swim: bool = _is_fleeing or _dart_burst > 0.0
	var target_swim_speed: float = (13.5 if fast_swim else 7.2) + 5.0 * whip_impulse
	var target_swim_amp: float = (0.062 if fast_swim else 0.036) + 0.022 * whip_impulse
	var target_fin_amp: float = (0.022 if fast_swim else 0.014) + 0.008 * whip_impulse

	var rate: float = 1.0 - exp(-9.0 * delta)
	_current_swim_speed = lerpf(_current_swim_speed, target_swim_speed, rate)
	_current_swim_amp = lerpf(_current_swim_amp, target_swim_amp, rate)
	_current_fin_amp = lerpf(_current_fin_amp, target_fin_amp, rate)

	_swim_phase = fmod(_swim_phase + _current_swim_speed * delta, TAU * 64.0)
	_fin_phase = fmod(_fin_phase + (_current_swim_speed * 1.45 + 1.8) * delta, TAU * 64.0)

	_swim_material.set_shader_parameter("swim_phase", _swim_phase)
	_swim_material.set_shader_parameter("fin_phase", _fin_phase)
	_swim_material.set_shader_parameter("swim_amplitude", _current_swim_amp)
	_swim_material.set_shader_parameter("fin_amplitude", _current_fin_amp)
	_apply_turn_shader_params()


func _start_turn(to_right: bool) -> void:
	_target_turn = 1.0 if to_right else 0.0
	_turn_dir = 1.0 if to_right else -1.0
	_turn_bend_sign = 1.0 if _velocity.y <= 0.0 else -1.0
	_turn_whip_boost = 1.0

	var remaining_ratio: float = clampf(absf(_target_turn - _turn_progress), 0.15, 1.0)
	var duration: float = maxf(0.08, _turn_duration * remaining_ratio)
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn_tween = create_tween()
	_turn_tween.set_trans(Tween.TRANS_SINE)
	_turn_tween.set_ease(Tween.EASE_IN_OUT)
	_turn_tween.tween_method(_on_turn_step, _turn_progress, _target_turn, duration)
	_turn_tween.finished.connect(_on_turn_finished)


func _on_turn_step(progress: float) -> void:
	_turn_progress = clampf(progress, 0.0, 1.0)
	_turn_intensity = sin(_turn_progress * PI)
	_apply_turn_shader_params()


func _on_turn_finished() -> void:
	_turn_progress = _target_turn
	_turn_intensity = 0.0
	_apply_turn_shader_params()


func _apply_turn_shader_params() -> void:
	if _swim_material == null:
		return
	_swim_material.set_shader_parameter("turn_progress", _turn_progress)
	_swim_material.set_shader_parameter("turn_intensity", _turn_intensity)
	_swim_material.set_shader_parameter("turn_dir", _turn_dir)
	_swim_material.set_shader_parameter("turn_lag", 0.58)
	_swim_material.set_shader_parameter("turn_bend", 0.20 * _turn_bend_sign)


func consume() -> void:
	if is_consumed:
		return
	is_consumed = true
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn_intensity = 0.0
	_turn_whip_boost = 0.0
	set_deferred("monitorable", false)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(visual_pivot, "scale", Vector2.ZERO, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_property(visual_pivot, "modulate:a", 0.0, 0.1)
	await tw.finished
	if is_inside_tree():
		queue_free()
