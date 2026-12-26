extends "res://pruebas/video_longdon.gd"
## Las tomas de Longdon para el tráiler.  godot --path . --fixed-fps 24 res://pruebas/trailer_longdon.tscn -- <carpeta> <toma...>
## espera, pelea (con los ojos de Martín) y, con la cámara suelta: ancho, pasto, sosa, beto, vienen, cresta, final, corre, mag, hombro.

var _donde: String


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_donde = args[0]
	get_viewport().scaling_3d_scale = 0.8
	for nombre in args.slice(1):
		seed(5)
		get_viewport().disable_3d = true
		_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
		if nombre not in ["espera", "pelea"]:
			_m.set_meta("quieto", true)
		add_child(_m)
		_t = _m._martin
		match nombre:
			"espera": await _espera()
			"pelea": await _pelea()
			_: await _suelta(nombre)
		_m.free()
	get_tree().quit()


func _espera() -> void:
	await _pasa(5.6)
	var c := _suelta_en(Vector3(0.15, 1.35, 0.9), Vector3(0.0, 1.0, -1.6))
	c.global_position = _t._ojos.global_position + Vector3(0, 0.05, 0)
	c.look_at((_m._companeros[0].boca() + _m._companeros[1].boca()) * 0.5 + Vector3.DOWN * 0.1)
	await Toma.filmar(self, _donde, "espera", 4.2, Vector3(0, 0, -0.07))


func _pelea() -> void:
	get_tree().create_timer(1.5).timeout.connect(func() -> void: _m._espera.cortar())
	while _m.paso == Longdon.Paso.DESPERTAR or not _t.libre:
		await get_tree().process_frame
	_t.invulnerable = true
	_pelear()
	await _pasa(0.6)
	await Toma.filmar(self, _donde, "pelea_1", 3.0, Vector3.ZERO, Vector2.ZERO, true)
	await _pasa(1.0)
	await Toma.filmar(self, _donde, "pelea_2", 1.6, Vector3.ZERO, Vector2.ZERO, true)


## Prepara el campo con la oleada ya corriendo, la bengala alta y la cámara donde haga falta.
func _suelta(nombre: String) -> void:
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	for i in 6:
		await get_tree().physics_frame
	_t.libre = true
	_t.invulnerable = true
	await _m._ataque.reconocer()
	var aire := Contraluz.new()
	aire.aire = (_m.get_node("Ambiente") as WorldEnvironment).environment
	_m.add_child(aire)
	aire.aire.ambient_light_energy = Longdon.NOCHE_PELEANDO
	for f in Longdon.FUEGOS:
		Fuego.en(_m, _m._en_el_suelo(Vector3(f.x, 0, f.y)), f.z)
	if nombre not in ["mag", "hombro"]:
		_m._ataque.mandar([0, 0, 1, 0, -1, 1, 0, 0] as Array[int])
	var b := Bengala.lanzar(_m, Vector3(-10, -6, -95) if nombre != "final" else Vector3(-36, -6, -150))
	b._prender()
	b._tiempo = 7.0 if nombre != "final" else 8.0
	var manos: Node3D = _m.get_node("Jugador/Ojos/Camara/Manos")
	match nombre:
		"ancho":
			manos.hide()
			await _pasa(1.6)
			_suelta_en(Vector3(-1.6, 2.9, 4.4), Vector3(1.5, 0.2, -16))
			_bum(Vector3(7, 0, -25), 1.2)
			await Toma.filmar(self, _donde, nombre, 3.0, Vector3(0.12, 0.10, -0.55))
		"pasto":
			manos.hide()
			await _pasa(0.9)
			_suelta_en(Vector3(-3.5, 0.55, -11.0), Vector3(3.0, 1.3, -24))
			_bum(Vector3(8, 0, -30), 0.35)
			await Toma.filmar(self, _donde, nombre, 1.6, Vector3(0.7, 0, 0))
		"vienen":
			manos.hide()
			await _pasa(1.4)
			_suelta_en(Vector3(2.0, 0.8, -9.5), Vector3(0.5, 1.2, -22))
			_bum(Vector3(-5, 0, -29), 0.4)
			await Toma.filmar(self, _donde, nombre, 1.6, Vector3(0, 0, -0.6))
		"sosa", "beto":
			manos.hide()
			var c: Companero = _m._companeros[2 if nombre == "sosa" else 0]
			for i in 60:
				await _pasa(0.1)
				if c.estado == Infante.Estado.ASOMADO and c._espera < 0.35:
					break
			c._quedan = 99
			c.collision_layer = 0
			var cara := c.boca()
			var adelante := -c.global_basis.z
			var costado := c.global_basis.x
			var camara := _suelta_en(Vector3.ZERO, Vector3.FORWARD)
			camara.fov = 38.0
			camara.global_position = cara + adelante * (1.0 if nombre == "sosa" else 1.55) + costado * (-1.25 if nombre == "sosa" else 0.95) + Vector3.UP * 0.02
			camara.look_at(cara + adelante * 0.22)
			await Toma.filmar(self, _donde, nombre, 1.6 if nombre == "sosa" else 2.2, Vector3(0.08, 0, -0.06))
		"cresta":
			manos.hide()
			await _pasa(1.0)
			_suelta_en(Vector3(3.2, 1.75, 2.6), Vector3(-2.0, 0.9, -9))
			_bum(Vector3(-3.4, 0, -10.5), 0.35)
			await Toma.filmar(self, _donde, nombre, 1.6, Vector3(0, 0, -0.3))
		"final":
			_t.rotation.y = deg_to_rad(14.0)
			_t._ojos.rotation.x = deg_to_rad(-4.0)
			var sosa: Companero = _m._companeros[2]
			sosa.set_physics_process(false)
			sosa.global_position = _t.global_position + Vector3(-0.8, 0.1, -1.15)
			sosa._pasar_a(Infante.Estado.CUBIERTO)
			sosa.rotation.y = deg_to_rad(-22.0)
			sosa.reset_physics_interpolation()
			await _pasa(2.4)
			await Toma.filmar(self, _donde, nombre, 4.0, Vector3.ZERO, Vector2.ZERO, true)
		"corre":
			_t.global_position = _m._en_el_suelo(Vector3(-6, 0, -9)) + Vector3.UP * 0.1
			_t.rotation.y = deg_to_rad(-24)
			_apretar(KEY_W, true)
			_apretar(KEY_SHIFT, true)
			await _pasa(0.8)
			_bum(Vector3(3, 0, -24), 0.5)
			await Toma.filmar(self, _donde, nombre, 2.9, Vector3.ZERO, Vector2.ZERO, true)
			_apretar(KEY_W, false)
			_apretar(KEY_SHIFT, false)
		"mag":
			var beto := _m._companeros[0]
			beto.puestos = [Longdon.PUESTO_BETO_MAG]
			beto.global_position = _m._en_el_suelo(Longdon.PUESTO_BETO_MAG)
			beto.reset_physics_interpolation()
			_t.global_position = _m._en_el_suelo(Vector3(4.42, 0, -4.56)) + Vector3.UP * 0.05
			_t.ponerse(Recluta.Postura.AGACHADO)
			_m._mag.usar()
			_t.rotation.y = deg_to_rad(5.0)
			_m._ataque.mandar([0, 0, 0, 1, -1, 0, 0] as Array[int])
			await _pasa(1.8)
			# Con la cámara tan cerca, los brazos de los que están al lado tapaban media pantalla
			for c: Companero in _m._companeros:
				c.hide()
			_mouse_izquierdo(true)
			_bum(Vector3(-2, 0, -26), 0.8)
			await Toma.filmar(self, _donde, nombre, 2.9, Vector3.ZERO, Vector2.ZERO, true)
			_mouse_izquierdo(false)
		"hombro":
			_t.global_position = _m._en_el_suelo(Vector3(5.5, 0, -14.5)) + Vector3.UP * 0.05
			_m._ramon.global_position = _t.global_position
			_m._ramon.desplomarse()
			_t.llevar(_m._ramon)
			_t.rotation.y = deg_to_rad(158.0)
			_t._ojos.rotation.x = deg_to_rad(-3.0)
			_apretar(KEY_W, true)
			await _pasa(0.6)
			_bum(Vector3(9.5, 0, -7.5), 0.9)
			await Toma.filmar(self, _donde, nombre, 2.9, Vector3.ZERO, Vector2.ZERO, true)
			_apretar(KEY_W, false)


## Las alturas son sobre el suelo de ese lugar.
func _suelta_en(desde: Vector3, hacia: Vector3) -> Camera3D:
	var c := Camera3D.new()
	c.fov = 52.0
	c.far = 700.0
	_m.add_child(c)
	c.global_position = Vector3(desde.x, _m._ataque.suelo_en(desde) + desde.y, desde.z)
	c.look_at(Vector3(hacia.x, _m._ataque.suelo_en(hacia) + hacia.y, hacia.z))
	c.make_current()
	return c


func _bum(donde: Vector3, demora: float) -> void:
	get_tree().create_timer(demora).timeout.connect(func() -> void: Explosion.en(_m, _m._en_el_suelo(donde)))


func _mouse_izquierdo(baja: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = baja
	Input.parse_input_event(e)
