shader_type canvas_item;

uniform float blur_radius : hint_range(0.0, 8.0) = 2.6;
uniform vec4 tint_color : source_color = vec4(0.09, 0.20, 0.28, 0.58);

void fragment() {
	vec4 mod_color = COLOR;
	vec2 px = TEXTURE_PIXEL_SIZE * blur_radius;

	vec4 acc = texture(TEXTURE, clamp(UV, vec2(0.0), vec2(1.0))) * 4.0;
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))) * 2.0;
	acc += texture(TEXTURE, clamp(UV - vec2(px.x, 0.0), vec2(0.0), vec2(1.0))) * 2.0;
	acc += texture(TEXTURE, clamp(UV + vec2(0.0, px.y), vec2(0.0), vec2(1.0))) * 2.0;
	acc += texture(TEXTURE, clamp(UV - vec2(0.0, px.y), vec2(0.0), vec2(1.0))) * 2.0;
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, px.y), vec2(0.0), vec2(1.0)));
	acc += texture(TEXTURE, clamp(UV + vec2(-px.x, px.y), vec2(0.0), vec2(1.0)));
	acc += texture(TEXTURE, clamp(UV + vec2(px.x, -px.y), vec2(0.0), vec2(1.0)));
	acc += texture(TEXTURE, clamp(UV + vec2(-px.x, -px.y), vec2(0.0), vec2(1.0)));
	acc /= 16.0;

	COLOR = vec4(acc.rgb * tint_color.rgb * mod_color.rgb, acc.a * tint_color.a * mod_color.a);
}
