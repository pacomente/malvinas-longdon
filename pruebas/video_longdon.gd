extends Node
## Juega la misión sola, para filmarla: mueve la vista de a poco, como una mano en el mouse, y le tira al que se asoma.
## godot --path . --write-movie x.avi --fixed-fps 30 res://pruebas/video_longdon.tscn -- <oleada> <segundos> [desde qué segundo dibuja]   (oleada 3: el rescate de Ramón; oleada 4: la MAG)

var _m: Longdon
var _t: Combatiente
var _meta := Vector2(-0.1, 0.0)


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.7
	get_viewport().mesh_lod_threshold = 3.0
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) * 7 + 4)
	_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	_m.oleada = mini(int(args[0]), Longdon.OLEADAS.size() - 1)
	add_child(_m)
	_t = _m._martin
	get_tree().create_timer(float(args[1])).timeout.connect(get_tree().quit)
	if args.size() == 3:
		get_viewport().disable_3d = true
		get_tree().create_timer(float(args[2])).timeout.connect(func() -> void:
			get_viewport().disable_3d = false
			print("desde el cuadro ", Engine.get_frames_drawn()))
	if args.size() == 3 and int(args[0]) == 0:
		# Con tercer dato, el primer ataque sin los cuarenta segundos de espera
		get_tree().create_timer(1.5).timeout.connect(func() -> void: _m._espera.cortar())
	if int(args[0]) > 0:
		get_viewport().disable_3d = true
		await _pasa(1.5)
		_m._espera.cortar()
		if args.size() < 3:
			get_viewport().disable_3d = false
	else:
		# En la espera mira al que habla
		_m._dialogo.linea.connect(func(quien: String, _texto: String) -> void:
			if not _t.libre and quien in ["Beto", "Ramón"] and _m._espera:
				for c in _m._companeros:
					if c.nombre == quien:
						_t.girar_hacia(c.boca() + Vector3.DOWN * 0.12))
	while _m.paso == Longdon.Paso.DESPERTAR or not _t.libre:
		await get_tree().process_frame
	if int(args[0]) == 4:
		await _la_mag()
		return
	if int(args[0]) == Longdon.OLEADAS.size():
		await _buscar_a_ramon()
		return
	# Mira quién está al lado antes de empezar
	for c in [_m._companeros[0], _m._companeros[1]]:
		_mirar_a(c.global_position + Vector3.UP * 1.2)
		await _pasa(1.3)
	await _pelear()


## Baja hasta él, lo levanta y lo trae, tirando a los que se le cruzan.
func _buscar_a_ramon() -> void:
	_m._ataque.limpiar()
	_m.oleada = Longdon.OLEADAS.size()
	_m._baja_ramon()
	while _m.paso != Longdon.Paso.RESCATE:
		_mirar_a(_m._ramon.global_position + Vector3.UP)
		await _pasa(0.1)
	await _pasa(4.0)
	_mirar_a(_m._pozo + Vector3(0, 1.0, 6.0))
	await _pasa(0.7)
	_apretar(KEY_W, true)
	await _pasa(2.0)
	_apretar(KEY_SHIFT, true)
	await _caminar(_m._ramon.global_position, 1.3)
	_apretar(KEY_SHIFT, false)
	_apretar(KEY_W, false)
	_mirar_a(_m._ramon.global_position + Vector3.UP * 0.5)
	await _pasa(1.6)
	await _tecla(KEY_E)
	await _pasa(1.0)
	_apretar(KEY_W, true)
	await _caminar(_m._pozo, Longdon.A_SALVO)
	_apretar(KEY_W, false)
	print("llegó a los %.0f s" % (Engine.get_process_frames() / 30.0))


## Corre a la ametralladora, tira hasta quedarse sin cinta, cruza a buscar más y vuelve.
func _la_mag() -> void:
	var mag := _m._mag
	_m._ataque.limpiar()
	_m.oleada = 1
	_m.paso = Longdon.Paso.RESPIRO
	mag.arma.cartuchos = 45
	mag.cintas = 1
	_t.global_position = _m._en_el_suelo(Vector3(2.6, 0, 1.2)) + Vector3.UP * 0.05
	_t.reset_physics_interpolation()
	_m._a_la_mag()
	await _ir([Vector3(5.7, 0, -2.6), mag.global_position + Vector3(0.45, 0, 1.0)])
	_mirar_a(mag.global_position)
	await _pasa(0.6)
	await _tecla(KEY_E)
	_m._mandar_oleada()
	_meta = Vector2(-0.12, 0.6)
	await _pasa(1.3)
	while _t.montada:
		_t.vida = maxf(_t.vida, 60.0)
		var b := _objetivo()
		if b == null or mag.cargando():
			_boton(MOUSE_BUTTON_LEFT, false)
			if mag.cargando():
				_meta = Vector2(-0.25, 0.7)
			await _pasa(0.15)
			continue
		_mirar_a(b.global_position + Vector3.UP * 0.7)
		await _pasa(0.3)
		_boton(MOUSE_BUTTON_LEFT, true)
		for i in 5:
			if b.vivo():
				_mirar_a(b.global_position + Vector3(randf_range(-0.3, 0.3), 0.7, 0))
			await _pasa(0.1)
		if randf() < 0.45:
			_boton(MOUSE_BUTTON_LEFT, false)
	_boton(MOUSE_BUTTON_LEFT, false)
	var caja := _m._cintas.global_position
	await _ir([Vector3(5.5, 0, -3.3), Vector3(3.2, 0, 1.9), Vector3(1.2, 0, 3.0), Vector3(-2.2, 0, 2.6), Vector3(-6.6, 0, -5.6), caja + Vector3(0.6, 0, 1.0)])
	print("cajón a los %.0f s" % (Engine.get_process_frames() / 24.0))
	_mirar_a(caja + Vector3.UP * 0.2)
	await _pasa(0.6)
	await _tecla(KEY_E)
	await _pasa(0.3)
	await _ir([Vector3(-6.6, 0, -5.6), Vector3(-2.2, 0, 2.6), Vector3(1.2, 0, 3.0), Vector3(3.2, 0, 1.9), Vector3(5.7, 0, -2.6), mag.global_position + Vector3(0.45, 0, 1.0)])
	_mirar_a(mag.global_position)
	await _pasa(0.6)
	await _tecla(KEY_E)
	print("de vuelta a los %.0f s, monta " % (Engine.get_process_frames() / 24.0), _t.montada)
	_meta = Vector2(-0.12, 0.5)
	await _pasa(3.6)
	_boton(MOUSE_BUTTON_LEFT, true)
	while true:
		var b := _objetivo()
		if b:
			_mirar_a(b.global_position + Vector3.UP * 0.7)
		await _pasa(0.25)


## Corre por esos puntos.
func _ir(puntos: Array[Vector3]) -> void:
	_apretar(KEY_W, true)
	_apretar(KEY_SHIFT, true)
	for p in puntos:
		var falta := 9.0
		while Vector2(_t.global_position.x - p.x, _t.global_position.z - p.z).length() > 0.5 and falta > 0.0:
			_t.vida = maxf(_t.vida, 60.0)
			_mirar_a(Vector3(p.x, _t._ojos.global_position.y - 0.12, p.z))
			await _pasa(0.05)
			falta -= 0.05
		if falta <= 0.0:
			print("no llegó a ", p, " quedó en ", _t.global_position)
	_apretar(KEY_SHIFT, false)
	_apretar(KEY_W, false)


func _caminar(meta: Vector3, cerca: float) -> void:
	var tiros := 0.0
	while Vector2(_t.global_position.x - meta.x, _t.global_position.z - meta.z).length() > cerca and _m.paso == Longdon.Paso.RESCATE:
		_t.vida = Combatiente.VIDA
		var b := _objetivo()
		tiros += 0.1
		if _t.lleva and b and tiros > 2.0 and _t.arma.cartuchos > 0:
			tiros = 0.0
			_mirar_a(b.global_position + Vector3.UP * 0.8)
			await _pasa(0.5)
			await _tirar()
			await _pasa(0.3)
		for p in _m._ataque.camino(_t.global_position, meta):
			if Vector2(p.x - _t.global_position.x, p.z - _t.global_position.z).length() > 0.6:
				_mirar_a(p + Vector3.UP * 1.2)
				break
		await _pasa(0.1)


func _apretar(cual: Key, si: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = si
	Input.parse_input_event(e)


func _process(delta: float) -> void:
	if not _t.libre:
		return
	var k := 1.0 - exp(-7.0 * delta)
	_t.rotation.y = lerp_angle(_t.rotation.y, _meta.y, k)
	_t._ojos.rotation.x = lerpf(_t._ojos.rotation.x, _meta.x, k)


func _pasa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _mirar_a(punto: Vector3, arriba := 0.0) -> void:
	var d := punto - _t._ojos.global_position
	_meta = Vector2(atan2(d.y, Vector2(d.x, d.z).length()) + arriba, atan2(-d.x, -d.z))


func _boton(cual: MouseButton, si: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = cual
	e.pressed = si
	Input.parse_input_event(e)


func _tecla(cual: Key) -> void:
	for si: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = cual
		e.keycode = cual
		e.pressed = si
		Input.parse_input_event(e)
		await _pasa(0.08)


func _tirar(segundos := 0.07) -> void:
	_boton(MOUSE_BUTTON_LEFT, true)
	await _pasa(segundos)
	_boton(MOUSE_BUTTON_LEFT, false)


## El más cercano de los que se ven.
func _objetivo() -> Britanico:
	var mejor: Britanico = null
	for b in _m._ataque.vivos:
		if _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 0.8) and (not mejor or b.global_position.distance_to(_t.global_position) < mejor.global_position.distance_to(_t.global_position)):
			mejor = b
	return mejor


func _pelear() -> void:
	var rafaga := false
	var tiros := 0
	while true:
		if _t.trabado or _t.arma.cartuchos < 3 or _t.vida < 45.0:
			_boton(MOUSE_BUTTON_RIGHT, false)
			await _tecla(KEY_CTRL)
			await _tecla(KEY_R)
			await _pasa(3.0)
			await _tecla(KEY_CTRL)
			await _pasa(0.4)
		var b := _objetivo()
		if b == null:
			_boton(MOUSE_BUTTON_RIGHT, false)
			await _pasa(0.2)
			continue
		var lejos := b.global_position.distance_to(_t.global_position)
		tiros += 1
		if tiros % 7 == 4 and lejos < 26.0 and _t.granadas > 0:
			_boton(MOUSE_BUTTON_RIGHT, false)
			_mirar_a(b.global_position, clampf((lejos - 17.0) * 0.03, -0.1, 0.3))
			await _pasa(0.4)
			await _tecla(KEY_G)
			await _pasa(0.9)
			continue
		if (lejos < 16.0) != rafaga:
			rafaga = not rafaga
			await _tecla(KEY_B)
		_boton(MOUSE_BUTTON_RIGHT, lejos > 26.0)
		for i in 8:
			if not b.vivo():
				break
			_mirar_a(b.global_position + Vector3.UP * 0.8)
			await _pasa(0.07)
		for i in 3:
			if not b.vivo() or _t.trabado:
				break
			_mirar_a(b.global_position + Vector3(randf_range(-0.2, 0.2), 0.8, 0))
			await _tirar(0.28 if rafaga else 0.07)
			await _pasa(0.28)
