extends Prueba
## Los días en el pozo, con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_pozo.tscn

var _p: Pozo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_abrir("res://escenas/pozo.tscn")
	_p = _escena as Pozo
	_revisar("1. el oficial promete que ya está ganado", await _hasta(func() -> bool: return _nombre.text == "Oficial" and _caja.visible, 15.0))
	_revisar("1. está en el pozo (%.2f)" % _jugador.global_position.y, _jugador.global_position.y < -0.3)
	_revisar("1. le toca la guardia", await _hasta(func() -> bool: return _jugador.libre, 40.0))
	await _esperar(Pozo.GUARDIA + 4.0)
	_revisar("1. si no mira al valle, la guardia no corre", not _dialogo_activo())
	await _mirar_a(Vector3(0, -3, -50))
	_revisar("1. mirando al valle, termina", await _hasta(_dialogo_activo, Pozo.GUARDIA + 2.0))
	_revisar("2. veinte días después, llueve y hay agua", await _hasta(func() -> bool: return _p.dia == 2 and _jugador.libre, 50.0) and _p._agua.visible and (_p.get_node("Lluvia") as Nieve).emitting)
	await _mirar_a(Vector3(0, _p._fondo(), 0.35))
	for i in Pozo.JARROS:
		await _hasta(func() -> bool: return _cartel.visible, 4.0)
		_revisar("2. " + _cartel.text, _cartel.visible)
		await _tecla(KEY_E)
		await _esperar(1.1)
	_revisar("2. el pozo queda seco", _p.jarros == Pozo.JARROS and not _p._agua.visible)
	_revisar("2. hay que repartir la lata", await _hasta(func() -> bool: return _opciones.visible, 25.0) and _renglones() == 3)
	await _tecla(KEY_2)
	_revisar("2. queda guardado", Decisiones.leer(Decisiones.LA_LATA) == "Ramon")
	_revisar("2. lee la carta", await _hasta(func() -> bool: return _nombre.text == "Mamá", 20.0))
	_revisar("3. la última tarde", await _hasta(func() -> bool: return _p.dia == 3 and _nombre.text == "Sosa" and _caja.visible, 70.0))
	_revisar("3. Ramón le pide que no lo deje", await _hasta(func() -> bool: return _texto.text.contains("no me dejes acá"), 40.0))
	_revisar("3. sigue en Los que quedan", await _hasta(func() -> bool: return (_p.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 40.0) and _p._pantalla._siguiente == Pozo.SIGUE)
	terminar()


func _dialogo_activo() -> bool:
	return _p._dialogo.activo()


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
