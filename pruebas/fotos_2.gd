extends Node
## Capturas del capítulo dos.  godot --path . res://pruebas/fotos_2.tscn -- <carpeta> [nombres...]
## "polaroid" saca la imagen de la foto que queda en el inventario; después se le da el color con herramientas/revelar_foto.py.

const VISTAS := {
	"salida": [Vector3(3.1, 1.29, -2.75), Vector3(7.0, 0.95, -3.1), "objetivo"],
	"fachadas": [Vector3(5.2, 1.6, -9.3), Vector3(5.2, 1.3, -2.1), "limpio"],
	"calle": [Vector3(5.0, 1.29, -3.3), Vector3(-6.0, 1.0, -5.0), "limpio"],
	"laura": [Vector3(5.75, 1.29, -3.0), Vector3(7.0, 1.05, -2.95), "laura_1"],
	"opciones": [Vector3(5.75, 1.29, -3.0), Vector3(7.0, 1.05, -2.95), "martin_1"],
	"papa": [Vector3(6.38, 1.29, -2.95), Vector3(6.72, 1.1, -5.3), "papa"],
	"polaroid": [Vector3(6.72, 1.25, -5.0), Vector3(6.71, 1.06, -2.95), "polaroid"],
	"visor": [Vector3(5.4, 1.29, -3.0), Vector3(2.0, 1.1, -2.6), "visor"],
	"aviso": [Vector3(5.75, 1.29, -3.0), Vector3(7.0, 1.05, -2.95), "aviso"],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var vista: Array = VISTAS[nombre]
	var escena: Capitulo2 = (load("res://escenas/capitulo_2.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	var aviso: Control = pantalla.get_node("Aviso")
	if vista[2] != "aviso":
		pantalla.sin_telon()
		aviso.hide()
	var guion: Camera3D = escena.get_node("CamaraGuion")
	guion.look_at_from_position(vista[0], vista[1])
	guion.make_current()
	var laura: Personaje = escena.get_node("Laura")
	var papa: Personaje = escena.get_node("Papa")
	escena.get_node("Jugador").set("global_position", (vista[0] as Vector3) * Vector3(1, 0, 1) + Vector3(0, -0.2, 0))
	match vista[2]:
		"objetivo":
			pantalla.mostrar_objetivo(Capitulo2.OBJETIVO_LAURA)
		"laura_1", "martin_1":
			(escena.get_node("Dialogo") as Dialogo).empezar(vista[2])
			if vista[2] == "laura_1":
				laura.animar("Hablar")
		"papa":
			papa.animar("Foto", false)
		"visor":
			Inventario.agregar(Capitulo2.FOTO)
			pantalla.visor.abrir()
		"limpio":
			pantalla.hide()
		"polaroid":
			pantalla.hide()
			papa.hide()
			guion.fov = 27.0
			laura.position = Vector3(6.92, -0.2, -2.95)
			laura.rotation.y = -PI + 0.16
			var martin := Personaje.new()
			martin.modelo = (load("res://assets/modelos/martin.glb") as PackedScene).instantiate()
			martin.add_child(martin.modelo)
			escena.add_child(martin)
			martin.position = Vector3(6.50, -0.2, -3.0)
			martin.rotation.y = -PI - 0.14
			for alguien: Personaje in [laura, martin]:
				alguien.animar("Foto")
				alguien.seguir_con_la_mirada(guion)
				# Que nadie salga con los ojos cerrados
				alguien.cara.queue_free()
				alguien.cara = null
				alguien.sonreir(0.75, 0.01)
	for i in 40 if vista[2] in ["objetivo", "papa", "visor"] else (60 if vista[2] == "polaroid" else 22):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	escena.free()
