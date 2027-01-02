class_name Ajustes
extends Control
## La pantalla de ajustes: la usan el inicio y la pausa. Cada renglón se cambia con las flechas del teclado, el joystick o el mouse.

signal cerrado

const CLARO := Color(0.86, 0.83, 0.76)
const APAGADO := Color(0.62, 0.6, 0.55)
const RESALTADO := Color(1.0, 0.82, 0.5)

## Cada renglón: qué ajuste es, cómo se llama, sus valores con el nombre, y para qué sirve.
const RENGLONES: Array[Array] = [
	["calidad", "Calidad", {0: "Automática", 1: "Baja", 2: "Media", 3: "Alta", 4: "Máxima", 5: "Personalizada"}, "Cambia todo lo de abajo junto. Automática: el juego se acomoda solo a tu placa."],
	["resolucion", "Resolución del 3D", {0: "Automática", 50: "50 %", 60: "60 %", 75: "75 %", 85: "85 %", 100: "100 %"}, "Lo que más pesa. Si va lento, bajá esto primero. Los textos no cambian."],
	["sombras", "Sombras", {0: "Bajas", 1: "Medias", 2: "Altas", 3: "Máximas"}, "Qué tan definidas son las sombras."],
	["efectos", "Luz y niebla", {0: "Bajas", 1: "Medias", 2: "Altas", 3: "Máximas"}, "La sombra de los rincones, la luz que rebota y el detalle de la niebla."],
	["bordes", "Suavizado de bordes", {0: "No", 1: "Rápido", 2: "Completo"}, "Saca los dientes de sierra de los bordes."],
	["vegetacion", "Pasto y detalle lejano", {0: "Bajo", 1: "Medio", 2: "Alto"}, "Cuánto pasto hay y qué tan detallado es lo que está lejos."],
	["pantalla_completa", "Pantalla", {0: "Ventana", 1: "Completa"}, "Jugar a pantalla completa o en una ventana."],
	["vsync", "Sincronización vertical", {0: "No", 1: "Sí"}, "Evita que la imagen se corte al mover la vista."],
	["tope", "Límite de FPS", {0: "Sin límite", 30: "30", 60: "60", 120: "120"}, "En una notebook, 30 calienta menos y va más parejo."],
	["ver_cuadros", "Mostrar FPS", {0: "No", 1: "Sí"}, "Muestra arriba a la izquierda los cuadros por segundo."],
]
const ESPERA := "Las sombras, la luz y los bordes cambian cuando termine el vuelo."

var _renglones: Array[Renglon] = []
var _ayuda := Label.new()
var _volver := Button.new()


func _ready() -> void:
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(PRESET_CENTER)
	caja.offset_left = -560.0
	caja.offset_right = 560.0
	caja.offset_top = -440.0
	caja.offset_bottom = 440.0
	caja.add_theme_constant_override("separation", 6)
	add_child(caja)
	var titulo := Label.new()
	titulo.text = "Gráficos"
	titulo.add_theme_font_size_override("font_size", 56)
	titulo.add_theme_color_override("font_color", CLARO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	for datos in RENGLONES:
		var renglon := Renglon.new(datos[0], datos[1], datos[2])
		renglon.focus_entered.connect(_contar.bind(datos[3]))
		caja.add_child(renglon)
		_renglones.append(renglon)
	_ayuda.custom_minimum_size.y = 96.0
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ayuda.add_theme_font_size_override("font_size", 28)
	_ayuda.add_theme_color_override("font_color", CLARO)
	caja.add_child(_ayuda)
	_volver.text = "Volver"
	_volver.custom_minimum_size.x = 380.0
	_volver.size_flags_horizontal = SIZE_SHRINK_CENTER
	_volver.pressed.connect(cerrar)
	_volver.focus_entered.connect(_contar.bind(""))
	caja.add_child(_volver)
	Opciones.graficos_cambiados.connect(_refrescar)
	hide()


func abrir() -> void:
	_refrescar()
	show()
	_renglones[0].grab_focus()


func cerrar() -> void:
	hide()
	cerrado.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if is_visible_in_tree() and (evento.is_action_pressed("pausa") or evento.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		cerrar()


func _contar(que: String) -> void:
	_ayuda.text = que + ("\n" + ESPERA if Rendimiento.volando and que != "" else "")


func _refrescar() -> void:
	for renglon in _renglones:
		renglon.queue_redraw()


## Nombre a la izquierda, y a la derecha el valor entre dos flechas.
class Renglon extends Control:
	const ALTO := 54.0
	const DONDE_EMPIEZA := 0.52
	var cual: String
	var nombre: String
	var valores: Dictionary

	func _init(que: String, como: String, cuales: Dictionary) -> void:
		cual = que
		nombre = como
		valores = cuales
		name = que.to_pascal_case()
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		custom_minimum_size.y = ALTO
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(grab_focus)

	## "Personalizada" no se elige: aparece sola al tocar otro renglón.
	func _elegibles() -> Array:
		return valores.keys().filter(func(v: int) -> bool: return cual != "calidad" or v != Opciones.Calidad.PERSONALIZADA)

	func mover(paso: int) -> void:
		var hay := _elegibles()
		var va := hay.find(Opciones.grafico(cual))
		Opciones.poner_grafico(cual, hay[0] if va < 0 else hay[posmod(va + paso, hay.size())])

	func _gui_input(evento: InputEvent) -> void:
		var paso := 0
		if evento.is_action_pressed("ui_left", true):
			paso = -1
		elif evento.is_action_pressed("ui_right", true) or evento.is_action_pressed("ui_accept"):
			paso = 1
		elif evento is InputEventMouseButton and evento.is_pressed() and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var x := (evento as InputEventMouseButton).position.x / size.x
			paso = -1 if x > DONDE_EMPIEZA and x < (1.0 + DONDE_EMPIEZA) / 2.0 else 1
		if paso != 0:
			accept_event()
			mover(paso)

	func _draw() -> void:
		var elegido := has_focus()
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.11 if elegido else 0.045))
		if elegido:
			draw_rect(Rect2(0, 0, 4, size.y), RESALTADO)
		var letra := get_theme_default_font()
		var y := size.y * 0.5 + (letra.get_ascent(32) - letra.get_descent(32)) * 0.5
		draw_string(letra, Vector2(24, y), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CLARO)
		var x := size.x * DONDE_EMPIEZA
		var ancho := size.x - x
		draw_string(letra, Vector2(x + 48, y), valores[Opciones.grafico(cual)], HORIZONTAL_ALIGNMENT_CENTER, ancho - 96, 32, RESALTADO if elegido else CLARO)
		for lado: int in [-1, 1]:
			var punta := Vector2(x + 20 if lado < 0 else size.x - 20, size.y * 0.5)
			var atras := punta - Vector2(lado * 11, 0)
			draw_polyline([atras - Vector2(0, 10), punta, atras + Vector2(0, 10)], RESALTADO if elegido else APAGADO, 3.0, true)
