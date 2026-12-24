extends Node
## Graba la charla con Laura y la foto.
## godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video_2.tscn

var _jugador: Jugador


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5  # sin placa de video, a tamaño completo tarda demasiado
	var escena: Capitulo2 = (load("res://escenas/capitulo_2.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	(pantalla.get_node("Aviso") as Control).hide()
	pantalla.sin_telon()
	_jugador = escena.get_node("Jugador")
	_jugador.libre = true
	(escena.get_node("Laura") as Personaje).habilitado = true
	pantalla.mostrar_objetivo(Capitulo2.OBJETIVO_LAURA)
	await _esperar(0.8)
	Input.action_press("adelante")
	while _jugador.global_position.x < 5.65:
		var d := Vector3(5.85, 0, -3.0) - _jugador.global_position
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y) * 0.05, 0.0))
		await get_tree().physics_frame
	Input.action_release("adelante")
	await _esperar(0.7)
	(escena.get_node("Laura") as Personaje).usar()
	var dialogo: Dialogo = escena.get_node("Dialogo")
	while dialogo._opciones.is_empty():
		await get_tree().physics_frame
	await _esperar(1.2)
	dialogo.elegir(2)
	while not pantalla.visor.visible:
		await get_tree().physics_frame
	await _esperar(2.5)
	get_tree().quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
