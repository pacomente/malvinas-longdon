extends Node
## Corre otra escena de filmación y guarda sus cuadros sin nada escrito en la pantalla: para el tráiler.
## ESCENA=fotos_cielo SALE=<carpeta> godot --path . --fixed-fps 24 res://pruebas/limpio.tscn -- <lo que pida esa escena>
## TRAMOS=a-b,c-d filma solo esos segundos, contados desde que arranca, cada uno en su carpeta (SALE_0, SALE_1...). Sin TRAMOS guarda todo lo que esa escena dibuja.
## CADA=n guarda un cuadro de cada n, para elegir. DEJA=nombre deja a la vista las capas con ese nombre.

var _tramos: Array[Vector2] = []
var _cada := 1
var _i := 0
var _n := 0
var _sale := OS.get_environment("SALE")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(_sale)
	if OS.has_environment("CADA"):
		_cada = int(OS.get_environment("CADA"))
	for t in OS.get_environment("TRAMOS").split(",", false):
		_tramos.append(Vector2(float(t.get_slice("-", 0)), float(t.get_slice("-", 1))))
	process_priority = 10000
	RenderingServer.frame_pre_draw.connect(_tapar)
	RenderingServer.frame_post_draw.connect(_guardar)
	add_child((load("res://pruebas/%s.tscn" % OS.get_environment("ESCENA")) as PackedScene).instantiate())
	if OS.has_environment("ESCALA"):
		get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA"))


func _process(_delta: float) -> void:
	_i += 1
	if _tramos.is_empty():
		return
	var t := _i / 24.0
	var dibuja := false
	for r in _tramos:
		if t >= r.x - 3.0 / 24.0 and t < r.y:
			dibuja = _cada == 1 or posmod(_i, _cada) < 1 or posmod(_i, _cada) > _cada - 3
	get_viewport().disable_3d = not dibuja
	if t >= _tramos[-1].y:
		OS.kill(OS.get_process_id())


func _tapar() -> void:
	for capa: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if capa.visible and (not OS.has_environment("DEJA") or OS.get_environment("DEJA") not in String(capa.name)):
			capa.hide()


func _guardar() -> void:
	if get_viewport().disable_3d or posmod(_i, _cada) != 0:
		return
	var t := _i / 24.0
	var donde := _sale
	if not _tramos.is_empty():
		var cual := _tramos.find_custom(func(r: Vector2) -> bool: return t >= r.x and t < r.y)
		if cual < 0:
			return
		if _cada == 1:
			donde += "_%d" % cual
			if not DirAccess.dir_exists_absolute(donde):
				DirAccess.make_dir_recursive_absolute(donde)
				_n = 0
	get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [donde, _i if _cada > 1 else _n], 0.95)
	_n += 1
