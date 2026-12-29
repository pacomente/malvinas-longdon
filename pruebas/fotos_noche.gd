extends Node
## Lo que ve Martín en el valle con la bengala, y el paso del reparo al pozo.
## godot --path . --fixed-fps 24 res://pruebas/fotos_noche.tscn -- <carpeta>


func _ready() -> void:
	var a := OS.get_cmdline_user_args()[0]
	RenderingServer.render_loop_enabled = false
	get_viewport().scaling_3d_scale = 0.7
	var n := (load("res://escenas/la_noche_cambia.tscn") as PackedScene).instantiate() as LaNocheCambia
	n.set_meta("quieto", true)
	add_child(n)
	for i in 10:
		await get_tree().process_frame
	if OS.get_cmdline_user_args().size() > 1:
		await _los_lejos(n, a)
		return
	n._ser_martin(Vector2.ZERO, LaNocheCambia.MIRA_ABAJO)
	n._jugador.altura_ojos = 1.42
	n._jugador.camara().fov = 40.0
	n._poner_abajo()
	(n.get_node("Pantalla/Telon") as CanvasItem).hide()
	Bengala.lanzar(n, Vector3(-12, -8, -112))
	for i in 110:
		await get_tree().process_frame
	await _foto(a + "/valle.jpg")
	n._ser_martin(Vector2(-1.2, 2.6), Vector3(0, -0.4, 0))
	n._jugador.camara().fov = 70.0
	await get_tree().physics_frame
	await _foto(a + "/pozo.jpg")
	OS.kill(OS.get_process_id())


func _foto(donde: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(donde, 0.93)


## El resplandor de la primera explosión, desde atrás de los cuatro.
func _los_lejos(n: LaNocheCambia, a: String) -> void:
	(n.get_node("Pantalla/Telon") as CanvasItem).hide()
	n._cine.plano(n._piso(0, 4) + Vector3(1.9, 1.75, 6.9), n._piso(-1.4, -14, 2.2), 42.0, n._gente["Beto"], 9.0)
	FuegoLejano.en(n, LaNocheCambia.LA_PRIMERA, n._brasas.global_position, 1.3)
	await _foto(a + "/lejos.jpg")
	var ramon := n._gente["Ramón"]
	ramon.cuerpo.torso = Vector3(0.34, 0, 0)
	ramon.cuerpo.manos("casco", 0.0)
	ramon.cuerpo.asentar()
	n._primer_plano("Ramón", n._brasas.position, 0.84, 0.35, -0.08, 32.0, 12.0)
	await _foto(a + "/ramon.jpg")
	OS.kill(OS.get_process_id())
