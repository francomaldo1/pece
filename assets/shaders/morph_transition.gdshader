shader_type canvas_item;

uniform sampler2D next_texture : source_color;
uniform sampler2D next_normal_texture : hint_normal;
uniform sampler2D noise_texture : repeat_enable;
uniform float morph_progress : hint_range(0.0, 1.0) = 0.0;
uniform float edge_glow_width : hint_range(0.01, 0.3) = 0.08;
uniform vec4 glow_color : source_color = vec4(0.55, 0.92, 1.0, 1.0);

uniform float swim_phase = 0.0;
uniform float swim_amplitude : hint_range(0.0, 0.25) = 0.045;
uniform float swim_frequency : hint_range(1.0, 20.0) = 6.5;
uniform float fin_phase = 0.0;
uniform float fin_amplitude : hint_range(0.0, 0.05) = 0.014;
uniform float phase_offset = 0.0;

uniform float turn_progress : hint_range(0.0, 1.0) = 0.0;
uniform float turn_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float turn_dir = 1.0;
uniform float turn_lag : hint_range(0.0, 1.5) = 0.65;
uniform float turn_bend : hint_range(-1.0, 1.0) = 0.24;
uniform vec2 mesh_size = vec2(546.0, 301.0);
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying float v_turn_depth;
varying float v_turn_cos;

void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	float p = clamp(turn_progress, 0.0, 1.0);
	float g_turn = clamp(turn_intensity, 0.0, 1.0);

	float local_p;
	if (turn_dir >= 0.0) {
		local_p = clamp(p * (1.0 + turn_lag) - u * turn_lag, 0.0, 1.0);
	} else {
		float inv_p = 1.0 - p;
		local_p = 1.0 - clamp(inv_p * (1.0 + turn_lag) - u * turn_lag, 0.0, 1.0);
	}

	float eased = smoothstep(0.0, 1.0, local_p);
	float angle = eased * 3.14159265;
	float c = cos(angle);
	float s = sin(angle);
	v_turn_depth = s;
	v_turn_cos = c;

	float persp_env = g_turn * (0.65 + 0.35 * s);
	float base_x = VERTEX.x * c;
	float c_bow_x = -turn_dir * sin(u * 3.14159265) * mix(s, g_turn, 0.35) * g_turn * (0.16 * mesh_size.x);
	float head_lead_x = turn_dir * (0.5 - u) * g_turn * (0.14 * mesh_size.x);
	VERTEX.x = base_x + c_bow_x + head_lead_x;

	float persp_y = 1.0 + persp_env * mix(0.18, -0.13, u);
	VERTEX.y *= persp_y;

	float c_arc = (cos(u * 3.14159265) * 0.42 - 0.18 * (u - 0.5)) * persp_env * turn_bend * mesh_size.y;
	float s_whip = sin(angle * 2.0 - u * 4.2) * 0.075 * s * g_turn * mesh_size.y * pow(max(u, 0.0001), 1.35);
	VERTEX.y += c_arc + s_whip;

	float tail_weight = pow(max(u, 0.0001), 1.55);
	float tail_tip = smoothstep(0.72, 1.0, u);
	float eff_amp = swim_amplitude + 0.030 * g_turn;
	VERTEX.y += sin(swim_phase - u * swim_frequency + phase_offset) * eff_amp * mesh_size.y * tail_weight;
	VERTEX.y += sin(swim_phase - u * swim_frequency - 0.9 + phase_offset) * (eff_amp * 0.35) * mesh_size.y * tail_tip;
}

void fragment() {
	vec4 mod_color = COLOR;

	float dorsal_mask = smoothstep(0.20, 0.32, UV.x) * smoothstep(0.84, 0.70, UV.x) * smoothstep(0.30, 0.05, UV.y);
	float ventral_mask = smoothstep(0.24, 0.36, UV.x) * smoothstep(0.84, 0.70, UV.x) * smoothstep(0.70, 0.95, UV.y);
	vec2 pec_delta = (UV - vec2(0.39, 0.62)) / vec2(0.11, 0.14);
	float pectoral_mask = smoothstep(1.0, 0.15, dot(pec_delta, pec_delta));

	vec2 uv = UV;

	float dorsal_wave = sin(fin_phase * 1.1 - UV.x * 14.0 + phase_offset);
	uv.y += dorsal_wave * fin_amplitude * dorsal_mask;
	uv.x += cos(fin_phase * 1.1 - UV.x * 14.0 + phase_offset) * (fin_amplitude * 0.35) * dorsal_mask;

	float ventral_wave = sin(fin_phase * 1.2 - UV.x * 13.0 + 1.5 + phase_offset);
	uv.y += ventral_wave * (fin_amplitude * 0.9) * ventral_mask;
	uv.x += cos(fin_phase * 1.2 - UV.x * 13.0 + 1.5 + phase_offset) * (fin_amplitude * 0.3) * ventral_mask;

	uv.x += cos(fin_phase + phase_offset) * (fin_amplitude * 0.85) * pectoral_mask;
	uv.y += sin(fin_phase + phase_offset) * (fin_amplitude * 0.75) * pectoral_mask;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 curr_col = texture(TEXTURE, uv);
		vec4 next_col = texture(next_texture, uv);
		float n = texture(noise_texture, UV * 1.4).r;

		float threshold = mix(-edge_glow_width, 1.0 + edge_glow_width, morph_progress);
		float blend = 1.0 - smoothstep(threshold - edge_glow_width, threshold + edge_glow_width, n);
		float glow = (1.0 - abs(blend * 2.0 - 1.0)) * step(0.01, morph_progress) * step(morph_progress, 0.99);

		vec4 blended = mix(curr_col, next_col, blend);
		blended.rgb += glow_color.rgb * glow * 0.65 * blended.a;

		vec3 curr_nm = texture(NORMAL_TEXTURE, uv).rgb;
		vec3 next_nm = texture(next_normal_texture, uv).rgb;
		vec3 nm = normalize(mix(curr_nm, next_nm, blend) * 2.0 - 1.0) * 0.5 + 0.5;
		nm.y = 1.0 - nm.y;
		float facing_mix = smoothstep(-0.18, 0.18, v_turn_cos);
		nm.x = mix(1.0 - nm.x, nm.x, facing_mix);
		vec3 n_vec = nm * 2.0 - 1.0;
		float turn_curve = clamp(v_turn_depth * turn_intensity, 0.0, 1.0);
		n_vec.x *= mix(1.0, 0.65, turn_curve);
		n_vec.y -= 0.08 * turn_curve * smoothstep(0.65, 0.15, uv.y);
		n_vec.z = max(n_vec.z, 0.25) + 0.22 * turn_curve;
		nm = normalize(n_vec) * 0.5 + 0.5;
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = 1.0;

		vec4 final_col = blended * tint_color * mod_color;
		float dorsal_band = smoothstep(0.72, 0.22, uv.y) * smoothstep(0.02, 0.16, uv.y);
		float flank_span = smoothstep(0.06, 0.24, uv.x) * smoothstep(0.92, 0.62, uv.x);
		float dorsal_normal = clamp((0.58 - nm.y) * 2.0, 0.0, 1.0);
		float glint_wave = pow(clamp(v_turn_depth, 0.0, 1.0), 1.35) * clamp(turn_intensity, 0.0, 1.0);
		float scale_glint = glint_wave * dorsal_band * flank_span * mix(0.45, 1.0, dorsal_normal);
		vec3 glint_rgb = vec3(0.86, 0.96, 1.0) * (scale_glint * 0.14);
		final_col.rgb += glint_rgb * (vec3(1.0) - final_col.rgb * 0.55) * final_col.a;
		COLOR = final_col;
	}
}
