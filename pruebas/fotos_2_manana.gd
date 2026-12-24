extends Node
## Capturas de la mañana del capítulo dos.  godot --path . res://pruebas/fotos_2_manana.tscn -- <carpeta> [nombres...]

const VISTAS: Array[String] = ["zapato", "elvira", "opciones", "se_va", "pieza"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo2Manana = (load("res://escenas/capitulo_2_manana.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	var dialogo: Dialogo = escena.get_node("Dialogo")
	pantalla.sin_telon()
	if nombre != "zapato" and nombre != "pieza":
		escena._elvira.show()
		escena._mama.show()
		escena.get_node("Jugador").camara().make_current()
	match nombre:
		"zapato": (escena.get_node("CamaraGuion") as Camera3D).global_transform = (escena.get_node("Marcas/ZapatoCerca") as Marker3D).global_transform
		"elvira": dialogo.empezar("elvira_1")
		"opciones": dialogo.empezar("martin_2")
		"se_va":
			escena._elvira.global_position = Capitulo2Manana.JUNTO_AL_ZAPATO
			escena._elvira.girar_hacia((escena.get_node("Zapato") as Node3D).global_position, 0.1)
			escena.get_node("Jugador").girar_hacia(Capitulo2Manana.JUNTO_AL_ZAPATO + Vector3(0, 0.9, 0))
		"pieza":
			escena._ir_a_la_pieza()
			escena.get_node("Jugador").camara().make_current()
	for i in 34:
		await get_tree().process_frame
	pantalla.sin_telon()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
