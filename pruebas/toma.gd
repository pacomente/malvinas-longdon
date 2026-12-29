class_name Toma
## Filma una toma para el tráiler: cuadros sueltos, sin nada escrito en la pantalla y con la cámara moviéndose despacio.

const CUADROS := 24.0


## Guarda los cuadros en <carpeta>/<nombre>/0000.jpg. mueve: metros por segundo en los ejes de la cámara; gira: grados por segundo (arriba, costado).
## Si no recibe cámara, usa una copia de la que está mirando.
static func filmar(nodo: Node, carpeta: String, nombre: String, segundos: float, mueve := Vector3.ZERO, gira := Vector2.ZERO, propia := false) -> void:
	var arbol := nodo.get_tree()
	limpiar(arbol)
	var pantalla := nodo.get_viewport()
	var camara := pantalla.get_camera_3d()
	if not propia:
		var otra := camara.duplicate(0) as Camera3D
		for hijo in otra.get_children():
			hijo.free()
		nodo.add_child(otra)
		otra.global_transform = camara.global_transform
		otra.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		otra.make_current()
		camara = otra
	pantalla.disable_3d = false
	DirAccess.make_dir_recursive_absolute(carpeta.path_join(nombre))
	for i in 3:
		await RenderingServer.frame_post_draw
	# Con PRUEBA dibuja un cuadro de cada segundo, para ver el encuadre antes de filmar
	var prueba := OS.has_environment("PRUEBA")
	for i in int(segundos * CUADROS):
		pantalla.disable_3d = prueba and i % 24 not in [10, 11, 12]
		await RenderingServer.frame_post_draw
		if not prueba or i % 24 == 12:
			pantalla.get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [carpeta, nombre, i], 0.95)
		if not propia:
			camara.global_position += camara.global_basis * mueve / CUADROS
			camara.rotation_degrees += Vector3(gira.x, gira.y, 0) / CUADROS
	pantalla.disable_3d = true
	print("toma ", nombre)
	if not propia:
		camara.queue_free()


static func limpiar(arbol: SceneTree) -> void:
	for capa: CanvasLayer in arbol.root.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	for cartel: Label3D in arbol.root.find_children("*", "Label3D", true, false):
		cartel.transparency = 1.0
