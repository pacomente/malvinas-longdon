extends Node
## Recorre la trinchera de "Los que quedan" sacando fotos.  godot --path . res://pruebas/fotos_trinchera.tscn -- <carpeta> <dia|noche> [vistas]
## "dia" es para revisar el modelo con luz pareja; "noche", como se juega, con una bengala prendida.

## Desde dónde (la altura es sobre el piso), hacia dónde y el campo de visión.
const VISTAS := {
	"pozo": [Vector3(0, 1.5, 0.35), Vector3(-0.6, 0.6, -6), 70.0], "izquierda": [Vector3(0.2, 1.5, 0.1), Vector3(-5, 0.3, -1.2), 70.0], "derecha": [Vector3(-0.2, 1.5, 0.1), Vector3(5, 0.3, -0.9), 70.0],
	"beto": [Vector3(-9.7, 1.5, -2.3), Vector3(-12.3, 0.7, -2.7), 65.0], "sosa": [Vector3(-3.9, 1.5, -1.9), Vector3(-6.4, 0.7, -3.4), 65.0], "ramon": [Vector3(6.2, 1.5, -2.5), Vector3(8.6, 0.6, -3.8), 65.0],
	"aire": [Vector3(6, 7.5, 9.5), Vector3(-2.5, 0, -2), 60.0], "aire2": [Vector3(-15, 5.5, 7.5), Vector3(-4, 0, -1), 60.0], "abajo": [Vector3(4, 1.4, -13), Vector3(-1, 1.0, 0), 60.0], "refugio": [Vector3(-3.3, 1.5, 0.4), Vector3(-5.3, 0.9, 5), 65.0],
	"atras": [Vector3(1.5, 1.7, 7.5), Vector3(-1, 0.6, -4), 65.0], "crestas": [Vector3(3, 1.6, 2.5), Vector3(20, 3, -8), 65.0], "crestas2": [Vector3(-2, 1.6, -5.5), Vector3(-20, 1.5, -14), 65.0], "pared": [Vector3(-2.2, 1.0, -0.2), Vector3(-3.4, 0.35, -0.75), 60.0], "alambre": [Vector3(0, 1.5, -18.5), Vector3(-3, 0.6, -25), 60.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(5)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().disable_3d = true
	var m: Longdon = (load("res://escenas/el_ataque.tscn") as PackedScene).instantiate()
	m.set_meta("quieto", true)
	add_child(m)
	(m.get_node("Pantalla") as Pantalla).sin_telon()
	(m.get_node("Tablero") as CanvasLayer).hide()
	await m._ataque.reconocer()
	m._martin._soldado.solo_sombra(true)
	m._martin._manos.hide()
	for i in 30:
		await get_tree().process_frame
	if args[1] == "dia":
		var aire := (m.get_node("Ambiente") as WorldEnvironment).environment
		aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		aire.ambient_light_color = Color(0.75, 0.8, 0.88)
		aire.ambient_light_energy = 3.2
		aire.volumetric_fog_enabled = false
		aire.fog_enabled = false
		var luna := m.get_node("Luna") as DirectionalLight3D
		luna.light_energy = 6.0
		luna.light_color = Color(1, 0.97, 0.9)
		luna.rotation = Vector3(-0.8, -0.5, 0)
	else:
		var b := Bengala.lanzar(m, Vector3(-14, -7, -112))
		b._prender()
		b._tiempo = 8.0
	var ojo := Camera3D.new()
	ojo.near = 0.05
	ojo.far = 900.0
	add_child(ojo)
	ojo.make_current()
	for cual: String in args.slice(2) if args.size() > 2 else VISTAS.keys():
		var v: Array = VISTAS[cual]
		ojo.fov = v[2]
		var desde: Vector3 = m._en_el_suelo(v[0]) + Vector3.UP * v[0].y
		var hasta: Vector3 = m._en_el_suelo(v[1]) + Vector3.UP * v[1].y
		ojo.look_at_from_position(desde, hasta)
		get_viewport().disable_3d = false
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args[0], cual], 0.93)
		get_viewport().disable_3d = true
		print("foto ", cual, ", triángulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	OS.kill(OS.get_process_id())
