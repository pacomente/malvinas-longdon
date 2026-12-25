extends Node
## Capturas del pueblo.  godot --path . res://pruebas/fotos_7_pueblo.tscn -- <carpeta> [nombres...]

## Metros recorridos, a la derecha del medio, altura del ojo, giro e inclinación en grados.
const VISTAS := {
	"arranque": [-14.0, 0.6, 1.6, -9.0, 0.0], "edificio": [6.0, 0.8, 1.6, -4.0, 0.0], "paredon": [22.0, 1.5, 1.6, 24.0, -2.0], "casas": [34.0, 0.9, 1.6, -13.0, 1.0], "chalet": [70.0, 0.2, 1.6, -14.0, 0.0],
	"buzon": [26.0, 1.2, 1.6, -20.0, 0.0], "muelle": [138.0, 0.6, 1.6, 6.0, -1.0], "fin": [168.0, 0.6, 1.6, 6.0, 0.0],
	"bajada": [93.0, 0.6, 1.6, 6.0, -1.0], "bahia": [116.0, 0.4, 1.6, -24.0, -1.0], "bajo": [150.0, 0.3, 1.6, -12.0, 0.0], "ramon": [40.0, 2.5, 1.6, -4.0, -4.0], "martin": [40.0, 2.7, 1.58, 0.0, -2.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var escena: Capitulo7Pueblo = (load("res://escenas/capitulo_7_pueblo.tscn") as PackedScene).instantiate()
	add_child(escena)
	(escena.get_node("Pantalla") as Pantalla).sin_telon()
	escena.get_node("Pantalla").hide()
	var camara: Camera3D = escena.get_node("CamaraGuion")
	camara.current = true
	var columna: Columna = escena.get_node("Columna")
	columna.jugador = Jugador.new()
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		var v: Array = VISTAS[nombre]
		var va: float = v[0] + (3.0 if nombre != "ramon" else 1.0)
		if nombre == "martin":
			va = v[0]
		columna._avance = va
		for s in columna.gente:
			s.recorrido = va + s.adelante
			s.animador.play(s.anda)
			s.animador.seek(fposmod(s.vaiven, 1.06), true)
		columna.set_physics_process(false)
		for s in columna.gente:
			columna._ubicar(s)
			s.reset_physics_interpolation()
		camara.global_position = Vector3(v[1], Columna.alto(v[0]) + v[2], -v[0])
		camara.rotation_degrees = Vector3(v[4], v[3], 0)
		for i in 8:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		print("dibujos ", nombre)
	get_tree().quit()
