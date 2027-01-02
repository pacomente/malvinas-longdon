extends Node
## Recorre "La radio" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_radio.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=llegar (o noticias, antena, bombas, sintonia, confirmada, beto, foto) empieza ahí; los segundos se cuentan desde que empieza la parte.

const PARTES := {"llegar": 0, "noticias": 1, "antena": 2, "bombas": 3, "sintonia": 4, "confirmada": 5, "beto": 6, "foto": 7}

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

var _bot := JugarRadio.new()


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/la_radio.tscn") as PackedScene).instantiate() as LaRadio
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "llegar"
	c.set_meta("quieto", true)
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %.1f %s: %s" % [Engine.get_process_frames() / float(CUADROS) - 4.0, quien, texto]))
	_bot.c = c
	add_child(_bot)
	for i in 60:
		await get_tree().process_frame
	if OS.has_environment("VER"):
		print("cocina ", c._puesto.cocina.position, " cajon ", c._puesto._en_la_huella(154.9, -4.9))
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
		if c.rato != va:
			va = c.rato
			print("%.1f %s" % [t, LaRadio.Rato.keys()[va]])
		i += 1
		if OS.has_environment("VER") and i % 64 == 0:
			print("%.0f %s libre=%s foco=%s obj=%s" % [t, _bot._en(), c._jugador.libre, c._jugador.enfocado(), (c.get_node("Pantalla/Objetivo") as Label).text])
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: LaRadio, cual: int) -> void:
	c._cine.cerrar_franjas(true, true)
	Sonidos.bucle(&"viento_suave", 1.0)
	Sonidos.bucle(&"lona_golpea", 1.0)
	if cual > 0:
		(c.get_node("Pantalla/Telon") as ColorRect).color.a = 0.0
	if cual >= 3:
		c._puesto.parar_antena(0.05)
	if cual == 3:
		c._ser_martin(PuestoDeRadio.ANTENA + Vector2(1.6, -1.2), c._puesto.piso(PuestoDeRadio.PARAPETO, 0.5))
		c._jugador.altura_ojos = 1.55
	if cual == 4:
		c._ser_martin(PuestoDeRadio.PARAPETO + Vector2(-0.15, -1.9), c._puesto.receptor.position)
		c._jugador.altura_ojos = 1.55
		c._jugador.libre = true
	if cual >= 5:
		c._sentar_a("Martín")
	if cual >= 7:
		c._sentar_a("Beto")
	for p: Callable in [c._llegar, c._hay_noticias, c._levantar_la_antena, c._las_granadas, c._sintonizar, c._confirmada, c._se_sienta_beto, c._buscar_la_foto].slice(cual):
		await p.call()
