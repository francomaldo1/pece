shader_type canvas_item;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2d(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise2d(p);
		p = p * 2.04 + vec2(11.3, 7.1);
		amp *= 0.5;
	}
	return v;
}

float caustics(vec2 p, float t) {
	vec2 q = p + vec2(sin(p.y * 1.4 + t * 0.75) * 0.32, cos(p.x * 1.3 - t * 0.65) * 0.32);
	float w1 = abs(sin(q.x * 2.4 + sin(q.y * 2.1 + t * 0.8)));
	float w2 = abs(cos(q.y * 2.6 + cos(q.x * 1.9 - t * 0.7)));
	float net = 1.0 - min(w1, w2);
	return pow(clamp(net, 0.0, 1.0), 4.5);
}

void fragment() {
	float x = UV.x;
	float y = UV.y;

	// Relieve arenoso con montículos pronunciados hacia los extremos/zonas medias y depresiones suaves
	float mound_l = exp(-pow((x - 0.11) / 0.11, 2.0)) * 0.088;
	float mound_m1 = exp(-pow((x - 0.39) / 0.08, 2.0)) * 0.056;
	float mound_m2 = exp(-pow((x - 0.66) / 0.08, 2.0)) * 0.052;
	float mound_r = exp(-pow((x - 0.89) / 0.12, 2.0)) * 0.098;
	float base_dune = 0.868 + 0.020 * sin(x * 8.5 + 0.4) + 0.012 * cos(x * 17.5 - 1.1) + 0.005 * sin(x * 33.0);
	float sand_y = base_dune - mound_l - mound_m1 - mound_m2 - mound_r;

	float aa = 0.005;
	float sand_mask = smoothstep(sand_y - aa, sand_y + aa, y);

	if (sand_mask <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float dune_ripples = sin(x * 74.0 + y * 26.0 + fbm2d(vec2(x * 18.0, y * 12.0)) * 3.5) * 0.5 + 0.5;
		float sand_grain = noise2d(vec2(x * 180.0, y * 110.0));
		float sand_depth = clamp((y - sand_y) / max(1.0 - sand_y, 0.08), 0.0, 1.0);

		vec3 sand_top = vec3(0.115, 0.222, 0.268);
		vec3 sand_bot = vec3(0.036, 0.092, 0.138);
		vec3 sand_col = mix(sand_top, sand_bot, sand_depth);
		sand_col *= mix(0.89, 1.09, dune_ripples * 0.6 + sand_grain * 0.4);

		// Cáusticas submarinas animadas sobre montículos y depresiones de arena
		float c_val = caustics(vec2(x * 11.5, y * 7.0), TIME);
		float sand_lit = smoothstep(0.10, 0.0, y - sand_y);
		sand_col += vec3(0.16, 0.38, 0.44) * c_val * sand_lit * 0.72;

		COLOR = vec4(sand_col, sand_mask);
	}
}
