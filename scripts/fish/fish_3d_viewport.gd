class_name Fish3DViewport
extends Node2D

## Componente reutilizable que renderiza modelos 3D por morfo o especie dentro de un SubViewport
## transparente, soportando proyección 100% PNG, textura horneada de GLB o mezcla híbrida.

enum TextureMode {
	PNG_ONLY = 0,
	GLB_BAKED = 1,
	HYBRID = 2,
}

const SWIM_WOBBLE_3D_SHADER: Shader = preload("res://assets/shaders/swim_wobble_3d.gdshader")
const DEFAULT_MODEL_PATH: String = "res://assets/models/clownfish_07.glb"
const LONGFIN_MODEL_PATH: String = "res://assets/models/clownfish_06.glb"

static var _uv_bounds_cache: Dictionary = {}

@export var auto_load_on_ready: bool = true
@export_file("*.glb") var default_model_path: String = DEFAULT_MODEL_PATH
@export var texture_mode: TextureMode = TextureMode.PNG_ONLY:
	set(value):
		texture_mode = value
		var desired_hybrid: bool = (value == TextureMode.HYBRID)
		if use_hybrid_glb_fallback != desired_hybrid:
			use_hybrid_glb_fallback = desired_hybrid
		elif is_node_ready():
			_sync_projection_params()
@export var side_png_texture: Texture2D = preload("res://assets/fish/clownfish/clownfish_01.png"):
	set(value):
		side_png_texture = _unwrap_diffuse_texture(value)
		var bounds: Rect2 = _compute_opaque_uv_bounds(side_png_texture)
		_uv_min = bounds.position
		_uv_max = bounds.end
		if is_node_ready():
			_sync_projection_params()
@export var target_visual_width: float = 88.0
@export var normalized_length: float = 2.0
@export var camera_ortho_size: float = 2.95
@export var viewport_resolution: Vector2i = Vector2i(384, 384)
@export var model_rotation_offset_deg: Vector3 = Vector3.ZERO

@export_group("PNG & Hybrid Projection")
@export var use_hybrid_glb_fallback: bool = false:
	set(value):
		use_hybrid_glb_fallback = value
		if value and texture_mode != TextureMode.HYBRID:
			texture_mode = TextureMode.HYBRID
			return
		if not value and texture_mode == TextureMode.HYBRID:
			texture_mode = TextureMode.PNG_ONLY
			return
		if is_node_ready():
			_sync_projection_params()
@export var png_uv_scale: Vector2 = Vector2.ONE:
	set(value):
		png_uv_scale = value
		if is_node_ready():
			_sync_projection_params()
@export var png_uv_offset: Vector2 = Vector2.ZERO:
	set(value):
		png_uv_offset = value
		if is_node_ready():
			_sync_projection_params()
@export_range(0.0, 0.9, 0.01) var hybrid_normal_min: float = 0.15:
	set(value):
		hybrid_normal_min = value
		if is_node_ready():
			_sync_projection_params()
@export_range(0.1, 1.0, 0.01) var hybrid_normal_max: float = 0.55:
	set(value):
		hybrid_normal_max = value
		if is_node_ready():
			_sync_projection_params()

@export_group("3D Material & Swim")
@export_range(0.05, 1.0, 0.01) var skin_roughness: float = 0.85
@export_range(0.0, 1.0, 0.01) var skin_specular: float = 0.1
@export_range(0.0, 0.8, 0.02) var turn_bend_3d: float = 0.38
@export_range(0.0, 12.0, 0.5) var yaw_sway_max_deg: float = 8.0

@onready var sub_viewport: SubViewport = $FishSubViewport
@onready var camera_3d: Camera3D = $FishSubViewport/Camera3D
@onready var model_pivot: Node3D = $FishSubViewport/ModelPivot
@onready var model_root: Node3D = $FishSubViewport/ModelPivot/ModelRoot
@onready var viewport_sprite: Sprite2D = $ViewportSprite

var _shader_materials: Array[ShaderMaterial] = []
var _model_instance: Node3D
var _current_model_path: String = ""
var _active_update_mode: SubViewport.UpdateMode = SubViewport.UPDATE_ALWAYS
var _uv_min: Vector2 = Vector2.ZERO
var _uv_max: Vector2 = Vector2.ONE
var _detected_length_axis: int = 0
var _detected_side_axis: int = 2
var _turn_progress: float = 0.0
var _turn_intensity: float = 0.0
var _turn_dir: float = 1.0
var _bend_sign: float = 1.0
var _swim_phase: float = 0.0
var _fin_phase: float = 0.0
var _swim_amplitude: float = 0.14
var _swim_frequency: float = 5.6
var _fin_amplitude: float = 0.028
var _speed_norm: float = 0.0


func _ready() -> void:
	sub_viewport.size = viewport_resolution
	sub_viewport.transparent_bg = true
	sub_viewport.own_world_3d = true
	sub_viewport.msaa_3d = Viewport.MSAA_4X
	sub_viewport.gui_disable_input = true
	sub_viewport.render_target_update_mode = _active_update_mode if visible else SubViewport.UPDATE_DISABLED

	camera_3d.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_3d.size = camera_ortho_size
	camera_3d.look_at(Vector3.ZERO, Vector3.UP)

	viewport_sprite.texture = sub_viewport.get_texture()
	viewport_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if auto_load_on_ready:
		set_fish_morph(default_model_path, side_png_texture)


func configure_3d_species(
	model_path: String,
	mode: TextureMode,
	side_texture: Texture2D,
	visual_width: float,
	vp_resolution: Vector2i,
	update_mode: SubViewport.UpdateMode,
	roughness: float = 0.85,
	turn_bend: float = 0.32,
	max_yaw_sway_deg: float = 4.5,
	uv_scale: Vector2 = Vector2.ONE,
	uv_offset: Vector2 = Vector2.ZERO
) -> void:
	texture_mode = mode
	target_visual_width = visual_width
	viewport_resolution = vp_resolution
	_active_update_mode = update_mode
	skin_roughness = roughness
	turn_bend_3d = turn_bend
	yaw_sway_max_deg = max_yaw_sway_deg
	png_uv_scale = uv_scale
	png_uv_offset = uv_offset

	if is_node_ready():
		sub_viewport.size = viewport_resolution
		sub_viewport.render_target_update_mode = _active_update_mode if visible else SubViewport.UPDATE_DISABLED

	set_fish_morph(model_path, side_texture)


func set_fish_morph(model_path: String, side_texture: Texture2D) -> void:
	var target_path: String = model_path if not model_path.is_empty() else DEFAULT_MODEL_PATH
	var resolved_tex: Texture2D = _unwrap_diffuse_texture(side_texture)

	if not is_node_ready():
		default_model_path = target_path
		if resolved_tex != null:
			side_png_texture = resolved_tex
		return

	if resolved_tex != null:
		side_png_texture = resolved_tex
	elif side_png_texture != null:
		var fallback_bounds: Rect2 = _compute_opaque_uv_bounds(side_png_texture)
		_uv_min = fallback_bounds.position
		_uv_max = fallback_bounds.end

	if _model_instance == null or target_path != _current_model_path:
		var packed: PackedScene = _load_model_scene(target_path)
		if packed == null and target_path != DEFAULT_MODEL_PATH:
			target_path = DEFAULT_MODEL_PATH
			packed = _load_model_scene(target_path)
		if packed != null:
			_instantiate_model(packed, target_path)

	_update_viewport_sprite_scale()
	_sync_projection_params()
	_apply_material_finish_uniforms()
	_apply_swim_shader_uniforms()
	_apply_turn_shader_uniforms()
	_update_pivot_rotation()


func load_model(scene: PackedScene) -> void:
	if scene != null:
		_instantiate_model(scene, scene.resource_path)
		_update_viewport_sprite_scale()
		_sync_projection_params()
		_apply_material_finish_uniforms()
		_apply_swim_shader_uniforms()
		_apply_turn_shader_uniforms()
		_update_pivot_rotation()


func set_active(enabled: bool) -> void:
	visible = enabled
	if is_node_ready():
		sub_viewport.render_target_update_mode = _active_update_mode if enabled else SubViewport.UPDATE_DISABLED


func set_swim_state(
	swim_phase: float,
	fin_phase: float,
	swim_amplitude: float,
	swim_frequency: float,
	fin_amplitude: float,
	speed_norm: float
) -> void:
	_swim_phase = swim_phase
	_fin_phase = fin_phase
	_swim_amplitude = swim_amplitude
	_swim_frequency = swim_frequency
	_fin_amplitude = fin_amplitude
	_speed_norm = clampf(speed_norm, 0.0, 1.0)
	_apply_swim_shader_uniforms()
	_update_pivot_rotation()


func set_turn_state(turn_progress: float, turn_intensity: float, turn_dir: float, bend_sign: float) -> void:
	_turn_progress = clampf(turn_progress, 0.0, 1.0)
	_turn_intensity = clampf(turn_intensity, 0.0, 1.0)
	_turn_dir = turn_dir
	_bend_sign = bend_sign
	_apply_turn_shader_uniforms()
	_update_pivot_rotation()


func set_tint(tint: Color) -> void:
	viewport_sprite.modulate = tint


func get_model_pivot() -> Node3D:
	return model_pivot


func get_sub_viewport() -> SubViewport:
	return sub_viewport


func get_current_model_path() -> String:
	return _current_model_path


func get_uv_bounds() -> Rect2:
	return Rect2(_uv_min, _uv_max - _uv_min)


func _load_model_scene(model_path: String) -> PackedScene:
	if model_path.is_empty() or not ResourceLoader.exists(model_path):
		return null
	return ResourceLoader.load(model_path) as PackedScene


func _instantiate_model(scene: PackedScene, model_path: String) -> void:
	for child: Node in model_root.get_children():
		model_root.remove_child(child)
		child.queue_free()
	_shader_materials.clear()
	_model_instance = null

	var inst_node: Node = scene.instantiate()
	var inst_3d: Node3D = inst_node as Node3D
	if inst_3d == null:
		if inst_node != null:
			inst_node.queue_free()
		return

	_model_instance = inst_3d
	_current_model_path = model_path
	_model_instance.transform = Transform3D.IDENTITY
	model_root.rotation_degrees = model_rotation_offset_deg
	model_root.add_child(_model_instance)

	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(_model_instance, meshes)

	var has_bounds: bool = false
	var combined_aabb: AABB = AABB()
	for mesh_inst: MeshInstance3D in meshes:
		if mesh_inst.mesh == null:
			continue
		var rel_xform: Transform3D = _get_relative_transform(mesh_inst, _model_instance)
		var local_aabb: AABB = rel_xform * mesh_inst.mesh.get_aabb()
		if not has_bounds:
			combined_aabb = local_aabb
			has_bounds = true
		else:
			combined_aabb = combined_aabb.merge(local_aabb)

	if has_bounds:
		var longest_extent: float = maxf(combined_aabb.size.x, maxf(combined_aabb.size.y, combined_aabb.size.z))
		var scale_factor: float = normalized_length / maxf(longest_extent, 0.001)
		_model_instance.scale = Vector3.ONE * scale_factor
		_model_instance.position = -combined_aabb.get_center() * scale_factor
		var root_axes: Vector2i = _detect_length_and_side_axes(combined_aabb.size)
		_detected_length_axis = root_axes.x
		_detected_side_axis = root_axes.y

	for mesh_inst: MeshInstance3D in meshes:
		if mesh_inst.mesh == null:
			continue
		var mesh_aabb: AABB = mesh_inst.mesh.get_aabb()
		var axes: Vector2i = _detect_length_and_side_axes(mesh_aabb.size)
		var surf_count: int = mesh_inst.mesh.get_surface_count()
		for surf_idx: int in range(surf_count):
			var orig_mat: Material = mesh_inst.get_active_material(surf_idx)
			if orig_mat == null:
				orig_mat = mesh_inst.mesh.surface_get_material(surf_idx)
			var mat: ShaderMaterial = ShaderMaterial.new()
			mat.shader = SWIM_WOBBLE_3D_SHADER
			if orig_mat is BaseMaterial3D:
				var base_mat: BaseMaterial3D = orig_mat as BaseMaterial3D
				if base_mat.albedo_texture != null:
					mat.set_shader_parameter("albedo_texture", base_mat.albedo_texture)
				mat.set_shader_parameter("albedo_color", base_mat.albedo_color)
			else:
				mat.set_shader_parameter("albedo_color", Color.WHITE)
			mat.set_shader_parameter("roughness_value", skin_roughness)
			mat.set_shader_parameter("specular_value", skin_specular)
			mat.set_shader_parameter("mesh_min", mesh_aabb.position)
			mat.set_shader_parameter("mesh_max", mesh_aabb.end)
			mat.set_shader_parameter("length_axis", axes.x)
			mat.set_shader_parameter("side_axis", axes.y)
			mesh_inst.set_surface_override_material(surf_idx, mat)
			_shader_materials.append(mat)


func _update_viewport_sprite_scale() -> void:
	var rendered_fish_px: float = float(sub_viewport.size.x) * (normalized_length / maxf(camera_ortho_size, 0.01))
	var sprite_scale: float = target_visual_width / maxf(rendered_fish_px, 1.0)
	viewport_sprite.scale = Vector2(sprite_scale, sprite_scale)


func _update_pivot_rotation() -> void:
	var yaw_amp_deg: float = lerpf(yaw_sway_max_deg * 0.55, yaw_sway_max_deg, _speed_norm)
	var yaw_sway: float = sin(_swim_phase + 0.7) * deg_to_rad(yaw_amp_deg) * (1.0 - _turn_intensity)
	model_pivot.rotation.y = _turn_progress * PI + yaw_sway
	model_pivot.rotation.x = deg_to_rad(10.0) * _turn_intensity * _bend_sign
	model_pivot.rotation.z = deg_to_rad(6.0) * _turn_intensity * _turn_dir * _bend_sign


func _sync_projection_params() -> void:
	var hybrid_enabled: bool = (use_hybrid_glb_fallback or texture_mode == TextureMode.HYBRID) and (texture_mode != TextureMode.GLB_BAKED)
	for mat: ShaderMaterial in _shader_materials:
		mat.set_shader_parameter("texture_mode", int(texture_mode))
		mat.set_shader_parameter("use_hybrid_glb_fallback", hybrid_enabled)
		mat.set_shader_parameter("side_png_texture", side_png_texture)
		mat.set_shader_parameter("uv_min", _uv_min)
		mat.set_shader_parameter("uv_max", _uv_max)
		mat.set_shader_parameter("png_uv_scale", png_uv_scale)
		mat.set_shader_parameter("png_uv_offset", png_uv_offset)
		mat.set_shader_parameter("hybrid_normal_min", hybrid_normal_min)
		mat.set_shader_parameter("hybrid_normal_max", hybrid_normal_max)


func _apply_material_finish_uniforms() -> void:
	for mat: ShaderMaterial in _shader_materials:
		mat.set_shader_parameter("roughness_value", skin_roughness)
		mat.set_shader_parameter("specular_value", skin_specular)


func _apply_swim_shader_uniforms() -> void:
	for mat: ShaderMaterial in _shader_materials:
		mat.set_shader_parameter("swim_phase", _swim_phase)
		mat.set_shader_parameter("fin_phase", _fin_phase)
		mat.set_shader_parameter("swim_amplitude", _swim_amplitude)
		mat.set_shader_parameter("swim_frequency", _swim_frequency)
		mat.set_shader_parameter("fin_amplitude", _fin_amplitude)


func _apply_turn_shader_uniforms() -> void:
	for mat: ShaderMaterial in _shader_materials:
		mat.set_shader_parameter("turn_progress", _turn_progress)
		mat.set_shader_parameter("turn_intensity", _turn_intensity)
		mat.set_shader_parameter("turn_dir", _turn_dir)
		mat.set_shader_parameter("turn_bend", turn_bend_3d * _bend_sign)


func _unwrap_diffuse_texture(tex: Texture2D) -> Texture2D:
	if tex is CanvasTexture:
		var ct: CanvasTexture = tex as CanvasTexture
		if ct.diffuse_texture != null:
			return ct.diffuse_texture
	return tex


func _compute_opaque_uv_bounds(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2(Vector2.ZERO, Vector2.ONE)
	var cache_key: String = tex.resource_path
	if not cache_key.is_empty() and _uv_bounds_cache.has(cache_key):
		return _uv_bounds_cache[cache_key] as Rect2
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return Rect2(Vector2.ZERO, Vector2.ONE)
	var tex_size: Vector2 = Vector2(float(img.get_width()), float(img.get_height()))
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return Rect2(Vector2.ZERO, Vector2.ONE)
	var used: Rect2i = img.get_used_rect()
	if not used.has_area():
		return Rect2(Vector2.ZERO, Vector2.ONE)
	var uv_pos: Vector2 = Vector2(float(used.position.x) / tex_size.x, float(used.position.y) / tex_size.y)
	var uv_size: Vector2 = Vector2(float(used.size.x) / tex_size.x, float(used.size.y) / tex_size.y)
	var bounds: Rect2 = Rect2(uv_pos, uv_size)
	if not cache_key.is_empty():
		_uv_bounds_cache[cache_key] = bounds
	return bounds


func _detect_length_and_side_axes(aabb_size: Vector3) -> Vector2i:
	# La altura siempre corresponde al eje vertical Y (1); la longitud y el eje lateral están en X (0) o Z (2).
	var length_ax: int = 0 if aabb_size.x >= aabb_size.z else 2
	var side_ax: int = 2 if length_ax == 0 else 0
	return Vector2i(length_ax, side_ax)


func _collect_mesh_instances(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_mesh_instances(child, out)


func _get_relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			result = (cur as Node3D).transform * result
		cur = cur.get_parent()
	return result
