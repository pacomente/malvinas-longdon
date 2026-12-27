extends Node
## Filma "Los que quedan", escena 1, tal como se juega: guarda los cuadros entre dos momentos.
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
	_q = (load("res://escenas/los_que_quedan.tscn") as PackedScene).instantiate()
	add_child(_q)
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
		if _q.paso != paso:
			paso = _q.paso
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
