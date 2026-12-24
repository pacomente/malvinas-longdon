extends Prueba
## Juega la mañana del capítulo dos con teclas simuladas, una vez por cada respuesta.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_2_manana.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var antes: Variant = Decisiones.leer(Decisiones.VIO_LA_VERDAD)
	for cual in 3:
		await _probar(cual)
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, antes)
	terminar()


func _probar(cual: int) -> void:
	var que := Capitulo2Manana.RESPUESTAS[cual]
	_abrir("res://escenas/capitulo_2_manana.tscn")
	var manana := _escena as Capitulo2Manana
	var visor: Visor = _escena.get_node("Pantalla/Visor")
	await _esperar(5.0)
	_revisar("%s: vereda vacía con el zapato" % que, not manana._elvira.visible and not manana._mama.visible and manana._camara_guion.current and _telon.color.a < 0.01)
	await _esperar(9.5)
	_revisar("%s: Elvira pregunta en la puerta" % que, _caja.visible and _nombre.text == "Elvira" and manana._elvira.visible and manana._mama.visible)
	var dichos: Array[String] = []
	for i in 12:
		if _opciones.visible:
			break
		dichos.append(_nombre.text + ": " + _texto.text)
		await _tecla(KEY_E)
	_revisar("%s: %s" % [que, " / ".join(dichos)], _opciones.visible and _renglones() == 3)
	await _tecla([KEY_1, KEY_2, KEY_3][cual])
	_revisar("%s: queda guardado" % que, Decisiones.leer(Decisiones.VIO_LA_VERDAD) == que)
	for i in 6:
		await _tecla(KEY_E)
	_revisar("%s: la charla termina" % que, not _caja.visible)
	await _esperar(6.0)
	_revisar("%s: Elvira camina hasta el zapato" % que, manana._elvira.global_position.distance_to(Capitulo2Manana.JUNTO_AL_ZAPATO) < 0.1)
	await _esperar(8.5)
	_revisar("%s: pasa a la pieza, con la foto" % que, manana.paso == Capitulo2Manana.Paso.PIEZA and _se_ve_objetivo("Mirá la foto") and visor.permitido and not (manana.get_node("Cuadra") as Node3D).visible)
	await _tecla(KEY_F)
	_revisar("%s: F abre la foto de Laura" % que, visor.visible)
	await _esperar(0.5)
	await _tecla(KEY_F)
	await _esperar(6.5)
	_revisar("%s: fundido y 1978" % que, _telon.color.a > 0.99 and _titulo.text == "1978")
	await _esperar(5.5)
	_revisar("%s: se puede seguir con el capítulo 3" % que, (_escena.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree())
