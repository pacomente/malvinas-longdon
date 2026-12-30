class_name ElAtlanticoSur
extends ElCieloEnGuerra
## Capítulo IV, escena 3, "El Atlántico Sur": el 4 de mayo de 1982, dos Super Étendard de la Armada Argentina y el HMS Sheffield.
## Es una reconstrucción de algo que pasó antes de Longdon: lleva su fecha en pantalla y Martín no participa. Termina con los cuatro y la radio.
## Las tres líneas del final (naval_2 a naval_4) son del autor, palabra por palabra. Los carteles y la frase de la radio los escribió Claude.

enum Pasaje { ANTES, AVIONES, BUQUE, LANZAMIENTO, MISIL, GOLPE, FUEGO, HUNDIDO, RADIO, FIN }

const BELGRANO := "El 2 de mayo de 1982, un submarino británico hundió el crucero ARA General Belgrano. Murieron 323 argentinos."
const EL_4_DE_MAYO := "4 de mayo de 1982. Treinta y nueve días antes."
const LOS_AVIONES := "Dos Super Étendard de la Armada Argentina. Habían salido de Río Grande."
const EL_BUQUE := "El destructor HMS Sheffield, de la Marina Real británica."
const LOS_MUERTOS := "En el HMS Sheffield murieron 20 tripulantes."
const SE_HUNDIO := "El HMS Sheffield se hundió el 10 de mayo, mientras lo remolcaban."
## Metros por segundo.
const MISIL := 315.0
const NAVEGA := 9.0
const SONIDO := 340.0
## Qué segundo de la animación de hundirse muestra al buque escorado.
const ESCORADO := 10.0

var pasaje := Pasaje.ANTES

var _mar: MarDeGuerra
var _mueve: Tween


func _contar() -> void:
	await _antes()
	await _los_aviones()
	await _el_buque()
	await _el_lanzamiento()
	await _el_misil()
	await _el_golpe()
	await _el_fuego()
	await _hundido()
	await _la_radio()
	await _fin()


func _nuevo_vuelo() -> Vuelo:
	_mar = MarDeGuerra.new()
	return _mar


## Qué se ve y a cuánto corre el agua. El origen queda a esa altura.
func _en_el_mar(altura: float, rapidez: float, aviones: bool, misil: bool) -> void:
	if _baja:
		_baja.kill()
	if _mueve:
		_mueve.kill()
	_mar.altura = altura
	_mar.rapidez = rapidez
	_mar.mostrar_aviones(aviones)
	_mar.misil.visible = misil
	if not misil:
		_mar.encender(false)
	_mar.quitar_barco()


func _suena(id: StringName, si: bool, segundos := 0.6) -> void:
	if si and not _apurado:
		Sonidos.bucle(id, segundos)
	else:
		Sonidos.parar(id, segundos)


func _callar_el_mar() -> void:
	for id: StringName in [&"mar_abierto", &"buque_navega", &"avion_adentro", &"misil_vuela", &"viento_fuerte"]:
		Sonidos.parar(id, 0.6)


# --- Dos días antes, en negro

func _antes() -> void:
	pasaje = Pasaje.ANTES
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Decisiones.viene_del_amanecer = false
	_subir()
	_en_el_mar(14.0, Vuelo.RAPIDEZ, true, false)
	_suena(&"mar_abierto", true, 3.0)
	await _pausa(1.6)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	_subtitular(BELGRANO)
	await _pausa(7.6)
	_subtitular("")
	await _pausa(1.4)


# --- Los aviones, pegados al agua

func _los_aviones() -> void:
	pasaje = Pasaje.AVIONES
	_en_el_mar(13.0, Vuelo.RAPIDEZ, true, false)
	_mar.sacudida = 1.7
	_suena(&"viento_fuerte", true, 1.5)
	_suena(&"avion_adentro", true, 2.0)
	_suena(&"mar_abierto", false, 3.0)
	_cine.pulso = 1.8
	# Vienen: dos manchas sobre el horizonte, y crecen
	_cine.plano(Vector3(-12, -4.6, -150), Vector3(12, 0.5, 0), 15.0, _vuelo, 8.0, Vector3(-9, -5.0, -96))
	await _pantalla.abrir_telon(1.6 if not _apurado else 0.1)
	_subtitular(EL_4_DE_MAYO)
	await _pausa(5.4)
	_subtitular("")
	await _pausa(0.8)
	# De costado, con el misil del lado de allá
	_cine.pulso = 1.5
	_cine.plano(Vector3(-15, 1.6, -13), Vector3(3, 0.0, 1), 40.0, _vuelo, 9.0, Vector3(-12.5, 1.2, -6), Vector3(4, 0.0, 3))
	await _pausa(0.8)
	_subtitular(LOS_AVIONES)
	await _pausa(6.4)
	_subtitular("")
	await _pausa(0.8)
	# Desde atrás: el mar vacío adelante
	_cine.pulso = 2.0
	_cine.plano(Vector3(13.5, 4.4, 74), Vector3(13.5, -2.5, -80), 40.0, _vuelo, 6.0, Vector3(13.5, 3.6, 64))
	await _pausa(5.4)


# --- El buque, que no sabe

func _el_buque() -> void:
	pasaje = Pasaje.BUQUE
	_en_el_mar(0.0, NAVEGA, false, false)
	_mar.poner_barco(Vector2.ZERO, 0.0, 1.0)
	_suena(&"viento_fuerte", false)
	_suena(&"avion_adentro", false)
	_suena(&"buque_navega", true, 0.5)
	_cine.pulso = 0.7
	_cine.plano(Vector3(-62, 9.5, -118), Vector3(0, 9, -6), 34.0, _vuelo, 11.0, Vector3(-74, 9.0, -92), Vector3(0, 9, 4))
	await _pausa(1.2)
	_subtitular(EL_BUQUE)
	await _pausa(5.6)
	_subtitular("")
	await _pausa(1.6)
	# Las antenas dan vueltas
	_cine.plano(Vector3(-22, 17.0, -32), Vector3(0, 19.0, -4), 32.0, _vuelo, 7.0, Vector3(-20, 18.5, -27), Vector3(0, 20.5, -3))
	await _pausa(4.6)
	# La popa, la bandera y la estela que queda atrás
	var popa := Vector3(-8.8, 13.6, 27)
	_cine.plano(popa, Vector3(3, 5.0, 90), 46.0, _vuelo, 7.0, Vector3(-8.4, 13.4, 29))
	_cine.ir_con(_mar.en_cubierta(Vector3(-popa.z, popa.y, popa.x)), popa)
	await _pausa(4.8)


# --- Suben un pasaje, buscan y tiran

func _el_lanzamiento() -> void:
	pasaje = Pasaje.LANZAMIENTO
	_en_el_mar(16.0, Vuelo.RAPIDEZ, true, false)
	_suena(&"buque_navega", false)
	_suena(&"viento_fuerte", true, 0.3)
	_suena(&"avion_adentro", true, 0.3)
	_mar.sacudida = 1.4
	_cine.pulso = 1.6
	# Suben para que el radar vea
	_cine.plano(Vector3(-34, -7, 38), Vector3(18, 2, -8), 44.0, _vuelo, 7.0, Vector3(-32, -13, 34), Vector3(18, 1, -8))
	_inclinar(Vector3(0.16, 0, 0), 1.4)
	_volar_a(70.0, 4.6)
	await _pausa(2.8)
	_inclinar(Vector3.ZERO, 1.6)
	await _pausa(2.0)
	# Debajo del ala derecha
	_cine.pulso = 1.2
	_cine.plano(Vector3(9.6, -3.4, -9.6), Vector3(1.6, -1.9, 0.2), 46.0, _vuelo, 5.0, Vector3(10.4, -4.0, -8.4), Vector3(1.8, -3.0, -1.0))
	_volar_a(46.0, 5.0)
	await _pausa(1.8)
	if not _apurado:
		await _soltar()
	# Se da vuelta y se va, sin mirar
	_cine.pulso = 1.8
	_mar.colgado(0).hide()
	_cine.plano(Vector3(2, 5.5, 40), Vector3(6, -1, -60), 46.0, _vuelo, 6.0, Vector3(2, 5.0, 46))
	_inclinar(Vector3(0.05, 0.10, 1.05), 1.5)
	create_tween().tween_method(_mar.desviar, Vector3.ZERO, Vector3(-150, 6, 0), 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _pausa(4.2)


func _soltar() -> void:
	var cuelga := _mar.colgado(0)
	var desde := cuelga.global_position - _mar.global_position
	cuelga.hide()
	_mar.misil.show()
	_mar.misil.rotation = Vector3.ZERO
	_mar.misil.position = desde
	_mar.encender(false)
	_mueve = create_tween().set_parallel()
	_mueve.tween_property(_mar.misil, "position:y", desde.y - 5.2, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_mueve.tween_property(_mar.misil, "position:z", desde.z + 1.2, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_mueve.tween_property(_mar.misil, "rotation:x", -0.05, 0.9)
	await _pausa(0.9)
	_mueve.kill()
	_mar.soltar_humo(60.0)
	_mar.encender(true)
	if not _apurado:
		Sonidos.tocar(&"misil_sale")
	_mueve = create_tween().set_parallel()
	_mueve.tween_property(_mar.misil, "position:z", -620.0, 4.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_mueve.tween_property(_mar.misil, "position:y", desde.y - 9.0, 2.0).set_trans(Tween.TRANS_SINE)
	await _pausa(1.7)


# --- El misil, solo

func _el_misil() -> void:
	pasaje = Pasaje.MISIL
	_mar.inclina = Vector3.ZERO
	_en_el_mar(8.5, MISIL, false, true)
	_mar.misil.position = Vector3.ZERO
	_mar.misil.rotation = Vector3.ZERO
	_mar.encender(true)
	_mar.soltar_humo(MISIL)
	_suena(&"avion_adentro", false, 0.3)
	_suena(&"misil_vuela", true, 0.2)
	_cine.pulso = 2.2
	_cine.plano(Vector3(-3.6, 1.5, -8.5), Vector3(0.2, -0.1, 1.0), 38.0, _vuelo, 5.0, Vector3(-4.4, 1.2, -5.0), Vector3(0.0, -0.1, 1.0))
	await _pausa(3.4)
	# Desde atrás: adelante, chiquito, aparece el buque de costado
	_mar.poner_barco(Vector2(0, -3300), -PI * 0.5, 1.0)
	_mueve = create_tween()
	_mueve.tween_property(_mar.barco, "position:z", -3300.0 + MISIL * 8.0, 8.0)
	_cine.pulso = 1.8
	_cine.plano(Vector3(2.0, 2.3, 13), Vector3(0.2, -6.0, -60), 34.0, _vuelo, 8.0, Vector3(1.2, 1.9, 11), Vector3(0.1, -4.5, -60), 25.0)
	await _pausa(6.0)


# --- El golpe, visto y oído de lejos

func _el_golpe() -> void:
	pasaje = Pasaje.GOLPE
	_en_el_mar(0.0, NAVEGA, false, true)
	_mar.poner_barco(Vector2.ZERO, 0.0, 1.0)
	_suena(&"misil_vuela", false, 0.15)
	_suena(&"viento_fuerte", false)
	_suena(&"buque_navega", true, 0.3)
	_mar.soltar_humo(0.0)
	# Desde la cubierta: una luz sobre el agua
	_mar.misil.rotation = Vector3(0, PI * 0.5, 0)
	_mar.misil.position = Vector3(2700, 7, -400)
	_mar.encender(true, 17.0)
	_mueve = create_tween()
	_mueve.tween_property(_mar.misil, "position", Vector3(2700 - MISIL * 4.4, 6, -185), 4.4)
	_cine.pulso = 0.7
	var parado := Vector3(0.5, 14.5, 33)
	_cine.plano(parado, Vector3(60, 5.5, 24), 40.0, _vuelo, 5.0, Vector3(0.9, 14.5, 33), Vector3(60, 6.5, 24), 33.0)
	_cine.ir_con(_mar.en_cubierta(Vector3(-parado.z, parado.y, parado.x)), parado)
	await _pausa(4.2)
	# De afuera, el buque entero
	_cine.pulso = 0.6
	var ojo := Vector3(255, 7.5, 95)
	_cine.plano(ojo, Vector3(0, 13, 0), 31.0, _vuelo, 14.0, ojo + Vector3(-14, 0.5, -8))
	if _mueve:
		_mueve.kill()
	var golpe := _mar.punto_del_golpe()
	_mar.misil.position = golpe + Vector3(MISIL * 1.5, 4.0, -8)
	_mar.encender(true, 1.6)
	_mueve = create_tween()
	_mueve.tween_property(_mar.misil, "position", golpe + Vector3(2, 0, 0), 1.5)
	await _pausa(1.5)
	_mar.misil.hide()
	_mar.encender(false)
	_mar.pegar()
	create_tween().tween_property(_mar, "rapidez", 2.0, 8.0)
	create_tween().tween_property(_mar, "deja_estela", 0.12, 7.0)
	# El sonido tarda en llegar
	await _pausa(ojo.distance_to(golpe) / SONIDO)
	if not _apurado:
		Sonidos.tocar(&"golpe_buque")
		Sonidos.temblo.emit(0.25)
	_suena(&"buque_navega", false, 3.0)
	_suena(&"mar_abierto", true, 3.0)
	await _pausa(8.0)
	await _pantalla.cerrar_telon(1.2 if not _apurado else 0.05)


# --- El fuego

func _el_fuego() -> void:
	pasaje = Pasaje.FUEGO
	_en_el_mar(0.0, 0.0, false, false)
	_mar.poner_barco(Vector2.ZERO, 0.0, 0.0)
	_mar.arder(1.0)
	_mar.humo_hecho()
	_suena(&"buque_navega", false)
	_suena(&"mar_abierto", true, 1.0)
	_suena(&"viento_suave", true, 2.0)
	_cine.pulso = 0.7
	_cine.plano(Vector3(76, 8.0, -34), Vector3(0, 9, -4), 40.0, _vuelo, 11.0, Vector3(70, 8.0, -20), Vector3(0, 10, -2))
	await _pausa(0.6)
	await _pantalla.abrir_telon(1.6 if not _apurado else 0.1)
	await _pausa(6.0)
	# A la tarde sigue ardiendo
	_mar.atardecer(1.0)
	_cine.plano(Vector3(-330, 16, 400), Vector3(40, 62, 0), 42.0, _vuelo, 15.0, Vector3(-350, 24, 380), Vector3(45, 64, 0))
	await _pausa(2.0)
	_subtitular(LOS_MUERTOS)
	await _pausa(7.0)
	_subtitular("")
	await _pausa(2.0)
	await _pantalla.cerrar_telon(2.2 if not _apurado else 0.05)


## El mismo lugar, primero con el buque escorado y después sin nada.
func _hundido() -> void:
	pasaje = Pasaje.HUNDIDO
	_en_el_mar(0.0, 0.0, false, false)
	_mar.poner_barco(Vector2.ZERO, 0.0, 0.0)
	_mar.atardecer(0.0)
	_mar.arder(0.10)
	_mar.escorar(ESCORADO)
	_mar.humo_hecho()
	_cine.pulso = 0.6
	_cine.plano(Vector3(150, 9, -150), Vector3(0, 14, 0), 36.0, _vuelo, 22.0, Vector3(140, 9, -140))
	await _pausa(0.8)
	await _pantalla.abrir_telon(1.8 if not _apurado else 0.1)
	await _pausa(5.4)
	await _pantalla.cerrar_telon(1.4 if not _apurado else 0.05)
	_mar.quitar_barco()
	await _pausa(0.8)
	await _pantalla.abrir_telon(1.8 if not _apurado else 0.1)
	_subtitular(SE_HUNDIO)
	await _pausa(6.6)
	_subtitular("")
	await _pausa(1.8)
	await _pantalla.cerrar_telon(2.6 if not _apurado else 0.1)
	_callar_el_mar()


# --- Los cuatro y la radio

func _la_radio() -> void:
	pasaje = Pasaje.RADIO
	trecho = Trecho.NOTICIAS
	_bajar_a_tierra()
	_callar_el_mar()
	_apurado = false
	_luz_de_la_tarde()
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var sosa := _sosa()
	sosa.poner_en(SOSA_VIENE[2], _horizonte.position)
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.torso = Vector3(0.14, 0, 0)
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(_radio)
	_gente["Ramón"].cuerpo.mirar(_horizonte)
	_asentar_a_todos()
	Sonidos.bucle(&"viento_suave", 1.5)
	Sonidos.bucle(&"radio_estatica", 1.2)
	# La radio adelante, y ellos atrás
	var r := _radio.position
	_cine.pulso = 0.9
	_cine.plano(r + Vector3(-0.62, 0.34, -1.25), r + Vector3(0.42, 0.24, 1.2), 42.0, _radio, 9.0, r + Vector3(-0.50, 0.34, -1.12))
	await _pantalla.abrir_telon(1.8)
	_subtitular(TARDE)
	await _pausa(3.4)
	_subtitular("")
	await _pausa(0.6)
	await _decir("naval_1")
	await _pausa(1.2)
	beto.cuerpo.mirar(martin, 1.6)
	_primer_plano("Beto", "Martín", 0.84, -0.62, 0.0, 30.0)
	await _pausa(1.3)
	await _decir("naval_2")
	await _pausa(0.7)
	_primer_plano("Martín", "Beto", 0.84, 0.62, -0.02, 30.0)
	await _pausa(1.7)
	await _decir("naval_3")
	await _pausa(1.0)
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(sosa, 1.2)
	sosa.dar_frente((martin.global_position + beto.global_position) * 0.5)
	sosa.mirar(_cabeza_de(martin))
	_a_sosa()
	await _pausa(1.4)
	await _decir("naval_4")
	await _pausa(1.4)
	Sonidos.parar(&"radio_estatica", 3.0)
	sosa.mirar(null)
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(_horizonte, 1.0)
	_los_cuatro_de_atras()
	await _pausa(6.5)


func _fin() -> void:
	pasaje = Pasaje.FIN
	tiempo = Tiempo.FIN
	await _pantalla.cerrar_telon(3.0 if not _apurado else 0.2)
	terminado = true
	await _esperar(1.4)
	Decisiones.viene_del_amanecer = true
	_pantalla.mostrar_final("Seguir: el repliegue", REPLIEGUE)
