extends Node
## Recorre "El Atlántico Sur" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_atlantico.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=antes (o aviones, buque, vuelo, misil, golpe, fuego, hundido, radio) empieza ahí; los segundos se cuentan desde que empieza la parte.

const PARTES := {"antes": 0, "aviones": 1, "buque": 2, "vuelo": 3, "misil": 4, "golpe": 5, "fuego": 6, "hundido": 7, "radio": 8}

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
	var c := (load("res://escenas/el_atlantico_sur.tscn") as PackedScene).instantiate() as ElAtlanticoSur
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "antes"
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
		var cerca := cada > 0.0 and fposmod(desde - t, cada) < 6.5 / CUADROS
		get_viewport().disable_3d = not (filma if cada <= 0.0 else t >= desde - 7.0 / CUADROS and cerca)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		if filma and toca:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%06.1f.jpg" % [args[0], cual, t], 0.93)
		if is_instance_valid(c._piloto) and c._piloto.get_child_count() > 0 and not c._piloto.has_node("Bot"):
			var bot := BotVuelo.new()
			bot.name = "Bot"
			bot.piloto = c._piloto
			bot.escena = c
			c._piloto.add_child(bot)
		if c.pasaje != va:
			va = c.pasaje
			print("%.1f %s" % [t, ElAtlanticoSur.Pasaje.keys()[va]])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: ElAtlanticoSur, cual: int) -> void:
	c._cine.cerrar_franjas(true, true)
	if cual > 0:
		c._subir()
	var pasos: Array[Callable] = [c._antes, c._los_aviones, c._el_buque, c._el_vuelo, c._el_misil, c._el_golpe, c._el_fuego, c._hundido, c._la_radio, c._fin]
	if cual > 1 and cual < 6:
		(c.get_node("Pantalla/Telon") as ColorRect).color.a = 0.0
	for i in range(cual, pasos.size()):
		await pasos[i].call()
