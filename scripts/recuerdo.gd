class_name Recuerdo
extends Node3D
## Lo que Martín recuerda en el monte: la cocina de su casa en 1976, a la tarde, con su mamá. Todo cálido y quieto, al revés que Malvinas.
## Se arma lejos del monte, en la misma escena, y se saca al terminar.

const COCINA: PackedScene = preload("res://assets/modelos/cocina.glb")
const MADRE: PackedScene = preload("res://assets/modelos/madre.glb")
const REBOTE: VoxelGIData = preload("res://assets/modelos/cocina_rebote.res")
const MUSICA: AudioStream = preload("res://assets/sonidos/musica_recuerdo.ogg")
const DORADO := Color(1.0, 0.74, 0.46)

var _aire := Environment.new()
var _cara: Cara
var _cabeza: LookAtModifier3D
var _mira := Marker3D.new()
var _musica := AudioStreamPlayer.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(COCINA.instantiate())
	var madre := MADRE.instantiate() as Node3D
	madre.transform = Transform3D(Basis(Vector3(-0.406737, 0, 0.913545), Vector3.UP, Vector3(-0.913545, 0, -0.406737)), Vector3(0.86, 0, -0.3))
	add_child(madre)
	var animador: AnimationPlayer = madre.find_children("*", "AnimationPlayer", true, false)[0]
	var como := animador.get_animation_list()[0]
	animador.get_animation(como).loop_mode = Animation.LOOP_LINEAR
	animador.play(como, -1, 0.8)
	_cara = Cara.en(madre)
	_cara.fuerza = 0.0
	_cara.gesto = "Sonrisa"
	# La sonrisa sola le deja las cejas bajas y parece enojada
	_cara.ademas = {"Enojo": -0.55, "Triste": 0.25}
	add_child(_mira)
	_mira.position = Vector3(0.05, 0.80, -0.55)
	_cabeza = Cuello.en(madre.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	_cabeza.duration = 1.4
	_cabeza.influence = 0.8
	_cabeza.target_node = _cabeza.get_path_to(_mira)
	_iluminar()
	_musica.stream = MUSICA
	_musica.bus = &"Musica"
	add_child(_musica)


func _iluminar() -> void:
	_aire.background_mode = Environment.BG_COLOR
	_aire.background_color = Color(1.0, 0.80, 0.55)
	_aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_aire.ambient_light_color = Color(1.0, 0.76, 0.54)
	_aire.ambient_light_energy = 0.20
	_aire.tonemap_mode = Environment.TONE_MAPPER_ACES
	_aire.tonemap_exposure = 1.05
	_aire.ssao_enabled = true
	_aire.ssao_radius = 0.5
	_aire.ssao_intensity = 2.0
	_aire.glow_enabled = true
	_aire.glow_intensity = 0.9
	_aire.glow_bloom = 0.10
	_aire.glow_hdr_threshold = 0.9
	_aire.adjustment_enabled = true
	_aire.adjustment_saturation = 1.08
	_aire.adjustment_contrast = 1.05
	# El sol bajo de la tarde entra por la ventana
	var sol := SpotLight3D.new()
	sol.light_color = DORADO
	sol.light_energy = 13.0
	sol.light_size = 0.05
	sol.shadow_enabled = true
	sol.shadow_bias = 0.02
	sol.spot_range = 9.0
	sol.spot_angle = 30.0
	add_child(sol)
	sol.look_at_from_position(global_transform * Vector3(-1.75, 2.45, -3.9), global_transform * Vector3(0.35, 0.72, -0.1))
	for datos: Array in [[Vector3(0.0, 2.05, 0.6), 0.75, 5.5, Color(1.0, 0.75, 0.52)], [Vector3(-0.75, 1.5, -1.45), 0.7, 3.0, DORADO]]:
		var l := OmniLight3D.new()
		l.position = datos[0]
		l.light_energy = datos[1]
		l.omni_range = datos[2]
		l.light_color = datos[3]
		l.light_specular = 0.3
		l.light_size = 0.2
		l.shadow_enabled = true
		add_child(l)
	var rebote := VoxelGI.new()
	rebote.position = Vector3(0, 1.35, 0.1)
	rebote.subdiv = VoxelGI.SUBDIV_128
	rebote.size = Vector3(4.2, 3.1, 6.2)
	rebote.data = REBOTE
	add_child(rebote)
	_polvo()


## El polvo que flota en el rayo de sol.
func _polvo() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.7, 0.5, 0.8)
	m.gravity = Vector3.ZERO
	m.direction = Vector3(1, 0.2, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.005
	m.initial_velocity_max = 0.03
	m.scale_min = 0.4
	m.alpha_curve = Aliento.curva([Vector2(0, 0), Vector2(0.3, 1), Vector2(0.7, 1), Vector2(1, 0)])
	var hoja := QuadMesh.new()
	hoja.size = Vector2.ONE * 0.004
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Mancha.redonda([Color.WHITE, Color(1, 1, 1, 0)], [0.2, 1.0])
	mat.albedo_color = Color(1.0, 0.80, 0.5, 0.55)
	hoja.material = mat
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.process_material = m
	p.draw_pass_1 = hoja
	p.position = Vector3(-0.3, 1.25, -0.8)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Los tres planos: la mesa, ella que levanta la vista, y la sonrisa.
func pasar(camara: Cine, espera: Callable) -> void:
	camara.environment = _aire
	var pulso := camara.pulso
	camara.pulso = 0.5
	_musica.volume_db = -30.0
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -7.0, 1.6)
	camara.plano(_en(-0.62, 1.10, 0.42), _en(0.12, 0.79, -0.62), 34.0, _en(0.12, 0.80, -0.55), 5.5, _en(-0.45, 1.08, 0.36))
	await espera.call(4.6)
	camara.plano(_en(-0.40, 1.20, 0.22), _en(0.78, 1.08, -0.32), 36.0, _en(0.74, 1.14, -0.33), 9.0, _en(-0.24, 1.19, 0.15))
	await espera.call(1.7)
	# Levanta la vista, y es a él a quien mira
	_mira.position = Vector3(-0.35, 1.22, 0.20)
	await espera.call(1.3)
	create_tween().tween_property(_cara, "fuerza", 1.0, 1.5)
	await espera.call(5.0)
	camara.pulso = pulso


## La música queda sonando un momento sobre la cara de Martín, y se va.
func terminar(camara: Cine) -> void:
	camara.environment = null
	for n in get_children():
		if n is Light3D or n is VoxelGI or n is GPUParticles3D:
			(n as Node3D).hide()
	var t := create_tween()
	t.tween_property(_musica, "volume_db", -46.0, 5.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(queue_free)


func _en(x: float, y: float, z: float) -> Vector3:
	return global_transform * Vector3(x, y, z)
