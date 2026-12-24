extends Node
## Saca capturas del juego.  godot --path . res://pruebas/fotos.tscn -- <carpeta> [nombres...]

## Desde dónde, hacia dónde y qué preparar antes.
const VISTAS := {
	"despertar": ["Acostado", null, "fondo"],
	"pieza": [Vector3(-0.35, 1.42, 6.4), Vector3(-0.2, 1.05, 2.0), "objetivo"],
	"pieza_ventana": [Vector3(-0.3, 1.42, 4.9), Vector3(0.0, 0.9, 7.6), ""],
	"pasillo": [Vector3(-0.2, 1.42, 4.1), Vector3(-0.05, 1.1, 0.0), "objetivo"],
	"puerta": [Vector3(-0.12, 1.42, 1.85), Vector3(0.12, 1.0, -0.9), ""],
	"radio": [Vector3(0.0, 1.42, 0.55), Vector3(0.1, 0.85, -0.75), "comunicado"],
	"charla": [Vector3(0.0, 1.42, 0.5), Vector3(0.55, 1.1, -0.35), "charla"],
	"opciones": [Vector3(0.0, 1.42, 0.5), Vector3(0.55, 1.1, -0.35), "opciones"],
	"ventana": [Vector3(-0.25, 1.42, 0.9), Vector3(-0.85, 1.35, -1.8), "ventana"],
	"pausa": [Vector3(0.0, 1.42, 0.55), Vector3(0.1, 0.85, -0.75), "pausa"],
	"camion": ["Asomado", null, "camion"],
	"camion_llega": ["Asomado", null, "camion_llega"],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var vista: Array = VISTAS[nombre]
	var escena: Capitulo1 = (load("res://escenas/capitulo_1.tscn") as PackedScene).instantiate()
	add_child(escena)
	escena.set_process(false)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	pantalla.sin_telon()
	(pantalla.get_node("Titulo") as Control).hide()
	var jugador: Jugador = escena.get_node("Jugador")
	if vista[0] is String:
		var guion: Camera3D = escena.get_node("CamaraGuion")
		guion.global_transform = (escena.get_node("Marcas/%s" % vista[0]) as Node3D).global_transform
	else:
		jugador.camara().make_current()
		jugador.global_position = vista[0] - Vector3(0, 1.42, 0)
		var d: Vector3 = vista[1] - vista[0]
		jugador.rotation.y = atan2(-d.x, -d.z)
		(jugador.get_node("Ojos") as Node3D).rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		jugador.set_physics_process(false)
		jugador.reset_physics_interpolation()
	var radio: Radio = escena.get_node("Radio")
	var dialogo: Dialogo = escena.get_node("Dialogo")
	match vista[2]:
		"fondo":
			pantalla.mostrar_subtitulo("[Se escucha una radio en la cocina]")
		"objetivo":
			pantalla.mostrar_objetivo(Capitulo1.OBJETIVO_COCINA)
		"comunicado":
			radio.empezar_comunicado()
			radio._mostrar_siguiente()
			radio._mostrar_siguiente()
		"charla":
			dialogo.empezar("charla_1")
		"opciones":
			dialogo.empezar("martin_1")
		"ventana":
			var ventana: Ventana = escena.get_node("Ventana")
			ventana.habilitada = true
			pantalla.mostrar_cartel(ventana.texto())
			pantalla.mostrar_objetivo(Capitulo1.OBJETIVO_VENTANA)
		"pausa":
			(pantalla.get_node("Pausa") as Control).show()
		"camion", "camion_llega":
			var camion: Camion = escena.get_node("Camion")
			camion.pasar()
			camion.position.x = -3.6 if vista[2] == "camion" else -9.0
	for i in 34 if vista[2] == "objetivo" or vista[2] == "ventana" else 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
