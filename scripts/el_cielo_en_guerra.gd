class_name ElCieloEnGuerra
extends DespuesDeLaBatalla
## Capítulo IV, escena 2, "El cielo en guerra". La cámara deja a Martín y sube: cuatro A-4B cruzan el Atlántico, bajan hasta las olas y a la vuelta falta uno.
## El jugador maneja uno de los cuatro: baja, cruza un valle bajo fuego y ataca un buque.
## Termina con Martín, que escucha las noticias por la radio. La secuencia la pidió el autor; las líneas y los carteles los escribió Claude.

enum Trecho { IDA, VUELO, SILENCIO, VUELTA, MARTIN, NOTICIAS, FIN }

const DONDE := "El Atlántico Sur, 1982"
const QUIENES := "A-4B Skyhawk del Grupo 5 de Caza. Salían de Río Gallegos."
const CUANTOS := "En la guerra murieron 55 integrantes de la Fuerza Aérea Argentina."
const TARDE := "12 de junio de 1982, a la tarde"
const MUSICA_IDA: AudioStream = preload("res://assets/sonidos/musica_cielo.ogg")
const MUSICA_VUELTA: AudioStream = preload("res://assets/sonidos/musica_cielo_vuelta.ogg")
const EL_ATLANTICO := "res://escenas/el_atlantico_sur.tscn"
## Radios de aviones de 1982, entregadas por el autor. No están en el repositorio: si faltan, la escena va sin ellas.
const AVIADORES := "res://assets/audio/Aviadores/%s.ogg"
const SE_OYE_A := -9.0
const FRAGATA: PackedScene = preload("res://assets/modelos/antelope.glb")
## Cuando vuela el jugador, los otros tres van adelante para que se vean.
const JUEGAN: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-24, 1.0, -42), Vector3(26, 2.0, -58), Vector3(50, 3.0, -30)]
## La mitad del largo de las islas, y el camino por los valles: un punto cada 500 m, de la entrada a la salida.
const LARGO := 10000.0
const VALLE: Array[float] = [-2368, -2367, -2338, -2148, -1735, -1265, -911, -675, -347, -9, 77, -56, -75, 181, 436, 556, 661, 783, 952, 1061, 1058, 862, 493, 15, -456, -781, -892, -892, -1030, -1389, -1866, -2338, -2650, -2737, -2744, -2745, -2745, -2745, -2745, -2745, -2745]
## A cuántos metros del suelo empieza a verlo el radar, y cuántos golpes aguanta.
const LO_VEN_BAJO := 110.0
const AGUANTA := 10
## A qué altura pasa por arriba del buque después de soltar.
const PASA_A := 34.0

var trecho := Trecho.IDA

var _vuelo: Vuelo
var _cosas: Bahia
var _orquesta := AudioStreamPlayer.new()
var _aviadores := AudioStreamPlayer.new()
var _radio_a := 0.0
var _escondidos: Array[Node3D] = []
var _aire_de_abajo: Environment
var _oir_noticias := Gesto.new()
## Lo que va de la ida, para que los planos caigan con la música.
var _va := 0.0
var _baja: Tween
var _piloto: Pilotaje
var _fuego: Antiaerea
## Hasta qué paso del vuelo llegó, cuánto lo vieron, cuántas veces le dieron y por qué perdió.
var _paso := 0
var _visto := 0.0
var _golpes := 0
## Por dónde quedó la grabación larga.
var _va_la_radio := 0.0
var _en_casa := false
var _perdio := ""
var _mojado := 0.0
var _luz: LuzDeVuelo
var _frente: FrenteDeGuerra


func _contar() -> void:
	await _la_ida()
	await _el_vuelo_bajo()
	await _el_silencio()
	await _la_vuelta()
	await _con_martin()
	await _las_noticias()
	await _fin()


func _process(delta: float) -> void:
	# Con el misil encima, la radio baja un poco para que se lo oiga venir
	if is_instance_valid(_piloto) and _piloto.activo and _aviadores.playing:
		_aviadores.volume_db = lerpf(_aviadores.volume_db, _radio_a - 6.0 * (1.0 - smoothstep(300.0, 1500.0, _piloto.tablero.misil)), 1.0 - exp(-4.0 * delta))
	super(delta)
	_va += delta


## La radio quedó al lado de Martín y de Beto.
func _lugar_de_la_radio() -> Vector2:
	return Vector2(-4.10, -0.62)


# --- El cielo

func _subir() -> void:
	_vuelo = _nuevo_vuelo()
	add_child(_vuelo)
	for n in get_children():
		if n is Node3D and n != _vuelo and n != _cine and (n as Node3D).visible:
			(n as Node3D).hide()
			_escondidos.append(n)
	var ambiente := find_child("Ambiente") as WorldEnvironment
	_aire_de_abajo = ambiente.environment
	ambiente.environment = _vuelo.aire
	_luz = LuzDeVuelo.new(_vuelo, ($Pantalla/Pelicula as ColorRect).material as ShaderMaterial)
	_vuelo.add_child(_luz)
	_cine.far = 30000.0
	(_cine.attributes as CameraAttributesPractical).dof_blur_amount = 0.0
	# En estas escenas se lee sobre negro: los subtítulos van adelante del telón
	$Pantalla.move_child($Pantalla/Subtitulo, $Pantalla/Telon.get_index())
	_orquesta.bus = &"Musica" if AudioServer.get_bus_index(&"Musica") >= 0 else &"Master"
	add_child(_orquesta)
	add_child(_aviadores)


func _nuevo_vuelo() -> Vuelo:
	return Vuelo.new()


func _bajar_a_tierra() -> void:
	if _baja:
		_baja.kill()
	_vuelo.queue_free()
	for n in _escondidos:
		n.show()
	_escondidos.clear()
	(find_child("Ambiente") as WorldEnvironment).environment = _aire_de_abajo
	_cine.far = 900.0
	_cine.pulso = 1.0
	(_cine.attributes as CameraAttributesPractical).dof_blur_amount = 0.075


func _volar_a(altura: float, segundos: float, como := Tween.TRANS_SINE) -> void:
	if _baja:
		_baja.kill()
	_baja = create_tween()
	_baja.tween_property(_vuelo, "altura", altura, segundos).set_trans(como).set_ease(Tween.EASE_IN_OUT)


func _inclinar(cuanto: Vector3, segundos: float) -> void:
	create_tween().tween_property(_vuelo, "inclina", cuanto, segundos).set_trans(Tween.TRANS_SINE)


## Espera hasta ese segundo de la música.
func _hasta_el(segundo: float) -> void:
	while _va < segundo and not _apurado:
		await get_tree().process_frame


func _se_oye(cual: String, volumen: float, desde := 0.0) -> void:
	if _apurado or not ResourceLoader.exists(AVIADORES % cual):
		return
	_anotar_la_radio()
	_aviadores.stream = load(AVIADORES % cual)
	_radio_a = volumen
	_aviadores.volume_db = volumen
	_aviadores.play(desde)


## Por dónde va la grabación larga, para seguirla después.
func _anotar_la_radio() -> void:
	if _aviadores.playing and _aviadores.stream == load(AVIADORES % "halcones"):
		_va_la_radio = _aviadores.get_playback_position()


func _la_ida() -> void:
	trecho = Trecho.IDA
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Decisiones.viene_del_amanecer = false
	_subir()
	_vuelo.altura = 1380.0
	Sonidos.bucle(&"viento_fuerte", 2.0)
	Sonidos.bucle(&"avion_adentro", 5.0)
	_orquesta.stream = MUSICA_IDA
	_orquesta.volume_db = -5.0
	_orquesta.play()
	_va = 0.0
	# Adentro de la nube, y afuera
	_cine.pulso = 1.6
	_cine.plano(Vector3(-30, 7, 66), Vector3(14, -2, -40), 46.0, _vuelo, 11.0, Vector3(-22, 11, 60))
	_volar_a(2150.0, 7.0)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	await _pantalla.abrir_telon(2.4 if not _apurado else 0.1)
	_se_oye("halcones", SE_OYE_A)
	await _hasta_el(5.2)
	_subtitular(DONDE)
	await _hasta_el(9.4)
	_subtitular("")
	await _hasta_el(10.0)
	# Los cuatro, contra el sol
	_cine.plano(Vector3(-52, 5, -34), Vector3(6, 0, 14), 34.0, _vuelo, 10.0, Vector3(-44, 7, -44), Vector3(8, 0, 16))
	await _hasta_el(11.2)
	_subtitular(QUIENES)
	await _hasta_el(17.6)
	_subtitular("")
	await _hasta_el(18.4)
	# El guía. Que el modelo no se hamaque por su cuenta: la cámara va pegada a su cabina
	_vuelo._soltar_mandos(_vuelo.avion(0))
	_cine.pulso = 1.3
	_cine.plano(Vector3(-4.9, 1.9, -6.6), Vector3(0.0, 0.75, -2.3), 32.0, _vuelo, 11.0, Vector3(-4.2, 1.8, -5.2))
	_cine.ir_con(_vuelo.avion(0), Vector3.ZERO)
	await _hasta_el(20.0)
	await _decir("cielo_1")
	await _hasta_el(29.4)
	# Bajan: uno atrás del otro
	_cine.pulso = 1.8
	_inclinar(Vector3(-0.17, 0, 0.16), 2.2)
	_volar_a(1990.0, 5.0, Tween.TRANS_QUAD)
	_cine.plano(Vector3(-26, 9, -46), Vector3(9, -2, 14), 40.0, _vuelo, 6.0, Vector3(-30, 12, -30), Vector3(8, -3, 10))
	await _hasta_el(33.4)
	await _pantalla.cerrar_telon(0.3 if not _apurado else 0.05)


# --- Vuela el jugador: la bajada, la costa, el valle y la bahía

func _el_vuelo_bajo() -> void:
	trecho = Trecho.VUELO
	_apurado = false
	_subtitular("")
	if _baja:
		_baja.kill()
	# El que adelantó la película también escucha la grabación
	if not _aviadores.playing:
		_se_oye("halcones", SE_OYE_A)
	create_tween().tween_property(_orquesta, "volume_db", -60.0, 30.0).set_ease(Tween.EASE_IN)
	Sonidos.bucle(&"viento_fuerte", 0.6)
	Sonidos.bucle(&"avion_adentro", 0.6)
	_cine.cerrar_franjas(false)
	_armar_piloto()
	_piloto.crucero = Vector2(195.0, 240.0)
	_piloto.suelo = _vuelo.tierra
	_vuelo.lugares = JUEGAN
	_vuelo.sacudida = 1.0
	_fuego = Antiaerea.new(_vuelo)
	_fuego.suelo = _vuelo.tierra
	_vuelo.add_child(_fuego)
	_fuego.le_dieron.connect(_al_que_le_dan)
	_fuego.sale_misil.connect(func() -> void: _pantalla.mostrar_mensaje("¡Misil! Doblá fuerte o pegate al agua", 2.6))
	# La entrada del valle queda adelante, a un minuto de vuelo
	_vuelo.poner_islas(_vuelo.lugar() + Vector3(-_ruta(LARGO), 0, -13500.0 - LARGO))
	_vuelo.poblar(_ruta)
	_frente = FrenteDeGuerra.new(_vuelo, _fuego, _ruta)
	_vuelo.add_child(_frente)
	await _jugar_vuelo("Mouse o W A S D: manejar     Shift: más motor     V: cambiar la vista")
	_pantalla.mostrar_objetivo("")
	($Pantalla/Telon as ColorRect).color.a = 1.0
	_frente.queue_free()
	_fuego.queue_free()
	if is_instance_valid(_cosas):
		_cosas.queue_free()
	_vuelo.quitar_buques()
	_vuelo.quitar_costas()
	_vuelo.despoblar()
	_dejar_el_avion()
	_vuelo.lugares = Vuelo.LUGARES


func _armar_piloto() -> void:
	_piloto = Pilotaje.new(_vuelo)
	add_child(_piloto)
	_piloto.se_estrello.connect(func() -> void:
		if _perdio == "":
			_perdio = "Tocaste el agua." if _vuelo.tierra(_vuelo.lugar()) <= 0.0 else "Pegaste contra el suelo.")
	# Las películas de prueba empiezan más adelante
	_paso = get_meta("paso", 0)
	_ver_nitido(true)


## Volando, la imagen va más nítida y con los bordes menos oscuros que en la película.
func _ver_nitido(si: bool) -> void:
	var m := ($Pantalla/Pelicula as ColorRect).material as ShaderMaterial
	m.set_shader_parameter("nitidez", 0.55 if si else 0.0)
	m.set_shader_parameter("borde", 0.20 if si else 0.42)
	m.set_shader_parameter("grano", 0.018 if si else 0.035)
	m.set_shader_parameter("gotas", 0.0)


func _dejar_el_avion() -> void:
	_piloto.terminar()
	_piloto.queue_free()
	_vuelo.estelas.dano = 0.0
	_vuelo.estelas.tocado = -1
	_vuelo.estelas.limpiar()
	_ver_nitido(false)
	_cine.cerrar_franjas(true, true)
	_cine.make_current()


## Vuela hasta terminar. Si pierde, vuelve al último paso que alcanzó.
func _jugar_vuelo(ayuda: String) -> void:
	while true:
		_perdio = ""
		_visto = 0.0
		_golpes = 0
		_piloto.tablero.dano = 0.0
		_vuelo.estelas.dano = 0.0
		_vuelo.estelas.limpiar()
		_poner_en_vuelo()
		_pantalla.mostrar_mensaje(ayuda, 7.0)
		await _pantalla.abrir_telon(0.6)
		if await _volar():
			return
		_piloto.activo = false
		_pantalla.mostrar_objetivo("")
		_pantalla.mostrar_mensaje(_perdio + " Probá de nuevo.", 2.4)
		await _pantalla.cerrar_telon(0.9)
		await _esperar(1.0)


## Sigue volando hasta que se cumpla. Falso si en el medio perdió.
func _mientras(que: Callable) -> bool:
	while _perdio == "":
		await get_tree().process_frame
		_vigilar(get_process_delta_time())
		_mojar(get_process_delta_time())
		if _perdio == "" and que.call():
			return true
	return false


## A ras del agua, la espuma que vuela salpica el vidrio.
func _mojar(delta: float) -> void:
	var sobre_agua := _piloto.vuelo.tierra(_piloto.vuelo.lugar()) <= 0.0
	var quiere := (1.0 - smoothstep(9.0, 30.0, _piloto.vuelo.altura)) if sobre_agua else 0.0
	_mojado = lerpf(_mojado, quiere, 1.0 - exp(-0.8 * delta))
	var m := ($Pantalla/Pelicula as ColorRect).material as ShaderMaterial
	m.set_shader_parameter("gotas", _mojado)
	# En un viraje muy apretado se va la sangre de la cabeza: los bordes se cierran
	m.set_shader_parameter("borde", 0.20 + 0.75 * smoothstep(2.6, 6.0, absf(_piloto.carga)))


## Volar alto llena la barra; volar bajo la vacía.
func _lo_ven(alto: float, limite: float, rapido: float, delta: float) -> void:
	_visto = clampf(_visto + (rapido if alto > limite else -0.16) * delta, 0.0, 1.0)
	_piloto.tablero.visto = _visto
	if _visto >= 1.0:
		_perdio = "Te vio el radar del buque."


func _quiere_tirar() -> bool:
	return Input.is_action_just_pressed("disparar") or Input.is_action_just_pressed("interactuar") or _piloto.get_meta("tira", false)


## Por dónde va el valle: cuánto a la derecha del centro de las islas, según lo que falta para el otro lado.
static func _ruta(z: float) -> float:
	var u := clampf((LARGO - z) / 500.0, 0.0, VALLE.size() - 1.001)
	return lerpf(VALLE[int(u)], VALLE[int(u) + 1], fposmod(u, 1.0))


## Dónde está respecto de las islas: x a la derecha del valle, z lo que falta.
func _en_la_ruta() -> Vector2:
	var p := _vuelo.lugar() - _vuelo.en_las_islas(0, 0)
	return Vector2(p.x - _ruta(p.z), p.z)


func _poner_en_vuelo() -> void:
	_fuego.limpiar()
	_frente.blanco = null
	_vuelo.quitar_buques()
	_piloto.tablero.limite = 0.0
	if _paso > 0:
		var z: float = [0.0, LARGO + 1200.0, 2300.0, -LARGO + 300.0][_paso]
		var p := _vuelo.en_las_islas(_ruta(z), z)
		p.y = _vuelo.tierra(p) + 60.0
		_vuelo.llevar(p)
		var sigue := _ruta(z - 700.0) - _ruta(z)
		_vuelo.rumbo = -atan2(sigue, 700.0)
	else:
		_vuelo.altura = 1990.0
		_vuelo.rumbo = 0.0
		_vuelo.llevar(_vuelo.en_las_islas(_ruta(LARGO), LARGO + 13500.0) + Vector3(0, 1990.0, 0))
	_piloto.empezar(0)


func _vigilar(delta: float) -> void:
	var t := _piloto.tablero
	t.misil = _fuego.lo_sigue()
	_frente.tablero = t
	var va := _en_la_ruta()
	if _paso > 0:
		_lo_ven(_piloto.sobre_el_suelo(), LO_VEN_BAJO, 0.09, delta)
	# La flecha señala hacia donde sigue el valle
	var adelanta := 1500.0
	var meta_ := Vector3(_ruta(va.y - adelanta) - _ruta(va.y) - va.x, 0, -adelanta)
	var falta := wrapf(atan2(meta_.x, -meta_.z) + _vuelo.rumbo, -PI, PI)
	t.volver = falta if absf(falta) > 0.30 and _paso < 3 else null
	if absf(va.x) > 3300.0:
		_perdio = "Te alejaste de la escuadrilla."


func _volar() -> bool:
	if _paso == 0:
		_pantalla.mostrar_objetivo("Bajá hasta las olas, por adentro de las nubes")
		if not await _mientras(func() -> bool: return _vuelo.altura < 60.0):
			return false
		_piloto.tablero.limite = LO_VEN_BAJO
		_dialogo.empezar("cielo_5")
		_pantalla.mostrar_objetivo("Seguí hacia las islas, pegado al agua")
		if not await _mientras(func() -> bool: return _en_la_ruta().y < LARGO + 1200.0):
			return false
		_paso = 1
	_piloto.tablero.limite = LO_VEN_BAJO
	if _paso == 1:
		_pantalla.mostrar_objetivo("Metete por el valle, sin subir")
		if not await _mientras(func() -> bool: return _en_la_ruta().y < 2300.0):
			return false
		_paso = 2
	if _paso == 2:
		# A la mitad del valle los esperan
		for z: float in [600.0, -1300.0, -3100.0, -5200.0, -7400.0]:
			var p := _vuelo.en_las_islas(_ruta(z) + (420.0 if int(z) % 400 == 0 else -380.0), z)
			_fuego.bocas.append(p + Vector3.UP * (_vuelo.tierra(p) + 3.0))
		_fuego.armar_puestos()
		var falta_pique := [1.5]
		_fuego.error = 58.0
		_fuego.cada = 0.75
		_fuego.tira = true
		_pantalla.mostrar_objetivo("Les tiran: no vueles derecho")
		# Dos veces, desde la ladera, alguien les apunta un misil
		var faltan := [-900.0, -5600.0]
		if not await _mientras(func() -> bool:
			var z := _en_la_ruta().y
			falta_pique[0] -= get_process_delta_time()
			if falta_pique[0] <= 0.0:
				falta_pique[0] = randf_range(1.6, 3.4)
				_fuego.pique_en_tierra()
			if not faltan.is_empty() and z < faltan[0]:
				faltan.pop_front()
				var p := _vuelo.en_las_islas(_ruta(z - 1500.0) + 260.0, z - 1500.0)
				_fuego.lanzar_misil(p + Vector3.UP * (_vuelo.tierra(p) + 4.0))
			return z < -LARGO + 300.0):
			return false
		_paso = 3
	return await _la_bahia()


## Cerros a los dos lados y al fondo: un estrecho inventado, de unos cinco kilómetros de ancho.
func _poner_bahia(cerca: Vector3) -> void:
	if not _vuelo._costas.is_empty():
		return
	# De a una por cuadro: muchas cosas nuevas juntas traban el dibujo
	_vuelo.agregar_costa(cerca + Vector3(5100, 0, -5600), 0.0)
	await get_tree().process_frame
	_vuelo.agregar_costa(cerca + Vector3(-5300, 0, -5200), PI)
	await get_tree().process_frame
	_vuelo.agregar_costa(cerca + Vector3(600, 0, -9300), PI * 0.5)


## Tres buques, y uno en el camino. Nadie sabe qué pasó después de soltar.
func _la_bahia() -> bool:
	_fuego.limpiar()
	# Al que llegó con lo justo se le perdona la mitad
	_golpes = _golpes / 2
	_piloto.tablero.dano = _golpes / float(AGUANTA)
	_vuelo.estelas.dano = _piloto.tablero.dano
	var cerca := _vuelo.en_las_islas(_ruta(-LARGO) + 120.0, -LARGO - 4600.0)
	await _poner_bahia(cerca)
	if is_instance_valid(_cosas):
		_cosas.queue_free()
	_cosas = Bahia.new(_vuelo, cerca)
	_vuelo.add_child(_cosas)
	await get_tree().process_frame
	var flota: Array[Node3D] = [
		_vuelo.agregar_buque(FRAGATA, "A_Antelope_Navegar", cerca, -PI * 0.5 + 0.35),
		_vuelo.agregar_buque(FRAGATA, "A_Antelope_Navegar", cerca + Vector3(1100, 0, -1500), -PI * 0.5 - 0.3),
		_vuelo.agregar_buque(FRAGATA, "A_Antelope_Navegar", cerca + Vector3(-1500, 0, -2300), PI * 0.5)]
	for i in flota.size():
		# El buque es inventado: no lleva el número de la Antelope
		Flota.sin_numero(flota[i])
		var a := ArtilleriaNaval.new(_vuelo, flota[i], _fuego)
		a.misiles = 9.0 if i == 0 else 0.0
		a._falta_misil = 0.4
		flota[i].add_child(a)
	_vuelo.estelas.tocado = -1
	_fuego.bocas = [cerca + Vector3(-34, 14, 0), cerca + Vector3(30, 14, 0), cerca + Vector3(1100, 14, -1500), cerca + Vector3(-1500, 14, -2300)] as Array[Vector3]
	_fuego.error = 48.0
	_fuego.cada = 0.6
	_fuego.tira = true
	_pantalla.mostrar_objetivo("Pasale por arriba al buque y soltá las bombas")
	# La otra pareja va al buque de atrás
	_frente.atacar(cerca + Vector3(1100, 0, -1500))
	var dijo := [false, false, false]
	var solto := await _mientras(func() -> bool:
		var va := cerca - _vuelo.lugar()
		var lejos := Vector2(va.x, va.z).length()
		var falta := wrapf(atan2(va.x, -va.z) + _vuelo.rumbo, -PI, PI)
		_piloto.tablero.volver = falta if absf(falta) > 0.16 and lejos > 500.0 else null
		if lejos < 3000.0 and not dijo[1]:
			dijo[1] = true
			_se_oye("ataque", -5.0)
		if lejos < 1900.0 and not dijo[2]:
			# Al cuatro, el que no vuelve, le pegan acá
			dijo[2] = true
			_fuego.explotar(_vuelo.lugar() + _vuelo.avion(3).position + Vector3(3, -2, 5), 0.16)
			_vuelo.estelas.tocado = 3
			create_tween().tween_property(_vuelo.estelas, "dano_tocado", 1.0, 0.8).from(0.3)
		if lejos < 1000.0 and not dijo[0]:
			dijo[0] = true
			_pantalla.mostrar_mensaje("Clic o E: soltar las bombas", 3.0)
		if absf(va.z) < 14.0 and absf(va.x) < 60.0 and _vuelo.altura < 22.0:
			_perdio = "Chocaste contra el buque."
		elif va.z > 150.0:
			_perdio = "Te pasaste."
		var justo := lejos < 520.0 and lejos * absf(sin(falta)) < 75.0
		if _quiere_tirar():
			if justo:
				_piloto.sacudir(0.7)
				return true
			_pantalla.mostrar_mensaje("Todavía estás lejos" if lejos >= 520.0 else "Apuntale al buque", 1.2)
		return false)
	if solto:
		await _soltar_y_pasar(cerca)
	return solto


## Las bombas caen, el avión pasa por arriba de los mástiles y el golpe se ve atrás.
func _soltar_y_pasar(buque: Vector3) -> void:
	_pantalla.mostrar_objetivo("")
	_piloto.tablero.volver = null
	_piloto.sostiene = PASA_A
	Sonidos.tocar(&"suelta_bombas")
	var bombas: Array[Node3D] = []
	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = 0.24
	cuerpo.height = 2.6
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Color(0.17, 0.18, 0.12)
	cuerpo.material = pintura
	var van := _vuelo.adelante() * _vuelo.rapidez
	var desde := _vuelo.lugar() + Vector3.DOWN * 1.6
	for lado: float in [-1.2, 1.2]:
		var b := MeshInstance3D.new()
		b.mesh = cuerpo
		b.set_meta("lado", _vuelo.adelante().cross(Vector3.UP) * lado)
		_vuelo.add_child(b)
		bombas.append(b)
	var t := 0.0
	while (buque - _vuelo.lugar()).dot(_vuelo.adelante()) > -55.0 and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var p := desde + van * t + Vector3.DOWN * 4.9 * t * t
		for b in bombas:
			b.visible = p.y > 0.0
			b.position = p + (b.get_meta("lado") as Vector3) - _vuelo.lugar()
			b.basis = Basis.looking_at(van + Vector3.DOWN * 9.8 * t) * Basis(Vector3.RIGHT, PI * 0.5)
	for b in bombas:
		b.queue_free()
	# De frente al avión: atrás queda el buque
	_piloto.mirar_desde(false)
	var ojo := Camera3D.new()
	ojo.near = 0.3
	ojo.far = 30000.0
	ojo.fov = 34.0
	_vuelo.add_child(ojo)
	var a := _vuelo.adelante()
	ojo.position = a * 30.0 + a.cross(Vector3.UP) * 7.5 + Vector3.UP * 2.5
	ojo.look_at(ojo.global_position - a * 100.0 + Vector3.DOWN * 9.0)
	ojo.make_current()
	_piloto.ver_tablero(false)
	await _esperar(0.35)
	_fuego.estallar(buque + Vector3.UP * 6.0, a)
	Sonidos.tocar(&"explosion_buque")
	Sonidos.tocar(&"golpe_buque")
	_piloto.sostiene = PASA_A + 35.0
	await _esperar(1.7)
	# Desde el agua, cerca del buque: los aviones se van y atrás sigue explotando
	_fuego.tira = false
	var aca := buque - a * 190.0 - a.cross(Vector3.UP) * 165.0
	aca.y = 9.0
	ojo.fov = 44.0
	Sonidos.tocar(&"avion_pasa")
	var va := 0.0
	while va < 4.6:
		ojo.position = aca + Vector3(0, sin(va * 1.1) * 0.5, 0) + a * va * 3.0 - _vuelo.lugar()
		ojo.look_at(_vuelo.global_position + buque + Vector3.UP * (22.0 + va * 5.0) - _vuelo.lugar())
		ojo.rotate_object_local(Vector3.BACK, sin(va * 0.9) * 0.015)
		await get_tree().process_frame
		va += get_process_delta_time()
	ojo.queue_free()


func _al_que_le_dan() -> void:
	_golpes += 1
	_piloto.sacudir(1.0)
	_piloto.ruidos.le_dieron()
	_piloto.tablero.dano = _golpes / float(AGUANTA)
	_vuelo.estelas.dano = _piloto.tablero.dano
	if _golpes >= AGUANTA and _perdio == "":
		_perdio = "Te derribaron."


## Negro, y la radio. El que falta no contesta.
func _el_silencio() -> void:
	trecho = Trecho.SILENCIO
	($Pantalla/Telon as ColorRect).color.a = 1.0
	_orquesta.stop()
	# La grabación larga se calla acá y sigue a la vuelta, donde había quedado
	_anotar_la_radio()
	_aviadores.stop()
	Sonidos.parar(&"avion_adentro", 0.15)
	Sonidos.parar(&"viento_fuerte", 0.4)
	await _pausa(2.6)
	if not _apurado:
		Sonidos.bucle(&"radio_estatica", 0.8)
	await _pausa(1.6)
	await _decir("vuelta_1")
	await _pausa(0.7)
	await _decir("vuelta_2")
	await _pausa(2.4)
	await _decir("vuelta_3")
	await _pausa(2.8)
	await _decir("vuelta_4")
	await _pausa(3.2)
	Sonidos.parar(&"radio_estatica", 2.5)


func _la_vuelta() -> void:
	trecho = Trecho.VUELTA
	if not _apurado:
		_orquesta.stream = MUSICA_VUELTA
		_orquesta.volume_db = -4.0
		_orquesta.play()
	if _baja:
		_baja.kill()
	_vuelo.altura = 2130.0
	_vuelo.alejar_islas()
	_vuelo.inclina = Vector3.ZERO
	_vuelo.sacudida = 0.8
	_vuelo.faltan(3)
	_vuelo.atardecer(1.0)
	_cine.pulso = 0.9
	# Al lugar del cuatro no lo ocupó nadie
	_cine.plano(Vector3(64, 9, 66), Vector3(12, -1, 4), 38.0, _vuelo, 24.0, Vector3(54, 8, 58), Vector3(16, -1, 8))
	if not _apurado:
		Sonidos.bucle(&"viento_suave", 3.0)
		Sonidos.bucle(&"avion_adentro", 6.0)
	await _pantalla.abrir_telon(3.0 if not _apurado else 0.1)
	if _va_la_radio > 0.0:
		_se_oye("halcones", SE_OYE_A - 3.0, _va_la_radio)
	await _pausa(7.0)
	_subtitular(CUANTOS)
	await _pausa(7.5)
	_subtitular("")
	await _pausa(3.0)
	if not _apurado:
		await _volver_a_casa()
	Sonidos.parar(&"avion_adentro", 4.0)
	await _pantalla.cerrar_telon(3.4 if not _apurado else 0.1)
	await _pausa(1.2)


## El jugador trae el avión de vuelta, sin que nadie le tire, mientras dura lo que falta de la grabación.
func _volver_a_casa() -> void:
	await _pantalla.cerrar_telon(0.5)
	_cine.cerrar_franjas(false)
	_armar_piloto()
	_piloto.crucero = Vector2(180.0, 215.0)
	_vuelo.lugares = JUEGAN
	_vuelo.altura = 1900.0
	_piloto.empezar(0)
	_perdio = ""
	await _pantalla.abrir_telon(0.8)
	_pantalla.mostrar_objetivo("Volvé a casa")
	_pantalla.mostrar_mensaje("Espacio: adelantar", 4.0)
	_en_casa = false
	var va := 0.0
	while not _en_casa and _perdio == "" and (va < 24.0 or (_aviadores.playing and va < 110.0)):
		await get_tree().process_frame
		va += get_process_delta_time()
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(2.5 if not _en_casa else 0.2)
	_aviadores.stop()
	_dejar_el_avion()
	_vuelo.lugares = Vuelo.LUGARES


func _unhandled_input(evento: InputEvent) -> void:
	if is_instance_valid(_piloto) and _piloto.activo:
		if trecho == Trecho.VUELTA and evento.is_action_pressed("saltar"):
			_en_casa = true
		return
	super(evento)


# --- Martín y la radio

func _con_martin() -> void:
	trecho = Trecho.MARTIN
	Sonidos.parar(&"avion_adentro", 0.5)
	_bajar_a_tierra()
	_apurado = false
	_luz_de_la_tarde()
	_sosa().poner_en(SOSA_ESPERA, _horizonte.position)
	_asentar_a_todos()
	Sonidos.bucle(&"viento_suave", 2.0)
	Sonidos.bucle(&"radio_estatica", 3.0)
	if _orquesta.playing:
		create_tween().tween_property(_orquesta, "volume_db", -50.0, 9.0).set_ease(Tween.EASE_IN)
	for nombre: String in ["Martín", "Beto"]:
		_gente[nombre].cuerpo.mirar(_radio, 1.0)
	_de_frente_los_dos()
	await _pantalla.abrir_telon(2.4)
	_subtitular(TARDE)
	await _pausa(4.2)
	_subtitular("")
	await _pausa(1.2)
	await _pantalla.cerrar_telon(0.5)
	_apurado = false
	_ser_martin(Vector2(-4.55, -1.75), _radio.position + Vector3(0, 0.2, 0))
	_jugador.altura_ojos = 1.55
	await _pantalla.abrir_telon(0.8)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Escuchá las noticias por la radio")
	_poner_gesto(_oir_noticias, "Subir el volumen", _radio.position + Vector3.UP * 0.18, Vector3(0.6, 0.6, 0.6))
	await _hacer(_oir_noticias)


## La luz baja de la tarde, que le saca color al pasto y a la turba.
func _luz_de_la_tarde() -> void:
	_paisaje.iluminar(0.95, 0.60, 1.15, Color(1.0, 0.85, 0.64), Color(0.50, 0.55, 0.60))
	_aire.fog_density = 0.0036
	_aire.adjustment_saturation = 0.92


func _las_noticias() -> void:
	trecho = Trecho.NOTICIAS
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	await _acercar(_radio.position + Vector3.UP * 0.12, 0.85)
	await _esperar(0.6)
	_dialogo.empezar("noticias_1")
	await _callarse(0.4)
	await _pasar_a_la_escena()
	martin.show()
	_mudar(martin, ESTAN["Martín"][0], ESTAN["Martín"][1])
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.torso = Vector3(0.16, 0, 0)
	martin.cuerpo.mirar(_radio)
	beto.cuerpo.mirar(_radio)
	_asentar_a_todos()
	_primer_plano("Martín", _radio.position, 0.92, 0.55, -0.12, 31.0, 14.0, 0.14)
	await _pantalla.abrir_telon(0.5)
	await _pausa(0.8)
	await _decir("noticias_2")
	# La estática se come lo que sigue
	await _pausa(1.6)
	_primer_plano("Beto", "Martín", 0.84, -0.62, 0.0, 30.0)
	beto.cuerpo.mirar(martin, 2.0)
	await _pausa(1.1)
	await _decir("noticias_3")
	await _pausa(1.0)
	martin.cuerpo.mirar(beto, 1.6)
	_primer_plano("Martín", "Beto", 0.84, 0.62, -0.03, 30.0)
	await _pausa(1.5)
	await _decir("noticias_4")
	Sonidos.parar(&"radio_estatica", 3.0)
	await _pausa(1.6)
	ramon.cuerpo.mirar(_cielo, 1.2)
	_primer_plano("Ramón", _horizonte.position, 0.88, 0.48, -0.06, 32.0, 14.0, 0.12)
	await _pausa(1.8)
	await _decir("noticias_5")
	await _pausa(1.4)
	for i: Interprete in [beto, martin]:
		i.cuerpo.mirar(_cielo, 1.4)
	_sosa().mirar(_cielo, 0.6)
	# Los cuatro mirando para arriba, y no pasa nada
	var c := _piso(-3.3, 3.6, 1.55)
	_cine.plano(c, _piso(-1.9, -9.0, 0.7), 46.0, _sosa(), 10.0, c + Vector3(0.05, 0.10, -0.55), _piso(-1.9, -9.0, 3.4))
	await _pausa(7.5)


func _fin() -> void:
	trecho = Trecho.FIN
	tiempo = Tiempo.FIN
	await _pantalla.cerrar_telon(3.0 if not _apurado else 0.2)
	_orquesta.stop()
	terminado = true
	await _esperar(1.4)
	_pantalla.mostrar_final("Seguir: el Atlántico Sur", EL_ATLANTICO)
