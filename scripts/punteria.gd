class_name Punteria
extends SkeletonModifier3D
## Dobla la espalda para que el arma siga a la vista, y la sacude con cada disparo. Se suma a la animación.
## Al correr echa el cuerpo adelante y hamaca los hombros y el fusil contra las piernas.
## Con soltura, además, nada queda clavado: respira, se le va la mira, busca con la cabeza y los golpes lo sacuden y rebotan.

## En radianes: cuánto se echa adelante, cuánto giran los hombros y cuánto se ladean con cada paso.
const INCLINA := 0.46
const HAMACA := 0.5
const LADEA := 0.16
const REBOTA := 0.13
## El resorte de la espalda: con cuánta fuerza vuelve a su lugar y cuánto tarda en quedarse quieta.
const RESORTE := 95.0
const FRENO := 9.5
const GOLPE_MAXIMO := 0.75

var altura := 0.0
var sacudon := 0.0
## 1 si corre con todo.
var carrera := 0.0

## 0: rígido, como lo dejó la animación. 1: un cuerpo vivo y asustado.
var soltura := 0.0
## Hacia dónde mira la cabeza, aparte del cuerpo: costado y altura, en radianes.
var mirada := Vector2.ZERO
## Cuánto va encogido, y cuánto se inclina en las curvas.
var encogido := 0.0
var ladeo := 0.0

var _corre := 0.0
var _encogido := 0.0
var _ladeo := 0.0
var _mirada := Vector2.ZERO
var _golpe := Vector3.ZERO
var _rapidez := Vector3.ZERO
var _reloj := randf() * 100.0


## Un empujón a la espalda: adelante, giro y costado. Vuelve sola, con rebote.
func golpear(empuje: Vector3) -> void:
	_rapidez += empuje * soltura


## Dónde quedó el arma, en el espacio del esqueleto. Vale para los puntos del modelo sin animar.
static func donde(esqueleto: Skeleton3D, hueso: String) -> Transform3D:
	var i := esqueleto.find_bone(hueso)
	return esqueleto.get_bone_global_pose(i) * esqueleto.get_bone_global_rest(i).affine_inverse()


func _process_modification_with_delta(delta: float) -> void:
	var esqueleto := get_skeleton()
	sacudon = move_toward(sacudon, 0.0, delta * 7.0)
	# El modelo mira a +Z: girar en X hacia lo negativo levanta el pecho
	_girar(esqueleto, "spine_02", -altura * 0.45)
	_girar(esqueleto, "spine_03", -altura * 0.55 - sacudon * 0.05)
	_girar(esqueleto, "head", sacudon * 0.03)
	if soltura > 0.0:
		_soltar(esqueleto, delta)
	_corre = move_toward(_corre, carrera, delta * 4.0)
	if _corre > 0.0:
		_correr(esqueleto)


## Vaivén lento y sin repetirse, de -1 a 1.
func _vaiven(ritmo: float, corrido: float) -> float:
	return (sin(_reloj * ritmo + corrido) + sin(_reloj * ritmo * 1.73 + corrido * 2.1) * 0.6 + sin(_reloj * ritmo * 0.41 + corrido * 3.7) * 0.7) / 2.3


func _soltar(esqueleto: Skeleton3D, delta: float) -> void:
	_reloj += delta
	var paso := minf(delta, 0.033)
	_rapidez += (-_golpe * RESORTE - _rapidez * FRENO) * paso
	_golpe = (_golpe + _rapidez * paso).limit_length(GOLPE_MAXIMO)
	_encogido = lerpf(_encogido, encogido, 1.0 - exp(-7.0 * delta))
	_ladeo = lerpf(_ladeo, ladeo, 1.0 - exp(-5.0 * delta))
	_mirada = _mirada.lerp(mirada, 1.0 - exp(-6.0 * delta))
	var respira := sin(_reloj * 2.9) * 0.016
	var doblado := _golpe.x + _encogido + _vaiven(0.9, 0.0) * 0.045 * soltura
	var girado := _golpe.y + _vaiven(0.7, 4.0) * 0.06 * soltura
	var costado := _golpe.z + _ladeo + _vaiven(0.6, 9.0) * 0.045 * soltura
	_girar(esqueleto, "spine_01", doblado * 0.45)
	_girar(esqueleto, "spine_01", costado * 0.5, Vector3.BACK)
	_girar(esqueleto, "spine_02", doblado * 0.3 + respira)
	_girar(esqueleto, "spine_02", girado * 0.5, Vector3.UP)
	_girar(esqueleto, "spine_03", doblado * 0.25 - respira * 0.5)
	_girar(esqueleto, "spine_03", girado * 0.5, Vector3.UP)
	_girar(esqueleto, "spine_03", costado * 0.5, Vector3.BACK)
	# La cabeza llega tarde y sigue mirando lo suyo
	_girar(esqueleto, "neck_01", -(_encogido * 0.5) + _rapidez.x * 0.012 - _mirada.y * 0.4)
	_girar(esqueleto, "neck_01", _mirada.x * 0.35, Vector3.UP)
	_girar(esqueleto, "head", -(_encogido * 0.4) - _golpe.x * 0.4 - _mirada.y * 0.6 + _vaiven(1.1, 2.0) * 0.03 * soltura)
	_girar(esqueleto, "head", _mirada.x * 0.65 - girado * 0.6 + _vaiven(0.8, 7.0) * 0.05 * soltura, Vector3.UP)
	_girar(esqueleto, "head", -costado * 0.6, Vector3.BACK)


func _correr(esqueleto: Skeleton3D) -> void:
	# Cuánto va una pierna adelante de la otra, de -1 a 1
	var tranco := (esqueleto.get_bone_global_pose(esqueleto.find_bone("calf_l")).origin.z - esqueleto.get_bone_global_pose(esqueleto.find_bone("calf_r")).origin.z) / 0.5
	tranco = clampf(tranco, -1.0, 1.0) * _corre
	var fuerza := absf(tranco)
	_girar(esqueleto, "spine_01", INCLINA * 0.4 * _corre)
	_girar(esqueleto, "spine_02", (INCLINA * 0.35 + REBOTA * (fuerza - 0.5) * 0.5) * _corre)
	_girar(esqueleto, "spine_03", (INCLINA * 0.25 + REBOTA * (fuerza - 0.5)) * _corre)
	_girar(esqueleto, "spine_03", -tranco * HAMACA, Vector3.UP)
	_girar(esqueleto, "spine_03", tranco * LADEA, Vector3.BACK)
	# La cabeza se queda mirando adelante
	_girar(esqueleto, "neck_01", -INCLINA * 0.35 * _corre)
	_girar(esqueleto, "head", -(INCLINA * 0.4 + REBOTA * (fuerza - 0.5)) * _corre)
	_girar(esqueleto, "head", tranco * HAMACA * 0.8, Vector3.UP)


func _girar(esqueleto: Skeleton3D, nombre: String, angulo: float, eje := Vector3.RIGHT) -> void:
	var i := esqueleto.find_bone(nombre)
	var pose := esqueleto.get_bone_global_pose(i)
	esqueleto.set_bone_global_pose(i, Transform3D(Basis(eje, angulo) * pose.basis, pose.origin))
