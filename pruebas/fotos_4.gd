extends Node
## Capturas de la llegada al cuartel.  godot --path . res://pruebas/fotos_4.tscn -- <carpeta> [nombres...]

const VISTAS: Array[String] = ["fila", "patio", "mastil", "beto", "ramon", "sosa", "entrada", "sillon", "espejo", "corte", "corte_2", "rapado"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo4 = (load("res://escenas/capitulo_4.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	var guion: Camera3D = escena.get_node("CamaraGuion")
	var jugador: Jugador = escena.get_node("Jugador")
	await get_tree().process_frame
	match nombre:
		"patio": guion.look_at_from_position(Vector3(7.5, 1.6, 1.5), Vector3(-3.0, 1.6, -8.0))
		"mastil": guion.look_at_from_position(Vector3(2.5, 1.6, -6.9), Vector3(-5.0, 3.6, 2.5))
		"beto":
			escena._beto.girar_hacia(jugador.global_position, 0.1)
			escena._beto.seguir_con_la_mirada(jugador.camara())
			escena._dialogo.empezar("beto_1")
		"ramon": escena._dialogo.empezar("ramon_1")
		"sosa":
			escena._sosa.show()
			escena._dialogo.empezar("sosa_1")
		"entrada": guion.global_transform = (escena.get_node("Marcas/Umbral") as Marker3D).global_transform
		"sillon": guion.global_transform = (escena.get_node("Marcas/JuntoAlSillon") as Marker3D).global_transform
		"espejo", "corte", "corte_2", "rapado":
			guion.global_transform = (escena.get_node("Marcas/Sentado") as Marker3D).global_transform
			escena._martin.show()
			escena._espejo.encendido = true
			guion.fov = Capitulo4.CAMPO_EN_EL_ESPEJO
			escena._peluquero.global_transform = (escena.get_node("Marcas/DetrasDelSillon") as Marker3D).global_transform
			if nombre.begins_with("corte"):
				escena._peluquero.position.x -= Capitulo4.FRANJAS[2] - Capitulo4.LADO_DE_LA_MANO
				escena._peluquero.animar("Cortar")
				escena._peluquero._animador.advance(0.5 if nombre == "corte" else 1.2)
				escena._peluquero._animador.speed_scale = 0.0
				escena._pasar_la_maquina(2.3 if nombre == "corte" else 2.8)
			elif nombre == "rapado":
				escena._pasar_la_maquina(6.0)
	if nombre not in ["fila", "beto", "ramon", "sosa"]:
		guion.make_current()
	for i in 26:
		pantalla.sin_telon()
		pantalla.mostrar_titulo("") if i == 0 else null
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
