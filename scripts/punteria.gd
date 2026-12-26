class_name Punteria
extends SkeletonModifier3D
## Dobla la espalda para que el arma siga a la vista, y la sacude con cada disparo. Se suma a la animación.

var altura := 0.0
var sacudon := 0.0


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


func _girar(esqueleto: Skeleton3D, nombre: String, angulo: float) -> void:
	var i := esqueleto.find_bone(nombre)
	var pose := esqueleto.get_bone_global_pose(i)
	esqueleto.set_bone_global_pose(i, Transform3D(Basis(Vector3.RIGHT, angulo) * pose.basis, pose.origin))
