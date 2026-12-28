extends Node
## Filma "Defensa en la posición" jugada por JugarDefensa. Empieza directo en una parte, así no hay que esperar la escena entera.
## Película, con sonido: godot --path . --fixed-fps 16 --write-movie x.avi res://pruebas/video_defensa.tscn -- <carpeta> <parte> <desde> <hasta>
## Fotos: godot --path . --fixed-fps 16 res://pruebas/video_defensa.tscn -- <carpeta> <parte> <desde> <hasta> <cada cuántos segundos>
## Partes: apertura, sosa, tierra, beto, ultima, van (cuando se retiran) y final. Los segundos se cuentan desde que empieza la parte; lo de antes no se dibuja.

const PARTES := {"apertura": 0, "sosa": 1, "tierra": 2, "beto": 3, "ultima": 4, "van": 4, "final": 5}
const ALBAS := {"apertura": 0.0, "sosa": 0.0, "tierra": 0.12, "beto": 0.28, "ultima": 0.35, "van": 0.6, "final": 1.0}

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16


func _ready() -> void:
	seed(int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 5)
	var args := OS.get_cmdline_user_args()
	var parte := args[1]
	var desde := float(args[2])
	var hasta := float(args[3])
	var cada := float(args[4]) if args.size() > 4 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var a := (load("res://escenas/la_defensa.tscn") as PackedScene).instantiate() as LaDefensa
	add_child(a)
	var bot := JugarDefensa.new()
	add_child(bot)
	a._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			print("%s: %s" % [quien, texto]))
	if parte != "apertura":
		await get_tree().create_timer(1.0, false).timeout
		a._apurado = true
		a._dialogo.cortar()
		while not a._martin.libre:
			await get_tree().process_frame
		a._intento += 1
		a._ataque.limpiar()
		a._al_volver()
		a.alba = ALBAS[parte]
		if parte == "tierra":
			a._martin.global_position = a._en_el_suelo(LaDefensa.PUESTO_DE_SOSA + Vector3(0.7, 0, 0.45))
		if parte == "van":
			a.momento = 4
			a._mostrar_a_beto(true)
			a._a_cargar()
			a._casco.hide()
			a._ataque.mandar([0, -1, 1, 0] as Array[int])
		if parte == "final":
			a._mostrar_a_beto(true)
			a._a_cargar()
			a._casco.hide()
			a._cerrar_la_escena()
		elif parte != "van":
			a._pelear_desde(PARTES[parte])
	if parte in ["sosa", "tierra", "ultima", "van"]:
		_jugar(bot, a)
	var t := 0.0
	var i := 0
	while t < hasta:
		if parte == "van" and is_equal_approx(t, 14.0):
			a._se_van(a._intento)
		var filma := t >= desde
		var toca := cada > 0.0 and fposmod(desde - t, cada) < 0.5 / CUADROS
		var cerca := cada > 0.0 and fposmod(desde - t, cada) < 3.5 / CUADROS
		get_viewport().disable_3d = not (filma if cada <= 0.0 else t >= desde - 4.0 / CUADROS and cerca)
		await RenderingServer.frame_post_draw
		if filma and toca:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%05.1f.jpg" % [args[0], parte, t], 0.93)
			print("foto %.1f" % t)
		i += 1
		t = i / float(CUADROS)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _jugar(bot: JugarDefensa, a: LaDefensa) -> void:
	bot.m = a
	bot.t = a._martin
	bot.anda = true
	bot.saca_del_cajon = a.momento != LaDefensa.Parte.ULTIMA
	bot._pelear(func() -> bool: return a.momento == LaDefensa.Parte.FIN or a.paso != Longdon.Paso.OLEADA)
