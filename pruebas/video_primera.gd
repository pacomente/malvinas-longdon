extends Node
## Tomas de la primera parte, para filmarlas.
## godot --path . --write-movie x.avi --fixed-fps 24 res://pruebas/video_primera.tscn -- <saludo|viva|alerta|pistola|gatear|frente|camino>

## Parte, desde y hasta en segundos del video.
const TOMAS := {
	"saludo": ["arenga", 0.0, 9.0], "descanso": ["arenga", 5.4, 10.0], "viva": ["arenga", 94.5, 107.0], "vivan": ["arenga", 101.3, 110.0], "alerta": ["arenga", 125.4, 140.6], "pistola": ["noche", 161.6, 171.5],
	"gatear": ["noche", 203.6, 212.5], "frente": ["al_frente", 281.6, 292.3], "camino": ["camino", 0.0, 7.0],
}

var _p: PrimeraParte
var _meta := Vector2.INF


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.6
	seed(7)
	var toma: Array = TOMAS[OS.get_cmdline_user_args()[0]]
	_p = (load("res://escenas/primera_parte.tscn") as PackedScene).instantiate()
	_p.set_meta("quieto", true)
	add_child(_p)
	# Sin placa de video, las sombras en cuatro tramos llevan la mitad del tiempo
	_p._paisaje.luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_p._paisaje.luz.directional_shadow_max_distance = 26.0
	for i in 10:
		await get_tree().physics_frame
	match toma[0]:
		"arenga": _p.preparar_arenga()
		"noche": _p.preparar_noche()
		_: _p.preparar_al_frente()
	await get_tree().create_timer(0.3).timeout
	_p._pantalla.abrir_telon(0.6)
	if toma[0] == "camino":
		await _caminar(toma[2])
	else:
		_p._pista.tocar(toma[0])
		_p._pista.saltar_a(toma[1])
		_acomodar(toma)
		while _p._pista.sonando() and _p._pista.segundo() < toma[2]:
			await get_tree().process_frame
	get_tree().quit()


func _acomodar(toma: Array) -> void:
	match toma[0]:
		"arenga":
			if toma[1] < 1.0:
				_p._mirar(_p._teniente)
			elif toma[1] < 110.0:
				if toma[1] > 100.0:
					_p._poner(_p._teniente, Vector2(PrimeraParte.FORMACION + 1.3, 0.0), Vector2(PrimeraParte.FORMACION, 0.0))
				_p._pasea = true
				_p._mirar(_p._teniente)
				_p._a_la_cara()
			elif toma[1] > 120.0:
				_p._mirar(_p._teniente)
				_p.create_tween().tween_callback(func() -> void: _p._recluta.ponerse(Recluta.Postura.TIERRA)).set_delay(6.4)
		"noche":
			_p._en_cuatro_patas()
			_p._en_rodilla()
			_p._recluta.altura_ojos = 0.95
			_p._mirar(_p._sargento, 1.5)
			if toma[1] > 200.0:
				await get_tree().create_timer(2.2).timeout
				_apretar(KEY_W)
		"al_frente":
			_p.junto = true
			_p._bulto.hide()
			_p._en_afuera()
			_p._en_escuchen()
			_p._mirar(_p._sargento, 1.5)


func _caminar(segundos: float) -> void:
	_p.junto = true
	_p._bulto.hide()
	_p._en_afuera()
	_p._en_cosas()
	await get_tree().create_timer(0.2).timeout
	(_p.find_children("*", "StaticBody3D", false, false).filter(func(n: Node) -> bool: return n is Gesto)[0] as Gesto).usar()
	await get_tree().create_timer(1.8).timeout
	_p._marchar()
	_p._poner_martin(Vector2(30, 0), Vector2(24, 0))
	_p._poner(_p._beto, Vector2(26, 1.0), Vector2(16, 1))
	_p._poner(_p._ramon, Vector2(27.5, -1.2), Vector2(16, -1))
	for c: Caminante in [_p._beto, _p._ramon]:
		var lejos: Array[Vector3] = []
		for d in range(22, 2, -4):
			lejos.append(Repliegue.en_la_huella(d, 1.0 if c == _p._beto else -1.1))
		c.ir_por(PackedVector3Array(lejos), 1.0)
	_p._recluta.libre = true
	_apretar(KEY_W)
	await get_tree().create_timer(segundos).timeout


func _apretar(cual: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = true
	Input.parse_input_event(e)
