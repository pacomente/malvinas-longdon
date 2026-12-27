extends Node
## Toca cada botón de la sala de sonidos con el mouse y mide lo que pasa.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_sonidos.tscn

var _bien := 0
var _mal := 0
var _reloj := 0.0
var _sala: SalaDeSonidos
## Cada sonido que salió: archivo, distancia, tono y en qué segundo.
var _oidos: Array[Dictionary] = []
var _temblo := 0.0


func _process(delta: float) -> void:
	_reloj += delta


func _ready() -> void:
	Sonidos.sono.connect(func(a: String, d: float, t: float) -> void: _oidos.append({"archivo": a, "distancia": d, "tono": t, "cuando": _reloj}))
	Sonidos.temblo.connect(func(f: float) -> void: _temblo = f)
	_tabla()
	_sala = (load("res://escenas/sala_de_sonidos.tscn") as PackedScene).instantiate()
	add_child(_sala)
	await _pasar(0.3)
	_revisar("el viento suena desde el principio", Sonidos.sonando(&"viento_suave"))
	await _archivos()
	await _fal()
	await _mag()
	await _explosion_cerca()
	await _explosion_lejos()
	await _bala()
	await _bengala()
	await _bucles()
	await _cortar()
	print("%d pasaron, %d fallaron" % [_bien, _mal])
	get_tree().quit(1 if _mal else 0)


func _tabla() -> void:
	var tabla := Sonidos.tabla
	_revisar("la tabla no tiene errores %s" % [tabla.errores], tabla.errores.is_empty())
	var archivos: Array[String] = []
	var en_bucle := true
	for id in tabla.filas:
		archivos.append_array(tabla.filas[id].archivos)
		for a in tabla.filas[id].archivos:
			en_bucle = en_bucle and a.ends_with("_loop") == tabla.filas[id].bucle and ((tabla.grabacion(a) as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD) == tabla.filas[id].bucle
	_revisar("están los 86 archivos, y el eco que repite tres: %d" % archivos.size(), archivos.size() == 89)
	_revisar("los _loop se repiten y los demás no", en_bucle)
	for mala: Array in [["un número mal escrito", "x,Combate/fal_lejos_01,Armas,fuerte,0,1,no,"], ["un canal que no existe", "x,Combate/fal_lejos_01,Otro,0,0,1,no,"], ["un archivo que falta", "x,Combate/nada,Armas,0,0,1,no,"], ["columnas de menos", "x,Combate/fal_lejos_01,Armas"]]:
		var f := FileAccess.open("user://mala.csv", FileAccess.WRITE)
		f.store_string(",".join(TablaSonidos.COLUMNAS) + "\n" + mala[1] + "\n")
		f.close()
		var t := TablaSonidos.new("user://mala.csv")
		_revisar("la tabla avisa %s: %s" % [mala[0], t.errores], t.errores.size() == 1)


func _archivos() -> void:
	var botones := _sala._archivos.get_children()
	_revisar("hay un botón por archivo y uno para comparar: %d" % botones.size(), botones.size() == 90)
	var todos := true
	for boton: Button in botones:
		await _clic(boton)
		if not (_sala._crudo.playing and _sala._boton_crudo == boton and _sala._estado.text.begins_with(boton.text.get_slice(" ", 0)) or boton == botones[-1] and _sala._crudo.stream == _sala.fal_grabado):
			todos = false
			print("   no anda: ", boton.text)
	_revisar("cada botón toca su archivo", todos)
	await _clic(botones[-1])
	_revisar("tocarlo de nuevo lo corta", not _sala._crudo.playing)


func _fal() -> void:
	_oidos.clear()
	for i in 60:
		await _tocar("FAL a 5 m")
	var repite := false
	var tonos := {}
	var cuales := {}
	for i in _oidos.size():
		repite = repite or (i > 0 and _oidos[i].archivo == _oidos[i - 1].archivo)
		tonos[snappedf(_oidos[i].tono, 0.001)] = true
		cuales[_oidos[i].archivo] = true
	_revisar("FAL: usa los seis y nunca repite seguido %s" % [cuales.keys()], cuales.size() == 6 and not repite and _oidos.size() == 60)
	_revisar("FAL: el tono varía hasta un 4 %%: %d tonos" % tonos.size(), tonos.size() > 12 and _oidos.all(func(o: Dictionary) -> bool: return absf(o.tono - 1.0) <= 0.04))
	_oidos.clear()
	await _tocar("FAL a 100 m")
	_revisar("a 100 m es fal_ajeno, el que ya trae el eco", _oidos[0].archivo.begins_with("fal_ajeno"))
	await _tocar("FAL a 200 m (lejos)")
	_revisar("a 200 m es fal_lejos", _oidos[1].archivo.begins_with("fal_lejos"))
	for metros: float in [149.0, 151.0]:
		_oidos.clear()
		Sonidos.disparo_fal(Sonidos.oyente() + Vector3(0, 0, -metros))
		_revisar("a %d m: %s" % [metros, _oidos[0].archivo], _oidos[0].archivo.begins_with("fal_lejos") == (metros > 150.0))


func _mag() -> void:
	var cuando: Array[float] = []
	var luces := 0
	_oidos.clear()
	Sonidos.rafaga_mag(Vector3(0, 1, -15), func() -> void: cuando.append(_reloj))
	# La placa simulada mezcla en tiempo real: su demora no cuenta
	await _pasar(1.3)
	var empezo := cuando[0]
	_revisar("MAG: 12 fogonazos: %d" % cuando.size(), cuando.size() == 12)
	var peor := 0.0
	for i in cuando.size():
		peor = maxf(peor, absf(cuando[i] - empezo - i * 0.085))
	_revisar("MAG: uno cada 0,085 s, el que más se corre %.3f s" % peor, peor < 0.02)
	await _tocar("MAG: ráfaga de 12", 0.0)
	var antes := false
	for i in 75:
		await get_tree().process_frame
		var hay := _sala._efectos._fogonazo.visible
		luces += int(hay and not antes)
		antes = hay
	_revisar("MAG: se ven los fogonazos: %d" % luces, luces >= 11)


func _explosion_cerca() -> void:
	_oidos.clear()
	await _tocar("Explosión a 14 m", 0.0)
	await _pasar(0.15)
	var camara: Camera3D = _sala.get_node("Temblor/Camara")
	var quieta: Vector3 = camara.global_basis.z
	await get_tree().process_frame
	await get_tree().process_frame
	_revisar("explosión cerca: tiembla la cámara", _temblo > 0.5 and camara.global_basis.z.distance_to(quieta) > 0.002)
	await _pasar(0.7)
	var nombres := _oidos.map(func(o: Dictionary) -> String: return o.archivo.rstrip("0123456789_"))
	_revisar("explosión cerca: %s" % [nombres], nombres == ["explosion_cerca", "zumbido_oido", "tierra_cayendo"])
	_revisar("lo demás baja: %.0f dB" % _volumen(), _volumen() < -20.0)
	await _pasar(1.9)
	_revisar("a los 2,8 s sigue bajo", _volumen() < -20.0)
	await _pasar(1.4)
	_revisar("a los 4,2 s ya volvió", _volumen() > -0.1 and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Mundo"), 0))
	_revisar("la cámara queda quieta", not (_sala.get_node("Temblor") as Temblor).temblando() and camara.global_basis.is_equal_approx(camara.transform.basis))
	var sin_bajar := [&"Explosiones", &"Oido"].all(func(c: StringName) -> bool: return AudioServer.get_bus_send(AudioServer.get_bus_index(c)) == &"Master")
	var bajan := [&"Armas", &"Voces", &"Ambiente", &"Musica"].all(func(c: StringName) -> bool: return AudioServer.get_bus_send(AudioServer.get_bus_index(c)) == &"Mundo")
	_revisar("baja todo menos la explosión y el zumbido", sin_bajar and bajan)


func _explosion_lejos() -> void:
	_oidos.clear()
	_temblo = 0.0
	await _tocar("Explosión a 680 m (tarda 2 s)", 0.0)
	var salio := _reloj
	await _pasar(1.8)
	_revisar("explosión lejos: a 1,8 s todavía no se oye", _oidos.is_empty())
	await _pasar(0.5)
	_revisar("explosión lejos: %s a los %.2f s" % [_oidos[0].archivo, _oidos[0].cuando - salio], _oidos.size() == 1 and _oidos[0].archivo.begins_with("explosion_lejos") and absf(_oidos[0].cuando - salio - 2.0) < 0.06)
	_revisar("explosión lejos: ni tiembla ni aturde", _temblo == 0.0 and _volumen() > -0.1)
	_oidos.clear()
	Sonidos.explosion(Sonidos.oyente() + Vector3(0, 0, -100))
	await _pasar(0.5)
	_revisar("explosión a 100 m: %s, tiembla %.2f y no aturde" % [_oidos[0].archivo, _temblo], _oidos.size() == 1 and _oidos[0].archivo.begins_with("explosion_media") and _temblo > 0.05 and _temblo < 0.3 and _volumen() > -0.1)


func _bala() -> void:
	_oidos.clear()
	await _tocar("Tiro que pasa a 3 m (no silba)")
	_revisar("a 3 m no silba", _oidos.is_empty())
	await _tocar("Tiro que pasa a 1 m")
	_revisar("a 1 m silba: %s a %.1f m" % [_oidos[0].archivo, _oidos[0].distancia], _oidos[0].archivo.begins_with("bala_silba") and absf(_oidos[0].distancia - 1.0) < 0.01)
	var o := Sonidos.oyente()
	_revisar("el límite son 2 m", Sonidos.pasa_bala(o + Vector3(1.95, 0, -50), o + Vector3(1.95, 0, 50)) and not Sonidos.pasa_bala(o + Vector3(2.05, 0, -50), o + Vector3(2.05, 0, 50)))
	_revisar("si pega antes de llegar, no silba", not Sonidos.pasa_bala(o + Vector3(0, 0, -50), o + Vector3(0, 0, -5)))


func _bengala() -> void:
	await _tocar("Bengala (prende a los 2,2 s)", 0.0)
	var salio := _reloj
	# La luz espera también lo que tarda la placa de sonido, simulada acá, en empezar a sonar
	var bengala: Bengala = _sala.get_children().filter(func(n: Node) -> bool: return n is Bengala)[0]
	while not bengala.prendida and _reloj < salio + 5.0:
		await get_tree().process_frame
	_revisar("bengala: la luz se prende a los %.2f s" % (_reloj - salio), _reloj - salio > 2.18 and _reloj - salio < 2.32 and bengala._luz.visible)
	await _pasar(21.0)
	_revisar("bengala: se apaga y se va", not is_instance_valid(bengala))


func _bucles() -> void:
	var todos := true
	for id in _sala._de_bucle:
		var estaba := Sonidos.sonando(id)
		await _clic(_sala._de_bucle[id])
		todos = todos and Sonidos.sonando(id) != estaba
		await _clic(_sala._de_bucle[id])
		todos = todos and Sonidos.sonando(id) == estaba
	_revisar("viento, batalla, llovizna y radio se prenden y se apagan", todos)
	Sonidos.antes_del_ataque()
	_revisar("antes del ataque suena la batalla a lo lejos", Sonidos.sonando(&"batalla_lejana"))


func _cortar() -> void:
	await _tocar("Explosión a 680 m (tarda 2 s)")
	await _tocar("Explosión a 14 m")
	_oidos.clear()
	await _clic(_sala.get_node("Panel/Pie/Silencio"))
	await _pasar(3.0)
	_revisar("cortar todo también corta lo que estaba por sonar", _oidos.is_empty() and Sonidos.get_child_count() == 0 and _volumen() == 0.0)
	Sonidos.explosion(Sonidos.oyente())
	await _pasar(0.3)
	_sala.queue_free()
	await _pasar(0.3)
	_revisar("al salir no queda nada sonando ni bajo", Sonidos.get_child_count() == 0 and _volumen() == 0.0)


# --- Ayudas

func _volumen() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Mundo"))


func _tocar(texto: String, despues := 0.05) -> void:
	for boton: Button in _sala._juego.get_children():
		if boton.text == texto:
			await _clic(boton)
			await _pasar(despues)
			return
	_revisar("no existe el botón " + texto, false)


func _clic(boton: Button) -> void:
	# La lista no entra entera en la pantalla
	(_sala.get_node("Panel/Lista") as ScrollContainer).ensure_control_visible(boton)
	await get_tree().process_frame
	for aprieta: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = aprieta
		e.position = boton.get_global_transform_with_canvas() * (boton.size / 2.0)
		e.global_position = e.position
		get_viewport().push_input(e, true)
	await get_tree().process_frame


func _pasar(segundos: float) -> void:
	if segundos > 0.0:
		await get_tree().create_timer(segundos).timeout


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_bien += 1
	else:
		_mal += 1
