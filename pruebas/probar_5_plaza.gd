extends Prueba
## Recorre la plaza con teclas simuladas, en sus dos versiones.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_5_plaza.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_abrir("res://escenas/capitulo_5_plaza.tscn")
	var plaza: Plaza = _escena.get_node("Plaza")
	await _esperar(5.5)
	_revisar("empieza en la versión de la marcha, con el objetivo", plaza.version == Plaza.Version.REPRESION and _jugador.libre and _objetivo.text.contains("Recorré la plaza"))
	_revisar("hay humo y se oye la marcha", _prendida(plaza, "Represion") and not _prendida(plaza, "Festejo"))
	await _tecla(KEY_2)
	await _esperar(2.5)
	_revisar("con 2 pasa al festejo", plaza.version == Plaza.Version.FESTEJO and _prendida(plaza, "Festejo") and not _prendida(plaza, "Represion") and _telon.color.a < 0.01)
	await _tecla(KEY_1)
	await _esperar(2.5)
	_revisar("con 1 vuelve a la marcha", plaza.version == Plaza.Version.REPRESION and _prendida(plaza, "Represion"))
	_apretar(KEY_SHIFT, true)
	for tramo: Array in [
		["de la calle a la pirámide, subiendo el cordón", Vector3(0, 0, -36), 0.0],
		["rodea la pirámide", Vector3(8.5, 0, -46), 0.0],
		["sigue hacia la Casa Rosada", Vector3(0, 0, -58), 0.0],
		["cruza Balcarce y llega a la Casa Rosada", Vector3(0, 0, -109), 0.0],
		["va hasta la calle de la derecha", Vector3(41, 0, -98), -0.15],
		["dobla frente a la calle de la derecha", Vector3(41, 0, -71), -0.15],
		["entra en la calle de la derecha", Vector3(75, 0, -71), -0.15],
		["se mete en un zaguán", Vector3(73.32, 0, -65.3), 0.0],
	]:
		await _ir(tramo[1])
		var d: Vector3 = _jugador.global_position - (tramo[1] as Vector3)
		_revisar("%s (quedó a %.1f m, altura %.2f)" % [tramo[0], Vector2(d.x, d.z).length(), _jugador.global_position.y], Vector2(d.x, d.z).length() < 0.4 and absf(_jugador.global_position.y - tramo[2]) < 0.06)
	await _poner_en(Vector3(-41, 0.1, -10))
	for punto: Vector3 in [Vector3(-41, 0, -23), Vector3(-76, 0, -23), Vector3(-76.48, 0, -17.3)]:
		await _ir(punto)
	_revisar("la calle de la izquierda también se camina y tiene zaguán (%s)" % _jugador.global_position, _jugador.global_position.distance_to(Vector3(-76.48, 0, -17.3)) < 0.4)
	for salida: Array in [["la calle izquierda", Vector3(-95, 0.1, -23), Vector3(-130, 0, -23)], ["la calle derecha", Vector3(95, 0.1, -71), Vector3(130, 0, -71)], ["la Casa Rosada", Vector3(0, 0.1, -108), Vector3(0, 0, -130)], ["el lado de la entrada", Vector3(0, 0.1, 10), Vector3(0, 0, 40)], ["el costado de la Casa Rosada", Vector3(45, 0.1, -112), Vector3(45, 0, -150)], ["los canteros", Vector3(-3, 0.1, -20), Vector3(-10, 0, -20)]]:
		await _poner_en(salida[1])
		await _ir(salida[2])
		_revisar("no se sale por %s (%s)" % [salida[0], _jugador.global_position], _jugador.global_position.distance_to(salida[2]) > 5.0 and _jugador.global_position.y > -0.3)
	_apretar(KEY_SHIFT, false)
	terminar()


func _prendida(plaza: Plaza, cual: String) -> bool:
	return (plaza.get_node(cual) as Node3D).visible and (plaza.get_node(cual + "/Aire") as AudioStreamPlayer).playing


## Como _caminar_hasta, con tiempo para tramos largos.
func _ir(punto: Vector3) -> void:
	for i in 4:
		await _caminar_hasta(punto)
		if Vector2(punto.x - _jugador.global_position.x, punto.z - _jugador.global_position.z).length() < 0.3:
			return
