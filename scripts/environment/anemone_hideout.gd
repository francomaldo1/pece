class_name AnemoneHideout
extends Area2D

## Anémona segura en el plano jugable con tentáculos frontales opacos que ocultan
## físicamente al jugador y activan su estado de inmunidad temporal.

const SWAY_SHADER: Shader = preload("res://assets/shaders/underwater_sway.gdshader")

const IDLE_SWAY_SPEED: float = 1.62
const OCCUPIED_SWAY_SPEED: float = 2.45
const IDLE_SWAY_STRENGTH: float = 0.064
const OCCUPIED_SWAY_STRENGTH: float = 0.098
const IDLE_VERTEX_SWAY: float = 28.0
const OCCUPIED_VERTEX_SWAY: float = 44.0
const IDLE_TENTACLE_WAVE: float = 0.72
const OCCUPIED_TENTACLE_WAVE: float = 0.95
const BACK_TINT: Color = Color(0.54, 0.66, 0.78, 1.0)
const FRONT_IDLE_TINT: Color = Color(0.86, 0.95, 1.0, 1.0)
const FRONT_OCCUPIED_TINT: Color = Color(0.95, 0.99, 1.0, 1.0)

var _back_mat: ShaderMaterial
var _front_mat: ShaderMaterial
var _occupant_count: int = 0
var _activity: float = 0.0
var _enter_impulse: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func setup(tex: Texture2D, base_pos: Vector2, prop_scale: Vector2, phase: float) -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	var tex_size: Vector2 = tex.get_size() if tex != null else Vector2(480.0, 300.0)
	var rendered_w: float = tex_size.x * absf(prop_scale.x)
	var rendered_h: float = tex_size.y * absf(prop_scale.y)
	position = Vector2(base_pos.x, base_pos.y - rendered_h * 0.45)

	var back_sprite: Sprite2D = Sprite2D.new()
	back_sprite.name = "BackTentacles"
	back_sprite.texture = tex
	back_sprite.centered = true
	back_sprite.position = Vector2.ZERO
	back_sprite.scale = prop_scale
	back_sprite.z_as_relative = false
	back_sprite.z_index = -2

	_back_mat = ShaderMaterial.new()
	_back_mat.shader = SWAY_SHADER
	_back_mat.set_shader_parameter("sway_speed", IDLE_SWAY_SPEED * 0.92)
	_back_mat.set_shader_parameter("sway_strength", IDLE_SWAY_STRENGTH * 0.85)
	_back_mat.set_shader_parameter("sway_frequency", 3.8)
	_back_mat.set_shader_parameter("vertex_sway_px", IDLE_VERTEX_SWAY * 0.85)
	_back_mat.set_shader_parameter("phase_offset", phase)
	_back_mat.set_shader_parameter("tentacle_wave", IDLE_TENTACLE_WAVE)
	_back_mat.set_shader_parameter("blur_radius", 0.0)
	_back_mat.set_shader_parameter("tint_color", BACK_TINT)
	back_sprite.material = _back_mat
	add_child(back_sprite)

	var front_sprite: Sprite2D = Sprite2D.new()
	front_sprite.name = "FrontTentacles"
	front_sprite.texture = tex
	front_sprite.centered = true
	front_sprite.position = Vector2(0.0, 4.0)
	front_sprite.scale = Vector2(prop_scale.x * 0.98, prop_scale.y * 0.98)
	front_sprite.z_as_relative = false
	front_sprite.z_index = 4

	_front_mat = ShaderMaterial.new()
	_front_mat.shader = SWAY_SHADER
	_front_mat.set_shader_parameter("sway_speed", IDLE_SWAY_SPEED)
	_front_mat.set_shader_parameter("sway_strength", IDLE_SWAY_STRENGTH)
	_front_mat.set_shader_parameter("sway_frequency", 3.8)
	_front_mat.set_shader_parameter("vertex_sway_px", IDLE_VERTEX_SWAY)
	_front_mat.set_shader_parameter("phase_offset", phase + 0.55)
	_front_mat.set_shader_parameter("tentacle_wave", IDLE_TENTACLE_WAVE)
	_front_mat.set_shader_parameter("blur_radius", 0.0)
	_front_mat.set_shader_parameter("tint_color", FRONT_IDLE_TINT)
	front_sprite.material = _front_mat
	add_child(front_sprite)

	var col_shape: CollisionShape2D = CollisionShape2D.new()
	col_shape.name = "HideoutZone"
	col_shape.position = Vector2(0.0, 4.0)
	col_shape.rotation = PI * 0.5
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = clampf(rendered_h * 0.28, 36.0, 62.0)
	capsule.height = clampf(rendered_w * 0.56, 130.0, 210.0)
	col_shape.shape = capsule
	add_child(col_shape)


func _process(delta: float) -> void:
	if _back_mat == null or _front_mat == null:
		return

	_enter_impulse = maxf(0.0, _enter_impulse - delta * 2.2)
	var target_act: float = 1.0 if _occupant_count > 0 else 0.0
	_activity = lerpf(_activity, target_act, 1.0 - exp(-7.5 * delta))
	var drive: float = clampf(_activity + _enter_impulse * 0.45, 0.0, 1.35)

	var spd: float = lerpf(IDLE_SWAY_SPEED, OCCUPIED_SWAY_SPEED, drive)
	var amp: float = lerpf(IDLE_SWAY_STRENGTH, OCCUPIED_SWAY_STRENGTH, drive)
	var vtx: float = lerpf(IDLE_VERTEX_SWAY, OCCUPIED_VERTEX_SWAY, drive)
	var wave: float = lerpf(IDLE_TENTACLE_WAVE, OCCUPIED_TENTACLE_WAVE, clampf(drive, 0.0, 1.0))

	_back_mat.set_shader_parameter("sway_speed", spd * 0.92)
	_back_mat.set_shader_parameter("sway_strength", amp * 0.85)
	_back_mat.set_shader_parameter("vertex_sway_px", vtx * 0.85)
	_back_mat.set_shader_parameter("tentacle_wave", wave)

	_front_mat.set_shader_parameter("sway_speed", spd)
	_front_mat.set_shader_parameter("sway_strength", amp)
	_front_mat.set_shader_parameter("vertex_sway_px", vtx)
	_front_mat.set_shader_parameter("tentacle_wave", wave)
	_front_mat.set_shader_parameter("tint_color", FRONT_IDLE_TINT.lerp(FRONT_OCCUPIED_TINT, clampf(_activity, 0.0, 1.0)))


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerFish:
		var player: PlayerFish = body as PlayerFish
		_occupant_count += 1
		_enter_impulse = 1.0
		player.enter_hideout(self)


func _on_body_exited(body: Node2D) -> void:
	if body is PlayerFish:
		var player: PlayerFish = body as PlayerFish
		_occupant_count = maxi(0, _occupant_count - 1)
		player.exit_hideout(self)
