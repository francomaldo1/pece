shader_type canvas_item;
render_mode blend_add;

uniform float ray_intensity : hint_range(0.0, 1.0) = 0.24;
uniform float ray_speed : hint_range(0.0, 2.0) = 0.22;
uniform float ray_angle : hint_range(-1.2, 1.2) = 0.28;
uniform float ray_spread : hint_range(0.0, 1.5) = 0.42;
uniform vec4 ray_color : source_color = vec4(0.42, 0.84, 0.88, 1.0);
uniform float fade_depth : hint_range(0.2, 1.2) = 0.82;
uniform float phase_offset : hint_range(0.0, 10.0) = 0.0;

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
		p = p * 2.03 + vec2(13.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	float depth = clamp(UV.y, 0.0, 1.0);
	float t = TIME * ray_speed + phase_offset;

	// Apertura suave en abanico desde arriba + inclinación diagonal
	float fan_denom = 1.0 + depth * ray_spread * 1.45;
	float slanted_x = (UV.x - 0.5) / fan_denom - depth * ray_angle;

	// Refracción orgánica de las olas que distorsiona y divide los haces con suavidad
	float warp = (fbm2d(vec2(slanted_x * 6.5 + t * 0.35, depth * 1.8 - t * 0.22)) - 0.5) * 0.11;
	float rx = slanted_x + warp;

	// Combinación de varias frecuencias para haces que respiran, se subdividen y cambian de intensidad
	float broad = fbm2d(vec2(rx * 5.8 + t * 0.28, t * 0.18));
	float med_phase = rx * 28.0 + sin(t * 0.55 + rx * 9.0) * 1.4;
	float med = sin(med_phase + fbm2d(vec2(rx * 8.0, t * 0.25)) * 2.2) * 0.5 + 0.5;
	float fine = sin(rx * 58.0 - t * 0.68 + broad * 3.0) * 0.5 + 0.5;
	float breath = 0.62 + 0.38 * sin(t * 0.85 + rx * 7.5 + depth * 1.2);

	float raw_shafts = (broad * 0.48 + med * 0.36 + fine * 0.16) * breath;
	float shafts = pow(smoothstep(0.24, 0.92, raw_shafts), 1.85);

	// Desvanecimiento vertical suave desde superficie hasta el fondo del arrecife
	float v_fade = smoothstep(fade_depth, 0.04, depth);
	v_fade *= v_fade;
	float top_entry = smoothstep(0.0, 0.035, depth);
	float h_fade = smoothstep(0.0, 0.09, UV.x) * smoothstep(1.0, 0.91, UV.x);

	vec3 col = mix(ray_color.rgb, vec3(0.76, 0.95, 0.92), smoothstep(0.26, 0.0, depth) * 0.28);
	float lum = shafts * v_fade * top_entry * h_fade * ray_intensity;

	COLOR = vec4(col * lum, 1.0);
}
