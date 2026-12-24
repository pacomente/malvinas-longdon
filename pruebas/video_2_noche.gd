extends Node
## Graba lo principal de la noche y la persiana, con cortes.
## godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video_2_noche.tscn


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5
	var noche: Capitulo2Noche = (load("res://escenas/capitulo_2_noche.tscn") as PackedScene).instantiate()
	add_child(noche)
	var jugador: Jugador = noche.get_node("Jugador")
	while not jugador.libre:
		await get_tree().physics_frame
	await _esperar(0.5)
	noche.get_node("Pantalla").mostrar_mensaje("", 0.1)
	jugador.global_position = Vector3(-1.2, 0.01, 0.5)
	jugador.rotation = Vector3(0, -0.12, 0)
	jugador.reset_physics_interpolation()
	Input.action_press("adelante")
	while noche.paso == Capitulo2Noche.Paso.BUSCAR:
		await get_tree().physics_frame
	Input.action_release("adelante")
	while noche.paso != Capitulo2Noche.Paso.AFUERA:
		await get_tree().physics_frame
	noche._ventana.usar()
	while noche.paso == Capitulo2Noche.Paso.AFUERA:
		await get_tree().physics_frame
	await _esperar(2.5)
	get_tree().quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
