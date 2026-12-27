extends Prueba
## "Los que quedan", escena 2, con teclas simuladas: la música que se corta con la primera explosión, la lata, el valle, el fusil y el salto con Espacio.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_noche.tscn

const ESCENA := "res://escenas/la_noche_cambia.tscn"

var _n: LaNocheCambia
var _dichas: Array[String] = []
var _sonaron: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sonidos.sono.connect(func(archivo: String, _lejos: float, _tono: float) -> void: _sonaron.append(archivo))
	_abrir(ESCENA)
	_n = _escena as LaNocheCambia
	_n._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto]))
	_revisar("empieza en calma, con la lata prendida y sin música", _n.momento == LaNocheCambia.Momento.CALMA and not _n._musica.playing)
	_revisar("Beto hace un chiste y entra la música", await _hasta(func() -> bool: return _n._musica.playing, 40.0))
	_revisar("la primera explosión", await _hasta(func() -> bool: return _n.momento == LaNocheCambia.Momento.PRIMERA, 60.0) and _n._musica.playing)
	_sonaron.clear()
	_revisar("con el resplandor se corta la música", await _hasta(func() -> bool: return _lejano() != null, 8.0) and not _n._musica.playing)
	var cuando := _tiempo
	_revisar("el estampido llega después", await _hasta(func() -> bool: return _sonaron.any(func(s: String) -> bool: return s.contains("explosion_lejos")), 5.0) and _tiempo - cuando > 1.5)
	print("tarda %.1f segundos" % (_tiempo - cuando))
	_revisar("la radio: varias voces encima", await _hasta(func() -> bool: return Sonidos.sonando(&"radio_voces"), 40.0))
	_revisar("y después nadie contesta", await _hasta(func() -> bool: return not Sonidos.sonando(&"radio_voces"), 40.0))
	_revisar("una bengala", await _hasta(func() -> bool: return Bengala.alumbrando() > 0.8, 30.0))
	_revisar("Martín se puede mover", await _hasta(func() -> bool: return _jugador.libre, 30.0) and not _n._gente["Martín"].visible)
	print("a los %.0f segundos" % _tiempo)
	await _esperar(1.5)
	_revisar("tiene que tapar la lata", _se_ve_objetivo("Tapá la lata: se ve de lejos"))
	await _mirar_a(_n._tapar.global_position)
	_revisar("aparece el cartel", await _hasta(func() -> bool: return _cartel.visible and _cartel.text.contains("Tapar las brasas"), 4.0))
	await _tecla(KEY_E)
	_revisar("la lata queda tapada", await _hasta(func() -> bool: return _n._brasas.vivas < 0.05, 4.0))
	_revisar("Sosa lo manda a mirar", await _hasta(func() -> bool: return _n.momento == LaNocheCambia.Momento.VALLE and _jugador.libre, 20.0))
	for donde in LaNocheCambia.CAMINO:
		await _caminar_hasta(Vector3(donde.x, 0, donde.y))
		print("  va por %.1f, %.1f" % [_jugador.global_position.x, _jugador.global_position.z])
	_revisar("llega caminando al pozo", Vector2(_jugador.global_position.x, _jugador.global_position.z).length() < 0.5)
	await _caminar_hasta(Vector3(0, 0, -6))
	_revisar("no se puede ir del pozo hacia el valle (%.1f)" % _jugador.global_position.z, _jugador.global_position.z > -1.4)
	await _poner_en(_n._piso(0, 0, 0.05))
	await _mirar_a(_n._mirar.global_position)
	_revisar("aparece el cartel del valle", await _hasta(func() -> bool: return _cartel.visible and _cartel.text.contains("Mirar el valle"), 4.0))
	await _tecla(KEY_E)
	_revisar("los ve abajo", await _hasta(func() -> bool: return _dichas.has("Martín: ¡Hay gente abajo!"), 15.0) and _n._abajo.all(func(s: Soldado) -> bool: return s.visible))
	_revisar("y a la bengala siguiente no están", await _hasta(func() -> bool: return _dichas.has("Martín: No están. Ya no están."), 40.0) and _n._abajo.all(func(s: Soldado) -> bool: return not s.visible))
	_revisar("una explosión de cerca lo aturde", await _hasta(func() -> bool: return Sonidos._sordera > 0.9, 20.0))
	_revisar("vuelve a moverse", await _hasta(func() -> bool: return _jugador.libre, 20.0))
	var camino := LaNocheCambia.CAMINO.duplicate()
	camino.reverse()
	for donde: Vector2 in camino:
		await _caminar_hasta(Vector3(donde.x, 0, donde.y))
		print("  vuelve por %.1f, %.1f" % [_jugador.global_position.x, _jugador.global_position.z])
	_revisar("Ramón y Beto se cubren la cabeza", _se_cubre("Ramón") and _se_cubre("Beto"))
	await _mirar_a(_n._agarrar.global_position)
	_revisar("aparece el cartel del fusil", await _hasta(func() -> bool: return _cartel.visible and _cartel.text.contains("Agarrar el fusil"), 4.0))
	await _tecla(KEY_E)
	_revisar("Beto le habla a Ramón y él no contesta", await _hasta(func() -> bool: return _dichas.has("Beto: Ramón. Ramón, mirame."), 25.0))
	_revisar("termina y sigue en el repliegue", await _hasta(func() -> bool: return (_n.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 90.0) and _n._pantalla._siguiente == LaNocheCambia.DESPUES)
	_revisar("con el título", _titulo.text == "Esa noche subieron.")
	_revisar("Ramón no volvió a decir nada", _dichas.slice(_dichas.find("Beto: Ramón. Ramón, mirame.")).all(func(d: String) -> bool: return not d.begins_with("Ramón:")))
	print("dura %.0f segundos" % _tiempo)
	await _con_espacio()
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


## Con Espacio se llega enseguida a cada tramo que se juega, y al final.
func _con_espacio() -> void:
	_abrir(ESCENA)
	_n = _escena as LaNocheCambia
	var desde := _tiempo
	await _esperar(1.2)
	await _tecla(KEY_SPACE)
	_revisar("con Espacio, Martín se mueve enseguida (%.0f s)" % (_tiempo - desde), await _hasta(func() -> bool: return _jugador.libre, 25.0) and not _n._musica.playing)
	_revisar("y la cámara es la de sus ojos", get_viewport().get_camera_3d() == _jugador.camara())
	_n._tapar.usar()
	await _hasta(func() -> bool: return _n._mirar.habilitado and _jugador.libre, 20.0)
	_n._mirar.usar()
	await _esperar(1.0)
	await _tecla(KEY_SPACE)
	_revisar("saltea lo del valle", await _hasta(func() -> bool: return _n._agarrar.habilitado and _jugador.libre, 25.0))
	_n._agarrar.usar()
	await _hasta(func() -> bool: return _n.momento == LaNocheCambia.Momento.FIN, 10.0)
	await _esperar(2.0)
	await _tecla(KEY_SPACE)
	_revisar("y llega al final", await _hasta(func() -> bool: return _n.terminado, 20.0))


func _se_cubre(quien: String) -> bool:
	var c := _n._gente[quien].cuerpo
	var arriba := c.hueso("head").origin
	return c.muneca("l").origin.y > arriba.y and c.muneca("r").origin.y > arriba.y


func _lejano() -> FuegoLejano:
	for n in _n.get_children():
		if n is FuegoLejano:
			return n
	return null


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
