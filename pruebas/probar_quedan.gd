extends Prueba
## "Los que quedan", escena 1, con teclas simuladas: los diálogos del autor, la cara y el cuerpo que se mueven, la radio, y el salto con Espacio.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_quedan.tscn

const DEL_AUTOR: Array[String] = [
	"Beto: ¿Sabés qué es lo primero que voy a hacer cuando vuelva?", "Martín: ¿Qué?", "Beto: Voy a dormir tres días seguidos.", "Martín: Sos un vago.",
	"Beto: Y vos vas a visitar a tu vieja, ¿no?", "Martín: Sí. Hace mucho que no la veo.", "Beto: Entonces tenemos que volver.",
	"Ramón: Sosa... ¿vos creés que vamos a salir de esta?", "Sosa: No sé, Ramón. Pero mientras estemos juntos, nadie está solo.", "Ramón: Tengo una carta en la mochila.", "Sosa: ¿Para quién?", "Ramón: Para mi familia.",
]

var _q: LosQueQuedan
var _dichas: Array[String] = []
var _tiempo := 0.0
var _sigue := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_abrir("res://escenas/los_que_quedan.tscn")
	_q = _escena as LosQueQuedan
	_q._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto]))
	_revisar("empieza con el título", await _hasta(func() -> bool: return _titulo.text.contains("LOS QUE QUEDAN"), 5.0) and not _jugador.libre)
	_revisar("dice dónde y cuándo", await _hasta(func() -> bool: return _texto.text.contains("Monte Longdon") and _caja.visible, 15.0))
	_revisar("abre con los cuatro mirando el valle y la bandera", _q._bandera.visible and not _q._brasas.visible)
	_revisar("Ramón no puede dormir: abre los ojos", await _hasta(func() -> bool: return _cara("Ramón").cerrados, 25.0) and await _hasta(func() -> bool: return not _cara("Ramón").cerrados, 25.0))
	_revisar("Beto habla con Martín", await _hasta(func() -> bool: return _q.paso == LosQueQuedan.Paso.BETO, 40.0))
	await _hasta(func() -> bool: return _dichas.size() > 1, 20.0)
	await _se_mueven("mientras charlan")
	_revisar("a Beto se le mueve la boca al hablar", await _mueve_la_boca("Beto"))
	_revisar("llega el recuerdo de 1976", await _hasta(func() -> bool: return _recuerdo() != null, 70.0))
	_revisar("en el recuerdo no hay viento ni luna", await _hasta(func() -> bool: return not _q._luna.visible, 5.0))
	_revisar("vuelve al monte", await _hasta(func() -> bool: return _q._luna.visible, 25.0))
	_revisar("Martín se puede mover", await _hasta(func() -> bool: return _jugador.libre, 25.0) and _se_puede_ver("Martín") == false)
	print("a los %.0f segundos" % _tiempo)
	await _esperar(1.5)
	_revisar("tiene un objetivo", _se_ve_objetivo("Acercate a Sosa y escuchá la radio"))
	await _caminar_hasta(Vector3(5.0, 0, 3.6))
	var p := _jugador.global_position
	_revisar("no atraviesa a los compañeros ni las piedras (%.1f, %.1f)" % [p.x, p.z], p.x < 3.4 and p.y > -0.4)
	await _poner_en(_q._piso(1.75, 3.95, 0.05))
	await _mirar_a(_q._gesto.global_position)
	_revisar("aparece el cartel de la radio", await _hasta(func() -> bool: return _cartel.visible and _cartel.text.contains("Escuchar la radio"), 4.0))
	await _tecla(KEY_E)
	_revisar("Sosa le contesta", await _hasta(func() -> bool: return _nombre.text == "Sosa" and _caja.visible, 8.0))
	_revisar("Ramón y Sosa", await _hasta(func() -> bool: return _q.paso == LosQueQuedan.Paso.RAMON, 60.0) and await _hasta(func() -> bool: return _se_puede_ver("Martín"), 3.0))
	_revisar("el tubo de la radio va en la mano de Sosa", _q._tubo.global_position.distance_to(_q._gente["Sosa"].cuerpo.muneca("r").origin) < 0.25)
	await _hasta(func() -> bool: return _dichas.any(func(d: String) -> bool: return d.contains("carta en la mochila")), 60.0)
	var ramon := _q._gente["Ramón"]
	var mas_cerca := minf(ramon.cuerpo.muneca("l").origin.distance_to(_q._mochila.global_position), ramon.cuerpo.muneca("r").origin.distance_to(_q._mochila.global_position))
	_revisar("Ramón apoya la mano en la mochila (%.2f m)" % mas_cerca, mas_cerca < 0.36)
	_q.sigue.connect(func(a_cual: String) -> void: _sigue = a_cual)
	await _revisar_manos()
	_revisar("termina y sigue en la escena 2", await _hasta(func() -> bool: return _sigue != "", 90.0) and _sigue == LosQueQuedan.SIGUE and ResourceLoader.exists(_sigue))
	print("dura %.0f segundos" % _tiempo)
	var faltan := DEL_AUTOR.filter(func(d: String) -> bool: return d not in _dichas)
	_revisar("se dicen todas las líneas del autor, tal cual %s" % [faltan], faltan.is_empty())
	var orden := DEL_AUTOR.filter(func(d: String) -> bool: return d in _dichas).map(func(d: String) -> int: return _dichas.find(d))
	var parejo := orden.duplicate()
	parejo.sort()
	_revisar("y en su orden", orden == parejo)
	await _con_espacio()
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


## Con Espacio se llega enseguida a moverse, y de ahí al final.
func _con_espacio() -> void:
	_abrir("res://escenas/los_que_quedan.tscn")
	_q = _escena as LosQueQuedan
	var desde := _tiempo
	await _esperar(1.0)
	await _tecla(KEY_SPACE)
	_revisar("con Espacio, Martín se mueve enseguida (%.0f s)" % (_tiempo - desde), await _hasta(func() -> bool: return _jugador.libre, 25.0) and _recuerdo() == null)
	await _esperar(0.5)
	_revisar("y la cámara vuelve a ser la de sus ojos", get_viewport().get_camera_3d() == _jugador.camara())
	_q._gesto.usar()
	await _hasta(func() -> bool: return _q.paso == LosQueQuedan.Paso.RAMON, 60.0)
	await _esperar(2.0)
	await _tecla(KEY_SPACE)
	_revisar("y llega al final", await _hasta(func() -> bool: return _q.terminado, 20.0))


func _se_mueven(cuando: String) -> void:
	var antes := {}
	var recorre := {}
	for i in 90:
		await get_tree().process_frame
		for quien: String in _q._gente:
			var esta: Vector3 = _q._gente[quien].ojos()
			recorre[quien] = recorre.get(quien, 0.0) + (esta.distance_to(antes[quien]) if quien in antes else 0.0)
			antes[quien] = esta
	for quien: String in recorre:
		_revisar("%s no se queda duro %s (%.1f cm en un segundo y medio)" % [quien, cuando, recorre[quien] * 100.0], recorre[quien] > 0.004)


func _mueve_la_boca(quien: String) -> bool:
	await _hasta(func() -> bool: return _nombre.text == quien and _caja.visible, 20.0)
	var maximo := 0.0
	for i in 60:
		await get_tree().process_frame
		for m: MeshInstance3D in _q._gente[quien].find_children("*", "MeshInstance3D", true, false):
			for f in ["A", "E", "O", "Abierta"]:
				var k := m.find_blend_shape_by_name(f)
				if k >= 0:
					maximo = maxf(maximo, m.get_blend_shape_value(k))
	return maximo > 0.15


func _cara(quien: String) -> Cara:
	return _q._gente[quien].cara


func _se_puede_ver(quien: String) -> bool:
	return _q._gente[quien].visible


func _recuerdo() -> Recuerdo:
	for n in _q.get_children():
		if n is Recuerdo and not n.is_queued_for_deletion():
			return n
	return null


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()


## Los dedos se cierran hacia la palma, no para atrás, y una explosión lo encoge.
func _revisar_manos() -> void:
	var c: Actuacion = _q._gente["Beto"].cuerpo
	c.manos("juntas", 0.0)
	var mide := {}
	c.acomodado.connect(func() -> void:
		var e := c.get_skeleton()
		var de := func(n: String) -> Vector3: return e.get_bone_global_pose(e.find_bone(n)).origin
		var largo: Vector3 = (de.call("middle_01_l") - de.call("hand_l")).normalized()
		var palma: Vector3 = largo.cross(de.call("index_01_l") - de.call("pinky_01_l")).normalized()
		for dedo in ["index", "middle", "ring", "pinky"]:
			mide[dedo] = (de.call(dedo + "_03_l") - de.call(dedo + "_01_l") as Vector3).normalized().dot(palma), CONNECT_ONE_SHOT)
	await _esperar(0.1)
	_revisar("los dedos se cierran hacia la palma %s" % [mide], mide.size() == 4 and mide.values().all(func(v: float) -> bool: return v > 0.2))
	c.sobresaltar(1.0)
	await _esperar(0.25)
	_revisar("una explosión lo encoge", c._encoge > 0.9)
	await _esperar(3.0)
	_revisar("y se le pasa", c._encoge < 0.05)
