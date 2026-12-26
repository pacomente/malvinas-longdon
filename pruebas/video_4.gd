extends Node
## Graba la llegada al cuartel, en dos partes para poder correrlas a la vez.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_4.tscn -- fila|corte

var _jugador: Jugador


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5
	var cuartel: Capitulo4 = (load("res://escenas/capitulo_4.tscn") as PackedScene).instantiate()
	add_child(cuartel)
	_jugador = cuartel.get_node("Jugador")
	if "corte" in OS.get_cmdline_user_args():
		await _corte(cuartel)
	else:
		await _fila(cuartel)
	get_tree().quit()


func _fila(cuartel: Capitulo4) -> void:
	while not _jugador.libre:
		await get_tree().physics_frame
	# Mira el patio y la bandera antes de hablar
	await _mirar(Vector3(-4, 4.2, 3), 1.6)
	await _mirar(cuartel._beto.global_position + Vector3(0, 1.45, 0), 1.3)
	cuartel._beto.usar()
	while cuartel.paso != Capitulo4.Paso.TURNO:
		await get_tree().physics_frame


func _corte(cuartel: Capitulo4) -> void:
	cuartel._pantalla.mostrar_titulo("")
	while not _jugador.libre:
		await get_tree().process_frame
	cuartel._beto.habilitado = false
	cuartel._al_callar_la_fila()
	while cuartel.paso != Capitulo4.Paso.TURNO:
		await get_tree().physics_frame
	await _esperar(1.2)
	Input.action_press("adelante")
	await _esperar(0.5)
	Input.action_release("adelante")
	cuartel._entrar()
	while cuartel.paso != Capitulo4.Paso.FIN:
		await get_tree().physics_frame
	await _esperar(5.0)


func _mirar(punto: Vector3, segundos: float) -> void:
	var d := punto - _jugador.camara().global_position
	var giro := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	giro.tween_property(_jugador, "rotation:y", _jugador.rotation.y + angle_difference(_jugador.rotation.y, atan2(-d.x, -d.z)), segundos)
	giro.tween_property(_jugador.get_node("Ojos"), "rotation:x", atan2(d.y, Vector2(d.x, d.z).length()), segundos)
	await giro.finished
	await _esperar(0.7)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
