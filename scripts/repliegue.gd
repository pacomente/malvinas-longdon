class_name Repliegue
extends Capitulo
## El repliegue: al amanecer bajan de Longdon hacia Puerto Argentino. Martín lleva a Ramón del hombro.
## Los tapan con artillería tres veces, y hay que llegar a las piedras antes de que corrijan el tiro.

const TITULO := "12 de junio de 1982, al amanecer"
const SIGUE := "res://escenas/final_pueblo.tscn"
const OBJETIVO := "Llevá a Ramón hasta el pueblo"

## Metros recorridos donde empieza cada bombardeo, y dónde están las piedras para cubrirse.
const BOMBARDEOS: Array[Vector2] = [Vector2(27, 40), Vector2(67, 80), Vector2(101, 114)]
## Cuánto tiene para llegar, contra lo que tardaría caminando derecho.
const HOLGURA := 1.5
const A_CUBIERTO := 3.4
const CAEN_CERCA := 5
## En qué piedras descansan.
const DESCANSO := 1
const LOMA := 143.0
const COSTADO := 9.0
const VISTA := 2500.0

## Cuánto lo frena la carga según lo que dejó.
const SOLTURA := {"Nada": 0.64, "Fusil": 0.82, "Mochila": 0.82}

## Cuántos bombardeos pasó.
var tramo := 0
var bombardeando := false
var terminado := false

var _herido: Herido
var _atras := 0.0
var _charlas := {10.0: "camino_1", 52.0: "camino_2", 92.0: "camino_3", 128.0: "camino_4"}

@onready var _ramon: Caminante = $Ramon
@onready var _beto: Caminante = $Beto
@onready var _sosa: Caminante = $Sosa


## Por dónde pasa la huella. La misma cuenta que hace generar_huella.py.
static func medio(recorrido: float) -> float:
	return 5.0 * sin(recorrido / 23.0) + 2.2 * sin(recorrido / 11.0)


static func en_la_huella(recorrido: float, costado := 0.0) -> Vector3:
	return Vector3(medio(recorrido) + costado, 0, -recorrido)


func _ready() -> void:
	preparar([])
	Sonidos.temblo.connect(_sacudir)
	for c: Caminante in [_ramon, _beto, _sosa]:
		_dialogo.lugares[c.nombre] = c
	# Los choques del terreno se pueden consultar recién después de dos pasos de física
	for i in 2:
		await get_tree().physics_frame
	_poner_martin(0.0)
	_ramon.poner_en(en_la_huella(2.2, -0.9), -2.2)
	_beto.poner_en(en_la_huella(4.4, 1.5), PI)
	_sosa.poner_en(en_la_huella(3.4, -2.6), -2.4)
	for i in 4:
		($Otros.get_child(i) as Caminante).poner_en(en_la_huella(26.0 + i * 7.0, 0.8 if i % 2 else -0.7))
	$Camion.position.y = _beto.suelo_en($Camion.position) - 0.18
	_ramon.sentarse()
	# Beto no se olvida de a quién cubrió Martín
	var cubrio := Decisiones.leer(Decisiones.A_QUIEN_CUBRIO)
	if cubrio in ["Beto", "Ramon"]:
		_charlas[46.0] = "aviso_beto" if cubrio == "Beto" else "aviso_ramon"
	if not has_meta("quieto"):
		_despertar()


func _poner_martin(recorrido: float) -> void:
	var donde := en_la_huella(recorrido)
	donde.y = _beto.suelo_en(donde) + 0.05
	_jugador.global_position = donde
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(Basis.looking_at(en_la_huella(recorrido + 6.0) - en_la_huella(recorrido)))
	_jugador.reset_physics_interpolation()


func recorrido() -> float:
	return -_jugador.global_position.z


# --- Cómo empieza

func _despertar() -> void:
	_jugador.libre = false
	_jugador.camara().near = 0.05
	_jugador.camara().far = VISTA
	_jugador.altura_ojos = 0.6
	var ya_despierto := Decisiones.viene_del_amanecer
	Decisiones.viene_del_amanecer = false
	Sonidos.bucle(&"viento_suave", 5.0)
	Sonidos.antes_del_ataque()
	if not ya_despierto:
		Sonidos.tocar(&"zumbido_oido")
		await _esperar(2.0)
		await _decir("despierta_1")
		_pantalla.mostrar_titulo(TITULO)
		await _esperar(2.6)
	await _pantalla.abrir_telon(3.0)
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 2.2).set_trans(Tween.TRANS_SINE)
	_jugador.girar_hacia(_sosa.global_position + Vector3.UP * 1.4)
	await _decir("orden_1")
	_jugador.girar_hacia(_ramon.global_position + Vector3.UP * 0.7)
	await _decir("ramon_1")
	await _elegir_que_dejar("deja_1")
	_pantalla.mostrar_objetivo("Levantá a Ramón")
	_jugador.libre = true
	_esperar_a_ramon()


## Qué suelta para poder llevarlo. La respuesta vuelve en los capítulos que siguen.
func _elegir_que_dejar(id: String) -> void:
	_dialogo.elegida.connect(func(cual: int) -> void:
		Decisiones.guardar(Decisiones.QUE_DEJO, ["Fusil", "Mochila", "Nada"][cual]), CONNECT_ONE_SHOT)
	await _decir(id)
	_jugador.soltura = SOLTURA[Decisiones.leer(Decisiones.QUE_DEJO)]


func _esperar_a_ramon() -> void:
	_herido = Herido.new()
	_herido.quien = _ramon.nombre
	_herido.levantado.connect(_levantar)
	add_child(_herido)
	_herido.global_transform = _ramon.global_transform


func _levantar() -> void:
	_herido.queue_free()
	_ramon.apoyarse_en(_jugador)
	_pantalla.mostrar_objetivo(OBJETIVO)
	_dialogo.empezar("levanta_1")
	_guiar()
	for i in $Otros.get_child_count():
		var lejos: Array[Vector3] = []
		for d in range(40 + i * 7, 175, 6):
			lejos.append(en_la_huella(d, 0.8 if i % 2 else -0.7))
		($Otros.get_child(i) as Caminante).ir_por(PackedVector3Array(lejos), 1.0 + i * 0.05)


# --- El camino

## Beto y Sosa van adelante, sin alejarse.
func _guiar() -> void:
	while not terminado:
		await _esperar(0.4)
		if bombardeando or _ramon.modo != Caminante.Modo.DEL_HOMBRO:
			continue
		for c: Caminante in [_beto, _sosa]:
			var suyo := -c.global_position.z
			var meta := recorrido() + (5.5 if c == _beto else 7.5)
			if suyo < meta and suyo < 158.0:
				c.ir_a(en_la_huella(suyo + 2.4, 1.2 if c == _beto else -1.3), clampf(0.9 + (meta - suyo) * 0.25, 0.9, 2.1))
			elif c.modo == Caminante.Modo.QUIETO:
				c.mirar_a(_jugador.global_position)


func _physics_process(_delta: float) -> void:
	if terminado:
		return
	# No se aleja de la huella ni vuelve atrás
	var d := recorrido()
	_atras = maxf(_atras, d - 6.0)
	var en := _jugador.global_position
	en.x = clampf(en.x, medio(d) - COSTADO, medio(d) + COSTADO)
	en.z = minf(en.z, -_atras + 2.0)
	if en != _jugador.global_position:
		_jugador.global_position = en
	if _ramon.modo != Caminante.Modo.DEL_HOMBRO or bombardeando:
		return
	if tramo < BOMBARDEOS.size() and d > BOMBARDEOS[tramo].x:
		_bombardear()
	elif tramo == BOMBARDEOS.size() and d > LOMA:
		_ver_el_pueblo()
	elif not _dialogo.activo():
		for donde: float in _charlas:
			if d > donde:
				_dialogo.empezar(_charlas[donde])
				_charlas.erase(donde)
				break


# --- La artillería

func a_cubierto() -> bool:
	var piedra := en_la_huella(BOMBARDEOS[tramo].y)
	return absf(recorrido() - BOMBARDEOS[tramo].y) < A_CUBIERTO and absf(_jugador.global_position.x - piedra.x) < 6.0


## Primero caen lejos y se van acercando. Cuando corrigieron el tiro, afuera de las piedras no se salva nadie.
func _bombardear() -> void:
	bombardeando = true
	var piedras := BOMBARDEOS[tramo].y
	Sonidos.explosion(en_la_huella(recorrido() + 90.0, 60.0))
	_dialogo.empezar("bomba_%d" % (tramo + 1))
	_pantalla.mostrar_objetivo("¡A las piedras!")
	_beto.ir_a(en_la_huella(piedras - 0.4, -4.6), 3.6)
	_sosa.ir_a(en_la_huella(piedras + 1.4, 3.2), 3.6)
	var tiempo := (piedras - recorrido()) / (Jugador.VELOCIDAD * _jugador.soltura) * HOLGURA
	var reloj := 0.0
	var cae := 2.0
	while reloj < tiempo and not (a_cubierto() and reloj > tiempo * 0.45):
		await get_tree().physics_frame
		reloj += get_physics_process_delta_time()
		cae -= get_physics_process_delta_time()
		if cae <= 0.0:
			cae = randf_range(1.6, 2.6)
			_cae_una(lerpf(46.0, 20.0, reloj / tiempo))
	for c: Caminante in [_beto, _sosa]:
		c.quieto(true)
	if a_cubierto():
		_pantalla.mostrar_objetivo("Quedate pegado a la piedra")
	for i in CAEN_CERCA:
		if not a_cubierto():
			await _le_dieron()
			return
		_cae_una(randf_range(9.0, 14.0))
		await _esperar(randf_range(1.0, 1.9))
	await _esperar(2.2)
	if not a_cubierto():
		await _le_dieron()
		return
	tramo += 1
	for c: Caminante in [_beto, _sosa]:
		c.quieto()
	if tramo - 1 == DESCANSO:
		await _descansar()
	else:
		_dialogo.empezar("pasa_%d" % tramo)
	_pantalla.mostrar_objetivo(OBJETIVO)
	bombardeando = false


## Una granada a esa distancia de Martín, nunca encima de la huella que le queda por delante.
func _cae_una(lejos: float) -> void:
	var lado := (1.0 if randf() < 0.5 else -1.0) * randf_range(0.6, 1.0)
	var donde := _jugador.global_position + Vector3(lado, 0, -randf_range(-0.7, 0.7)).normalized() * lejos
	donde.y = _beto.suelo_en(donde)
	Explosion.en(self, donde)


func _sacudir(fuerza: float) -> void:
	var camara := _jugador.camara()
	var t := camara.create_tween()
	for i in 9:
		var cuanto := fuerza * (0.05 if Opciones.balanceo else 0.01) * (1.0 - i / 9.0)
		t.tween_property(camara, "h_offset", randf_range(-1, 1) * cuanto, 0.06)
		t.parallel().tween_property(camara, "v_offset", randf_range(-1, 1) * cuanto, 0.06)
	t.tween_property(camara, "h_offset", 0.0, 0.06)
	t.parallel().tween_property(camara, "v_offset", 0.0, 0.06)


## Vuelve a empezar desde donde cayó la primera.
func _le_dieron() -> void:
	_jugador.libre = false
	_dialogo.cortar()
	Explosion.en(self, _jugador.global_position - _jugador.global_basis.z * 5.0)
	await _pantalla.cerrar_telon(0.25)
	_pantalla.mostrar_objetivo("")
	_pantalla.mostrar_titulo("Las piedras están adelante, donde se cubren Beto y Sosa.")
	await _esperar(3.0)
	_poner_martin(BOMBARDEOS[tramo].x - 5.0)
	_beto.poner_en(en_la_huella(BOMBARDEOS[tramo].x, 1.2))
	_sosa.poner_en(en_la_huella(BOMBARDEOS[tramo].x + 2.0, -1.3))
	for c: Caminante in [_beto, _sosa]:
		c.quieto()
	bombardeando = false
	await _pantalla.abrir_telon(1.0)
	_jugador.libre = true
	_pantalla.mostrar_objetivo(OBJETIVO)


# --- El descanso

## Ramón no da más. Lo que Martín dejó decide con qué lo abriga.
func _descansar() -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	var piedras := BOMBARDEOS[DESCANSO].y
	_ramon.poner_en(_jugador.global_position + _jugador.global_basis * Vector3(-0.7, 0, -1.5), _jugador.rotation.y + 2.6)
	_ramon.sentarse()
	_jugador.girar_hacia(_ramon.global_position + Vector3.UP * 0.75)
	create_tween().tween_property(_jugador, "altura_ojos", 0.95, 1.2).set_trans(Tween.TRANS_SINE)
	_beto.ir_a(en_la_huella(piedras + 2.0, 0.6))
	await _decir("descanso_1")
	if Decisiones.leer(Decisiones.QUE_DEJO) == "Nada":
		await _elegir_que_dejar("deja_2")
	await _decir("descanso_" + Decisiones.leer(Decisiones.QUE_DEJO).to_lower())
	var como := Decisiones.leer(Decisiones.COMO_LO_ACOMPANO)
	if como != "":
		await _decir("juntos_" + como.to_lower().replace("quedarse", "quedo"))
	await _decir("la_plata_1")
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.2).set_trans(Tween.TRANS_SINE)
	_ramon.apoyarse_en(_jugador)
	_jugador.girar_hacia(en_la_huella(piedras + 12.0) + Vector3(0, _jugador.global_position.y + 1.3, 0))
	await _esperar(1.0)
	_jugador.libre = true


# --- El pueblo, a lo lejos

func _ver_el_pueblo() -> void:
	terminado = true
	_pantalla.mostrar_objetivo("")
	_jugador.libre = false
	_jugador.girar_hacia($Mira.global_position)
	for c: Caminante in [_beto, _sosa]:
		c.mirar_a($Mira.global_position)
	await _esperar(2.5)
	await _decir("pueblo_1")
	await _esperar(1.5)
	Sonidos.parar(&"batalla_lejana", 4.0)
	await _pantalla.cerrar_telon(4.0)
	_pantalla.mostrar_final("Seguir: el pueblo", SIGUE)


func _decir(id: String) -> void:
	_dialogo.empezar(id)
	while _dialogo.activo():
		await get_tree().process_frame


func _exit_tree() -> void:
	Sonidos.callar()
