extends Node
## Las manos de uno de los cuatro, de cerca y en cada postura: una fila de cuadros por postura.
## godot --path . --fixed-fps 24 res://pruebas/fotos_manos.tscn -- <carpeta> <quién> <postura>...


func _ready() -> void:
	seed(3)
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	get_viewport().scaling_3d_scale = 0.75
	var n := (load("res://escenas/los_que_quedan.tscn") as PackedScene).instantiate() as LosQueQuedan
	n.set_meta("quieto", true)
	add_child(n)
	for i in 10:
		await get_tree().process_frame
	(n.get_node("Pantalla/Telon") as CanvasItem).hide()
	var luz := OmniLight3D.new()
	luz.light_energy = 1.2
	luz.omni_range = 5.0
	n.add_child(luz)
	var quien := n._gente[args[1]]
	for cual in args.slice(2):
		var c := quien.cuerpo
		if cual == "habla":
			c.manos("rodillas", 0.0)
			c.mano("r", "abierta", 0.0)
			quien.cara.gritar("Se habrá ido a dormir. Qué envidia, che, qué envidia.", 9.0)
		elif cual.begins_with("cierra"):
			c.manos("abierta", 0.0)
			for l: String in ["l", "r"]:
				c._manos[l].ahora[4] = float(cual.trim_prefix("cierra")) / 10.0
		else:
			c.manos(cual, 0.0)
		c.manias = false
		for i in 14:
			await get_tree().process_frame
		var medio := (c.muneca("l").origin + c.muneca("r").origin) * 0.5
		var frente := quien.global_basis.z
		var desde := medio + frente * 0.62 + quien.global_basis.x * 0.16 + Vector3.UP * 0.20
		luz.global_position = desde + Vector3.UP * 0.5
		n._cine.plano(desde, medio, 38.0, medio, 9.0)
		for foto in 3:
			for i in 22:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for i in 3:
				await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [args[0], cual, foto], 0.92)
	OS.kill(OS.get_process_id())
