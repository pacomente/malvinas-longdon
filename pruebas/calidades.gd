extends Node
## Abre una escena y pasa por cada calidad de los ajustes: foto, tiempo de dibujo y memoria. El tiempo solo sirve para comparar una con otra.
## godot --path . --fixed-fps 20 res://pruebas/calidades.tscn -- <escena> <carpeta> <segundos antes de empezar> <calidades, como 1,3>

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	get_viewport().scaling_3d_scale = 0.3
	add_child((load("res://escenas/%s.tscn" % args[0]) as PackedScene).instantiate())
	# Mientras espera no dibuja: sin placa de video, cada cuadro cuesta segundos
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(float(args[2])).timeout
	RenderingServer.render_loop_enabled = true
	get_tree().paused = true
	for pantalla: Pantalla in find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n is Pantalla):
		pantalla.sin_telon()
	for c: int in Array(args[3].split(",")).map(func(n: String) -> int: return int(n)):
		Opciones.poner_grafico("calidad", c)
		# Los primeros cuadros cargan con preparar los materiales: se queda con el más rápido
		var mejor := INF
		for i in int(args[4]) if args.size() > 4 else 8:
			await RenderingServer.frame_post_draw
			if i >= 3 or args.size() > 4:
				mejor = minf(mejor, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		print("%s calidad %d: dibujo %.0f ms, video %.0f MB, texturas %.0f MB, programa %.0f MB, llamadas %d" % [args[0], c, mejor, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [args[1], args[0], c])
	Opciones.poner_grafico("calidad", Opciones.Calidad.AUTOMATICA)
	get_tree().quit()
