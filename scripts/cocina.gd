extends Node3D
## Capítulo uno: cocina de La Plata, madrugada del 24 de marzo de 1976.

## Cajas de choque: centro y medida, en metros. Los muebles son modelos sin choque propio.
const CHOQUES: Array[Array] = [
	[Vector3(0, -0.1, 1), Vector3(5, 0.2, 7)],            # piso
	[Vector3(-1.9, 1.3, 0), Vector3(0.2, 2.8, 4.2)],      # pared izquierda
	[Vector3(1.9, 1.3, 0), Vector3(0.2, 2.8, 4.2)],       # pared derecha
	[Vector3(0, 1.3, -2.0), Vector3(4, 2.8, 0.2)],        # fondo
	[Vector3(-1.21, 1.3, 2.0), Vector3(1.22, 2.8, 0.2)],  # pared de la puerta, a la izquierda
	[Vector3(1.02, 1.3, 2.0), Vector3(1.6, 2.8, 0.2)],    # pared de la puerta, a la derecha
	[Vector3(-1.0, 1.3, 2.9), Vector3(0.2, 2.8, 1.9)],    # pasillo
	[Vector3(0.62, 1.3, 2.9), Vector3(0.2, 2.8, 1.9)],
	[Vector3(-0.2, 1.3, 3.8), Vector3(1.8, 2.8, 0.2)],
	[Vector3(-0.49, 1.0, 1.5), Vector3(0.12, 2.0, 0.78)], # hoja de la puerta
	[Vector3(0.05, 0.38, -0.55), Vector3(1.28, 0.76, 0.9)], # mesa
	[Vector3(-0.74, 0.7, -0.3), Vector3(0.52, 1.4, 0.56)],  # padre
	[Vector3(0.86, 0.7, -0.28), Vector3(0.52, 1.4, 0.56)],  # madre
	[Vector3(1.52, 0.5, -1.15), Vector3(0.6, 1.0, 1.5)],    # cocina y mesada
]

@onready var _jugador: Jugador = $Jugador
@onready var _radio: Radio = $Radio
@onready var _pantalla: Pantalla = $Pantalla


func _ready() -> void:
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

	for persona: Node in [$Padre, $Madre]:
		var animador: AnimationPlayer = persona.find_children("*", "AnimationPlayer")[0]
		var nombre := animador.get_animation_list()[0]
		animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		animador.play(nombre)
		animador.seek(randf() * 6.0)

	_jugador.enfoque_cambiado.connect(_pantalla.mostrar_cartel)
	_radio.subtitulo.connect(_pantalla.mostrar_subtitulo)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_pantalla.abrir_telon("La Plata, 24 de marzo de 1976")
