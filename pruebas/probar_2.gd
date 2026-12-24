extends Prueba
## Juega la etapa uno del capítulo dos con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_2.tscn

const RESPUESTAS: Array[String] = ["Me falta el final", "Es medio aburrido", "¿Me prestás otro?"]

var _visor: Visor


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_probar_tabla()
	await _probar_voces()
	await _probar_historia()
	for cual: int in [0, 2]:
		await _probar_respuesta(cual)
	terminar()


func _probar_tabla() -> void:
	var tabla := TablaDialogos.new("res://datos/dialogos_2.csv")
	_revisar("la tabla del capítulo 2 no tiene errores", tabla.errores.is_empty())
	_revisar("están las tres respuestas", tabla.filas("martin_1").map(func(f: Dictionary) -> String: return f["texto"]) == Array(RESPUESTAS))
	var corta := TablaDialogos.segun_largo("No.")
	var larga: float = tabla.filas("laura_2")[0]["segundos"]
	_revisar("sin tiempo ni grabación, el subtítulo dura según el largo (%.1f y %.1f s)" % [corta, larga], corta < 2.0 and larga > 4.0 and larga < 6.0)


## Una grabación suelta en la carpeta de voces suena y marca cuánto dura el subtítulo.
func _probar_voces() -> void:
	_revisar("sin grabación no hay voz", Voces.buscar("no_existe") == null and Voces.buscar("") == null)
	var carpeta := ProjectSettings.globalize_path("user://voces_prueba")
	DirAccess.make_dir_recursive_absolute(carpeta)
	var tono := AudioStreamWAV.new()
	tono.format = AudioStreamWAV.FORMAT_16_BITS
	tono.mix_rate = 22050
	var datos := PackedByteArray()
	datos.resize(22050 * 2)
	tono.data = datos
	tono.save_to_wav(carpeta.path_join("c2_01_laura_terminaste_el_libro.wav"))
	Voces.carpeta_suelta = carpeta
	_abrir_capitulo()
	var dialogo: Dialogo = _escena.get_node("Dialogo")
	dialogo.empezar("laura_1")
	await _esperar(0.2)
	_revisar("con grabación, la voz suena desde Laura", dialogo._voz.playing and dialogo._voz.global_position.is_equal_approx((_escena.get_node("Laura") as Node3D).global_position))
	await _esperar(0.9)
	_revisar("el subtítulo dura lo que la grabación", _texto.text.begins_with("¿Terminaste") and _caja.visible)
	await _esperar(0.4)
	_revisar("al terminar la grabación, pasa a las respuestas", _opciones.visible)
	Voces.carpeta_suelta = ""
	DirAccess.remove_absolute(carpeta.path_join("c2_01_laura_terminaste_el_libro.wav"))
	DirAccess.remove_absolute(carpeta)


func _probar_historia() -> void:
	_abrir_capitulo()
	await _esperar(1.0)
	var aviso: Control = _escena.get_node("Pantalla/Aviso")
	_revisar("1. empieza con el aviso, en negro", aviso.visible and _telon.color.a > 0.99 and (aviso.get_node("Texto") as Label).text.contains("Los personajes son ficticios"))
	await _esperar(6.0)
	_revisar("1. el aviso espera hasta que apretás E", aviso.visible)
	await _tecla(KEY_E)
	await _esperar(2.0)
	_revisar("1. sigue el título", not aviso.visible and _titulo.text == "La Plata, 1977")
	await _esperar(5.0)
	_revisar("2. Martín sale a la vereda y se puede mover", _jugador.libre and _telon.color.a < 0.01)
	_revisar("2. objetivo: Hablá con Laura", _se_ve_objetivo("Hablá con Laura"))
	_revisar("2. es más alto que en 1976", absf((_jugador.get_node("Ojos") as Node3D).global_position.y + 0.2 - 1.49) < 0.02)
	await _tecla(KEY_F)
	_revisar("2. sin foto, F no abre nada", not _visor.visible)
	_revisar("2. la puerta de casa todavía no se usa", (_escena.get_node("PuertaCasa") as Puerta).texto() == "")
	await _caminar_hasta(Vector3(5.7, 0, -3.0))
	_revisar("2. camina por la vereda, con su sonido", _jugador.global_position.x > 5.4 and (_jugador.get_node("Paso") as AudioStreamPlayer3D).stream.resource_path.contains("pasos_vereda"))
	var laura: Personaje = _escena.get_node("Laura")
	await _mirar_a(laura.global_position + Vector3(0, 1.2, 0))
	_revisar("3. cartel: Hablar con Laura", _cartel.visible and _cartel.text.contains("Hablar con Laura"))
	await _tecla(KEY_E)
	_revisar("3. Laura pregunta por el libro", _dice("Laura", "¿Terminaste el libro o lo usás para trabar la puerta?"))
	await _esperar(1.0)
	_revisar("3. Laura gesticula al hablar", (laura.modelo.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).current_animation == "Hablar")
	var hacia := laura.global_position + Vector3(0, 1.4, 0) - _jugador.camara().global_position
	_revisar("3. Martín mira a Laura a la cara", (-_jugador.camara().global_basis.z).angle_to(hacia) < 0.06)
	_revisar("3. Laura mira a Martín", await _mira_a(laura, _jugador.camara().global_position))
	await _esperar(4.2)
	_revisar("3. aparecen tres respuestas", _opciones.visible and _renglones() == 3)
	await _tecla(KEY_2)
	_revisar("3. con el 2, Martín contesta", _dice("Martín", RESPUESTAS[1]))
	await _tecla(KEY_E)
	_revisar("3. Laura lo llama para la foto", _dice("Laura", "Cuando lo termines, me contás. Vení, que nos sacan una foto."))
	await _tecla(KEY_E)
	# 4. La foto
	await _esperar(2.3)
	var papa: Personaje = _escena.get_node("Papa")
	_revisar("4. Laura se da vuelta hacia la cámara", absf(angle_difference(laura.rotation.y, PI)) < 0.05)
	_revisar("4. papá levanta la cámara", (papa.modelo.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).current_animation == "Foto")
	await _esperar(1.45)
	_revisar("4. disparo y fogonazo", (_escena.get_node("Papa/Camara") as AudioStreamPlayer3D).playing and (_escena.get_node("Pantalla/Destello") as ColorRect).color.a > 0.5)
	await _esperar(2.8)
	_revisar("4. Laura le da la foto", _dice("Laura", "Guardala vos. Yo pierdo todo."))
	await _tecla(KEY_F)
	_revisar("4. mientras hablan no se abre el inventario", not _visor.visible)
	await _tecla(KEY_E)
	# 5. Inventario
	await _esperar(0.4)
	_revisar("5. se ve la foto de cerca", _visor.visible and (_visor.get_node("Imagen") as TextureRect).texture.resource_path.ends_with("foto_laura.jpg") and Inventario.tiene("foto_laura"))
	var lugar := _jugador.global_position
	await _tecla(KEY_W, 0.6)
	_revisar("5. mirando la foto no camina", _jugador.global_position.distance_to(lugar) < 0.05)
	await _tecla(KEY_F)
	await _esperar(1.5)
	_revisar("5. F la guarda y se puede caminar", not _visor.visible and _jugador.libre and not _jugador.ocupado)
	_revisar("5. mensaje que explica la F", (_escena.get_node("Pantalla/Mensaje") as Label).modulate.a > 0.9)
	_revisar("5. objetivo: Volvé a casa", _se_ve_objetivo("Volvé a casa"))
	_revisar("5. la charla no se repite", laura.texto() == "")
	await _tecla(KEY_F)
	_revisar("5. F la vuelve a abrir", _visor.visible)
	await _tecla(KEY_ESCAPE)
	_revisar("5. Escape cierra la foto sin abrir la pausa", not _visor.visible and not get_tree().paused)
	# Límites de la vereda
	await _poner_en(Vector3(5.0, -0.2, -3.6))
	_jugador.rotation.y = 0.0
	await _tecla(KEY_W, 2.0)
	_revisar("5. no se puede bajar a la calle", _jugador.global_position.z > -4.5 and _jugador.global_position.y > -0.25)
	await _caminar_hasta(Vector3(3.3, 0, -3.0))
	await _mirar_a(Vector3(3.14, 1.1, -2.1))
	_revisar("6. cartel: Entrar a casa", _cartel.visible and _cartel.text.contains("Entrar a casa"))
	await _tecla(KEY_E)
	await _esperar(4.0)
	_revisar("6. fundido a negro y fin de la parte", _telon.color.a > 0.99 and _titulo.text == "Fin de la primera parte")
	await _esperar(2.0)
	_revisar("6. deja empezar de nuevo o seguir con el capítulo tres", (_escena.get_node("Pantalla/Pausa/Botones/DeNuevo") as Button).is_visible_in_tree() and (_escena.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree())


func _probar_respuesta(cual: int) -> void:
	_abrir_capitulo()
	await _tecla(KEY_E)
	await _esperar(7.0)
	_revisar("respuesta %d: al empezar de nuevo no tiene la foto" % (cual + 1), Inventario.cosas.is_empty())
	await _poner_en(Vector3(5.75, -0.19, -3.0))
	await _mirar_a((_escena.get_node("Laura") as Node3D).global_position + Vector3(0, 1.2, 0))
	await _tecla(KEY_E)
	await _tecla(KEY_E)
	await _tecla([KEY_1, KEY_2, KEY_3][cual])
	_revisar("respuesta %d: Martín la dice" % (cual + 1), _dice("Martín", RESPUESTAS[cual]))
	await _tecla(KEY_E)
	_revisar("respuesta %d: Laura sigue" % (cual + 1), _caja.visible and _texto.text.begins_with("Cuando lo termines"))


func _abrir_capitulo() -> void:
	_abrir("res://escenas/capitulo_2.tscn")
	_visor = _escena.get_node("Pantalla/Visor")


func _dice(quien: String, que: String) -> bool:
	return _caja.visible and _nombre.text == quien and _texto.text == que


## La cara apunta hacia ese lugar, con 25 grados de margen.
## La pose con la mirada ya aplicada solo se puede leer cuando avisa el modificador de la cabeza.
func _mira_a(quien: Personaje, punto: Vector3) -> bool:
	var huesos: Skeleton3D = quien.modelo.find_children("*", "Skeleton3D")[0]
	var hueso := huesos.find_bone("head")
	var modificadores := huesos.find_children("*", "LookAtModifier3D", false, false)
	if modificadores.is_empty():
		return false
	var angulo := [PI]
	(modificadores[0] as LookAtModifier3D).modification_processed.connect(func() -> void:
		var reposo := huesos.get_bone_global_rest(hueso).basis.orthonormalized()
		var pose := huesos.global_transform * huesos.get_bone_global_pose(hueso)
		var cara := pose.basis.orthonormalized() * reposo.inverse() * Vector3.BACK
		angulo[0] = cara.angle_to(punto - pose.origin), CONNECT_ONE_SHOT)
	await _esperar(0.1)
	return angulo[0] < deg_to_rad(8.0)
