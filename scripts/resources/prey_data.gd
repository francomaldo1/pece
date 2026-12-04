class_name PreyData
extends Resource

## Configuración data-driven de una especie de presa realista para el nivel.

@export var prey_id: StringName = &""
@export var prey_name: String = ""
@export var texture: Texture2D
@export var variant_textures: Array[Texture2D] = []
@export var texture_faces_left: bool = true
@export var min_player_stage: int = 1
@export var points: int = 10
@export var speed: float = 80.0
@export_enum("drift", "dart", "school") var behavior: String = "drift"
@export var visual_scale: float = 0.45
@export var target_visual_width: float = 52.0
@export var collision_radius: float = 14.0


func get_primary_texture() -> Texture2D:
	if texture != null:
		return texture
	for vt: Texture2D in variant_textures:
		if vt != null:
			return vt
	return null


func get_random_texture() -> Texture2D:
	var pool: Array[Texture2D] = []
	for vt: Texture2D in variant_textures:
		if vt != null:
			pool.append(vt)
	if pool.is_empty() and texture != null:
		pool.append(texture)
	if pool.is_empty():
		return null
	return pool[randi() % pool.size()]
