class_name FuegoLejano
extends Node3D
## Una explosión tan lejos que solo se ve el resplandor atrás de las lomas. Alumbra un instante a los que miran, y el estampido llega después.

const APAGA := 0.75

var _fuerza := 1.0
var _hacia := Vector3.ZERO


## donde: el lugar de la explosión. miran: dónde están los que la ven, para alumbrarles la cara.
static func en(mundo: Node3D, donde: Vector3, miran: Vector3, fuerza := 1.0) -> FuegoLejano:
	var nuevo := FuegoLejano.new()
	nuevo._fuerza = fuerza
	nuevo._hacia = miran
	mundo.add_child(nuevo)
	nuevo.global_position = donde
	nuevo._encender()
	Sonidos.explosion(donde, 0.0)
	return nuevo


func _encender() -> void:
	var lejos := global_position.distance_to(_hacia)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = Mancha.resplandor()
	mat.disable_fog = true
	var cuadro := QuadMesh.new()
	# Más ancho que alto: es la bruma la que se prende
	cuadro.size = Vector2(0.62, 0.30) * lejos * _fuerza
	cuadro.material = mat
	var mancha := MeshInstance3D.new()
	mancha.mesh = cuadro
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mancha)
	# Lo que se ve es el reflejo en la garúa, por encima de las lomas
	mancha.position.y = 0.085 * lejos
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.80, 0.58)
	luz.omni_range = 26.0
	luz.omni_attenuation = 0.5
	luz.light_specular = 0.25
	luz.light_volumetric_fog_energy = 0.0
	luz.light_cull_mask = ~2
	luz.shadow_enabled = true
	luz.top_level = true
	add_child(luz)
	var de := global_position - _hacia
	luz.global_position = _hacia + Vector3(de.x, 0, de.z).normalized() * 10.0 + Vector3.UP * 3.2
	var brillar := func(k: float) -> void:
		mat.albedo_color = Color(2.2, 1.35, 0.72) * k
		luz.light_energy = 7.0 * k * _fuerza
	brillar.call(0.0)
	var t := create_tween()
	t.tween_method(brillar, 0.0, 1.0, 0.05)
	t.tween_method(brillar, 1.0, 0.45, 0.10)
	t.tween_method(brillar, 0.70, 0.0, APAGA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(queue_free)
