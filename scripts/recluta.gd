class_name Recluta
extends Jugador
## El jugador en el servicio militar: además de caminar, corre, se agacha, se tira cuerpo a tierra y salta, y se cansa.

signal cambio
signal saltado

enum Postura { PARADO, AGACHADO, TIERRA }

const OJOS := {Postura.PARADO: 1.5, Postura.AGACHADO: 1.06, Postura.TIERRA: 0.42}
const ALTO := {Postura.PARADO: 1.62, Postura.AGACHADO: 1.15, Postura.TIERRA: 0.5}
const RAPIDEZ := {Postura.PARADO: 1.7, Postura.AGACHADO: 1.05, Postura.TIERRA: 0.55}
const RAPIDEZ_CORRIENDO := 4.0
## Metros por segundo hacia arriba: pasa por encima de algo de medio metro.
const IMPULSO := 3.6

## Resistencia por segundo: corriendo se gasta; caminando o quieto se recupera.
const GASTO := 0.10
const GASTO_ARRASTRE := 0.01
const GASTO_SALTO := 0.10
const DESCANSO := 0.16
const DESCANSO_CAMINANDO := 0.08
## Agotado, no vuelve a correr hasta recuperar esto.
const RECUPERADO := 0.3

## Con esto apagado la resistencia no baja.
@export var se_cansa := false

var postura := Postura.PARADO
var resistencia := 1.0
## En falso, Espacio no hace nada.
var puede_saltar := true
## Metros por segundo corriendo.
var rapidez_corriendo := RAPIDEZ_CORRIENDO
## La escena le puso la postura y no la puede cambiar.
var postura_fija := false

var _agotado := false
var _corriendo := false
var _tween_ojos: Tween
var _en_el_aire := false
var _hundida := 0.0

@onready var _forma: CollisionShape3D = $Forma
@onready var _roce: AudioStreamPlayer = $Roce


func _ready() -> void:
	super()
	puede_correr = true
	altura_ojos = OJOS[postura]
	_forma.shape = _forma.shape.duplicate()


func _unhandled_input(evento: InputEvent) -> void:
	super(evento)
	if ocupado or not libre or postura_fija:
		return
	if evento.is_action_pressed("agacharse"):
		ponerse(Postura.PARADO if postura == Postura.AGACHADO else Postura.AGACHADO)
	elif evento.is_action_pressed("tierra"):
		ponerse(Postura.PARADO if postura == Postura.TIERRA else Postura.TIERRA)
	elif evento.is_action_pressed("saltar") and puede_saltar and enfocado() == null:
		saltar()


func mirar(giro: Vector2) -> void:
	super(giro)
	if postura == Postura.TIERRA:
		_ojos.rotation.x = clampf(_ojos.rotation.x, -0.25, 0.45)


## Cambia de postura, si arriba hay lugar.
func ponerse(nueva: Postura) -> void:
	if nueva == postura or (ALTO[nueva] > ALTO[postura] and not _hay_lugar(ALTO[nueva])):
		return
	var antes := postura
	postura = nueva
	var capsula: CapsuleShape3D = _forma.shape
	capsula.height = ALTO[nueva]
	_forma.position.y = ALTO[nueva] / 2.0
	if _tween_ojos:
		_tween_ojos.kill()
	_tween_ojos = create_tween()
	_tween_ojos.tween_property(self, "altura_ojos", OJOS[nueva], 0.65 if Postura.TIERRA in [antes, nueva] else 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_roce.volume_db = -8.0
	_roce.play(randf() * 4.0)
	cambio.emit()


func _hay_lugar(alto: float) -> bool:
	var consulta := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = (_forma.shape as CapsuleShape3D).radius * 0.9
	capsula.height = alto - 0.1
	consulta.shape = capsula
	consulta.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, alto / 2.0 + 0.05, 0))
	consulta.collision_mask = collision_mask
	consulta.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func saltar() -> void:
	if not is_on_floor():
		return
	if postura != Postura.PARADO:
		ponerse(Postura.PARADO)
		return
	velocity.y = IMPULSO
	_cansar(GASTO_SALTO)
	_pisar(-2.0)
	saltado.emit()


func corriendo() -> bool:
	return _corriendo


func agotado() -> bool:
	return _agotado


## Agotado no corre, pero con Mayúsculas igual se levanta.
func _puede_correr() -> bool:
	return puede_correr and libre and not ocupado


## Cuánto se reduce el paso, por ejemplo al apuntar.
func _freno() -> float:
	return 1.0


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector("izquierda", "derecha", "adelante", "atras") if libre and not ocupado else Vector2.ZERO
	_corriendo = Input.is_action_pressed("correr") and entrada.y < -0.5 and _puede_correr()
	if _corriendo and postura != Postura.PARADO:
		ponerse(Postura.PARADO)
	_corriendo = _corriendo and postura == Postura.PARADO and not _agotado
	var rapidez: float = rapidez_corriendo if _corriendo else RAPIDEZ[postura] * _freno() * soltura * (0.7 if entrada.y > 0.1 else 1.0)
	var meta := global_basis * Vector3(entrada.x, 0.0, entrada.y) * rapidez
	var plana := Vector3(velocity.x, 0.0, velocity.z)
	# En el aire sigue con el envión que traía
	if is_on_floor():
		plana = plana.move_toward(meta, (9.0 if entrada != Vector2.ZERO else 12.0) * delta)
	else:
		plana = plana.move_toward(meta, 2.0 * delta)
	var caia := velocity.y
	velocity = Vector3(plana.x, velocity.y, plana.z) + get_gravity() * delta
	move_and_slide()
	if is_on_floor():
		if _en_el_aire and caia < -1.5:
			_pisar(3.0)
			_hundida = clampf(-caia / 4.0, 0.0, 1.0) * 0.09
		_en_el_aire = false
		_caminar(delta)
	else:
		_en_el_aire = true
	_respirar(delta, entrada != Vector2.ZERO)
	_enfocar()


func _respirar(delta: float, anda: bool) -> void:
	if _corriendo:
		_cansar(GASTO * delta)
	elif postura == Postura.TIERRA and anda:
		_cansar(GASTO_ARRASTRE * delta)
	else:
		resistencia = minf(1.0, resistencia + (DESCANSO_CAMINANDO if anda else DESCANSO) * delta)
	if resistencia >= RECUPERADO:
		_agotado = false


func _cansar(cuanto: float) -> void:
	if not se_cansa:
		return
	resistencia = maxf(0.0, resistencia - cuanto)
	if resistencia == 0.0:
		_agotado = true


## Al caer de un salto, las rodillas amortiguan.
func _balancear(delta: float) -> void:
	super(delta)
	_hundida = move_toward(_hundida, 0.0, delta * 0.35)
	_camara.position.y -= _hundida * 0.35


## Cuerpo a tierra no hay pasos: roza el pasto.
func _pisar(volumen := 0.0) -> void:
	if postura != Postura.TIERRA:
		super(volumen - (6.0 if postura == Postura.AGACHADO else 0.0))
	elif not _roce.playing:
		_roce.volume_db = -12.0
		_roce.play(randf() * 4.0)
