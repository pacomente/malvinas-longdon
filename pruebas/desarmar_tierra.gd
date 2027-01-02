extends Node
## Congela la parte de Martín en el cerro y saca de a una cosa por vez, para saber cuánto cuesta cada una en la placa.
## godot --path . --resolution 480x270 --fixed-fps 15 res://pruebas/desarmar_tierra.tscn -- <cerro | andar | espera | noticias> <segundos hasta congelar> [cosa...]
## FOTO=<carpeta/nombre>: además guarda una imagen por cada cosa sacada.

var c: ElCieloEnGuerra


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var args := OS.get_cmdline_user_args()
	c = (load("res://escenas/el_cielo_en_guerra.tscn") as PackedScene).instantiate()
	c.process_mode = Node.PROCESS_MODE_PAUSABLE
	c.set_meta("quieto", true)
	add_child(c)
	get_viewport().disable_3d = true
	for i in 14:
		await get_tree().process_frame
	c._subir()
	c._cine.cerrar_franjas(true, true)
	_seguir(args[0] == "noticias")
	for i in int(float(args[1]) * 15.0):
		await get_tree().process_frame
	if args[0] == "cerro":
		# La toma que más pesa: se ve toda la huella para abajo
		var ojo := c._piso(-3.3, 3.6, 1.55)
		c._cine.plano(ojo, c._piso(-1.9, -9.0, 3.4), 46.0, null, 0.01)
		for i in 3:
			await get_tree().process_frame
	if args[0] == "andar":
		# Lo que ve Martín parado, sin desenfoque
		var ojo := c._piso(-4.55, -1.75, 1.55)
		c._cine.plano(ojo, c._piso(-1.9, -20.0, 0.8), 75.0, null, 0.01)
		for i in 3:
			await get_tree().process_frame
		c._cine.attributes = null
	get_tree().paused = true
	Engine.time_scale = 0.0
	get_viewport().disable_3d = false
	var vista := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vista, true)
	var cosas := {"nada": func(_si: bool) -> void: pass}
	for n: Node in c._paisaje.get_children() + c.get_children():
		if n is Node3D and n != c._paisaje and not n is Camera3D and not n is Light3D and n.name != "Jugador":
			cosas[String(n.name)] = func(si: bool) -> void: n.visible = si
	var sol := c._paisaje.get_node("Claridad") as DirectionalLight3D
	var matas := c._paisaje.get_node("Matorral").get_children()
	cosas["matas_lejos"] = func(si: bool) -> void: matas.map(func(m: GeometryInstance3D) -> void: if m.visibility_range_begin > 0.0: m.layers = 1 if si else 0)
	cosas["matas_cerca"] = func(si: bool) -> void: matas.map(func(m: GeometryInstance3D) -> void: if m.visibility_range_begin == 0.0: m.visible = si)
	cosas["sombra"] = func(si: bool) -> void: sol.shadow_enabled = si
	cosas["sol_duro"] = func(si: bool) -> void: sol.light_angular_distance = 8.0 if si else 0.0
	cosas["ssao"] = func(si: bool) -> void: c._aire.ssao_enabled = si
	cosas["resplandor"] = func(si: bool) -> void: c._aire.glow_enabled = si
	cosas["taa"] = func(si: bool) -> void: get_viewport().use_taa = si
	cosas["foco"] = func(si: bool) -> void:
		var ojo := get_viewport().get_camera_3d()
		if ojo.attributes is CameraAttributesPractical:
			ojo.attributes.dof_blur_far_enabled = si
			ojo.attributes.dof_blur_near_enabled = si
	cosas["todo_3d"] = func(si: bool) -> void: get_viewport().disable_3d = not si
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 1.0
	for cual: String in args.slice(2) if args.size() > 2 else PackedStringArray(cosas.keys()):
		cosas[cual].call(false)
		var suma := 0.0
		for i in 4:
			await RenderingServer.frame_post_draw
			if i >= 2:
				suma += RenderingServer.viewport_get_measured_render_time_gpu(vista) / 2.0
		print("sin %-12s %6.0f ms  visible %d  sombra %d  triangulos %d" % [cual, suma,
			RenderingServer.viewport_get_render_info(vista, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(vista, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		if cual == "nada":
			var d := RenderingServer.get_rendering_device()
			var va: Array[Array] = []
			for i in d.get_captured_timestamps_count() - 1:
				va.append([(d.get_captured_timestamp_gpu_time(i + 1) - d.get_captured_timestamp_gpu_time(i)) / 1e6, d.get_captured_timestamp_name(i)])
			va.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			print("   ", va.slice(0, 12).map(func(x: Array) -> String: return "%s %.0f" % [x[1], x[0]]))
		if OS.has_environment("FOTO"):
			get_viewport().get_texture().get_image().save_png("%s_sin_%s.png" % [OS.get_environment("FOTO"), cual])
		cosas[cual].call(true)
	OS.kill(OS.get_process_id())


func _seguir(noticias: bool) -> void:
	if noticias:
		c._con_martin()
		await get_tree().create_timer(9.0).timeout
		c._dialogo.empezar("noticias_1")
		c._las_noticias()
	else:
		c._con_martin()
