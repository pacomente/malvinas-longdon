extends Node
## Que el cielo y la luz queden quietos si no cambian la altura ni la hora, y que den lo mismo llegando de a poco que de una.

var _mal := 0


func _ver(que: String, bien: bool) -> void:
	print(("bien  " if bien else "FALLA ") + que)
	_mal += 0 if bien else 1


func _como(v: Vuelo) -> Array:
	return [v._cielo.sky_horizon_color, v._cielo.sky_top_color, v.aire.fog_light_color, v.aire.fog_density, v._sol.light_energy, v._nubes.get_shader_parameter("lejos")]


func _igual(a: Array, b: Array) -> bool:
	for i in a.size():
		var lejos := absf(a[i] - b[i]) if a[i] is float else Vector3(a[i].r - b[i].r, a[i].g - b[i].g, a[i].b - b[i].b).length()
		if lejos > 0.01:
			return false
	return true


func _ready() -> void:
	for clase: GDScript in [Vuelo, MarDeGuerra]:
		for hora: float in [0.0, 0.5, 1.0]:
			var v := clase.new() as Vuelo
			add_child(v)
			v.atardecer(hora)
			v._iluminar(100.0)
			var antes := _como(v)
			for i in 200:
				v._iluminar(100.0)
			_ver("%s a la hora %.1f no se corre de color" % [clase.get_global_name(), hora], _igual(antes, _como(v)))
			for i in 401:
				v._iluminar(2100.0 - i * 5.0)
			_ver("%s a la hora %.1f bajando de a poco da lo mismo" % [clase.get_global_name(), hora], _igual(antes, _como(v)))
			v.queue_free()
	print("%s" % ("TODO BIEN" if _mal == 0 else "%d FALLAS" % _mal))
	get_tree().quit(_mal)
