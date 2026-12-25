extends Node
## Capturas del final.  godot --path . res://pruebas/fotos_final_pueblo.tscn -- <carpeta> [nombres...]

## Metros recorridos, costado, giro e inclinación en grados. Las que empiezan con 14 son de la mañana del 14 de junio.
const VISTAS := {
	"calle": [18.0, 0.8, 0.0, -3.0], "sentados": [31.0, 0.8, -50.0, -10.0], "sanidad": [80.5, 0.6, -30.0, -6.0], "atras": [60.0, 0.6, 170.0, 2.0],
	"14_fila": [131.0, 2.5, 0.0, -3.0], "14_pila": [146.6, 1.6, -28.0, -20.0], "14_oficial": [157.0, 0.4, 8.0, -1.0], "14_beto": [126.0, 2.6, 48.0, -4.0], "14_bahia": [156.0, 0.6, -50.0, 0.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(3)
	var f: FinalPueblo = (load("res://escenas/final_pueblo.tscn") as PackedScene).instantiate()
	f.set_meta("quieto", true)
	add_child(f)
	(f.get_node("Pantalla") as Pantalla).sin_telon()
	for i in 6:
		await get_tree().physics_frame
	f._jugador.libre = false
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		if nombre.begins_with("14") and not f.es_catorce:
			f._el_catorce()
		var v: Array = VISTAS[nombre]
		f._poner_martin(v[0], v[1])
		f._jugador.rotation.y = deg_to_rad(v[2])
		f._jugador._ojos.rotation.x = deg_to_rad(v[3])
		if not f.es_catorce:
			f._beto.poner_en(Columna.en_la_calle(v[0] + 5.0, 2.4))
			f._sosa.poner_en(Columna.en_la_calle(v[0] + 7.0, 0.4))
			if nombre == "sanidad":
				f._ramon.poner_en(Columna.en_la_calle(FinalPueblo.SANIDAD.x, FinalPueblo.SANIDAD.y), deg_to_rad(90.0))
				f._ramon.sentarse()
			else:
				f._ramon.apoyarse_en(f._jugador)
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		print("dibujos ", nombre)
	get_tree().quit()
