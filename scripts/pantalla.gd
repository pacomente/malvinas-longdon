class_name Pantalla
extends CanvasLayer
## Lo que se dibuja arriba del juego: cartel de E, subtítulos, título, fundido y pausa.

@onready var _punto: Control = $Punto
@onready var _cartel: Label = $Cartel
@onready var _subtitulo: PanelContainer = $Subtitulo
@onready var _texto: Label = $Subtitulo/Texto
@onready var _telon: ColorRect = $Telon
@onready var _titulo: Label = $Titulo
@onready var _pausa: Control = $Pausa
@onready var _seguir: Button = $Pausa/Botones/Seguir


func _ready() -> void:
	mostrar_cartel("")
	mostrar_subtitulo("")
	_pausa.hide()
	_seguir.pressed.connect(pausar.bind(false))
	($Pausa/Botones/Salir as Button).pressed.connect(get_tree().quit)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		pausar(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not OS.has_feature("editor"):
		pausar(true)


func pausar(si: bool) -> void:
	get_tree().paused = si
	_pausa.visible = si
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if si else Input.MOUSE_MODE_CAPTURED
	if si:
		_seguir.grab_focus()


func mostrar_cartel(texto: String) -> void:
	_cartel.text = "E   " + texto
	_cartel.visible = texto != ""
	_punto.modulate.a = 1.0 if texto != "" else 0.35


func mostrar_subtitulo(texto: String) -> void:
	_texto.text = texto
	_subtitulo.visible = texto != ""


func abrir_telon(titulo: String) -> void:
	_titulo.text = titulo
	_titulo.modulate.a = 0.0
	_telon.color.a = 1.0
	var t := create_tween()
	t.tween_property(_titulo, "modulate:a", 1.0, 1.2)
	t.tween_interval(2.0)
	t.tween_property(_telon, "color:a", 0.0, 3.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_titulo, "modulate:a", 0.0, 2.0)


func sin_telon() -> void:
	_telon.color.a = 0.0
	_titulo.modulate.a = 0.0
