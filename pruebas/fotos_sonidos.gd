extends Node
## Capturas de la sala de sonidos.  godot --path . res://pruebas/fotos_sonidos.tscn -- <carpeta> [nombres...]

## Botón que se toca y cuántos segundos después se saca la foto.
const VISTAS := {
	"sala": ["", 0.5], "fal": ["FAL a 5 m", 0.0], "mag": ["MAG: ráfaga de 12", 0.3], "explosion": ["Explosión a 14 m", 0.12], "tierra": ["Explosión a 14 m", 0.7], "humo": ["Explosión a 14 m", 3.0],
	"lejos": ["Explosión a 680 m (tarda 2 s)", 0.1], "sube": ["Bengala (prende a los 2,2 s)", 1.0], "bengala": ["Bengala (prende a los 2,2 s)", 4.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		var sala: SalaDeSonidos = (load("res://escenas/sala_de_sonidos.tscn") as PackedScene).instantiate()
		add_child(sala)
		await get_tree().create_timer(0.7).timeout
		for boton: Button in sala.find_children("*", "Button", true, false):
			if boton.text == VISTAS[nombre][0]:
				boton.pressed.emit()
		await get_tree().create_timer(VISTAS[nombre][1]).timeout
		await RenderingServer.frame_post_draw
		while nombre == "mag" and not sala._efectos._fogonazo.visible:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		print("dibujos ", nombre)
		sala.queue_free()
		await get_tree().process_frame
	get_tree().quit()
