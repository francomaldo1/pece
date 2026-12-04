shader_type canvas_item;

uniform float surface_y = 28.0;
uniform float fade_band = 18.0;

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 mod_color = COLOR;
	vec4 tex = texture(TEXTURE, UV);

	float u_x = (v_world_pos.x + 40.0) / 2480.0;
	float t = TIME * 1.1;
	float wave_off = (sin(u_x * 20.0 + t * 1.1) * 0.024 + sin(u_x * 41.0 - t * 1.45 + 1.2) * 0.013) * 152.0;
	float clip_alpha = smoothstep(surface_y + wave_off, surface_y + wave_off + fade_band, v_world_pos.y);

	COLOR = vec4(tex.rgb * mod_color.rgb, tex.a * mod_color.a * clip_alpha);
}
