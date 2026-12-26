extends Node
## Juega el contraataque solo, para filmarlo: corre, se tira atrás de una piedra y le tira al que se asoma.
## godot --path . --write-movie x.avi --fixed-fps 24 res://pruebas/video_contraataque.tscn -- <salida|cruce|nido> <segundos>

const ESCALA := 0.7

var _m: Contraataque
var _t: Combatiente
var _meta := Vector2.ZERO
var _filmo := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(8)
	get_viewport().scaling_3d_scale = ESCALA
	get_viewport().disable_3d = true
	_m = (load("res://escenas/contraataque.tscn") as PackedScene).instantiate()
	_m.tramo = {"salida": 0, "cruce": 2, "nido": 3}[args[0]]
	add_child(_m)
	_t = _m._martin
	_t.invulnerable = true
	if args[0] == "salida":
		while not _m._dialogo.activo() or not _t.libre and (_m.get_node("Pantalla/Subtitulo/Renglones/Texto") as Label).text != "Con el enfermero. Está vivo.":
			await get_tree().process_frame
		_filmar(float(args[1]))
		while not _t.libre:
			_meta = Vector2(_t._ojos.rotation.x, _t.rotation.y)
			await get_tree().process_frame
		_meta = Vector2(0.03, _t.rotation.y)
		await _pasa(1.2)
		await _ir(_m._en_el_suelo(Contraataque.en(100.0, 0.6)), 1.0)
		await _pelear()
		return
	while not _t.libre:
		await get_tree().process_frame
	await _pasa(0.3)
	_m._dialogo.cortar()
	if args[0] == "cruce":
		_m._poner_martin(74.0)
		# El pelotón sale con él, repartido a los dos lados
		for i in _m._companeros.size():
			_m._companeros[i].puestos = [_m._en_el_suelo(Contraataque.en(70.0 - i * 1.3, (1.0 if i % 2 else -1.0) * (2.2 + i * 0.8)))]
			_m._companeros[i]._cual = 0
			_m._companeros[i].ubicar()
		_meta = Vector2(0.0, _t.rotation.y)
		await _pasa(1.0)
		_m._que_avancen(46.0, 0.6)
		_filmar(float(args[1]))
		await _ir(_m._en_el_suelo(Contraataque.en(43.0, 0.6)), 1.0)
		await _pelear()
		return
	# El nido ya tomado, con ellos viniendo por la izquierda
	_m.nido.limpiar()
	_m._ataque.limpiar()
	_m._poner_martin(Contraataque.EL_NIDO)
	await _pasa(9.0)
	_mirar_a(_m._mag.global_position)
	await _pasa(0.5)
	_m._mag.usar()
	await _pasa(4.0)
	_meta = Vector2(0.0, _t.rotation.y)
	_filmar(float(args[1]))
	while true:
		var b := _objetivo()
		if b == null or _m._mag.cargando():
			_boton(false)
			await _pasa(0.15)
			continue
		_mirar_a(b.global_position + Vector3.UP * 0.7)
		await _pasa(0.3)
		_boton(true)
		await _pasa(0.6)
		if randf() < 0.45:
			_boton(false)


## Desde acá se guarda; lo de antes sale en negro y se corta después.
func _filmar(segundos: float) -> void:
	_filmo = Engine.get_process_frames()
	print("desde el cuadro ", _filmo)
	get_viewport().disable_3d = false
	get_tree().create_timer(segundos).timeout.connect(get_tree().quit)


func _process(delta: float) -> void:
	if not _t.libre:
		return
	var k := 1.0 - exp(-7.0 * delta)
	_t.rotation.y = lerp_angle(_t.rotation.y, _meta.y, k)
	_t._ojos.rotation.x = lerpf(_t._ojos.rotation.x, _meta.x, k)


func _pasa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _mirar_a(punto: Vector3) -> void:
	var d := punto - _t._ojos.global_position
	_meta = Vector2(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-d.x, -d.z))


func _apretar(cual: Key, si: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = si
	Input.parse_input_event(e)


func _boton(si: bool, cual := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = cual
	e.pressed = si
	Input.parse_input_event(e)


func _ir(meta: Vector3, cerca: float) -> void:
	_apretar(KEY_W, true)
	_apretar(KEY_SHIFT, true)
	while Vector2(_t.global_position.x - meta.x, _t.global_position.z - meta.z).length() > cerca:
		for p in _m._ataque.camino(_t.global_position, meta):
			if Vector2(p.x - _t.global_position.x, p.z - _t.global_position.z).length() > 1.2:
				_mirar_a(Vector3(p.x, _t._ojos.global_position.y + 0.02, p.z))
				_meta.x = 0.03
				break
		await _pasa(0.1)
	_apretar(KEY_SHIFT, false)
	_apretar(KEY_W, false)


func _objetivo() -> Britanico:
	var mejor: Britanico = null
	for b in _m._ataque.vivos:
		if _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 0.8) and (not mejor or b.global_position.distance_to(_t.global_position) < mejor.global_position.distance_to(_t.global_position)):
			mejor = b
	return mejor


func _pelear() -> void:
	while true:
		var b := _objetivo()
		if b == null or _t.recargando():
			_boton(false, MOUSE_BUTTON_RIGHT)
			await _pasa(0.2)
			continue
		_mirar_a(b.global_position + Vector3.UP * 0.75)
		await _pasa(0.25)
		_boton(true, MOUSE_BUTTON_RIGHT)
		await _pasa(0.5)
		for i in 3:
			if not b.vivo():
				break
			_mirar_a(b.global_position + Vector3.UP * 0.75)
			await _pasa(0.12)
			_boton(true)
			await _pasa(0.07)
			_boton(false)
			await _pasa(0.3)
		if _t.arma.cartuchos < 5:
			_apretar(KEY_R, true)
			await _pasa(0.1)
			_apretar(KEY_R, false)
