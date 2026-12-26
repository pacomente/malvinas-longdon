extends Node
## Capturas del pozo.  godot --path . res://pruebas/fotos_pozo.tscn -- <carpeta> [nombres...]

## Día, y hacia dónde mira.
const VISTAS := {"1_oficial": [1, Vector3(0.1, 0.9, 4.3)], "1_valle": [1, Vector3(0, -2, -40)], "2_lata": [2, Vector3(0, 0.0, 2.5)], "2_agua": [2, Vector3(0.1, -0.7, -0.9)], "3_ramon": [3, Vector3(1.15, 0.45, 2.5)], "3_valle": [3, Vector3(-6, 0, -40)]}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var p: Pozo = (load("res://escenas/pozo.tscn") as PackedScene).instantiate()
	p.set_meta("quieto", true)
	add_child(p)
	get_viewport().scaling_3d_scale = 0.6
	(p.get_node("Pantalla") as Pantalla).sin_telon()
	for i in 10:
		await get_tree().physics_frame
	for nombre: String in VISTAS:
		if p.dia != VISTAS[nombre][0]:
			p._preparar_dia(VISTAS[nombre][0])
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		get_viewport().disable_3d = true
		for i in 20:
			await get_tree().process_frame
		p._jugador.girar_hacia(VISTAS[nombre][1])
		for i in 20:
			await get_tree().process_frame
		get_viewport().disable_3d = false
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		print("dibujos ", nombre)
	get_tree().quit()
