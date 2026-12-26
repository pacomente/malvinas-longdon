extends Prueba
## Juega la etapa uno del capítulo tres con teclas y mouse simulados.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_3.tscn

const RESPUESTAS: Array[String] = ["¿Todo el partido?", "Se me duerme el brazo", "(aguantar)"]

var _tele: Televisor


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tabla := TablaDialogos.new("res://datos/dialogos_3.csv")
	_revisar("la tabla del capítulo 3 no tiene errores", tabla.errores.is_empty())
	_revisar("están las tres respuestas", tabla.filas("martin_1").map(func(f: Dictionary) -> String: return f["texto"]) == Array(RESPUESTAS))
	for cual: int in 3:
		await _probar_historia(cual)
	terminar()


func _dice(quien: String, texto: String) -> bool:
	return _caja.visible and _nombre.text == quien and _texto.text == texto


func _mouse(x: float) -> void:
	var evento := InputEventMouseMotion.new()
	evento.relative = Vector2(x, 0)
	_tele._unhandled_input(evento)


func _probar_historia(cual: int) -> void:
	var r := "respuesta %d: " % (cual + 1)
	Inventario.vaciar()
	_abrir("res://escenas/capitulo_3.tscn")
	var escena: Capitulo3 = _escena
	_tele = escena.get_node("Tele")
	var papa: Personaje = escena.get_node("Papa")
	var mama: Personaje = escena.get_node("Mama")
	await _esperar(1.0)
	_revisar(r + "empieza con el aviso, en negro", (escena.get_node("Pantalla/Aviso") as Control).visible and _telon.color.a > 0.99)
	await _tecla(KEY_E)
	await _esperar(2.0)
	_revisar(r + "título con la fecha", _titulo.text == "La Plata, 25 de junio de 1978")
	await _esperar(5.5)
	_revisar(r + "objetivo: acomodar la antena", _se_ve_objetivo("Acomodá la antena") and _telon.color.a < 0.01)
	_revisar(r + "la tele hace lluvia y el relato se corta", _tele.senal < 0.05 and _nombre.text == "Relator" and _caja.visible)
	_revisar(r + "la foto de Laura sigue con él", Inventario.tiene("foto_laura"))
	await _tecla(KEY_E)
	_revisar(r + "E no saltea el relato", _nombre.text == "Relator" and escena.paso == Capitulo3.Paso.ENTRAR)

	# Camina hasta la tele por el costado del sillón
	await _caminar_hasta(Vector3(-1.75, 0, 1.3))
	await _caminar_hasta(Vector3(-1.75, 0, -1.2))
	await _caminar_hasta(Vector3(-0.95, 0, -1.5))
	_revisar(r + "se llega caminando hasta la antena", _jugador.global_position.distance_to(Vector3(-0.95, 0, -1.5)) < 0.4)
	await _mirar_a(Vector3(-0.15, 1.0, -1.2))
	_revisar(r + "cartel: Acomodar la antena", _cartel.visible and _cartel.text.contains("Acomodar la antena"))
	await _tecla(KEY_E)
	await _esperar(1.8)
	_revisar(r + "queda detrás de la tele, mirando a los padres", _tele.acomodando and _jugador.camara().is_current() and _jugador.global_position.z < -1.6 and (-_jugador.camara().global_basis.z).z > 0.8)

	# Pasarse de largo no alcanza: hay que dejarla quieta
	if cual == 0:
		_apretar(KEY_D, true)
		await _esperar(2.3)
		_apretar(KEY_D, false)
		_revisar(r + "con la D gira, y si se pasa no engancha", _tele.acomodando and _tele._angulo > 1.0)
	for i in 400:
		var falta := Televisor.MEJOR_ANGULO - _tele._angulo
		if absf(falta) < 0.03:
			break
		_mouse(clampf(falta / Televisor.SENSIBILIDAD_MOUSE, -12.0, 12.0))
		await get_tree().physics_frame
	await _esperar(0.5)
	_revisar(r + "con el mouse aparece la señal", _tele.senal > 0.95 and _tele.acomodando)
	await _esperar(1.0)
	_revisar(r + "al sostenerla, papá: No la toques", _dice("Papá", "¡No la toques! Así, así. Quedate ahí parado.") and not _tele.acomodando)
	await _esperar(0.9)
	_revisar(r + "papá levanta la mano y Martín lo mira", _animacion(papa) == "Quieto" and _mirando(papa))
	var angulo := _tele._angulo
	_mouse(300.0)
	_revisar(r + "la antena ya no se mueve", _tele._angulo == angulo)
	await _esperar(3.2)
	_revisar(r + "aparecen tres respuestas", _opciones.visible and _renglones() == 3)
	await _tecla([KEY_1, KEY_2, KEY_3][cual])
	if cual == 2:
		_revisar(r + "aguantar no se dice", not _opciones.visible and not _caja.visible)
	else:
		_revisar(r + "Martín contesta", _dice("Martín", RESPUESTAS[cual]))
		await _esperar(2.4)
	await _esperar(1.2)
	_revisar(r + "sigue el relato", _nombre.text == "Relator" and _texto.text.begins_with("Alargue"))
	var lugar := _jugador.global_position
	_apretar(KEY_W, true)
	await _esperar(0.6)
	_apretar(KEY_W, false)
	_revisar(r + "no puede soltar la antena", _jugador.global_position.distance_to(lugar) < 0.02)
	for i in 1200:
		if escena.paso == Capitulo3.Paso.GOL:
			break
		await get_tree().physics_frame
	await _esperar(0.3)
	_revisar(r + "gol: relator, estadio y barrio", _texto.text.begins_with("¡Gol!") and (escena.get_node("Barrio") as AudioStreamPlayer3D).playing and (_tele.get_node("Gol") as AudioStreamPlayer3D).playing)
	await _esperar(1.5)
	_revisar(r + "los padres festejan", _animacion(papa) == "Festejar" and _animacion(mama) == "Festejar")
	await _esperar(4.6)
	_revisar(r + "papá: Vamos a la calle", _dice("Papá", "¡Vamos a la calle! ¡Dale, Martín!"))
	await _esperar(4.5)
	_revisar(r + "objetivo: salir a la calle", _se_ve_objetivo("Salí a la calle") and _jugador.libre)
	await _caminar_hasta(Vector3(0.7, 0, -1.8))
	await _caminar_hasta(Vector3(1.4, 0, -1.35))
	await _mirar_a(Vector3(2.2, 1.1, -1.275))
	_revisar(r + "cartel: Salir a la calle", _cartel.visible and _cartel.text.contains("Salir a la calle"))
	var sigue := [""]
	(escena as Capitulo).sigue.connect(func(cual: String) -> void: sigue[0] = cual)
	await _tecla(KEY_E)
	await _esperar(6.5)
	_revisar(r + "fundido y sigue la calle", _telon.color.a > 0.99 and sigue[0].ends_with("capitulo_3_calle.tscn") and ResourceLoader.exists(sigue[0]))


func _animacion(quien: Personaje) -> String:
	return (quien.modelo.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).current_animation


func _mirando(quien: Personaje) -> bool:
	var camara := _jugador.camara()
	return (-camara.global_basis.z).angle_to(quien.global_position + Vector3(0, quien.altura_cara, 0) - camara.global_position) < 0.08
