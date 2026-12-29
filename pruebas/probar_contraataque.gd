extends Prueba
## Juega el contraataque entero, con teclas simuladas. Con "caida" prueba qué pasa cuando le dan.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_contraataque.tscn [-- entera|caida]

var _m: Contraataque
var _t: Combatiente
var _golpes := 0.0
var _mortal := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	_abrir("res://escenas/contraataque.tscn")
	_m = _escena as Contraataque
	_t = _jugador as Combatiente
	var args := OS.get_cmdline_user_args()
	var cual := args[0] if args else "entera"
	await _comienzo()
	match cual:
		"entera": await _entera()
		"caida": await _caida()
	terminar()


func _comienzo() -> void:
	await _esperar(1.0)
	_revisar("0. empieza a oscuras, con el título: " + _titulo.text, _titulo.text == Contraataque.TITULO and _telon.color.a > 0.9 and not _t.libre)
	for i in 600:
		if _t.libre:
			break
		await _esperar(0.1)
	_revisar("0. el teniente los larga (%s)" % _objetivo.text, _t.libre and _telon.color.a < 0.05)
	_revisar("0. son seis con él, y hay ingleses en las piedras (%d)" % _m._ataque.vivos.size(), _m._companeros.size() == 6 and _m._ataque.vivos.size() >= 5)
	_revisar("0. todos apoyados en el suelo", _m._ataque.vivos.all(func(b: Britanico) -> bool: return absf(b.global_position.y - _m._ataque.suelo_en(b.global_position)) < 0.15))


func _curar() -> void:
	if not _mortal:
		_golpes += Combatiente.VIDA - _t.vida
		_t.vida = Combatiente.VIDA


## Corre por el camino del juego hasta esos metros de huella.
func _correr(falta: float, costado := 0.0, cerca := 1.0) -> float:
	var meta := _m._en_el_suelo(Contraataque.en(falta, costado))
	var tardo := 0.0
	var trabado := 0.0
	_apretar(KEY_SHIFT, true)
	_apretar(KEY_W, true)
	while Vector2(_t.global_position.x - meta.x, _t.global_position.z - meta.z).length() > cerca and tardo < 45.0:
		var punto := meta
		for p in _m._ataque.camino(_t.global_position, meta):
			punto = p
			if Vector2(p.x - _t.global_position.x, p.z - _t.global_position.z).length() > 0.3:
				break
		var d := punto - _t.global_position
		_t.rotation.y = atan2(-d.x, -d.z)
		var antes := _t.global_position
		await _esperar(0.1)
		tardo += 0.1
		_curar()
		trabado = trabado + 0.1 if _t.global_position.distance_to(antes) < 0.02 else 0.0
		if trabado > 0.6:
			print("   trabado en ", _t.global_position)
			await _tecla(KEY_SPACE)
			trabado = 0.0
	_apretar(KEY_W, false)
	_apretar(KEY_SHIFT, false)
	return tardo


## Se pone atrás de la piedra más cercana, como haría un jugador.
func _a_cubierto() -> void:
	var p := _t.global_position
	var hay := Array(_m._ataque.buscar_rocas(Rect2(p.x - 7, p.z - 5, 14, 9), Vector3(0, 0, 1)))
	hay = hay.filter(func(q: Vector3) -> bool: return _m._companeros.all(func(c: Companero) -> bool: return c.puestos[0].distance_to(q) > 1.2))
	hay.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(p) < b.distance_to(p))
	if hay:
		_apretar(KEY_SHIFT, true)
		await _correr(-hay[0].z, hay[0].x - Contraataque.en(-hay[0].z).x, 0.3)
		_apretar(KEY_SHIFT, false)


func _mouse(si: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = si
	Input.parse_input_event(evento)


func _apuntar(punto: Vector3) -> void:
	var d := punto - _t._ojos.global_position
	_t.rotation.y = atan2(-d.x, -d.z)
	_t._ojos.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await get_tree().physics_frame


## Le tira a lo que ve hasta que se cumpla eso. Devuelve [segundos, tiros].
func _pelear(hasta: Callable, maximo := 90.0) -> Array:
	var reloj := 0.0
	var tiros := 0
	while not hasta.call() and reloj < maximo:
		_curar()
		var blancos := _m._ataque.vivos.filter(func(b: Britanico) -> bool: return _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 0.8) or _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 1.35))
		if blancos.is_empty() or _t.recargando():
			await _esperar(0.2)
			reloj += 0.2
			continue
		var b: Britanico = blancos[0]
		var alto := 0.8 if _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 0.8) else 1.35
		await _apuntar(b.global_position + Vector3.UP * alto)
		_t.punteria = 1.0
		_t._limpios = 0
		_t._levantado = 0.0
		_mouse(true)
		await _esperar(0.05)
		_mouse(false)
		await _esperar(0.55)
		reloj += 0.62
		tiros += 1
		if tiros % 3 == 0 and not _t.montada:
			# Como cualquiera: tira y se esconde
			await _tecla(KEY_CTRL)
			await _esperar(1.6)
			await _tecla(KEY_CTRL)
			reloj += 1.9
		if _t.arma.cartuchos == 0 and not _t.recargando():
			await _tecla(KEY_R)
	return [snappedf(reloj, 0.1), tiros]


func _entera() -> void:
	var lados := [0.5, 0.5, 0.5]
	for i in Contraataque.TRAMOS.size():
		_golpes = 0.0
		var linea: float = Contraataque.TRAMOS[i].linea
		var habia := _m._ataque.vivos.size()
		var tardo := await _correr(linea, lados[i])
		_revisar("%d. llega a los %d m en %.0f s (le sacaron %.1f vidas)" % [i + 1, linea, tardo, _golpes / Combatiente.VIDA], tardo < 30.0)
		await _a_cubierto()
		_revisar("%d. %s" % [i + 1, _objetivo.text], _m.paso == Contraataque.Paso.LIMPIA)
		_golpes = 0.0
		var pelea := await _pelear(func() -> bool: return _m.tramo > i, 120.0)
		_revisar("%d. saca a los de adelante: eran %d, %.0f s y %d tiros (le sacaron %.1f vidas)" % [i + 1, habia, pelea[0], pelea[1], _golpes / Combatiente.VIDA], _m.tramo > i)
		if _m.tramo <= i:
			for b in _m._ataque.vivos:
				print("   queda ", b.global_position, " ", b.estado, " fijo ", b.fijo)
			return
	_revisar("4. el nido sigue vivo (%d) y pide callarlo: %s" % [_m.nido.sirvientes.size(), _objetivo.text], not _m.nido.vacio())
	await _correr(18.0, 5.0)
	var pelea := await _pelear(func() -> bool: return _m.nido.vacio(), 60.0)
	_revisar("4. caen los dos de la ametralladora (%.0f s, %d tiros)" % pelea, _m.nido.vacio())
	await _correr(Contraataque.EL_NIDO, 0.75, 0.4)
	await _esperar(1.0)
	_revisar("5. toman la loma: " + _objetivo.text, _m.paso == Contraataque.Paso.AGUANTA)
	await _mirar_a(_m._mag.global_position)
	_revisar("5. se la puede agarrar: " + _cartel.text, _cartel.visible and _cartel.text.contains("Agarrar"))
	await _tecla(KEY_E)
	_revisar("5. la agarra, con Beto al lado", _t.montada == _m._mag and _m._mag.ayudante.nombre == "Beto")
	_golpes = 0.0
	pelea = await _pelear(func() -> bool: return _m.paso != Contraataque.Paso.AGUANTA, 130.0)
	_revisar("5. aguanta %.0f s con %d ráfagas (le sacaron %.1f vidas; vinieron %d)" % [pelea[0], pelea[1], _golpes / Combatiente.VIDA, _m._ataque.todos.size()], _m.paso == Contraataque.Paso.VUELVE and not _t.montada)
	await _esperar(1.5)
	_revisar("6. " + _objetivo.text, _objetivo.text.contains("Bajá"))
	var bajo := await _correr(43.0)
	for i in 200:
		if _m._termino and _telon.color.a > 0.95:
			break
		await _esperar(0.1)
	_revisar("6. vuelve en %.0f s y termina" % bajo, _m._termino)
	await _esperar(5.0)
	var boton := _m.get_node("Pantalla/Pausa/Botones/Siguiente") as Button
	_revisar("6. sigue: " + boton.text, boton.visible and _m.SIGUE == "res://escenas/repliegue.tscn")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Si le dan, vuelve a la última línea que habían tomado, con el pelotón entero.
func _caida() -> void:
	_avisos_de_la_mira()
	for caso: Array in [[0, 117.5], [1, 99.0], [2, 81.0]]:
		while _m.tramo < caso[0]:
			_t.vida = Combatiente.VIDA
			_m._poner_martin(Contraataque.TRAMOS[_m.tramo].linea + 1.0)
			await _esperar(0.5)
			for b in _m._ataque.vivos.duplicate():
				if not b.fijo:
					b.lastimar(500.0, b.global_position)
			await _esperar(2.0)
		_t.invulnerable = false
		_t.herir(500.0, Vector3.ZERO)
		await _esperar(0.3)
		_revisar("%d. cae" % caso[0], not _t.en_pie())
		await _esperar(6.0)
		_revisar("%d. vuelve a empezar desde los %.0f m (está en %.1f)" % [caso[0], caso[1], _m.falta()], _t.en_pie() and _t.libre and absf(_m.falta() - caso[1]) < 1.5)
		_revisar("%d. con los ingleses de vuelta (%d) y el pelotón entero" % [caso[0], _m._ataque.vivos.size()], _m._ataque.vivos.size() >= 4 and _m._companeros.all(func(c: Companero) -> bool: return c.vivo()))
		_revisar("%d. la ametralladora tira solo cuando toca" % caso[0], _m.nido.activo == (caso[0] > 0))


## La cruz cambia de color cuando el inglés cae, y varios balazos seguidos no suman temblor.
func _avisos_de_la_mira() -> void:
	var tablero: TableroCombate = _m._tablero
	var ingles: Britanico = _m._ataque.vivos[0]
	ingles.recibir(ingles.global_position)
	_t.impacto.emit(ingles)
	_revisar("0. le pega: cruz clara", ingles.vivo() and tablero._marca == 1.0 and tablero._color_marca == Tablero.ACERTO)
	ingles.lastimar(1000.0, _t.global_position)
	_t.impacto.emit(ingles)
	_revisar("0. lo baja: cruz roja", tablero._color_marca == Tablero.LO_BAJO)
	_t.invulnerable = false
	for i in 4:
		_t.herir(15.0, ingles.global_position)
	_revisar("0. cuatro balazos seguidos tiemblan como uno (%.2f)" % _t._temblor._fuerza, _t._temblor._fuerza > 0.0 and _t._temblor._fuerza < 0.3)
	_t.vida = Combatiente.VIDA
