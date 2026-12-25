class_name Nieve
extends GPUParticles3D
## Copos, o gotas, alrededor de la cámara. Empieza apagada.

const CAJA := Vector3(9, 4, 9)

@export var lluvia := false

var _camara: Camera3D


func _ready() -> void:
	emitting = false
	amount = 3400
	lifetime = 7.0
	preprocess = 7.0
	local_coords = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = CAJA
	m.direction = Vector3(0.7, -1, 0.2)
	m.spread = 14.0
	m.initial_velocity_min = 0.9
	m.initial_velocity_max = 1.7
	m.gravity = Vector3.ZERO
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 3.0
	m.scale_min = 0.5
	m.scale_max = 1.3
	if lluvia:
		amount = 9000
		lifetime = 1.1
		preprocess = 1.1
		m.direction = Vector3(0.18, -1, 0.05)
		m.spread = 1.5
		m.initial_velocity_min = 9.0
		m.initial_velocity_max = 11.0
		m.turbulence_enabled = false
	process_material = m
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.96, 1.0, 0.85)
	mat.albedo_texture = Mancha.redonda([Color.WHITE, Color(1, 1, 1, 0)], [0.35, 1.0])
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var copo := QuadMesh.new()
	copo.size = Vector2.ONE * 0.036
	if lluvia:
		copo.size = Vector2(0.012, 0.4)
		mat.albedo_color = Color(0.8, 0.84, 0.9, 0.6)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	copo.material = mat
	draw_pass_1 = copo
	visibility_aabb = AABB(-CAJA * 2.0, CAJA * 4.0)


func seguir(camara: Camera3D) -> void:
	_camara = camara
	global_position = camara.global_position + Vector3.UP * 3.0
	emitting = true
	restart()


func _process(_delta: float) -> void:
	if _camara:
		global_position = _camara.global_position + Vector3.UP * 3.0
