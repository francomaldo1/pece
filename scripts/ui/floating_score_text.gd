class_name FloatingScoreText
extends Node2D

## Texto flotante sutil (+10, +25) que asciende y se desvanece donde el jugador come una presa.


func setup(world_pos: Vector2, points: int) -> void:
	position = world_pos + Vector2(randf_range(-10.0, 10.0), -14.0)
	z_index = 25

	var font_size: int = 18
	var text_col: Color = Color(0.76, 0.98, 1.0, 1.0)
	if points >= 60:
		font_size = 24
		text_col = Color(1.0, 0.72, 0.40, 1.0)
	elif points >= 25:
		font_size = 21
		text_col = Color(1.0, 0.92, 0.55, 1.0)

	var label: Label = Label.new()
	label.text = "+%d" % points
	label.position = Vector2(-48.0, -16.0)
	label.custom_minimum_size = Vector2(96.0, 32.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_col)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.08, 0.14, 0.85))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.04, 0.08, 0.55))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)

	scale = Vector2(0.65, 0.65)
	var drift_x: float = randf_range(-14.0, 14.0)
	var target_pos: Vector2 = position + Vector2(drift_x, -54.0)

	var scale_tw: Tween = create_tween()
	scale_tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale_tw.tween_property(self, "scale", Vector2(0.96, 0.96), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var move_tw: Tween = create_tween()
	move_tw.tween_property(self, "position", target_pos, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var fade_tw: Tween = create_tween()
	fade_tw.tween_interval(0.45)
	fade_tw.tween_property(self, "modulate:a", 0.0, 0.50).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fade_tw.finished

	if is_inside_tree():
		queue_free()
