class_name EnLaMano
extends Node3D
## Un papel o una foto que Martín sostiene frente a los ojos. Va colgado de la cámara del jugador.

## Tamaño de la hoja con la que se modelaron las manos, y dónde la agarran: desde la esquina de abajo.
const HOJA := Vector2(0.148, 0.2)
const AGARRE := Vector2(0.016, 0.028)
## La hoja queda apenas por delante de los dedos.
const DELANTE := 0.013
const LEJOS := Vector3(0.0, -0.42, -0.3)

## Dónde queda para leerla, y más abajo, para ver a quien está enfrente.
@export var cerca := Vector3(0.0, -0.035, -0.31)
@export var baja := Vector3(0.0, -0.135, -0.33)

var _movimiento: Tween

@onready var _hoja: MeshInstance3D = $Hoja
@onready var _derecha: Array[Node] = $Manos.find_children("*Derecha", "MeshInstance3D")


func _ready() -> void:
	position = LEJOS
	hide()


## Una carta se sostiene con las dos manos; una foto, con la izquierda.
func levantar(imagen: Texture2D, medida: Vector2, segundos := 1.2) -> void:
	(_hoja.mesh as QuadMesh).size = medida
	(_hoja.get_active_material(0) as BaseMaterial3D).albedo_texture = imagen
	_hoja.position = Vector3((medida.x - HOJA.x) / 2.0, (medida.y - HOJA.y) / 2.0, DELANTE)
	for mano: MeshInstance3D in _derecha:
		mano.visible = medida.x >= HOJA.x
	show()
	await mover_a(cerca, segundos)


func mover_a(donde: Vector3, segundos := 0.9) -> void:
	if _movimiento:
		_movimiento.kill()
	_movimiento = create_tween().set_trans(Tween.TRANS_SINE)
	_movimiento.tween_property(self, "position", donde, segundos)
	await _movimiento.finished


func guardar(segundos := 0.9) -> void:
	await mover_a(LEJOS, segundos)
	hide()
