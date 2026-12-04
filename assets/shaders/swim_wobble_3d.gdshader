shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform int texture_mode = 0;
uniform bool use_hybrid_glb_fallback = false;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D side_png_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec2 uv_min = vec2(0.0, 0.0);
uniform vec2 uv_max = vec2(1.0, 1.0);
uniform vec2 png_uv_scale = vec2(1.0, 1.0);
uniform vec2 png_uv_offset = vec2(0.0, 0.0);
uniform float hybrid_normal_min : hint_range(0.0, 0.9) = 0.15;
uniform float hybrid_normal_max : hint_range(0.1, 1.0) = 0.55;

uniform float roughness_value : hint_range(0.05, 1.0) = 0.85;
uniform float specular_value : hint_range(0.0, 1.0) = 0.1;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;

uniform vec3 mesh_min = vec3(-1.0, -0.545, -0.203);
uniform vec3 mesh_max = vec3(0.99, 0.537, 0.195);
uniform int length_axis = 0;
uniform int side_axis = 2;

uniform float swim_phase = 0.0;
uniform float fin_phase = 0.0;
uniform float swim_amplitude : hint_range(0.0, 0.6) = 0.14;
uniform float swim_frequency : hint_range(1.0, 20.0) = 5.6;
uniform float fin_amplitude : hint_range(0.0, 0.15) = 0.028;

uniform float turn_progress : hint_range(0.0, 1.0) = 0.0;
uniform float turn_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float turn_dir = 1.0;
uniform float turn_bend : hint_range(-1.0, 1.0) = 0.38;

varying vec3 v_local_pos;
varying vec3 v_local_normal;

float get_axis_val(vec3 v, int axis) {
	if (axis == 0) {
		return v.x;
	}
	if (axis == 1) {
		return v.y;
	}
	return v.z;
}

vec3 get_axis_vec(int axis) {
	if (axis == 0) {
		return vec3(1.0, 0.0, 0.0);
	}
	if (axis == 1) {
		return vec3(0.0, 1.0, 0.0);
	}
	return vec3(0.0, 0.0, 1.0);
}

float compute_lateral_offset(float t, float turn_arc) {
	float head_recoil = (1.0 - smoothstep(0.0, 0.30, t)) * 0.12;
	float tail_weight = pow(max(t, 0.0001), 1.8) + head_recoil;
	float tail_tip = smoothstep(0.68, 1.0, t);
	float eff_amp = swim_amplitude + 0.10 * turn_arc;

	float s_wave = sin(swim_phase - t * swim_frequency) * eff_amp * tail_weight;
	s_wave += sin(swim_phase - t * swim_frequency - 0.9) * (eff_amp * 0.35) * tail_tip;

	float c_profile = mix(0.42, 1.0, t) * cos(t * 6.2831853);
	float c_bend = c_profile * turn_bend * turn_dir * turn_arc;
	return s_wave + c_bend;
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_normal = normalize(NORMAL);

	int height_axis = clamp(3 - length_axis - side_axis, 0, 2);
	vec3 len_vec = get_axis_vec(length_axis);
	vec3 h_vec = get_axis_vec(height_axis);
	vec3 side_vec = get_axis_vec(side_axis);

	float len_min = get_axis_val(mesh_min, length_axis);
	float len_span = max(get_axis_val(mesh_max, length_axis) - len_min, 0.001);
	float h_min = get_axis_val(mesh_min, height_axis);
	float h_span = max(get_axis_val(mesh_max, height_axis) - h_min, 0.001);

	float len_val = get_axis_val(VERTEX, length_axis);
	float h_val = get_axis_val(VERTEX, height_axis);
	float t = clamp((len_val - len_min) / len_span, 0.0, 1.0);
	float v_h = clamp((h_val - h_min) / h_span, 0.0, 1.0);

	float turn_arc = max(clamp(turn_intensity, 0.0, 1.0), sin(clamp(turn_progress, 0.0, 1.0) * 3.14159265));

	float disp_side = compute_lateral_offset(t, turn_arc);
	float dt = 0.025 / len_span;
	float disp_fwd = compute_lateral_offset(clamp(t + dt, 0.0, 1.0), turn_arc);
	float disp_back = compute_lateral_offset(clamp(t - dt, 0.0, 1.0), turn_arc);
	float slope = (disp_fwd - disp_back) / max(len_span * (min(t + dt, 1.0) - max(t - dt, 0.0)), 0.001);

	float dorsal_edge = smoothstep(0.64, 0.98, v_h);
	float ventral_edge = smoothstep(0.36, 0.02, v_h);
	float caudal_edge = smoothstep(0.76, 1.0, t);
	float head_guard = smoothstep(0.08, 0.24, t);
	float fin_mask = clamp(max(max(dorsal_edge, ventral_edge) * head_guard, caudal_edge), 0.0, 1.0);
	float fin_wave = sin(fin_phase - t * 8.5 - abs(v_h - 0.5) * 3.5);
	float fin_side = fin_wave * fin_amplitude * fin_mask;
	float fin_vert = cos(fin_phase - t * 8.5) * (fin_amplitude * 0.42) * fin_mask * (v_h - 0.5) * 2.0;

	VERTEX += side_vec * (disp_side + fin_side);
	VERTEX -= len_vec * (abs(disp_side) * 0.16 * pow(max(t, 0.0001), 1.35));
	VERTEX += h_vec * (0.08 * disp_side * (v_h - 0.5) * cos(turn_progress * 3.14159265) + fin_vert);

	float n_len = dot(NORMAL, len_vec);
	float n_side = dot(NORMAL, side_vec);
	NORMAL = normalize(NORMAL + len_vec * (-n_side * slope) + side_vec * (n_len * slope));
}

void fragment() {
	vec3 final_albedo = vec3(1.0);

	if (texture_mode == 1) {
		final_albedo = texture(albedo_texture, UV).rgb * albedo_color.rgb;
	} else {
		int height_axis = clamp(3 - length_axis - side_axis, 0, 2);
		float len_min = get_axis_val(mesh_min, length_axis);
		float len_span = max(get_axis_val(mesh_max, length_axis) - len_min, 0.001);
		float h_min = get_axis_val(mesh_min, height_axis);
		float h_span = max(get_axis_val(mesh_max, height_axis) - h_min, 0.001);

		float u_len = (get_axis_val(v_local_pos, length_axis) - len_min) / len_span;
		float v_h = (get_axis_val(v_local_pos, height_axis) - h_min) / h_span;

		vec2 base_uv = vec2(u_len, 1.0 - v_h);
		base_uv = (base_uv - vec2(0.5)) * png_uv_scale + vec2(0.5) + png_uv_offset;

		vec2 uv_center = mix(uv_min, uv_max, vec2(0.5, 0.5));
		vec2 cur_uv = clamp(mix(uv_min, uv_max, clamp(base_uv, vec2(0.0), vec2(1.0))), uv_min, uv_max);
		vec4 png_sample = texture(side_png_texture, cur_uv);

		if (use_hybrid_glb_fallback || texture_mode == 2) {
			vec3 glb_col = texture(albedo_texture, UV).rgb * albedo_color.rgb;
			float local_normal_lateral = abs(get_axis_val(normalize(v_local_normal), side_axis));
			float side_mask = smoothstep(hybrid_normal_min, hybrid_normal_max, local_normal_lateral);
			float in_bounds = step(0.0, base_uv.x) * step(base_uv.x, 1.0) * step(0.0, base_uv.y) * step(base_uv.y, 1.0);
			float alpha_mask = smoothstep(0.50, 0.85, png_sample.a) * in_bounds;
			float blend_factor = clamp(side_mask * alpha_mask, 0.0, 1.0);
			final_albedo = mix(glb_col, png_sample.rgb * albedo_color.rgb, blend_factor);
		} else {
			if (png_sample.a < 0.95) {
				vec2 pull_target = vec2(mix(cur_uv.x, uv_center.x, 0.25), uv_center.y);
				float lo_t = 0.0;
				float hi_t = 0.0;
				bool found = false;
				vec4 hit_sample = png_sample;
				float pull_steps[6] = {0.03, 0.07, 0.13, 0.22, 0.34, 0.52};
				for (int i = 0; i < 6; i++) {
					float st = pull_steps[i];
					vec4 cand = textureLod(side_png_texture, mix(cur_uv, pull_target, st), 0.0);
					if (cand.a >= 0.95) {
						hi_t = st;
						hit_sample = cand;
						found = true;
						break;
					}
					lo_t = st;
				}
				if (found) {
					for (int b = 0; b < 3; b++) {
						float mid_t = 0.5 * (lo_t + hi_t);
						vec4 mid_cand = textureLod(side_png_texture, mix(cur_uv, pull_target, mid_t), 0.0);
						if (mid_cand.a >= 0.95) {
							hi_t = mid_t;
							hit_sample = mid_cand;
						} else {
							lo_t = mid_t;
						}
					}
					png_sample = hit_sample;
				} else {
					vec4 center_fallback = textureLod(side_png_texture, pull_target, 0.0);
					png_sample = center_fallback.a >= 0.95 ? center_fallback : textureLod(side_png_texture, uv_center, 0.0);
				}
			}
			final_albedo = png_sample.rgb * albedo_color.rgb;
		}
	}

	ALBEDO = final_albedo;
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
	METALLIC = metallic_value;
}
