extends Node
## Graba la noche en la cuadra, en dos partes para poder correrlas a la vez.
## godot --path . --fixed-fps 24 --write-movie salida.avi res://pruebas/video_4_noche.tscn -- carta|foto

var _noche: Capitulo4Noche


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.6
	_noche = (load("res://escenas/capitulo_4_noche.tscn") as PackedScene).instantiate()
	add_child(_noche)
	var foto := "foto" in OS.get_cmdline_user_args()
	while _noche.paso == Capitulo4Noche.Paso.ENTRAR:
		if foto:
			_noche._pantalla.sin_telon()
			_noche._pantalla.mostrar_titulo("")
		await get_tree().process_frame
	if foto:
		await _foto()
	else:
		await _carta()
	get_tree().quit()


func _carta() -> void:
	await _esperar(1.0)
	await _ir_a(Vector3(-1.05, 0, -7.75))
	_noche._jugador.girar_hacia(_noche._ramon.global_position + Vector3(0, 1.1, -0.3))
	await _esperar(1.6)
	_noche._agarrar.usar()
	while _noche.paso != Capitulo4Noche.Paso.VOLVER:
		await get_tree().process_frame
	await _esperar(1.0)


## Contesta "Se la llevaron" y sigue hasta que baja el telón.
func _foto() -> void:
	_noche._agarrar.habilitado = false
	_noche._ver_en_ramon("Carta", false)
	_noche._ver_en_ramon("CartaDoblada", true)
	_noche._ramon.animar("Guarda")
	_noche._pantalla.mostrar_objetivo(Capitulo4Noche.OBJETIVO_CAMA)
	_noche.paso = Capitulo4Noche.Paso.VOLVER
	_noche._cama.habilitado = true
	await _ir_a(Vector3(1.05, 0, -7.5))
	_noche._cama.usar()
	while not (_noche.get_node("Pantalla/Opciones") as Control).visible:
		await get_tree().process_frame
	await _esperar(2.0)
	_noche._dialogo.elegir(1)
	while _noche.paso != Capitulo4Noche.Paso.FIN:
		await get_tree().process_frame
	await _esperar(6.0)


func _ir_a(punto: Vector3) -> void:
	var d := punto - _noche._jugador.global_position
	_noche._jugador.girar_hacia(punto + Vector3(0, 1.35, 0) + d.normalized() * 1.5)
	await _esperar(0.8)
	Input.action_press("adelante")
	while (punto - _noche._jugador.global_position).slide(Vector3.UP).dot(d) > 0.05:
		await get_tree().process_frame
	Input.action_release("adelante")


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
