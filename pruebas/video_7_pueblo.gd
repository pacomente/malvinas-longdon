extends Node
## Martín cruza el pueblo, para filmarlo. Cada tramo arranca en unos metros y dura unos segundos.
## godot --path . --write-movie x.avi --fixed-fps 30 res://pruebas/video_7_pueblo.tscn -- <metros> <segundos> <segundo del audio>


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	get_viewport().scaling_3d_scale = 0.67
	var desde := float(args[0])
	var pueblo: Capitulo7Pueblo = (load("res://escenas/capitulo_7_pueblo.tscn") as PackedScene).instantiate()
	add_child(pueblo)
	var fila := pueblo._columna
	var jugador := pueblo._jugador
	if desde > fila.arranque + 1.0:
		(pueblo.get_node("Pantalla") as Pantalla).sin_telon()
		pueblo.get_node("Pantalla").hide()
		jugador.global_position = Columna.en_la_calle(desde, 2.6)
		jugador.reset_physics_interpolation()
		fila._avance = desde
		fila.rapidez = Columna.RAPIDEZ
		fila.marchando = true
		for s in fila.gente:
			s.recorrido = desde + s.adelante
			fila._ubicar(s)
			s.reset_physics_interpolation()
	pueblo._audio.seek(float(args[2]))
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	var reloj := 0.0
	while reloj < float(args[1]):
		await get_tree().process_frame
		var d := get_process_delta_time()
		reloj += d
		jugador.mirar(Vector2(cos(reloj * 0.55) * 0.55 * 0.32 * d, cos(reloj * 0.8) * 0.02 * d) * -1.0)
		var x := jugador.global_position.x
		Input.action_press("derecha" if x < 2.3 else "izquierda", 0.25) if absf(x - 2.4) > 0.4 else (func() -> void:
			Input.action_release("derecha")
			Input.action_release("izquierda")).call()
	get_tree().quit()
