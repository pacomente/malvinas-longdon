extends Node3D
## Cabezas de los soldados de frente, a tres cuartos, de costado y de atrás, sin perspectiva: para ver cómo apoya el casco.
## godot --path . --resolution 480x480 --fixed-fps 30 res://pruebas/fotos_cascos.tscn -- <salida.jpg> [modelo ...]
## Sin modelos, muestra a los cuatro de "Los que quedan".

const LADO := 360
const VISTAS: Array[float] = [0.0, 0.7, 1.571, 3.6]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, 30, 0)
	add_child(sol)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color(0.35, 0.40, 0.45)
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.environment.ambient_light_color = Color.WHITE
	mundo.environment.ambient_light_energy = 0.7
	add_child(mundo)
	var gente: Array[Node3D] = []
	if args.size() > 1:
		for cual in args.slice(1):
			gente.append((load("res://assets/modelos/%s.glb" % cual) as PackedScene).instantiate())
	else:
		for datos: Array in LosQueQuedan.GENTE:
			var i := Interprete.new()
			i.nombre = datos[0]
			i.formas = load("res://assets/modelos/%s.glb" % datos[1])
			i.piel = load("res://assets/modelos/%s.glb" % datos[2])
			gente.append(i)
	for k in gente.size():
		add_child(gente[k])
		gente[k].position.x = k * 3.0
	for i in 40:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 0.40
	camara.near = 0.01
	add_child(camara)
	camara.make_current()
	var hoja := Image.create(LADO * gente.size(), LADO * VISTAS.size(), false, Image.FORMAT_RGB8)
	for k in gente.size():
		var e: Skeleton3D = gente[k].find_children("*", "Skeleton3D", true, false)[0]
		var h := e.find_bone("head")
		# Con la cabeza derecha: la cámara gira con ella
		var cabeza: Transform3D = gente[k].cuerpo.hueso("head") if gente[k] is Interprete else e.global_transform * e.get_bone_global_pose(h)
		cabeza *= Transform3D(e.get_bone_global_rest(h).basis.inverse(), Vector3.ZERO)
		for v in VISTAS.size():
			camara.global_transform = cabeza * Transform3D(Basis(Vector3.UP, VISTAS[v]), Vector3(0, 0.10, 0.02) + Basis(Vector3.UP, VISTAS[v]) * Vector3(0, 0, 0.7))
			for q in 2:
				await RenderingServer.frame_post_draw
			var foto := get_viewport().get_texture().get_image()
			foto.convert(Image.FORMAT_RGB8)
			foto.resize(LADO, LADO)
			hoja.blit_rect(foto, Rect2i(0, 0, LADO, LADO), Vector2i(k * LADO, v * LADO))
	hoja.save_jpg(args[0], 0.92)
	OS.kill(OS.get_process_id())
