class_name ManosA
extends SkeletonModifier3D
## Lleva las manos de un soldado a dos puntos del mundo, doblando hombro y codo. fuerza va de 0 a 1.

const PALMA := 0.09

var fuerza := 0.0
var derecha := Vector3.ZERO
var izquierda := Vector3.ZERO


func _process_modification_with_delta(_delta: float) -> void:
	if fuerza <= 0.0:
		return
	_llevar("r", derecha)
	_llevar("l", izquierda)


func _llevar(lado: String, meta: Vector3) -> void:
	var e := get_skeleton()
	var brazo := e.find_bone("upperarm_" + lado)
	var antebrazo := e.find_bone("lowerarm_" + lado)
	var mano := e.find_bone("hand_" + lado)
	var hombro := e.get_bone_global_pose(brazo)
	var codo := e.get_bone_global_pose(antebrazo)
	var puno := e.get_bone_global_pose(mano)
	var a := hombro.origin.distance_to(codo.origin)
	var b := codo.origin.distance_to(puno.origin)
	var va := puno.origin.lerp(e.global_transform.affine_inverse() * meta, fuerza) - hombro.origin
	va -= va.normalized() * PALMA * fuerza
	var d := clampf(va.length(), absf(a - b) + 0.02, a + b - 0.005)
	var rumbo := va.normalized()
	# El codo cae hacia abajo y afuera
	var afuera := (Vector3.DOWN + Vector3.RIGHT * (0.5 if lado == "l" else -0.5)).slide(rumbo).normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var nuevo_codo := hombro.origin + rumbo * x + afuera * sqrt(maxf(0.0, a * a - x * x))
	var nuevo_puno := hombro.origin + rumbo * d
	_apuntar(e, brazo, hombro, codo.origin - hombro.origin, nuevo_codo - hombro.origin)
	codo = e.get_bone_global_pose(antebrazo)
	puno = e.get_bone_global_pose(mano)
	_apuntar(e, antebrazo, codo, puno.origin - codo.origin, nuevo_puno - codo.origin)


func _apuntar(e: Skeleton3D, hueso: int, pose: Transform3D, desde: Vector3, hacia: Vector3) -> void:
	e.set_bone_global_pose(hueso, Transform3D(Basis(Quaternion(desde.normalized(), hacia.normalized())) * pose.basis, pose.origin))
