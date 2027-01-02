class_name Pantalla
extends CanvasLayer
## Lo que se dibuja arriba del juego: aviso inicial, objetivo, cartel de E, subtítulos, respuestas, título, fundido y pausa.

const COLOR_OPCION := Color(0.78, 0.76, 0.7)
const COLOR_ELEGIDA := Color(1.0, 0.82, 0.5)

## Segundos que espera al final de un capítulo antes de seguir solo con el próximo.
const SIGUE_SOLO := 5

signal aviso_aceptado

var _termino := false
var _siguiente := ""
var _cambio_objetivo: Tween

@onready var visor: Visor = $Visor
@onready var _aviso: Control = $Aviso
@onready var _mensaje: Label = $Mensaje
@onready var _destello: ColorRect = $Destello
@onready var _punto: Control = $Punto
@onready var _cartel: Label = $Cartel
@onready var _subtitulo: PanelContainer = $Subtitulo
@onready var _texto: Label = $Subtitulo/Renglones/Texto
@onready var _nombre: Label = $Subtitulo/Renglones/Nombre
@onready var _opciones: PanelContainer = $Opciones
@onready var _objetivo: Label = $Objetivo
@onready var _telon: ColorRect = $Telon
@onready var _titulo: Label = $Titulo
@onready var _pausa: Control = $Pausa
@onready var _seguir: Button = $Pausa/Botones/Seguir
@onready var _balanceo: CheckButton = $Pausa/Botones/Balanceo
@onready var _ajustes: Ajustes = $Pausa/Ajustes


func _ready() -> void:
	mostrar_cartel("")
	mostrar_subtitulo("")
	mostrar_opciones([] as Array[String], 0)
	mostrar_objetivo("")
	_pausa.hide()
	_aviso.hide()
	_seguir.pressed.connect(pausar.bind(false))
	_balanceo.button_pressed = Opciones.balanceo
	_balanceo.toggled.connect(_al_cambiar_balanceo)
	($Pausa/Botones/Ajustes as Button).pressed.connect(_abrir_ajustes)
	_ajustes.cerrado.connect(_al_cerrar_ajustes)
	($Pausa/Botones/DeNuevo as Button).pressed.connect(_empezar_de_nuevo)
	($Pausa/Botones/Siguiente as Button).pressed.connect(_ir_a_siguiente)
	($Pausa/Botones/Inicio as Button).pressed.connect(_ir_a.bind(Capitulo.INICIO))
	($Pausa/Botones/Salir as Button).pressed.connect(get_tree().quit)


func _unhandled_input(evento: InputEvent) -> void:
	if _aviso.visible:
		if evento.is_action_pressed("interactuar"):
			_aviso.hide()
			get_viewport().set_input_as_handled()
			aviso_aceptado.emit()
		elif not evento.is_action_pressed("pausa"):
			return
	if evento.is_action_pressed("pausa") and not _termino:
		pausar(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not _termino and not OS.has_feature("editor"):
		pausar(true)


func _abrir_ajustes() -> void:
	($Pausa/Botones as Control).hide()
	_ajustes.abrir()


func _al_cerrar_ajustes() -> void:
	($Pausa/Botones as Control).show()
	($Pausa/Botones/Ajustes as Button).grab_focus()


func pausar(si: bool) -> void:
	# Cambiar de ventana con los ajustes abiertos no los cierra
	if si and _ajustes.visible:
		return
	get_tree().paused = si
	_pausa.visible = si
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if si else Input.MOUSE_MODE_CAPTURED
	if si:
		_seguir.grab_focus()


func mostrar_cartel(texto: String) -> void:
	_cartel.text = "E   " + texto
	_cartel.visible = texto != ""
	_punto.modulate.a = 1.0 if texto != "" else 0.35


func mostrar_subtitulo(texto: String, quien := "") -> void:
	_texto.text = texto
	_nombre.text = quien
	_nombre.visible = quien != ""
	_subtitulo.visible = texto != ""


## Lista de respuestas, con la elegida resaltada. Vacía la oculta.
func mostrar_opciones(textos: Array[String], elegida: int) -> void:
	_opciones.visible = not textos.is_empty()
	_punto.visible = textos.is_empty()
	if textos.is_empty():
		return
	mostrar_subtitulo("")
	var renglones := $Opciones/Renglones.get_children()
	for i in renglones.size():
		var renglon: Label = renglones[i]
		renglon.visible = i < textos.size()
		if renglon.visible:
			renglon.text = "%d   %s" % [i + 1, textos[i]]
			renglon.add_theme_color_override("font_color", COLOR_ELEGIDA if i == elegida else COLOR_OPCION)


func mostrar_objetivo(texto: String) -> void:
	if _cambio_objetivo:
		_cambio_objetivo.kill()
	_cambio_objetivo = create_tween()
	var t := _cambio_objetivo
	t.tween_property(_objetivo, "modulate:a", 0.0, 0.3)
	if texto != "":
		t.tween_callback(_objetivo.set_text.bind("Objetivo: " + texto))
		t.tween_property(_objetivo, "modulate:a", 1.0, 0.8)


func mostrar_titulo(texto: String) -> void:
	_titulo.text = texto
	_titulo.modulate.a = 0.0
	_titulo.create_tween().tween_property(_titulo, "modulate:a", 1.0, 1.2)


func abrir_telon(segundos: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_telon, "color:a", 0.0, segundos).set_trans(Tween.TRANS_SINE)
	t.tween_property(_titulo, "modulate:a", 0.0, segundos * 0.6)
	await t.finished


func cerrar_telon(segundos: float) -> void:
	mostrar_cartel("")
	mostrar_subtitulo("")
	var t := create_tween()
	t.tween_property(_telon, "color:a", 1.0, segundos).set_trans(Tween.TRANS_SINE)
	await t.finished


## Al terminar un capítulo: seguir con el próximo, volver a jugar o salir.
func mostrar_final(siguiente := "", escena := "") -> void:
	_termino = true
	_seguir.hide()
	_balanceo.hide()
	($Pausa/Botones/Ajustes as Button).hide()
	(_pausa as ColorRect).color.a = 0.0
	($Pausa/Botones as Control).position.y += 230.0
	_siguiente = escena
	($Pausa/Botones/Siguiente as Button).text = siguiente
	($Pausa/Botones/Siguiente as Button).visible = escena != ""
	_pausa.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	($Pausa/Botones/Siguiente as Button if escena != "" else $Pausa/Botones/DeNuevo as Button).grab_focus()
	if escena != "":
		_seguir_solo(siguiente)


## La historia continúa aunque no se toque nada. En las pruebas, que abren el capítulo por dentro, espera.
func _seguir_solo(siguiente: String) -> void:
	for faltan in range(SIGUE_SOLO, 0, -1):
		($Pausa/Botones/Siguiente as Button).text = "%s (%d)" % [siguiente, faltan]
		await get_tree().create_timer(1.0).timeout
	if get_tree().current_scene == get_parent():
		_ir_a_siguiente()


func _al_cambiar_balanceo(si: bool) -> void:
	Opciones.balanceo = si


## Aviso de contenido, antes de empezar. Sigue con E.
func mostrar_aviso(texto: String) -> void:
	($Aviso/Texto as Label).text = texto
	_aviso.show()
	_punto.hide()
	await aviso_aceptado
	_punto.show()


## Cartel breve arriba a la derecha, por ejemplo al guardar algo.
func mostrar_mensaje(texto: String, segundos := 6.0) -> void:
	_mensaje.text = texto
	var t := _mensaje.create_tween()
	t.tween_property(_mensaje, "modulate:a", 1.0, 0.5)
	t.tween_interval(segundos)
	t.tween_property(_mensaje, "modulate:a", 0.0, 0.8)


## Fogonazo de la cámara de fotos.
func destellar() -> void:
	_destello.color.a = 1.0
	_destello.create_tween().tween_property(_destello, "color:a", 0.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _ir_a_siguiente() -> void:
	_ir_a(_siguiente)


func _ir_a(escena: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(escena)


func _empezar_de_nuevo() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func sin_telon() -> void:
	_telon.color.a = 0.0
	_titulo.modulate.a = 0.0
