extends Prueba
## Juega la llegada al cuartel del capítulo cuatro con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_4.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tabla := TablaDialogos.new("res://datos/dialogos_4.csv")
	_revisar("la tabla del capítulo 4 no tiene errores", tabla.errores.is_empty())
	await _probar_llegada()
	terminar()


func _probar_llegada() -> void:
	_abrir("res://escenas/capitulo_4.tscn")
	var cuartel := _escena as Capitulo4
	var dichos: Array[String] = []
	var destinos: Array[String] = []
	cuartel.sigue.connect(func(escena: String) -> void: destinos.append(escena))
	cuartel._dialogo.linea.connect(func(quien: String, texto: String) -> void: 
		if texto != "":
			dichos.append(quien + ": " + texto))
	await _esperar(1.0)
	_revisar("1. empieza sin poder moverse", not _jugador.libre)
	await _esperar(7.0)
	_revisar("1. queda en la fila, con el objetivo de hablar con Beto", _jugador.libre and _se_ve_objetivo("Hablá con Beto"))
	_revisar("1. Sosa todavía no llegó", not cuartel._sosa.visible)
	_revisar("1. la cara de Martín no se ve fuera del espejo", not cuartel._martin.visible and not _jugador.camara().get_cull_mask_value(Espejo.SOLO_ESPEJO) and not cuartel._camara_guion.get_cull_mask_value(Espejo.SOLO_ESPEJO))
	await _mirar_a(cuartel._beto.global_position + Vector3(0, 1.4, 0))
	_revisar("1. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Beto"))
	await _tecla(KEY_E)
	for i in 80:
		if cuartel.paso == Capitulo4.Paso.TURNO:
			break
		if _caja.visible and _nombre.text == "Sosa" and not cuartel._sosa.visible:
			_revisar("2. Sosa está cuando habla", false)
		await _esperar(0.25)
	_revisar("2. hablan Beto, Ramón y Sosa, en ese orden (%s)" % [dichos], dichos.size() == 3 and dichos[0].begins_with("Beto") and dichos[1].begins_with("Ramón") and dichos[2].begins_with("Sosa"))
	await _esperar(1.2)
	_revisar("3. le toca a él", _jugador.libre and _se_ve_objetivo("Es tu turno: entrá a la peluquería"))
	_revisar("3. adelante no queda nadie", not cuartel._beto.visible and not (cuartel.get_node("Fila1") as Node3D).visible)
	await _caminar_hasta(Vector3(3.87, 0, -7.2))
	await _mirar_a((cuartel.get_node("Entrada") as Node3D).global_position)
	_revisar("3. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Entrar a la peluquería"))
	await _tecla(KEY_E)
	await _esperar(5.0)
	_revisar("4. entra con la cámara guiada y el espejo apagado", cuartel._camara_guion.current and not cuartel._espejo.encendido)
	await _esperar(5.0)
	_revisar("4. ya sentado se ve en el espejo", _jugador.camara().current and cuartel._espejo.encendido and cuartel._martin.visible)
	_revisar("4. mira desde la altura de sus ojos (%.2f)" % _jugador.camara().global_position.y, absf(_jugador.camara().global_position.y - 1.314) < 0.03)
	await _girar_mucho()
	_revisar("4. no puede darse vuelta en el sillón", absf(angle_difference(_jugador.rotation.y, (cuartel.get_node("Marcas/Sentado") as Node3D).global_rotation.y)) <= Capitulo4.GIRO_EN_EL_SILLON + 0.01)
	await _esperar(4.0)
	var a_mitad: float = cuartel._pelo.get_shader_parameter("corte")
	_revisar("5. la máquina va cortando (%.1f)" % a_mitad, cuartel.paso == Capitulo4.Paso.CORTE and a_mitad > 0.2 and a_mitad < 5.0 and cuartel._maquina.playing)
	await _esperar(11.0)
	_revisar("5. termina rapado", is_equal_approx(cuartel._pelo.get_shader_parameter("corte"), 6.0) and not cuartel._maquina.playing)
	await _esperar(9.0)
	_revisar("6. sigue en la noche, sin pasar por el entrenamiento", cuartel.paso == Capitulo4.Paso.FIN and not cuartel._espejo.encendido and destinos == (["res://escenas/capitulo_4_noche.tscn"] as Array[String]))


func _girar_mucho() -> void:
	for i in 40:
		_jugador.mirar(Vector2(0.05, 0))
		await get_tree().process_frame
