class_name UnaMano
extends SkeletonModifier3D
## Saca de la vista el brazo izquierdo de Martín: lo tiene ocupado sosteniendo a otro. Mientras está puesto, no se ve.

## En los brazos del L1A1 los huesos no cuelgan unos de otros, así que van todos.
const IZQUIERDO := "L_"


func _process_modification_with_delta(_delta: float) -> void:
	var esqueleto := get_skeleton()
	for i in esqueleto.get_bone_count():
		if esqueleto.get_bone_name(i).begins_with(IZQUIERDO):
			esqueleto.set_bone_pose_position(i, Vector3.DOWN * 3.0)
			esqueleto.set_bone_pose_scale(i, Vector3.ONE * 0.001)
