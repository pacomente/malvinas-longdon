class_name Pilotaje
extends Node3D
## El jugador maneja uno de los aviones de Vuelo: mouse o WASD para subir, bajar y doblar, Shift para más motor.
## La cámara va atrás. El avión se queda en el origen y el mundo corre, como en el resto de esas escenas.

signal se_estrello

const TREPA := 0.42
const LADEA := 1.15
const DOBLA := 0.34
const RATON := 0.0042
## Más abajo de esto pega contra las olas.
const PISO := 2.6

var vuelo: Vuelo
var tablero := TableroVuelo.new()
var activo := false
## Lo que pide el jugador: x a la derecha, y para arriba. De -1 a 1.
var mando := Vector2.ZERO
## Lo usan las pruebas: si no es nulo, maneja esto y no el teclado.
var mando_fijo: Variant = null
## Si no es 0, el avión va solo a esa altura y derecho.
var sostiene := 0.0
## Con cuánta velocidad vuela sin tocar nada, y con todo el motor.
var crucero := Vector2(215.0, 262.0)
## A cuántos metros sobre el mar está el suelo en ese punto del mundo. Sin tierra, 0.
var suelo := Callable()

var _raton := Vector2.ZERO
var _camara := Camera3D.new()
var _capa := CanvasLayer.new()
var _ruido := FastNoiseLite.new()
var _tiempo := 0.0
var _sacude := 0.0
var _mira := Basis.IDENTITY
var _bajo := 0.0
var _rocio: GPUParticles3D
var _surco: GPUParticles3D


func _init(de: Vuelo) -> void:
	vuelo = de


func _ready() -> void:
	_ruido.frequency = 0.5
	_camara.near = 0.3
	_camara.far = 30000.0
	_camara.fov = 58.0
	add_child(_camara)
	_capa.layer = 0
	add_child(_capa)
	_capa.add_child(tablero)
	_capa.hide()
	_rocio = _agua_que_levanta(260, 1.1, 5.5, 0.30)
	_surco = _agua_que_levanta(200, 2.4, 8.0, 0.22)
	Sonidos.temblo.connect(sacudir)


func empezar(cual: int) -> void:
	vuelo.inclina = Vector3.ZERO
	vuelo.giro = Vector3.ZERO
	vuelo.pilotear(cual)
	mando = Vector2.ZERO
	_raton = Vector2.ZERO
	_bajo = 0.0
	_mira = Basis(Vector3.UP, vuelo.rumbo)
	activo = true
	_capa.show()
	_camara.make_current()
	_ver(1.0)


func terminar() -> void:
	activo = false
	vuelo.pilotear(-1)
	vuelo.rumbo = 0.0
	vuelo.giro = Vector3.ZERO
	_rocio.emitting = false
	_surco.emitting = false
	_capa.hide()


func ver_tablero(si: bool) -> void:
	_capa.visible = si


func sacudir(cuanto: float) -> void:
	_sacude = maxf(_sacude, cuanto * (1.0 if Opciones.balanceo else 0.25))


## A cuánto está de lo que tenga abajo.
func sobre_el_suelo() -> float:
	return vuelo.altura - (float(suelo.call(vuelo.lugar())) if suelo.is_valid() else 0.0)


func _unhandled_input(evento: InputEvent) -> void:
	if activo and evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var va := (evento as InputEventMouseMotion).relative * RATON
		_raton = (_raton + Vector2(va.x, -va.y)).limit_length(1.0)


func _pide() -> Vector2:
	if sostiene > 0.0:
		return Vector2(0.0, clampf((sostiene - vuelo.altura) * 0.07 - vuelo.giro.x * 2.5, -1.0, 1.0))
	if mando_fijo != null:
		return mando_fijo
	var teclas := Input.get_vector("izquierda", "derecha", "atras", "adelante")
	var palanca := Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_abajo", "mirar_arriba")
	return (teclas + palanca + _raton).limit_length(1.0)


func _process(delta: float) -> void:
	_tiempo += delta
	if not activo:
		return
	# El mouse suelto vuelve solo al medio
	_raton = _raton.lerp(Vector2.ZERO, 1.0 - exp(-0.9 * delta))
	mando = mando.lerp(_pide(), 1.0 - exp(-5.0 * delta))
	var g := vuelo.giro
	var alto := sobre_el_suelo()
	var trepa := mando.y * TREPA
	# Cerca del agua el avión se resiste a bajar; insistiendo, baja igual
	if trepa < 0.0 and alto < 26.0:
		trepa *= lerpf(0.10, 1.0, smoothstep(5.0, 26.0, alto))
	trepa = maxf(trepa, _loma_adelante() * (1.0 - 0.6 * maxf(-mando.y, 0.0)))
	g.x = lerpf(g.x, trepa, 1.0 - exp(-3.4 * delta))
	g.z = lerpf(g.z, -mando.x * LADEA, 1.0 - exp(-3.6 * delta))
	vuelo.giro = g
	vuelo.rumbo = wrapf(vuelo.rumbo + sin(g.z) * DOBLA * delta, -PI, PI)
	var motor := crucero.y if Input.is_action_pressed("correr") else crucero.x
	vuelo.rapidez = move_toward(vuelo.rapidez, motor, 22.0 * delta)
	vuelo.altura = minf(vuelo.altura + sin(g.x) * vuelo.rapidez * delta, 2400.0)
	alto = sobre_el_suelo()
	vuelo.sacudida = lerpf(2.0, 0.7, smoothstep(8.0, 200.0, alto))
	if alto < PISO:
		sacudir(1.0)
		activo = false
		se_estrello.emit()
	_salpicar(alto)
	_ver(delta)
	tablero.altura = alto
	tablero.rumbo = vuelo.rumbo
	tablero.queue_redraw()


## Una mano con las lomas: si viene una más alta que el avión, lo levanta un poco. De costado a un cerro no alcanza.
func _loma_adelante() -> float:
	var hace_falta := -1.0
	if suelo.is_valid():
		for t: float in [0.5, 1.0, 1.6, 2.3, 3.2, 4.2]:
			var va := vuelo.rapidez * t
			var alto := float(suelo.call(vuelo.lugar() + vuelo.adelante() * va))
			if alto > 0.0:
				hace_falta = maxf(hace_falta, (alto + 12.0 - vuelo.altura) / va)
	return minf(hace_falta * 1.35, TREPA * 1.35)


func _ver(delta: float) -> void:
	var g := vuelo.giro
	var quiere := Basis(Vector3.UP, vuelo.rumbo) * Basis.from_euler(Vector3(g.x * 0.72, 0, g.z * 0.34))
	_mira = _mira.slerp(quiere, 1.0 - exp(-4.2 * delta)).orthonormalized()
	_sacude = maxf(0.0, _sacude - delta / Temblor.SEGUNDOS)
	var bajo := 1.0 - smoothstep(6.0, 45.0, sobre_el_suelo())
	var tiembla := (0.0022 + 0.0050 * bajo) * (1.0 if Opciones.balanceo else 0.25) + 0.03 * _sacude * _sacude
	var t := _tiempo * 9.0
	var b := _mira * Basis.from_euler(Vector3(_ruido.get_noise_2d(t, 0.0), _ruido.get_noise_2d(t, 40.0), _ruido.get_noise_2d(t, 80.0)) * tiembla * 3.0)
	var lugar := b * Vector3(0, 3.5, 17.5)
	# La cámara no se mete en el agua ni en la tierra
	lugar.y = maxf(lugar.y, 2.8 - sobre_el_suelo())
	_camara.global_transform = Transform3D(b * Basis(Vector3.RIGHT, -0.045), lugar)
	_camara.fov = lerpf(58.0, 68.0, smoothstep(crucero.x, crucero.y, vuelo.rapidez)) + 3.0 * bajo


## A ras del agua el avión levanta una cortina atrás.
func _salpicar(alto: float) -> void:
	var sobre_agua := not suelo.is_valid() or float(suelo.call(vuelo.lugar())) <= 0.0
	var cuanto := (1.0 - smoothstep(6.0, 19.0, alto)) if sobre_agua else 0.0
	for p: GPUParticles3D in [_rocio, _surco]:
		p.emitting = cuanto > 0.03
		p.amount_ratio = maxf(cuanto, 0.05)
		p.global_transform = Transform3D(Basis(Vector3.UP, vuelo.rumbo), Vector3(0, -vuelo.altura + 0.4, 0) + vuelo.adelante() * (-9.0 if p == _rocio else -16.0))
		var m := p.process_material as ParticleProcessMaterial
		m.initial_velocity_min = vuelo.rapidez * 0.90
		m.initial_velocity_max = vuelo.rapidez * 1.0


func _agua_que_levanta(cuantas: int, dura: float, ancho: float, tapa: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = dura
	p.local_coords = false
	p.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1.8, 0.2, 5.0)
	m.direction = Vector3(0, 0.035, 1)
	m.spread = 1.6
	m.gravity = Vector3(0, -3.0, 0)
	m.angle_max = 360.0
	m.scale_min = 0.6
	m.scale_max = 1.3
	m.scale_curve = Humareda._curva([Vector2(0, 0.25), Vector2(0.4, 0.9), Vector2(1, 1.5)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.06, 1.0), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(0.86, 0.90, 0.92, tapa)
	p.process_material = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Mancha.humo()
	mat.render_priority = 2
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * ancho
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3(-600, -60, -600), Vector3(1200, 160, 1200))
	add_child(p)
	return p
