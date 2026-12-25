class_name Britanico
extends CharacterBody3D
## Un soldado británico: corre de roca en roca, se agacha atrás, se asoma, tira y vuelve a esconderse.
## Decide solo cuándo tirar y cuándo cubrirse. A dónde va y cuándo le toca avanzar lo decide Ataque.

signal cayo(quien: Britanico)

enum Estado { CORRE, CUBIERTO, ASOMADO, CAIDO }

const MODELO: PackedScene = preload("res://assets/modelos/britanico.glb")
const SILUETA: Shader = preload("res://shaders/silueta.gdshader")
## Capa de choque de los británicos: las balas de Martín la ven, y ellos entre sí no.
const CAPA := 16
const RAPIDEZ := 3.3
## Metros por segundo a los que cada animación pisa sin patinar.
const PASO := {"Trotar": 2.9, "AgachadoCaminar": 0.93}
const ALTO := {Estado.CORRE: 1.7, Estado.CUBIERTO: 1.05, Estado.ASOMADO: 1.7}
const OJOS_PARADO := 1.5
const OJOS_AGACHADO := 0.95
const VIDA := 100.0
const TIRO_AL_CUERPO := 60.0
const TIRO_A_LA_CABEZA := 200.0
const CULATAZO := 100.0
const CADENCIA := Vector2(0.24, 0.55)
const TIROS := Vector2i(2, 5)
const ESCONDIDO := Vector2(0.7, 2.2)
## Los primeros tiros de cada uno siempre pasan de largo: dan tiempo a reaccionar.
const ERRADOS := 2
## Metros que puede errar a 30 m: al empezar a tirar y cuando ya afinó.
const ERROR := Vector2(1.4, 0.32)
const TIROS_PARA_AFINAR := 6.0
const DANO := Vector2(15, 24)
## Uno de cada tantos tiros es trazador.
const TRAZADOR := 3

var estado := Estado.CUBIERTO
var vida := VIDA
## Con quién avanza: mientras uno corre, el otro tira.
var companero: Britanico
## Hacia qué lado rodea: -1, 0 o 1.
var flanco := 0
var ataque: Ataque

static var _contorno: ShaderMaterial

var _soldado: Soldado
var _forma := CollisionShape3D.new()
var _camino := PackedVector3Array()
var _tramo := 0
var _espera := 0.0
var _quedan := 0
var _tirados := 0
var _parado_para_tirar := true
var _boca := Arma.l1a1().boca


func _init() -> void:
	collision_layer = CAPA
	collision_mask = 0
	_forma.shape = CapsuleShape3D.new()
	(_forma.shape as CapsuleShape3D).radius = 0.27
	add_child(_forma)


func _ready() -> void:
	_soldado = _vestir()
	_soldado.rotation.y = PI
	add_child(_soldado)
	if not _contorno:
		_contorno = ShaderMaterial.new()
		_contorno.shader = SILUETA
	for malla: MeshInstance3D in _soldado.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = _contorno
	_poner_alto(ALTO[Estado.CUBIERTO])
	_soldado.mover("Agachado", 1.0)
	_espera = randf_range(ESCONDIDO.x, ESCONDIDO.y)


func _vestir() -> Soldado:
	var modelo := MODELO.instantiate()
	modelo.set_script(preload("res://scripts/soldado.gd"))
	modelo.set("arma_inicial", "l1a1")
	return modelo as Soldado


func vivo() -> bool:
	return estado != Estado.CAIDO


func corriendo() -> bool:
	return estado == Estado.CORRE


# --- Órdenes de Ataque

func correr_por(camino: PackedVector3Array) -> void:
	_camino = camino
	_tramo = 0
	_pasar_a(Estado.CORRE)


# --- Cada paso

func _physics_process(delta: float) -> void:
	if not vivo():
		return
	_espera -= delta
	match estado:
		Estado.CORRE: _correr(delta)
		Estado.CUBIERTO: _esconderse(delta)
		Estado.ASOMADO: _tirar(delta)
	_pisar_el_suelo(delta)


func _correr(delta: float) -> void:
	if _tramo >= _camino.size():
		_pasar_a(Estado.CUBIERTO)
		return
	var va := _camino[_tramo] - global_position
	va.y = 0.0
	if va.length() < 0.25:
		_tramo += 1
		return
	var rumbo := va.normalized()
	global_position += rumbo * minf(RAPIDEZ * delta, va.length())
	_girar(rumbo, delta, 9.0)


func _esconderse(delta: float) -> void:
	_girar(ataque.blanco() - global_position, delta, 5.0)
	if _espera <= 0.0:
		if ataque.pedir_turno(self):
			_pasar_a(Estado.ASOMADO)
		else:
			_espera = randf_range(0.3, 0.9)


func _tirar(delta: float) -> void:
	var hacia := ataque.blanco() - global_position
	_girar(hacia, delta, 8.0)
	var ojos := global_position + Vector3.UP * _altura_ojos()
	var d := ataque.blanco() - ojos
	_soldado.apuntar_a(atan2(d.y, Vector2(d.x, d.z).length()))
	if _espera > 0.0:
		return
	if _quedan == 0 or not ataque.se_ve(ojos, ataque.blanco()):
		_pasar_a(Estado.CUBIERTO)
		return
	_disparar()
	_quedan -= 1
	_espera = randf_range(CADENCIA.x, CADENCIA.y)


func _altura_ojos() -> float:
	return OJOS_PARADO if _parado_para_tirar else OJOS_AGACHADO


func _pasar_a(nuevo: Estado) -> void:
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	estado = nuevo
	_soldado.apuntar_a(0.0)
	match estado:
		Estado.CORRE:
			_soldado.mover("Trotar", RAPIDEZ / PASO["Trotar"])
			_soldado.posar("l1a1_Correr")
		Estado.CUBIERTO:
			_espera = randf_range(ESCONDIDO.x, ESCONDIDO.y)
			_soldado.mover("Agachado", 1.0)
			_soldado.posar("l1a1_Bajo")
		Estado.ASOMADO:
			# Si agachado ya ve a Martín, no hace falta que se pare
			_parado_para_tirar = not ataque.se_ve(global_position + Vector3.UP * OJOS_AGACHADO, ataque.blanco())
			_soldado.mover("Quieto" if _parado_para_tirar else "Agachado", 1.0)
			_soldado.posar("l1a1_Apuntar")
			_quedan = randi_range(TIROS.x, TIROS.y)
			_espera = randf_range(0.55, 0.9)
	_poner_alto(1.05 if estado == Estado.ASOMADO and not _parado_para_tirar else ALTO[estado])


func _poner_alto(alto: float) -> void:
	(_forma.shape as CapsuleShape3D).height = alto
	_forma.position.y = alto / 2.0


func _girar(hacia: Vector3, delta: float, prisa: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-prisa * delta))


func _pisar_el_suelo(delta: float) -> void:
	var suelo := ataque.suelo_en(global_position)
	global_position.y = lerpf(global_position.y, suelo, 1.0 - exp(-14.0 * delta))


# --- Tirar

func _disparar() -> void:
	_soldado.sacudir()
	var boca := _soldado.punto_del_arma("l1a1", _boca)
	var meta := ataque.blanco()
	var lejos := boca.distance_to(meta)
	var costado := (meta - boca).cross(Vector3.UP).normalized()
	var error := lerpf(ERROR.x, ERROR.y, minf(_tirados / TIROS_PARA_AFINAR, 1.0)) * clampf(lejos / 30.0, 0.35, 1.6) * ataque.dificultad_del_blanco()
	var corre := Vector2.from_angle(randf() * TAU) * error * sqrt(randf())
	if _tirados < ERRADOS:
		corre = Vector2([-1, 1].pick_random() * randf_range(0.7, 1.5), randf_range(0.1, 0.8))
	_tirados += 1
	ataque.tiro_de(self, boca, meta + costado * corre.x + Vector3.UP * corre.y * 0.6, _tirados % TRAZADOR == 1)


# --- Que le peguen

## Un tiro de Martín.
func recibir(punto: Vector3) -> void:
	var arriba := punto.y - global_position.y > (_forma.shape as CapsuleShape3D).height - 0.27
	lastimar(TIRO_A_LA_CABEZA if arriba else TIRO_AL_CUERPO, ataque.blanco())


func lastimar(cuanto: float, desde: Vector3) -> void:
	if not vivo():
		return
	vida -= cuanto
	_soldado.sacudir()
	if vida <= 0.0:
		_caer(desde)
	elif estado == Estado.ASOMADO:
		_pasar_a(Estado.CUBIERTO)


## Una bala le pasó cerca: se agacha.
func asustar() -> void:
	if estado == Estado.ASOMADO:
		_pasar_a(Estado.CUBIERTO)


func _caer(desde: Vector3) -> void:
	var corria := corriendo()
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	estado = Estado.CAIDO
	collision_layer = 0
	for malla: MeshInstance3D in _soldado.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = null
	_soldado.caer("CaerAdelante" if corria or randf() < 0.35 else "CaerAtras")
	# Queda acostado siguiendo la pendiente
	var normal := ataque.pendiente_en(global_position)
	var hacia := desde - global_position if not corria else -global_basis.z
	hacia = (hacia - normal * hacia.dot(normal)).normalized()
	var tirado := Basis.looking_at(hacia, normal)
	var t := create_tween().set_parallel()
	t.tween_property(self, "quaternion", tirado.get_rotation_quaternion(), 0.8).set_ease(Tween.EASE_IN)
	t.tween_property(self, "global_position:y", ataque.suelo_en(global_position), 0.3)
	cayo.emit(self)
