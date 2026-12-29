class_name Jugador
extends CharacterBody3D
## Chico de 13 años en primera persona: camina, mira y usa lo que tiene enfrente.
## El cuerpo se mueve a paso fijo (física) y la vista se acomoda en cada cuadro, para que no tiemble.

signal enfoque_cambiado(texto: String)
signal pisada(corriendo: bool)

## Metros por segundo: paso tranquilo de noche, dentro de una casa.
const VELOCIDAD := 1.55
const VELOCIDAD_ATRAS := 1.1
const VELOCIDAD_CORRIENDO := 3.0
## Metros por segundo, por segundo: tarda unas 4 décimas en tomar velocidad y frena un poco antes.
const ACELERACION := 4.0
const FRENADO := 5.5
const SENSIBILIDAD_MOUSE := 0.0018
const SENSIBILIDAD_JOYSTICK := 2.2
const LARGO_PASO := 0.72
## Corriendo, el paso se estira: cuántos metros más por cada metro por segundo de más.
const ESTIRA := 0.24
## Balanceo: cuánto baja, cuánto va a los costados (metros) y cuánto se inclina (radianes).
const BALANCEO_ALTO := 0.014
const BALANCEO_ANCHO := 0.008
const BALANCEO_GIRO := 0.0035

## A los 13 años mide 1,55 m, así que los ojos quedan a 1,43.
@export var altura_ojos := 1.43
## Cuánto lo frena lo que lleva encima: 1 es sin carga.
@export var soltura := 1.0

## En falso no camina ni usa cosas: durante charlas y escenas.
var libre := true
## Mientras mira algo del inventario: no camina, no gira ni usa cosas.
var ocupado := false
## Con Mayúsculas va más rápido. Solo en las escenas donde tiene sentido.
var puede_correr := false
## Distancia caminada, medida en pasos: cada número entero es un pie que apoya.
var _marcha := 0.0
## Cuánto se nota la caminata: 0 quieto, 1 a toda velocidad.
var _ritmo := 0.0
var _giro: Tween
var _ultimo_texto := ""

@onready var _ojos: Node3D = $Ojos
@onready var _camara: Camera3D = $Ojos/Camara
@onready var _rayo: RayCast3D = $Ojos/Camara/Rayo
@onready var _suelo: RayCast3D = $Suelo
@onready var _sonido_paso: AudioStreamPlayer3D = $Paso


func _ready() -> void:
	_rayo.add_exception(self)  # si no, con la vista más alta el rayo choca con su propio cuerpo
	_seguir_cuerpo()


func _unhandled_input(evento: InputEvent) -> void:
	if ocupado:
		return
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


## Pone la vista en esa dirección, sin transición: al volver de una cámara de guion.
func orientar(base: Basis) -> void:
	var giro := base.get_euler()
	rotation.y = giro.y
	_ojos.rotation.x = giro.x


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
	if not libre or ocupado:
		return null
	return _rayo.get_collider() as Interactuable


func _process(delta: float) -> void:
	if not ocupado:
		mirar(Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo") * SENSIBILIDAD_JOYSTICK * delta)
	_seguir_cuerpo()
	_balancear(delta)


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector("izquierda", "derecha", "adelante", "atras") if libre and not ocupado else Vector2.ZERO
	var rapidez := lerpf(VELOCIDAD_CORRIENDO if corriendo() else VELOCIDAD, VELOCIDAD_ATRAS, clampf(entrada.y, 0.0, 1.0)) * soltura
	var meta := global_basis * Vector3(entrada.x, 0.0, entrada.y) * rapidez
	var plana := Vector3(velocity.x, 0.0, velocity.z)
	plana = plana.move_toward(meta, (ACELERACION if entrada != Vector2.ZERO else FRENADO) * delta)
	velocity = Vector3(plana.x, velocity.y, plana.z) + get_gravity() * delta
	move_and_slide()
	_caminar(delta)
	_enfocar()


## Avisa cuando cambia lo que se puede usar con E.
func _enfocar() -> void:
	var objeto := enfocado()
	var texto := objeto.texto() if objeto else ""
	if texto != _ultimo_texto:
		_ultimo_texto = texto
		enfoque_cambiado.emit(texto)


func corriendo() -> bool:
	return puede_correr and libre and not ocupado and Input.is_action_pressed("correr")


## La vista va suelta del cuerpo y toma su posición ya suavizada entre dos pasos de física.
func _seguir_cuerpo() -> void:
	_ojos.global_position = get_global_transform_interpolated().origin + Vector3(0.0, altura_ojos, 0.0)
	_ojos.rotation.y = rotation.y


## Avanza la marcha y hace sonar un paso cada vez que un pie apoya.
func _caminar(delta: float) -> void:
	if not is_on_floor():
		# Al bajar un escalón o caer, no se cuentan pasos en el aire.
		_ritmo = move_toward(_ritmo, 0.0, 4.0 * delta)
		return
	var real := get_real_velocity()
	var rapidez := Vector2(real.x, real.z).length()
	var antes := floori(_marcha)
	_marcha += rapidez * delta / (LARGO_PASO + maxf(0.0, rapidez - VELOCIDAD) * ESTIRA)
	_ritmo = move_toward(_ritmo, clampf(rapidez / VELOCIDAD, 0.0, 1.0), 4.0 * delta)
	if floori(_marcha) != antes:
		_pisar()
	elif rapidez < 0.05 and _marcha != roundf(_marcha):
		# Al frenar a mitad de camino, junta los pies: el próximo paso empieza de cero.
		if _marcha - antes > 0.45:
			_pisar(-7.0)
		_marcha = float(antes)


func _pisar(volumen := 0.0) -> void:
	var piso := _suelo.get_collider() as Piso
	if piso == null:
		return
	_sonido_paso.position.x = 0.12 if floori(_marcha) % 2 == 0 else -0.12
	_sonido_paso.volume_db = volumen + (4.0 if corriendo() else 0.0)
	_sonido_paso.stream = piso.pasos
	_sonido_paso.play()
	pisada.emit(corriendo())


## La cabeza está abajo cuando el pie apoya, y se inclina apenas hacia ese lado.
func _balancear(delta: float) -> void:
	var fuerza := _ritmo if Opciones.balanceo else 0.0
	var lado := sin(_marcha * PI)
	var meta := Vector3(lado * BALANCEO_ANCHO, -(0.5 + 0.5 * cos(_marcha * TAU)) * BALANCEO_ALTO, 0.0) * fuerza
	var corre := _zancada() if Opciones.balanceo else Vector3.ZERO
	meta += Vector3(corre.x, corre.y, 0.0)
	var suave := 1.0 - exp(-18.0 * delta)
	_camara.position = _camara.position.lerp(meta, suave)
	_camara.rotation.z = lerpf(_camara.rotation.z, -lado * BALANCEO_GIRO * fuerza + corre.z, suave)


## Lo que le suma correr: costado y alto en metros, y ladeo en radianes.
func _zancada() -> Vector3:
	return Vector3.ZERO
