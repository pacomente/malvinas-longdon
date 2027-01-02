extends Node
## Saca fotos del menú, de los ajustes y de la pausa. godot --path . res://pruebas/fotos_ajustes.tscn -- <carpeta>

func _ready() -> void:
	var carpeta := OS.get_cmdline_user_args()[0]
	var menu := (load("res://escenas/inicio.tscn") as PackedScene).instantiate()
	add_child(menu)
	await _foto(carpeta + "/menu.png")
	if menu.has_method("_abrir_ajustes"):
		menu.call("_abrir_ajustes")
		await _foto(carpeta + "/ajustes.png")
	get_tree().quit()


func _foto(donde: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(donde)
