class_name Prueba
extends Node
## Lo que comparten las pruebas: abrir un capítulo, simular teclas, caminar, mirar y anotar resultados.

var _fallas := 0
var _pasaron := 0
var _escena: Capitulo
var _jugador: Jugador
var _cartel: Label
var _objetivo: Label
var _caja: Control
var _texto: Label
var _nombre: Label
var _opciones: Control
var _telon: ColorRect
var _titulo: Label


func terminar() -> void:
	print("%d pasaron, %d fallaron" % [_pasaron, _fallas])
	get_tree().quit(1 if _fallas else 0)


func _abrir(ruta: String) -> void:
	if _escena:
		_escena.free()
	_escena = (load(ruta) as PackedScene).instantiate()
	_escena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_escena)
	_jugador = _escena.get_node("Jugador")
	var p := _escena.get_node("Pantalla")
	_cartel = p.get_node("Cartel")
	_objetivo = p.get_node("Objetivo")
	_caja = p.get_node("Subtitulo")
	_texto = p.get_node("Subtitulo/Renglones/Texto")
	_nombre = p.get_node("Subtitulo/Renglones/Nombre")
	_opciones = p.get_node("Opciones")
	_telon = p.get_node("Telon")
	_titulo = p.get_node("Titulo")


func _poner_en(punto: Vector3) -> void:
	_jugador.global_position = punto
	_jugador.velocity = Vector3.ZERO
	_jugador.reset_physics_interpolation()
	await _esperar(0.1)


func _rapidez() -> float:
	return Vector2(_jugador.velocity.x, _jugador.velocity.z).length()


func _renglones() -> int:
	return _opciones.get_node("Renglones").get_children().filter(func(r: Label) -> bool: return r.visible).size()


func _se_ve_objetivo(texto: String) -> bool:
	return _objetivo.text == "Objetivo: " + texto and _objetivo.modulate.a > 0.9


## Camina con la W hacia un punto, como un jugador. Se rinde a los 8 segundos.
func _caminar_hasta(punto: Vector3) -> void:
	_apretar(KEY_W, true)
	for i in 480:
		var d := punto - _jugador.global_position
		if Vector2(d.x, d.z).length() < 0.15:
			break
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), 0.0))
		await get_tree().physics_frame
	_apretar(KEY_W, false)
	await _esperar(0.4)


func _mirar_a(punto: Vector3) -> void:
	var ojos: Node3D = _jugador.get_node("Ojos")
	var d := punto - ojos.global_position
	_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), ojos.rotation.x - atan2(d.y, Vector2(d.x, d.z).length())))
	await _esperar(0.2)


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_pasaron += 1
	else:
		_fallas += 1


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame


func _apretar(codigo: Key, si: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = codigo
	evento.keycode = codigo
	evento.pressed = si
	Input.parse_input_event(evento)


func _tecla(codigo: Key, segundos := 0.05) -> void:
	_apretar(codigo, true)
	await _esperar(segundos)
	_apretar(codigo, false)
	await _esperar(0.1)
