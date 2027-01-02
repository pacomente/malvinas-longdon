extends Node
## Congela el vuelo en un momento y saca de a una cosa por vez, para saber cuánto cuesta cada una en la placa.
## godot --path . --resolution 480x270 --fixed-fps 15 res://pruebas/desarmar.tscn -- <paso> <segundos hasta congelar> [cosa cosa...]

var c: ElCieloEnGuerra
var v: Vuelo
var _bot := JugarCielo.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var args := OS.get_cmdline_user_args()
	c = (load("res://escenas/el_cielo_en_guerra.tscn") as PackedScene).instantiate()
	c.process_mode = Node.PROCESS_MODE_PAUSABLE
	c.set_meta("quieto", true)
	c.set_meta("paso", int(args[0]))
	add_child(c)
	_bot.c = c
	add_child(_bot)
	get_viewport().disable_3d = true
	for i in 8:
		await get_tree().process_frame
	c._subir()
	c._el_vuelo_bajo()
	v = c._vuelo
	var guiones := 0.0
	var cuadros := int(float(args[1]) * 15.0)
	for i in cuadros:
		await get_tree().process_frame
		guiones += Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	print("guiones: %.1f ms por cuadro" % (guiones / cuadros * 1000.0))
	get_tree().paused = true
	Engine.time_scale = 0.0
	get_viewport().disable_3d = false
	var vista := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	var cosas := {
		"nada": func(_si: bool) -> void: pass,
		"costas": func(si: bool) -> void: v._costas.map(func(n: Node3D) -> void: n.visible = si),
		"islas": func(si: bool) -> void: v._islas.visible = si,
		"paisaje": func(si: bool) -> void: v._paisaje.visible = si,
		"agua": func(si: bool) -> void: v._agua.visible = si,
		"nubes": func(si: bool) -> void: v._manto.visible = si,
		"buques": func(si: bool) -> void: v._buques.map(func(n: Node3D) -> void: n.visible = si),
		"aviones": func(si: bool) -> void: v._aviones.map(func(n: Node3D) -> void: n.visible = si),
		"frente": func(si: bool) -> void: c._frente.visible = si,
		"fuego": func(si: bool) -> void: c._fuego.visible = si,
		"sombra": func(si: bool) -> void: v._sol.shadow_enabled = si,
		"ssao": func(si: bool) -> void: v.aire.ssao_enabled = si,
		"msaa": func(si: bool) -> void: get_viewport().msaa_3d = Viewport.MSAA_4X if si else Viewport.MSAA_DISABLED,
		"cielo": func(si: bool) -> void: v.aire.sky.process_mode = Sky.PROCESS_MODE_REALTIME if si else Sky.PROCESS_MODE_INCREMENTAL,
		"cabina": func(si: bool) -> void: c._piloto._cabina.visible = si,
		"tablero": func(si: bool) -> void: c._piloto._cabina.instrumentos.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED,
		"interfaz": func(si: bool) -> void:
			for n: CanvasLayer in c.find_children("*", "CanvasLayer", true, false):
				n.visible = si,
		"pelicula": func(si: bool) -> void: (c.get_node("Pantalla/Pelicula") as CanvasItem).visible = si,
	}
	var quiere := args.slice(2) if args.size() > 2 else PackedStringArray(cosas.keys())
	for cual in quiere:
		cosas[cual].call(false)
		var suma := 0.0
		for i in 7:
			await RenderingServer.frame_post_draw
			if i >= 4:
				suma += RenderingServer.viewport_get_measured_render_time_gpu(vista) / 3.0
		if cual == "nada":
			var tipos := ["visible", "sombra", "dibujo2d"]
			for t in 3:
				print("  %s: %d llamadas, %d objetos" % [tipos[t], RenderingServer.viewport_get_render_info(vista, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(vista, t, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)])
		print("sin %-9s %6.0f ms  llamadas %d triangulos %d" % [cual, suma, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		cosas[cual].call(true)
	# FOTO=<carpeta/nombre>: una foto entera y otra por cada cosa de SIN=a,b, sin esa cosa
	if OS.has_environment("FOTO"):
		for cual: String in ["nada"] + Array(OS.get_environment("SIN").split(",", false)):
			cosas[cual].call(false)
			for i in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_sin_%s.png" % [OS.get_environment("FOTO"), cual])
			cosas[cual].call(true)
	OS.kill(OS.get_process_id())
