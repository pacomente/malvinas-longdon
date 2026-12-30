class_name ElCieloEnGuerra
extends DespuesDeLaBatalla
## Capítulo IV, escena 2, "El cielo en guerra". La cámara deja a Martín y sube: cuatro A-4B cruzan el Atlántico, bajan hasta las olas y a la vuelta falta uno.
## Termina con Martín, que escucha las noticias por la radio. La secuencia la pidió el autor; las líneas y los carteles los escribió Claude.

enum Trecho { IDA, SILENCIO, VUELTA, MARTIN, NOTICIAS, FIN }

const DONDE := "El Atlántico Sur, 1982"
const QUIENES := "A-4B Skyhawk del Grupo 5 de Caza. Salían de Río Gallegos."
const CUANTOS := "En la guerra murieron 55 integrantes de la Fuerza Aérea Argentina."
const TARDE := "12 de junio de 1982, a la tarde"
const MUSICA_IDA: AudioStream = preload("res://assets/sonidos/musica_cielo.ogg")
const MUSICA_VUELTA: AudioStream = preload("res://assets/sonidos/musica_cielo_vuelta.ogg")
const RASANTE := 13.0
## Dura lo mismo que la música, que se corta en seco.
const DURA_LA_IDA := 73.3

var trecho := Trecho.IDA

var _vuelo: Vuelo
var _orquesta := AudioStreamPlayer.new()
var _escondidos: Array[Node3D] = []
var _aire_de_abajo: Environment
var _oir_noticias := Gesto.new()
## Lo que va de la ida, para que los planos caigan con la música.
var _va := 0.0
var _baja: Tween
## El volumen del ambiente de siempre, para devolverlo aunque se salga en medio de una frase.
@onready var _ambiente_normal := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambiente"))


func _contar() -> void:
	await _la_ida()
	await _el_silencio()
	await _la_vuelta()
	await _con_martin()
	await _las_noticias()
	await _fin()


func _process(delta: float) -> void:
	super(delta)
	_va += delta


## La radio quedó al lado de Martín y de Beto.
func _lugar_de_la_radio() -> Vector2:
	return Vector2(-4.10, -0.62)


# --- El cielo

func _subir() -> void:
	_vuelo = Vuelo.new()
	add_child(_vuelo)
	for n in get_children():
		if n is Node3D and n != _vuelo and n != _cine and (n as Node3D).visible:
			(n as Node3D).hide()
			_escondidos.append(n)
	var ambiente := find_child("Ambiente") as WorldEnvironment
	_aire_de_abajo = ambiente.environment
	ambiente.environment = _vuelo.aire
	_cine.far = 30000.0
	(_cine.attributes as CameraAttributesPractical).dof_blur_amount = 0.0
	_orquesta.bus = &"Musica" if AudioServer.get_bus_index(&"Musica") >= 0 else &"Master"
	add_child(_orquesta)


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


func _exit_tree() -> void:
	super()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Ambiente"), _ambiente_normal)


## Mientras hablan por radio, la música y el motor les dejan lugar.
func _por_radio(id: String) -> void:
	var ambiente := AudioServer.get_bus_index(&"Ambiente")
	var antes := _ambiente_normal
	var bajar := create_tween().set_parallel()
	bajar.tween_property(_orquesta, "volume_db", -11.0, 0.35)
	bajar.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(ambiente, db), antes, antes - 5.0, 0.35)
	await _decir(id)
	bajar.kill()
	if _apurado:
		AudioServer.set_bus_volume_db(ambiente, antes)
		return
	var subir := create_tween().set_parallel()
	subir.tween_property(_orquesta, "volume_db", -5.0, 0.8)
	subir.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(ambiente, db), antes - 5.0, antes, 0.8)


## Espera hasta ese segundo de la música.
func _hasta_el(segundo: float) -> void:
	while _va < segundo and not _apurado:
		await get_tree().process_frame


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
	# El guía
	_cine.pulso = 1.3
	_cine.plano(Vector3(-4.9, 1.9, -6.6), Vector3(0.0, 0.75, -2.3), 32.0, _vuelo, 11.0, Vector3(-4.2, 1.8, -5.2))
	_cine.ir_con(_vuelo.avion(0), Vector3.ZERO)
	await _hasta_el(20.0)
	await _por_radio("cielo_1")
	await _hasta_el(29.4)
	# Bajan: uno atrás del otro, adentro del manto
	_cine.pulso = 1.8
	_inclinar(Vector3(-0.17, 0, 0.16), 2.2)
	_volar_a(1240.0, 7.6, Tween.TRANS_QUAD)
	_cine.plano(Vector3(-26, 9, -46), Vector3(9, -2, 14), 40.0, _vuelo, 8.0, Vector3(-30, 12, -30), Vector3(8, -3, 10))
	await _hasta_el(36.4)
	# Y de golpe, el mar y las islas a la derecha
	_vuelo.acercar_islas(6500.0, -100.0)
	_vuelo.sacudida = 1.9
	_volar_a(RASANTE + 4.0, 10.6)
	_cine.plano(Vector3(-6, 7.5, 60), Vector3(9, -9, -60), 48.0, _vuelo, 11.0, Vector3(-3, 6.0, 52), Vector3(11, -1, -60))
	await _hasta_el(43.4)
	_inclinar(Vector3.ZERO, 3.4)
	await _hasta_el(47.4)
	# Rasantes
	_volar_a(RASANTE, 2.0)
	_cine.pulso = 2.2
	_cine.plano(Vector3(-40, -5.4, -9), Vector3(12, 0.5, 7), 36.0, _vuelo, 9.0, Vector3(-34, -6.4, -3), Vector3(12, 0.5, 9))
	await _hasta_el(49.4)
	await _por_radio("cielo_5")
	await _hasta_el(55.0)
	_cine.pulso = 1.2
	_cine.plano(Vector3(-13, -4.0, -120), Vector3(13, 0, 10), 17.0, _vuelo, 7.0, Vector3(-11, -4.6, -100))
	await _hasta_el(61.0)
	# Le pasan por arriba
	if not _apurado:
		Sonidos.tocar(&"avion_rasante")
	_cine.pulso = 2.6
	_cine.plano(Vector3(6, -8.2, -135), Vector3(7, 0.5, 0), 38.0, _vuelo, 4.6, Vector3(6, -7.6, 58), Vector3(9, 1.5, 0))
	_cine.pasar_de_largo()
	await _hasta_el(65.6)
	_cine.pulso = 1.8
	# Otro tramo de costa: acá la tierra se mete en el camino
	_vuelo.acercar_islas(5200.0, 350.0)
	_cine.plano(Vector3(4, 5.0, 58), Vector3(10, 1.0, -80), 38.0, _vuelo, 9.0, Vector3(4, 4.0, 74), Vector3(11, 2.0, -80), 30.0)
	await _hasta_el(DURA_LA_IDA)


## Negro, y la radio. El que falta no contesta.
func _el_silencio() -> void:
	trecho = Trecho.SILENCIO
	($Pantalla/Telon as ColorRect).color.a = 1.0
	_orquesta.stop()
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
	await _pausa(7.0)
	_subtitular(CUANTOS)
	await _pausa(7.5)
	_subtitular("")
	await _pausa(3.0)
	Sonidos.parar(&"avion_adentro", 4.0)
	await _pantalla.cerrar_telon(3.4 if not _apurado else 0.1)
	await _pausa(1.2)


# --- Martín y la radio

func _con_martin() -> void:
	trecho = Trecho.MARTIN
	Sonidos.parar(&"avion_adentro", 0.5)
	_bajar_a_tierra()
	_apurado = false
	# La luz baja de la tarde, que le saca color al pasto y a la turba
	_paisaje.iluminar(0.95, 0.60, 1.15, Color(1.0, 0.85, 0.64), Color(0.50, 0.55, 0.60))
	_aire.fog_density = 0.0036
	_aire.adjustment_saturation = 0.92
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
	Decisiones.viene_del_amanecer = true
	_pantalla.mostrar_final("Seguir: el repliegue", REPLIEGUE)
