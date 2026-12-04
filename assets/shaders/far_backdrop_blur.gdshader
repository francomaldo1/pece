shader_type canvas_item;

uniform float blur_radius : hint_range(0.0, 8.0) = 2.2;
uniform vec4 water_tint_top : source_color = vec4(0.055, 0.31, 0.45, 1.0);
uniform vec4 water_tint_bottom : source_color = vec4(0.014, 0.075, 0.135, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.46;
uniform float shimmer_strength : hint_range(0.0, 0.01) = 0.0016;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(UV.y * 10.0 + TIME * 0.45) * shimmer_strength;
	uv.y += cos(UV.x * 8.0 - TIME * 0.35) * shimmer_strength * 0.65;

	vec2 px = TEXTURE_PIXEL_SIZE * blur_radius;
	vec3 col = texture(TEXTURE, clamp(uv, vec2(0.002), vec2(0.998))).rgb * 4.0;
	col += texture(TEXTURE, clamp(uv + vec2(px.x, 0.0), vec2(0.002), vec2(0.998))).rgb * 2.0;
	col += texture(TEXTURE, clamp(uv - vec2(px.x, 0.0), vec2(0.002), vec2(0.998))).rgb * 2.0;
	col += texture(TEXTURE, clamp(uv + vec2(0.0, px.y), vec2(0.002), vec2(0.998))).rgb * 2.0;
	col += texture(TEXTURE, clamp(uv - vec2(0.0, px.y), vec2(0.002), vec2(0.998))).rgb * 2.0;
	col += texture(TEXTURE, clamp(uv + vec2(px.x, px.y), vec2(0.002), vec2(0.998))).rgb;
	col += texture(TEXTURE, clamp(uv + vec2(-px.x, px.y), vec2(0.002), vec2(0.998))).rgb;
	col += texture(TEXTURE, clamp(uv + vec2(px.x, -px.y), vec2(0.002), vec2(0.998))).rgb;
	col += texture(TEXTURE, clamp(uv + vec2(-px.x, -px.y), vec2(0.002), vec2(0.998))).rgb;
	col /= 16.0;

	// Desaturación moderada para mantener calma visual detrás de los peces
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma), col, 0.74);

	// Tinte y gradiente vertical de agua oceánica
	vec3 water_grad = mix(water_tint_top.rgb, water_tint_bottom.rgb, smoothstep(0.05, 0.95, UV.y));
	col = mix(col, water_grad, tint_strength);

	float abyss_fade = smoothstep(0.62, 1.0, UV.y) * 0.30;
	col = mix(col, water_tint_bottom.rgb, abyss_fade);

	COLOR = vec4(col, 1.0);
}
