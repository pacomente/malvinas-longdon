class_name Espera
extends Node3D
## El comienzo: Martín, Beto y Ramón apretados en el pozo, a oscuras y muertos de frío, hasta que alguien pisa una mina.
## Se puede mirar alrededor. Con Espacio se saltea.

signal termino

## Dónde se acurruca cada uno, respecto del centro del pozo.
const LUGARES := {"Beto": Vector3(-0.62, 0, -0.42), "Ramón": Vector3(0.60, 0, -0.62)}
const MARTIN := Vector3(0.05, 0, 0.62)
## Segundos entre un soplido y el siguiente.
const RESPIRA := 1.7
## Cuánto tiembla el cuerpo, en metros, y cuántas veces por segundo.
const TIRITA := 0.004
const VAIVEN := 11.0
## El temblor viene de a oleadas de estos segundos.
const ESCALOFRIO := 3.4

var martin: Combatiente
var companeros: Array[Companero] = []

var _tiempo := 0.0
var _cortada := false
var _luz := OmniLight3D.new()
## Unas brasas en una lata, con las que se calientan las manos. Cuando hay que hacer silencio, la tapan.
var _brasas := OmniLight3D.new()
var _brillo := 1.9
## Cuándo sopla de nuevo cada uno. La clave null es Martín.
var _soplos := {}


func _ready() -> void:
	_luz.light_color = Color(0.50, 0.72, 0.88)
	_luz.light_energy = 0.9
	_luz.omni_range = 4.5
	_luz.position = Vector3(-0.5, 2.1, 0.7)
	add_child(_luz)
	_poner_lata()
	martin.global_position += MARTIN
	martin.reset_physics_interpolation()
	martin.ponerse(Recluta.Postura.AGACHADO)
	martin._ojos.rotation.x = -0.12
	_soplos[null] = 1.0
	for c in companeros:
		if c.nombre in LUGARES:
			c.acurrucarse(global_position + LUGARES[c.nombre] + Vector3.UP * (c.ataque.suelo_en(global_position + LUGARES[c.nombre]) - global_position.y), global_position + MARTIN * 0.6)
			_soplos[c] = randf_range(0.3, 1.5)
	Sonidos.bucle(&"respira_temblando", 2.0)


func _process(delta: float) -> void:
	_tiempo += delta
	var fuerza := pow(maxf(0.0, sin(_tiempo * TAU / ESCALOFRIO)), 2.0) * TIRITA + TIRITA * 0.25
	for quien: Variant in _soplos:
		if quien:
			var desfase: float = (quien as Companero).position.x * 9.0
			(quien as Companero).temblar(Vector3(sin(_tiempo * VAIVEN * TAU + desfase), sin(_tiempo * VAIVEN * 4.3 + desfase) * 0.5, 0) * fuerza)
		_soplos[quien] -= delta
		if _soplos[quien] <= 0.0:
			_soplos[quien] = RESPIRA * randf_range(0.8, 1.3)
			_soplar(quien)
	_brasas.light_energy = _brillo * (0.8 + 0.2 * sin(_tiempo * 7.3) * sin(_tiempo * 4.1) + 0.12 * sin(_tiempo * 19.0))
	var camara := martin.camara()
	var alcance := 1.0 if Opciones.balanceo else 0.2
	camara.h_offset = sin(_tiempo * VAIVEN * TAU) * fuerza * 0.35 * alcance
	camara.v_offset = sin(_tiempo * VAIVEN * 4.3 + 1.0) * fuerza * 0.35 * alcance + sin(_tiempo * TAU / RESPIRA) * 0.004 * alcance


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("saltar"):
		cortar()
		get_viewport().set_input_as_handled()


## Lo que falta no se ve: explota ya.
func cortar() -> void:
	_cortada = true
	termino.emit()


func cortada() -> bool:
	return _cortada


## Espera esos segundos, o menos si la saltean.
func pasar(segundos: float) -> void:
	if _cortada:
		return
	var reloj := get_tree().create_timer(segundos, false)
	reloj.timeout.connect(termino.emit)
	await termino
	if reloj.timeout.is_connected(termino.emit):
		reloj.timeout.disconnect(termino.emit)


## La charla entera. Después de cada parte, el silencio dura más.
func vivir(dialogo: Dialogo) -> void:
	for parte: Array in [["espera_1", 3.5], ["espera_2", 3.0], ["espera_3", 4.2], ["espera_4", 0.2]]:
		if _cortada:
			return
		dialogo.empezar(parte[0])
		while dialogo.activo() and not _cortada:
			await get_tree().process_frame
		if parte[0] == "espera_1":
			Sonidos.tocar_en(&"se_frota_las_manos", global_position + LUGARES["Ramón"])
		elif parte[0] == "espera_3":
			create_tween().tween_property(self, "_brillo", 0.0, 0.7)
			# Aguantan la respiración para escuchar
			Sonidos.parar(&"respira_temblando", 0.4)
			for quien: Variant in _soplos:
				_soplos[quien] = 30.0
		await pasar(parte[1])


## Se acabó la calma: cada uno a su puesto.
func soltar() -> void:
	Sonidos.parar(&"respira_temblando", 0.2)
	martin.camara().h_offset = 0.0
	martin.camara().v_offset = 0.0
	for quien: Variant in _soplos:
		if quien:
			(quien as Companero).a_su_puesto()
	queue_free()


func _poner_lata() -> void:
	var lata := MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.075
	tubo.bottom_radius = 0.075
	tubo.height = 0.13
	tubo.cap_top = false
	lata.mesh = tubo
	var chapa := StandardMaterial3D.new()
	chapa.albedo_color = Color(0.16, 0.13, 0.10)
	chapa.metallic = 0.6
	chapa.roughness = 0.7
	chapa.cull_mode = BaseMaterial3D.CULL_DISABLED
	lata.material_override = chapa
	lata.position = Vector3(0.02, 0.07, -0.16)
	lata.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lata)
	_brasas.light_color = Color(1.0, 0.42, 0.13)
	_brasas.omni_range = 2.6
	_brasas.omni_attenuation = 1.3
	_brasas.shadow_enabled = true
	_brasas.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_brasas.light_size = 0.05
	_brasas.position = lata.position + Vector3.UP * 0.24
	add_child(_brasas)


## Una bocanada de vapor que se lleva el viento.
func _soplar(quien: Companero) -> void:
	var camara := martin.camara()
	var desde := quien.boca() if quien else camara.global_position + camara.global_basis * Vector3(0, -0.13, -0.16)
	var hacia := -quien.global_basis.z if quien else -camara.global_basis.z
	var m := ParticleProcessMaterial.new()
	m.direction = hacia + Vector3.DOWN * 0.7
	m.spread = 17.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.8
	m.damping_min = 0.5
	m.damping_max = 0.8
	m.gravity = Vector3(0.22, 0.10, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.8
	m.scale_max = 1.9
	m.scale_curve = _curva([Vector2(0, 0.25), Vector2(0.4, 0.8), Vector2(1, 1)])
	m.alpha_curve = _curva([Vector2(0, 0), Vector2(0.15, 1), Vector2(1, 0)])
	m.color = Color(0.80, 0.88, 0.95, 0.075 if quien else 0.05)
	m.anim_offset_min = 0.6
	m.anim_offset_max = 0.9
	m.anim_speed_min = 0.0
	m.anim_speed_max = 0.1
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * 0.19
	var mat := Mancha.animado(Mancha.HUMO)
	mat.proximity_fade_distance = 0.08
	cuadro.material = mat
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 0.72
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = m
	p.draw_pass_1 = cuadro
	p.finished.connect(p.queue_free)
	add_child(p)
	p.global_position = desde
	p.emitting = true


func _curva(puntos: Array[Vector2]) -> CurveTexture:
	var curva := Curve.new()
	for punto in puntos:
		curva.add_point(punto)
	var textura := CurveTexture.new()
	textura.curve = curva
	return textura
