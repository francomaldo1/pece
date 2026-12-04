shader_type canvas_item;

uniform vec4 underwater_tint : source_color = vec4(0.56, 0.72, 0.84, 1.0);
uniform float caustic_intensity : hint_range(0.0, 1.0) = 0.22;
uniform float world_phase = 0.0;

float caustics(vec2 p, float t) {
	vec2 q = p + vec2(sin(p.y * 1.4 + t * 0.75) * 0.32, cos(p.x * 1.3 - t * 0.65) * 0.32);
	float w1 = abs(sin(q.x * 2.4 + sin(q.y * 2.1 + t * 0.8)));
	float w2 = abs(cos(q.y * 2.6 + cos(q.x * 1.9 - t * 0.7)));
	float net = 1.0 - min(w1, w2);
	return pow(clamp(net, 0.0, 1.0), 4.2);
}

void fragment() {
	vec4 mod_color = COLOR;
	vec4 tex = texture(TEXTURE, UV);
	NORMAL_MAP = texture(NORMAL_TEXTURE, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;

	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 toned = mix(vec3(luma), tex.rgb, 0.82) * underwater_tint.rgb;

	// Sombreado orgánico en la base donde la roca toca la arena
	float base_ao = mix(1.0, 0.56, smoothstep(0.55, 1.0, UV.y));
	toned *= base_ao;

	// Cáusticas sutiles sobre las crestas superiores iluminadas
	float c_val = caustics(UV * vec2(5.2, 3.8) + vec2(world_phase, world_phase * 0.4), TIME);
	float crest_lit = smoothstep(0.72, 0.12, UV.y);
	toned += vec3(0.16, 0.42, 0.50) * c_val * caustic_intensity * crest_lit;

	COLOR = vec4(toned * mod_color.rgb, tex.a * underwater_tint.a * mod_color.a);
}
