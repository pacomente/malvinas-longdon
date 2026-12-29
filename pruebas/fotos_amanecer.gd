extends Node
## Recorre la escena 7, "Los que quedan", y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_amanecer.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=despierta (o quedo, cuatro, foto, voz) empieza ahí, con MODO=Quedarse|Rastra|Carta y CUBRE=Beto|Ramon|Nadie; los segundos se cuentan desde que empieza la parte.

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

const PARTES := {"despierta": 0, "quedo": 1, "cuatro": 2, "foto": 3, "voz": 4}


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/el_amanecer.tscn") as PackedScene).instantiate() as ElAmanecer
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "despierta"
	if cual != "despierta":
		c.set_meta("quieto", true)
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %s: %s" % [quien, texto]))
	var bot := JugarAmanecer.new()
	bot.c = c
	Decisiones.guardar(Decisiones.COMO_LO_ACOMPANO, OS.get_environment("MODO"))
	Decisiones.guardar(Decisiones.A_QUIEN_CUBRIO, OS.get_environment("CUBRE"))
	add_child(bot)
	if cual != "despierta":
		for i in 14:
			await get_tree().process_frame
		_desde(c, PARTES[cual])
	var t := 0.0
	var i := 0
	var va := -1
	# La última parte se filma hasta el nombre del capítulo que sigue
	while t < hasta and (not c.terminado or (cada <= 0.0 and cual == "voz")):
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
		if c.rato != va:
			va = c.rato
			print("%.1f tramo %s" % [t, ElAmanecer.Rato.keys()[va]])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: ElAmanecer, cual: int) -> void:
	c._preparar_lugar()
	if OS.has_environment("YA_VIO"):
		c._vistas_ya = int(OS.get_environment("YA_VIO"))
	Sonidos.bucle(&"viento_suave", 1.0)
	c._cine.cerrar_franjas(true, true)
	(c.get_node("Pantalla/Telon") as CanvasItem).modulate.a = 1.0
	var pasos: Array[Callable] = [c._despierta, c._lo_que_quedo, c._donde_empezo, c._la_foto, c._la_voz]
	for i in range(cual, pasos.size()):
		await pasos[i].call()
