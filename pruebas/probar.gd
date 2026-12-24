extends Node
## Juega el capítulo entero con teclas simuladas y revisa que todo responda.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar.tscn

const CHARLA: Array[Array] = [
	["Mamá", "Volvé a la cama, Martín. Hoy no hay escuela."],
	["Papá", "Los militares. Tomaron el gobierno."],
	["Mamá", "Bajá la voz, que se escucha todo."],
	["Papá", "Escuchame bien: de lo que se habla en esta casa, afuera ni una palabra."],
]
const RESPUESTAS: Array[String] = ["¿Qué pasó?", "¿Quién habla en la radio?", "(quedarse callado)"]

var _fallas := 0
var _pasaron := 0
var _escena: Capitulo1
var _jugador: Jugador
var _radio: Radio
var _cartel: Label
var _objetivo: Label
var _caja: Control
var _texto: Label
var _nombre: Label
var _opciones: Control
var _telon: ColorRect
var _titulo: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_probar_tabla()
	await _probar_movimiento()
	await _probar_historia()
	for respuesta in 3:
		await _probar_respuesta(respuesta)
	print("%d pasaron, %d fallaron" % [_pasaron, _fallas])
	get_tree().quit(1 if _fallas else 0)


func _abrir() -> void:
	if _escena:
		_escena.free()
	_escena = (load("res://escenas/capitulo_1.tscn") as PackedScene).instantiate()
	_escena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_escena)
	_jugador = _escena.get_node("Jugador")
	_radio = _escena.get_node("Radio")
	var p := _escena.get_node("Pantalla")
	_cartel = p.get_node("Cartel")
	_objetivo = p.get_node("Objetivo")
	_caja = p.get_node("Subtitulo")
	_texto = p.get_node("Subtitulo/Renglones/Texto")
	_nombre = p.get_node("Subtitulo/Renglones/Nombre")
	_opciones = p.get_node("Opciones")
	_telon = p.get_node("Telon")
	_titulo = p.get_node("Titulo")


func _probar_tabla() -> void:
	var tabla := TablaDialogos.new("res://datos/dialogos.csv")
	_revisar("la tabla de diálogos no tiene errores", tabla.errores.is_empty())
	_revisar("hay tres respuestas", tabla.filas("martin_1").map(func(f: Dictionary) -> String: return f["texto"]) == Array(RESPUESTAS))
	# Como la guarda Excel en español: con punto y coma, coma decimal y marca UTF-8
	var ruta := "user://prueba_excel.csv"
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string("\ufeffid;personaje;texto;segundos;sigue\r\na;Mamá;Hola, Martín;2,5;\r\n")
	archivo.close()
	var excel := TablaDialogos.new(ruta)
	_revisar("lee la tabla guardada con Excel en español", excel.errores.is_empty() and excel.filas("a")[0]["texto"] == "Hola, Martín" and excel.filas("a")[0]["segundos"] == 2.5)
	DirAccess.remove_absolute(ruta)


## Etapa 1: aceleración, altura, balanceo y pasos según el piso.
func _probar_movimiento() -> void:
	var guardado := Opciones.balanceo
	Opciones.balanceo = true
	_abrir()
	await _esperar(14.0)
	var ojos: Node3D = _jugador.get_node("Ojos")
	var camara := _jugador.camara()
	_revisar("mov. los ojos quedan a 1,43 m", absf(ojos.global_position.y - 1.43) < 0.01)

	# Pasillo, de frente a la cocina: arranca y frena de a poco
	await _poner_en(Vector3(-0.2, 0, 4.0))
	_jugador.rotation.y = 0.0
	_apretar(KEY_W, true)
	await _esperar(0.1)
	var lento := _rapidez()
	_revisar("mov. a la décima de segundo todavía va despacio (%.2f m/s)" % lento, lento > 0.1 and lento < 0.8)
	await _esperar(0.4)
	_revisar("mov. al medio segundo va a paso normal (%.2f m/s)" % _rapidez(), absf(_rapidez() - Jugador.VELOCIDAD) < 0.05)
	var alto := Vector2(INF, -INF)
	var ancho := Vector2(INF, -INF)
	var cuadros: Array[float] = []
	var antes := ojos.global_position
	var marcha := _jugador._marcha
	for i in 60:
		await get_tree().process_frame
		alto = Vector2(minf(alto.x, camara.position.y), maxf(alto.y, camara.position.y))
		ancho = Vector2(minf(ancho.x, camara.position.x), maxf(ancho.y, camara.position.x))
		cuadros.append(ojos.global_position.distance_to(antes))
		antes = ojos.global_position
	_revisar("mov. el balanceo es leve: %.1f mm de alto" % ((alto.y - alto.x) * 1000.0), alto.y - alto.x > 0.004 and alto.y - alto.x < 0.02)
	cuadros.remove_at(0)
	var parejo: float = (cuadros.max() - cuadros.min()) / (cuadros.max() + 0.00001)
	_revisar("mov. la vista avanza pareja, sin tirones (variación %.1f %%)" % (parejo * 100.0), parejo < 0.05)
	_revisar("mov. mosaico: suenan pasos de mosaico", _jugador._marcha > marcha and _suena("mosaico"))
	_apretar(KEY_W, false)
	await _esperar(0.1)
	var frenando := _rapidez()
	await _esperar(0.4)
	_revisar("mov. frena de a poco y se queda quieto", frenando > 0.3 and frenando < Jugador.VELOCIDAD and _rapidez() < 0.01)
	await _esperar(0.6)
	_revisar("mov. quieto, la cámara no se mueve", camara.position.length() < 0.001)

	# Marcha atrás más lenta
	_apretar(KEY_S, true)
	await _esperar(0.7)
	_revisar("mov. para atrás camina más despacio", absf(_rapidez() - Jugador.VELOCIDAD_ATRAS) < 0.05)
	_apretar(KEY_S, false)
	await _esperar(0.5)

	# Pieza: madera y alfombra
	await _poner_en(Vector3(0.6, 0, 5.8))
	await _tecla(KEY_S, 0.8)
	_revisar("mov. madera: suenan pasos de madera", _suena("madera"))
	await _poner_en(Vector3(-0.3, 0, 6.7))
	await _tecla(KEY_W, 0.75)
	_revisar("mov. alfombra: suenan pasos de alfombra", _suena("alfombra"))

	# Contra la pared no suenan pasos
	await _poner_en(Vector3(-0.5, 0, 3.2))
	_jugador.rotation.y = PI / 2.0
	_apretar(KEY_W, true)
	await _esperar(1.5)
	marcha = _jugador._marcha
	await _esperar(1.0)
	_revisar("mov. empujando la pared no da pasos", _jugador._marcha - marcha < 0.05)
	_apretar(KEY_W, false)

	# Balanceo apagado desde la pausa
	await _tecla(KEY_ESCAPE)
	var boton: CheckButton = _escena.get_node("Pantalla/Pausa/Botones/Balanceo")
	_revisar("mov. el menú de pausa tiene el balanceo, encendido", boton.is_visible_in_tree() and boton.button_pressed)
	boton.button_pressed = false
	await _tecla(KEY_ESCAPE)
	await _poner_en(Vector3(-0.2, 0, 4.0))
	_jugador.rotation.y = 0.0
	_apretar(KEY_W, true)
	var mayor := 0.0
	for i in 60:
		await get_tree().physics_frame
		mayor = maxf(mayor, camara.position.length())
	_apretar(KEY_W, false)
	_revisar("mov. apagado, la cámara no se balancea", mayor < 0.0005 and _suena("mosaico"))
	var archivo := ConfigFile.new()
	archivo.load(Opciones.ARCHIVO)
	_revisar("mov. la opción queda guardada", archivo.get_value("camara", "balanceo") == false)
	Opciones.balanceo = guardado

	# Un objetivo borrado enseguida no vuelve a aparecer
	var pantalla: Pantalla = _escena.get_node("Pantalla")
	pantalla.mostrar_objetivo("Prueba")
	await _esperar(0.5)
	pantalla.mostrar_objetivo("")
	await _esperar(1.5)
	_revisar("un objetivo borrado enseguida no vuelve a aparecer", _objetivo.modulate.a < 0.01)


func _rapidez() -> float:
	return Vector2(_jugador.velocity.x, _jugador.velocity.z).length()


func _suena(piso: String) -> bool:
	var sonido: AudioStreamPlayer3D = _jugador.get_node("Paso")
	return sonido.stream != null and sonido.stream.resource_path.contains("pasos_" + piso)


func _poner_en(punto: Vector3) -> void:
	_jugador.global_position = punto
	_jugador.velocity = Vector3.ZERO
	_jugador.reset_physics_interpolation()
	await _esperar(0.1)


func _probar_historia() -> void:
	_abrir()
	# 1. Despertar
	await _esperar(2.0)
	_revisar("1. empieza en negro, con el lugar y la fecha", _telon.color.a > 0.95 and _titulo.text == "La Plata, 24 de marzo de 1976")
	_revisar("1. la radio ya suena de fondo", (_radio.get_node("Audio") as AudioStreamPlayer3D).playing and _radio.encendida)
	await _tecla(KEY_W, 0.5)
	_revisar("1. acostado no se puede caminar", _jugador.global_position.distance_to(Vector3(-0.4, 0, 6.1)) < 0.1)
	await _esperar(12.0)
	_revisar("1. se levanta en su pieza y ya se mueve", _jugador.libre and _jugador.global_position.z > 5.5 and _jugador.camara().current)
	# 2. Objetivo
	_revisar("2. objetivo: Andá a la cocina", _se_ve_objetivo("Andá a la cocina"))
	for nombre: String in ["Mama", "Papa", "Ventana"]:
		_revisar("2. %s todavía no responde" % nombre, (_escena.get_node(nombre) as Interactuable).texto() == "")
	# 3. Caminar de la pieza a la cocina con la W, girando como con el mouse
	await _caminar_hasta(Vector3(-0.15, 0, 4.3))
	_revisar("3. sale de la pieza al pasillo", _jugador.global_position.z < 4.6)
	_revisar("3. lejos de la radio no hay comunicado", not _caja.visible)
	await _caminar_hasta(Vector3(-0.05, 0, 0.7))
	_revisar("3. llega a la cocina", _jugador.global_position.z < 1.2)
	await _esperar(0.5)
	_revisar("3. al acercarse empieza el comunicado", _escena.paso == Capitulo1.Paso.COMUNICADO and _caja.visible)
	# Apagarla a la mitad no traba la historia
	await _esperar(5.0)
	await _mirar_a(_radio.global_position + Vector3(0, 0.14, 0))
	_revisar("3. cartel de apagar la radio", _cartel.visible and _cartel.text.contains("Apagar la radio"))
	await _tecla(KEY_E)
	_revisar("3. E la apaga y corta los subtítulos", not _radio.encendida and not _caja.visible)
	await _tecla(KEY_E)
	_revisar("3. al encenderla, el comunicado empieza de nuevo", _radio.encendida and _caja.visible)
	var vistos: Array[String] = []
	var con_nombre := true
	for i in 60 * 60:
		await get_tree().physics_frame
		if _caja.visible and (vistos.is_empty() or vistos[-1] != _texto.text):
			vistos.append(_texto.text)
			con_nombre = con_nombre and (_texto.text.begins_with("[") or (_nombre.visible and _nombre.text == "Radio"))
		if _escena.paso == Capitulo1.Paso.CHARLA:
			break
	var lineas: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://datos/radio_comunicado_1.json")) as Dictionary)["lineas"]
	_revisar("3. sale el comunicado completo, en orden", vistos == Array(lineas.map(func(l: Dictionary) -> String: return l["texto"]), TYPE_STRING, "", null))
	_revisar("3. con el nombre de quien habla", con_nombre)
	# 4. Charla
	await _esperar(1.5)
	_revisar("4. objetivo: Hablá con mamá o papá", _se_ve_objetivo("Hablá con mamá o papá"))
	await _mirar_a((_escena.get_node("Papa") as Node3D).global_position + Vector3(0, 0.4, 0))
	_revisar("4. cartel para hablar con papá", _cartel.visible and _cartel.text.contains("Hablar con papá"))
	await _mirar_a((_escena.get_node("Mama") as Node3D).global_position + Vector3(0, 0.4, 0))
	_revisar("4. cartel para hablar con mamá", _cartel.visible and _cartel.text.contains("Hablar con mamá"))
	await _tecla(KEY_E)
	_revisar("4. mamá habla, con su nombre", _dice(0))
	var lugar := _jugador.global_position
	await _tecla(KEY_ESCAPE)
	await _esperar(6.0)
	_revisar("4. la pausa detiene la charla", get_tree().paused and _dice(0))
	await _tecla(KEY_ESCAPE)
	await _esperar(4.2)
	_revisar("4. aparecen tres respuestas", _opciones.visible and _renglones() == 3)
	await _tecla(KEY_S)
	await _tecla(KEY_E)
	_revisar("4. con S y E elige la segunda", _nombre.text == "Martín" and _texto.text == RESPUESTAS[1] and not _opciones.visible)
	_revisar("4. durante la charla no camina", _jugador.global_position.distance_to(lugar) < 0.05)
	await _esperar(2.3)
	_revisar("4. responde papá", _dice(1))
	await _tecla(KEY_E)
	_revisar("4. E adelanta la línea", _dice(2))
	await _esperar(3.6)
	_revisar("4. última línea de papá", _dice(3))
	await _esperar(6.2)
	_revisar("4. termina la charla y se puede caminar", not _caja.visible and _jugador.libre)
	# 5. Ventana
	await _esperar(1.2)
	_revisar("5. objetivo: Mirá por la ventana", _se_ve_objetivo("Mirá por la ventana"))
	_revisar("5. ya no se repite la charla", (_escena.get_node("Mama") as Personaje).texto() == "" and (_escena.get_node("Papa") as Personaje).texto() == "")
	await _caminar_hasta(Vector3(-0.2, 0, 0.75))
	await _caminar_hasta(Vector3(-1.35, 0, 0.6))
	await _caminar_hasta(Vector3(-1.4, 0, -0.9))
	_revisar("5. se llega caminando hasta la ventana", _jugador.global_position.z < -0.4)
	await _mirar_a(Vector3(-0.8, 1.4, -1.75))
	_revisar("5. cartel para mirar por la ventana", _cartel.visible and _cartel.text.contains("Mirar por la ventana"))
	await _tecla(KEY_E)
	# 6. Camión y final
	await _esperar(1.0)
	var camion: Camion = _escena.get_node("Camion")
	var antes := camion.position.x
	_revisar("6. aparece el camión y suena el motor", camion.visible and (camion.get_node("Motor") as AudioStreamPlayer3D).playing)
	await _esperar(2.8)
	_revisar("6. el camión cruza por delante", antes < -10.0 and absf(camion.position.x) < 4.0 and _telon.color.a < 0.1)
	await _esperar(5.5)
	_revisar("6. fundido a negro y 1977", _telon.color.a > 0.99 and _titulo.text == "1977" and _titulo.modulate.a > 0.9)
	await _esperar(5.0)
	_revisar("6. al final deja empezar de nuevo o salir", (_escena.get_node("Pantalla/Pausa/Botones/DeNuevo") as Button).is_visible_in_tree() and _escena.paso == Capitulo1.Paso.FIN)


## Las tres respuestas, cada una con su número, y hablando primero con papá.
func _probar_respuesta(cual: int) -> void:
	_abrir()
	await _esperar(14.0)
	_escena.paso = Capitulo1.Paso.COMUNICADO
	_escena._al_terminar_comunicado()
	await _poner_en(Vector3(0, 0, 0.5))
	await _mirar_a((_escena.get_node("Papa") as Node3D).global_position + Vector3(0, 0.4, 0))
	await _tecla(KEY_E)
	await _tecla(KEY_E)
	_revisar("respuesta %d: se ven las opciones" % (cual + 1), _opciones.visible)
	await _tecla([KEY_1, KEY_2, KEY_3][cual])
	if cual < 2:
		_revisar("respuesta %d: Martín la dice" % (cual + 1), _nombre.text == "Martín" and _texto.text == RESPUESTAS[cual])
		await _tecla(KEY_E)
	_revisar("respuesta %d: sigue papá" % (cual + 1), _dice(1))


func _dice(cual: int) -> bool:
	return _caja.visible and _nombre.visible and _nombre.text == CHARLA[cual][0] and _texto.text == CHARLA[cual][1]


func _renglones() -> int:
	return _opciones.get_node("Renglones").get_children().filter(func(r: Label) -> bool: return r.visible).size()


func _se_ve_objetivo(texto: String) -> bool:
	return _objetivo.text == "Objetivo: " + texto and _objetivo.modulate.a > 0.9


## Camina con la W hacia un punto, como un jugador. Se rinde a los 8 segundos.
func _caminar_hasta(punto: Vector3) -> void:
	_apretar(KEY_W, true)
	for i in 480:
		var d := punto - _jugador.global_position
		if Vector2(d.x, d.z).length() < 0.15:
			break
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), 0.0))
		await get_tree().physics_frame
	_apretar(KEY_W, false)
	await _esperar(0.4)


func _mirar_a(punto: Vector3) -> void:
	var ojos: Node3D = _jugador.get_node("Ojos")
	var d := punto - ojos.global_position
	_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), ojos.rotation.x - atan2(d.y, Vector2(d.x, d.z).length())))
	await _esperar(0.2)


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_pasaron += 1
	else:
		_fallas += 1


func _esperar(segundos: float) -> void:
	for i in int(segundos * 60.0):
		await get_tree().physics_frame


func _apretar(codigo: Key, si: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = codigo
	evento.keycode = codigo
	evento.pressed = si
	Input.parse_input_event(evento)


func _tecla(codigo: Key, segundos := 0.05) -> void:
	_apretar(codigo, true)
	await _esperar(segundos)
	_apretar(codigo, false)
	await _esperar(0.1)
