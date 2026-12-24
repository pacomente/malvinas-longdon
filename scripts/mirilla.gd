class_name Mirilla
extends Node3D
## Mirar para afuera por las rendijas de una persiana: la vista apenas gira y las tablitas tapan casi todo.
## El nodo mira hacia donde está lo que importa; la persiana queda siempre en el plano XY del mundo.

signal apartado

const SENSIBILIDAD := 0.0009
const SENSIBILIDAD_JOYSTICK := 0.7
const LIMITE_GIRO := 0.42
const LIMITE_ALTO := 0.14
const PASO := 0.062
const TABLITAS := 24
## Tablita rota, a la altura de los ojos: por ahí se ve un poco más.
const ROTA := 11

@export var distancia_persiana := 0.17

var activa := false
var _giro := Vector2.ZERO
var _base: Basis

@onready var _camara: Camera3D = $Camara


func _ready() -> void:
	_base = _camara.basis
	_armar_persiana()
	hide()


func _armar_persiana() -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(12.0, 1.0, 0.012)
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Color(0.05, 0.055, 0.05)
	pintura.roughness = 0.6
	caja.material = pintura
	var tablitas := MultiMesh.new()
	tablitas.transform_format = MultiMesh.TRANSFORM_3D
	tablitas.mesh = caja
	tablitas.instance_count = TABLITAS
	for i in TABLITAS:
		var alto := PASO - 0.026
		var y := (i - ROTA) * PASO
		if i == ROTA:
			alto *= 0.3
			y -= 0.024
		tablitas.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, alto, 1)), Vector3(0, y, 0)))
	var persiana := MultiMeshInstance3D.new()
	persiana.multimesh = tablitas
	persiana.top_level = true
	add_child(persiana)
	persiana.global_transform = Transform3D(Basis.IDENTITY, global_position + Vector3(4.5, 0.0, -distancia_persiana))
	visibility_changed.connect(func() -> void: persiana.visible = visible)


func asomarse() -> void:
	show()
	_giro = Vector2.ZERO
	_camara.make_current()
	activa = true


func apartarse() -> void:
	if activa:
		activa = false
		apartado.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if not activa:
		return
	if evento is InputEventMouseMotion:
		_mirar((evento as InputEventMouseMotion).relative * SENSIBILIDAD)
	elif evento.is_action_pressed("interactuar") or evento.is_action_pressed("atras"):
		get_viewport().set_input_as_handled()
		apartarse()


func _process(delta: float) -> void:
	if activa:
		_mirar(Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo") * SENSIBILIDAD_JOYSTICK * delta)


func _mirar(cuanto: Vector2) -> void:
	_giro.x = clampf(_giro.x - cuanto.x, -LIMITE_GIRO, LIMITE_GIRO)
	_giro.y = clampf(_giro.y - cuanto.y, -LIMITE_ALTO, LIMITE_ALTO)
	_camara.basis = Basis(Vector3.UP, _giro.x) * _base * Basis(Vector3.RIGHT, _giro.y)
	_camara.position = Vector3(0.0, _giro.y * 0.16, 0.0)
