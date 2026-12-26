class_name Punteria
extends SkeletonModifier3D
## Dobla la espalda para que el arma siga a la vista, y la sacude con cada disparo. Se suma a la animación.
## Al correr echa el cuerpo adelante y hamaca los hombros y el fusil contra las piernas.

## En radianes: cuánto se echa adelante, cuánto giran los hombros y cuánto se ladean con cada paso.
const INCLINA := 0.46
const HAMACA := 0.5
const LADEA := 0.16
const REBOTA := 0.13

var altura := 0.0
var sacudon := 0.0
## 1 si corre con todo.
var carrera := 0.0

var _corre := 0.0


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
	_corre = move_toward(_corre, carrera, delta * 4.0)
	if _corre > 0.0:
		_correr(esqueleto)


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
