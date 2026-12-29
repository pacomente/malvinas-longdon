extends Node
## Filma "El ataque" jugado por JugarAtaque: guarda los cuadros entre dos momentos.
## godot --path . --fixed-fps 24 res://pruebas/video_ataque.tscn -- <carpeta> <desde-hasta,desde-hasta...> [cada cuántos segundos un cuadro]
## Con --write-movie dibuja en 1920x1080 diga lo que diga --resolution: conviene ESCALA=0.4.
## Con --write-movie <archivo.avi> no guarda cuadros: todo va a ese video, con el sonido, y fuera de los tramos queda negro.
## En vez de tramos se le puede pedir "principio", "resto" o "final" (lo último de "resto"): filma las partes que cuentan la escena, caigan cuando caigan, y anota cuándo empezó cada una.
## "llegada" y "corrida" muestran el lugar: cada uno a su puesto y la orden de tirar, y Martín que cruza toda la trinchera hasta lo de Ramón.
## "suben" muestra a los que atacan: desde un poco antes de la orden, y "todos", la oleada grande del final.
## Mientras no filma no dibuja el mundo, solo los carteles. Con el dibujo apagado del todo, en el combate cada cuadro tarda más de un segundo. PREVIOS: cuadros que dibuja antes de cada uno, para el humo.

## Con menos cuadros por segundo (CUADROS=16, y el mismo --fixed-fps) termina antes.
var CUADROS := int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 24
## Qué línea prende la cámara, y cuántos segundos la deja prendida.
const PARTES := {"Quietos": 8.0, "¡Ahora! ¡Fuego!": 9.0, "¡Pensé que no llegabas!": 3.8, "Ramón. Soy yo.": 13.5}

var _a: ElAtaque
var _va := 0.0
var _hechas := {}
var _filma_hasta := 0.0
var _filmando := false
var _fin := -1.0


func _ready() -> void:
	seed(int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 5)
	var args := OS.get_cmdline_user_args()
	var tramos: Array[Vector2] = []
	var sola := args[1] in ["principio", "resto", "final", "llegada", "corrida", "suben", "todos"]
	for t in ("0-%d" % (52 if args[1] == "principio" else 300) if sola else args[1]).split(","):
		tramos.append(Vector2(float(t.get_slice("-", 0)), float(t.get_slice("-", 1))))
	var hasta := tramos[-1].y
	var cada := float(args[2]) if args.size() > 2 else 0.0
	var previos := int(OS.get_environment("PREVIOS")) if OS.has_environment("PREVIOS") else 3
	var pelicula := Engine.get_write_movie_path() != ""
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.8
	_a = (load("res://escenas/el_ataque.tscn") as PackedScene).instantiate()
	add_child(_a)
	var bot := JugarAtaque.new()
	add_child(bot)
	bot.empezar(_a)
	_a._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		print("%.1f %s: %s" % [_va, quien, texto])
		for clave: String in PARTES:
			if texto.begins_with(clave) and not _hechas.has(clave):
				_hechas[clave] = true
				_filma_hasta = maxf(_filma_hasta, _va + PARTES[clave]))
	var va := -1
	for i in int(hasta * CUADROS):
		var t := i / float(CUADROS)
		_va = t
		if _a.momento != va:
			va = _a.momento
			print("%.1f momento %d" % [t, va])
		var filma := tramos.any(func(v: Vector2) -> bool: return t >= v.x and t < v.y)
		var dibuja := tramos.any(func(v: Vector2) -> bool: return t >= v.x - previos / float(CUADROS) and t < v.y)
		if sola:
			if args[1] == "principio":
				filma = (t > 6.2 and t < 14.6) or t < _filma_hasta
			elif args[1] == "llegada":
				if _a.momento == ElAtaque.Momento.ENCIMA and not _hechas.has("orden"):
					_hechas["orden"] = true
					_filma_hasta = t + 4.5
					_fin = t + 4.7
				filma = (t > 2.0 and t < 7.2) or (_hechas.has("orden") and t < _filma_hasta)
			elif args[1] == "suben":
				if _a._descubiertos and not _hechas.has("orden"):
					_hechas["orden"] = true
					_filma_hasta = t + 11.0
					_fin = t + 11.2
				filma = _hechas.has("orden") and t < _filma_hasta
			elif args[1] == "todos":
				if _a.momento == ElAtaque.Momento.ADENTRO and not _hechas.has("todos"):
					_hechas["todos"] = true
					_filma_hasta = t + 14.0
					_fin = t + 14.2
				filma = _hechas.has("todos") and t > _filma_hasta - 9.0 and t < _filma_hasta
			elif args[1] == "corrida":
				if _a.momento == ElAtaque.Momento.RAMON and not _hechas.has("corre"):
					_hechas["corre"] = true
					_filma_hasta = t + 10.0
					_fin = t + 10.2
				filma = _hechas.has("corre") and t < _filma_hasta
			else:
				if _a._ramon._tirados > 0 and _a.momento == ElAtaque.Momento.ADENTRO and not _a._quebrado.visible and not _hechas.has("vuelve"):
					_hechas["vuelve"] = true
					_filma_hasta = t + 4.0
				filma = (t > 60.0 if args[1] == "resto" else _a.momento >= ElAtaque.Momento.ADENTRO) and (t < _filma_hasta or _a.momento == ElAtaque.Momento.FIN)
			dibuja = filma
			if filma != _filmando:
				_filmando = filma
				print("%.3f %s" % [t, "FILMA" if filma else "CORTA"])
			if _a.terminado and _fin < 0.0:
				_fin = t + 3.5
			if _fin > 0.0 and t > _fin:
				break
		if cada > 0.0:
			var falta := fposmod(tramos[0].x - t, cada) * CUADROS
			filma = filma and falta < 0.5
			dibuja = dibuja and falta < previos
		get_viewport().disable_3d = not dibuja
		await RenderingServer.frame_post_draw
		if filma and not pelicula:
			get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [args[0], i], 0.95)
	print("listo")
	if pelicula:
		get_tree().quit()
		return
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())
