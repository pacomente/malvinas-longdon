class_name Columna
extends Node3D
## Las dos filas que cruzan el pueblo. Van a la par de Martín: si él se atrasa aflojan el paso, y si se detiene lo esperan.
## Las posiciones son metros recorridos por la calle, desde donde arranca.

signal llego

const RAPIDEZ := 1.28
## Metros por segundo a los que la animación pisa sin patinar.
const PASO := 1.1
## Metros que Martín puede atrasarse sin que la fila se entere, y con cuántos se detiene.
const HOLGURA := 2.5
const SE_DETIENE := 9.0
## Cuánto más rápido va si Martín los apura.
const APURO := 1.25
const SEPARACION := 1.9

## Modelo, metros adelante (+) o atrás (-) de Martín, y cuánto a la derecha del medio de la calle.
const GENTE: Array[Array] = [
	["ramon", 2.2, 2.95], ["beto", 3.3, 1.75], ["4", 4.9, 3.0], ["1", 6.0, 2.05], ["2", 7.5, 3.1], ["4", 8.6, 2.1], ["3", 10.0, 2.9], ["1", 11.5, 2.2], ["4", 13.0, 3.1], ["2", 14.6, 2.3], ["3", 16.6, 3.0], ["1", 18.4, 2.4], ["4", 21.0, 3.0], ["2", 24.0, 2.5], ["1", 28.0, 2.9],
	["3", -2.2, 2.9], ["4", -4.0, 2.1], ["1", -6.2, 3.0], ["2", -8.6, 2.4],
	["4", 15.0, -0.7], ["1", 26.0, -0.2],
	["1", 24.5, -4.3], ["4", 20.8, -4.1], ["2", 17.6, -4.5], ["3", 13.6, -4.2], ["4", 10.4, -4.4], ["1", 7.2, -4.1], ["2", 4.0, -4.4], ["3", 0.6, -4.3], ["2", -3.6, -4.2],
]

@export var jugador: Jugador
@export var modelos: Dictionary[String, PackedScene] = {}
@export var arranque := -24.0
@export var final := 190.0

## Los que van en la columna, en el orden de GENTE.
var gente: Array[Soldadito] = []
var marchando := false
var rapidez := 0.0

var _avance := 0.0
var _aviso := false


class Soldadito:
	extends AnimatableBody3D
	var adelante: float
	var costado: float
	var recorrido: float
	var animador: AnimationPlayer
	var anda: String
	var espera: String
	var vaiven: float
	var cuello: LookAtModifier3D


## Altura de la calle. La misma cuenta que hace generar_pueblo.py.
static func alto(recorrido: float) -> float:
	var t := clampf((recorrido + 20.0) / 150.0, 0.0, 1.0)
	return 7.5 * (1.0 - t * t * (3.0 - 2.0 * t))


static func en_la_calle(recorrido: float, costado: float) -> Vector3:
	var vereda := absf(costado) > 3.6
	return Vector3(costado, alto(recorrido) + (0.1 if vereda else -0.05 * pow(costado / 3.6, 2.0)), -recorrido)


func _ready() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1982
	var forma := CapsuleShape3D.new()
	forma.radius = 0.34
	forma.height = 1.7
	_avance = arranque
	for datos in GENTE:
		var s := Soldadito.new()
		s.adelante = datos[1]
		s.costado = datos[2]
		s.recorrido = arranque + s.adelante
		s.vaiven = azar.randf() * TAU
		var choque := CollisionShape3D.new()
		choque.shape = forma
		choque.position.y = 0.85
		s.add_child(choque)
		var modelo: Node3D = modelos[datos[0]].instantiate()
		modelo.rotation.y = PI
		modelo.scale = Vector3.ONE * (1.0 if datos[0] in ["ramon", "beto"] else azar.randf_range(0.97, 1.06))
		s.add_child(modelo)
		add_child(s)
		s.animador = modelo.find_children("*", "AnimationPlayer", true, false)[0]
		var correa := "Correa" if azar.randf() < 0.45 else ""
		s.anda = "Marcha" + correa
		s.espera = "Parado" + correa
		for nombre: String in [s.anda, s.espera]:
			s.animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		s.animador.play(s.espera)
		s.animador.seek(azar.randf() * 3.0)
		gente.append(s)
		_ubicar(s)
		s.reset_physics_interpolation()


func recorrido_de_martin() -> float:
	return -jugador.global_position.z


## El que va en ese lugar de GENTE gira la cabeza hacia algo. Con null vuelve a mirar adelante.
func mirar(cual: int, que: Node3D) -> void:
	var s := gente[cual]
	if s.cuello == null:
		s.cuello = Cuello.en(s.find_children("*", "Skeleton3D", true, false)[0])
	s.cuello.target_node = s.cuello.get_path_to(que) if que else NodePath()


func _physics_process(delta: float) -> void:
	var martin := recorrido_de_martin()
	var atraso := _avance - martin
	var meta := RAPIDEZ * clampf(1.0 - (atraso - HOLGURA) / (SE_DETIENE - HOLGURA), 0.0, clampf(1.0 - atraso * 0.25, 1.0, APURO)) if marchando else 0.0
	rapidez = move_toward(rapidez, meta, 0.9 * delta)
	_avance += rapidez * delta
	for i in gente.size():
		var s := gente[i]
		var va := rapidez
		if s.adelante < 0.0 and s.costado > 0.0:
			# Los de atrás no lo empujan: esperan a que él camine
			var lugar := minf(_avance + s.adelante, martin + s.adelante + 0.5)
			va = clampf((lugar - s.recorrido) / 0.5, 0.0, RAPIDEZ * 1.25)
		s.recorrido += va * delta
		_animar(s, va)
		_ubicar(s)
	if not _aviso and martin >= final:
		_aviso = true
		llego.emit()


func _ubicar(s: Soldadito) -> void:
	var costado := s.costado + sin(s.recorrido * 0.23 + s.vaiven) * 0.13
	s.position = en_la_calle(s.recorrido, costado)


func _animar(s: Soldadito, va: float) -> void:
	if va < 0.12:
		if s.animador.current_animation != s.espera:
			s.animador.play(s.espera, 0.35)
			s.animador.speed_scale = 1.0
		return
	if s.animador.current_animation != s.anda:
		s.animador.play(s.anda, 0.35)
		s.animador.seek(fposmod(s.vaiven, 1.06), true)
	s.animador.speed_scale = clampf(va / PASO, 0.35, 1.6)
