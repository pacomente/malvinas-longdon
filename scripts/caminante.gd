class_name Caminante
extends Node3D
## Un soldado que acompaña fuera del combate: camina, corre, se cubre, se sienta o va del hombro de Martín.
## Sirve para los que llevan el fusil en las manos (los de Longdon) y para los de la columna, que lo llevan colgado.

signal llego

enum Modo { QUIETO, VA, SENTADO, DEL_HOMBRO }

## Metros por segundo a los que cada animación pisa sin patinar.
const PASO := {"Caminar": 1.15, "Trotar": 2.9, "AgachadoCaminar": 0.93, "Marcha": 1.1, "Correr": 2.9, "HeridoDelHombro": 0.44}
const CORRE_DESDE := 2.2
const SUELO := 4
## A la izquierda de Martín y apenas adelante, para que se lo vea de reojo.
const AL_HOMBRO := Vector3(-0.5, 0, -0.26)
const INCLINADO := -0.16
## Cuánto dobla la espalda, en radianes.
const VENCIDO := -0.35

## Los gestos que se hacen una vez; las demás animaciones se repiten.
const UNA_VEZ: Array[String] = ["Viva", "Saludo"]
## Con qué cara andan, si nadie les pide otra.
const CARAS: Array[String] = ["Frio", "Miedo", "Triste"]
## El vapor de la boca se ve hasta esta distancia de la cámara.
const VAPOR_HASTA := 14.0
## Cada cuánto cambia, si de ese movimiento hay varios (Arenga_1, Arenga_2...).
const CAMBIA := Vector2(5.0, 9.0)
## Metros por segundo a los que Gatear apoya sin patinar.
const PASO_GATEANDO := 0.42

## El fusil que se les ve a los de la columna: el mismo de Longdon.
const FUSIL: PackedScene = preload("res://assets/modelos/fusil.glb")
## Con estos lo lleva cruzado en la espalda; con los demás, donde diga el movimiento.
const A_LA_ESPALDA: Array[String] = ["Formado", "Viva"]

@export var nombre := ""
@export var modelo: PackedScene
## Con el fusil colgado de la correa, para los de la columna.
@export var con_correa := false

## Le sale vapor de la boca, más seguido cuando habla, y tirita.
@export var con_frio := true:
	set(si):
		con_frio = si
		if cara:
			cara.tirita = si

var modo := Modo.QUIETO
## Ya entregó el arma. Solo para los de la columna.
var sin_fusil := false
## No suelta la correa: el fusil queda en la espalda también cuando descansa.
var al_hombro := false
## Va en cuatro patas.
var gateando := false

var _soldado: Soldado
var _animador: AnimationPlayer
var _camino := PackedVector3Array()
var _rapidez := 1.2
var _agachado := false
var _mira := Vector3.ZERO
var _de_quien: Jugador
var _cabeza: LookAtModifier3D
var _movimiento := ""
var _cambia := 0.0
var _respira := randf_range(0.0, 3.0)
var _huesos: Skeleton3D
var _fusil: Node3D
var _en_la_mano: BoneAttachment3D
var _en_la_espalda: BoneAttachment3D
var _suelto := false

## La cara, o null si el modelo no la puede mover.
var cara: Cara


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
	if _animador and _animador.has_animation("Formado_1"):
		_colgar_el_fusil()
	cara = Cara.en(cuerpo)
	con_frio = con_frio
	if cara:
		cara.gesto = CARAS.pick_random()
	quieto()


## Cambia el fusil que trae el modelo por el de Longdon, y averigua cómo va cruzado en la espalda.
func _colgar_el_fusil() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	for m in find_children("Fal*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).hide()
	_animador.play("Formado_1")
	_animador.advance(0.0)
	var hueso := _huesos.find_bone("fal")
	var espalda := _huesos.find_bone("spine_03")
	var agarre := _huesos.get_bone_global_rest(hueso).affine_inverse()
	_en_la_mano = _agarre("fal", agarre)
	_en_la_espalda = _agarre("spine_03", _huesos.get_bone_global_pose(espalda).affine_inverse() * _huesos.get_bone_global_pose(hueso) * agarre)
	_fusil = FUSIL.instantiate()
	_en_la_mano.get_child(0).add_child(_fusil)


func _agarre(hueso: String, lugar: Transform3D) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = hueso
	a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_huesos.add_child(a)
	var n := Node3D.new()
	n.transform = lugar
	a.add_child(n)
	return a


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
	_animar(que, mezcla)
	if _animador.current_animation != "" and _animador.get_animation(_animador.current_animation).loop_mode != Animation.LOOP_NONE:
		# Que no se muevan todos a la vez
		_animador.seek(randf() * _animador.current_animation_length)
	_ver_el_arma()


## Pone ese movimiento. Si hay varios parecidos elige uno, y los va cambiando mientras dure.
func _animar(que: String, mezcla: float, ritmo := 1.0) -> void:
	var cuales := _parecidos(que)
	_movimiento = que if cuales.size() > 1 else ""
	_cambia = randf_range(CAMBIA.x, CAMBIA.y)
	cuales.erase(_animador.assigned_animation)
	_animador.speed_scale = ritmo
	_animador.play(cuales.pick_random() if not cuales.is_empty() else StringName(_animador.assigned_animation), mezcla)


func _parecidos(que: String) -> Array:
	return Array(_animador.get_animation_list()).filter(func(a: String) -> bool: return a == que or (a.begins_with(que + "_") and a.trim_prefix(que + "_").is_valid_int()))


## Dónde tiene la boca, y para dónde sopla.
func boca() -> Transform3D:
	var huesos: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
	var h := huesos.find_bone("head")
	var reposo := huesos.get_bone_global_rest(h)
	return huesos.global_transform * huesos.get_bone_global_pose(h) * reposo.affine_inverse() * Transform3D(Basis.IDENTITY, reposo.origin + Vector3(0, 0.05, 0.14))


func _process(delta: float) -> void:
	if con_frio:
		_respira -= delta
		if _respira < 0.0 and is_visible_in_tree():
			var habla := cara != null and cara.hablando()
			_respira = randf_range(0.9, 1.6) if habla else randf_range(2.6, 3.8)
			var b := boca()
			if b.origin.distance_to(get_viewport().get_camera_3d().global_position) < VAPOR_HASTA:
				Aliento.soplar(get_parent(), b.origin, b.basis.z.normalized(), 0.06 if habla else 0.05)
	if _movimiento == "":
		return
	_cambia -= delta
	if _cambia < 0.0:
		_animar(_movimiento, 0.9)


## La cabeza sigue a ese punto de la escena; cuanto va de 0 a 1. Con null vuelve a lo que haga el cuerpo.
func mirar_con_la_cabeza(a_quien: Node3D, cuanto := 0.7) -> void:
	if _cabeza == null:
		_cabeza = Cuello.en(find_children("*", "Skeleton3D", true, false)[0])
	_cabeza.influence = cuanto
	_cabeza.target_node = _cabeza.get_path_to(a_quien) if a_quien else NodePath()


## Esconde o muestra una parte del modelo: "Mochila", "Fal".
func mostrar_parte(cual: String, si: bool) -> void:
	if cual == "Fal" and _fusil:
		_fusil.visible = si
		return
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
		_soldado.quejarse([["HeridoSentado", 0.0]])
	else:
		_animar("Sentado", 0.4)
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
	_suelto = false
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
	_soldado.mover("HeridoDelHombro" if rapidez > 0.15 else "Quieto", clampf(rapidez / PASO["HeridoDelHombro"], 0.6, 2.0))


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
			_animar("Gatear" if anda else "CuatroPatas", 0.35, rapidez / PASO_GATEANDO if anda else 1.0)
		else:
			var corre := que == "Trotar" and _animador.has_animation("Correr")
			var base := "Correr" if corre else "Marcha" if anda else "Parado"
			var variante := base + ("Sin" if sin_fusil or al_hombro else "Correa" if con_correa else "")
			_animar(base if _parecidos(variante).is_empty() else variante, 0.35, rapidez / PASO["Correr" if corre else "Marcha"] if anda else 1.0)
		_ver_el_arma()


## La pistola del sargento se ve solo cuando la tiene en la mano. El fusil va en la mano, en la espalda o, cuerpo a tierra, al lado.
func _ver_el_arma() -> void:
	mostrar_parte("Pistola", _animador.assigned_animation == "Pistola")
	var que := String(_animador.assigned_animation).get_slice("_", 0)
	if que == "CuerpoATierra":
		_echarse()
		return
	if _suelto:
		_suelto = false
		rotation.x = 0.0
	if _fusil:
		var va := _en_la_espalda if que in A_LA_ESPALDA or al_hombro else _en_la_mano
		_fusil.top_level = false
		_fusil.reparent(va.get_child(0), false)
		_fusil.transform = Transform3D.IDENTITY


## Acompaña la pendiente del suelo y deja el fusil acostado a la derecha.
func _echarse() -> void:
	_suelto = true
	var adelante := -Basis(Vector3.UP, rotation.y).z
	var cuesta := atan2(suelo_en(global_position + adelante * 0.9) - suelo_en(global_position - adelante * 0.9), 1.8)
	create_tween().tween_property(self, "rotation:x", cuesta, 0.5)
	if _fusil == null or sin_fusil:
		return
	await get_tree().create_timer(0.35).timeout
	if not _suelto:
		return
	var derecha := adelante.cross(Vector3.UP)
	var p := global_position + derecha * 0.52 + adelante * 0.35
	p.y = suelo_en(p)
	var punta := p + adelante * 0.5
	punta.y = suelo_en(punta)
	_fusil.reparent(self, false)
	# El caño del modelo apunta a +Z: queda para adelante, y el fusil de costado
	_fusil.top_level = true
	_fusil.global_transform = Transform3D(Basis.looking_at(p - punta) * Basis(Vector3.BACK, PI / 2), p + Vector3.UP * 0.04)
