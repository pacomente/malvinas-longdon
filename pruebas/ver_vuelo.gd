extends Node3D
## Fotos sueltas del vuelo: godot --path . res://pruebas/ver_vuelo.tscn -- <carpeta>
const TOMAS := [["arriba", 2150.0, Vector3(-34, 14, 62), Vector3(12, -4, -40), 46.0], ["cabina", 2150.0, Vector3(-4.6, 2.0, -7.6), Vector3(0, 0.5, -2.0), 34.0], ["nube", 1500.0, Vector3(-30, 9, 50), Vector3(8, 0, -10), 44.0], ["sale", 780.0, Vector3(-30, 9, 50), Vector3(8, 0, -30), 44.0], ["bajo", 14.0, Vector3(-46, -3.0, 6), Vector3(10, 1, 6), 34.0], ["atras", 14.0, Vector3(-9, 6, 64), Vector3(8, 0, -40), 40.0], ["costado", 2150.0, Vector3(-9.5, 1.6, -5.5), Vector3(0, 0.1, 0.4), 50.0], ["trompa", 2150.0, Vector3(-3.4, 2.2, -8.2), Vector3(0.1, 0.55, -2.4), 40.0], ["cola", 2150.0, Vector3(-7.0, 3.4, 9.5), Vector3(0, 0.3, 0.5), 46.0], ["panza", 14.0, Vector3(-7.5, -3.6, -7.5), Vector3(0, 0.0, 0), 50.0], ["piloto", 2150.0, Vector3(-3.4, 1.7, -6.2), Vector3(0.2, 0.9, -2.0), 30.0], ["islas_costado", 13.0, Vector3(-40, -5.4, -9), Vector3(12, 0.5, 7), 36.0], ["islas_adelante", 60.0, Vector3(-6, 7.5, 60), Vector3(9, -1, -60), 48.0], ["islas_atras", 13.0, Vector3(-13, -4.0, -120), Vector3(13, 0, 10), 17.0], ["vuelta", 2150.0, Vector3(-34, 14, 62), Vector3(12, -4, -40), 46.0]]


func _ready() -> void:
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.7
	var v := Vuelo.new()
	var a := WorldEnvironment.new()
	add_child(v)
	a.environment = v.aire
	add_child(a)
	var c := Camera3D.new()
	c.far = 30000.0
	add_child(c)
	var quiere := OS.get_cmdline_user_args().slice(1)
	for t: Array in TOMAS:
		if not quiere.is_empty() and t[0] not in quiere:
			continue
		v.altura = t[1]
		v.atardecer(1.0 if t[0] == "vuelta" else 0.0)
		if t[0].begins_with("islas"):
			v.acercar_islas({"islas_costado": 3000.0, "islas_adelante": 5000.0, "islas_atras": 1500.0}[t[0]], -100.0)
		else:
			v.alejar_islas()
		c.fov = t[4]
		c.look_at_from_position(t[2], t[3])
		var desde := Time.get_ticks_msec()
		for i in 9:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print(t[0], " ", (Time.get_ticks_msec() - desde) / 10, " ms por cuadro")
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], t[0]], 0.92)
	OS.kill(OS.get_process_id())
