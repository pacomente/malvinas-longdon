extends Prueba
## Cruza el pueblo con teclas simuladas, dentro de la fila.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_7_pueblo.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_abrir("res://escenas/capitulo_7_pueblo.tscn")
	var pueblo := _escena as Capitulo7Pueblo
	var fila: Columna = pueblo._columna
	await _esperar(1.0)
	_revisar("1. empieza sin poder moverse, con el audio de la columna", not _jugador.libre and pueblo._audio.playing and pueblo._audio.stream.resource_path.contains("columna_en_el_pueblo"))
	_revisar("1. se ven los cerros del otro lado de la bahía", _jugador.camara().far > 1500.0)
	_revisar("1. se oye el viento", Sonidos.sonando(&"viento_suave"))
	await _esperar(7.0)
	_revisar("1. puede caminar, con el objetivo", _jugador.libre and _se_ve_objetivo("Seguí a la fila"))
	_revisar("1. la fila ya camina (%.2f m/s)" % fila.rapidez, fila.rapidez > 0.5)
	await _esperar(14.0)
	_revisar("2. si no camina, la fila lo espera (%.2f m/s)" % fila.rapidez, fila.rapidez < 0.1)
	_revisar("2. y los que esperan quedan quietos", fila.gente.all(func(s: Columna.Soldadito) -> bool: return s.animador.current_animation.begins_with("Parado")))
	var antes := fila.gente[0].recorrido
	# El audio corre en tiempo real aunque la prueba vaya más rápido
	var audio := pueblo._audio
	audio.seek(audio.stream.get_length() - Capitulo7Pueblo.EMPALME - 1.5)
	var limite := Time.get_ticks_msec() + 15000
	while pueblo._audio == audio and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
	_revisar("2. antes de terminarse, la grabación empalma con otra vuelta", pueblo._audio != audio and pueblo._audio.playing and audio.playing)
	await _esperar(5.0)
	_revisar("2. queda sonando una sola, a su volumen", not is_instance_valid(audio) and absf(pueblo._audio.volume_db - Capitulo7Pueblo.VOLUMEN) < 0.1)
	_apretar(KEY_W, true)
	await _esperar(10.0)
	_revisar("3. al caminar, la fila arranca otra vez (%.1f m)" % (fila.gente[0].recorrido - antes), fila.gente[0].recorrido > antes + 2.0)
	var mas_cerca := 99.0
	var mas_lejos := 0.0
	var cruces := 0
	var miraron := false
	var hundido := 0.0
	var reloj := 0.0
	while not pueblo.terminado and reloj < 400.0:
		await get_tree().physics_frame
		reloj += 1.0 / 60.0
		var d: float = fila.gente[0].global_position.distance_to(_jugador.global_position)
		mas_cerca = minf(mas_cerca, d)
		mas_lejos = maxf(mas_lejos, d)
		hundido = maxf(hundido, absf(_jugador.global_position.y - Columna.alto(fila.recorrido_de_martin())))
		var cuello := fila.gente[0].cuello
		miraron = miraron or (cuello != null and not cuello.target_node.is_empty())
	_apretar(KEY_W, false)
	print("   tardó %.0f s" % reloj)
	_revisar("4. con la W llega al final del pueblo", pueblo.terminado and fila.recorrido_de_martin() >= fila.final - 0.1)
	_revisar("4. va dentro de la fila: Ramón siempre a mano (%.1f a %.1f m)" % [mas_cerca, mas_lejos], mas_cerca > 0.6 and mas_lejos < 12.0)
	_revisar("4. pisa la calle todo el camino (%.2f)" % hundido, hundido < 0.2)
	_revisar("4. Ramón y Beto miran la bahía", miraron)
	await _esperar(8.5)
	_revisar("5. cierra la parte uno", (pueblo.get_node("Pantalla/Pausa") as Control).is_visible_in_tree() and not (pueblo.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).visible)
	print("   volumen %f, viento %s" % [pueblo._audio.volume_linear, Sonidos.sonando(&"viento_suave")])
	_revisar("5. el audio se apagó", pueblo._audio.volume_linear < 0.02 and not Sonidos.sonando(&"viento_suave"))
	terminar()
