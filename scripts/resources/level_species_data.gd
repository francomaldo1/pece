class_name LevelSpeciesData
extends Resource

## Configuración data-driven de una especie, sus morfos, presas y depredadores en un nivel.

@export var species_name: String = ""
@export var starting_morph: FishMorphData
@export var all_morphs: Array[FishMorphData] = []
@export var evolution_thresholds: Array[int] = []
@export var prey_species: Array[PreyData] = []
@export var predator_species: Array[PredatorData] = []
