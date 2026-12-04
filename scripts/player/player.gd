class_name PlayerFish
extends CharacterBody2D

signal morphed(new_morph: FishMorphData)
signal score_changed(total_score: int, next_threshold: int, stage: int, max_stage: int)
signal dash_cooldown_changed(ready_ratio: float)
signal dashed
signal prey_eaten(world_pos: Vector2, points: int, prey_name: String)
signal hidden_state_changed(is_hidden: bool)
signal died(killer_name: String)

const SWIM_WOBBLE_SHADER: Shader = preload("res://assets/shaders/swim_wobble.gdshader")
const MORPH_TRANSITION_SHADER: Shader = preload("res://assets/shaders/morph_transition.gdshader")
const BUBBLE_CLIP_SHADER: Shader = preload("res://assets/shaders/bubble_surface_clip.gdshader")

@export var base_speed: float = 310.0
@export var acceleration: float = 6.5
@export var friction: float = 3.8
@export var dash_speed_boost: float = 2.15
@export var dash_duration: float = 0.22
@export var dash_cooldown: float = 1.4
@export var base_size: float = 1.0
@export var base_eat_radius: float = 30.0
@export var base_body_radius: float = 20.0
@export var mouse_deadzone: float = 24.0
@export var arena_bounds: Rect2 = Rect2(0.0, 0.0, 2400.0, 1400.0)

@export_group("Visual Mode")
@export var use_3d_model: bool = true:
	set(value):
		use_3d_model = value
		if is_node_ready():
			_sync_visual_mode()
@export_range(0.08, 0.8, 0.01) var turn_duration_3d: float = 0.22

@export_group("Spine Turn")
@export_range(0.08, 0.8, 0.01) var turn_duration: float = 0.20
@export_range(0.0, 1.2, 0.05) var turn_lag: float = 0.65
@export_range(0.0, 0.6, 0.02) var turn_bend: float = 0.24
@export var turn_velocity_deadzone: float = 48.0
@export_range(0.0, 0.8, 0.02) var turn_vertical_ratio_min: float = 0.24

@export_group("Evolution")
@export_range(0.4, 3.0, 0.05) var morph_transition_duration: float = 1.25

@onready var visual_pivot: Node2D = $VisualPivot
@onready var fish_mesh: MeshInstance2D = $VisualPivot/FishMesh
@onready var fish_3d_viewport: Fish3DViewport = $VisualPivot/Fish3DViewport
@onready var dash_bubbles: GPUParticles2D = $VisualPivot/DashBubbles
@onready var turn_bubbles: GPUParticles2D = $VisualPivot/TurnBubbles
@onready var bite_particles: GPUParticles2D = $VisualPivot/BiteParticles
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var eat_area: Area2D = $EatArea
@onready var eat_shape: CollisionShape2D = $EatArea/CollisionShape2D

var level_data: LevelSpeciesData
var current_morph: FishMorphData
var current_stage: int = 1
var current_size: float = 1.0
var total_score: int = 0
var is_alive: bool = true
var is_hidden: bool = false

var _active_hideouts: Array[Node] = []

var _facing_sign: float = 1.0
var _turn_progress: float = 0.0
var _target_turn: float = 0.0
var _turn_intensity: float = 0.0
var _turn_whip_boost: float = 0.0
var _turn_dir: float = 1.0
var _turn_bend_sign: float = 1.0
var _swim_phase: float = 0.0
var _fin_phase: float = 0.0
var _current_swim_speed: float = 5.5
var _current_swim_amp: float = 0.032
var _current_fin_amp: float = 0.012
var _last_max_speed: float = 310.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _turn_bubble_cooldown: float = 0.0
var _prev_move_dir: Vector2 = Vector2(-1.0, 0.0)
var _use_mouse_steer: bool = true
var _swim_material: ShaderMaterial
var _morph_material: ShaderMaterial
var _noise_texture: NoiseTexture2D
var _turn_tween: Tween
var _morph_tween: Tween
var _scale_tween: Tween
var _punch_tween: Tween
var _morph_transition_id: int = 0


func _ready() -> void:
	if fish_mesh.mesh != null:
		fish_mesh.mesh = fish_mesh.mesh.duplicate()
	_setup_materials()
	_setup_particles()
	_sync_visual_mode()
	eat_area.area_entered.connect(_on_eat_area_entered)


func initialize(data: LevelSpeciesData, bounds: Rect2) -> void:
	level_data = data
	arena_bounds = bounds
	total_score = 0
	current_stage = 1
	is_alive = true

	_facing_sign = 1.0
	_turn_progress = 0.0
	_target_turn = 0.0
	_turn_intensity = 0.0
	_turn_whip_boost = 0.0
	_turn_dir = 1.0
	_turn_bend_sign = 1.0
	_swim_phase = 0.0
	_fin_phase = 0.0
	_current_swim_speed = 5.5
	_current_swim_amp = 0.032
	_current_fin_amp = 0.012
	_morph_transition_id += 1
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	if _morph_tween != null and _morph_tween.is_valid():
		_morph_tween.kill()
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_last_max_speed = base_speed
	_turn_bubble_cooldown = 0.0
	_prev_move_dir = Vector2(-1.0, 0.0)
	_active_hideouts.clear()
	is_hidden = false
	dash_bubbles.position.x = 44.0
	turn_bubbles.position.x = 34.0
	dash_bubbles.emitting = false
	turn_bubbles.emitting = false
	fish_mesh.modulate = Color.WHITE
	if fish_3d_viewport != null:
		fish_3d_viewport.set_tint(Color.WHITE)
	_sync_visual_mode()
	_apply_turn_shader_params()

	if level_data != null and level_data.starting_morph != null:
		_apply_morph_immediate(level_data.starting_morph)
		morphed.emit(current_morph)
		_emit_score_changed()

	dash_cooldown_changed.emit(1.0)
	hidden_state_changed.emit(false)
	reset_physics_interpolation()


func _unhandled_input(event: InputEvent) -> void:
	if not is_alive:
		return

	if event is InputEventMouseMotion:
		_use_mouse_steer = true
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_use_mouse_steer = true
			_try_dash()
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_SPACE:
				_try_dash()
			elif key_event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				_use_mouse_steer = false


func _physics_process(delta: float) -> void:
	if not is_alive:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-friction * delta))
		move_and_slide()
		return

	_update_dash_timers(delta)
	var desired_dir: Vector2 = _get_steer_direction()
	var speed_mult: float = current_morph.speed_multiplier if current_morph != null else 1.0
	var dash_mult: float = current_morph.dash_multiplier if current_morph != null else 1.0
	var max_speed: float = base_speed * speed_mult
	if _dash_timer > 0.0:
		max_speed *= dash_speed_boost * dash_mult
	_last_max_speed = maxf(max_speed, 1.0)

	if desired_dir.length_squared() > 0.001:
		var target_vel: Vector2 = desired_dir * max_speed
		var blend_rate: float = acceleration * (1.8 if _dash_timer > 0.0 else 1.0)
		velocity = velocity.lerp(target_vel, 1.0 - exp(-blend_rate * delta))
	else:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-friction * delta))

	move_and_slide()
	_clamp_to_arena()
	_update_visuals(delta, max_speed)


func _get_steer_direction() -> Vector2:
	var kb_dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb_dir.y += 1.0

	if kb_dir.length_squared() > 0.01:
		_use_mouse_steer = false
		return kb_dir.normalized()

	if _use_mouse_steer:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		var dist: float = to_mouse.length()
		if dist > mouse_deadzone:
			var strength: float = clampf((dist - mouse_deadzone) / 140.0, 0.25, 1.0)
			return to_mouse.normalized() * strength

	return Vector2.ZERO


func _try_dash() -> void:
	if _dash_cooldown_timer > 0.0 or _dash_timer > 0.0:
		return

	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	dash_bubbles.emitting = true
	dash_cooldown_changed.emit(0.0)
	dashed.emit()

	var boost_dir: Vector2 = _get_steer_direction()
	if boost_dir.length_squared() < 0.01:
		boost_dir = Vector2(-_facing_sign, 0.0)
	var speed_mult: float = current_morph.speed_multiplier if current_morph != null else 1.0
	var dash_mult: float = current_morph.dash_multiplier if current_morph != null else 1.0
	velocity = boost_dir.normalized() * base_speed * speed_mult * dash_speed_boost * dash_mult


func _update_dash_timers(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		if _dash_timer <= 0.0:
			dash_bubbles.emitting = false

	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
		var ready_ratio: float = 1.0 - (_dash_cooldown_timer / dash_cooldown)
		dash_cooldown_changed.emit(clampf(ready_ratio, 0.0, 1.0))


func _clamp_to_arena() -> void:
	var margin: float = 36.0 * (current_morph.scale_multiplier if current_morph != null else 1.0)
	global_position.x = clampf(global_position.x, arena_bounds.position.x + margin, arena_bounds.end.x - margin)
	global_position.y = clampf(global_position.y, arena_bounds.position.y + margin, arena_bounds.end.y - margin)


func _process(delta: float) -> void:
	if not is_alive:
		return

	_turn_bubble_cooldown = maxf(0.0, _turn_bubble_cooldown - delta)
	_turn_whip_boost = lerpf(_turn_whip_boost, 0.0, 1.0 - exp(-7.5 * delta))
	var eased: float = smoothstep(0.0, 1.0, _turn_progress)
	var whip_impulse: float = maxf(_turn_intensity, _turn_whip_boost)
	dash_bubbles.position.x = 44.0 * cos(eased * PI)
	turn_bubbles.position.x = 34.0 * cos(eased * PI)
	var target_tint: Color = Color(0.84, 0.93, 0.98, 1.0) if is_hidden else Color.WHITE
	fish_mesh.modulate = fish_mesh.modulate.lerp(target_tint, 1.0 - exp(-10.0 * delta))
	if fish_3d_viewport != null:
		fish_3d_viewport.set_tint(fish_mesh.modulate)

	var speed_norm: float = clampf(velocity.length() / maxf(_last_max_speed, 1.0), 0.0, 1.4)
	var target_swim_speed: float = lerpf(5.0, 14.5, clampf(speed_norm, 0.0, 1.0)) + 6.5 * whip_impulse
	var target_swim_amp: float = lerpf(0.032, 0.075, clampf(speed_norm, 0.0, 1.0)) + 0.026 * whip_impulse
	var target_fin_amp: float = lerpf(0.011, 0.022, clampf(speed_norm, 0.0, 1.0)) + 0.009 * whip_impulse
	if _dash_timer > 0.0:
		target_swim_speed = 18.5 + 6.5 * whip_impulse
		target_swim_amp = 0.095 + 0.015 * whip_impulse
		target_fin_amp = 0.026

	var rate_speed: float = 1.0 - exp(-10.0 * delta)
	var rate_amp: float = 1.0 - exp(-9.0 * delta)
	_current_swim_speed = lerpf(_current_swim_speed, target_swim_speed, rate_speed)
	_current_swim_amp = lerpf(_current_swim_amp, target_swim_amp, rate_amp)
	_current_fin_amp = lerpf(_current_fin_amp, target_fin_amp, rate_amp)

	_swim_phase = fmod(_swim_phase + _current_swim_speed * delta, TAU * 64.0)
	_fin_phase = fmod(_fin_phase + (_current_swim_speed * 1.45 + 2.0) * delta, TAU * 64.0)

	var active_mat: ShaderMaterial = fish_mesh.material as ShaderMaterial
	if active_mat != null:
		active_mat.set_shader_parameter("swim_phase", _swim_phase)
		active_mat.set_shader_parameter("fin_phase", _fin_phase)
		active_mat.set_shader_parameter("swim_amplitude", _current_swim_amp)
		active_mat.set_shader_parameter("fin_amplitude", _current_fin_amp)
	if use_3d_model and fish_3d_viewport != null:
		var speed_t: float = clampf(speed_norm, 0.0, 1.0)
		var amp_3d: float = lerpf(0.11, 0.26, speed_t) + 0.11 * whip_impulse
		if _dash_timer > 0.0:
			amp_3d = 0.34 + 0.06 * whip_impulse
		var freq_3d: float = lerpf(5.2, 6.8, speed_t)
		var fin_amp_3d: float = lerpf(0.022, 0.044, speed_t) + 0.014 * whip_impulse
		fish_3d_viewport.set_swim_state(_swim_phase, _fin_phase, amp_3d, freq_3d, fin_amp_3d, speed_t)
	_apply_turn_shader_params()


func _update_visuals(delta: float, max_speed: float) -> void:
	# Las texturas miran hacia la izquierda: turn=0.0 (+1.0) = izquierda, turn=1.0 (-1.0) = derecha.
	var horiz_ok: bool = absf(velocity.x) > turn_velocity_deadzone and absf(velocity.x) > absf(velocity.y) * turn_vertical_ratio_min
	if horiz_ok:
		if velocity.x > 0.0 and _target_turn < 0.5:
			_start_turn(true)
		elif velocity.x < 0.0 and _target_turn > 0.5:
			_start_turn(false)

	if velocity.length() > 155.0:
		var cur_dir: Vector2 = velocity.normalized()
		if _prev_move_dir.length_squared() > 0.5:
			var ang_rate: float = absf(_prev_move_dir.angle_to(cur_dir)) / maxf(delta, 0.001)
			if ang_rate > 3.2:
				_emit_turn_micro_bubbles()
		_prev_move_dir = cur_dir

	var eased: float = smoothstep(0.0, 1.0, _turn_progress)
	var smooth_facing: float = cos(eased * PI)
	var vertical_ratio: float = clampf(velocity.y / maxf(max_speed * 0.8, 1.0), -1.0, 1.0)
	var turn_bank: float = deg_to_rad(10.0) * _turn_intensity * _turn_bend_sign * _turn_dir
	var target_pitch: float = -vertical_ratio * deg_to_rad(25.0) * smooth_facing + turn_bank
	visual_pivot.rotation = lerp_angle(visual_pivot.rotation, target_pitch, 1.0 - exp(-9.0 * delta))


func _get_turn_duration() -> float:
	var stage_t: float = clampf(float(current_stage - 1) / 9.0, 0.0, 1.0)
	if use_3d_model:
		return clampf(turn_duration_3d * lerpf(0.95, 1.08, stage_t), 0.18, 0.26)
	return clampf(turn_duration * lerpf(0.90, 1.10, stage_t), 0.18, 0.22)


func _sync_visual_mode() -> void:
	if fish_mesh != null:
		fish_mesh.visible = not use_3d_model
	if fish_3d_viewport != null:
		fish_3d_viewport.set_active(use_3d_model)


func _start_turn(to_right: bool) -> void:
	_facing_sign = -1.0 if to_right else 1.0
	_target_turn = 1.0 if to_right else 0.0
	_turn_dir = 1.0 if to_right else -1.0
	_turn_bend_sign = 1.0 if velocity.y <= 0.0 else -1.0
	_turn_whip_boost = 1.0
	if velocity.length() > 115.0:
		_emit_turn_micro_bubbles()

	var remaining_ratio: float = clampf(absf(_target_turn - _turn_progress), 0.15, 1.0)
	var duration: float = maxf(0.08, _get_turn_duration() * remaining_ratio)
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
	var bend_val: float = turn_bend * _turn_bend_sign
	if _swim_material != null:
		_swim_material.set_shader_parameter("turn_progress", _turn_progress)
		_swim_material.set_shader_parameter("turn_intensity", _turn_intensity)
		_swim_material.set_shader_parameter("turn_dir", _turn_dir)
		_swim_material.set_shader_parameter("turn_lag", turn_lag)
		_swim_material.set_shader_parameter("turn_bend", bend_val)
	if _morph_material != null:
		_morph_material.set_shader_parameter("turn_progress", _turn_progress)
		_morph_material.set_shader_parameter("turn_intensity", _turn_intensity)
		_morph_material.set_shader_parameter("turn_dir", _turn_dir)
		_morph_material.set_shader_parameter("turn_lag", turn_lag)
		_morph_material.set_shader_parameter("turn_bend", bend_val)
	if fish_3d_viewport != null:
		fish_3d_viewport.set_turn_state(_turn_progress, _turn_intensity, _turn_dir, _turn_bend_sign)


func _emit_turn_micro_bubbles() -> void:
	if not is_alive or _turn_bubble_cooldown > 0.0:
		return
	_turn_bubble_cooldown = 0.32
	turn_bubbles.amount_ratio = randf_range(0.67, 1.0)
	turn_bubbles.restart()
	turn_bubbles.emitting = true


func _on_eat_area_entered(area: Area2D) -> void:
	if not is_alive:
		return
	if area is PreyFish:
		var prey: PreyFish = area as PreyFish
		if prey.is_consumed:
			return
		if current_stage >= prey.min_player_stage:
			_consume_prey(prey)
	elif area is PredatorFish:
		if is_hidden:
			return
		var predator: PredatorFish = area as PredatorFish
		_handle_eaten_by_predator(predator.display_name)


func enter_hideout(hideout: Node) -> void:
	if hideout != null and not _active_hideouts.has(hideout):
		_active_hideouts.append(hideout)
		_refresh_hidden_state()


func exit_hideout(hideout: Node) -> void:
	if _active_hideouts.has(hideout):
		_active_hideouts.erase(hideout)
		_refresh_hidden_state()


func _refresh_hidden_state() -> void:
	for i: int in range(_active_hideouts.size() - 1, -1, -1):
		if not is_instance_valid(_active_hideouts[i]):
			_active_hideouts.remove_at(i)

	var now_hidden: bool = is_alive and not _active_hideouts.is_empty()
	if now_hidden != is_hidden:
		is_hidden = now_hidden
		hidden_state_changed.emit(is_hidden)

	if not is_hidden and is_alive:
		for overlap: Area2D in eat_area.get_overlapping_areas():
			if overlap is PredatorFish:
				var predator: PredatorFish = overlap as PredatorFish
				_handle_eaten_by_predator(predator.display_name)
				break


func _consume_prey(prey: PreyFish) -> void:
	var gained_points: int = prey.points
	var eat_pos: Vector2 = prey.global_position
	var prey_label: String = prey.prey_name
	prey.consume()
	prey_eaten.emit(eat_pos, gained_points, prey_label)

	bite_particles.restart()
	bite_particles.emitting = true

	var prev_stage: int = current_stage
	total_score += gained_points
	_check_evolution()
	if current_stage == prev_stage:
		if _punch_tween != null and _punch_tween.is_valid():
			_punch_tween.kill()
		var base_scale: Vector2 = Vector2.ONE * (current_morph.scale_multiplier if current_morph != null else 1.0)
		_punch_tween = create_tween()
		_punch_tween.tween_property(visual_pivot, "scale", base_scale * 1.12, 0.07).set_ease(Tween.EASE_OUT)
		_punch_tween.tween_property(visual_pivot, "scale", base_scale, 0.12).set_ease(Tween.EASE_IN_OUT)
	_emit_score_changed()


func _check_evolution() -> void:
	if level_data == null:
		return

	while current_morph != null and not current_morph.next_morphs.is_empty():
		var threshold_idx: int = current_morph.stage - 1
		if threshold_idx < 0 or threshold_idx >= level_data.evolution_thresholds.size():
			break
		var needed: int = level_data.evolution_thresholds[threshold_idx]
		if total_score < needed:
			break
		var next_morph: FishMorphData = current_morph.next_morphs[0]
		if next_morph == null:
			break
		_evolve_to(next_morph)


func _evolve_to(new_morph: FishMorphData) -> void:
	var old_texture: Texture2D = fish_mesh.texture
	current_morph = new_morph
	current_stage = new_morph.stage
	current_size = base_size * new_morph.scale_multiplier
	_update_collision_radii(new_morph.scale_multiplier)

	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(visual_pivot, "scale", Vector2.ONE * new_morph.scale_multiplier, morph_transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if old_texture != null and new_morph.texture != null and old_texture != new_morph.texture:
		_play_morph_shader_transition(old_texture, new_morph.texture)
	elif new_morph.texture != null:
		_apply_mesh_texture(new_morph.texture)

	_sync_3d_morph(new_morph)
	morphed.emit(new_morph)

	for overlap: Area2D in eat_area.get_overlapping_areas():
		if overlap is PreyFish:
			var prey: PreyFish = overlap as PreyFish
			if not prey.is_consumed and current_stage >= prey.min_player_stage:
				_consume_prey(prey)
				break


func _play_morph_shader_transition(old_tex: Texture2D, new_tex: Texture2D) -> void:
	_morph_transition_id += 1
	var my_id: int = _morph_transition_id
	if _morph_tween != null and _morph_tween.is_valid():
		_morph_tween.kill()

	var old_size: Vector2 = old_tex.get_size()
	var new_size: Vector2 = new_tex.get_size()
	_apply_mesh_texture(old_tex)
	var next_diffuse: Texture2D = new_tex
	var next_normal: Texture2D = null
	if new_tex is CanvasTexture:
		var new_ct: CanvasTexture = new_tex as CanvasTexture
		if new_ct.diffuse_texture != null:
			next_diffuse = new_ct.diffuse_texture
		next_normal = new_ct.normal_texture
	_morph_material.set_shader_parameter("next_texture", next_diffuse)
	_morph_material.set_shader_parameter("next_normal_texture", next_normal)
	_morph_material.set_shader_parameter("morph_progress", 0.0)
	fish_mesh.material = _morph_material

	_morph_tween = create_tween()
	_morph_tween.tween_method(_set_morph_step.bind(old_size, new_size), 0.0, 1.0, morph_transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _morph_tween.finished

	if is_inside_tree() and my_id == _morph_transition_id:
		_apply_mesh_texture(new_tex)
		fish_mesh.material = _swim_material


func _set_morph_step(t: float, old_size: Vector2, new_size: Vector2) -> void:
	var cur_size: Vector2 = old_size.lerp(new_size, t)
	if fish_mesh.mesh is QuadMesh:
		(fish_mesh.mesh as QuadMesh).size = cur_size
	if _morph_material != null:
		_morph_material.set_shader_parameter("morph_progress", t)
		_morph_material.set_shader_parameter("mesh_size", cur_size)


func set_morph(morph: FishMorphData) -> void:
	if morph == null:
		return
	_apply_morph_immediate(morph)
	morphed.emit(current_morph)


func _apply_morph_immediate(morph: FishMorphData) -> void:
	current_morph = morph
	current_stage = morph.stage
	current_size = base_size * morph.scale_multiplier
	_apply_mesh_texture(morph.texture)
	_sync_3d_morph(morph)
	fish_mesh.material = _swim_material
	visual_pivot.scale = Vector2.ONE * morph.scale_multiplier
	_update_collision_radii(morph.scale_multiplier)


func _sync_3d_morph(morph: FishMorphData) -> void:
	if fish_3d_viewport == null or morph == null:
		return
	fish_3d_viewport.set_fish_morph(_resolve_morph_model_path(morph), morph.texture)


func _resolve_morph_model_path(morph: FishMorphData) -> String:
	if morph != null and not morph.model_3d_path.is_empty():
		return morph.model_3d_path
	if morph != null and morph.texture != null:
		var tex: Texture2D = morph.texture
		if tex is CanvasTexture and (tex as CanvasTexture).diffuse_texture != null:
			tex = (tex as CanvasTexture).diffuse_texture
		if tex != null and tex.resource_path.ends_with("clownfish_06.png"):
			return Fish3DViewport.LONGFIN_MODEL_PATH
	return Fish3DViewport.DEFAULT_MODEL_PATH


func _apply_mesh_texture(tex: Texture2D) -> void:
	if tex == null:
		return
	fish_mesh.texture = tex
	var tex_size: Vector2 = tex.get_size()
	if fish_mesh.mesh is QuadMesh:
		(fish_mesh.mesh as QuadMesh).size = tex_size
	if _swim_material != null:
		_swim_material.set_shader_parameter("mesh_size", tex_size)
	if _morph_material != null:
		_morph_material.set_shader_parameter("mesh_size", tex_size)


func _update_collision_radii(scale_mult: float) -> void:
	if body_shape.shape is CircleShape2D:
		(body_shape.shape as CircleShape2D).radius = base_body_radius * scale_mult
	if eat_shape.shape is CircleShape2D:
		(eat_shape.shape as CircleShape2D).radius = base_eat_radius * scale_mult


func _emit_score_changed() -> void:
	var stage_num: int = current_morph.stage if current_morph != null else 1
	var max_stage: int = level_data.all_morphs.size() if (level_data != null and not level_data.all_morphs.is_empty()) else 10
	var next_thresh: int = 0
	if level_data != null:
		var idx: int = stage_num - 1
		if idx >= 0 and idx < level_data.evolution_thresholds.size():
			next_thresh = level_data.evolution_thresholds[idx]
	score_changed.emit(total_score, next_thresh, stage_num, max_stage)


func _handle_eaten_by_predator(killer_name: String) -> void:
	if not is_alive:
		return
	is_alive = false
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn_intensity = 0.0
	_turn_whip_boost = 0.0
	_turn_bubble_cooldown = 0.0
	_active_hideouts.clear()
	if is_hidden:
		is_hidden = false
		hidden_state_changed.emit(false)
	dash_bubbles.emitting = false
	turn_bubbles.emitting = false
	bite_particles.restart()
	bite_particles.emitting = true
	visual_pivot.visible = false
	eat_area.set_deferred("monitoring", false)
	died.emit(killer_name)


func _setup_materials() -> void:
	_swim_material = ShaderMaterial.new()
	_swim_material.shader = SWIM_WOBBLE_SHADER
	_swim_material.set_shader_parameter("swim_phase", 0.0)
	_swim_material.set_shader_parameter("fin_phase", 0.0)
	_swim_material.set_shader_parameter("swim_amplitude", 0.032)
	_swim_material.set_shader_parameter("fin_amplitude", 0.012)
	_swim_material.set_shader_parameter("swim_frequency", 6.5)
	_swim_material.set_shader_parameter("turn_intensity", 0.0)
	_swim_material.set_shader_parameter("turn_lag", turn_lag)

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.025
	noise.fractal_octaves = 3
	_noise_texture = NoiseTexture2D.new()
	_noise_texture.width = 256
	_noise_texture.height = 256
	_noise_texture.seamless = true
	_noise_texture.noise = noise

	_morph_material = ShaderMaterial.new()
	_morph_material.shader = MORPH_TRANSITION_SHADER
	_morph_material.set_shader_parameter("noise_texture", _noise_texture)
	_morph_material.set_shader_parameter("next_normal_texture", null)
	_morph_material.set_shader_parameter("morph_progress", 0.0)
	_morph_material.set_shader_parameter("edge_glow_width", 0.14)
	_morph_material.set_shader_parameter("glow_color", Color(0.55, 0.92, 1.0, 1.0))
	_morph_material.set_shader_parameter("swim_frequency", 6.5)
	_morph_material.set_shader_parameter("turn_intensity", 0.0)
	_morph_material.set_shader_parameter("turn_lag", turn_lag)

	fish_mesh.material = _swim_material


func _setup_particles() -> void:
	var bubble_tex: ImageTexture = ReefPropsBuilder.create_bubble_texture(20)
	dash_bubbles.texture = bubble_tex
	dash_bubbles.local_coords = false
	var dash_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	dash_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	dash_mat.emission_sphere_radius = 10.0
	dash_mat.direction = Vector3(1.0, -0.4, 0.0)
	dash_mat.spread = 28.0
	dash_mat.initial_velocity_min = 45.0
	dash_mat.initial_velocity_max = 95.0
	dash_mat.gravity = Vector3(0.0, -70.0, 0.0)
	dash_mat.scale_min = 0.25
	dash_mat.scale_max = 0.65
	var clip_mat: ShaderMaterial = ShaderMaterial.new()
	clip_mat.shader = BUBBLE_CLIP_SHADER
	clip_mat.set_shader_parameter("surface_y", 28.0)
	clip_mat.set_shader_parameter("fade_band", 18.0)

	dash_bubbles.material = clip_mat
	dash_bubbles.process_material = dash_mat
	dash_bubbles.emitting = false

	turn_bubbles.texture = bubble_tex
	turn_bubbles.local_coords = false
	turn_bubbles.one_shot = true
	turn_bubbles.explosiveness = 0.85
	turn_bubbles.amount = 3
	turn_bubbles.lifetime = 0.62
	var turn_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	turn_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	turn_mat.emission_sphere_radius = 9.0
	turn_mat.direction = Vector3(0.0, -1.0, 0.0)
	turn_mat.spread = 38.0
	turn_mat.initial_velocity_min = 12.0
	turn_mat.initial_velocity_max = 32.0
	turn_mat.gravity = Vector3(0.0, -42.0, 0.0)
	turn_mat.scale_min = 0.09
	turn_mat.scale_max = 0.20
	turn_mat.color = Color(0.86, 0.97, 1.0, 0.46)
	var turn_fade: Gradient = Gradient.new()
	turn_fade.set_color(0, Color(0.86, 0.97, 1.0, 0.46))
	turn_fade.set_color(1, Color(0.86, 0.97, 1.0, 0.0))
	var turn_ramp: GradientTexture1D = GradientTexture1D.new()
	turn_ramp.gradient = turn_fade
	turn_mat.color_ramp = turn_ramp
	turn_bubbles.material = clip_mat.duplicate() as ShaderMaterial
	turn_bubbles.process_material = turn_mat
	turn_bubbles.emitting = false

	var bite_tex: GradientTexture2D = _create_circle_texture(16, Color(1.0, 0.95, 0.8, 0.9), Color(1.0, 0.95, 0.8, 0.0))
	bite_particles.texture = bite_tex
	var bite_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	bite_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	bite_mat.emission_sphere_radius = 14.0
	bite_mat.direction = Vector3(-1.0, 0.0, 0.0)
	bite_mat.spread = 180.0
	bite_mat.initial_velocity_min = 50.0
	bite_mat.initial_velocity_max = 130.0
	bite_mat.gravity = Vector3(0.0, -35.0, 0.0)
	bite_mat.scale_min = 0.2
	bite_mat.scale_max = 0.55
	bite_particles.process_material = bite_mat
	bite_particles.emitting = false


func _create_circle_texture(size_px: int, inner_col: Color, outer_col: Color) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, inner_col)
	grad.set_color(1, outer_col)
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex
