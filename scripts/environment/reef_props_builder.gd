class_name ReefPropsBuilder
extends RefCounted

## Utilidades compartidas de texturas simples (partículas y burbujas) para el arrecife.

static var _bubble_cache: Dictionary = {}


static func create_soft_circle_texture(size_px: int, inner_col: Color, outer_col: Color) -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, inner_col)
	grad.set_color(1, outer_col)
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = grad
	return tex


static func create_bubble_texture(size_px: int = 24) -> ImageTexture:
	var key: String = "bubble_%d" % size_px
	if _bubble_cache.has(key):
		return _bubble_cache[key] as ImageTexture

	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var half: float = float(size_px) * 0.5
	var center: Vector2 = Vector2(half, half)
	var radius: float = maxf(half - 1.5, 2.0)
	var spec_center: Vector2 = center + Vector2(-radius * 0.36, -radius * 0.36)
	var spec_sigma: float = maxf(radius * 0.22, 1.0)

	for y: int in range(size_px):
		for x: int in range(size_px):
			var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var d: float = p.distance_to(center) / radius
			if d > 1.0:
				continue

			var outer_aa: float = clampf((1.0 - d) / 0.09, 0.0, 1.0)
			var rim: float = exp(-pow((d - 0.85) / 0.11, 2.0)) * 0.72
			var body_fill: float = 0.08 + 0.10 * d * d
			var d_spec: float = p.distance_to(spec_center)
			var spec: float = exp(-(d_spec * d_spec) / (2.0 * spec_sigma * spec_sigma)) * 0.90

			var alpha: float = clampf((body_fill + rim + spec * 0.85) * outer_aa, 0.0, 0.96)
			var base_col: Color = Color(0.76, 0.95, 1.0, 1.0)
			var rim_col: Color = Color(0.90, 0.99, 1.0, 1.0)
			var mix_t: float = clampf(rim + spec, 0.0, 1.0)
			var out_col: Color = base_col.lerp(rim_col, mix_t)
			out_col = out_col.lerp(Color.WHITE, clampf(spec, 0.0, 1.0))
			img.set_pixel(x, y, Color(out_col.r, out_col.g, out_col.b, alpha))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_bubble_cache[key] = tex
	return tex
