extends Node
## Capturas del campo de tiro.  godot --path . res://pruebas/fotos_tiro.tscn -- <carpeta> [nombres...]

const VISTAS: Array[String] = ["propia", "mira", "disparo", "recarga", "pistola", "pistola_mira", "corre", "atras", "costado", "frente", "rodilla", "tierra", "frente_pistola", "recarga_afuera", "corre_afuera", "general", "blancos"]

var _campo: CampoDeTiro
var _t: Tirador


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	_campo = (load("res://escenas/campo_de_tiro.tscn") as PackedScene).instantiate()
	add_child(_campo)
	_t = _campo.get_node("Jugador")
	seed(3)
	await _pasar(0.3)
	match nombre:
		"mira": Input.action_press("apuntar")
		"disparo":
			Input.action_press("disparar")
			await _pasar(0.034)
		"recarga", "recarga_afuera":
			_t.arma.cartuchos = 5
			if nombre == "recarga_afuera":
				_t.ver(Tirador.Vista.COSTADO)
			_t.recargar()
			await _pasar(0.5)
		"pistola", "pistola_mira", "frente_pistola":
			_t.cambiar_a(_t.armas[1])
			if nombre == "frente_pistola":
				_t.ver(Tirador.Vista.FRENTE)
			if nombre != "pistola":
				await _pasar(0.9)
				Input.action_press("apuntar")
		"corre", "corre_afuera":
			if nombre == "corre_afuera":
				_t.ver(Tirador.Vista.COSTADO)
			Input.action_press("correr")
			Input.action_press("adelante")
		"atras": _t.ver(Tirador.Vista.ATRAS)
		"costado", "frente", "rodilla", "tierra":
			_t.ver(Tirador.Vista.FRENTE if nombre == "frente" else Tirador.Vista.COSTADO)
			if nombre == "rodilla":
				_t.ponerse(Tirador.Postura.AGACHADO)
			elif nombre == "tierra":
				_t.ponerse(Tirador.Postura.TIERRA)
			if nombre != "frente":
				Input.action_press("apuntar")
		"general", "blancos":
			var guion: Camera3D = _campo.get_node("CamaraGuion")
			guion.look_at_from_position(Vector3(-7.5, 3.0, 7.0) if nombre == "general" else Vector3(-1.5, 1.4, -7.0), Vector3(1.5, 0.8, -8.0) if nombre == "general" else Vector3(1, 0.9, -25))
			_t.ver(Tirador.Vista.ATRAS)
			guion.current = true
	if nombre != "disparo":
		await _pasar(0.9)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/tiro_%s.jpg" % [carpeta, nombre], 0.9)
	for accion: String in ["apuntar", "disparar", "correr", "adelante"]:
		Input.action_release(accion)
	_campo.free()


func _pasar(segundos: float) -> void:
	while segundos > 0.0:
		await get_tree().process_frame
		segundos -= get_process_delta_time()
