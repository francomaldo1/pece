class_name ProceduralMarineTextures
extends RefCounted

## Utilidades de orientación y fallback para texturas de depredadores y presas.

static var _predator_cache: Dictionary = {}
static var _flip_cache: Dictionary = {}


static func flip_texture_left(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var tex_id: String = tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	var key: String = "%s_flip_left" % tex_id
	if _flip_cache.has(key):
		return _flip_cache[key] as Texture2D

	if tex is CanvasTexture:
		var src_ct: CanvasTexture = tex as CanvasTexture
		var ct: CanvasTexture = CanvasTexture.new()
		ct.diffuse_texture = flip_texture_left(src_ct.diffuse_texture)
		if src_ct.normal_texture != null:
			var n_img: Image = src_ct.normal_texture.get_image()
			if n_img != null:
				var n_copy: Image = n_img.duplicate() as Image
				n_copy.flip_x()
				for y: int in range(n_copy.get_height()):
					for x: int in range(n_copy.get_width()):
						var c: Color = n_copy.get_pixel(x, y)
						c.r = 1.0 - c.r
						n_copy.set_pixel(x, y, c)
				ct.normal_texture = ImageTexture.create_from_image(n_copy)
		ct.specular_texture = src_ct.specular_texture
		ct.specular_color = src_ct.specular_color
		ct.specular_shininess = src_ct.specular_shininess
		_flip_cache[key] = ct
		return ct

	var img: Image = tex.get_image()
	if img == null:
		return tex
	var copy: Image = img.duplicate() as Image
	copy.flip_x()
	var flipped: ImageTexture = ImageTexture.create_from_image(copy)
	_flip_cache[key] = flipped
	return flipped


static func get_predator_texture(data: PredatorData) -> Texture2D:
	if data == null:
		return null

	var pool: Array[Texture2D] = []
	if data.texture != null:
		pool.append(data.texture)
	for vt: Texture2D in data.variant_textures:
		if vt != null:
			pool.append(vt)

	if pool.is_empty() and data.predator_id != &"":
		var candidate_path: String = "res://assets/predators/%s.png" % String(data.predator_id)
		if ResourceLoader.exists(candidate_path):
			var loaded: Texture2D = load(candidate_path) as Texture2D
			if loaded != null:
				pool.append(loaded)

	if pool.is_empty():
		var placeholder_key: String = "%s_placeholder" % String(data.predator_id)
		if _predator_cache.has(placeholder_key):
			return _predator_cache[placeholder_key] as Texture2D
		var generated: ImageTexture = _build_predator_placeholder(data.predator_id)
		_predator_cache[placeholder_key] = generated
		return generated

	var chosen: Texture2D = pool[randi() % pool.size()]
	if data.texture_faces_left:
		return chosen
	return flip_texture_left(chosen)


static func _build_predator_placeholder(predator_id: StringName) -> ImageTexture:
	var w: int = 240
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var base_col: Color = Color(0.75, 0.25, 0.18, 1.0) if predator_id == &"lionfish" else Color(0.24, 0.36, 0.42, 1.0)
	var accent_col: Color = Color(0.95, 0.85, 0.72, 1.0) if predator_id == &"lionfish" else Color(0.25, 0.75, 0.95, 1.0)
	_paint_ellipse(img, Vector2(108, 64), Vector2(68, 36), base_col)
	_paint_triangle(img, Vector2(168, 64), Vector2(228, 32), Vector2(228, 96), base_col.darkened(0.15))
	_paint_ellipse(img, Vector2(96, 62), Vector2(40, 14), accent_col * Color(1, 1, 1, 0.35))
	_paint_ellipse(img, Vector2(58, 56), Vector2(7, 7), Color(0.08, 0.08, 0.1, 1.0))
	return ImageTexture.create_from_image(img)


static func _paint_ellipse(img: Image, center: Vector2, radii: Vector2, col: Color) -> void:
	var min_x: int = maxi(0, int(floorf(center.x - radii.x - 2.0)))
	var max_x: int = mini(img.get_width() - 1, int(ceilf(center.x + radii.x + 2.0)))
	var min_y: int = maxi(0, int(floorf(center.y - radii.y - 2.0)))
	var max_y: int = mini(img.get_height() - 1, int(ceilf(center.y + radii.y + 2.0)))
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			var nx: float = (float(x) - center.x) / maxf(radii.x, 0.001)
			var ny: float = (float(y) - center.y) / maxf(radii.y, 0.001)
			var d: float = sqrt(nx * nx + ny * ny)
			if d <= 1.05:
				var edge_a: float = clampf((1.05 - d) * 6.0, 0.0, 1.0)
				_blend_pixel(img, x, y, Color(col.r, col.g, col.b, col.a * edge_a))


static func _paint_triangle(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var min_x: int = maxi(0, int(floorf(minf(p0.x, minf(p1.x, p2.x)))) - 1)
	var max_x: int = mini(img.get_width() - 1, int(ceilf(maxf(p0.x, maxf(p1.x, p2.x)))) + 1)
	var min_y: int = maxi(0, int(floorf(minf(p0.y, minf(p1.y, p2.y)))) - 1)
	var max_y: int = mini(img.get_height() - 1, int(ceilf(maxf(p0.y, maxf(p1.y, p2.y)))) + 1)
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			var pt: Vector2 = Vector2(float(x), float(y))
			if _point_in_triangle(pt, p0, p1, p2):
				_blend_pixel(img, x, y, col)


static func _point_in_triangle(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2: float = (p.x - c.x) * (b.y - c.y) - (b.x - c.x) * (p.y - c.y)
	var d3: float = (p.x - a.x) * (c.y - a.y) - (c.x - a.x) * (p.y - a.y)
	var has_neg: bool = (d1 < 0.0) or (d2 < 0.0) or (d3 < 0.0)
	var has_pos: bool = (d1 > 0.0) or (d2 > 0.0) or (d3 > 0.0)
	return not (has_neg and has_pos)


static func _blend_pixel(img: Image, x: int, y: int, src: Color) -> void:
	var dst: Color = img.get_pixel(x, y)
	var out_a: float = src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0001:
		return
	var out_r: float = (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a
	var out_g: float = (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a
	var out_b: float = (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a
	img.set_pixel(x, y, Color(out_r, out_g, out_b, out_a))
