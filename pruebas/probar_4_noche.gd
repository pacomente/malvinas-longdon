extends Prueba
## Juega la noche en la cuadra con teclas simuladas, tres veces: una por cada respuesta.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_4_noche.tscn

const TECLAS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const DICHO: Array[String] = ["Martín: Mi vecina", "Martín: Se la llevaron", ""]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var antes := Decisiones.leer(Decisiones.HABLO_DE_LAURA)
	for i in 3:
		await _probar(i)
	Decisiones.guardar(Decisiones.HABLO_DE_LAURA, antes)
	terminar()


func _probar(respuesta: int) -> void:
	print("-- respuesta %d" % (respuesta + 1))
	Decisiones.guardar(Decisiones.HABLO_DE_LAURA, "")
	_abrir("res://escenas/capitulo_4_noche.tscn")
	var noche := _escena as Capitulo4Noche
	var dichos: Array[String] = []
	noche._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			dichos.append(quien + ": " + texto))
	await _esperar(1.0)
	_revisar("1. empieza sin poder moverse", not _jugador.libre)
	await _esperar(6.5)
	_revisar("1. queda en el pasillo, con el objetivo", _jugador.libre and _se_ve_objetivo("Acercate a Ramón"))
	_revisar("1. la carta está en la mano de Ramón, desplegada", _visible_en_ramon("Carta") and not _visible_en_ramon("CartaDoblada"))
	_revisar("1. el modelo de Beto está acostado", noche._beto.animando("Acostado"))
	await _caminar_hasta(Vector3(-1.05, 0, -7.75))
	await _esperar(0.6)
	_revisar("1. de cerca, Ramón le ofrece la carta", noche._ramon.animando("Ofrece"))
	_revisar("1. las camas no se atraviesan (%.2f)" % _jugador.global_position.x, _jugador.global_position.x > -1.25)
	await _mirar_a(noche._ramon.global_position + Vector3(0, 1.0, -0.4))
	_revisar("1. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Agarrar la carta"))
	await _tecla(KEY_E)
	await _esperar(6.0)
	_revisar("2. se sienta frente a él con la carta en las manos", _jugador.camara().current and noche._en_la_mano.visible and not _visible_en_ramon("Carta") and absf(_jugador.camara().global_position.y - 1.17) < 0.03)
	_revisar("2. el cartel de la carta se borra", not _cartel.visible)
	for i in 60:
		_jugador.mirar(Vector2(0.05, 0))
		await get_tree().process_frame
	_revisar("2. sentado no se cae al pasillo ni gira del todo", absf(angle_difference(_jugador.rotation.y, noche._sentado.global_rotation.y)) <= Capitulo4Noche.GIRO_SENTADO + 0.02 and absf(_jugador.global_position.z + 8.54) < 0.02)
	await _hasta(func() -> bool: return noche.paso == Capitulo4Noche.Paso.VOLVER, 60.0)
	_revisar("2. la carta se lee entera, Ramón pide otra vez y se lee entera de nuevo", dichos == (["Martín: Hijo, acá todos bien.", "Martín: La perra tuvo cría y te guardamos uno.", "Martín: Volvé pronto.", "Ramón: Leela otra vez.", "Martín: Hijo, acá todos bien.", "Martín: La perra tuvo cría y te guardamos uno.", "Martín: Volvé pronto."] as Array[String]))
	_revisar("2. Ramón se la guarda doblada", _visible_en_ramon("CartaDoblada") and noche._ramon.animando("Guarda") and not noche._en_la_mano.visible)
	await _esperar(1.5)
	_revisar("3. de pie otra vez, con el objetivo de volver", _jugador.libre and _se_ve_objetivo("Volvé a tu cucheta"))
	dichos.clear()
	await _caminar_hasta(Vector3(1.0, 0, -7.4))
	await _mirar_a(noche._cama.global_position)
	_revisar("3. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Sentarse en la cama"))
	await _tecla(KEY_E)
	await _hasta(func() -> bool: return _opciones.visible, 30.0)
	_revisar("3. Beto pregunta y hay tres respuestas (%s)" % [dichos], dichos == (["Beto: ¿Tu novia?"] as Array[String]) and _renglones() == 3)
	var cara: Vector2 = _jugador.camara().unproject_position(noche._cara_de_beto.global_position)
	_revisar("3. está mirando a Beto (%s)" % cara, cara.distance_to(get_viewport().get_visible_rect().size / 2.0) < 60.0)
	_revisar("3. la foto está en la mano", noche._en_la_mano.visible)
	_revisar("3. el cartel de la cama se borra", not _cartel.visible)
	await _tecla(TECLAS[respuesta])
	await _esperar(0.3)
	_revisar("3. guarda HabloDeLaura = %s" % Decisiones.leer(Decisiones.HABLO_DE_LAURA), Decisiones.leer(Decisiones.HABLO_DE_LAURA) == Capitulo4Noche.RESPUESTAS[respuesta])
	await _hasta(func() -> bool: return noche.paso == Capitulo4Noche.Paso.FIN, 40.0)
	_revisar("4. solo dice lo que eligió", (dichos.size() == 1 and DICHO[respuesta] == "") or dichos[-1] == DICHO[respuesta])
	_revisar("4. termina acostado, sin la foto y con Beto acostado", absf(_jugador.camara().global_position.y - 0.72) < 0.03 and not noche._en_la_mano.visible and noche._beto.animando("Acostado"))
	await _esperar(9.0)
	_revisar("4. cierra la etapa sin ofrecer la plaza", (noche.get_node("Pantalla/Pausa") as Control).is_visible_in_tree() and not (noche.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).visible)


func _visible_en_ramon(que: String) -> bool:
	return ((_escena as Capitulo4Noche)._ramon.modelo.find_children(que, "MeshInstance3D")[0] as Node3D).visible


func _hasta(listo: Callable, maximo: float) -> void:
	for i in int(maximo * 10.0):
		if listo.call():
			return
		await _esperar(0.1)
