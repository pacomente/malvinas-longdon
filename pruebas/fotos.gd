extends Node
## Saca capturas del juego.  godot --path . res://pruebas/fotos.tscn -- <carpeta> [nombres...]

const VISTAS := {
	"puerta": [Vector3(-0.12, 1.42, 1.85), Vector3(0.12, 1.0, -0.9), false],
	"radio": [Vector3(0.0, 1.42, 0.55), Vector3(0.1, 0.85, -0.75), true],
	"padre": [Vector3(0.55, 1.35, 0.75), Vector3(-0.6, 0.95, -0.5), true],
	"madre": [Vector3(-0.35, 1.35, 0.7), Vector3(0.8, 0.95, -0.45), true],
	"ventana": [Vector3(0.3, 1.42, 0.9), Vector3(-0.9, 1.4, -1.8), false],
	"cocina": [Vector3(-1.3, 1.42, 0.6), Vector3(1.5, 1.2, -1.3), true],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var escena: Node3D = load("res://escenas/cocina.tscn").instantiate()
	add_child(escena)
	(escena.get_node("Pantalla") as Pantalla).sin_telon()
	for t in get_tree().get_processed_tweens():
		t.kill()
	var jugador: Jugador = escena.get_node("Jugador")
	var radio: Radio = escena.get_node("Radio")
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		var vista: Array = VISTAS[nombre]
		jugador.global_position = vista[0] - Vector3(0, 1.42, 0)
		var d: Vector3 = vista[1] - vista[0]
		jugador.rotation.y = atan2(-d.x, -d.z)
		(jugador.get_node("Ojos") as Node3D).rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		jugador.set_physics_process(false)
		if radio.encendida != vista[2]:
			radio.usar()
			if radio.encendida:  # pasa la estática y el título, hasta el primer párrafo
				radio._mostrar_siguiente()
				radio._mostrar_siguiente()
		radio._poner_brillo(1.0 if vista[2] else 0.0)
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
	get_tree().quit()
