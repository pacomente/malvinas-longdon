extends Node
## Recorre "Los compañeros" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_companeros.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=ramon (o sosa, lata, grupo, radio) empieza ahí; los segundos se cuentan desde que empieza la parte.

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

const PARTES := {"silencio": LosCompaneros.Parte.SILENCIO, "beto": LosCompaneros.Parte.BETO, "sosa": LosCompaneros.Parte.SOSA, "ramon": LosCompaneros.Parte.RAMON, "lata": LosCompaneros.Parte.LATA, "grupo": LosCompaneros.Parte.GRUPO, "radio": LosCompaneros.Parte.RADIO}


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/los_companeros.tscn") as PackedScene).instantiate() as LosCompaneros
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "silencio"
	if cual != "silencio":
		c.set_meta("quieto", true)
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %s: %s" % [quien, texto]))
	var bot := JugarCompaneros.new()
	bot.c = c
	add_child(bot)
	if cual != "silencio":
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
			print("foto %.1f" % t)
		if c.parte != va:
			va = c.parte
			print("%.1f parte %s" % [t, LosCompaneros.Parte.keys()[va]])
		if OS.has_environment("DONDE") and i % 60 == 0 and c._jugador.libre:
			print("%.0f en %s, va %d, enfoca %s" % [t, c._jugador.global_position, bot._va, c._jugador.enfocado()])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: LosCompaneros, cual: int) -> void:
	c._preparar_lugar()
	Sonidos.bucle(&"viento_suave", 1.0)
	c._cine.cerrar_franjas(true, true)
	if cual > LosCompaneros.Parte.SILENCIO:
		c._al_reparo("Martín")
		c._gente["Martín"].cuerpo.manos("juntas", 0.0)
	if cual > LosCompaneros.Parte.RAMON:
		c._fusil_de_ramon.hide()
		c._al_reparo("Ramón")
		c._gente["Ramón"].cuerpo.manos("falda", 0.0)
		c._gente["Ramón"].cuerpo.mirar(c._gente["Ramón"].global_transform * Vector3(0.1, 0.25, 0.9))
	if cual == LosCompaneros.Parte.BETO:
		c._ser_martin(Vector2(0.1, 3.0), c._gente["Beto"].ojos())
		c._jugador.altura_ojos = 1.5
		c._jugador.libre = true
	c._brasas.vivas = 0.48 if cual > LosCompaneros.Parte.LATA else 0.02
	(c.get_node("Pantalla/Telon") as CanvasItem).modulate.a = 1.0
	c._pantalla.abrir_telon(0.1)
	var pasos: Array[Callable] = [c._silencio, c._los_que_llegaron, c._cuenta_de_sosa, c._ir_a_buscarlo, c._la_lata, c._para_los_cuatro, c._contesta_la_radio]
	for i in range(cual, pasos.size()):
		await pasos[i].call()
