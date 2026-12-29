extends Prueba
## Juega la misión con teclas y mouse simulados. Termina rápido: cada parte arma lo que necesita.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_longdon.tscn -- [comienzo|companeros|fusil|oleadas|herido|granada|rescate|mag]

var _m: Longdon
var _t: Combatiente


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	var partes := {"comienzo": _comienzo, "companeros": _companeros, "fusil": _fusil, "oleadas": _oleadas, "herido": _herido, "granada": _granada, "rescate": _rescate, "quedan": _quedan_heridos, "mag": _mag}
	var pedidas := OS.get_cmdline_user_args()
	for parte: String in partes:
		if pedidas.is_empty() or parte in pedidas:
			if parte != "comienzo":
				await _empezar()
			await partes[parte].call()
	terminar()


func _empezar() -> void:
	Engine.time_scale = 1.0
	_abrir("res://escenas/longdon.tscn")
	_m = _escena as Longdon
	_t = _jugador as Combatiente
	await _esperar(2.0)
	_revisar("0. arranca a oscuras, agachado en el pozo", not _t.libre and _t.postura == Recluta.Postura.AGACHADO)
	await _tecla(KEY_SPACE)
	for i in 100:
		if _t.libre:
			break
		await _esperar(0.1)
	_revisar("0. la mina lo despierta y queda de pie en el pozo (%.2f)" % _t.global_position.y, _t.libre and _t.postura == Recluta.Postura.PARADO and _t.global_position.y < -0.4 and _t.global_position.y > -0.8)
	_revisar("0. ya suben %d" % _m._ataque.todos.size(), _m.paso == Longdon.Paso.OLEADA and _m._ataque.todos.size() == Longdon.OLEADAS[0].size() * 2)


## La espera completa, sin saltearla.
func _comienzo() -> void:
	Engine.time_scale = 1.0
	_abrir("res://escenas/longdon.tscn")
	_m = _escena as Longdon
	_t = _jugador as Combatiente
	var dicho: Array[String] = []
	_m._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto: dicho.append(quien + ": " + texto))
	await _esperar(9.0)
	var beto := _m._companeros[0]
	var ramon := _m._companeros[1]
	_revisar("0. Beto y Ramón están en el pozo con él", [beto, ramon].all(func(c: Companero) -> bool: return c.global_position.distance_to(_t.global_position) < 2.0))
	_revisar("0. tiemblan", beto._soldado.position != Vector3.ZERO)
	_revisar("0. no hay nadie atacando", _m._ataque.vivos.is_empty())
	var segundos := 9.0
	while not _t.libre and segundos < 70.0:
		await _esperar(0.25)
		segundos += 0.25
	print("   ", dicho, " dura ", segundos)
	_revisar("0. hablan bajito y después estalla", dicho.size() >= 10 and dicho.has("Ramón: No se oye nada.") and dicho.any(func(l: String) -> bool: return l.contains("mina")))
	_revisar("0. queda libre y parado (%.2f)" % _t.global_position.y, _t.libre and _t.postura == Recluta.Postura.PARADO and _t.global_position.y > -0.8 and _t.global_position.y < -0.4)
	await _esperar(5.0)
	_revisar("0. los dos llegaron a sus puestos", [beto, ramon].all(func(c: Companero) -> bool: return Vector2(c.global_position.x - c.puestos[0].x, c.global_position.z - c.puestos[0].z).length() < 0.6))


func _mouse(boton: MouseButton, si: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = boton
	evento.pressed = si
	Input.parse_input_event(evento)


func _clic(segundos := 0.05) -> void:
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _esperar(segundos)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _esperar(0.15)


## Apunta el ojo justo a ese punto, sin transición.
func _apuntar_a(punto: Vector3) -> void:
	var d := punto - _t._ojos.global_position
	_t.rotation.y = atan2(-d.x, -d.z)
	_t._ojos.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await get_tree().physics_frame


func _a_la_vista() -> Array[Britanico]:
	return _m._ataque.vivos.filter(func(b: Britanico) -> bool: return _m._ataque.se_ve(_t._ojos.global_position, b.global_position + Vector3.UP * 0.8))


## Los tres pelean al lado de Martín, que esta vez no tira ni se cubre.
func _companeros() -> void:
	var ellos := _m._companeros
	var dicho: Array[String] = []
	_m._dialogo.linea.connect(func(quien: String, texto: String) -> void: dicho.append(quien + ": " + texto))
	_revisar("5. la tabla de gritos no tiene errores", _m._dialogo.tabla.errores.is_empty())
	_revisar("5. Beto, Ramón y Sosa están en sus puestos", ellos.map(func(c: Companero) -> String: return c.nombre) == ["Beto", "Ramón", "Sosa"] and ellos.all(func(c: Companero) -> bool: return c.global_position.distance_to(_t.global_position) < 9.0))
	var tiraron := {}
	var recargaron := false
	for i in 800:
		if i >= 400 and recargaron:
			break
		_t.vida = Combatiente.VIDA
		await _esperar(0.1)
		for c in ellos:
			tiraron[c.nombre] = maxi(tiraron.get(c.nombre, 0), c._tirados)
			recargaron = recargaron or c.recargando()
	var bajas: int = ellos.reduce(func(suma: int, c: Companero) -> int: return suma + c.bajas, 0)
	print("   tiros ", tiraron, " bajas ", bajas, " quedan ", _m._ataque.vivos.size())
	_revisar("5. tiran los tres", tiraron.values().all(func(n: int) -> bool: return n >= 5))
	_revisar("5. recargan", recargaron)
	_revisar("5. ayudan, pero solos no ganan la oleada", _m.oleada == 0 and bajas < 7)
	# Uno se mete por un costado que Martín no mira
	_m._gritos._dicho.clear()
	dicho.clear()
	_t.rotation.y = -0.9
	for b in _m._ataque.vivos:
		b.remove_meta("avisado")
		b.set_physics_process(false)
		b.global_position = Vector3(-14, _m._ataque.suelo_en(Vector3(-14, 0, -14)), -14)
	await _esperar(9.0)
	print("   ", dicho, " ola ", _m.oleada)
	_revisar("5. le avisan que vienen por la izquierda", dicho.any(func(l: String) -> bool: return l.to_lower().contains("izquierda")) and not dicho.any(func(l: String) -> bool: return l.to_lower().contains("derecha")))
	dicho.clear()
	ellos[1].herir(300.0)
	await _esperar(0.3)
	_revisar("5. a Ramón le dan y grita", ellos[1].herido() and dicho.any(func(l: String) -> bool: return l.begins_with("Ramón: ¡Me dieron!")))
	await _esperar(Companero.SEGUNDOS_HERIDO + 1.0)
	_revisar("5. y vuelve a pelear", not ellos[1].herido())
	# Reiniciar la oleada mientras apuntan
	for i in 3:
		await _esperar(3.0)
		_m._ataque.limpiar()
		_m._mandar_oleada()
	await _esperar(3.0)
	_revisar("5. siguen tirando después de empezar de nuevo", ellos.all(func(c: Companero) -> bool: return c.is_physics_processing()))
	var antes := ellos[2].global_position
	var otro := ellos[2].puestos[1 - ellos[2]._cual]
	ellos[2].cambiar_de_puesto()
	await _esperar(9.0)
	_revisar("5. Sosa corre al otro lado (%.1f m)" % antes.distance_to(ellos[2].global_position), antes.distance_to(ellos[2].global_position) > 12.0 and otro.distance_to(Vector3(ellos[2].global_position.x, 0, ellos[2].global_position.z)) < 0.6)


func _fusil() -> void:
	_m._ataque.limpiar()
	var antes := _t._ojos.rotation.x
	_t._solto = true
	await _clic()
	_revisar("1. un clic, un tiro (%d)" % _t.arma.cartuchos, _t.arma.cartuchos == 19)
	_revisar("1. la vista sube con el retroceso", _t._ojos.rotation.x > antes)
	await _tecla(KEY_B)
	await _clic(0.5)
	_revisar("1. en ráfaga tira seguido (%d)" % _t.arma.cartuchos, _t.arma.cartuchos <= 14 and _t.arma.cartuchos >= 11)
	await _tecla(KEY_B)
	var quedaban := _t.arma.cartuchos
	await _tecla(KEY_R)
	await _esperar(3.0)
	_revisar("1. recargar gasta de la reserva (%d | %d)" % [_t.arma.cartuchos, _t.reserva], _t.arma.cartuchos == 20 and _t.reserva == 100 - (20 - quedaban))
	_t.trabar()
	await _esperar(0.2)
	await _clic()
	_revisar("1. trabado no tira", _t.arma.cartuchos == 20 and _m._tablero._cartuchos.text == "Trabado")
	await _tecla(KEY_R)
	await _esperar(1.6)
	_revisar("1. con R se destraba (%d)" % _t.arma.cartuchos, not _t.trabado and _t.arma.cartuchos == 19)
	await _tecla(KEY_CTRL)
	await _esperar(0.6)
	_revisar("1. agachado", _t.postura == Recluta.Postura.AGACHADO)
	await _tecla(KEY_CTRL)
	await _esperar(0.6)
	_apretar(KEY_Q, true)
	await _esperar(0.6)
	_revisar("1. con Q se asoma (%.2f)" % _t.asomado(), _t.asomado() < -0.5)
	_apretar(KEY_Q, false)
	_t.reserva = 0
	_t.granadas = 0
	var caja: CajaMunicion = _m.get_node("CajonPozoMunicion")
	await _esperar(0.6)
	await _mirar_a(caja.global_position)
	print("   ", _cartel.text, " ", _t.enfocado(), " ojo ", _t._ojos.global_position, " caja ", caja.global_position)
	await _tecla(KEY_E)
	_revisar("1. el cajón del pozo repone (%d y %d)" % [_t.reserva, _t.granadas], _t.reserva == 100 and _t.granadas == 4)


## Martín, invencible, juega las tres oleadas apuntando bien. Mira además cómo se mueven ellos.
func _oleadas() -> void:
	var a := _m._ataque
	_revisar("2. hay rocas donde esconderse (%d)" % a._rocas.size(), a._rocas.size() > 40)
	var visto := {"tiros": 0, "cubiertos": 0, "corren_juntos": 0, "tiran": 0, "izquierda": false, "derecha": false, "cerca": 99.0, "maximo": 0}
	Sonidos.sono.connect(func(archivo: String, _d: float, _tono: float) -> void: visto["silba"] = visto.get("silba", 0) + (1 if archivo.begins_with("bala_silba") else 0))
	_t.herido.connect(func(_d: Vector3) -> void: visto["aciertos"] = visto.get("aciertos", 0) + 1)
	var dejar := 25.0
	var reloj := 0.0
	var ultima := -1
	var tiros_mios := 0
	var fallidos := 0
	while _m.oleada < Longdon.OLEADAS.size() and reloj < 330.0:
		_t.vida = Combatiente.VIDA
		if _m.oleada != ultima:
			ultima = _m.oleada
			dejar = 25.0
			print("   oleada %d a los %.0f s" % [ultima + 1, reloj])
		for b in a.vivos:
			visto["tiran"] = maxi(visto["tiran"], a._tirando.size())
			visto["cubiertos"] += 1 if b.estado == Britanico.Estado.CUBIERTO else 0
			visto["corren_juntos"] += 1 if b.corriendo() and b.companero.vivo() and b.companero.corriendo() else 0
			visto["cerca"] = minf(visto["cerca"], b.global_position.distance_to(_t.global_position))
			visto["izquierda"] = visto["izquierda"] or b.global_position.x < -7.0 and b.global_position.z > -30
			visto["derecha"] = visto["derecha"] or b.global_position.x > 7.0 and b.global_position.z > -30
			visto["tiros"] = maxi(visto["tiros"], b._tirados)
		await _esperar(0.1)
		reloj += 0.1
		if _m.paso == Longdon.Paso.OLEADA:
			dejar -= 0.1
		if dejar > 0.0 or a.vivos.is_empty():
			continue
		var blancos := _a_la_vista()
		if blancos.is_empty():
			if dejar < -25.0:
				# Quedó uno bien escondido: una granada encima
				a.explotar(a.vivos[0].global_position, 5.0)
				fallidos += 1
				dejar = -15.0
			continue
		var b := blancos[0]
		await _apuntar_a(b.global_position + Vector3.UP * 0.85)
		_t.punteria = 1.0
		_t._limpios = 0
		_t.arma.cartuchos = 20
		_t._levantado = 0.0
		await _clic()
		tiros_mios += 1
	print("   ", visto, " tiros míos ", tiros_mios, " escondidos ", fallidos, " en ", reloj)
	_revisar("2. pasó las tres oleadas (%d)" % _m.oleada, _m.oleada == Longdon.OLEADAS.size())
	_revisar("2. cayeron todos (%d)" % a.todos.size(), a.todos.size() == 88 and a.todos.all(func(b: Britanico) -> bool: return not b.vivo()))
	_revisar("2. a los británicos se les tira y se les pega", tiros_mios > 10)
	_revisar("2. ellos también tiran, y silban", visto["tiros"] >= 3 and visto.get("silba", 0) > 5)
	_revisar("2. y le aciertan alguna vez (%d)" % visto.get("aciertos", 0), visto.get("aciertos", 0) > 0)
	_revisar("2. nunca tiran más de %d a la vez" % _m._ataque.tiran_a_la_vez, visto["tiran"] <= _m._ataque.tiran_a_la_vez)
	_revisar("2. avanzan de a uno por pareja", visto["corren_juntos"] == 0)
	_revisar("2. rodean por los dos lados", visto["izquierda"] and visto["derecha"])
	_revisar("2. se acercan sin meterse en el pozo (%.1f m)" % visto["cerca"], visto["cerca"] > 6.0 and visto["cerca"] < 22.0)
	_revisar("2. quedaron apoyados en el suelo", a.todos.all(func(b: Britanico) -> bool: return absf(b.global_position.y - a.suelo_en(b.global_position)) < 0.1))


## Los ingleses que quedan heridos: no pelean ni cuentan, se arrastran o piden ayuda, y al final se quedan quietos.
func _quedan_heridos() -> void:
	seed(4)
	_t.invulnerable = true
	var a := _m._ataque
	a.limpiar()
	_m._mandar_oleada()
	await _esperar(5.0)
	var eran := a.vivos.size()
	var caidos: Array[Britanico] = []
	var visto := {}
	for b: Britanico in a.vivos.duplicate():
		if caidos.size() < 3 and b._entra_acostado(b.global_position):
			b.estado = Britanico.Estado.CORRE
			var iba := b._puede_quedar_herido()
			while not iba:
				iba = b._puede_quedar_herido()
			b.estado = Britanico.Estado.CAIDO
			b.collision_layer = 0
			b._quedar_herido()
			b.cayo.emit(b)
			caidos.append(b)
	_revisar("8. quedan heridos y no cuentan (%d de %d)" % [caidos.size(), eran], caidos.size() == 3 and a.vivos.size() == eran - 3 and caidos.all(func(b: Britanico) -> bool: return not b.vivo()))
	a.set_physics_process(false)
	var estaban := caidos.map(func(b: Britanico) -> Vector3: return b.global_position)
	var segundos := 0.0
	while segundos < 45.0 and not caidos.all(func(b: Britanico) -> bool: return b._soldado.quieto()):
		await _esperar(0.25)
		segundos += 0.25
		for b in caidos:
			visto[b._soldado.pena()] = true
	var corrio := 0.0
	for i in caidos.size():
		corrio = maxf(corrio, caidos[i].global_position.distance_to(estaban[i]))
	print("   ", visto.keys(), " se arrastró ", corrio)
	_revisar("8. se retuercen y después se quedan quietos (%.0f s)" % segundos, visto.keys().all(func(p: String) -> bool: return p.trim_suffix("2") in Britanico.MANERAS) and segundos > 10.0 and segundos < 45.0)
	_revisar("8. siguen apoyados en el suelo", caidos.all(func(b: Britanico) -> bool: return absf(b.global_position.y - a.suelo_en(b.global_position)) < 0.1))


func _herido() -> void:
	var a := _m._ataque
	_t.herir(30.0, _t.global_position + Vector3(10, 0, 0))
	await _esperar(0.3)
	_revisar("3. un tiro lo lastima y se ve en los bordes (%.0f)" % _t.vida, _t.vida <= 70.0 and _m._tablero._borde.modulate.a > 0.2)
	a.limpiar()
	await _esperar(8.0)
	_revisar("3. si nadie le pega se repone (%.0f)" % _t.vida, _t.vida > 95.0)
	_t.herir(200.0, _t.global_position + Vector3(0, 0, -10))
	await _esperar(0.5)
	_revisar("3. cae", not _t.en_pie() and not _t.libre)
	await _esperar(7.0)
	_revisar("3. y vuelve a la misma oleada con todo (%.0f, %d)" % [_t.vida, a.todos.size()], _t.vida > 60.0 and _t.libre and _m.oleada == 0 and a.todos.size() == Longdon.OLEADAS[0].size() * 2 and _t.postura == Recluta.Postura.PARADO)
	# Sin moverse ni tirar, ¿cuánto aguanta de pie? ¿Y agachado?
	for agachado: bool in [false, true]:
		await _esperar(0.5)
		a.limpiar()
		_t.reponer()
		_m._mandar_oleada()
		if agachado:
			await _tecla(KEY_CTRL)
		var aguanta := 0.0
		var menos := 100.0
		while _t.en_pie() and aguanta < 60.0:
			await _esperar(0.1)
			aguanta += 0.1
			menos = minf(menos, _t.vida)
		if agachado:
			_revisar("3. agachado atrás del parapeto aguanta más (%.0f s, vida mínima %.0f)" % [aguanta, menos], aguanta > 40.0)
		else:
			_revisar("3. parado sin hacer nada lo voltean (%.0f s)" % aguanta, aguanta > 10.0 and aguanta < 60.0)
			await _esperar(7.0)


func _granada() -> void:
	var a := _m._ataque
	var pareja: Array[Britanico] = [a.vivos[0], a.vivos[1]]
	for i in 2:
		pareja[i].global_position = Vector3(i * 1.5, a.suelo_en(Vector3(i * 1.5, 0, -20)), -20)
		pareja[i].set_physics_process(false)
	await _apuntar_a(pareja[0].global_position)
	for i in 4:
		_t._ojos.rotation.x = -0.15 + i * 0.08
		_t.lanzo.connect(func(g: Granada) -> void: g.exploto.connect(func(d: Vector3) -> void: print("   cayó a %.1f m, en " % d.distance_to(pareja[0].global_position), d)), CONNECT_ONE_SHOT)
		await _tecla(KEY_G)
		await _esperar(4.8)
		if not pareja[0].vivo() and not pareja[1].vivo():
			break
	_revisar("4. una granada alcanza a los dos (quedan %d granadas)" % _t.granadas, not pareja[0].vivo() and not pareja[1].vivo())
	var cerca := a.vivos[0]
	cerca.set_physics_process(false)
	cerca.global_position = _t.global_position + Vector3(0, 0, -1.3)
	cerca.reset_physics_interpolation()
	await get_tree().physics_frame
	await _apuntar_a(cerca.global_position + Vector3.UP * 0.9)
	await _tecla(KEY_V)
	await _esperar(0.7)
	_revisar("4. un culatazo de cerca lo tira", not cerca.vivo())


## Va por el camino que calcula el juego, con W, como un jugador. Devuelve los segundos que tardó.
func _ir_a(meta: Vector3, cerca: float) -> float:
	var a := _m._ataque
	var tardo := 0.0
	var golpes := 0.0
	var trabado := 0.0
	var antes := _t.global_position
	_apretar(KEY_W, true)
	while Vector2(_t.global_position.x - meta.x, _t.global_position.z - meta.z).length() > cerca and tardo < 60.0 and _m.paso == Longdon.Paso.RESCATE:
		var camino := a.camino(_t.global_position, meta)
		var punto := camino[0]
		for p in camino:
			punto = p
			if Vector2(p.x - _t.global_position.x, p.z - _t.global_position.z).length() > 0.25:
				break
		var d := punto - _t.global_position
		_t.rotation.y = atan2(-d.x, -d.z)
		for i in 6:
			await get_tree().physics_frame
		tardo += 0.1
		# Para medir cuánto le pegan sin que lo volteen
		golpes += Combatiente.VIDA - _t.vida
		_t.vida = Combatiente.VIDA
		trabado = trabado + 0.1 if _t.global_position.distance_to(antes) < 0.02 else 0.0
		if trabado > 0.6:
			print("   trabado en ", _t.global_position)
			await _tecla(KEY_SPACE)
			trabado = 0.0
		antes = _t.global_position
	_apretar(KEY_W, false)
	print("   le sacaron %.1f vidas en %.0f s" % [golpes / Combatiente.VIDA, tardo])
	return tardo


func _rescate() -> void:
	var a := _m._ataque
	var ramon := _m._ramon
	a.limpiar()
	_m.oleada = 3
	_m._baja_ramon()
	for i in 200:
		_t.vida = Combatiente.VIDA
		await _esperar(0.1)
		if _m.paso == Longdon.Paso.RESCATE:
			break
	_revisar("6. Ramón baja y queda herido (%.1f m)" % ramon.global_position.distance_to(_t.global_position), _m.paso == Longdon.Paso.RESCATE and not ramon.vivo() and ramon.global_position.distance_to(Vector3(8.3, ramon.global_position.y, -18.0)) < 0.7)
	_revisar("6. suben cuatro más", a.vivos.size() == 4)
	# Si le dan en el camino, la vuelve a empezar
	_t.herir(500.0, Vector3.ZERO)
	await _esperar(7.0)
	_revisar("6. si cae, Ramón sigue ahí", _t.en_pie() and _m.paso == Longdon.Paso.RESCATE and not ramon.vivo() and a.vivos.size() == 4 and is_instance_valid(_m._herido))
	# Del pozo se sale por la rampa de atrás
	_t.rotation.y = PI
	_apretar(KEY_W, true)
	await _esperar(2.2)
	_apretar(KEY_W, false)
	_revisar("6. sale del pozo por atrás", _t.global_position.z > 2.2)
	var ida := await _ir_a(ramon.global_position, 1.1)
	await _mirar_a(ramon.global_position + Vector3.UP * 0.3)
	_revisar("6. llega hasta él en %.0f s: %s" % [ida, _cartel.text], _cartel.visible and _cartel.text == "E   Levantar a Ramón")
	await _tecla(KEY_E)
	_revisar("6. lo lleva del hombro", _t.lleva == ramon and _t.arma.cartuchos == 20)
	await _tecla(KEY_G)
	await _tecla(KEY_R)
	await _tecla(KEY_CTRL)
	_revisar("6. sin granadas, sin recargar y sin agacharse", not _t.recargando() and _t.granadas > 0 and _t._lanzando == 0.0 and _t.postura == Recluta.Postura.PARADO)
	await _clic()
	_revisar("6. tira con una mano", _t.arma.cartuchos == 19)
	var vuelta := await _ir_a(_m._pozo, Longdon.A_SALVO)
	await _esperar(0.2)
	_revisar("6. vuelve en %.0f s y lo deja" % vuelta, vuelta > ida and _m.paso == Longdon.Paso.FIN and not _t.lleva)
	await _esperar(20.0)
	_revisar("6. seis años antes, y sigue en La Plata", _titulo.text == "Seis años antes" and (_m.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).visible)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Camina hasta ahí por el camino del juego, corriendo. Devuelve los segundos que tardó.
func _correr_a(meta: Vector3, cerca: float) -> float:
	var tardo := 0.0
	var trabado := 0.0
	_apretar(KEY_SHIFT, true)
	_apretar(KEY_W, true)
	while Vector2(_t.global_position.x - meta.x, _t.global_position.z - meta.z).length() > cerca and tardo < 40.0:
		var punto := meta
		for p in _m._ataque.camino(_t.global_position, meta):
			punto = p
			if Vector2(p.x - _t.global_position.x, p.z - _t.global_position.z).length() > 0.25:
				break
		var d := punto - _t.global_position
		_t.rotation.y = atan2(-d.x, -d.z)
		var antes := _t.global_position
		await _esperar(0.1)
		tardo += 0.1
		_t.vida = Combatiente.VIDA
		trabado = trabado + 0.1 if _t.global_position.distance_to(antes) < 0.02 else 0.0
		if trabado > 0.6:
			print("   trabado en ", _t.global_position)
			await _tecla(KEY_SPACE)
			trabado = 0.0
	_apretar(KEY_W, false)
	_apretar(KEY_SHIFT, false)
	await _esperar(0.3)
	return tardo


## Del puesto de la MAG se sale por atrás.
func _salir_del_puesto() -> void:
	var d := Vector3(5.4, 0, -3.3) - _t.global_position
	_t.rotation.y = atan2(-d.x, -d.z)
	_apretar(KEY_W, true)
	await _esperar(1.0)
	_apretar(KEY_W, false)


## La segunda oleada entera: corre a la MAG, tira, se queda sin cinta, la va a buscar y vuelve.
func _mag() -> void:
	var a := _m._ataque
	var mag := _m._mag
	var beto := _m._companeros[0]
	var dicho: Array[String] = []
	_m._dialogo.linea.connect(func(quien: String, texto: String) -> void: if texto: dicho.append(quien + ": " + texto))
	for i in 200:
		for b: Britanico in a.vivos.duplicate():
			if _m.oleada == 0 and _m.paso == Longdon.Paso.OLEADA:
				b.lastimar(500.0, _t.global_position)
		await _esperar(0.1)
		if _objetivo.text.contains("Corré a la ametralladora"):
			break
	_revisar("7. en el respiro lo mandan a la MAG", _objetivo.text.contains("Corré a la ametralladora") and dicho.has("Sosa: ¡Martín! ¡A la MAG, a la derecha!"))
	_revisar("7. la MAG está apoyada en las piedras (%.2f del suelo)" % (mag.global_position.y - mag._piso), mag.global_position.y - mag._piso > 0.45 and mag.global_position.y - mag._piso < 1.1)
	_t.rotation.y = PI
	_apretar(KEY_W, true)
	await _esperar(2.2)
	_apretar(KEY_W, false)
	var tardo := await _correr_a(mag.global_position + Vector3(0.2, 0, 0.9), 0.35)
	await _mirar_a(mag.global_position)
	_revisar("7. llega en %.0f s: %s" % [tardo, _cartel.text], _cartel.visible and _cartel.text == "E   Agarrar la ametralladora")
	if tardo > 30.0:
		print("   quedó en ", _t.global_position, " la MAG en ", mag.global_position, " camino ", a.camino(_t.global_position, mag.global_position + Vector3(0.2, 0, 0.9)))
		return
	await _tecla(KEY_E)
	await _esperar(0.6)
	_revisar("7. la agarra y no camina", _t.montada == mag and _t.arma.id == "mag" and _t.postura == Recluta.Postura.AGACHADO)
	_revisar("7. y empieza la oleada (%d)" % a.vivos.size(), _m.paso == Longdon.Paso.OLEADA and a.vivos.size() == Longdon.OLEADAS[1].size() * 2)
	var lugar := _t.global_position
	_apretar(KEY_W, true)
	await _esperar(0.5)
	_apretar(KEY_W, false)
	_revisar("7. la W no lo mueve", _t.global_position.distance_to(lugar) < 0.15)
	_t.mirar(Vector2(-1.8, 0))
	_revisar("7. no puede girarla para atrás (%.2f)" % _t.rotation.y, _t.rotation.y < 1.0 and _t.rotation.y > 0.8)
	await _esperar(6.0)
	_revisar("7. Beto está a su lado, con las manos en la cinta (%.2f m)" % beto.global_position.distance_to(_t.global_position), beto.alimentando() and beto.global_position.distance_to(_t.global_position) < 1.2 and beto._manos.fuerza == 1.0)
	_revisar("7. Ramón pasó al puesto de Beto", Vector2(_m._ramon.global_position.x + 2.95, _m._ramon.global_position.z + 3.15).length() < 0.8)
	# Tira de verdad hasta quedarse sin cinta
	var tiros := {"n": 0}
	_t.paso_un_tiro.connect(func(_d: Vector3, _h: Vector3) -> void: tiros.n += 1)
	var bajas_antes := a.todos.filter(func(b: Britanico) -> bool: return not b.vivo()).size()
	var reloj := 0.0
	var cambio := false
	var maximo := 0
	while not mag.vacia() and reloj < 60.0:
		_t.vida = Combatiente.VIDA
		cambio = cambio or mag.cargando()
		maximo = maxi(maximo, a.vivos.size())
		var blancos := _a_la_vista().filter(func(b: Britanico) -> bool: return absf(angle_difference(0.0, atan2(-(b.global_position - _t.global_position).x, -(b.global_position - _t.global_position).z))) < 0.9)
		if blancos:
			await _apuntar_a((blancos[0] as Britanico).global_position + Vector3.UP * 0.8)
		_mouse(MOUSE_BUTTON_LEFT, true)
		await _esperar(0.35)
		reloj += 0.35
	_mouse(MOUSE_BUTTON_LEFT, false)
	var cayeron := a.todos.filter(func(b: Britanico) -> bool: return not b.vivo()).size() - bajas_antes
	print("   ", tiros.n, " tiros en ", reloj, " s, cayeron ", cayeron, ", a la vez ", maximo, " ", dicho)
	_revisar("7. tira dos cintas de 100 (%d) y Beto cambió la cinta" % tiros.n, tiros.n >= 195 and tiros.n <= 200 and cambio)
	_revisar("7. frena a muchos (%d)" % cayeron, cayeron >= 5)
	await _esperar(0.5)
	_revisar("7. sin cinta vuelve al fusil", not _t.montada and _t.arma.id == "l1a1" and _objetivo.text.contains("Buscá las cintas"))
	_revisar("7. Beto agarra su fusil", not beto.alimentando())
	await _salir_del_puesto()
	var ida := await _correr_a(_m._cintas.global_position + Vector3(0.5, 0, 0.9), 0.5)
	await _mirar_a(_m._cintas.global_position + Vector3.UP * 0.25)
	_revisar("7. cruza en %.0f s: %s" % [ida, _cartel.text], _cartel.visible and _cartel.text == "E   Agarrar las cintas de la MAG")
	await _tecla(KEY_E)
	await _esperar(0.8)
	_revisar("7. las lleva: " + _objetivo.text, _t.has_meta("cintas") and _objetivo.text.contains("Llevale las cintas a Beto"))
	await _correr_a(mag.global_position + Vector3(0.2, 0, 0.9), 0.35)
	await _mirar_a(mag.global_position)
	await _tecla(KEY_E)
	await _esperar(5.0)
	_revisar("7. Beto pone la cinta y vuelve a tirar (%d, %d más)" % [mag.arma.cartuchos, mag.cintas], _t.montada == mag and mag.arma.cartuchos == 100 and mag.cintas == 3)
	await _tecla(KEY_E)
	await _esperar(0.5)
	_revisar("7. con E la suelta", not _t.montada and _t.postura == Recluta.Postura.PARADO)
	# Si cae en la MAG, vuelve al pozo y la MAG está lista
	await _mirar_a(mag.global_position)
	await _tecla(KEY_E)
	_t.herir(500.0, Vector3(0, 0, -20))
	await _esperar(7.0)
	_revisar("7. si cae, empieza de nuevo la oleada", _t.en_pie() and _t.libre and not _t.montada and _m.oleada == 1 and a.vivos.size() == Longdon.OLEADAS[1].size() * 2 and mag.arma.cartuchos == 100 and _t.global_position.distance_to(_m._pozo) < 1.0)
