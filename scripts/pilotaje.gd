class_name Pilotaje
extends Node3D
## El jugador maneja uno de los aviones de Vuelo: mouse o WASD para subir, bajar y doblar, Shift para más motor.
## La cámara va atrás. El avión se queda en el origen y el mundo corre, como en el resto de esas escenas.

signal se_estrello

## La vista que eligió el jugador queda para el próximo vuelo. Se cambia con V.
static var adentro := true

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

## Cuántas veces pesa lo que pesa.
var carga := 1.0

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
var _cabina: Cabina
## Cómo estaba la imagen antes de volar.
var _habia_taa := false
var _habia_ssao := false
var _cabeza := Vector3.ZERO
var ruidos: RuidosVuelo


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
	_rocio = agua_que_levanta(260, 1.1, 5.5, 0.30)
	_surco = agua_que_levanta(200, 2.4, 8.0, 0.22)
	add_child(_rocio)
	add_child(_surco)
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
	if ruidos == null:
		ruidos = RuidosVuelo.new()
		ruidos.vuelo = vuelo
		ruidos.tablero = tablero
		ruidos.crucero = crucero
		add_child(ruidos)
	_nitido(true)
	mirar_desde(adentro)
	_ver(1.0)


## Si se vuelve al menú en pleno vuelo, la imagen no puede quedar como en el aire.
func _exit_tree() -> void:
	if activo:
		activo = false
		_nitido(false)


func terminar() -> void:
	activo = false
	_nitido(false)
	if ruidos:
		ruidos.queue_free()
		ruidos = null
	if _cabina:
		vuelo.vaciar_cabina(vuelo.mio, false)
		_cabina.queue_free()
		_cabina = null
	vuelo.pilotear(-1)
	vuelo.rumbo = 0.0
	vuelo.giro = Vector3.ZERO
	_rocio.emitting = false
	_surco.emitting = false
	_capa.hide()


## A esta velocidad, el promedio entre cuadros borronea el suelo y el mar: volando se suavizan los bordes de otra manera.
func _nitido(si: bool) -> void:
	var v := get_viewport()
	if si:
		_habia_taa = _habia_taa or v.use_taa
	v.use_taa = _habia_taa and not si
	# La sombra de los rincones volando no se nota, y obliga a la placa a calcular la tierra y el mar dos veces por cuadro
	if si:
		_habia_ssao = _habia_ssao or vuelo.aire.ssao_enabled
	vuelo.aire.ssao_enabled = _habia_ssao and not si
	v.msaa_3d = Rendimiento.muestras_volando() if si else Viewport.MSAA_DISABLED
	v.screen_space_aa = Rendimiento.suavizado_rapido(si)
	# Al último: al bajar, Rendimiento aplica los ajustes que quedaron esperando
	Rendimiento.volando = si


## Desde los ojos del piloto, o desde atrás del avión.
func mirar_desde(cabina: bool) -> void:
	if cabina and _cabina == null:
		_cabina = Cabina.new()
		_cabina.con_marcos = not vuelo.trae_marcos
		vuelo.avion(vuelo.mio).add_child(_cabina)
		_cabina.position = vuelo.ojos
	if _cabina:
		_cabina.visible = cabina
		_cabina.instrumentos.render_target_update_mode = SubViewport.UPDATE_ALWAYS if cabina else SubViewport.UPDATE_DISABLED
		vuelo.vaciar_cabina(vuelo.mio, cabina)
	if ruidos:
		ruidos.adentro = cabina
	_camara.near = 0.06 if cabina else 0.3
	tablero.en_cabina = cabina


func ver_tablero(si: bool) -> void:
	_capa.visible = si


func sacudir(cuanto: float) -> void:
	_sacude = maxf(_sacude, cuanto * (1.0 if Opciones.balanceo else 0.25))


## A cuánto está de lo que tenga abajo.
func sobre_el_suelo() -> float:
	return vuelo.altura - (float(suelo.call(vuelo.lugar())) if suelo.is_valid() else 0.0)


func _unhandled_input(evento: InputEvent) -> void:
	if activo and evento.is_action_pressed("vista"):
		adentro = not adentro
		mirar_desde(adentro)
		get_viewport().set_input_as_handled()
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
	var antes := g.x
	g.x = lerpf(g.x, trepa, 1.0 - exp(-3.4 * delta))
	g.z = lerpf(g.z, -mando.x * LADEA, 1.0 - exp(-3.6 * delta))
	vuelo.giro = g
	vuelo.rumbo = wrapf(vuelo.rumbo + sin(g.z) * DOBLA * delta, -PI, PI)
	var motor := crucero.y if Input.is_action_pressed("correr") else crucero.x
	vuelo.rapidez = move_toward(vuelo.rapidez, motor, 22.0 * delta)
	vuelo.altura = minf(vuelo.altura + sin(g.x) * vuelo.rapidez * delta, 2400.0)
	alto = sobre_el_suelo()
	# Las fuerzas G: lo que tira la trompa más lo que aprieta el viraje
	var tira := (g.x - antes) / maxf(delta, 0.001) * vuelo.rapidez / 9.8 * 0.5 + 1.0 / maxf(cos(g.z), 0.35)
	carga = lerpf(carga, clampf(tira, -2.0, 8.0), 1.0 - exp(-4.0 * delta))
	ruidos.carga = carga
	ruidos.alto = alto
	vuelo.sacudida = lerpf(2.0, 0.7, smoothstep(8.0, 200.0, alto))
	if alto < PISO:
		sacudir(1.0)
		activo = false
		se_estrello.emit()
	vuelo.mover_mandos(mando)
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
	if _cabina and _cabina.visible:
		_ver_de_adentro(tiembla, t, bajo, delta)
		return
	var lugar := b * Vector3(0, 3.5, 17.5)
	# La cámara no se mete en el agua ni en la tierra
	lugar.y = maxf(lugar.y, 2.8 - sobre_el_suelo())
	_camara.global_transform = Transform3D(b * Basis(Vector3.RIGHT, -0.045), lugar)
	_camara.fov = lerpf(58.0, 68.0, smoothstep(crucero.x, crucero.y, vuelo.rapidez)) + 3.0 * bajo


## La cabeza va con el avión, pero llega un poco tarde y se aplasta cuando el avión tira.
func _ver_de_adentro(tiembla: float, t: float, bajo: float, delta: float) -> void:
	var a := vuelo.avion(vuelo.mio).global_transform
	var suave := 1.0 if Opciones.balanceo else 0.3
	var tira := Vector3(mando.x * 0.022, -maxf(mando.y, 0.0) * 0.020 + minf(mando.y, 0.0) * -0.012, mando.y * 0.010) * suave
	tira += Vector3(_ruido.get_noise_2d(t * 1.5, 120.0), _ruido.get_noise_2d(t * 1.5, 160.0), 0) * (0.003 + 0.004 * bajo + 0.03 * _sacude * _sacude) * suave
	_cabeza = _cabeza.lerp(tira, 1.0 - exp(-7.0 * delta))
	# Mira hacia donde dobla
	var gira := Vector3(-0.055 + mando.y * 0.05, -mando.x * 0.13, mando.x * 0.045) * suave
	gira += Vector3(_ruido.get_noise_2d(t, 0.0), _ruido.get_noise_2d(t, 40.0), _ruido.get_noise_2d(t, 80.0)) * tiembla * 1.6
	_camara.global_transform = a * Transform3D(Basis.from_euler(gira), vuelo.ojos + _cabeza)
	_camara.fov = lerpf(66.0, 72.0, smoothstep(crucero.x, crucero.y, vuelo.rapidez))
	_cabina.instrumentos.dano = tablero.dano
	_cabina.instrumentos.visto = tablero.visto
	_cabina.instrumentos.misil = tablero.misil < 6000.0
	_cabina.seguir(vuelo, mando, sobre_el_suelo(), crucero, delta)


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


static func agua_que_levanta(cuantas: int, dura: float, ancho: float, tapa: float) -> GPUParticles3D:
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
	return p
