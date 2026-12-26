class_name SalaDeSonidos
extends Node3D
## Sala de prueba, fuera de la historia: un botón para cada sonido del combate, y cada archivo tal como vino.

const OJO := Vector3(0, 1.65, -6.0)
const COLOR_SONANDO := Color(1.0, 0.82, 0.5)

@export var suelo: Material
@export var fal_grabado: AudioStream

var _crudo: AudioStreamPlayer
var _boton_crudo: Button
var _de_bucle: Dictionary[StringName, Button] = {}
var _sonando: Array[String] = []

@onready var _camara: Camera3D = $Temblor/Camara
@onready var _efectos: EfectosTiro = $Efectos
@onready var _estado: Label = $Panel/Estado
@onready var _juego: GridContainer = $Panel/Lista/Renglones/Juego
@onready var _archivos: GridContainer = $Panel/Lista/Renglones/Archivos


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	($Campo.find_children("Suelo*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = suelo
	_crudo = AudioStreamPlayer.new()
	_crudo.finished.connect(_al_terminar_crudo)
	add_child(_crudo)
	Sonidos.sono.connect(_al_sonar)
	_botones_del_juego()
	_botones_de_archivos()
	($Panel/Pie/Silencio as Button).pressed.connect(silencio)
	($Panel/Pie/Volver as Button).pressed.connect(_volver)
	Sonidos.bucle(&"viento_suave")
	_marcar_bucles()
	(_juego.get_child(0) as Button).grab_focus()


func _exit_tree() -> void:
	Sonidos.callar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_volver()


func _botones_del_juego() -> void:
	_boton("FAL a 5 m", func() -> void: _tirar_fal(5.0))
	_boton("FAL a 100 m", func() -> void: _tirar_fal(100.0))
	_boton("FAL a 200 m (lejos)", func() -> void: _tirar_fal(200.0))
	_boton("MAG: ráfaga de 12", _tirar_mag)
	_boton("Explosión a 14 m", func() -> void: Explosion.en(self, _adelante(14.0)))
	_boton("Explosión a 680 m (tarda 2 s)", _explotar_lejos)
	_boton("Tiro que pasa a 1 m", func() -> void: _pasar_tiro(1.0))
	_boton("Tiro que pasa a 3 m (no silba)", func() -> void: _pasar_tiro(3.0))
	_boton("Bengala (prende a los 2,2 s)", func() -> void: Bengala.lanzar(self, _adelante(170.0)))
	_boton_bucle("Viento suave", &"viento_suave")
	_boton_bucle("Viento fuerte", &"viento_fuerte")
	_boton_bucle("Batalla a lo lejos", &"batalla_lejana")
	_boton_bucle("Llovizna", &"llovizna")
	_boton_bucle("Radio con estática", &"radio_estatica")


## Los archivos sin variación ni distancia. Se toca de nuevo para cortar.
func _botones_de_archivos() -> void:
	for id in Sonidos.tabla.filas:
		var fila := Sonidos.tabla.filas[id]
		for archivo in fila.archivos:
			var boton := _crear_boton(archivo.get_file(), _archivos)
			if archivo.begins_with("Archivo_Rotondo"):
				boton.text += "  (cap. 7)"
			boton.pressed.connect(func() -> void: _tocar_crudo(boton, archivo.get_file(), Sonidos.tabla.grabacion(archivo)))
	var grabado := _crear_boton("Para comparar: el FAL de ahora", _archivos)
	grabado.pressed.connect(func() -> void: _tocar_crudo(grabado, "FAL de ahora, de grabaciones reales", fal_grabado))


func _boton(texto: String, hacer: Callable) -> void:
	_crear_boton(texto, _juego).pressed.connect(func() -> void:
		_sonando.clear()
		hacer.call())


func _boton_bucle(texto: String, id: StringName) -> void:
	var boton := _crear_boton(texto, _juego)
	boton.toggle_mode = true
	boton.add_theme_color_override("font_pressed_color", COLOR_SONANDO)
	boton.add_theme_color_override("font_hover_pressed_color", COLOR_SONANDO)
	_de_bucle[id] = boton
	boton.toggled.connect(func(si: bool) -> void:
		_sonando.clear()
		if si:
			Sonidos.bucle(id)
		else:
			Sonidos.parar(id)
			_estado.text = "Se va apagando: %s" % texto.to_lower())


func _crear_boton(texto: String, donde: Container) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.clip_text = true
	boton.custom_minimum_size.y = 40.0
	donde.add_child(boton)
	return boton


## Un punto a esa distancia, en la parte de la pantalla que el panel deja libre.
func _adelante(metros: float) -> Vector3:
	return Vector3(OJO.x, 0.0, OJO.z - metros)


func _tirar_fal(metros: float) -> void:
	var boca := _adelante(metros) + Vector3(0, 1.4, 0)
	Sonidos.disparo_fal(boca)
	_efectos.fogonazo(boca, Vector3.BACK, 1.6 + metros * 0.03)


func _tirar_mag() -> void:
	var boca := _adelante(9.0) + Vector3(0, 0.9, 0)
	Sonidos.rafaga_mag(boca, func() -> void: _efectos.fogonazo(boca, Vector3.BACK, 3.4))


func _explotar_lejos() -> void:
	Explosion.en(self, _adelante(680.0))
	_estado.text = "Primero se ve. El sonido llega en 2 segundos"


func _pasar_tiro(a: float) -> void:
	var lado := Vector3(a, OJO.y, 0)
	if not Sonidos.pasa_bala(lado + Vector3(0, 0, -90), lado + Vector3(0, 0, 30)):
		_estado.text = "Pasó a %d m: no silba" % roundi(a)


func _tocar_crudo(boton: Button, nombre: String, sonido: AudioStream) -> void:
	var mismo := boton == _boton_crudo
	_crudo.stop()
	_al_terminar_crudo()
	if mismo:
		return
	_boton_crudo = boton
	boton.add_theme_color_override("font_color", COLOR_SONANDO)
	_crudo.stream = sonido
	_crudo.play()
	_estado.text = "%s · tal como vino" % nombre


func _al_terminar_crudo() -> void:
	if _boton_crudo:
		_boton_crudo.remove_theme_color_override("font_color")
	_boton_crudo = null


func silencio() -> void:
	_crudo.stop()
	_al_terminar_crudo()
	Sonidos.callar()
	_marcar_bucles()
	_estado.text = "Silencio"


func _marcar_bucles() -> void:
	for id in _de_bucle:
		_de_bucle[id].set_pressed_no_signal(Sonidos.sonando(id))


func _al_sonar(archivo: String, distancia: float, tono: float) -> void:
	var partes: Array[String] = [archivo]
	if distancia > 0.5:
		partes.append("a %d m" % roundi(distancia))
	if not is_equal_approx(tono, 1.0):
		partes.append("tono %+.1f %%" % ((tono - 1.0) * 100.0))
	_sonando.append(" · ".join(partes))
	_estado.text = "\n".join(_sonando.slice(-4))


func _volver() -> void:
	get_tree().change_scene_to_file(Capitulo.INICIO)
