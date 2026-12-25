extends Node
## Graba la pista de entrenamiento, en dos partes para poder correrlas a la vez.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_4_pista.tscn -- pista|ayuda

var _pista: Capitulo4Pista
var _r: Recluta


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.6
	_pista = (load("res://escenas/capitulo_4_pista.tscn") as PackedScene).instantiate()
	add_child(_pista)
	_r = _pista.get_node("Jugador")
	if "ayuda" in OS.get_cmdline_user_args():
		_pista._pantalla.mostrar_titulo("")
		while _pista.paso == Capitulo4Pista.Paso.ENTRAR:
			await get_tree().process_frame
		_adelantar(39.3)
		_pista._pantalla.sin_telon()
		await _ayuda()
	else:
		await _obstaculos()
	get_tree().quit()


## Empieza ya pasado el alambre, con Ramón esperando adelante.
func _adelantar(metro: float) -> void:
	for corredor in _pista._grupo:
		corredor.recorrido = metro + corredor.ventaja + 1.0
	_pista._ramon.recorrido = 44.2
	_pista._sosa.global_position.z = -metro - 5.0
	_r.global_position = Vector3(0, 0.05, -metro)
	_r.resistencia = 0.45


func _obstaculos() -> void:
	while _pista.paso == Capitulo4Pista.Paso.ENTRAR:
		await get_tree().process_frame
	Input.action_press("adelante")
	Input.action_press("correr")
	await _hasta(20.6)
	Input.action_release("correr")
	_r.ponerse(Recluta.Postura.AGACHADO)
	await _hasta(26.4)
	Input.action_press("correr")
	await _hasta(31.0)
	Input.action_release("correr")
	_r.ponerse(Recluta.Postura.TIERRA)
	await _hasta(35.5)


func _ayuda() -> void:
	await _esperar(0.8)
	Input.action_press("adelante")
	Input.action_press("correr")
	await _hasta(41.8)
	Input.action_release("correr")
	while _pista._ramon.estado != Corredor.Estado.CAIDO:
		await get_tree().physics_frame
	await _hasta(45.7)
	_r.saltar()
	_mirar(_pista._ramon.global_position + Vector3(0, 0.3, 0.6), 0.9)
	await _hasta(47.7)
	Input.action_release("adelante")
	await _mirar(_pista._ramon.global_position + Vector3(0, 0.3, 0.2), 0.6)
	await _esperar(0.9)
	_pista._ramon.usar()
	while _pista.paso != Capitulo4Pista.Paso.REPETIR:
		await get_tree().physics_frame
	Input.action_press("adelante")
	Input.action_press("correr")
	await _esperar(3.0)


func _mirar(punto: Vector3, segundos: float) -> void:
	var d := punto - _r.camara().global_position
	var giro := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	giro.tween_property(_r, "rotation:y", _r.rotation.y + angle_difference(_r.rotation.y, atan2(-d.x, -d.z)), segundos)
	giro.tween_property(_r.get_node("Ojos"), "rotation:x", atan2(d.y, Vector2(d.x, d.z).length()), segundos)
	await giro.finished


func _hasta(metro: float) -> void:
	for i in 1500:
		if _pista.metros() >= metro:
			return
		await get_tree().physics_frame


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
