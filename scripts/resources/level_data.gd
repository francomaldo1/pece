class_name LevelData
extends Resource

## Configuración escalable de un nivel jugable o próximo para el selector de Modo Historia.

@export var id: StringName = &""
@export var level_number: int = 1
@export var title: String = ""
@export_multiline var description: String = ""
@export_file("*.tscn") var scene_path: String = ""
@export var unlocked: bool = false
@export var preview_texture: Texture2D
@export var accent_color: Color = Color(0.36, 0.86, 0.94, 1.0)

@export_group("Mapa y Características")
@export var depth_range: String = ""
@export var playable_species: String = ""
@export var biome_trait: String = ""
@export var predators: PackedStringArray = PackedStringArray()
@export_range(1, 3, 1) var difficulty: int = 1
@export var map_anchor: Vector2 = Vector2(0.5, 0.5)
