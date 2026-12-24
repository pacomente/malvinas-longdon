class_name Jugador
extends CharacterBody3D
## Chico de 13 años en primera persona: camina, mira y usa lo que tiene enfrente.

signal enfoque_cambiado(texto: String)

const VELOCIDAD := 1.7
const ACELERACION := 9.0
const SENSIBILIDAD_MOUSE := 0.0018
const SENSIBILIDAD_JOYSTICK := 2.2
const LARGO_PASO := 0.62

@export var pasos: Array[AudioStream] = []

## En falso no camina ni usa cosas: durante charlas y escenas.
var libre := true
var _recorrido := 0.0
var _giro: Tween
var _ultimo_texto := ""

@onready var _ojos: Node3D = $Ojos
@onready var _camara: Camera3D = $Ojos/Camara
@onready var _rayo: RayCast3D = $Ojos/Camara/Rayo
@onready var _sonido_paso: AudioStreamPlayer = $Paso


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mirar((evento as InputEventMouseMotion).relative * SENSIBILIDAD_MOUSE)
	elif evento.is_action_pressed("interactuar"):
		var objeto := enfocado()
		if objeto:
			get_viewport().set_input_as_handled()
			objeto.usar()


func mirar(giro: Vector2) -> void:
	rotate_y(-giro.x)
	_ojos.rotation.x = clampf(_ojos.rotation.x - giro.y, -1.35, 1.35)


func camara() -> Camera3D:
	return _camara


## Gira la vista de a poco hacia un punto, por ejemplo hacia quien habla.
func girar_hacia(punto: Vector3) -> void:
	var d := punto - _ojos.global_position
	if _giro:
		_giro.kill()
	_giro = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_giro.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(-d.x, -d.z)), 0.8)
	_giro.tween_property(_ojos, "rotation:x", atan2(d.y, Vector2(d.x, d.z).length()), 0.8)


## El objeto que tiene enfrente y al alcance, o null.
func enfocado() -> Interactuable:
	if not libre:
		return null
	return _rayo.get_collider() as Interactuable


func _physics_process(delta: float) -> void:
	mirar(Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo") * SENSIBILIDAD_JOYSTICK * delta)

	var entrada := Input.get_vector("izquierda", "derecha", "adelante", "atras") if libre else Vector2.ZERO
	var meta := global_basis * Vector3(entrada.x, 0.0, entrada.y) * VELOCIDAD
	velocity.x = lerpf(velocity.x, meta.x, 1.0 - exp(-ACELERACION * delta))
	velocity.z = lerpf(velocity.z, meta.z, 1.0 - exp(-ACELERACION * delta))
	velocity += get_gravity() * delta
	move_and_slide()
	_caminar(Vector2(velocity.x, velocity.z).length() * delta)

	var objeto := enfocado()
	var texto := objeto.texto() if objeto else ""
	if texto != _ultimo_texto:
		_ultimo_texto = texto
		enfoque_cambiado.emit(texto)


## Balanceo suave de la cámara y sonido de cada paso.
func _caminar(distancia: float) -> void:
	var antes := int(_recorrido / LARGO_PASO)
	_recorrido += distancia
	_camara.position.y = -absf(sin(_recorrido / LARGO_PASO * PI)) * 0.012
	if int(_recorrido / LARGO_PASO) != antes and not pasos.is_empty():
		_sonido_paso.stream = pasos.pick_random()
		_sonido_paso.pitch_scale = randf_range(0.85, 1.0)
		_sonido_paso.play()
