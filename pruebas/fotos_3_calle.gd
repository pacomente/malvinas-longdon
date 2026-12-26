extends Node
## Capturas de la calle del capítulo tres.  godot --path . res://pruebas/fotos_3_calle.tscn -- <carpeta> [nombres...]

const DESDE: Dictionary[String, Array] = {
	"salida": [Vector3(3.14, 1.36, -2.75), Vector3(5.2, 1.2, -6.5)],
	"cuadra": [Vector3(-1.5, 1.5, -4.2), Vector3(7.0, 1.0, -7.4)],
	"bombo": [Vector3(6.6, 1.3, -6.6), Vector3(5.5, 1.0, -8.6)],
	"bandera": [Vector3(2.4, 1.3, -2.9), Vector3(1.2, 0.9, -3.7)],
	"caja": [Vector3(4.6, 1.35, -4.0), Vector3(5.0, 0.6, -2.5)],
	"lejos": [Vector3(6.4, 1.25, -6.6), Vector3(9.4, 1.05, -7.0)],
	"elvira": [Vector3(7.7, 1.23, -6.5), Vector3(9.4, 1.02, -7.0)],
	"foto": [Vector3(7.7, 1.23, -6.5), Vector3(9.4, 0.95, -7.0)],
	"abrazo": [],
	"agitar": [],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre in DESDE:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo3Calle = (load("res://escenas/capitulo_3_calle.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	var guion: Camera3D = escena.get_node("CamaraGuion")
	var jugador: Jugador = escena.get_node("Jugador")
	await get_tree().process_frame
	if nombre == "abrazo":
		guion.global_transform = (escena.get_node("Marcas/Abrazado") as Marker3D).global_transform
		guion.make_current()
	elif nombre == "agitar":
		escena._bandera.reparent(jugador.camara())
		escena._bandera.transform = escena._bandera_en_mano(0.5)
		escena._tirar_papelitos()
	else:
		guion.look_at_from_position(DESDE[nombre][0], DESDE[nombre][1])
		guion.make_current()
	if nombre in ["elvira", "foto"]:
		escena.paso = Capitulo3Calle.Paso.ELVIRA
		escena._apagar_la_fiesta(1.0)
		escena._elvira.seguir_con_la_mirada(guion)
		escena._dialogo.empezar("elvira_callo" if nombre == "elvira" else "elvira_5")
	if nombre == "foto":
		escena._mostrar_la_foto()
	for i in 24:
		pantalla.sin_telon()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
