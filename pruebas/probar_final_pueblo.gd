extends Prueba
## La vuelta al pueblo y la mañana del 14 de junio, con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_final_pueblo.tscn [-- fusil|mochila]

var _f: FinalPueblo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var que := args[0] if args else "fusil"
	Decisiones.guardar(Decisiones.QUE_DEJO, que.capitalize())
	_abrir("res://escenas/final_pueblo.tscn")
	_f = _escena as FinalPueblo
	await _hasta(func() -> bool: return _jugador.libre and _f._gesto != null, 20.0)
	_revisar("1. llega al pueblo con Ramón del hombro", _f._ramon.modo == Caminante.Modo.DEL_HOMBRO and _se_ve(_telon.color.a < 0.05))
	_revisar("1. hay soldados sentados en la calle", _f._gente.filter(func(c: Caminante) -> bool: return c.modo == Caminante.Modo.SENTADO).size() > 8)
	await _andar(func() -> bool: return _f.recorrido() > FinalPueblo.SANIDAD.x - 0.4, 0.6)
	_revisar("1. Beto y Sosa lo esperan en sanidad (%.1f m)" % _f._beto.global_position.distance_to(_jugador.global_position), _f._beto.global_position.distance_to(_jugador.global_position) < 8.0)
	await _caminar_hasta(Columna.en_la_calle(FinalPueblo.SANIDAD.x, FinalPueblo.SANIDAD.y - 1.9))
	await _mirar_a(Columna.en_la_calle(FinalPueblo.SANIDAD.x, FinalPueblo.SANIDAD.y) + Vector3.UP * 0.9)
	_revisar("1. en la puerta: " + _cartel.text, _cartel.visible and _cartel.text == "E   Dejar a Ramón con los de sanidad")
	await _tecla(KEY_E)
	_revisar("1. queda sentado con los heridos", _f._ramon.modo == Caminante.Modo.SENTADO)
	var linea := "campera" if que == "mochila" else "chocolate"
	_revisar("1. se acuerda de lo que dejaste en el camino", await _hasta(func() -> bool: return _texto.text.contains(linea), 20.0))
	_revisar("2. llega el 14 de junio", await _hasta(func() -> bool: return _f.es_catorce and _titulo.text == FinalPueblo.CATORCE, 40.0))
	_revisar("2. después de hablar con Beto puede caminar, y nieva", await _hasta(func() -> bool: return _jugador.libre, 40.0) and (_f.get_node("Nieve") as Nieve).emitting)
	await _andar(func() -> bool: return _f.recorrido() > FinalPueblo.PILA.x - 13.0, 2.6)
	_revisar("2. la fila entrega los fusiles, de a uno", await _hasta(func() -> bool: return _objetivo.text.contains("Entregá"), 90.0))
	_revisar("2. ya nadie tiene el fusil", _f._gente.all(func(c: Caminante) -> bool: return c.sin_fusil))
	await _andar(func() -> bool: return _jugador.global_position.distance_to(_f._pila()) < 1.9, 2.6)
	if que == "mochila":
		await _dejar("E   Dejar el fusil")
	else:
		_revisar("2. le preguntan por el suyo", await _hasta(func() -> bool: return _texto.text.contains("Quedó en Longdon"), 10.0))
	await _dejar("E   Dejar el casco")
	_revisar("2. va a formar", await _hasta(func() -> bool: return _se_ve_objetivo("Formá con los demás"), 5.0))
	await _caminar_hasta(Columna.en_la_calle(PILA_COSTADO.x, PILA_COSTADO.y))
	await _caminar_hasta(Columna.en_la_calle(FinalPueblo.FORMACION.x, FinalPueblo.FORMACION.y))
	_revisar("3. el oficial les habla", await _hasta(func() -> bool: return _nombre.text == "Oficial" and _caja.visible, 8.0))
	_revisar("3. cuentan cuántos quedaron", await _hasta(func() -> bool: return _texto.text.contains("Siete"), 120.0))
	_revisar("3. Ramón preguntó por él", await _hasta(func() -> bool: return _texto.text.contains("la devuelve allá" if que == "mochila" else "medio chocolate"), 40.0))
	_revisar("3. cierra con las cifras", await _hasta(func() -> bool: return _titulo.text.begins_with("En la guerra"), 60.0))
	_revisar("3. termina la historia", await _hasta(func() -> bool: return (_f.get_node("Pantalla/Pausa") as Control).visible, 40.0))
	terminar()


const PILA_COSTADO := Vector2(152.5, 0.2)


func _dejar(cartel: String) -> void:
	await _hasta(func() -> bool: return _f._gesto != null and is_instance_valid(_f._gesto) and _f._gesto.cartel in cartel, 20.0)
	await _mirar_a(_f._pila() + Vector3.UP * 0.4)
	_revisar("2. " + _cartel.text, _cartel.visible and _cartel.text == cartel)
	await _tecla(KEY_E)


func _se_ve(si: bool) -> bool:
	return si


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()


## Camina por la calle con la W hasta que se cumpla.
func _andar(hasta: Callable, costado: float) -> void:
	_apretar(KEY_W, true)
	for i in 900:
		if hasta.call():
			break
		var d := Columna.en_la_calle(_f.recorrido() + 2.0, costado) - _jugador.global_position
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), 0.0))
		await _esperar(0.1)
	_apretar(KEY_W, false)
