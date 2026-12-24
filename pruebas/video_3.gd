extends Node
## Graba el living: la entrada, la antena, la charla y el gol.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_3.tscn

var _tele: Televisor


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.6  # sin placa de video, a tamaño completo tarda demasiado
	var escena: Capitulo3 = (load("res://escenas/capitulo_3.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	_tele = escena.get_node("Tele")
	await _esperar(0.7)
	(pantalla.get_node("Aviso") as Control).hide()
	pantalla.aviso_aceptado.emit()
	while escena.paso != Capitulo3.Paso.ENTRAR or pantalla._telon.color.a > 0.05:
		await get_tree().physics_frame
	await _esperar(2.0)
	_tele.usar()
	await _esperar(2.0)
	while _tele.acomodando:
		var evento := InputEventMouseMotion.new()
		evento.relative = Vector2(clampf((Televisor.MEJOR_ANGULO - _tele._angulo) / Televisor.SENSIBILIDAD_MOUSE, -3.0, 3.0), 0)
		_tele._unhandled_input(evento)
		await get_tree().physics_frame
	var dialogo: Dialogo = escena.get_node("Dialogo")
	while dialogo._opciones.is_empty():
		await get_tree().physics_frame
	await _esperar(1.5)
	dialogo.elegir(1)
	while escena.paso != Capitulo3.Paso.SALIR:
		await get_tree().physics_frame
	await _esperar(1.0)
	print("cuadros: ", Engine.get_process_frames())
	get_tree().quit()


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
