shader_type canvas_item;

uniform vec4 surface_tint : source_color = vec4(0.46, 0.86, 0.96, 1.0);
uniform vec4 sky_color : source_color = vec4(0.76, 0.96, 1.0, 1.0);
uniform vec4 crest_color : source_color = vec4(0.90, 0.99, 1.0, 1.0);
uniform float wave_speed : hint_range(0.1, 4.0) = 1.1;
uniform float intensity : hint_range(0.0, 2.0) = 0.88;

void fragment() {
	float t = TIME * wave_speed;
	float wave_y = 0.34
		+ sin(UV.x * 20.0 + t * 1.1) * 0.024
		+ sin(UV.x * 41.0 - t * 1.45 + 1.2) * 0.013
		+ cos(UV.x * 67.0 + t * 0.85 + 2.4) * 0.007;

	// Zona sobre la onda: cielo visto desde abajo luminoso y continuo sin agua oscura arriba
	float above_mask = smoothstep(wave_y + 0.018, wave_y - 0.018, UV.y);
	float sky_grad = clamp(1.0 - (UV.y / max(wave_y, 0.01)), 0.0, 1.0);
	float sun_shimmer = pow(sin(UV.x * 26.0 - t * 1.5) * 0.5 + 0.5, 2.0) * 0.08;
	vec3 sky_col = mix(surface_tint.rgb, sky_color.rgb, smoothstep(0.0, 0.85, sky_grad)) + vec3(sun_shimmer);
	float sky_alpha = above_mask * mix(0.94, 1.0, smoothstep(0.0, 0.6, sky_grad));

	// Brillo suavizado sobre la línea de oleaje (sin franja blanca dura)
	float dist_crest = abs(UV.y - wave_y);
	float sparkle = 0.65 + 0.35 * pow(sin(UV.x * 38.0 - t * 2.1) * 0.5 + 0.5, 1.8);
	float crest_band = exp(-pow(dist_crest * 26.0, 2.0)) * sparkle * 0.36;

	// Bruma luminosa sutil bajo la onda que se desvanece suavemente hacia el agua profunda
	float wave_y2 = wave_y + 0.075 + sin(UV.x * 31.0 + t * 1.6 + 0.9) * 0.011;
	float sub_ripple = exp(-pow(abs(UV.y - wave_y2) * 20.0, 2.0)) * 0.14;
	float mist_below = smoothstep(wave_y - 0.01, wave_y + 0.04, UV.y) * smoothstep(0.96, wave_y + 0.02, UV.y) * 0.26;

	vec3 under_col = surface_tint.rgb * (mist_below + sub_ripple) + crest_color.rgb * crest_band;
	float under_alpha = clamp((mist_below + sub_ripple + crest_band) * intensity, 0.0, 0.85);

	vec3 final_col = mix(under_col, sky_col, above_mask) + crest_color.rgb * crest_band * 0.55;
	float final_alpha = max(sky_alpha, under_alpha);

	COLOR = vec4(clamp(final_col, vec3(0.0), vec3(1.0)), clamp(final_alpha, 0.0, 1.0));
}
