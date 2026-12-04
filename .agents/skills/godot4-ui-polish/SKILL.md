---
name: godot4-ui-polish
description: Diseña y pule interfaces de usuario (menús, HUD, ajustes, pausa, selectores) en Godot 4 con estética submarina indie pulida y sin bugs de input.
---

# Godot 4 UI Polish — Estética Submarina

Aplicar estas reglas cada vez que se cree o modifique cualquier escena de UI (`Control`, menús, popups, HUD, pantallas de fin de nivel).

## 1. Layout y Composición
- **Prohibido cajas grises centradas:** Nunca encerrar un menú principal en un `PanelContainer` opaco centrado que tape el fondo.
- **Menús principales asimétricos:** Alinear título y botones en el tercio izquierdo con margen generoso (`64px–80px`) sobre un degradado horizontal oscuro-a-transparente, dejando el resto de la pantalla libre para el fondo marino vivo.
- **Respiración visual:** Usar `MarginContainer` y separaciones amplias (`separation >= 12` entre botones, `24+` entre secciones).

## 2. Paleta y Estilo Visual
- **Fondo abisal / degradados:** `#04121f` (alpha `0.75–0.85`).
- **Paneles tipo cristal (Ajustes, Pausa, Tarjetas):** `#071c2e` (alpha `0.82`), bordes redondeados (`corner_radius = 12`) y borde de `1–2px` en `#38bdf8` con baja opacidad (`0.35–0.55`).
- **Acento principal (botón primario / hover):** `#38bdf8` / `#22d3ee`.
- **Texto:** Blanco limpio `#f0f9ff` para títulos y botones; celeste suave `#94d2eb` para subtítulos y descripciones.
- **Zero estilos default:** Nunca dejar botones, sliders o paneles con el tema gris por defecto de Godot. Siempre asignar `StyleBoxFlat` personalizados para `normal`, `hover`, `pressed`, `focus` y `disabled` (idealmente centralizados en un `Theme` en `res://assets/themes/`).

## 3. Tipografía y Jerarquía
- Usar la fuente custom del proyecto si existe en `res://assets/fonts/`.
- Títulos grandes (`56px–72px`) con sombra suave (`font_shadow_color` oscura y `shadow_offset = Vector2(0, 3)`).
- Botones con `content_margin_left/right` generoso (`24px+`) y `content_margin_top/bottom` (`12px+`).

## 4. Micro-interacciones (Juice)
- Todo botón interactivo debe responder con `Tween` suave (`TRANS_CUBIC`, `EASE_OUT`, `0.12s–0.18s`) en `mouse_entered` / `mouse_exited` (desplazamiento lateral sutil de `+8px` a `+12px` o leve brillo en el borde).
- Las transiciones entre pantallas/paneles deben usar un `fade` suave (`modulate:a`) en lugar de aparecer de golpe.

## 5. Reglas Obligatorias Anti-Bugs de Input
- **Nunca bloquear clics:** Todo nodo decorativo, fondo, degradado (`TextureRect`), partícula, `god rays` o `ColorRect` de transición/fade DEBE tener `mouse_filter = Control.MOUSE_FILTER_IGNORE` (especialmente cuando está transparente o inactivo).
- **Orden en el árbol:** Los controles interactivos siempre van después (más abajo en el Scene Tree) que cualquier capa de fondo o efecto visual.
- **Conexiones verificadas:** Al refactorizar una escena de UI, comprobar que todos los `@onready` y señales (`pressed`, `toggled`, `value_changed`) coincidan con los nombres y rutas actuales de los nodos.