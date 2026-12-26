class_name Cuello
## Hace que la cabeza de un personaje pueda seguir algo con la mirada.


## Le agrega al esqueleto el movimiento de cabeza, sin nada que mirar todavía.
static func en(huesos: Skeleton3D) -> LookAtModifier3D:
	if not is_instance_valid(huesos):
		return null
	if huesos.find_bone("head") < 0:
		push_warning("Cuello: el esqueleto '%s' no tiene un hueso 'head'; se omite el seguimiento de mirada." % huesos.name)
		return null
	var c := LookAtModifier3D.new()
	c.bone_name = "head"
	c.forward_axis = _eje_de_la_cara(huesos)
	c.primary_rotation_axis = Vector3.AXIS_Y
	c.use_angle_limitation = true
	c.symmetry_limitation = true
	c.primary_limit_angle = deg_to_rad(110.0)
	c.secondary_limit_angle = deg_to_rad(50.0)
	c.duration = 0.6
	c.transition_type = Tween.TRANS_SINE
	c.influence = 1.0
	huesos.add_child(c)
	return c


## Los modelos miran hacia +Z: busca qué eje del hueso de la cabeza apunta para ese lado.
static func _eje_de_la_cara(huesos: Skeleton3D) -> SkeletonModifier3D.BoneAxis:
	var d := huesos.get_bone_global_rest(huesos.find_bone("head")).basis.orthonormalized().inverse() * Vector3.BACK
	match d.abs().max_axis_index():
		Vector3.AXIS_X: return SkeletonModifier3D.BONE_AXIS_PLUS_X if d.x > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_X
		Vector3.AXIS_Y: return SkeletonModifier3D.BONE_AXIS_PLUS_Y if d.y > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_Y
		_: return SkeletonModifier3D.BONE_AXIS_PLUS_Z if d.z > 0.0 else SkeletonModifier3D.BONE_AXIS_MINUS_Z
