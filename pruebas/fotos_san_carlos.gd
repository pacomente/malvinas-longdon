extends Node
## Recorre "San Carlos" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_san_carlos.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=hermes (o desembarco, vuelo, bombas, noche, rescate, alba) empieza ahí; los segundos se cuentan desde que empieza la parte.

const PARTES := {"hermes": 0, "desembarco": 1, "vuelo": 2, "bombas": 3, "noche": 4, "rescate": 5, "alba": 6}

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16


func _ready() -> void:
	seed(5)
	Pilotaje.adentro = OS.get_environment("VISTA") == "adentro"
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/san_carlos.tscn") as PackedScene).instantiate() as SanCarlos
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "hermes"
	c.set_meta("quieto", true)
	if OS.has_environment("PASO"):
		c.set_meta("paso", int(OS.get_environment("PASO")))
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %s: %s" % [quien, texto]))
	for i in 14:
		await get_tree().process_frame
	_desde(c, PARTES[cual])
	var t := 0.0
	var i := 0
	# TRAMOS=10-18,40-52: dibuja solo esos segundos
	var tramos := Array(OS.get_environment("TRAMOS").split(",", false)).map(func(x: String) -> PackedFloat64Array: return x.split_floats("-"))
	var va := -1
	while t < hasta and not c.terminado:
		var filma := t >= desde and (tramos.is_empty() or tramos.any(func(x: PackedFloat64Array) -> bool: return t >= x[0] and t < x[1]))
		var toca := cada > 0.0 and fposmod(desde - t, cada) < 0.5 / CUADROS
		var cerca := cada > 0.0 and fposmod(desde - t, cada) < 3.5 / CUADROS
		get_viewport().disable_3d = not (filma if cada <= 0.0 else t >= desde - 4.0 / CUADROS and cerca)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		if filma and OS.has_environment("PESA"):
			await _pesar(c)
		if filma and toca:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%06.1f.jpg" % [args[0], cual, t], 0.93)
			print("%.1f MIDE memoria de video %d MB (texturas %d, mallas %d), propia %d MB, %d llamadas, %.2f M triángulos" % [t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, OS.get_static_memory_usage() / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		if is_instance_valid(c._piloto) and c._piloto.get_child_count() > 0 and not c._piloto.has_node("Bot"):
			var bot := BotVuelo.new()
			bot.name = "Bot"
			bot.piloto = c._piloto
			bot.san_carlos = c
			c._piloto.add_child(bot)
		if c.pasaje != va:
			va = c.pasaje
			print("%.1f %s" % [t, SanCarlos.Pasaje.keys()[va]])
		if OS.has_environment("RELOJ"):
			print("%.2f reloj %d %s" % [t, Time.get_ticks_msec(), get_viewport().disable_3d])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: SanCarlos, cual: int) -> void:
	c._cine.cerrar_franjas(true, true)
	(c.get_node("Pantalla/Punto") as Control).hide()
	if cual > 0:
		c._subir()
	if cual > 2:
		await c._bahia.armar_bahia()
		await c._bahia.poner_flota(true)
		if cual == 4:
			await c._bahia.poblar_playa()
	var pasos: Array[Callable] = [c._el_hermes, c._el_desembarco, c._el_ataque, c._sin_explotar, c._la_noche, c._el_rescate, c._el_alba, c._fin]
	for i in range(cual, pasos.size()):
		await pasos[i].call()


func _pesar(c: SanCarlos) -> void:
	get_tree().paused = true
	var que: Array = [null]
	que.append_array(c._vuelo.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.visible))
	if is_instance_valid(c._piloto):
		que.append_array(c._piloto.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.visible))
	for i in 3:
		await RenderingServer.frame_post_draw
	for n: Node in que:
		if n:
			n.visible = false
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		print("PESA sin %s %s: %d ms" % [n, n.get_script().get_global_name() if n and n.get_script() else &"", Time.get_ticks_msec() - t])
		if n:
			n.visible = true
	OS.kill(OS.get_process_id())
