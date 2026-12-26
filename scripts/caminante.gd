class_name Caminante
extends Node3D
## Un soldado que acompaña fuera del combate: camina, corre, se cubre, se sienta o va del hombro de Martín.
## Sirve para los que llevan el fusil en las manos (los de Longdon) y para los de la columna, que lo llevan colgado.

signal llego

enum Modo { QUIETO, VA, SENTADO, DEL_HOMBRO }

## Metros por segundo a los que cada animación pisa sin patinar.
const PASO := {"Caminar": 1.15, "Trotar": 2.9, "AgachadoCaminar": 0.93, "Marcha": 1.1}
const CORRE_DESDE := 2.2
const SUELO := 4
## A la izquierda de Martín y apenas adelante, para que se lo vea de reojo.
const AL_HOMBRO := Vector3(-0.5, 0, -0.26)
const INCLINADO := -0.16
## Cuánto dobla la espalda, en radianes.
const VENCIDO := -0.35

## Los gestos que se hacen una vez; las demás animaciones se repiten.
const UNA_VEZ: Array[String] = ["Viva", "Saludo"]
## Metros por segundo a los que Gatear apoya sin patinar.
const PASO_GATEANDO := 0.42

@export var nombre := ""
@export var modelo: PackedScene
## Con el fusil colgado de la correa, para los de la columna.
@export var con_correa := false

var modo := Modo.QUIETO
## Ya entregó el arma. Solo para los de la columna.
var sin_fusil := false
## Va en cuatro patas.
var gateando := false

var _soldado: Soldado
var _animador: AnimationPlayer
var _camino := PackedVector3Array()
var _rapidez := 1.2
var _agachado := false
var _mira := Vector3.ZERO
var _de_quien: Jugador
var _bocas: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var cuerpo := modelo.instantiate()
	var animador: AnimationPlayer = cuerpo.find_children("*", "AnimationPlayer", true, false)[0]
	if animador.has_animation("l1a1_Bajo"):
		cuerpo.set_script(preload("res://scripts/soldado.gd"))
		cuerpo.set("arma_inicial", "l1a1")
		_soldado = cuerpo as Soldado
	else:
		_animador = animador
		for a in _animador.get_animation_list():
			_animador.get_animation(a).loop_mode = Animation.LOOP_NONE if a in UNA_VEZ else Animation.LOOP_LINEAR
	(cuerpo as Node3D).rotation.y = PI
	add_child(cuerpo)
	for m: MeshInstance3D in cuerpo.find_children("*", "MeshInstance3D", true, false):
		if m.find_blend_shape_by_name("Boca") >= 0:
			_bocas.append(m)
	quieto()


# --- Lo que se le pide

func quieto(agachado := false) -> void:
	modo = Modo.QUIETO
	_agachado = agachado
	_mostrar("Agachado" if agachado else "Quieto", 1.0)


## Camina o corre por esos puntos. Avisa con llego.
func ir_por(camino: PackedVector3Array, rapidez := 1.2) -> void:
	_camino = camino
	_rapidez = rapidez
	modo = Modo.VA
	_mostrar("Trotar" if rapidez > CORRE_DESDE else "Caminar", rapidez)


func ir_a(punto: Vector3, rapidez := 1.2) -> void:
	ir_por(PackedVector3Array([punto]), rapidez)


## Hace ese gesto o se queda en esa postura, hasta que se le pida otra cosa. Solo los de la columna.
func hacer(que: String, mezcla := 0.4) -> void:
	modo = Modo.QUIETO
	_animador.speed_scale = 1.0
	_animador.play(que, mezcla)
	if _animador.get_animation(que).loop_mode != Animation.LOOP_NONE:
		# Que no se muevan todos a la vez
		_animador.seek(randf() * _animador.current_animation_length)
	_ver_el_arma()


## Cuánto abre la boca, de 0 a 1.
func hablar(cuanto: float) -> void:
	for m in _bocas:
		m.set("blend_shapes/Boca", cuanto)


## Esconde o muestra una parte del modelo: "Mochila", "Fal".
func mostrar_parte(cual: String, si: bool) -> void:
	for m in find_children(cual + "*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = si


## Gira hacia ese punto cuando está quieto.
func mirar_a(punto: Vector3) -> void:
	_mira = punto


## Sentado en el suelo. De los de Longdon, solo Ramón lo sabe hacer: agarrándose la pierna.
func sentarse() -> void:
	modo = Modo.SENTADO
	_de_quien = null
	rotation = Vector3(0.0, rotation.y, 0.0)
	if _soldado:
		_soldado.caer("Herido")
	else:
		_animador.play("Sentado", 0.4)
		_animador.seek(randf() * 3.0)


func apoyarse_en(quien: Jugador) -> void:
	modo = Modo.DEL_HOMBRO
	_de_quien = quien
	_soldado.levantarse()
	_soldado.posar("l1a1_DelHombro")
	_soldado.apuntar_a(VENCIDO)


func poner_en(punto: Vector3, giro := 0.0) -> void:
	global_position = Vector3(punto.x, suelo_en(punto), punto.z)
	rotation = Vector3(0.0, giro, 0.0)
	_mira = Vector3.ZERO
	reset_physics_interpolation()


func suelo_en(punto: Vector3) -> float:
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(punto.x, punto.y + 40.0, punto.z), Vector3(punto.x, punto.y - 60.0, punto.z), SUELO))
	return toque.position.y if toque else punto.y


# --- Cada paso

func _physics_process(delta: float) -> void:
	match modo:
		Modo.VA: _andar(delta)
		Modo.DEL_HOMBRO:
			_acompanar()
			return
		Modo.QUIETO:
			if _mira != Vector3.ZERO:
				_girar(_mira - global_position, delta)
	global_position.y = lerpf(global_position.y, suelo_en(global_position), 1.0 - exp(-14.0 * delta))


func _andar(delta: float) -> void:
	var va := (_camino[0] - global_position) * Vector3(1, 0, 1)
	if va.length() < 0.2:
		_camino.remove_at(0)
		if _camino.is_empty():
			quieto(_agachado)
			llego.emit()
		return
	global_position += va.normalized() * minf(_rapidez * delta, va.length())
	_girar(va, delta)


func _acompanar() -> void:
	global_position = _de_quien.global_position + _de_quien.global_basis * AL_HOMBRO
	rotation = Vector3(0.0, _de_quien.rotation.y, INCLINADO)
	var rapidez := Vector2(_de_quien.velocity.x, _de_quien.velocity.z).length()
	_soldado.mover("Caminar" if rapidez > 0.15 else "Quieto", clampf(rapidez / PASO["Caminar"], 0.5, 1.5))


func _girar(hacia: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-5.0 * delta))


func _mostrar(que: String, rapidez: float) -> void:
	if _soldado:
		_soldado.levantarse()
		_soldado.mover(que, rapidez / PASO.get(que, rapidez))
		_soldado.posar("l1a1_Correr" if que == "Trotar" else "l1a1_Bajo")
	else:
		var anda := que in ["Caminar", "Trotar"]
		if gateando:
			_animador.play("Gatear" if anda else "CuatroPatas", 0.35)
			_animador.speed_scale = rapidez / PASO_GATEANDO if anda else 1.0
		else:
			_animador.play(("Marcha" if anda else "Parado") + ("Sin" if sin_fusil else "Correa" if con_correa else ""), 0.35)
			_animador.speed_scale = rapidez / PASO["Marcha"] if anda else 1.0
		_ver_el_arma()


## La pistola del sargento se ve solo cuando la tiene en la mano.
func _ver_el_arma() -> void:
	mostrar_parte("Pistola", _animador.assigned_animation == "Pistola")
