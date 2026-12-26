extends Node
## Capturas del repliegue.  godot --path . res://pruebas/fotos_repliegue.tscn -- <carpeta> [nombres...]

## Metros recorridos, costado, giro e inclinación en grados respecto de la huella, y qué hacen: "suelo", "hombro" o "bomba".
const VISTAS := {
	"despierta": [0.0, 0.0, 22.0, -10.0, "suelo"], "camino": [18.0, 0.0, 0.0, -4.0, "hombro"], "piedras": [33.0, 0.0, 0.0, -3.0, "bomba"], "descanso": [80.0, 0.0, 10.0, -14.0, "suelo"],
	"camion": [86.0, 0.0, 18.0, -4.0, "hombro"], "alambrado": [118.0, 0.0, 0.0, -2.0, "hombro"], "pueblo": [147.0, 0.0, 0.0, -7.0, "hombro"], "atras": [30.0, 0.0, 180.0, 2.0, "hombro"],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var r: Repliegue = (load("res://escenas/repliegue.tscn") as PackedScene).instantiate()
	r.set_meta("quieto", true)
	add_child(r)
	(r.get_node("Pantalla") as Pantalla).sin_telon()
	for i in 10:
		await get_tree().physics_frame
	r.terminado = true
	r._jugador.camara().far = Repliegue.VISTA
	r._jugador.libre = false
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		var v: Array = VISTAS[nombre]
		r._poner_martin(v[0])
		r._jugador.rotation.y += deg_to_rad(v[2])
		r._jugador._ojos.rotation.x = deg_to_rad(v[3])
		if v[4] == "suelo":
			r._ramon.poner_en(r._jugador.global_position - r._jugador.global_basis.z * 2.0 + r._jugador.global_basis.x * -0.5, r._jugador.rotation.y + 2.4)
			r._ramon.sentarse()
		else:
			r._ramon.apoyarse_en(r._jugador)
		r._beto.poner_en(Repliegue.en_la_huella(v[0] + 5.0, 1.3), r._jugador.rotation.y + 0.3)
		r._sosa.poner_en(Repliegue.en_la_huella(v[0] + 7.5, -1.4), r._jugador.rotation.y)
		for i in 4:
			(r.get_node("Otros").get_child(i) as Caminante).poner_en(Repliegue.en_la_huella(v[0] + 24.0 + i * 6.0, 0.7 if i % 2 else -0.7))
		if v[4] == "bomba":
			r._beto.poner_en(Repliegue.en_la_huella(40.0, -4.6), 0.0)
			r._beto.quieto(true)
			r._sosa.quieto(true)
			for d: Vector2 in [Vector2(15, 5), Vector2(22, -11)]:
				Explosion.en(r, Repliegue.en_la_huella(v[0] + d.x, d.y) + Vector3(0, r._jugador.global_position.y, 0))
		for i in (14 if v[4] == "bomba" else 30):
			get_viewport().disable_3d = v[4] != "bomba" and i < 27
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		print("dibujos ", nombre)
	get_tree().quit()
