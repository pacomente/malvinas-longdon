extends Node
## Graba una caminata de la pieza a la cocina, con el sonido de los pasos.
## godot --path . --fixed-fps 30 --write-movie salida.avi res://pruebas/video.tscn

const CAMINO: Array[Vector3] = [Vector3(-0.28, 0, 5.2), Vector3(-0.12, 0, 4.2), Vector3(-0.05, 0, 1.1)]

var _jugador: Jugador


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5  # sin placa de video, a tamaño completo tarda demasiado
	var escena: Capitulo1 = (load("res://escenas/capitulo_1.tscn") as PackedScene).instantiate()
	add_child(escena)
	escena.set_process(false)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	pantalla.sin_telon()
	(pantalla.get_node("Titulo") as Control).hide()
	(escena.get_node("Radio/Audio") as AudioStreamPlayer3D).stop()
	_jugador = escena.get_node("Jugador")
	_jugador.global_position = Vector3(-0.3, 0.01, 6.7)
	_jugador.rotation.y = 0.0
	_jugador.reset_physics_interpolation()
	_jugador.camara().make_current()
	_jugador.libre = true
	await _esperar(0.5)
	Input.action_press("adelante")
	for punto in CAMINO:
		while _jugador.global_position.z > punto.z:
			var d := punto - _jugador.global_position
			_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y) * 0.05, 0.0))
			await get_tree().physics_frame
	Input.action_release("adelante")
	await _esperar(0.9)
	get_tree().quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
