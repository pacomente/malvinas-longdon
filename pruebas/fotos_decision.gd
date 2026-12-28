extends Node
## Recorre "La decisión" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_decision.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=quedo (o hablarle, modo, cae, despues, pierna) empieza ahí, con MODO=Quedarse|Rastra|Carta y CUBRE=Beto|Ramon|Nadie; los segundos se cuentan desde que empieza la parte.

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

const PARTES := {"quedo": 0, "hablarle": 1, "modo": 2, "cae": 3, "despues": 4, "pierna": 5}


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/la_decision.tscn") as PackedScene).instantiate() as LaDecision
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "quedo"
	if cual != "quedo":
		c.set_meta("quieto", true)
	add_child(c)
	c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("  %s: %s" % [quien, texto]))
	var bot := JugarDecision.new()
	bot.c = c
	if OS.has_environment("MODO"):
		bot.modo = OS.get_environment("MODO")
	if OS.has_environment("CUBRE"):
		bot.cubre = OS.get_environment("CUBRE")
	add_child(bot)
	if cual != "quedo":
		for i in 14:
			await get_tree().process_frame
		_desde(c, PARTES[cual], bot)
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
		if c.tramo != va:
			va = c.tramo
			print("%.1f tramo %s" % [t, LaDecision.Tramo.keys()[va]])
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _desde(c: LaDecision, cual: int, bot: JugarDecision) -> void:
	c._preparar_lugar()
	Sonidos.bucle(&"viento_suave", 1.0)
	c._cine.cerrar_franjas(true, true)
	c.modo = bot.modo
	c.fue_a = bot.cubre
	if cual > LaDecision.Tramo.HABLARLE:
		c._parar(c._beto, true)
		c._parar(c._sosa, true)
	(c.get_node("Pantalla/Telon") as CanvasItem).modulate.a = 1.0
	var pasos: Array[Callable] = [c._quedo_yo, c._hablarle_a_ramon, c._a_su_modo, c._cae_la_primera, c._despues, c._la_pierna]
	if cual == pasos.size() - 1:
		c._acomodar_despues()
		c._pantalla.abrir_telon(0.1)
	for i in range(cual, pasos.size()):
		if i == pasos.size() - 1 and cual < i:
			break
		await pasos[i].call()
