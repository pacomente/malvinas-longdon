extends Node
## Capturas de la cuadra de noche.  godot --path . res://pruebas/fotos_4_noche.tscn -- <carpeta> [nombres...]

const VISTAS: Array[String] = ["llegada", "cuadra", "ofrece", "carta", "otra_vez", "guarda", "foto", "beto", "opciones", "dormido", "acostado"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _sacar(nombre, args[0])
	get_tree().quit()


func _sacar(nombre: String, carpeta: String) -> void:
	var escena: Capitulo4Noche = (load("res://escenas/capitulo_4_noche.tscn") as PackedScene).instantiate()
	add_child(escena)
	var pantalla: Pantalla = escena.get_node("Pantalla")
	var guion: Camera3D = escena.get_node("CamaraGuion")
	var mano: EnLaMano = escena._en_la_mano
	await get_tree().process_frame
	match nombre:
		"cuadra": guion.look_at_from_position(Vector3(0.2, 1.7, -1.0), Vector3(-0.2, 1.3, -9.0))
		"dormido": guion.look_at_from_position(Vector3(1.2, 1.35, -4.4), Vector3(3.2, 0.7, -5.3))
		"ofrece":
			escena._ramon.animar("Ofrece")
			escena._ramon.seguir_con_la_mirada(guion)
			guion.global_transform = (escena.get_node("Marcas/JuntoARamon") as Marker3D).global_transform
		"carta", "otra_vez", "guarda":
			_poner(escena, "FrenteARamon")
			escena._ver_en_ramon("Carta", false)
			escena._ramon.animar("Guarda" if nombre == "guarda" else "Escucha")
			if nombre == "guarda":
				escena._ver_en_ramon("CartaDoblada", true)
			else:
				mano.levantar(load("res://assets/texturas/carta_ramon.jpg"), EnLaMano.HOJA, 0.05)
				if nombre == "otra_vez":
					mano.mover_a(mano.baja, 0.05)
		"foto", "beto", "opciones":
			_poner(escena, "EnSuCama")
			mano.levantar(load("res://assets/texturas/foto_laura.jpg"), Capitulo4Noche.FOTO, 0.05)
			if nombre != "foto":
				mano.mover_a(Capitulo4Noche.FOTO_A_UN_COSTADO, 0.05)
				escena._beto.animar("Asomado")
				escena._beto.sonreir(1.0, 0.05)
				escena._beto.seguir_con_la_mirada(escena._jugador.camara())
				escena._dialogo.empezar("beto_2" if nombre == "beto" else "laura_1")
				escena._jugador.girar_hacia(escena._cara_de_beto.global_position)
		"acostado": guion.global_transform = (escena.get_node("Marcas/Acostado") as Marker3D).global_transform
	if nombre in ["cuadra", "dormido", "ofrece", "acostado"]:
		guion.make_current()
	for i in 26:
		pantalla.sin_telon()
		pantalla.mostrar_titulo("") if i == 0 else null
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	print("dibujos %s: %d, triángulos %d" % [nombre, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	escena.free()


func _poner(escena: Capitulo4Noche, marca: String) -> void:
	var lugar: Marker3D = escena.get_node("Marcas/" + marca)
	escena._jugador.set_physics_process(false)
	escena._jugador.altura_ojos = lugar.global_position.y
	escena._jugador.global_position = lugar.global_position * Vector3(1, 0, 1)
	escena._jugador.orientar(lugar.global_basis)
	escena._jugador.reset_physics_interpolation()
