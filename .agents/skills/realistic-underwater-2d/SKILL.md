---
name: realistic-underwater-2d
description: Guías visuales, shaders 2D y sensación de nado realista para peces fotorrealistas en Godot 4. Usar al crear shaders (.gdshader), movimiento de peces, efectos de agua, luces o transiciones de morfo.
---

# Estética Realista Submarina 2D (Godot 4)

## Reglas de Shaders (`shader_type canvas_item;`)
- **Nado orgánico (`swim_wobble.gdshader`):** Aplicar una deformación sinusoidal suave sobre los UV del sprite. La amplitud debe ser casi `0.0` en la cabeza del pez y aumentar progresivamente hacia la cola (usando `UV.x` o `1.0 - UV.x` según la orientación del sprite). Exponer `uniform float swim_speed` y `uniform float swim_amplitude` para acelerarlos dinámicamente cuando el pez nada rápido o hace dash.
- **Transición de morfo (`morph_transition.gdshader`):** Al cambiar de morfo, usar un shader con una textura secundaria (`next_texture`) y ruido orgánico (`FastNoiseLite`) para hacer una transición fluida de manchas/colores durante `0.4`–`0.6` segundos en lugar de un cambio seco de sprite.

## Movimiento y Game Feel
- El nado debe tener **inercia suave** (aceleración y frenado con `lerp` o `move_toward`), nunca paradas instantáneas.
- Rotar levemente el sprite hacia el vector de dirección vertical (`clamp` entre `-25°` y `+25°`) para que parezca que sube y baja de verdad.
- Al girar de izquierda a derecha, hacer una transición rápida de `scale.x` (efecto giro en ~`0.12s`) en lugar de un `flip_h` seco.

## Integración con el entorno
- Usar `Parallax2D` (nodo de Godot 4.3+) con al menos 3 capas: fondo profundo desenfocado, arrecife medio y primer plano con siluetas sutiles.
- Agregar un `CanvasModulate` muy leve o tinte ambiental para que las fotos reales se integren al color del agua y no parezcan recortes de estudio.
- Usar `GPUParticles2D` discretas para burbujas en el dash y partículas de agua/escamas al morder.
