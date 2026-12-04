class_name FishSpawner
extends Node2D

signal shark_warning_triggered(from_left: bool, warning_duration: float, shark_texture: Texture2D)

@export var prey_scene: PackedScene
@export var predator_scene: PackedScene
@export var level_data: LevelSpeciesData
@export var max_prey: int = 28
@export var max_predators: int = 9
@export var prey_spawn_interval: float = 0.65
@export var predator_spawn_interval: float = 2.2
@export var arena_bounds: Rect2 = Rect2(0.0, 0.0, 2400.0, 1400.0)

@export_group("Predator Events")
@export var shark_event_interval_min: float = 22.0
@export var shark_event_interval_max: float = 34.0
@export var shark_warning_duration: float = 1.5
@export var max_napoleon_active: int = 1

var _target_player: PlayerFish
var _prey_timer: float = 0.0
var _predator_timer: float = 0.0
var _shark_cooldown_timer: float = 14.0
var _shark_warning_active: bool = false
var _shark_warning_timer: float = 0.0
var _shark_pending_from_left: bool = true
var _shark_pending_y: float = 420.0
var _prey_container: Node2D
var _predator_container: Node2D


func _ready() -> void:
	_ensure_containers()


func _ensure_containers() -> void:
	if _prey_container == null or not is_instance_valid(_prey_container):
		_prey_container = Node2D.new()
		_prey_container.name = "PreyContainer"
		add_child(_prey_container)

	if _predator_container == null or not is_instance_valid(_predator_container):
		_predator_container = Node2D.new()
		_predator_container.name = "PredatorContainer"
		add_child(_predator_container)


func initialize(player_ref: PlayerFish, data: LevelSpeciesData, bounds: Rect2) -> void:
	_ensure_containers()
	_target_player = player_ref
	level_data = data
	arena_bounds = bounds
	_prey_timer = 0.0
	_predator_timer = 0.0
	_shark_warning_active = false
	_shark_warning_timer = 0.0
	_shark_cooldown_timer = randf_range(shark_event_interval_min * 0.55, shark_event_interval_max * 0.75)
	set_process(true)
	_populate_initial_ecosystem()


func _process(delta: float) -> void:
	if _target_player == null or not is_instance_valid(_target_player) or not _target_player.is_alive:
		return
	if level_data == null:
		return

	_prey_timer += delta
	if _prey_timer >= prey_spawn_interval:
		_prey_timer = 0.0
		if _prey_container.get_child_count() < max_prey:
			_spawn_prey_group(false)

	_predator_timer += delta
	if _predator_timer >= predator_spawn_interval:
		_predator_timer = 0.0
		var player_stage: int = _target_player.current_stage if _target_player != null else 1
		var effective_max_predators: int = mini(max_predators + 1, 6 + int(floorf(float(player_stage) * 0.5)))
		if _predator_container.get_child_count() < effective_max_predators:
			_spawn_single_predator(false)

	_update_shark_event(delta)


func _populate_initial_ecosystem() -> void:
	for _i: int in range(12):
		if _prey_container.get_child_count() >= max_prey:
			break
		_spawn_prey_group(true)

	for i: int in range(mini(5, max_predators)):
		_spawn_single_predator(true, i)


func _spawn_prey_group(inside_arena: bool) -> void:
	if prey_scene == null or level_data == null or level_data.prey_species.is_empty():
		return

	var chosen: PreyData = _pick_prey_data()
	if chosen == null:
		return

	var spawn_info: Dictionary = _compute_prey_spawn(inside_arena)
	var base_pos: Vector2 = spawn_info["pos"] as Vector2
	var dir_x: float = float(spawn_info["dir_x"])
	var group_count: int = randi_range(3, 4) if chosen.behavior == "school" else 1

	for i: int in range(group_count):
		if _prey_container.get_child_count() >= max_prey:
			break
		var offset: Vector2 = Vector2.ZERO if i == 0 else Vector2(randf_range(-56.0, 56.0), randf_range(-40.0, 40.0))
		var pos: Vector2 = base_pos + offset
		pos.y = clampf(pos.y, arena_bounds.position.y + 60.0, arena_bounds.end.y - 60.0)

		var prey: PreyFish = prey_scene.instantiate() as PreyFish
		_prey_container.add_child(prey)
		prey.global_position = pos
		prey.reset_physics_interpolation()
		prey.setup(chosen, dir_x, _target_player, arena_bounds, float(i) * 0.7)


func _spawn_single_predator(inside_arena: bool, force_index: int = -1) -> void:
	if predator_scene == null or level_data == null or level_data.predator_species.is_empty():
		return

	var pred_data: PredatorData = _pick_predator_data(force_index)
	if pred_data == null:
		return

	var min_y: float = arena_bounds.position.y + arena_bounds.size.y * pred_data.min_depth_ratio
	var max_y: float = arena_bounds.position.y + arena_bounds.size.y * pred_data.max_depth_ratio
	var spawn_y: float = randf_range(min_y, max_y)
	var spawn_x: float = 0.0
	var dir_x: float = -1.0

	if inside_arena:
		spawn_x = randf_range(arena_bounds.position.x + 150.0, arena_bounds.end.x - 150.0)
		if _target_player != null and Vector2(spawn_x, spawn_y).distance_to(_target_player.global_position) < 460.0:
			spawn_x = arena_bounds.position.x + 180.0 if _target_player.global_position.x > arena_bounds.get_center().x else arena_bounds.end.x - 180.0
		dir_x = -1.0 if randf() < 0.5 else 1.0
	else:
		var from_left: bool = randf() < 0.5
		var center_x: float = _target_player.global_position.x if _target_player != null else arena_bounds.get_center().x
		spawn_x = (center_x - 820.0) if from_left else (center_x + 820.0)
		spawn_x = clampf(spawn_x, arena_bounds.position.x + 90.0, arena_bounds.end.x - 90.0)
		if _target_player != null and absf(spawn_x - _target_player.global_position.x) < 520.0:
			spawn_x = arena_bounds.end.x - 140.0 if _target_player.global_position.x < arena_bounds.get_center().x else arena_bounds.position.x + 140.0
		dir_x = 1.0 if spawn_x < (_target_player.global_position.x if _target_player != null else arena_bounds.get_center().x) else -1.0

	var predator: PredatorFish = predator_scene.instantiate() as PredatorFish
	_predator_container.add_child(predator)
	predator.global_position = Vector2(spawn_x, spawn_y)
	predator.reset_physics_interpolation()
	predator.setup(pred_data, dir_x, spawn_y, _target_player, arena_bounds)


func _pick_prey_data() -> PreyData:
	var player_stage: int = _target_player.current_stage if _target_player != null else 1
	var unlocked: Array[PreyData] = []
	var next_locked: PreyData = null
	var min_locked_stage: int = 999

	for p: PreyData in level_data.prey_species:
		if p == null:
			continue
		if p.min_player_stage <= player_stage:
			unlocked.append(p)
		elif p.min_player_stage < min_locked_stage:
			min_locked_stage = p.min_player_stage
			next_locked = p

	if unlocked.is_empty():
		return level_data.prey_species[0]

	if next_locked != null and randf() < 0.20:
		return next_locked

	# Ponderar ligeramente presas recién desbloqueadas manteniendo variedad de presas base
	var total_weight: float = 0.0
	var weights: Array[float] = []
	for p: PreyData in unlocked:
		var w: float = 1.0 + float(p.min_player_stage) * 0.35
		weights.append(w)
		total_weight += w

	var roll: float = randf() * total_weight
	var acc: float = 0.0
	for i: int in range(unlocked.size()):
		acc += weights[i]
		if roll <= acc:
			return unlocked[i]

	return unlocked[unlocked.size() - 1]


func _pick_predator_data(force_index: int = -1) -> PredatorData:
	var list: Array[PredatorData] = level_data.predator_species
	if list.is_empty():
		return null

	var player_stage: int = _target_player.current_stage if _target_player != null else 1
	var counts: Dictionary = {}
	for pd: PredatorData in list:
		if pd != null:
			counts[pd.predator_id] = 0
	for child: Node in _predator_container.get_children():
		if child is PredatorFish:
			var pf: PredatorFish = child as PredatorFish
			if pf.predator_data != null and counts.has(pf.predator_data.predator_id):
				counts[pf.predator_data.predator_id] = int(counts[pf.predator_data.predator_id]) + 1

	var shark_busy: bool = _shark_warning_active or _has_active_shark()
	var eligible: Array[PredatorData] = []
	for pd: PredatorData in list:
		if pd == null or pd.is_event_predator:
			continue
		if pd.min_player_stage > player_stage:
			continue
		if pd.behavior == "napoleon_cruise":
			if int(counts.get(pd.predator_id, 0)) >= max_napoleon_active:
				continue
			if shark_busy:
				continue
		eligible.append(pd)

	if eligible.is_empty():
		return null

	if force_index >= 0:
		return eligible[force_index % eligible.size()]

	var least_data: PredatorData = eligible[0]
	var least_count: int = 999
	for pd: PredatorData in eligible:
		var c: int = int(counts.get(pd.predator_id, 0))
		if c < least_count:
			least_count = c
			least_data = pd
	return least_data


func _find_shark_data() -> PredatorData:
	if level_data == null:
		return null
	for pd: PredatorData in level_data.predator_species:
		if pd != null and pd.is_event_predator and pd.behavior == "shark_pass":
			return pd
	return null


func _has_active_shark() -> bool:
	if _predator_container == null:
		return false
	for child: Node in _predator_container.get_children():
		if child is PredatorFish:
			var pf: PredatorFish = child as PredatorFish
			if pf.predator_data != null and pf.predator_data.behavior == "shark_pass":
				return true
	return false


func _update_shark_event(delta: float) -> void:
	var shark_data: PredatorData = _find_shark_data()
	if shark_data == null or predator_scene == null:
		return

	if _shark_warning_active:
		_shark_warning_timer -= delta
		if _shark_warning_timer <= 0.0:
			_shark_warning_active = false
			_spawn_shark_event_fish(shark_data)
			_shark_cooldown_timer = randf_range(shark_event_interval_min, shark_event_interval_max)
		return

	var player_stage: int = _target_player.current_stage if _target_player != null else 1
	if player_stage < shark_data.min_player_stage:
		return
	if _has_active_shark():
		return

	_shark_cooldown_timer -= delta
	if _shark_cooldown_timer <= 0.0:
		_shark_pending_from_left = randf() < 0.5
		var min_y: float = arena_bounds.position.y + arena_bounds.size.y * shark_data.min_depth_ratio
		var max_y: float = arena_bounds.position.y + arena_bounds.size.y * shark_data.max_depth_ratio
		if _target_player != null and is_instance_valid(_target_player):
			_shark_pending_y = clampf(_target_player.global_position.y + randf_range(-160.0, 160.0), min_y, max_y)
		else:
			_shark_pending_y = randf_range(min_y, max_y)

		_shark_warning_active = true
		_shark_warning_timer = shark_warning_duration
		var shark_tex: Texture2D = ProceduralMarineTextures.get_predator_texture(shark_data)
		shark_warning_triggered.emit(_shark_pending_from_left, shark_warning_duration, shark_tex)


func _spawn_shark_event_fish(shark_data: PredatorData) -> void:
	var view_w: float = get_viewport_rect().size.x if get_viewport() != null else 1280.0
	if view_w <= 1.0:
		view_w = 1280.0
	var player_x: float = _target_player.global_position.x if (_target_player != null and is_instance_valid(_target_player)) else arena_bounds.get_center().x
	var max_left: float = maxf(arena_bounds.position.x, arena_bounds.end.x - view_w)
	var visible_left: float = clampf(player_x - view_w * 0.5, arena_bounds.position.x, max_left)
	var spawn_x: float = (visible_left - 250.0) if _shark_pending_from_left else (visible_left + view_w + 250.0)
	var dir_x: float = 1.0 if _shark_pending_from_left else -1.0

	var shark: PredatorFish = predator_scene.instantiate() as PredatorFish
	_predator_container.add_child(shark)
	shark.global_position = Vector2(spawn_x, _shark_pending_y)
	shark.reset_physics_interpolation()
	shark.setup(shark_data, dir_x, _shark_pending_y, _target_player, arena_bounds)


func _compute_prey_spawn(inside_arena: bool) -> Dictionary:
	var spawn_y: float = randf_range(arena_bounds.position.y + 70.0, arena_bounds.end.y - 70.0)
	if inside_arena:
		var pos_x: float = randf_range(arena_bounds.position.x + 80.0, arena_bounds.end.x - 80.0)
		var dir_x: float = -1.0 if randf() < 0.5 else 1.0
		return {"pos": Vector2(pos_x, spawn_y), "dir_x": dir_x}

	var from_left: bool = randf() < 0.5
	var center_x: float = _target_player.global_position.x if _target_player != null else arena_bounds.get_center().x
	var edge_x: float = (center_x - 760.0) if from_left else (center_x + 760.0)
	edge_x = clampf(edge_x, arena_bounds.position.x - 90.0, arena_bounds.end.x + 90.0)
	var move_dir: float = 1.0 if from_left else -1.0
	return {"pos": Vector2(edge_x, spawn_y), "dir_x": move_dir}
