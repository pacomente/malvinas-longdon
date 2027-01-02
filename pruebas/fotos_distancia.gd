extends Node
## Recorre "Después de la batalla" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_distancia.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=paisaje (o juntos, recorrer, avion) empieza ahí; los segundos se cuentan desde que empieza la parte.

const PARTES := {"paisaje": 0, "juntos": 1, "recorrer": 2, "avion": 3}

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

var _bot := JugarDistancia.new()


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/despues_de_la_batalla.tscn") as PackedScene).instantiate() as DespuesDeLaBatalla
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "paisaje"
	c.set_meta("quieto", true)
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %s: %s" % [quien, texto]))
	_bot.c = c
	add_child(_bot)
	for i in 14:
		await get_tree().process_frame
	_desde(c, PARTES[cual])
	var t := 0.0
	var i := 0
	var va := -1
	while t < hasta and not c.terminado:
		var filma := t >= desde
		var toca := cada > 0.0 and fposmod(desde - t, cada) < 0.5 / CUADROS
		var cerca := cada > 0.0 and fposmod(desde - t, cada) < 3.5 / CUADROS
		get_viewport().disable_3d = not (filma if cada <= 0.0 else t >= desde - 4.0 / CUADROS and cerca)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		if filma and toca:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%06.1f.jpg" % [args[0], cual, t], 0.93)
		if c.tiempo != va:
			va = c.tiempo
			print("%.1f %s" % [t, DespuesDeLaBatalla.Tiempo.keys()[va]])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: DespuesDeLaBatalla, cual: int) -> void:
	Decisiones.viene_del_amanecer = false
	Sonidos.bucle(&"viento_suave", 1.0)
	c._cine.cerrar_franjas(true, true)
	if cual > 0:
		(c.get_node("Pantalla/Telon") as ColorRect).color.a = 0.0
	if cual == 3:
		_bot.quiere = ["juntarse"]
		c._sosa().poner_en(DespuesDeLaBatalla.SOSA_ESPERA, c._horizonte.position)
		c._ser_martin(Vector2(-3.3, -1.0), c._piso(-4.5, 0.6, 0.5))
		c._jugador.libre = true
	var pasos: Array[Callable] = [c._despues, c._los_cuatro_juntos, c._recorrer, c._se_juntan]
	for i in range(cual, pasos.size()):
		await pasos[i].call()
