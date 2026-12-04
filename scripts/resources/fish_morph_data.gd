class_name FishMorphData
extends Resource

## Datos configurables de un morfo real de pez para la progresión evolutiva.

@export var morph_id: StringName = &""
@export var display_name: String = ""
@export var texture: Texture2D
@export_file("*.glb") var model_3d_path: String = "res://assets/models/clownfish_07.glb"
@export var stage: int = 1
@export var scale_multiplier: float = 1.0
@export var speed_multiplier: float = 1.0
@export var dash_multiplier: float = 1.0
@export var diet_affinity: StringName = &"classic"
@export_range(0, 3) var rarity: int = 0
@export var next_morphs: Array[FishMorphData] = []
