class_name Corredor
extends Personaje
## Un conscripto que hace la pista de entrenamiento por su carril: corre, se agacha, se arrastra y salta donde corresponde.
## Va parejo con el jugador, un poco adelante o un poco atrás. El capítulo lo mueve con guiar().

signal tropezo
signal llego

enum Estado { FORMADO, CORRIENDO, CAIDO, LLEGO }

## Metros por segundo al trote. Agachado y cuerpo a tierra van en TRAMOS.
const TROTE := 3.6
## Hasta qué metro de la pista va cada forma de avanzar, a cuántos metros por segundo y a qué rapidez se grabó la animación.
const TRAMOS: Array[Array] = [
	[21.6, "Trotar", TROTE, 4.4], [26.4, "AgachadoCaminar", 1.35, 0.86], [32.0, "Trotar", TROTE, 4.4],
	[39.0, "Arrastrarse", 0.62, 0.5], [INF, "Trotar", TROTE, 4.4],
]
const LARGO_SALTO := 1.8
const ALTO_SALTO := 0.3
## Metros que recorre al irse al suelo, y segundos.
const LARGO_CAIDA := 2.25
const SEGUNDOS_CAIDA := 0.75
const ZANCADA := 1.3

## Metros adelante del jugador; negativo, atrás.
@export var ventaja := 0.0
## Dónde se frena después de la llegada.
@export var frena_en := 69.0
@export var cartel := ""
@export var pasos: AudioStream

var estado := Estado.FORMADO
## Metros desde la largada.
var recorrido := 0.0
## Metro de la pista donde tropieza. Con INF no tropieza.
var tropieza_en := INF
## Donde salta: los metros de los troncos y las bolsas.
var saltos: Array[float] = []
## Desde este metro espera al jugador si le sacó mucha ventaja, para que lo vea de cerca. Con INF no espera.
var espera_desde := INF

var _descansa := false
var _andado := 0.0
var _pie := AudioStreamPlayer3D.new()

@onready var _forma: CollisionShape3D = $Forma


func _ready() -> void:
	super()
	_forma.shape = _forma.shape.duplicate()
	_pie.stream = pasos
	_pie.unit_size = 3.0
	_pie.volume_db = -5.0
	add_child(_pie)


func texto() -> String:
	return cartel if habilitado else ""


## Lo deja parado en su carril, listo para largar.
func formar(metro: float) -> void:
	estado = Estado.FORMADO
	habilitado = false
	_descansa = false
	recorrido = metro
	rotation.y = PI
	_acostar(false)
	_poner("Quieto", 1.0, 0.0)
	_ubicar(0.0)


func largar() -> void:
	estado = Estado.CORRIENDO


## Lo llama el capítulo en cada paso de física, con los metros que lleva el jugador.
func guiar(delta: float, metros_jugador: float) -> void:
	if estado != Estado.CORRIENDO:
		return
	var adelantado := recorrido - metros_jugador
	if recorrido > espera_desde and recorrido < tropieza_en and adelantado > (4.5 if _descansa else 6.0):
		_descansa = true
		_poner("Cansado")
		return
	_descansa = false
	var tramo: Array = TRAMOS.filter(func(t: Array) -> bool: return recorrido < t[0])[0]
	var ritmo := clampf(1.0 + (ventaja - adelantado) * 0.12, 0.8, 1.35)
	var alto := 0.0
	var animacion_de_ahora: String = tramo[1]
	for metro in saltos:
		var dentro := (recorrido - metro) / LARGO_SALTO + 0.5
		if dentro >= 0.0 and dentro < 1.0 and metro != tropieza_en:
			ritmo = 1.0
			alto = sin(dentro * PI) * ALTO_SALTO
			animacion_de_ahora = "Saltar"
	var rapidez: float = tramo[2] * ritmo
	if animacion_de_ahora == "Saltar":
		_poner("Saltar", 1.0, 0.1)
	else:
		_poner(animacion_de_ahora, rapidez / tramo[3], 0.12 if animacion_de_ahora == "Trotar" and _animador.current_animation == "Saltar" else 0.4)
	recorrido += rapidez * delta
	_ubicar(alto)
	_sonar(rapidez * delta, animacion_de_ahora == "Trotar")
	if recorrido >= tropieza_en - 0.25:
		_tropezar()
	elif recorrido >= frena_en:
		_llegar()


func _tropezar() -> void:
	estado = Estado.CAIDO
	_poner("Caer", 1.0, 0.08, false)
	var t := create_tween()
	t.tween_property(self, "recorrido", recorrido + LARGO_CAIDA, SEGUNDOS_CAIDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(k: float) -> void: _ubicar(sin(k * PI) * 0.12), 0.0, 1.0, SEGUNDOS_CAIDA)
	t.tween_callback(_acostar.bind(true))
	t.tween_interval(0.2)
	t.tween_callback(_poner.bind("Caido", 1.0, 0.3))
	tropezo.emit()


## Se levanta. Se puede esperar con await.
func levantarse() -> void:
	habilitado = false
	_poner("Levantarse", 1.0, 0.2, false)
	await get_tree().create_timer(_animador.get_animation("Levantarse").length, false).timeout
	_acostar(false)
	_poner("Quieto")


func _llegar() -> void:
	estado = Estado.LLEGO
	_poner("Cansado", 1.0, 0.5)
	create_tween().tween_property(self, "rotation:y", randf_range(-0.7, 0.7), 0.9).set_trans(Tween.TRANS_SINE)
	llego.emit()


func _ubicar(alto: float) -> void:
	position.y = alto
	position.z = -recorrido


func _sonar(avance: float, corre: bool) -> void:
	_andado += avance
	if corre and _andado > ZANCADA:
		_andado = 0.0
		_pie.play()


func _poner(cual: String, escala := 1.0, mezcla := MEZCLA, repetir := true) -> void:
	_animador.speed_scale = escala
	if _animador.current_animation != cual:
		_animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR if repetir else Animation.LOOP_NONE
		_animador.play(cual, mezcla)


## Tirado en el suelo, el choque también queda acostado. El cuerpo se estira hacia atrás.
func _acostar(si: bool) -> void:
	_forma.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.28, -0.55)) if si else Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0))
