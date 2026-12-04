class_name PredatorData
extends Resource

## Configuración data-driven de un depredador realista de arrecife.

@export var predator_id: StringName = &""
@export var display_name: String = ""
@export var texture: Texture2D
@export var variant_textures: Array[Texture2D] = []
@export var texture_faces_left: bool = true
@export var visual_scale: float = 0.34
@export var collision_radius: float = 44.0
@export var patrol_speed: float = 70.0
@export var lunge_speed: float = 350.0
@export var detection_radius: float = 340.0
@export var telegraph_duration: float = 0.55
@export var lunge_duration: float = 0.45
@export var lunge_cooldown: float = 2.8
@export_range(0.05, 0.95, 0.01) var min_depth_ratio: float = 0.25
@export_range(0.05, 0.95, 0.01) var max_depth_ratio: float = 0.72
@export_enum("lionfish_patrol", "grouper_ambush", "napoleon_cruise", "shark_pass") var behavior: String = "lionfish_patrol"
@export var swim_amplitude: float = 0.022
@export var swim_speed: float = 4.2
@export var swim_frequency: float = 5.8
@export_range(0.15, 0.80, 0.01) var turn_duration: float = 0.40
@export_range(1, 10, 1) var min_player_stage: int = 1
@export var is_event_predator: bool = false

@export_group("Hitbox")
@export var use_capsule_hitbox: bool = false
@export var hitbox_radius: float = 38.0
@export var hitbox_length: float = 160.0
@export var hitbox_offset: Vector2 = Vector2.ZERO

@export_group("3D Model & Swim")
@export var use_3d_model: bool = true
@export_file("*.glb") var model_3d_path: String = ""
@export var variant_model_3d_paths: Array[String] = []
@export_enum("PNG_ONLY:0", "GLB_BAKED:1", "HYBRID:2") var texture_mode_3d: int = 2
@export var target_visual_width_3d: float = 0.0
@export var viewport_size_3d: Vector2i = Vector2i(512, 512)
@export_range(0.02, 0.45, 0.005) var swim_amplitude_3d: float = 0.14
@export_range(1.0, 12.0, 0.1) var swim_frequency_3d: float = 4.6
@export_range(0.005, 0.08, 0.002) var fin_amplitude_3d: float = 0.022
@export_range(0.10, 0.60, 0.02) var turn_bend_3d: float = 0.32
@export_range(0.05, 1.0, 0.01) var skin_roughness_3d: float = 0.85
@export var png_uv_scale_3d: Vector2 = Vector2.ONE
@export var png_uv_offset_3d: Vector2 = Vector2.ZERO
