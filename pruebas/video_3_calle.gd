extends Node
## Graba la calle: la fiesta, la bandera, los papelitos y el encuentro con Elvira.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_3_calle.tscn

var _jugador: Jugador


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5
	var antes := Decisiones.leer(Decisiones.VIO_LA_VERDAD)
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, "Callo")
	var calle: Capitulo3Calle = (load("res://escenas/capitulo_3_calle.tscn") as PackedScene).instantiate()
	add_child(calle)
	_jugador = calle.get_node("Jugador")
	var dialogo: Dialogo = calle.get_node("Dialogo")
	while not _jugador.libre:
		await get_tree().physics_frame
	calle._canticos.empezar("cantico_a1")
	calle._agitar_la_bandera()
	await _ir(Vector3(3.4, 0, -4.6))
	await _esperar(1.5)
	calle._tirar_papelitos()
	await _esperar(1.5)
	await _ir(Vector3(6.0, 0, -5.0))
	await _ir(Vector3(8.4, 0, -6.0), calle)
	while dialogo._opciones.is_empty():
		await get_tree().physics_frame
	await _esperar(1.5)
	dialogo.elegir(0)
	while calle.paso != Capitulo3Calle.Paso.FIN:
		await get_tree().physics_frame
	await _esperar(5.0)
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, antes)
	get_tree().quit()


func _ir(punto: Vector3, calle: Capitulo3Calle = null) -> void:
	Input.action_press("adelante")
	while true:
		var d := punto - _jugador.global_position
		if Vector2(d.x, d.z).length() < 0.2 or (calle and calle.paso != Capitulo3Calle.Paso.FESTEJO):
			break
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y) * 0.06, 0.0))
		await get_tree().physics_frame
	Input.action_release("adelante")


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame
