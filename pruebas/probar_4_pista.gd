extends Prueba
## Hace la pista de entrenamiento con teclas simuladas: una vez sin ayudar a Ramón y otra ayudándolo.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_4_pista.tscn

var _pista: Capitulo4Pista
var _r: Recluta


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var antes := Decisiones.leer(Decisiones.AYUDO_A_RAMON)
	await _probar_seguir()
	await _probar_ayudar()
	Decisiones.guardar(Decisiones.AYUDO_A_RAMON, antes)
	terminar()


func _empezar() -> void:
	_abrir("res://escenas/capitulo_4_pista.tscn")
	_pista = _escena as Capitulo4Pista
	_r = _jugador as Recluta
	while _pista.paso == Capitulo4Pista.Paso.ENTRAR:
		await get_tree().physics_frame


func _probar_seguir() -> void:
	_abrir("res://escenas/capitulo_4_pista.tscn")
	_pista = _escena as Capitulo4Pista
	_r = _jugador as Recluta
	await _esperar(1.0)
	_revisar("1. empieza en la línea, sin poder moverse", not _r.libre and _pista._ramon.estado == Corredor.Estado.FORMADO)
	while _pista.paso == Capitulo4Pista.Paso.ENTRAR:
		await get_tree().physics_frame
	_revisar("1. con el silbato largan todos", _r.libre and _pista._grupo.all(func(c: Corredor) -> bool: return c.estado == Corredor.Estado.CORRIENDO))
	await _esperar(1.2)
	_revisar("1. objetivo: %s" % _objetivo.text, _objetivo.text.contains("Mayúsculas"))
	_apretar(KEY_SHIFT, true)
	_apretar(KEY_W, true)
	await _esperar(2.0)
	_revisar("2. corre a %.1f m/s y se cansa (%.2f)" % [_rapidez(), _r.resistencia], _rapidez() > 3.8 and _r.resistencia < 0.9 and _r.resistencia > 0.6)
	var barra: BarraResistencia = _pista.get_node("Resistencia/Barra")
	_revisar("2. la barra lo muestra", absf(barra.value - _r.resistencia) < 0.03)
	await _esperar(5.0)
	_revisar("3. parado no pasa las barras (%.1f m)" % _pista.metros(), absf(_pista.metros() - 22.3) < 0.5)
	_revisar("3. objetivo: %s" % _objetivo.text, _objetivo.text.contains("Ctrl"))
	_apretar(KEY_SHIFT, false)
	await _tecla(KEY_CTRL)
	await _hasta(24.0)
	await _tecla(KEY_CTRL)
	_revisar("3. abajo de las barras no se puede parar", _r.postura == Recluta.Postura.AGACHADO)
	await _hasta(29.0)
	await _tecla(KEY_CTRL)
	_revisar("3. pasó agachado y se paró", _r.postura == Recluta.Postura.PARADO)
	_apretar(KEY_SHIFT, true)
	await _esperar(3.0)
	_apretar(KEY_SHIFT, false)
	_revisar("4. parado no pasa el alambre (%.1f m)" % _pista.metros(), _pista.metros() < 33.0)
	await _tecla(KEY_CTRL)
	await _esperar(1.0)
	_revisar("4. agachado tampoco", _pista.metros() < 33.0)
	_revisar("4. objetivo: %s" % _objetivo.text, _objetivo.text.contains("Z"))
	await _tecla(KEY_Z)
	await _hasta(36.0)
	await _tecla(KEY_Z)
	_revisar("4. se arrastra y abajo del alambre no se puede parar", _r.postura == Recluta.Postura.TIERRA)
	await _hasta(39.6)
	var ramon := _pista._ramon
	_revisar("5. Ramón espera adelante (%.1f m, él está a %.1f)" % [ramon.recorrido, _pista.metros()], ramon.recorrido > _pista.metros() + 2.0 and ramon.recorrido < 47.0)
	_apretar(KEY_SHIFT, true)
	await _esperar(0.3)
	_revisar("4. con Mayúsculas se levanta", _r.postura == Recluta.Postura.PARADO)
	while ramon.estado != Corredor.Estado.CAIDO:
		await get_tree().physics_frame
	_revisar("5. Ramón se cae adelante, a %.1f m" % (ramon.recorrido - _pista.metros()), ramon.recorrido - _pista.metros() > 1.5 and ramon.recorrido - _pista.metros() < 9.0)
	await _esperar(1.3)
	_revisar("5. Sosa grita: %s" % _texto.text, _nombre.text == "Sosa" and _texto.text == "¡Nadie para! ¡Sigan!")
	_revisar("5. objetivo: %s" % _objetivo.text, _objetivo.text.contains("Ayudá a Ramón"))
	await _esperar(3.0)
	_revisar("6. sin saltar no pasa el tronco (%.1f m)" % _pista.metros(), _pista.metros() < 47.0)
	_apretar(KEY_SHIFT, false)
	_r.mirar(Vector2(0.25, 0))  # por la izquierda de Ramón
	await _esperar(2.0)
	await _tecla(KEY_SPACE)
	await _esperar(1.0)
	_revisar("6. saltando desde el lugar, pasa (%.1f m)" % _pista.metros(), _pista.metros() > 47.3)
	_r.mirar(Vector2(-0.25, 0))
	for metro: float in [51.0, 55.0]:
		_apretar(KEY_SHIFT, true)
		await _hasta(metro - 1.0)
		await _tecla(KEY_SPACE)
		await _esperar(0.7)
		_revisar("6. salta lo que hay a los %d m (%.1f)" % [metro, _pista.metros()], _pista.metros() > metro + 0.4)
	_revisar("6. la elección todavía no está tomada", _pista.paso == Capitulo4Pista.Paso.CAIDA)
	await _hasta(66.2)
	_soltar()
	await _esperar(0.2)
	_revisar("7. llegó sin ayudar: AyudoARamon = %s" % Decisiones.leer("AyudoARamon"), Decisiones.leer("AyudoARamon") == "No" and not _r.libre)
	await _esperar(6.0)
	_revisar("7. Ramón se levanta solo y sigue", ramon.estado == Corredor.Estado.CORRIENDO and ramon.recorrido > 49.0)
	await _esperar(9.0)
	_revisar("8. cierra la etapa: %s" % _titulo.text, _titulo.text == "Fin de la segunda parte" and _telon.color.a > 0.99)


func _probar_ayudar() -> void:
	await _empezar()
	await _hacer_la_pista(46.0)
	_soltar()
	var ramon := _pista._ramon
	while ramon.estado != Corredor.Estado.CAIDO:
		await get_tree().physics_frame
	await _esperar(1.2)
	await _tecla(KEY_SPACE)
	_apretar(KEY_W, true)
	for i in 240:
		if _cartel.visible:
			break
		if i % 40 == 0:
			_tecla(KEY_SPACE)
		var d := ramon.global_position + Vector3(0, 0.3, 0.3) - _r.camara().global_position
		_r.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _r.rotation.y), (_r.get_node("Ojos") as Node3D).rotation.x - atan2(d.y, Vector2(d.x, d.z).length())))
		await get_tree().physics_frame
	_soltar()
	_revisar("9. cartel sobre Ramón: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Ayudar a Ramón"))
	await _tecla(KEY_E)
	_revisar("9. lo ayuda: AyudoARamon = %s" % Decisiones.leer("AyudoARamon"), Decisiones.leer("AyudoARamon") == "Si" and _pista.paso == Capitulo4Pista.Paso.AYUDAR)
	while _pista.vuelta == 1:
		await get_tree().physics_frame
	_revisar("10. título: %s" % _titulo.text, _titulo.text == "Todo el grupo repite la pista")
	await _esperar(0.5)
	_revisar("10. todos vuelven a la línea", absf(_pista.metros()) < 1.6 and _pista._grupo.all(func(c: Corredor) -> bool: return c.recorrido == 0.0))
	while _pista.paso != Capitulo4Pista.Paso.REPETIR:
		await get_tree().physics_frame
	_revisar("10. arranca cansado (%.2f)" % _r.resistencia, _r.resistencia < 0.95)
	await _hacer_la_pista(66.3)
	_soltar()
	_revisar("11. Ramón esta vez no se cae", ramon.estado != Corredor.Estado.CAIDO and _pista.paso == Capitulo4Pista.Paso.FIN)
	await _esperar(14.0)
	_revisar("11. llegan todos y cierra la etapa", ramon.estado == Corredor.Estado.LLEGO and _titulo.text == "Fin de la segunda parte")


## Toda la pista de corrido, como alguien que ya sabe las teclas.
func _hacer_la_pista(hasta: float) -> void:
	_apretar(KEY_W, true)
	_apretar(KEY_SHIFT, true)
	await _hasta(21.5)
	_apretar(KEY_SHIFT, false)
	await _tecla(KEY_CTRL)
	await _hasta(26.6)
	_apretar(KEY_SHIFT, true)
	await _hasta(31.5)
	_apretar(KEY_SHIFT, false)
	await _tecla(KEY_Z)
	await _hasta(39.3)
	_apretar(KEY_SHIFT, true)
	for metro: float in [47.0, 51.0, 55.0]:
		await _hasta(minf(metro - 1.0, hasta))
		if hasta > metro:
			await _tecla(KEY_SPACE)
	await _hasta(hasta)


## Espera a que pase ese metro de la pista, con lo que esté apretado. Se rinde a los 25 segundos.
func _hasta(metro: float) -> void:
	for i in 1500:
		if _pista.metros() >= metro:
			return
		await get_tree().physics_frame


func _soltar() -> void:
	_apretar(KEY_W, false)
	_apretar(KEY_SHIFT, false)
