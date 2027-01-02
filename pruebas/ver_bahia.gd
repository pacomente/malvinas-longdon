extends Node3D
## Fotos sueltas de la bahía de la escena 4: godot --path . res://pruebas/ver_bahia.tscn -- <carpeta> [tomas]
## Cada toma: nombre, dónde está parada (en la bahía), hacia dónde mira y el campo.
const P := BahiaSanCarlos.PLAYA
const TOMAS := [["alto", Vector3(700, 330, 800), Vector3(3600, 0, 0), 50.0], ["entrada", Vector3(900, 40, 200), Vector3(3000, 10, 0), 50.0], ["antelope", Vector3(2240, 12, 240), Vector3(2350, 10, 60), 50.0], ["blanco", Vector3(2950, 9, -130), Vector3(3250, 16, -330), 46.0],
	["asalto", Vector3(2820, 14, 390), Vector3(3020, 8, 560), 42.0], ["logistico", Vector3(3480, 14, 450), Vector3(3620, 8, 330), 46.0], ["playa", P + Vector3(-34, 5, 2), P + Vector3(20, 3, 50), 55.0], ["playa_mar", P + Vector3(6, 9, 62), P + Vector3(300, 0, -900), 50.0],
	["canal", Vector3(8300, 60, 200), Vector3(9300, 20, -3000), 60.0], ["noche", P + Vector3(0, 8, 30), Vector3(2350, 20, 60), 40.0]]


func _ready() -> void:
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.7
	var v := BahiaSanCarlos.new()
	var a := WorldEnvironment.new()
	add_child(v)
	a.environment = v.aire
	add_child(a)
	var c := Camera3D.new()
	c.far = 30000.0
	add_child(c)
	v.mostrar_aviones(false)
	v.rapidez = 0.0
	var quiere := Array(OS.get_cmdline_user_args().slice(1))
	var sueltas: Array = quiere.filter(func(x: String) -> bool: return x in ["lancha", "heli", "hermes", "hermes_cubierta", "gente"])
	if sueltas.is_empty() or sueltas.size() < quiere.size():
		await v.armar_bahia()
		await v.poner_flota(true)
		await v.poblar_playa()
	for t: Array in TOMAS:
		if not quiere.is_empty() and t[0] not in quiere:
			continue
		v.llevar(t[1])
		v.noche = 1.0 if t[0] == "noche" else 0.0
		c.fov = t[3]
		c.look_at_from_position(Vector3.ZERO, (t[2] as Vector3) - (t[1] as Vector3))
		await _foto(t[0])
	v._mar.set_shader_parameter("alto", 0.3)
	for cual: String in sueltas:
		v.quitar_flota()
		var n: Node3D
		match cual:
			"lancha": n = Flota.lancha(v)
			"heli": n = Flota.helicoptero(true)
			"gente": n = Flota.parados([Transform3D(Basis.IDENTITY, Vector3(-1, 0, 0)), Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))] as Array[Transform3D], "Quieto", 0.4, v)
		v.llevar(Vector3(0, 0.0 if cual.begins_with("hermes") else 1.0 if cual == "gente" else 0.0 if cual == "lancha" else 30.0, 0))
		c.fov = 42.0
		if n:
			add_child(n)
			var lejos: float = {"lancha": 15.0, "heli": 21.0, "gente": 4.5}[cual]
			c.look_at_from_position(Vector3(-0.7, 0.42 if cual != "gente" else 0.3, -0.75) * lejos, Vector3(0, 1.0, 0))
		else:
			v.poner_hermes()
			v.rapidez = 9.0
			c.look_at_from_position(Vector3(-120, 14, -190) if cual == "hermes" else Vector3(-9, 22, 60), Vector3(0, 14, -20) if cual == "hermes" else Vector3(3, 18, -60))
		await _foto(cual)
		if n:
			n.queue_free()
	OS.kill(OS.get_process_id())


func _foto(nombre: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print(nombre)
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], nombre], 0.92)
