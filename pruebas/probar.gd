extends Node
## Juega el capítulo con teclas simuladas y revisa que todo responda.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar.tscn

var _fallas := 0
var _pasaron := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var escena: Node3D = (load("res://escenas/cocina.tscn") as PackedScene).instantiate()
	add_child(escena)
	var jugador: Jugador = escena.get_node("Jugador")
	var radio: Radio = escena.get_node("Radio")
	var cartel: Label = escena.get_node("Pantalla/Cartel")
	var caja: Control = escena.get_node("Pantalla/Subtitulo")
	var texto: Label = escena.get_node("Pantalla/Subtitulo/Texto")
	var telon: ColorRect = escena.get_node("Pantalla/Telon")

	await _esperar(7.0)
	_revisar("el telón se abre", telon.color.a < 0.01)
	_revisar("el jugador está apoyado en el piso", jugador.is_on_floor() and absf(jugador.global_position.y) < 0.03)
	_revisar("desde la puerta la radio queda lejos y no hay cartel", not cartel.visible)
	await _tecla(KEY_E)
	_revisar("E sin nada enfrente no hace nada", not radio.encendida)

	# Caminar hasta la mesa con la W
	var inicio := jugador.global_position
	await _tecla(KEY_W, 3.0)
	var fin := jugador.global_position
	_revisar("W avanza", inicio.z - fin.z > 1.0)
	_revisar("la mesa frena al jugador", fin.z > 0.0 and fin.z < 0.5)
	for lado: Array in [[KEY_A, -1.8], [KEY_D, 1.8]]:
		await _tecla(lado[0], 4.0)
		_revisar("las paredes frenan de costado", absf(jugador.global_position.x) < absf(lado[1]))
	jugador.global_position = Vector3(0.05, 0.0, 0.3)

	# Girar la vista hacia la radio, como haría el mouse
	var ojos: Node3D = jugador.get_node("Ojos")
	var d := radio.global_position + Vector3(0, 0.14, 0) - ojos.global_position
	jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), jugador.rotation.y), ojos.rotation.x - atan2(d.y, Vector2(d.x, d.z).length())))
	await _esperar(0.3)
	_revisar("aparece el cartel de encender", cartel.visible and cartel.text.contains("Encender la radio"))

	await _tecla(KEY_E)
	await _esperar(1.5)
	_revisar("E enciende la radio", radio.encendida)
	_revisar("se ilumina el dial", (radio.get_node("Luz") as OmniLight3D).light_energy > 0.1)
	_revisar("suena la estática", (radio.get_node("Audio") as AudioStreamPlayer3D).playing)
	_revisar("el cartel cambia a apagar", cartel.text.contains("Apagar la radio"))

	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://datos/radio_comunicado_1.json"))
	var vistos: Array[String] = []
	var total := 0.0
	for linea: Dictionary in datos["lineas"]:
		total += linea["segundos"]
	for i in int(total * 60.0) + 60:
		await get_tree().physics_frame
		if caja.visible and (vistos.is_empty() or vistos[-1] != texto.text):
			vistos.append(texto.text)
	var esperados: Array[String] = []
	for linea: Dictionary in datos["lineas"]:
		esperados.append(linea["texto"])
	_revisar("salen todos los subtítulos, en orden", vistos == esperados)
	_revisar("al terminar sigue encendida y sin subtítulos", radio.encendida and not caja.visible)
	_revisar("la estática se repite", (radio.get_node("Audio") as AudioStreamPlayer3D).playing)

	await _tecla(KEY_E)
	await _esperar(0.5)
	_revisar("E la apaga", not radio.encendida and not (radio.get_node("Audio") as AudioStreamPlayer3D).playing)
	await _tecla(KEY_E)
	await _esperar(0.5)
	_revisar("se puede volver a encender desde el principio", caja.visible and texto.text == esperados[0])
	await _tecla(KEY_E)
	_revisar("al apagarla a mitad se van los subtítulos", not caja.visible)

	await _tecla(KEY_ESCAPE)
	_revisar("Escape pausa", get_tree().paused and (escena.get_node("Pantalla/Pausa") as Control).visible)
	await _tecla(KEY_ESCAPE)
	_revisar("Escape de nuevo sigue", not get_tree().paused)

	for persona: String in ["Padre", "Madre"]:
		var animador: AnimationPlayer = escena.get_node(persona).find_children("*", "AnimationPlayer")[0]
		_revisar("%s respira" % persona, animador.is_playing() and animador.get_animation(animador.current_animation).loop_mode == Animation.LOOP_LINEAR)

	print("%d pasaron, %d fallaron" % [_pasaron, _fallas])
	get_tree().quit(1 if _fallas else 0)


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_pasaron += 1
	else:
		_fallas += 1


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame


func _tecla(codigo: Key, segundos := 0.05) -> void:
	for apretada: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = codigo
		evento.keycode = codigo
		evento.pressed = apretada
		Input.parse_input_event(evento)
		await _esperar(segundos if apretada else 0.1)
