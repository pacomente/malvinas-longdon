extends Node
## Capturas de la vuelta del capítulo tres.  godot --path . res://pruebas/fotos_3_vuelta.tscn -- <carpeta> [vuelta_sola vuelta_papa]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in ["vuelta_sola", "vuelta_papa"]:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo3Vuelta = (load("res://escenas/capitulo_3_vuelta.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	await get_tree().process_frame
	if nombre == "vuelta_papa":
		escena._papa.global_position = (escena.get_node("Marcas/Umbral") as Marker3D).global_position
		escena._papa.show()
		escena._papa.seguir_con_la_mirada(escena.get_node("Jugador").camara())
		(escena.get_node("LuzPasillo") as Light3D).light_energy = Capitulo3Vuelta.LUZ_PASILLO
		escena._dialogo.empezar("papa_4")
	for i in 32:
		pantalla.sin_telon()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
