---
name: fish-morph-factory
description: Arquitectura data-driven para especies, morfos reales y árbol de evolución en un juego estilo Feeding Frenzy por niveles. Usar al crear o modificar peces, progresión de morfos, dietas o datos de niveles.
---

# Fábrica de Morfos y Especies (Data-Driven)

## Regla principal
- Nunca hardcodear listas de morfos, stats ni rutas de texturas dentro de `player.gd` o `spawner.gd`.
- Todo morfo y nivel debe definirse como `Resource` (`.tres`) usando `class_name`.

## Recursos obligatorios
1. **`FishMorphData` (`res://scripts/resources/fish_morph_data.gd`):**
   - `morph_id: StringName`
   - `display_name: String`
   - `texture: Texture2D`
   - `stage: int` (etapa de evolución dentro del nivel, ej. 1 a 4)
   - `scale_multiplier: float`
   - `speed_multiplier: float`
   - `dash_multiplier: float`
   - `diet_affinity: StringName` (ej. `&"classic"`, `&"dark"`, `&"bright"`, `&"rare"`)
   - `rarity: int` (0 = Común, 1 = Poco común, 2 = Raro, 3 = Legendario)
   - `next_morphs: Array[FishMorphData]` (posibles evoluciones según dieta)

2. **`LevelSpeciesData` (`res://scripts/resources/level_species_data.gd`):**
   - `species_name: String` (ej. "Pez Payaso")
   - `starting_morph: FishMorphData`
   - `all_morphs: Array[FishMorphData]`
   - `evolution_thresholds: Array[int]` (puntos de comida necesarios para cada salto)

## Organización de archivos
- Guardar cada especie en su propia subcarpeta: `res://resources/morphs/<especie>/` (ej. `clownfish_classic.tres`, `clownfish_black_ice.tres`).
- Las texturas recortadas (PNG transparentes) van en `res://assets/fish/<especie>/`.

## Lógica de evolución
- El jugador acumula puntos por `diet_affinity` de las presas que come.
- Al alcanzar el umbral de `evolution_thresholds`, se elige el siguiente morfo de `next_morphs` cuya `diet_affinity` coincida con la dominante (o uno por defecto si hay empate), y se emite la señal `morphed(new_morph: FishMorphData)` para actualizar sprite, escala, stats y bestiario.
