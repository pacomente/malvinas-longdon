class_name Humareda
extends GPUParticles3D
## Una columna de humo negro que sube y se dobla con el viento.

@export var alto := 60.0
@export var ancho := 6.0
@export var color := Color(0.06, 0.058, 0.058, 0.5)
## Para dónde la lleva el viento, en metros por segundo.
@export var viento := Vector3(2.2, 0, 0.6)


func _ready() -> void:
	var sube := alto / 14.0
	amount = 120
	lifetime = 16.0
	preprocess = 16.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = ancho * 0.2
	m.direction = Vector3.UP
	m.spread = 7.0
	m.initial_velocity_min = sube * 0.8
	m.initial_velocity_max = sube * 1.15
	m.gravity = viento * 0.12
	m.angle_max = 360.0
	m.angular_velocity_min = -8.0
	m.angular_velocity_max = 8.0
	m.scale_curve = _curva([Vector2(0, 0.25), Vector2(0.35, 0.8), Vector2(1, 2.0)])
	m.alpha_curve = _curva([Vector2(0, 0), Vector2(0.06, 1), Vector2(0.5, 0.65), Vector2(1, 0)])
	m.color = color
	process_material = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Mancha.humo()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * ancho * 1.9
	cuadro.material = mat
	draw_pass_1 = cuadro
	visibility_aabb = AABB(Vector3(-alto, -5, -alto), Vector3(alto * 2, alto * 2, alto * 2))


static func _curva(puntos: Array[Vector2]) -> CurveTexture:
	var curva := Curve.new()
	curva.max_value = 2.0
	for p in puntos:
		curva.add_point(p)
	var textura := CurveTexture.new()
	textura.curve = curva
	return textura
