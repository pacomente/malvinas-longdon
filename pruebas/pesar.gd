extends Node
## Cuánto tarda cada cosa de la bahía en dibujarse: se esconde de a una.
func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.5
	var b := BahiaSanCarlos.new()
	add_child(b)
	await b.armar_bahia()
	await b.poner_flota()
	var cam := Camera3D.new()
	cam.far = 30000
	b.add_child(cam)
	cam.make_current()
	b.llevar(Vector3(700, 40, 300))
	b.rumbo = -PI / 2
	cam.rotation.y = -PI / 2
	for i in 4:
		await RenderingServer.frame_post_draw
	var grupos := {"todo": [], "van": b._van.map(func(d): return d.n), "naves": b.naves + [b.antelope]}
	for c in b.get_children():
		if c is Node3D and c not in grupos.van and c not in grupos.naves:
			var k := c.name.rstrip("0123456789") + " " + c.get_class()
			if c.get_script(): k = c.get_script().get_global_name()
			grupos.get_or_add(k, []).append(c)
	for g in grupos:
		if g is String and ("Camera" in g): continue
		for n in grupos[g]: n.visible = false
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_msec()
		for i in 2: await RenderingServer.frame_post_draw
		print("sin %s (%d): %d ms, %d llamadas, %.2f M" % [g, grupos[g].size(), (Time.get_ticks_msec() - t) / 2, RenderingServer.get_rendering_info(1), RenderingServer.get_rendering_info(0)])
		for n in grupos[g]: n.visible = true
	OS.kill(OS.get_process_id())
