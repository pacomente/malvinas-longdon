extends Node3D
## Fotos sueltas del mar de la escena 3: godot --path . res://pruebas/ver_mar.tscn -- <carpeta> [tomas]
const TOMAS := [["avion", 16.0, Vector3(-9.5, 1.8, -8.5), Vector3(0, 0.0, 0), 46.0], ["panza", 16.0, Vector3(11.0, -3.6, -9.0), Vector3(0, -0.4, 0), 40.0], ["dos", 13.0, Vector3(-26, -5.0, -30), Vector3(12, 0.0, 10), 34.0], ["atras", 13.0, Vector3(-9, 5.0, 40), Vector3(10, 0, -40), 40.0], ["buque_proa", 0.0, Vector3(-70, 9, -120), Vector3(0, 8, 0), 38.0], ["buque_costado", 0.0, Vector3(170, 14, 20), Vector3(0, 8, 0), 38.0], ["buque_popa", 0.0, Vector3(26, 16, 130), Vector3(0, 9, 0), 40.0], ["buque_alto", 0.0, Vector3(-110, 90, 190), Vector3(0, 0, 20), 40.0], ["arde", 0.0, Vector3(150, 12, 70), Vector3(0, 16, 0), 42.0], ["arde_cerca", 0.0, Vector3(46, 7, 20), Vector3(0, 6, 0), 40.0], ["tarde", 0.0, Vector3(300, 14, 420), Vector3(0, 40, 0), 40.0], ["escora", 0.0, Vector3(190, 9, 120), Vector3(0, 12, 0), 36.0], ["misil", 5.0, Vector3(-5, 1.6, 9), Vector3(0, 0.2, -20), 40.0]]


func _ready() -> void:
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.7
	var v := MarDeGuerra.new()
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
		var buque: bool = t[0].begins_with("buque") or (t[0].begins_with("arde") or t[0] in ["tarde", "escora"])
		v.mostrar_aviones(not buque and t[0] != "misil")
		v.rapidez = 9.0 if t[0].begins_with("buque") else 0.0 if buque else 215.0
		v.misil.visible = t[0] == "misil"
		v.soltar_humo(300.0)
		if buque:
			v.poner_barco(Vector2.ZERO, 0.0, 1.0 if t[0].begins_with("buque") else 0.0)
		else:
			v.quitar_barco()
		if (t[0].begins_with("arde") or t[0] in ["tarde", "escora"]):
			v.arder(1.0)
			v.humo_hecho()
		v.atardecer(1.0 if t[0] == "tarde" else 0.0)
		if t[0] == "escora":
			v.escorar(7.0)
		c.fov = t[4]
		c.look_at_from_position(t[2], t[3])
		for i in 16 if t[0] == "misil" else 7:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print(t[0])
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], t[0]], 0.92)
	OS.kill(OS.get_process_id())
