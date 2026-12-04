class_name PredatorFish
extends Area2D

enum State {
	PATROL,
	TELEGRAPH,
	LUNGE,
	RECOVER,
}

const SWIM_WOBBLE_SHADER: Shader = preload("res://assets/shaders/swim_wobble.gdshader")

@onready var visual_pivot: Node2D = $VisualPivot
@onready var fish_mesh: MeshInstance2D = $VisualPivot/FishMesh
@onready var fish_3d_viewport: Fish3DViewport = $VisualPivot/Fish3DViewport
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var warning_indicator: Label = $WarningIndicator

var predator_data: PredatorData
var display_name: String = "Depredador"

var _state: int = State.PATROL
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _dir_x: float = -1.0
var _velocity: Vector2 = Vector2.ZERO
var _lunge_dir: Vector2 = Vector2.LEFT
var _turn_progress: float = 0.0
var _target_turn: float = 0.0
var _turn_intensity: float = 0.0
var _turn_whip_boost: float = 0.0
var _turn_dir: float = 1.0
var _turn_bend_sign: float = 1.0
var _swim_phase: float = 0.0
var _fin_phase: float = 0.0
var _current_swim_speed: float = 4.2
var _current_swim_amp: float = 0.022
var _current_fin_amp: float = 0.011
var _time_acc: float = 0.0
var _patrol_y: float = 500.0
var _is_pursuing: bool = false
var _target_player: PlayerFish
var _arena_bounds: Rect2 = Rect2(0.0, 0.0, 2400.0, 1400.0)
var _swim_material: ShaderMaterial
var _turn_tween: Tween
var _use_3d_model: bool = false
var _visual_tint: Color = Color.WHITE


func _ready() -> void:
	if fish_mesh.mesh != null:
		fish_mesh.mesh = fish_mesh.mesh.duplicate()
	_time_acc = randf_range(0.0, TAU)
	_swim_phase = randf_range(0.0, TAU)
	_fin_phase = randf_range(0.0, TAU)
	warning_indicator.visible = false

	_swim_material = ShaderMaterial.new()
	_swim_material.shader = SWIM_WOBBLE_SHADER
	_swim_material.set_shader_parameter("phase_offset", randf_range(0.0, TAU))
	_swim_material.set_shader_parameter("swim_phase", _swim_phase)
	_swim_material.set_shader_parameter("fin_phase", _fin_phase)
	_swim_material.set_shader_parameter("swim_amplitude", _current_swim_amp)
	_swim_material.set_shader_parameter("fin_amplitude", _current_fin_amp)
	_swim_material.set_shader_parameter("swim_frequency", 5.8)
	_swim_material.set_shader_parameter("turn_intensity", 0.0)
	_swim_material.set_shader_parameter("turn_lag", 0.68)
	fish_mesh.material = _swim_material


func setup(
	data: PredatorData,
	start_dir_x: float,
	patrol_y: float,
	player_ref: PlayerFish,
	bounds: Rect2,
	variant_index: int = -1
) -> void:
	predator_data = data
	display_name = data.display_name
	_dir_x = -1.0 if start_dir_x < 0.0 else 1.0
	_target_turn = 0.0 if _dir_x < 0.0 else 1.0
	_turn_progress = _target_turn
	_turn_intensity = 0.0
	_turn_whip_boost = 0.0
	_turn_dir = 1.0 if _target_turn > 0.5 else -1.0
	_turn_bend_sign = 1.0
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_patrol_y = patrol_y
	_target_player = player_ref
	_arena_bounds = bounds
	_state = State.PATROL
	_is_pursuing = false
	_cooldown_timer = randf_range(0.4, 1.5)
	_current_swim_speed = data.swim_speed
	_current_swim_amp = data.swim_amplitude
	warning_indicator.visible = false
	_visual_tint = Color.WHITE

	var variant: Dictionary = _pick_variant(data, variant_index)
	var chosen_model_path: String = str(variant["model"])
	var tex: Texture2D = variant["texture"] as Texture2D
	if tex == null:
		tex = ProceduralMarineTextures.get_predator_texture(data)
	var tex_size: Vector2 = tex.get_size() if tex != null else Vector2(240.0, 128.0)
	visual_pivot.scale = Vector2.ONE
	visual_pivot.rotation = 0.0
	_velocity = Vector2(_dir_x * data.patrol_speed, 0.0)

	if data.use_capsule_hitbox:
		var capsule: CapsuleShape2D = CapsuleShape2D.new()
		capsule.radius = data.hitbox_radius
		capsule.height = maxf(data.hitbox_length, data.hitbox_radius * 2.0 + 1.0)
		collision_shape.shape = capsule
		_update_hitbox_transform(cos(smoothstep(0.0, 1.0, _turn_progress) * PI))
	else:
		var circle: CircleShape2D = (collision_shape.shape.duplicate() as CircleShape2D) if collision_shape.shape is CircleShape2D else CircleShape2D.new()
		circle.radius = data.collision_radius
		collision_shape.shape = circle
		collision_shape.rotation = 0.0
		collision_shape.position = Vector2.ZERO

	_use_3d_model = data.use_3d_model and not chosen_model_path.is_empty() and ResourceLoader.exists(chosen_model_path) and fish_3d_viewport != null
	if _use_3d_model:
		fish_mesh.visible = false
		fish_mesh.modulate = Color(1.0, 1.0, 1.0, 0.0)
		fish_mesh.texture = null

		var width_3d: float = data.target_visual_width_3d if data.target_visual_width_3d > 0.0 else tex_size.x * data.visual_scale
		var mode_3d: Fish3DViewport.TextureMode = clampi(data.texture_mode_3d, 0, 2) as Fish3DViewport.TextureMode
		fish_3d_viewport.configure_3d_species(
			chosen_model_path,
			mode_3d,
			tex,
			width_3d,
			data.viewport_size_3d,
			SubViewport.UPDATE_WHEN_VISIBLE,
			data.skin_roughness_3d,
			data.turn_bend_3d,
			4.5,
			data.png_uv_scale_3d,
			data.png_uv_offset_3d
		)
		fish_3d_viewport.set_active(true)
		fish_3d_viewport.set_tint(_visual_tint)
		fish_3d_viewport.set_swim_state(
			_swim_phase,
			_fin_phase,
			data.swim_amplitude_3d,
			data.swim_frequency_3d,
			data.fin_amplitude_3d,
			clampf(data.patrol_speed / maxf(data.lunge_speed, maxf(data.patrol_speed, 1.0)), 0.0, 1.0)
		)
	else:
		fish_mesh.texture = tex
		if fish_mesh.mesh is QuadMesh:
			(fish_mesh.mesh as QuadMesh).size = tex_size
		fish_mesh.scale = Vector2(data.visual_scale, -data.visual_scale)
		fish_mesh.visible = true
		fish_mesh.modulate = _visual_tint
		if fish_3d_viewport != null:
			fish_3d_viewport.set_active(false)

	if _swim_material != null:
		_swim_material.set_shader_parameter("mesh_size", tex_size)
		_swim_material.set_shader_parameter("swim_amplitude", _current_swim_amp)
		_swim_material.set_shader_parameter("swim_frequency", data.swim_frequency)
	_apply_turn_shader_params()


func _physics_process(delta: float) -> void:
	if predator_data == null:
		return

	_time_acc += delta
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	var desired_vel: Vector2 = _update_behavior_state(delta)
	var accel_rate: float = 12.0 if _state == State.LUNGE else (7.5 if predator_data.behavior == "shark_pass" and _is_pursuing else (5.5 if predator_data.behavior == "shark_pass" else 3.8))
	_velocity = _velocity.lerp(desired_vel, 1.0 - exp(-accel_rate * delta))
	global_position += _velocity * delta

	var min_y: float = _arena_bounds.position.y + _arena_bounds.size.y * predator_data.min_depth_ratio
	var max_y: float = _arena_bounds.position.y + _arena_bounds.size.y * predator_data.max_depth_ratio
	global_position.y = clampf(global_position.y, min_y, max_y)

	if predator_data.behavior == "shark_pass":
		if (_dir_x < 0.0 and global_position.x < _arena_bounds.position.x - 360.0) or (_dir_x > 0.0 and global_position.x > _arena_bounds.end.x + 360.0):
			queue_free()
			return
	else:
		# Rebote suave en los bordes horizontales de la arena para patrulla continua
		var edge_margin: float = 130.0
		if global_position.x <= _arena_bounds.position.x + edge_margin and _dir_x < 0.0:
			_dir_x = 1.0
		elif global_position.x >= _arena_bounds.end.x - edge_margin and _dir_x > 0.0:
			_dir_x = -1.0

	var facing_vx: float = _velocity.x
	var check_vertical_ratio: bool = true
	if _state == State.TELEGRAPH:
		facing_vx = _lunge_dir.x * 100.0 if absf(_lunge_dir.x) > 0.22 else 0.0
		check_vertical_ratio = false
	elif predator_data.behavior == "shark_pass":
		facing_vx = _dir_x * 100.0
		check_vertical_ratio = false

	var horiz_ok: bool = absf(facing_vx) > 28.0 and (not check_vertical_ratio or absf(facing_vx) > absf(_velocity.y) * 0.22)
	if horiz_ok:
		if facing_vx > 0.0 and _target_turn < 0.5:
			_start_turn(true)
		elif facing_vx < 0.0 and _target_turn > 0.5:
			_start_turn(false)

	var eased: float = smoothstep(0.0, 1.0, _turn_progress)
	var smooth_facing: float = cos(eased * PI)
	var ref_speed: float = maxf(predator_data.patrol_speed, 1.0)
	var vertical_ratio: float = clampf(_velocity.y / (ref_speed * 1.4), -1.0, 1.0)
	var turn_bank: float = deg_to_rad(7.0) * _turn_intensity * _turn_bend_sign * _turn_dir
	var target_pitch: float = -vertical_ratio * deg_to_rad(18.0) * smooth_facing + turn_bank
	visual_pivot.rotation = lerp_angle(visual_pivot.rotation, target_pitch, 1.0 - exp(-6.0 * delta))
	_update_hitbox_transform(smooth_facing)


func _update_hitbox_transform(smooth_facing: float) -> void:
	if predator_data == null or not predator_data.use_capsule_hitbox:
		collision_shape.position = Vector2.ZERO
		collision_shape.rotation = 0.0
		return
	var local_offset: Vector2 = Vector2(predator_data.hitbox_offset.x * smooth_facing, predator_data.hitbox_offset.y)
	collision_shape.position = local_offset.rotated(visual_pivot.rotation)
	collision_shape.rotation = PI * 0.5 + visual_pivot.rotation


func _update_behavior_state(delta: float) -> Vector2:
	if predator_data.behavior == "napoleon_cruise":
		warning_indicator.visible = false
		_is_pursuing = false
		_visual_tint = _visual_tint.lerp(Color.WHITE, 1.0 - exp(-6.0 * delta))
		var napoleon_y_vel: float = (_patrol_y + sin(_time_acc * 0.85) * 44.0 - global_position.y) * 1.15
		return Vector2(_dir_x * predator_data.patrol_speed, clampf(napoleon_y_vel, -42.0, 42.0))

	if predator_data.behavior == "shark_pass":
		warning_indicator.visible = false
		_is_pursuing = false
		_visual_tint = _visual_tint.lerp(Color.WHITE, 1.0 - exp(-8.0 * delta))
		if _target_player != null and is_instance_valid(_target_player) and _target_player.is_alive and not _target_player.is_hidden:
			var to_player: Vector2 = _target_player.global_position - global_position
			var forward_dist: float = to_player.x * _dir_x
			if forward_dist > -40.0 and to_player.length() <= predator_data.detection_radius:
				_is_pursuing = true
				var intercept_vy: float = clampf(to_player.y * 1.85, -165.0, 165.0)
				return Vector2(_dir_x * predator_data.lunge_speed, intercept_vy)
		var cruise_vy: float = (_patrol_y + sin(_time_acc * 1.35) * 24.0 - global_position.y) * 1.2
		return Vector2(_dir_x * predator_data.patrol_speed, clampf(cruise_vy, -55.0, 55.0))

	if predator_data.behavior == "lionfish_patrol":
		warning_indicator.visible = false
		_is_pursuing = false
		if _target_player != null and is_instance_valid(_target_player) and _target_player.is_alive and not _target_player.is_hidden:
			var to_player: Vector2 = _target_player.global_position - global_position
			var dist: float = to_player.length()
			if dist <= predator_data.detection_radius and dist > 0.01:
				_is_pursuing = true
				var chase_dir: Vector2 = to_player / dist
				_dir_x = 1.0 if chase_dir.x >= 0.0 else -1.0
				return chase_dir * (predator_data.patrol_speed * 1.38)
		var target_y_vel: float = (_patrol_y + sin(_time_acc * 1.1) * 42.0 - global_position.y) * 1.4
		return Vector2(_dir_x * predator_data.patrol_speed, clampf(target_y_vel, -55.0, 55.0))

	# Mero: patrulla + aviso breve + embestida corta
	match _state:
		State.PATROL:
			warning_indicator.visible = false
			_visual_tint = _visual_tint.lerp(Color.WHITE, 1.0 - exp(-8.0 * delta))
			if _can_spot_player():
				_state = State.TELEGRAPH
				_state_timer = predator_data.telegraph_duration
				var to_player: Vector2 = _target_player.global_position - global_position
				_lunge_dir = to_player.normalized() if to_player.length_squared() > 0.01 else Vector2(_dir_x, 0.0)
				return Vector2.ZERO
			var patrol_y_vel: float = (_patrol_y + sin(_time_acc * 1.4) * 28.0 - global_position.y) * 1.3
			return Vector2(_dir_x * predator_data.patrol_speed, clampf(patrol_y_vel, -45.0, 45.0))

		State.TELEGRAPH:
			if _target_player == null or not is_instance_valid(_target_player) or not _target_player.is_alive or _target_player.is_hidden:
				warning_indicator.visible = false
				_state = State.PATROL
				_cooldown_timer = maxf(_cooldown_timer, 0.8)
				return Vector2(_dir_x * predator_data.patrol_speed, 0.0)

			_state_timer -= delta
			warning_indicator.visible = true
			var pulse: float = 0.5 + 0.5 * sin(_time_acc * 26.0)
			warning_indicator.modulate = Color(1.0, 0.3 + 0.4 * pulse, 0.25, 1.0)
			_visual_tint = Color(1.0, 0.72 + 0.2 * pulse, 0.65 + 0.2 * pulse, 1.0)

			var aim: Vector2 = _target_player.global_position - global_position
			if aim.length_squared() > 1.0:
				_lunge_dir = aim.normalized()
				_dir_x = 1.0 if _lunge_dir.x >= 0.0 else -1.0

			if _state_timer <= 0.0:
				_state = State.LUNGE
				_state_timer = predator_data.lunge_duration
				warning_indicator.visible = false
				return _lunge_dir * predator_data.lunge_speed
			return -_lunge_dir * 22.0

		State.LUNGE:
			if _target_player != null and is_instance_valid(_target_player) and _target_player.is_hidden:
				warning_indicator.visible = false
				_state = State.RECOVER
				_state_timer = 0.55
				_cooldown_timer = predator_data.lunge_cooldown
				return Vector2(_dir_x * predator_data.patrol_speed * 0.55, 0.0)

			_state_timer -= delta
			warning_indicator.visible = false
			_visual_tint = Color(1.0, 0.85, 0.82, 1.0)
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.85
				_cooldown_timer = predator_data.lunge_cooldown
			return _lunge_dir * predator_data.lunge_speed

		State.RECOVER:
			_state_timer -= delta
			warning_indicator.visible = false
			_visual_tint = _visual_tint.lerp(Color.WHITE, 1.0 - exp(-6.0 * delta))
			if _state_timer <= 0.0:
				_state = State.PATROL
			return Vector2(_dir_x * predator_data.patrol_speed * 0.55, 0.0)

	return Vector2(_dir_x * predator_data.patrol_speed, 0.0)


func _can_spot_player() -> bool:
	if _cooldown_timer > 0.0:
		return false
	if _target_player == null or not is_instance_valid(_target_player) or not _target_player.is_alive or _target_player.is_hidden:
		return false
	return global_position.distance_to(_target_player.global_position) <= predator_data.detection_radius


func _process(delta: float) -> void:
	if predator_data == null:
		return

	_turn_whip_boost = lerpf(_turn_whip_boost, 0.0, 1.0 - exp(-6.5 * delta))
	var whip_impulse: float = maxf(_turn_intensity, _turn_whip_boost)

	var target_swim_speed: float = predator_data.swim_speed + 3.8 * whip_impulse
	var target_swim_amp: float = predator_data.swim_amplitude + 0.016 * whip_impulse
	var target_fin_amp: float = 0.011 + 0.006 * whip_impulse
	var state_3d_mult: float = 1.0
	var freq_3d_mult: float = 1.0

	if _state == State.TELEGRAPH:
		target_swim_speed = predator_data.swim_speed * 2.3 + 3.0 * whip_impulse
		target_swim_amp = predator_data.swim_amplitude * 1.45 + 0.014 * whip_impulse
		target_fin_amp = 0.018
		state_3d_mult = 1.35
		freq_3d_mult = 1.25
	elif _state == State.LUNGE:
		target_swim_speed = predator_data.swim_speed * 3.1
		target_swim_amp = predator_data.swim_amplitude * 2.1
		target_fin_amp = 0.022
		state_3d_mult = 1.55
		freq_3d_mult = 1.4
	elif _is_pursuing:
		target_swim_speed = predator_data.swim_speed * 1.65 + 3.8 * whip_impulse
		target_swim_amp = predator_data.swim_amplitude * 1.25 + 0.014 * whip_impulse
		target_fin_amp = 0.015 + 0.006 * whip_impulse
		state_3d_mult = 1.25
		freq_3d_mult = 1.15

	var rate: float = 1.0 - exp(-8.0 * delta)
	_current_swim_speed = lerpf(_current_swim_speed, target_swim_speed, rate)
	_current_swim_amp = lerpf(_current_swim_amp, target_swim_amp, rate)
	_current_fin_amp = lerpf(_current_fin_amp, target_fin_amp, rate)

	_swim_phase = fmod(_swim_phase + _current_swim_speed * delta, TAU * 64.0)
	_fin_phase = fmod(_fin_phase + (_current_swim_speed * 1.35 + 1.5) * delta, TAU * 64.0)

	if _use_3d_model and fish_3d_viewport != null:
		fish_mesh.visible = false
		fish_3d_viewport.set_tint(_visual_tint)
		var ref_speed: float = maxf(predator_data.lunge_speed, maxf(predator_data.patrol_speed, 1.0))
		var speed_norm_3d: float = clampf(_velocity.length() / ref_speed, 0.0, 1.0)
		var amp_3d: float = predator_data.swim_amplitude_3d * state_3d_mult + 0.09 * whip_impulse
		var freq_3d: float = predator_data.swim_frequency_3d * freq_3d_mult
		var fin_amp_3d: float = predator_data.fin_amplitude_3d * state_3d_mult + 0.012 * whip_impulse
		fish_3d_viewport.set_swim_state(_swim_phase, _fin_phase, amp_3d, freq_3d, fin_amp_3d, speed_norm_3d)
	else:
		fish_mesh.modulate = _visual_tint
		if _swim_material != null:
			_swim_material.set_shader_parameter("swim_phase", _swim_phase)
			_swim_material.set_shader_parameter("fin_phase", _fin_phase)
			_swim_material.set_shader_parameter("swim_amplitude", _current_swim_amp)
			_swim_material.set_shader_parameter("fin_amplitude", _current_fin_amp)

	_apply_turn_shader_params()


func _pick_variant(data: PredatorData, forced_index: int = -1) -> Dictionary:
	var model_pool: Array[String] = []
	if not data.model_3d_path.is_empty():
		model_pool.append(data.model_3d_path)
	for vm: String in data.variant_model_3d_paths:
		if not vm.is_empty():
			model_pool.append(vm)

	var tex_pool: Array[Texture2D] = []
	if data.texture != null:
		tex_pool.append(data.texture)
	for vt: Texture2D in data.variant_textures:
		if vt != null:
			tex_pool.append(vt)

	var chosen_model: String = ""
	var chosen_tex: Texture2D = null
	if not model_pool.is_empty():
		var idx: int = forced_index % model_pool.size() if forced_index >= 0 else randi() % model_pool.size()
		chosen_model = model_pool[idx]
		if idx < tex_pool.size():
			chosen_tex = tex_pool[idx]
		elif not tex_pool.is_empty():
			chosen_tex = tex_pool[idx % tex_pool.size()]
	elif not tex_pool.is_empty():
		chosen_tex = tex_pool[forced_index % tex_pool.size() if forced_index >= 0 else randi() % tex_pool.size()]
	else:
		chosen_tex = ProceduralMarineTextures.get_predator_texture(data)

	return {"model": chosen_model, "texture": chosen_tex}


func _start_turn(to_right: bool) -> void:
	_target_turn = 1.0 if to_right else 0.0
	_turn_dir = 1.0 if to_right else -1.0
	_turn_bend_sign = 1.0 if _velocity.y <= 0.0 else -1.0
	_turn_whip_boost = 1.0

	var base_dur: float = predator_data.turn_duration if predator_data != null else 0.40
	var remaining_ratio: float = clampf(absf(_target_turn - _turn_progress), 0.15, 1.0)
	var duration: float = maxf(0.12, base_dur * remaining_ratio)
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
	if _swim_material != null:
		_swim_material.set_shader_parameter("turn_progress", _turn_progress)
		_swim_material.set_shader_parameter("turn_intensity", _turn_intensity)
		_swim_material.set_shader_parameter("turn_dir", _turn_dir)
		_swim_material.set_shader_parameter("turn_lag", 0.68)
		_swim_material.set_shader_parameter("turn_bend", 0.24 * _turn_bend_sign)
	if _use_3d_model and fish_3d_viewport != null:
		fish_3d_viewport.set_turn_state(_turn_progress, _turn_intensity, _turn_dir, _turn_bend_sign)
