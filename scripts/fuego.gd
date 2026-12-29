class_name Fuego
extends Node3D
## Algo que quedó ardiendo en la ladera: llamas, una columna de humo y su luz, que tiembla.

var medida := 1.0

var _luz := OmniLight3D.new()
var _tiempo := randf() * 9.0


static func en(mundo: Node3D, donde: Vector3, de_tamano := 1.0) -> Fuego:
	var nuevo := Fuego.new()
	nuevo.medida = de_tamano
	nuevo.position = donde
	mundo.add_child(nuevo)
	return nuevo


func _ready() -> void:
	_luz.light_color = Color(1.0, 0.46, 0.16)
	_luz.omni_range = 16.0 * medida
	_luz.light_volumetric_fog_energy = 2.0
	_luz.position.y = 1.0 * medida
	add_child(_luz)
	_soltar(Mancha.FUEGO, 9, 0.9, 1.9, Vector2(0.9, 2.0), Vector2(0.04, 0.16), 0.22, Color(2.4, 1.7, 1.2, 0.9), false)
	# Muchas bocanadas encimadas: con pocas, contra el cielo claro se ven bolas sueltas
	_soltar(Mancha.BOCANADAS, 44, 9.0, 3.4, Vector2(1.3, 2.0), Vector2(0.0, 1.0), 0.0, Color(0.10, 0.095, 0.09, 0.34), true)


func _process(delta: float) -> void:
	_tiempo += delta
	_luz.light_energy = 3.2 * medida * (1.0 + 0.22 * sin(_tiempo * 9.1) * sin(_tiempo * 5.3) + 0.12 * sin(_tiempo * 23.0))


func _soltar(hoja: Texture2D, cuantas: int, duran: float, ancho: float, sube: Vector2, cuadros: Vector2, pasan: float, color: Color, humo: bool) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.35 * medida
	m.direction = Vector3(0.25 if humo else 0.05, 1, 0)
	m.spread = 9.0
	m.initial_velocity_min = sube.x * medida
	m.initial_velocity_max = sube.y * medida
	# El viento acuesta el humo
	m.gravity = Vector3(0.45, 0.05, 0.1) if humo else Vector3(0.3, 0.4, 0)
	m.angle_min = -180.0 if humo else -25.0
	m.angle_max = 180.0 if humo else 25.0
	m.scale_min = 0.6
	m.scale_max = 1.25
	m.color = color
	m.anim_offset_min = cuadros.x
	m.anim_offset_max = cuadros.y
	m.anim_speed_min = pasan * 0.8
	m.anim_speed_max = pasan
	var crece := Curve.new()
	var alfa := Curve.new()
	for punto: Vector2 in [Vector2(0, 0.25 if humo else 0.35), Vector2(1, 1.0 if humo else 0.6)]:
		crece.add_point(punto)
	for punto: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(1, 0)]:
		alfa.add_point(punto)
	var textura_crece := CurveTexture.new()
	textura_crece.curve = crece
	m.scale_curve = textura_crece
	var textura_alfa := CurveTexture.new()
	textura_alfa.curve = alfa
	m.alpha_curve = textura_alfa
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * ancho * medida
	cuadro.material = Mancha.animado(hoja, humo, 2 if humo else Mancha.HOJA)
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = duran
	p.preprocess = duran
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -1, -6) * medida, Vector3(30, 30, 18) * medida)
	p.process_material = m
	p.draw_pass_1 = cuadro
	p.position.y = (0.55 if not humo else 1.4) * medida
	add_child(p)
