class_name FinalPueblo
extends CallePueblo
## El final. Vuelven por la calle por la que entraron en abril y dejan a Ramón en sanidad.
## Dos días después, la mañana del 14 de junio, nieva y entregan las armas.

const LLEGAN := "Puerto Argentino, esa tarde"
const CATORCE := "14 de junio de 1982, a la mañana"
const CIERRE: Array[String] = [
	"En la guerra de Malvinas murieron 649 argentinos,\n255 británicos y 3 habitantes de las islas.",
	"Muchos de los argentinos eran conscriptos.\nTenían 18, 19 años.",
	"A ellos, y a los que volvieron.",
]
const SOLTURA := 0.82

## Las posiciones son como en la columna: metros recorridos por la calle y cuánto a la derecha del medio.
const ARRANQUE := 14.0
const SANIDAD := Vector2(86.0, 4.7)
const FILA := 126.0
const PILA := Vector2(149.0, 3.0)
const FORMACION := Vector2(157.0, 0.4)
const CADA_UNO := 3.2

## Los que están en la calle cuando llegan: modelo, recorrido, costado, giro en grados y si está sentado.
const EN_LA_CALLE: Array[Array] = [
	["1", 27.0, 4.7, 90.0, true], ["3", 28.6, 4.8, 74.0, true], ["4", 34.5, 4.75, 104.0, true], ["2", 41.0, -4.7, -90.0, true], ["1", 43.0, -4.5, -60.0, false], ["3", 49.0, 4.7, 90.0, true], ["2", 50.4, 4.8, 112.0, true], ["4", 57.0, -4.6, -90.0, true],
	["3", 63.0, 4.4, 60.0, false], ["1", 64.2, 4.8, 90.0, true], ["2", 72.0, -4.7, -80.0, true], ["4", 77.0, -4.6, -100.0, true], ["1", 88.5, -4.7, -84.0, true], ["3", 82.6, 4.8, 96.0, true], ["2", 97.0, 4.3, 130.0, false],
]
## Los que ya entregaron todo y esperan formados.
const FORMADOS: Array[Array] = [["1", 156.4, -1.6], ["4", 156.2, -2.7], ["3", 154.6, -1.0], ["2", 154.4, -2.2], ["1", 154.5, -3.3]]
const EN_LA_FILA: Array[String] = ["3", "1", "4", "2", "3"]

@export var modelos: Dictionary[String, PackedScene] = {}

var es_catorce := false
var terminado := false

var _gente: Array[Caminante] = []
var _gesto: Gesto
var _charlas := {17.0: "apuran_1", 28.0: "calle_1", 40.0: "mandan_1", 49.0: "calle_2", 65.0: "calle_3", 79.0: "enfermeria_1"}
var _pista := Pista.new()

@onready var fusil: Mesh = ($Entrega/Fusil as MeshInstance3D).mesh
@onready var casco: Mesh = ($Entrega/Casco as MeshInstance3D).mesh
@onready var _ramon: Caminante = $Ramon
@onready var _beto: Caminante = $Beto
@onready var _sosa: Caminante = $Sosa


func _ready() -> void:
	preparar_pueblo()
	_ubicar($Entrega/Bandera, SANIDAD.x + 1.9, 5.3, -90.0, 0.9)
	_ubicar($Entrega/Camillas, SANIDAD.x + 4.8, 4.35, 0.0)
	_ubicar($Entrega/Pila, PILA.x, PILA.y, 0.0)
	for suelta: Node3D in [$Entrega/Fusil, $Entrega/Casco, $Entrega/Pila]:
		suelta.hide()
	for c: Caminante in [_ramon, _beto, _sosa]:
		_dialogo.lugares[c.nombre] = c
	add_child(_pista)
	_pista.linea.connect(func(quien: String, texto: String) -> void: _pantalla.mostrar_subtitulo(texto, quien))
	for i in 2:
		await get_tree().physics_frame
	_llegar()


# --- Lo que usan las dos partes

func _ubicar(que: Node3D, recorrido: float, costado: float, giro := 0.0, alto := 0.0) -> void:
	que.position = Columna.en_la_calle(recorrido, costado) + Vector3.UP * alto
	que.rotation_degrees.y = giro


func _poner_martin(recorrido: float, costado: float) -> void:
	_jugador.global_position = Columna.en_la_calle(recorrido, costado) + Vector3.UP * 0.05
	_jugador.velocity = Vector3.ZERO
	_jugador.orientar(Basis.IDENTITY)
	_jugador.reset_physics_interpolation()


func recorrido() -> float:
	return -_jugador.global_position.z


func _traer(cual: String, donde: float, costado: float, giro := 0.0) -> Caminante:
	var c := Caminante.new()
	c.modelo = modelos[cual]
	c.con_correa = randf() < 0.4
	$Gente.add_child(c)
	c.poner_en(Columna.en_la_calle(donde, costado), deg_to_rad(giro))
	_gente.append(c)
	return c


func _vaciar_la_calle() -> void:
	for c in _gente:
		c.queue_free()
	_gente.clear()


func _ofrecer(cartel: String, donde: Vector3, medida: Vector3, hacer: Callable) -> void:
	_gesto = Gesto.new()
	_gesto.cartel = cartel
	_gesto.habilitado = true
	_gesto.collision_layer = 2
	_gesto.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	_gesto.add_child(forma)
	add_child(_gesto)
	_gesto.global_position = donde
	_gesto.hecho.connect(func() -> void:
		_gesto.queue_free()
		hacer.call())


func _decir(id: String) -> void:
	_dialogo.empezar(id)
	while _dialogo.activo():
		await get_tree().process_frame


func _que_dejo() -> String:
	return "mochila" if Decisiones.leer(Decisiones.QUE_DEJO) == "Mochila" else "fusil"


# --- La vuelta por la calle

func _llegar() -> void:
	_jugador.libre = false
	_jugador.soltura = SOLTURA
	_jugador.camara().near = 0.05
	_jugador.camara().far = VISTA
	_poner_martin(ARRANQUE, 1.2)
	_ramon.apoyarse_en(_jugador)
	_beto.poner_en(Columna.en_la_calle(ARRANQUE + 4.5, 2.2))
	_sosa.poner_en(Columna.en_la_calle(ARRANQUE + 6.0, 0.4))
	for g in EN_LA_CALLE:
		var c := _traer(g[0], g[1], g[2], g[3])
		if g[4]:
			c.sentarse()
	_dialogo.lugares["Soldado"] = _gente[8]
	# El oficial que apura a los que llegan, en la vereda de sanidad
	var apura := _traer("teniente", 74.0, -3.6, 20.0)
	apura.sin_fusil = true
	apura.hacer("Grita")
	_dialogo.lugares["Oficial"] = apura
	Sonidos.bucle(&"viento_suave", 4.0)
	if has_meta("quieto"):
		return
	Sonidos.antes_del_ataque()
	_pantalla.mostrar_titulo(LLEGAN)
	await _esperar(3.0)
	await _pantalla.abrir_telon(3.0)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Llevá a Ramón a sanidad")
	_ofrecer("Dejar a Ramón con los de sanidad", Columna.en_la_calle(SANIDAD.x, SANIDAD.y) + Vector3(0, 0.8, 0), Vector3(1.6, 1.8, 2.6), _dejar_a_ramon)
	_guiar()


## Beto y Sosa van adelante hasta la puerta de sanidad.
func _guiar() -> void:
	while not es_catorce:
		await _esperar(0.4)
		for c: Caminante in [_beto, _sosa]:
			var suyo := -c.global_position.z
			var meta := minf(recorrido() + (4.5 if c == _beto else 6.2), SANIDAD.x + (4.0 if c == _beto else 6.0))
			if suyo < meta:
				c.ir_a(Columna.en_la_calle(minf(suyo + 2.0, meta + 0.3), 2.2 if c == _beto else 0.4), clampf(0.9 + (meta - suyo) * 0.3, 0.9, 1.9))
			elif c.modo == Caminante.Modo.QUIETO:
				c.mirar_a(_jugador.global_position)
		if not _dialogo.activo() and _ramon.modo == Caminante.Modo.DEL_HOMBRO:
			for donde: float in _charlas:
				if recorrido() > donde:
					_dialogo.empezar(_charlas[donde])
					_charlas.erase(donde)
					break


func _dejar_a_ramon() -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_dialogo.cortar()
	_ramon.poner_en(Columna.en_la_calle(SANIDAD.x, SANIDAD.y), deg_to_rad(90.0))
	_ramon.sentarse()
	_jugador.girar_hacia(_ramon.global_position + Vector3.UP * 0.7)
	create_tween().tween_property(_jugador, "altura_ojos", 1.05, 1.4).set_trans(Tween.TRANS_SINE)
	await _decir("sanidad_1")
	await _decir("sanidad_" + _que_dejo())
	await _decir("adios_1")
	Sonidos.parar(&"batalla_lejana", 5.0)
	await _pantalla.cerrar_telon(3.5)
	es_catorce = true
	await _esperar(1.5)
	_el_catorce()


# --- La mañana del 14 de junio

func _el_catorce() -> void:
	es_catorce = true
	_jugador.libre = false
	_jugador.soltura = 0.75
	_jugador.altura_ojos = 1.5
	_vaciar_la_calle()
	_ramon.hide()
	_ramon.set_physics_process(false)
	for c: Caminante in [_beto, _sosa]:
		c.hide()
		c.set_physics_process(false)
	_nevar()
	$Entrega/Pila.show()
	_poner_martin(FILA, 2.6)
	for f in FORMADOS:
		var c := _traer(f[0], f[1], f[2])
		c.sin_fusil = true
		c.quieto()
	# Beto y Sosa, con el fusil colgado, como los demás
	_beto = _traer("beto", FILA + 1.3, 1.1, -130.0)
	_sosa = _traer("4", PILA.x + 0.6, 0.4, -90.0)
	_sosa.sin_fusil = true
	_sosa.quieto()
	_dialogo.lugares["Beto"] = _beto
	_dialogo.lugares["Sosa"] = _sosa
	var oficial := _traer("teniente", FORMACION.x + 4.6, -0.3, 180.0)
	oficial.sin_fusil = true
	oficial.quieto()
	_dialogo.lugares["Oficial"] = oficial
	_pista.hablantes["Oficial"] = oficial
	var fila: Array[Caminante] = []
	for i in EN_LA_FILA.size():
		fila.append(_traer(EN_LA_FILA[i], PILA.x - 2.0 - i * 1.7, 2.6))
	if has_meta("quieto"):
		return
	Sonidos.parar(&"viento_suave", 1.0)
	Sonidos.bucle(&"viento_fuerte", 6.0)
	_pantalla.mostrar_titulo(CATORCE)
	await _esperar(3.0)
	await _pantalla.abrir_telon(4.0)
	_jugador.girar_hacia(_beto.global_position + Vector3.UP * 1.5)
	await _decir("silencio_1")
	_dialogo.empezar("agrupan_1")
	_beto.ir_por(PackedVector3Array([Columna.en_la_calle(FILA + 4.0, 2.4), Columna.en_la_calle(PILA.x - 12.0, 2.6)]), 1.25)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Seguí a la fila")
	fila.append(_beto)
	await _esperar(4.0)
	await _pasa_la_fila(fila)


## De a uno: llegan a la pila, dejan el fusil y van a formar.
func _pasa_la_fila(fila: Array[Caminante]) -> void:
	while not fila.is_empty():
		var c: Caminante = fila.pop_front()
		c.ir_a(Columna.en_la_calle(PILA.x - 0.9, 2.1), 1.1)
		for i in fila.size():
			if fila[i] != _beto or fila[i].modo == Caminante.Modo.QUIETO:
				fila[i].ir_a(Columna.en_la_calle(PILA.x - 2.6 - i * 1.7, 2.6), 0.9)
		await c.llego
		await _esperar(CADA_UNO * 0.35)
		c.sin_fusil = true
		c.quieto()
		_soltar(fusil, 0.3)
		await _esperar(CADA_UNO * 0.3)
		var lugar := Vector2(156.6 - 1.7 * floorf(_gente.find(c) % 2), 1.6 + 0.9 * fila.size() * 0.3) if c != _beto else Vector2(FORMACION.x + 0.2, 1.5)
		c.ir_por(PackedVector3Array([Columna.en_la_calle(PILA.x + 2.2, 0.9), Columna.en_la_calle(lugar.x, lugar.y)]), 1.15)
	_sosa.mirar_a(_jugador.global_position)
	_pantalla.mostrar_objetivo("Entregá lo que te queda" if _que_dejo() == "fusil" else "Entregá el fusil y el casco")
	while _jugador.global_position.distance_to(_pila()) > 3.0:
		await get_tree().physics_frame
	await _decir("entrega_1" if _que_dejo() == "mochila" else "entrega_sin")
	if _que_dejo() == "mochila":
		_ofrecer("Dejar el fusil", _pila() + Vector3.UP * 0.4, Vector3(2.6, 0.9, 2.4), func() -> void:
			_soltar(fusil, 0.55)
			_ofrecer_casco())
	else:
		_ofrecer_casco()


func _pila() -> Vector3:
	return Columna.en_la_calle(PILA.x, PILA.y)


func _ofrecer_casco() -> void:
	await _esperar(0.8)
	_ofrecer("Dejar el casco", _pila() + Vector3.UP * 0.4, Vector3(2.6, 0.9, 2.4), func() -> void:
		_soltar(casco, 0.6)
		_formar())


## Una pieza más arriba de la pila.
func _soltar(que: Mesh, alto: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = que
	add_child(m)
	var cae := _pila() + Vector3(randf_range(-0.5, 0.3), alto, randf_range(-0.3, 0.3))
	m.global_position = cae + Vector3.UP * 0.7
	m.rotation = Vector3(randf_range(-0.15, 0.15), randf() * TAU, PI / 2.0 if que == fusil else 0.15)
	var t := create_tween()
	t.tween_property(m, "global_position", cae, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		var golpe := AudioStreamPlayer3D.new()
		golpe.stream = preload("res://assets/sonidos/caida.wav")
		golpe.volume_db = -6.0
		add_child(golpe)
		golpe.global_position = cae
		golpe.finished.connect(golpe.queue_free)
		golpe.play())


func _formar() -> void:
	_pantalla.mostrar_objetivo("Formá con los demás")
	_sosa.ir_por(PackedVector3Array([Columna.en_la_calle(FORMACION.x - 2.0, -0.6), Columna.en_la_calle(FORMACION.x + 0.1, -0.7)]), 1.2)
	var lugar := Columna.en_la_calle(FORMACION.x, FORMACION.y)
	while Vector2(_jugador.global_position.x - lugar.x, _jugador.global_position.z - lugar.z).length() > 1.7:
		await get_tree().physics_frame
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	var oficial: Caminante = _dialogo.lugares["Oficial"]
	_jugador.girar_hacia(oficial.global_position + Vector3.UP * 1.5)
	await _esperar(1.5)
	oficial.hacer("Arenga", 1.0)
	_pista.tocar("discurso")
	await _pista.termino
	oficial.quieto()
	await _decir("oficial_3")
	await _esperar(1.5)
	_jugador.girar_hacia(_sosa.global_position + Vector3.UP * 1.5)
	_sosa.mirar_a(_jugador.global_position)
	await _decir("cuantos_1")
	await _esperar(1.5)
	_jugador.girar_hacia(_beto.global_position + Vector3.UP * 1.5)
	_beto.mirar_a(_jugador.global_position)
	await _decir("barco_1")
	await _decir("barco_" + _que_dejo())
	await _esperar(1.0)
	await _decir("casa_1")
	_jugador.girar_hacia(($Bahia/Mirada as Node3D).global_position)
	await _esperar(5.0)
	await _pantalla.cerrar_telon(5.0)
	terminado = true
	for texto in CIERRE:
		_pantalla.mostrar_titulo(texto)
		await _esperar(6.5)
	Sonidos.parar(&"viento_fuerte", 4.0)
	_pantalla.mostrar_final()


## Nieve fina, y el pasto que empieza a blanquear.
func _nevar() -> void:
	($Nieve as Nieve).seguir(_jugador.camara())
	var nevado := pasto.duplicate() as ShaderMaterial
	nevado.set_shader_parameter("nieve", 0.55)
	for malla: MeshInstance3D in $Pueblo.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			if malla.get_surface_override_material(i) == pasto:
				malla.set_surface_override_material(i, nevado)
	var aire: Environment = ($Ambiente as WorldEnvironment).environment
	aire.fog_density = 0.007
	aire.fog_light_color = Color(0.78, 0.78, 0.84)


func _exit_tree() -> void:
	Sonidos.callar()
