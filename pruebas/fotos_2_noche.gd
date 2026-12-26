extends Node
## Capturas de la noche del capítulo dos.  godot --path . res://pruebas/fotos_2_noche.tscn -- <carpeta> [nombres...]

const VISTAS := {
	"cama": "acostado", "pieza": Vector3(0.0, 1.2, 4.0), "pasillo": Vector3(-0.2, 1.1, 0.0), "papa": Vector3(0.9, 1.3, 0.5), "ventana": Vector3(-0.8, 1.4, -1.8),
	"persiana_llegan": "llegan", "persiana": "puerta", "persiana_salen": "salen", "persiana_limpia": "limpia",
}
const DESDE := {"pieza": Vector3(-0.4, 1.46, 6.1), "pasillo": Vector3(-0.2, 1.46, 3.6), "papa": Vector3(-0.3, 1.46, 1.5), "ventana": Vector3(-0.9, 1.46, 0.6)}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo2Noche = (load("res://escenas/capitulo_2_noche.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	pantalla.sin_telon()
	var guion: Camera3D = escena.get_node("CamaraGuion")
	for luz in escena._luces:
		luz.light_energy = 0.0
	if VISTAS[nombre] is Vector3:
		guion.look_at_from_position(DESDE[nombre], VISTAS[nombre])
		escena._auto.show()
		if nombre == "papa":
			pantalla.mostrar_subtitulo("Alejate de la ventana.", "Papá")
		elif nombre == "pieza":
			pantalla.mostrar_objetivo(Capitulo2Noche.OBJETIVO)
	elif nombre.begins_with("persiana"):
		escena._auto.show()
		escena._asomarse()
		if nombre == "persiana_limpia":
			for m in escena._mirilla.find_children("*", "MultiMeshInstance3D", true, false):
				(m as Node3D).hide()
		if nombre == "persiana_llegan":
			for i in 3:
				escena._hombres[i].show()
				escena._bajar_del_auto(escena._hombres[i], i)
		elif nombre == "persiana_salen":
			escena._salir_de_la_casa()
		else:
			for i in 2:
				escena._hombres[i].show()
				escena._hombres[i].global_position = Capitulo2Noche.PUERTA_LAURA + Vector3(-0.35 + i * 0.8, 0, -0.1 - i * 0.3)
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
