extends Prueba
## "La distancia de casa", escena 3, con teclas simuladas: de punta a punta, adelantando con Espacio y entrando desde la escena 2.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_atlantico.tscn [-- entera | espacio | cadena]

const ESCENA := "res://escenas/el_atlantico_sur.tscn"
const TODAS: Array[String] = ["entera", "espacio", "cadena"]

var _c: ElAtlanticoSur
var _dichas: Array[Array] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pide := OS.get_cmdline_user_args()
	for parte in TODAS:
		if pide.is_empty() or parte in pide:
			await call("_" + parte)
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar() -> void:
	_abrir(ESCENA)
	_c = _escena as ElAtlanticoSur
	_dichas.clear()
	_c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append([quien, texto]))


func _dijo(id: String) -> bool:
	var fila: Dictionary = _c._dialogo.tabla.filas(id)[0]
	return _dichas.has([fila["personaje"], fila["texto"]])


func _ambiente() -> Environment:
	return (_c.find_child("Ambiente") as WorldEnvironment).environment


func _llega(cual: ElAtlanticoSur.Pasaje, segundos: float) -> bool:
	return await _hasta(func() -> bool: return _c.pasaje == cual, segundos)


func _entera() -> void:
	_empezar()
	var desde := _tiempo
	const P := ElAtlanticoSur.Pasaje
	await _esperar(5.0)
	_revisar("los subtítulos se leen sobre negro", _c.get_node("Pantalla/Subtitulo").get_index() > _c.get_node("Pantalla/Telon").get_index() and (_c.get_node("Pantalla/Subtitulo") as Control).is_visible_in_tree())
	await _llega(P.AVIONES, 30.0)
	await _esperar(3.0)
	var mar := _c._mar
	var vuelan := func() -> int: return range(2).filter(func(i: int) -> bool: return mar.avion(i).is_visible_in_tree()).size()
	_revisar("vienen dos aviones, con el misil colgado", vuelan.call() == 2 and mar.colgado(0).is_visible_in_tree() and not mar.barco.visible)
	_revisar("y Martín no está ni se puede mover", not _c._gente["Martín"].is_visible_in_tree() and not _jugador.libre)
	_revisar("el buque navega, con estela y sin humo", await _llega(P.BUQUE, 60.0) and mar.barco.is_visible_in_tree() and mar.deja_estela == 1.0 and mar.ardor == 0.0 and vuelan.call() == 0)
	await _llega(P.LANZAMIENTO, 60.0)
	_revisar("el misil se suelta del ala", await _hasta(func() -> bool: return mar.misil.is_visible_in_tree() and not mar.colgado(0).visible, 20.0))
	_revisar("y va solo sobre el agua", await _llega(P.MISIL, 30.0) and mar.misil.is_visible_in_tree() and vuelan.call() == 0 and mar.altura < 10.0)
	await _llega(P.GOLPE, 30.0)
	_revisar("pega: el misil desaparece y empieza el humo", await _hasta(func() -> bool: return mar.ardor > 0.0, 20.0) and not mar.misil.visible)
	_revisar("el buque se queda y arde", await _llega(P.FUEGO, 30.0) and mar.ardor == 1.0 and mar.deja_estela == 0.0)
	_revisar("al final queda el mar sin nada", await _llega(P.HUNDIDO, 40.0) and await _hasta(func() -> bool: return not mar.barco.visible, 30.0))
	_revisar("vuelven los cuatro, a la tarde del 12 de junio", await _llega(P.RADIO, 40.0) and _ambiente() == _c._aire_de_abajo and _c._gente["Beto"].is_visible_in_tree() and _c._radio.is_visible_in_tree())
	_revisar("termina y sigue en el repliegue", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 60.0) and _c.terminado and _c._pantalla._siguiente == LosCompaneros.REPLIEGUE and Decisiones.viene_del_amanecer)
	_revisar("se dijeron las cuatro líneas, en orden", _dichas.size() == 4 and _dichas[1] == ["Beto", "¿Escuchaste eso?"] and _dichas[2] == ["Martín", "Sí..."] and _dichas[3] == ["Sosa", "La guerra está pasando en todos lados."])
	var suenan := Sonidos._bucles.keys().filter(func(id: StringName) -> bool: return Sonidos._bucles[id] != null and is_instance_valid(Sonidos._bucles[id]) and Sonidos._bucles[id].playing and id in [&"mar_abierto", &"buque_navega", &"misil_vuela", &"avion_adentro"])
	_revisar("en tierra ya no se oye el mar %s" % [suenan], suenan.is_empty())
	print("dura %.0f segundos" % (_tiempo - desde))


func _espacio() -> void:
	_empezar()
	var desde := _tiempo
	while not _c.terminado and _tiempo - desde < 150.0:
		await _esperar(0.8)
		await _tecla(KEY_SPACE)
	_revisar("adelantando llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and _ambiente() == _c._aire_de_abajo and not is_instance_valid(_c._vuelo))


## La escena 2 lleva a esta.
func _cadena() -> void:
	_revisar("la escena 2 sigue en esta, y existe", ElCieloEnGuerra.EL_ATLANTICO == ESCENA and ResourceLoader.exists(ESCENA))


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
