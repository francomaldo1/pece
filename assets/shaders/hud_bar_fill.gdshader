shader_type canvas_item;

uniform vec4 color_start : source_color = vec4(0.08, 0.78, 0.90, 1.0);
uniform vec4 color_mid : source_color = vec4(0.28, 0.92, 0.78, 1.0);
uniform vec4 color_end : source_color = vec4(1.0, 0.66, 0.30, 1.0);
uniform float fill_ratio : hint_range(0.0, 1.0) = 0.5;
uniform float pulse_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float flash_boost : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float t = clamp(UV.x * max(fill_ratio, 0.01), 0.0, 1.0);
	vec3 grad_col;
	if (t < 0.55) {
		grad_col = mix(color_start.rgb, color_mid.rgb, t / 0.55);
	} else {
		grad_col = mix(color_mid.rgb, color_end.rgb, (t - 0.55) / 0.45);
	}

	// Brillo superior tipo vidrio líquido
	float top_gloss = smoothstep(0.55, 0.0, UV.y) * 0.24;
	// Onda luminosa suave recorriendo la barra
	float flow_wave = (sin(UV.x * 7.5 - TIME * 3.0) * 0.5 + 0.5) * 0.12;
	// Resplandor en el extremo derecho del llenado
	float tip_glow = smoothstep(0.88, 1.0, UV.x) * 0.20 * step(0.015, fill_ratio);

	float boost = top_gloss + flow_wave + tip_glow + pulse_intensity * 0.28 + flash_boost * 0.55;
	vec3 col = clamp(grad_col + vec3(boost * 0.65, boost * 0.85, boost), vec3(0.0), vec3(1.0));

	COLOR = vec4(col, COLOR.a);
}
