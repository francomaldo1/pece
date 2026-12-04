---
name: godot4-arquitectura
description: Reglas estrictas de arquitectura y estilo para desarrollar en Godot 4 con GDScript. Usar siempre que se creen, editen o refactoricen scripts (.gd), escenas (.tscn) o recursos (.tres).
---

# Reglas de Godot 4 y GDScript

## Tipado y sintaxis obligatoria
- Usar **tipado estático estricto** en todas las variables, parámetros y valores de retorno (ej. `var speed: float = 200.0`, `func eat(size: int) -> void:`).
- Usar únicamente sintaxis de **Godot 4.x**. Prohibido usar sintaxis de Godot 3:
  - Usar `@export` y `@onready` (nunca `export` ni `onready`).
  - Usar `await` (nunca `yield`).
  - Usar `CharacterBody2D` / `CharacterBody3D` y `move_and_slide()` sin argumentos (asignando `velocity` antes).
  - Conectar señales con `mi_senal.connect(_on_callback)` (nunca con strings).
  - Usar `super()` en lugar de `.metodo()`.

## Comunicación y desacople
- **Señales hacia arriba, llamadas hacia abajo:** Un nodo hijo nunca llama métodos directos de su padre ni usa `get_parent().algo()`; emite una señal.
- Usar `Resource` personalizados (`class_name`) para datos configurables (ej. especies de peces, stats) en lugar de hardcodear diccionarios gigantes dentro de los scripts.

## Estructura de carpetas
- `res://scenes/` — Escenas `.tscn` agrupadas por entidad o nivel.
- `res://scripts/` — Scripts `.gd` (o junto a su escena si son exclusivos de esa entidad).
- `res://resources/` — Archivos `.tres` y definiciones de `Resource` (datos).
- `res://assets/` — Sprites, audio, shaders y fuentes.

## Antes de entregar código
- Verificar que todos los nodos referenciados con `$` o `@onready` existan en la escena o indicar explícitamente qué nodos agregar al árbol.
