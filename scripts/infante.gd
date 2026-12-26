class_name Infante
extends CharacterBody3D
## Un soldado que maneja la computadora: corre por un camino, se agacha atrás de una roca y se asoma a tirar.
## Lo que comparten los británicos y los compañeros de Martín. Cuándo hace cada cosa lo decide cada uno.

enum Estado { CORRE, CUBIERTO, ASOMADO, CAIDO }

const RAPIDEZ := 4.6
## Metros por segundo a los que cada animación pisa sin patinar.
const PASO := {"Esprintar": 4.6, "AgachadoCaminar": 0.93}
const ALTO := {Estado.CORRE: 1.7, Estado.CUBIERTO: 1.05, Estado.ASOMADO: 1.7}
const OJOS_PARADO := 1.5
const OJOS_AGACHADO := 0.95
const VIDA := 100.0
const VAPOR_HASTA := 14.0

var estado := Estado.CUBIERTO
var vida := VIDA
var ataque: Ataque

## La cara, o null si el modelo no la puede mover.
var cara: Cara

var _soldado: Soldado
var _forma := CollisionShape3D.new()
var _camino := PackedVector3Array()
var _tramo := 0
var _espera := 0.0
var _quedan := 0
var _boca := Arma.l1a1().boca


func _init() -> void:
	collision_mask = 0
	_forma.shape = CapsuleShape3D.new()
	(_forma.shape as CapsuleShape3D).radius = 0.27
	add_child(_forma)


func _vestir(modelo: PackedScene) -> void:
	var cuerpo := modelo.instantiate()
	cuerpo.set_script(preload("res://scripts/soldado.gd"))
	cuerpo.set("arma_inicial", "l1a1")
	_soldado = cuerpo as Soldado
	_soldado.rotation.y = PI
	add_child(_soldado)
	cara = Cara.en(_soldado)
	_poner_alto(ALTO[Estado.CUBIERTO])
	_soldado.mover("Agachado", 1.0)
	_respirar()


## La boca, esté parado, agachado o tirado.
func boca() -> Vector3:
	return _soldado.punto_del_arma("head", Vector3(0, 1.53, 0.13))


## En el frío, todos largan vapor, cada uno a su ritmo. De lejos no se dibuja: no se ve y cuesta.
func _respirar() -> void:
	while true:
		await get_tree().create_timer(randf_range(3.2, 5.8), false).timeout
		if not is_inside_tree():
			return
		var camara := get_viewport().get_camera_3d()
		if vivo() and camara and boca().distance_to(camara.global_position) < VAPOR_HASTA:
			Aliento.soplar(get_parent(), boca(), -global_basis.z, randf_range(0.045, 0.075))


func vivo() -> bool:
	return estado != Estado.CAIDO


func corriendo() -> bool:
	return estado == Estado.CORRE


func correr_por(camino: PackedVector3Array) -> void:
	_camino = camino
	_tramo = 0
	_pasar_a(Estado.CORRE)


func _pasar_a(nuevo: Estado) -> void:
	estado = nuevo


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


func _poner_alto(alto: float) -> void:
	(_forma.shape as CapsuleShape3D).height = alto
	_forma.position.y = alto / 2.0


func _girar(hacia: Vector3, delta: float, prisa: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-prisa * delta))


## Inclina el arma hacia ese punto.
func _apuntar(ojos: Vector3, punto: Vector3) -> void:
	var d := punto - ojos
	_soldado.apuntar_a(atan2(d.y, Vector2(d.x, d.z).length()))


func _pisar_el_suelo(delta: float) -> void:
	global_position.y = lerpf(global_position.y, ataque.suelo_en(global_position), 1.0 - exp(-14.0 * delta))


## Un punto al azar alrededor de la meta, a no más de error metros.
static func _desviar(boca: Vector3, meta: Vector3, corre: Vector2) -> Vector3:
	return meta + (meta - boca).cross(Vector3.UP).normalized() * corre.x + Vector3.UP * corre.y * 0.6
