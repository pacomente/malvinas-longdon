extends Node
## Filma "Los que quedan" tal como se juega (la escena 1, o la 2 con ESCENA=noche): guarda los cuadros entre dos momentos.
## godot --path . --fixed-fps 24 res://pruebas/video_quedan.tscn -- <carpeta> <desde> <hasta> [cada cuántos segundos un cuadro]
## Con "cada", deja un cuadro suelto cada tantos segundos: sirve para repasar la escena entera.
## Mientras no filma, el dibujo está apagado; necesita --fixed-fps.

const CUADROS := 24
const PREVIOS := 3

var _q: LosQueQuedan


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	# Solo el sonido: SONIDO=1 godot --write-movie <archivo.avi> ..., con los mismos tiempos y sin dibujar el monte
	var sonido := OS.has_environment("SONIDO")
	get_viewport().disable_3d = sonido
	RenderingServer.render_loop_enabled = sonido
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var noche := OS.get_environment("ESCENA") == "noche"
	_q = (load("res://escenas/la_noche_cambia.tscn" if noche else "res://escenas/los_que_quedan.tscn") as PackedScene).instantiate()
	add_child(_q)
	if noche:
		_jugar_la_noche()
	else:
		_jugar()
	var paso := -1
	for i in int(hasta * CUADROS):
		if sonido:
			await get_tree().process_frame
			continue
		var t := i / float(CUADROS)
		var filma := t >= desde
		var dibuja := t >= desde - PREVIOS / float(CUADROS)
		if cada > 0.0:
			var falta := fposmod(desde - t, cada) * CUADROS
			filma = filma and falta < 0.5
			dibuja = dibuja and falta < PREVIOS
		RenderingServer.render_loop_enabled = dibuja
		if dibuja:
			await RenderingServer.frame_post_draw
		else:
			await get_tree().process_frame
		if filma:
			get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [args[0], i], 0.95)
		var va: int = (_q as LaNocheCambia).momento if noche else _q.paso
		if va != paso:
			paso = va
			print("%.1f paso %d" % [t, paso])
	print("listo")
	if sonido:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


## Cuando le toca al jugador, camina hasta Sosa y usa la radio.
func _jugar() -> void:
	while _q.paso != LosQueQuedan.Paso.RADIO or not _q._jugador.libre:
		await get_tree().process_frame
	await get_tree().create_timer(2.6).timeout
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	for i in 60:
		var d: Vector3 = _q._gente["Sosa"].ojos() - _q._jugador.camara().global_position
		_q._jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _q._jugador.rotation.y) * 0.12, 0.0))
		await get_tree().process_frame
		if _q._jugador.global_position.distance_to(_q._gesto.global_position) < 1.15:
			break
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	_q._jugador.girar_hacia(_q._gesto.global_position)
	await get_tree().create_timer(1.8).timeout
	_q._gesto.usar()


## Tapa la lata, va hasta el pozo, mira, vuelve y agarra el fusil.
func _jugar_la_noche() -> void:
	var n := _q as LaNocheCambia
	await _que_pueda(n._tapar)
	await get_tree().create_timer(1.6).timeout
	n._tapar.usar()
	await _que_pueda(n._mirar)
	await _mirar_a(Vector3(-1.6, 1.0, -3.0))
	for donde: Vector2 in LaNocheCambia.CAMINO:
		await _ir(donde)
	await _mirar_a(n._mirar.global_position + Vector3(-1.0, 0, -4))
	n._mirar.usar()
	await _que_pueda(n._agarrar)
	var vuelta := LaNocheCambia.CAMINO.duplicate()
	vuelta.reverse()
	await _mirar_a(Vector3(-1.2, 0.8, 4.0))
	for donde: Vector2 in vuelta:
		await _ir(donde)
	await _mirar_a(n._agarrar.global_position)
	n._agarrar.usar()


func _que_pueda(g: Gesto) -> void:
	while not g.habilitado or not _q._jugador.libre:
		await get_tree().process_frame


func _ir(donde: Vector2) -> void:
	_apretar_w(true)
	for i in 240:
		var d := donde - Vector2(_q._jugador.global_position.x, _q._jugador.global_position.z)
		if d.length() < 0.2:
			break
		_q._jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.y), _q._jugador.rotation.y) * 0.16, 0.0))
		await get_tree().process_frame
	_apretar_w(false)


func _mirar_a(punto: Vector3) -> void:
	_q._jugador.girar_hacia(punto)
	await get_tree().create_timer(1.0).timeout


func _apretar_w(si: bool) -> void:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = si
	Input.parse_input_event(tecla)
