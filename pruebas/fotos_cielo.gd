extends Node
## Recorre "El cielo en guerra" y saca una foto cada tantos segundos, jugándola sola. Lo que no se fotografía no se dibuja.
## Fotos: godot --path . --fixed-fps 16 res://pruebas/fotos_cielo.tscn -- <carpeta> <desde> <hasta> <cada cuántos segundos>
## Película, con sonido: agregar --write-movie x.avi y no pasar el último número.
## PARTE=ida (o vuelo, silencio, vuelta, martin) empieza ahí; los segundos se cuentan desde que empieza la parte.

const PARTES := {"ida": 0, "vuelo": 1, "silencio": 2, "vuelta": 3, "martin": 4}

var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 16

var _bot := JugarCielo.new()
var _antes := 0


func _ready() -> void:
	seed(5)
	Pilotaje.adentro = OS.get_environment("VISTA") == "adentro"
	var args := OS.get_cmdline_user_args()
	var desde := float(args[1])
	var hasta := float(args[2])
	var cada := float(args[3]) if args.size() > 3 else 0.0
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	var c := (load("res://escenas/el_cielo_en_guerra.tscn") as PackedScene).instantiate() as ElCieloEnGuerra
	var cual := OS.get_environment("PARTE") if OS.has_environment("PARTE") else "ida"
	c.set_meta("quieto", true)
	if OS.has_environment("PASO"):
		c.set_meta("paso", int(OS.get_environment("PASO")))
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
			if OS.has_environment("MIDE") and not get_viewport().disable_3d:
				print("CUADRO %.2f %d ms" % [t, Time.get_ticks_msec() - _antes])
			_antes = Time.get_ticks_msec()
		if filma and toca:
			_que_hay()
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%06.1f.jpg" % [args[0], cual, t], 0.93)
		if c.trecho != va:
			va = c.trecho
			print("%.1f %s" % [t, ElCieloEnGuerra.Trecho.keys()[va]])
		if OS.has_environment("OIR") and i % (CUADROS / 2) == 0:
			_que_suena(t)
		i += 1
		t = i / float(CUADROS)
	print("listo %.1f" % t)
	if cada <= 0.0:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


## OIR=1 dice cada medio segundo qué suena y a cuántos decibeles llega (sin contar lo fuerte que esté grabado).
func _que_suena(t: float) -> void:
	var va: Dictionary[String, float] = {}
	var cuantos: Dictionary[String, int] = {}
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if not (n is AudioStreamPlayer or n is AudioStreamPlayer3D) or not n.playing or n.stream == null:
			continue
		var db: float = n.volume_db
		if n is AudioStreamPlayer3D:
			var d: float = (n as Node3D).global_position.distance_to(get_viewport().get_camera_3d().global_position)
			db = minf(db - 20.0 * log(maxf(d, 0.1) / n.unit_size) / log(10.0), n.max_db)
		var que := (n.stream as Resource).resource_path.get_file().get_basename()
		va[que] = 10.0 * log(pow(10.0, va.get(que, -90.0) / 10.0) + pow(10.0, db / 10.0)) / log(10.0)
		cuantos[que] = cuantos.get(que, 0) + 1
	var orden := va.keys().filter(func(x: String) -> bool: return va[x] > -30.0)
	orden.sort_custom(func(a: String, b: String) -> bool: return va[a] > va[b])
	print("OYE %.1f " % t, orden.map(func(x: String) -> String: return "%s x%d %.0f" % [x, cuantos[x], va[x]]))


## QUE=x,y dice qué cosas se dibujan cerca de ese punto de la foto.
func _que_hay() -> void:
	if not OS.has_environment("QUE"):
		return
	var en := OS.get_environment("QUE").split_floats(",")
	var ojo := get_viewport().get_camera_3d()
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.is_visible_in_tree() and not ojo.is_position_behind(g.global_position) and ojo.unproject_position(g.global_position).distance_to(Vector2(en[0], en[1])) < 60.0:
			print("AHI ", get_path_to(g), " ", g.global_position.round(), " ", g.scale)


func _desde(c: ElCieloEnGuerra, cual: int) -> void:
	Sonidos.bucle(&"viento_suave", 1.0)
	c._cine.cerrar_franjas(true, true)
	if cual > 0:
		c._subir()
	var pasos: Array[Callable] = [c._la_ida, c._el_vuelo_bajo, c._el_silencio, c._la_vuelta, c._con_martin, c._las_noticias, c._fin]
	for i in range(cual, pasos.size()):
		await pasos[i].call()
