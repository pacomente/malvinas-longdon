extends Node
## Graba al soldado armado, en tres partes para poder correrlas a la vez.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_tiro.tscn -- propia|afuera|frente|fal|l1a1|l1a1_afuera
## fal y l1a1 hacen lo mismo con cada fusil, para compararlos.

var _campo: CampoDeTiro
var _t: Tirador


func _ready() -> void:
	seed(5)
	get_viewport().scaling_3d_scale = 0.5
	_campo = (load("res://escenas/campo_de_tiro.tscn") as PackedScene).instantiate()
	add_child(_campo)
	_t = _campo.get_node("Jugador")
	_t.global_position = Vector3(0, 0.12, 3.0)
	_t.reset_physics_interpolation()
	await _esperar(0.6)
	if "afuera" in OS.get_cmdline_user_args():
		await _afuera()
	elif "frente" in OS.get_cmdline_user_args():
		await _frente()
	elif "fal" in OS.get_cmdline_user_args():
		await _comparar(0)
	elif "l1a1" in OS.get_cmdline_user_args():
		await _comparar(2)
	elif "l1a1_afuera" in OS.get_cmdline_user_args():
		await _l1a1_afuera()
	else:
		await _propia()
	get_tree().quit()


func _propia() -> void:
	await _andar(["adelante"], 1.5)
	await _mirar(_blanco(1), 0.5)
	Input.action_press("apuntar")
	await _esperar(0.7)
	await _tirar()
	await _esperar(0.5)
	await _mirar(_blanco(2), 0.7)
	await _tirar()
	await _esperar(0.4)
	await _mirar(_blanco(6), 0.7)
	await _tirar()
	await _esperar(0.6)
	Input.action_release("apuntar")
	await _mirar(_blanco(4), 0.6)
	_t.arma.cambiar_modo()
	_t.cambio.emit()
	await _tirar(0.75)
	await _esperar(0.5)
	_t.recargar()
	await _esperar(3.3)
	_t.ponerse(Tirador.Postura.AGACHADO)
	await _esperar(0.5)
	Input.action_press("apuntar")
	await _mirar(_blanco(9), 0.6)
	await _tirar()
	await _esperar(0.7)
	Input.action_release("apuntar")
	_t.ponerse(Tirador.Postura.PARADO)
	_t.cambiar_a(_t.armas[1])
	await _esperar(1.0)
	await _mirar(_blanco(3), 0.6)
	Input.action_press("apuntar")
	await _esperar(0.5)
	for i in 3:
		await _tirar()
		await _esperar(0.25)
	Input.action_release("apuntar")
	_t.recargar()
	await _esperar(2.5)
	_t.cambiar_a(_t.armas[0])
	await _esperar(0.8)
	Input.action_press("correr")
	await _andar(["adelante"], 1.8)
	Input.action_release("correr")
	await _esperar(0.3)


func _comparar(cual: int) -> void:
	_t.global_position = Vector3(0, 0.12, 0.4)
	_t.reset_physics_interpolation()
	_t.cambiar_a(_t.armas[1])
	await _esperar(0.7)
	_t.cambiar_a(_t.armas[cual])
	await _esperar(1.9)
	for n: int in [1, 2]:
		await _mirar(_blanco(n), 0.5)
		await _tirar()
		await _esperar(0.4)
	Input.action_press("apuntar")
	await _mirar(_blanco(6), 0.8)
	await _esperar(0.4)
	await _tirar()
	await _esperar(0.7)
	Input.action_release("apuntar")
	_t.recargar()
	await _esperar(3.2)
	_t.arma.cartuchos = 0
	_t.recargar()
	await _esperar(3.2)
	if cual == 2:
		_t.golpear()
		await _esperar(1.0)
	Input.action_press("correr")
	await _andar(["adelante"], 1.2)
	Input.action_release("correr")
	await _esperar(0.5)


func _l1a1_afuera() -> void:
	_t.global_position = Vector3(0, 0.12, 1.2)
	_t.reset_physics_interpolation()
	_t.cambiar_a(_t.armas[2])
	_t.ver(Tirador.Vista.COSTADO)
	await _esperar(1.8)
	await _andar(["adelante"], 1.0)
	Input.action_press("apuntar")
	await _esperar(0.6)
	for i in 2:
		await _tirar()
		await _esperar(0.35)
	Input.action_release("apuntar")
	_t.recargar()
	await _esperar(2.4)
	_t.golpear()
	await _esperar(1.0)
	_t.ver(Tirador.Vista.FRENTE)
	await _esperar(1.5)


func _afuera() -> void:
	_t.ver(Tirador.Vista.ATRAS)
	await _andar(["adelante"], 1.6)
	await _andar(["derecha"], 0.8)
	Input.action_press("apuntar")
	await _mirar(_blanco(2), 0.6)
	await _tirar()
	await _esperar(0.7)
	Input.action_release("apuntar")
	_t.ver(Tirador.Vista.COSTADO)
	Input.action_press("correr")
	await _andar(["adelante"], 1.6)
	Input.action_release("correr")
	await _esperar(0.4)
	_t.arma.cambiar_modo()
	await _mirar(_blanco(7), 0.4)
	await _tirar(0.8)
	await _esperar(0.4)
	_t.recargar()
	await _esperar(3.2)
	_t.ponerse(Tirador.Postura.AGACHADO)
	await _esperar(0.6)
	Input.action_press("apuntar")
	await _esperar(0.4)
	await _tirar(0.3)
	await _esperar(0.4)
	Input.action_release("apuntar")
	await _andar(["adelante"], 1.4)
	_t.ponerse(Tirador.Postura.TIERRA)
	await _esperar(1.0)
	await _tirar(0.3)
	await _andar(["adelante"], 2.2)
	_t.ponerse(Tirador.Postura.PARADO)
	await _esperar(0.9)


func _frente() -> void:
	_t.global_position = Vector3(0, 0.12, 0.4)
	_t.reset_physics_interpolation()
	_t.ver(Tirador.Vista.FRENTE)
	await _esperar(0.6)
	_t.arma.cambiar_modo()
	await _tirar(0.5)
	await _esperar(0.5)
	_t.cambiar_a(_t.armas[1])
	await _esperar(1.1)
	Input.action_press("apuntar")
	await _esperar(0.4)
	for i in 3:
		await _tirar()
		await _esperar(0.25)
	Input.action_release("apuntar")
	_t.recargar()
	await _esperar(2.5)
	_t.cambiar_a(_t.armas[0])
	await _esperar(1.0)


func _blanco(n: int) -> Vector3:
	return (_campo.get_node("Blancos/Blanco%d" % n) as Node3D).global_position + Vector3(0, 0.95, 0)


func _tirar(segundos := 0.06) -> void:
	Input.action_press("disparar")
	await _esperar(segundos)
	Input.action_release("disparar")


func _andar(acciones: Array[String], segundos: float) -> void:
	for a in acciones:
		Input.action_press(a)
	await _esperar(segundos)
	for a in acciones:
		Input.action_release(a)


func _mirar(punto: Vector3, segundos: float) -> void:
	_t.girar_hacia(punto)
	_t._giro.set_speed_scale(0.8 / segundos)
	await _esperar(segundos + 0.05)


func _esperar(segundos: float) -> void:
	for i in ceili(segundos * 60.0):
		await get_tree().physics_frame
