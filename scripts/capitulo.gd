class_name Capitulo
extends Node3D
## Lo que comparten todos los capítulos: jugador, pantalla, diálogos, cámara de las escenas y choques.

## La historia sigue en otra escena.
signal sigue(escena: String)

const INICIO := "res://escenas/inicio.tscn"
## El color de película de los capítulos que no tienen el suyo: apagado y con más contraste, como en Longdon.
const SATURACION := 0.8
const CONTRASTE := 1.13

@onready var _jugador: Jugador = $Jugador
@onready var _pantalla: Pantalla = $Pantalla
@onready var _dialogo: Dialogo = $Dialogo
@onready var _camara_guion: Camera3D = $CamaraGuion


## Los capítulos la llaman al principio de su _ready.
func preparar(choques: Array[Array]) -> void:
	_armar_choques(choques)
	_dar_color()
	_jugador.enfoque_cambiado.connect(_pantalla.mostrar_cartel)
	_dialogo.linea.connect(_al_hablar)
	_dialogo.opciones.connect(_pantalla.mostrar_opciones)
	_pantalla.visor.abierto.connect(func(si: bool) -> void: _jugador.ocupado = si)
	for personaje in personajes():
		_dialogo.lugares[personaje.nombre] = personaje
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _dar_color() -> void:
	for mundo: WorldEnvironment in find_children("*", "WorldEnvironment"):
		if not mundo.environment.adjustment_enabled:
			mundo.environment.adjustment_enabled = true
			mundo.environment.adjustment_saturation = SATURACION
			mundo.environment.adjustment_contrast = CONTRASTE


func personajes() -> Array[Personaje]:
	var todos: Array[Personaje] = []
	todos.assign(find_children("*", "StaticBody3D", false).filter(func(n: Node) -> bool: return n is Personaje))
	return todos


## Cajas de choque: centro y medida, en metros. Los modelos no tienen choque propio.
func _armar_choques(choques: Array[Array]) -> void:
	var mundo := StaticBody3D.new()
	mundo.name = "Choques"
	add_child(mundo)
	for datos in choques:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = datos[1]
		forma.shape = caja
		forma.position = datos[0]
		mundo.add_child(forma)


## Muestra la línea y gira la vista hacia quien habla.
func _al_hablar(quien: String, texto: String) -> void:
	_pantalla.mostrar_subtitulo(texto, quien)
	for personaje in personajes():
		if personaje.nombre == quien:
			_jugador.girar_hacia(personaje.global_position + Vector3(0, personaje.altura_cara, 0))


func _mover_camara(meta: Transform3D, segundos: float) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_camara_guion, "global_transform", meta, segundos)
	await t.finished


## Reloj que se detiene con la pausa.
func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout


## Pasa a la escena que sigue. En las pruebas, que abren el capítulo por dentro, solo avisa.
func _seguir_en(escena: String) -> void:
	sigue.emit(escena)
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(escena)
