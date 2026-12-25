extends Node
## Capturas del campo de tiro.  godot --path . res://pruebas/fotos_tiro.tscn -- <carpeta> [nombres...]

const VISTAS: Array[String] = ["propia", "mira", "disparo", "recarga", "pistola", "pistola_mira", "corre", "atras", "costado", "frente", "rodilla", "tierra", "frente_pistola", "recarga_afuera", "corre_afuera", "general", "blancos", "mochila", "mochila_atras", "l1a1", "l1a1_mira", "l1a1_disparo", "l1a1_recarga", "l1a1_vacia", "l1a1_sacar", "l1a1_golpe", "l1a1_corre", "l1a1_costado", "l1a1_frente", "l1a1_tierra", "l1a1_recarga_afuera", "l1a1_golpe_afuera"]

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
	# Con "l1a1_" adelante, la misma vista pero con ese fusil
	var vista := nombre.trim_prefix("l1a1").trim_prefix("_")
	if nombre.begins_with("l1a1"):
		_t.cambiar_a(_t.armas[2])
		await _pasar(0.7 + (0.3 if vista == "sacar" else 1.3))
	match vista:
		"mira": Input.action_press("apuntar")
		"disparo":
			Input.action_press("disparar")
			await _pasar(0.034)
		"recarga", "recarga_afuera", "vacia":
			_t.arma.cartuchos = 0 if vista == "vacia" else 5
			if vista == "recarga_afuera":
				_t.ver(Tirador.Vista.COSTADO)
			_t.recargar()
			await _pasar(1.1 if vista == "vacia" else 0.4)
		"golpe", "golpe_afuera":
			if vista == "golpe_afuera":
				_t.ver(Tirador.Vista.COSTADO)
			_t.golpear()
			await _pasar(0.25)
		"pistola", "pistola_mira", "frente_pistola":
			_t.cambiar_a(_t.armas[1])
			if vista == "frente_pistola":
				_t.ver(Tirador.Vista.FRENTE)
			if vista != "pistola":
				await _pasar(0.9)
				Input.action_press("apuntar")
		"corre", "corre_afuera":
			if vista == "corre_afuera":
				_t.ver(Tirador.Vista.COSTADO)
			Input.action_press("correr")
			Input.action_press("adelante")
		"mochila", "mochila_atras":
			_t.cambiar_a(_t.armas[2])
			_t._soldado.poner_mochila(true)
			_t.ver(Tirador.Vista.FRENTE if vista == "mochila" else Tirador.Vista.ATRAS)
			await _pasar(1.5)
		"atras": _t.ver(Tirador.Vista.ATRAS)
		"costado", "frente", "rodilla", "tierra":
			_t.ver(Tirador.Vista.FRENTE if vista == "frente" else Tirador.Vista.COSTADO)
			if vista == "rodilla":
				_t.ponerse(Tirador.Postura.AGACHADO)
			elif vista == "tierra":
				_t.ponerse(Tirador.Postura.TIERRA)
			if vista != "frente":
				Input.action_press("apuntar")
		"general", "blancos":
			var guion: Camera3D = _campo.get_node("CamaraGuion")
			guion.look_at_from_position(Vector3(-7.5, 3.0, 7.0) if nombre == "general" else Vector3(-1.5, 1.4, -7.0), Vector3(1.5, 0.8, -8.0) if nombre == "general" else Vector3(1, 0.9, -25))
			_t.ver(Tirador.Vista.ATRAS)
			guion.current = true
	if vista not in ["disparo", "sacar", "golpe", "golpe_afuera"]:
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
