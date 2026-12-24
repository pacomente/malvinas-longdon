extends Node
## Capturas del capítulo tres.  godot --path . res://pruebas/fotos_3.tscn -- <carpeta> [nombres...]

const VISTAS := {
	"entrada": [Vector3(-1.5, 1.52, 2.2), Vector3(-0.3, 0.9, -1.2), "sin_senal"],
	"antena": [Vector3(-0.13, 1.52, -1.88), Vector3(0.02, 1.0, 0.9), "sin_senal"],
	"no_la_toques": [Vector3(-0.13, 1.52, -1.88), Vector3(0.5, 1.12, 0.8), "papa_1"],
	"opciones": [Vector3(-0.13, 1.52, -1.88), Vector3(0.5, 1.12, 0.8), "martin_1"],
	"caras": [Vector3(-0.1, 1.15, -0.75), Vector3(0.0, 0.95, 0.9), "limpio"],
	"gol": [Vector3(-0.13, 1.52, -1.88), Vector3(0.3, 1.3, 0.8), "gol"],
	"puerta": [Vector3(-0.3, 1.52, -1.8), Vector3(2.2, 1.1, -0.9), "puerta"],
	"cuarto": [Vector3(-2.0, 1.9, -2.0), Vector3(0.6, 0.7, 0.8), "limpio"],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var vista: Array = VISTAS[nombre]
	var escena: Capitulo3 = (load("res://escenas/capitulo_3.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	(pantalla.get_node("Aviso") as Control).hide()
	pantalla.sin_telon()
	var guion: Camera3D = escena.get_node("CamaraGuion")
	guion.look_at_from_position(vista[0], vista[1])
	guion.make_current()
	var tele: Televisor = escena.get_node("Tele")
	var papa: Personaje = escena.get_node("Papa")
	var mama: Personaje = escena.get_node("Mama")
	if vista[2] != "sin_senal":
		tele.girar(Televisor.MEJOR_ANGULO - tele._angulo)
		tele.senal = 1.0
	match vista[2]:
		"sin_senal":
			pantalla.mostrar_objetivo(Capitulo3.OBJETIVO_ANTENA)
		"papa_1", "martin_1":
			escena.paso = Capitulo3.Paso.CHARLA
			papa.seguir_con_la_mirada(guion)
			(escena.get_node("Dialogo") as Dialogo).empezar(vista[2])
		"gol":
			tele.gritar_gol()
			papa.sonreir(0.7, 0.1)
			mama.sonreir(0.6, 0.1)
			papa.animar("Festejar")
			mama.animar("Festejar")
			pantalla.mostrar_subtitulo("¡Gol! ¡Gooool! ¡Gol de Argentina!", "Relator")
		"puerta":
			pantalla.mostrar_objetivo(Capitulo3.OBJETIVO_CALLE)
		"limpio":
			pantalla.hide()
	for i in 24:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
