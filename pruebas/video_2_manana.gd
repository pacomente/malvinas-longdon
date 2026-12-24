extends Node
## Graba la mañana del capítulo dos hasta que Elvira encuentra el zapato.
## godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video_2_manana.tscn


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5
	var manana: Capitulo2Manana = (load("res://escenas/capitulo_2_manana.tscn") as PackedScene).instantiate()
	add_child(manana)
	var dialogo: Dialogo = manana.get_node("Dialogo")
	while dialogo._opciones.is_empty():
		await get_tree().physics_frame
	await _esperar(1.8)
	dialogo.elegir(2)
	while manana.paso != Capitulo2Manana.Paso.PIEZA:
		await get_tree().physics_frame
	await _esperar(3.5)
	manana.get_node("Pantalla").visor.abrir()
	await _esperar(2.0)
	get_tree().quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
