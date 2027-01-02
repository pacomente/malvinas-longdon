extends Node3D
## Fotos sueltas del mar de la escena 3, sin la escena: los aviones, el buque y el misil desde donde se quiera. Tarda mucho menos que fotos_atlantico.
## godot --path . --fixed-fps 16 res://pruebas/fotos_mar.tscn -- <carpeta> nombre:ojo_x,y,z:mira_x,y,z:lente ...
## ALTURA (13), BARCO=1 lo pone en el origen, ARDE=0..1, TARDE=1, AYUDA=1 (el incendio, el Arrow y el helicóptero), PEGA=1 (el golpe), MISIL=1, ESPERA (cuadros antes de la primera foto, 24)


func _ready() -> void:
	seed(5)
	var mar := MarDeGuerra.new()
	var de := func(que: String, si_no: float) -> float: return float(OS.get_environment(que)) if OS.has_environment(que) else si_no
	var ambiente := WorldEnvironment.new()
	ambiente.environment = mar.aire
	add_child(ambiente)
	get_viewport().disable_3d = true
	add_child(mar)
	mar.altura = de.call("ALTURA", 13.0)
	var c := Camera3D.new()
	c.far = 30000.0
	add_child(c)
	c.make_current()
	if OS.has_environment("BARCO"):
		mar.rapidez = 9.0
		mar.altura = 0.0
		mar.mostrar_aviones(false)
		mar.poner_barco(Vector2.ZERO, 0.0, 1.0)
		if OS.has_environment("ARDE"):
			mar.rapidez = 0.0
			mar.deja_estela = 0.0
			mar.arder(de.call("ARDE", 1.0))
			mar.humo_hecho()
	if OS.has_environment("AYUDA"):
		mar.incendiar()
		mar.humo_hecho()
		mar.poner_arrow(true)
		mar.poner_helicoptero(true)
		mar.ronda_del_helicoptero(Vector3(-10, 42, 10), 105.0)
	if OS.has_environment("PEGA"):
		get_tree().create_timer(0.2).timeout.connect(mar.pegar)
	if OS.has_environment("MISIL"):
		mar.mostrar_aviones(false)
		mar.misil.show()
		mar.altura = 8.5
		mar.rapidez = 315.0
		mar.encender(true)
		mar.soltar_humo(315.0)
	if OS.has_environment("TARDE"):
		mar.atardecer(1.0)
	var args := OS.get_cmdline_user_args()
	get_viewport().disable_3d = false
	for i in int(de.call("ESPERA", 24)):
		await get_tree().process_frame
	for a in args.slice(1):
		var d := a.split(":")
		var ojo := d[1].split_floats(",")
		var mira := d[2].split_floats(",")
		c.fov = float(d[3])
		c.look_at_from_position(Vector3(ojo[0], ojo[1], ojo[2]), Vector3(mira[0], mira[1], mira[2]))
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args[0], d[0]], 0.93)
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())
