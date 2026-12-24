class_name Capitulo1
extends Node3D
## Capítulo uno: La Plata, madrugada del 24 de marzo de 1976.
## Martín se despierta, escucha el comunicado, habla con sus padres y mira por la ventana.

enum Paso { DESPERTAR, IR_A_LA_COCINA, COMUNICADO, CHARLA, VENTANA, CAMION, FIN }

const OBJETIVO_COCINA := "Andá a la cocina"
const OBJETIVO_CHARLA := "Hablá con mamá o papá"
const OBJETIVO_VENTANA := "Mirá por la ventana"
const TITULO := "La Plata, 24 de marzo de 1976"
const TITULO_FINAL := "1977"
const DISTANCIA_RADIO := 1.95
## Segundos desde que se asoma hasta que empieza el fundido, con el camión ya pasando.
const ESPERA_CAMION := 4.6

## Cajas de choque: centro y medida, en metros. Los muebles son modelos sin choque propio.
const CHOQUES: Array[Array] = [
	[Vector3(0, -0.1, 3), Vector3(5, 0.2, 11)],             # piso
	# Cocina
	[Vector3(-1.9, 1.3, 0), Vector3(0.2, 2.8, 4.2)],
	[Vector3(1.9, 1.3, 0), Vector3(0.2, 2.8, 4.2)],
	[Vector3(0, 1.3, -2.0), Vector3(4, 2.8, 0.2)],
	[Vector3(-1.21, 1.3, 1.98), Vector3(1.22, 2.8, 0.16)],
	[Vector3(1.02, 1.3, 1.98), Vector3(1.6, 2.8, 0.16)],
	[Vector3(-0.49, 1.0, 1.5), Vector3(0.12, 2.0, 0.78)],   # hoja de la puerta
	[Vector3(0.05, 0.38, -0.55), Vector3(1.28, 0.76, 0.9)], # mesa
	[Vector3(1.52, 0.5, -1.15), Vector3(0.6, 1.0, 1.5)],    # cocina y mesada
	# Pasillo
	[Vector3(-1.0, 1.3, 3.2), Vector3(0.2, 2.8, 2.4)],
	[Vector3(0.62, 1.3, 3.2), Vector3(0.2, 2.8, 2.4)],
	# Pieza de Martín
	[Vector3(-1.21, 1.3, 4.38), Vector3(1.22, 2.8, 0.16)],
	[Vector3(1.02, 1.3, 4.38), Vector3(1.6, 2.8, 0.16)],
	[Vector3(-1.85, 1.3, 6.0), Vector3(0.2, 2.8, 3.4)],
	[Vector3(1.55, 1.3, 6.0), Vector3(0.2, 2.8, 3.4)],
	[Vector3(0, 1.3, 7.7), Vector3(4, 2.8, 0.2)],
	[Vector3(0.24, 1.0, 4.87), Vector3(0.1, 2.0, 0.78)],    # hoja de la puerta
	[Vector3(-1.24, 0.35, 6.58), Vector3(1.0, 0.7, 2.0)],   # cama
	[Vector3(-0.55, 0.3, 7.36), Vector3(0.4, 0.6, 0.4)],    # mesa de luz
	[Vector3(0.58, 0.45, 7.1), Vector3(1.1, 0.9, 1.1)],     # escritorio y silla
	[Vector3(1.16, 1.0, 5.35), Vector3(0.6, 2.0, 1.2)],     # ropero
]

var paso := Paso.DESPERTAR

@onready var _jugador: Jugador = $Jugador
@onready var _radio: Radio = $Radio
@onready var _pantalla: Pantalla = $Pantalla
@onready var _dialogo: Dialogo = $Dialogo
@onready var _ventana: Ventana = $Ventana
@onready var _camion: Camion = $Camion
@onready var _camara_guion: Camera3D = $CamaraGuion
@onready var _acostado: Marker3D = $Marcas/Acostado
@onready var _sentado: Marker3D = $Marcas/Sentado
@onready var _asomado: Marker3D = $Marcas/Asomado
@onready var _padres: Array[Personaje] = [$Mama, $Papa]


func _ready() -> void:
	_armar_choques()
	for persona: Node in [$Padre, $Madre]:
		var animador: AnimationPlayer = persona.find_children("*", "AnimationPlayer")[0]
		var nombre := animador.get_animation_list()[0]
		animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		animador.play(nombre)
		animador.seek(randf() * 6.0)

	_jugador.enfoque_cambiado.connect(_pantalla.mostrar_cartel)
	_radio.subtitulo.connect(_pantalla.mostrar_subtitulo)
	_radio.comunicado_empezado.connect(_al_empezar_comunicado)
	_radio.comunicado_terminado.connect(_al_terminar_comunicado)
	_dialogo.linea.connect(_al_hablar)
	_dialogo.opciones.connect(_pantalla.mostrar_opciones)
	_dialogo.terminado.connect(_al_terminar_charla)
	_ventana.mirada.connect(_al_mirar_por_la_ventana)
	for personaje in _padres:
		personaje.hablado.connect(_al_empezar_charla)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_despertar()


func _armar_choques() -> void:
	var mundo := StaticBody3D.new()
	mundo.name = "Choques"
	add_child(mundo)
	for datos in CHOQUES:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = datos[1]
		forma.shape = caja
		forma.position = datos[0]
		mundo.add_child(forma)


## 1. Martín abre los ojos en su cama, con la radio de fondo, y se levanta.
func _despertar() -> void:
	_jugador.libre = false
	_radio.dejar_encendida()
	_camara_guion.global_transform = _acostado.global_transform
	_camara_guion.make_current()
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.6)
	_pantalla.mostrar_subtitulo("[Se escucha una radio en la cocina]")
	await _pantalla.abrir_telon(2.5)
	await _esperar(1.6)
	_pantalla.mostrar_subtitulo("")
	await _mover_camara(_sentado.global_transform, 1.8)
	await _esperar(0.4)
	await _mover_camara(_jugador.camara().global_transform, 1.9)
	_jugador.camara().make_current()
	_jugador.libre = true
	paso = Paso.IR_A_LA_COCINA
	_pantalla.mostrar_objetivo(OBJETIVO_COCINA)


## 3. Al acercarse a la radio empieza el comunicado.
func _process(_delta: float) -> void:
	if paso == Paso.IR_A_LA_COCINA and _radio.encendida \
			and _jugador.global_position.distance_to(_radio.global_position * Vector3(1, 0, 1)) < DISTANCIA_RADIO:
		_radio.empezar_comunicado()


func _al_empezar_comunicado() -> void:
	if paso == Paso.IR_A_LA_COCINA:
		paso = Paso.COMUNICADO
		_pantalla.mostrar_objetivo("")


## 4. Recién ahora se puede hablar con mamá y papá.
func _al_terminar_comunicado() -> void:
	paso = Paso.CHARLA
	for personaje in _padres:
		personaje.habilitado = true
	_pantalla.mostrar_objetivo(OBJETIVO_CHARLA)


func _al_empezar_charla(personaje: Personaje) -> void:
	for otro in _padres:
		otro.habilitado = false
	_jugador.libre = false
	_radio.bajar(true)
	_pantalla.mostrar_objetivo("")
	_dialogo.empezar(personaje.charla)


func _al_hablar(quien: String, texto: String) -> void:
	_pantalla.mostrar_subtitulo(texto, quien)
	for personaje in _padres:
		if personaje.nombre == quien:
			_jugador.girar_hacia(personaje.global_position + Vector3(0, 0.45, 0))


## 5. Queda libre para acercarse a la ventana.
func _al_terminar_charla() -> void:
	paso = Paso.VENTANA
	_jugador.libre = true
	_radio.bajar(false)
	_ventana.habilitada = true
	_pantalla.mostrar_objetivo(OBJETIVO_VENTANA)


## 6. Se asoma, pasa el camión, y todo termina en negro con el año siguiente.
func _al_mirar_por_la_ventana() -> void:
	paso = Paso.CAMION
	_jugador.libre = false
	_radio.bajar(true)
	_pantalla.mostrar_objetivo("")
	_camara_guion.global_transform = _jugador.camara().global_transform
	_camara_guion.make_current()
	_camion.pasar()
	await _mover_camara(_asomado.global_transform, 1.6)
	await _esperar(ESPERA_CAMION - 1.6)
	await _pantalla.cerrar_telon(2.4)
	_apagar_sonidos()
	await _esperar(0.8)
	_pantalla.mostrar_titulo(TITULO_FINAL)
	paso = Paso.FIN
	await _esperar(5.0)
	_pantalla.mostrar_final()


func _apagar_sonidos() -> void:
	var t := create_tween().set_parallel()
	for sonido: Node in [_radio.get_node("Audio"), _camion.get_node("Motor"), $Madrugada, $RelojPared]:
		t.tween_property(sonido, "volume_db", -60.0, 1.5)


func _mover_camara(meta: Transform3D, segundos: float) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_camara_guion, "global_transform", meta, segundos)
	await t.finished


## Reloj que se detiene con la pausa.
func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
