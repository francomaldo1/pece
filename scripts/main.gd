class_name MainLevel
extends Node2D

const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"

@export var level_data: LevelSpeciesData
@export var arena_bounds: Rect2 = Rect2(0.0, 0.0, 2400.0, 1400.0)

@onready var player: PlayerFish = $Player
@onready var fish_spawner: FishSpawner = $FishSpawner
@onready var hud: GameHUD = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu

var _has_started_morphs: bool = false


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	player.morphed.connect(_on_player_morphed)
	player.score_changed.connect(_on_player_score_changed)
	player.dash_cooldown_changed.connect(_on_player_dash_changed)
	player.dashed.connect(_on_player_dashed)
	player.prey_eaten.connect(_on_player_prey_eaten)
	player.hidden_state_changed.connect(_on_player_hidden_state_changed)
	player.died.connect(_on_player_died)
	fish_spawner.shark_warning_triggered.connect(_on_shark_warning_triggered)
	hud.retry_requested.connect(_on_retry_requested)
	hud.main_menu_requested.connect(_on_main_menu_requested)
	pause_menu.restart_requested.connect(_on_retry_requested)
	pause_menu.main_menu_requested.connect(_on_main_menu_requested)

	player.initialize(level_data, arena_bounds)
	fish_spawner.initialize(player, level_data, arena_bounds)
	_has_started_morphs = true

	AudioManager.set_hidden_muffled(false)
	AudioManager.set_pause_muffled(false)
	AudioManager.play_music("reef_theme")
	AudioManager.play_ambience("underwater_loop")


func _on_player_morphed(new_morph: FishMorphData) -> void:
	var max_stage: int = level_data.all_morphs.size() if (level_data != null and not level_data.all_morphs.is_empty()) else 10
	var prey_list: Array[PreyData] = level_data.prey_species if level_data != null else []
	hud.update_morph(new_morph, max_stage, prey_list, _has_started_morphs)
	if _has_started_morphs and new_morph != null and new_morph.stage > 1:
		AudioManager.play_sfx("evolve")


func _on_player_score_changed(total_score: int, next_threshold: int, stage: int, max_stage: int) -> void:
	var thresholds: Array[int] = level_data.evolution_thresholds if level_data != null else []
	hud.update_progress(total_score, next_threshold, stage, max_stage, thresholds)


func _on_player_dash_changed(ready_ratio: float) -> void:
	hud.update_dash(ready_ratio)


func _on_player_dashed() -> void:
	AudioManager.play_sfx("dash", true)


func _on_player_prey_eaten(world_pos: Vector2, points: int, _prey_name: String) -> void:
	var popup: FloatingScoreText = FloatingScoreText.new()
	add_child(popup)
	popup.setup(world_pos, points)
	AudioManager.play_sfx("eat", true)


func _on_shark_warning_triggered(from_left: bool, warning_duration: float, shark_texture: Texture2D) -> void:
	hud.show_shark_warning(from_left, warning_duration, shark_texture)
	AudioManager.play_sfx("shark_alert")


func _on_player_hidden_state_changed(is_hidden: bool) -> void:
	hud.set_hidden_state(is_hidden)
	AudioManager.set_hidden_muffled(is_hidden)
	if _has_started_morphs:
		AudioManager.play_sfx("hide", true)


func _on_player_died(killer_name: String) -> void:
	pause_menu.set_paused(false)
	pause_menu.can_pause = false
	AudioManager.set_hidden_muffled(false)
	AudioManager.play_sfx("game_over")
	hud.show_game_over(killer_name)


func _on_retry_requested() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _on_main_menu_requested() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.set_pause_muffled(false)
	AudioManager.set_hidden_muffled(false)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
