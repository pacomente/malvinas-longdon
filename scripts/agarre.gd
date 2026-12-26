class_name Agarre
extends SkeletonModifier3D
## Cierra el pulgar y el índice sobre el L1A1. Los movimientos los dejan en el aire, y de cerca parecía que el soldado no tenía el fusil.
## Solo actúa mientras cada mano está en su lugar del fusil: al recargar o tirar una granada la suelta.

# Dónde va la muñeca en el fusil: el eje x va a la izquierda, -y a la boca del caño y z para arriba
const DERECHA := Vector3(-0.031, 0.068, 0.002)
const IZQUIERDA := Vector3(0.05, -0.262, 0.03)
# Hacia dónde apunta cada falange, en los mismos ejes
const PULGAR_L := [Vector3(0.10, -0.75, 0.65), Vector3(-0.05, -0.95, 0.35), Vector3(-0.10, -1.0, 0.10)]
const PULGAR_R := [Vector3(0.75, -0.35, 0.35), Vector3(0.45, -0.90, -0.05), Vector3(0.05, -1.0, -0.20)]

var _huesos := {}


func _ready() -> void:
	var e := get_skeleton()
	for nombre: String in ["l1a1", "hand_l", "hand_r", "thumb_01_l", "thumb_02_l", "thumb_03_l", "thumb_01_r", "thumb_02_r", "thumb_03_r", "index_01_l", "index_02_l", "index_03_l", "middle_01_l", "middle_02_l", "middle_03_l"]:
		_huesos[nombre] = e.find_bone(nombre)
	active = not _huesos.values().has(-1)


func _process_modification_with_delta(_delta: float) -> void:
	var e := get_skeleton()
	var fusil := e.get_bone_global_pose(_huesos["l1a1"])
	var al_reves := fusil.affine_inverse()
	var izquierda := 1.0 - smoothstep(0.03, 0.08, (al_reves * e.get_bone_global_pose(_huesos["hand_l"]).origin).distance_to(IZQUIERDA))
	var derecha := 1.0 - smoothstep(0.02, 0.05, (al_reves * e.get_bone_global_pose(_huesos["hand_r"]).origin).distance_to(DERECHA))
	if izquierda > 0.0:
		_cerrar(e, "thumb", "l", PULGAR_L.map(func(v: Vector3) -> Vector3: return fusil.basis * v), izquierda)
		# El índice copia al mayor, que ya abraza la madera
		_cerrar(e, "index", "l", [1, 2, 3].map(func(i: int) -> Vector3: return e.get_bone_global_pose(_huesos["middle_0%d_l" % i]).basis.y), izquierda)
	if derecha > 0.0:
		_cerrar(e, "thumb", "r", PULGAR_R.map(func(v: Vector3) -> Vector3: return fusil.basis * v), derecha)


## En este esqueleto cada hueso apunta por su eje y.
func _cerrar(e: Skeleton3D, dedo: String, lado: String, rumbos: Array, fuerza: float) -> void:
	for i in 3:
		var hueso: int = _huesos["%s_0%d_%s" % [dedo, i + 1, lado]]
		var pose := e.get_bone_global_pose(hueso)
		var giro := Quaternion(pose.basis.y.normalized(), (rumbos[i] as Vector3).normalized())
		e.set_bone_global_pose(hueso, Transform3D(Basis(Quaternion.IDENTITY.slerp(giro, fuerza)) * pose.basis, pose.origin))
