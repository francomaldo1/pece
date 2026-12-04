shader_type canvas_item;

uniform float sway_speed : hint_range(0.1, 6.0) = 1.6;
uniform float sway_strength : hint_range(0.0, 0.2) = 0.065;
uniform float sway_frequency : hint_range(1.0, 10.0) = 3.8;
uniform float vertex_sway_px : hint_range(0.0, 160.0) = 42.0;
uniform float phase_offset = 0.0;
uniform float tentacle_wave : hint_range(0.0, 1.0) = 0.0;
uniform float blur_radius : hint_range(0.0, 6.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	// Anclaje en la base (UV.y = 1.0 -> tip = 0.0) y desplazamiento orgánico progresivo en las puntas
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);
	float t = TIME * sway_speed + phase_offset;
	float bend = sin(t) * 0.78 + sin(t * 1.73 + 1.1) * 0.22;
	VERTEX.x += bend * vertex_sway_px * tip;
	VERTEX.y += abs(bend) * (vertex_sway_px * 0.14) * tip;
}

void fragment() {
	vec4 mod_color = COLOR;
	// Anclaje en la base (UV.y = 1.0) y mecido progresivo hacia las puntas
	float weight = pow(clamp(1.0 - UV.y, 0.0001, 1.0), 1.35);

	float tentacle_phase = (UV.x - 0.5) * 7.0 * tentacle_wave;
	float sway1 = sin(TIME * sway_speed + phase_offset - UV.y * sway_frequency);
	float sway2 = sin(TIME * (sway_speed * 1.65) + phase_offset * 1.3 + tentacle_phase - UV.y * (sway_frequency * 1.68)) * (0.36 + 0.18 * tentacle_wave);

	vec2 uv = UV;
	uv.x += (sway1 + sway2) * sway_strength * weight;
	uv.y += cos(TIME * (sway_speed * 0.85) + phase_offset + tentacle_phase * 0.8) * (sway_strength * (0.16 + 0.14 * tentacle_wave)) * weight;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex_col;
		if (blur_radius <= 0.05) {
			tex_col = texture(TEXTURE, uv);
		} else {
			vec2 px = TEXTURE_PIXEL_SIZE * blur_radius;
			tex_col = texture(TEXTURE, uv) * 2.0;
			tex_col += texture(TEXTURE, clamp(uv + vec2(px.x, 0.0), vec2(0.0), vec2(1.0)));
			tex_col += texture(TEXTURE, clamp(uv - vec2(px.x, 0.0), vec2(0.0), vec2(1.0)));
			tex_col += texture(TEXTURE, clamp(uv + vec2(0.0, px.y), vec2(0.0), vec2(1.0)));
			tex_col += texture(TEXTURE, clamp(uv - vec2(0.0, px.y), vec2(0.0), vec2(1.0)));
			tex_col /= 6.0;
		}
		float tip_light = mix(0.84, 1.06, weight);
		vec4 final_col = tex_col * tint_color * mod_color;
		final_col.rgb *= tip_light;
		NORMAL_MAP = texture(NORMAL_TEXTURE, uv).rgb;
		NORMAL_MAP_DEPTH = 0.85;
		COLOR = final_col;
	}
}
