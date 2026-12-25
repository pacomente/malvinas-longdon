extends Prueba
## Baja de Longdon al pueblo con Ramón del hombro, con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_repliegue.tscn [-- fusil|mochila|nada]

var _r: Repliegue


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var que := args[0] if args else "fusil"
	var tecla: Key = {"fusil": KEY_1, "mochila": KEY_2, "nada": KEY_3}[que]
	_abrir("res://escenas/repliegue.tscn")
	_r = _escena as Repliegue
	await _esperar(1.0)
	_revisar("1. empieza a oscuras y sin poder moverse", not _jugador.libre and _telon.color.a > 0.9)
	for i in 400:
		if _opciones.visible:
			break
		await _esperar(0.1)
	_revisar("1. hay que elegir qué dejar", _opciones.visible and _renglones() == 3 and _telon.color.a < 0.05)
	await _tecla(tecla)
	await _hasta_libre()
	_revisar("1. queda guardado", Decisiones.leer(Decisiones.QUE_DEJO).to_lower() == que)
	_revisar("1. Ramón está en el suelo", _r._ramon.modo == Caminante.Modo.SENTADO and absf(_r._ramon.global_position.y - _jugador.global_position.y) < 0.5)
	await _mirar_a(_r._ramon.global_position + Vector3.UP * 0.4)
	_revisar("1. se lo levanta con E: " + _cartel.text, _cartel.visible and _cartel.text == "E   Levantar a Ramón")
	await _tecla(KEY_E)
	_revisar("1. va del hombro", _r._ramon.modo == Caminante.Modo.DEL_HOMBRO)
	# El primer bombardeo lo agarra parado en el medio
	await _andar(func() -> bool: return _r.bombardeando)
	_revisar("2. empieza a caer artillería", _r.bombardeando and _se_acerca_a_las_piedras())
	for i in 400:
		if not _r.bombardeando:
			break
		await _esperar(0.1)
	await _hasta_libre()
	_revisar("2. si no se cubre, vuelve a empezar el tramo", _r.tramo == 0 and _r.recorrido() < Repliegue.BOMBARDEOS[0].x)
	for i in 3:
		await _andar(func() -> bool: return _r.bombardeando)
		await _andar(func() -> bool: return absf(_r.recorrido() - Repliegue.BOMBARDEOS[i].y) < 0.8)
		var antes := _r.tramo
		var reloj := 0.0
		while _r.tramo == antes and reloj < 40.0 and _r.bombardeando:
			await _esperar(0.1)
			reloj += 0.1
		_revisar("%d. atrás de la piedra no lo tocan (%.0f s)" % [i + 3, reloj], _r.tramo == i + 1)
		if i == Repliegue.DESCANSO:
			var sentado := _r._ramon.modo == Caminante.Modo.SENTADO
			var hablo := false
			for k in 900:
				if _opciones.visible:
					await _tecla(KEY_1)
				hablo = hablo or _texto.text.contains("algarrobo")
				if not _r.bombardeando:
					break
				await _esperar(0.1)
			_revisar("4. descansan, y Ramón habla de su pueblo", sentado and hablo and _r._ramon.modo == Caminante.Modo.DEL_HOMBRO and _jugador.libre)
			_revisar("4. ya soltó algo", Decisiones.leer(Decisiones.QUE_DEJO) != "Nada" and _jugador.soltura > 0.8)
	var ida := _r.recorrido()
	await _andar(func() -> bool: return _r.terminado)
	_revisar("6. llega a la loma (%.0f a %.0f m)" % [ida, _r.recorrido()], _r.terminado)
	_revisar("6. Beto y Sosa van con él (%.1f y %.1f m)" % [_lejos(_r._beto), _lejos(_r._sosa)], _lejos(_r._beto) < 14.0 and _lejos(_r._sosa) < 16.0)
	await _esperar(30.0)
	var boton := _r.get_node("Pantalla/Pausa/Botones/Siguiente") as Button
	_revisar("6. sigue en el pueblo", boton.visible and _r._pantalla._siguiente == Repliegue.SIGUE)
	terminar()


func _lejos(c: Caminante) -> float:
	return c.global_position.distance_to(_jugador.global_position)


func _se_acerca_a_las_piedras() -> bool:
	return _r.recorrido() < Repliegue.BOMBARDEOS[_r.tramo].y - Repliegue.A_CUBIERTO


func _hasta_libre() -> void:
	for i in 300:
		if _jugador.libre:
			return
		await _esperar(0.1)


## Sigue la huella con la W hasta que se cumpla.
func _andar(hasta: Callable) -> void:
	_apretar(KEY_W, true)
	for i in 1500:
		if hasta.call():
			break
		var d := Repliegue.en_la_huella(_r.recorrido() + 2.0) - _jugador.global_position
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), 0.0))
		await _esperar(0.1)
	_apretar(KEY_W, false)
