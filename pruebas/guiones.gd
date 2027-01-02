extends Node
## Vuela sin dibujar y mide cuánto tarda el código de cada cosa, apagándola de a una.
## godot --headless --path . --fixed-fps 60 res://pruebas/guiones.tscn -- <paso> <segundos>

var c: ElCieloEnGuerra
var _bot := JugarCielo.new()


func _medir() -> float:
	var t := Time.get_ticks_usec()
	for i in 40:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 40000.0


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	c = (load("res://escenas/el_cielo_en_guerra.tscn") as PackedScene).instantiate()
	c.set_meta("quieto", true)
	c.set_meta("paso", int(args[0]))
	add_child(c)
	_bot.c = c
	add_child(_bot)
	for i in 600 if OS.has_environment("ERRORES") else 0:
		push_error("prueba %d" % (i % 3))
	for i in 8:
		await get_tree().process_frame
	c._subir()
	c._el_vuelo_bajo()
	for i in int(float(args[1]) * 60.0):
		await get_tree().process_frame
	var todos := {}
	for n in c.find_children("*", "", true, false) + [c]:
		if (n.is_processing() or n.is_physics_processing()) and n.get_script():
			var s := (n.get_script() as Script).resource_path.get_file()
			if not todos.has(s):
				todos[s] = []
			todos[s].append(n)
	print("TODO %.2f ms por cuadro" % await _medir())
	for s: String in todos:
		for n: Node in todos[s]:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		var sin_eso := await _medir()
		for n: Node in todos[s]:
			if is_instance_valid(n):
				n.process_mode = Node.PROCESS_MODE_INHERIT
		print("sin %-26s x%-3d %.2f ms (todo: %.2f)" % [s, todos[s].size(), sin_eso, await _medir()])
	OS.kill(OS.get_process_id())
