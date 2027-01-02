class_name Chubasco
extends Node3D
## El chaparrón que se atraviesa volando: la lluvia que viene de frente, el aire gris y poca vista. El agua en el vidrio la pone la escena.
## No toca el cielo ni el sol: cambiarlos obliga a la placa a calcular de nuevo todos los reflejos.

var vuelo: Vuelo
## De 0 a 1.
var cuanto := 0.0

var _gotas := GPUParticles3D.new()
var _velo := MeshInstance3D.new()
var _gris: StandardMaterial3D
var _habia := 0.0
## Los primeros cuadros, con el telón cerrado, se dibuja todo transparente: así la placa no prepara los materiales en pleno vuelo.
var _ensaya := 5


func _init(de: Vuelo) -> void:
	vuelo = de


func _ready() -> void:
	process_priority = 60
	_gotas.amount = 420
	_gotas.lifetime = 0.26
	_gotas.local_coords = true
	_gotas.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(30, 15, 16)
	m.direction = Vector3(0, -0.05, 1)
	m.spread = 0.6
	m.gravity = Vector3.ZERO
	m.scale_min = 0.5
	m.scale_max = 1.3
	m.color = Color(0.80, 0.86, 0.92, 0.60)
	_gotas.process_material = m
	var hebra := BoxMesh.new()
	hebra.size = Vector3(0.026, 0.026, 6.0)
	var agua := StandardMaterial3D.new()
	agua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.vertex_color_use_as_albedo = true
	agua.render_priority = 4
	hebra.material = agua
	_gotas.draw_pass_1 = hebra
	_gotas.visibility_aabb = AABB(Vector3.ONE * -120.0, Vector3.ONE * 240.0)
	add_child(_gotas)
	# Todo lo que queda a más de cien metros se ve a través del agua
	var tela := QuadMesh.new()
	tela.size = Vector2.ONE * 900.0
	_gris = StandardMaterial3D.new()
	_gris.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gris.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gris.disable_fog = true
	_gris.render_priority = 3
	tela.material = _gris
	_velo.mesh = tela
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_velo)
	_velo.hide()


func _exit_tree() -> void:
	_poner(0.0)


func _process(_delta: float) -> void:
	_poner(cuanto)
	_ensaya = maxi(_ensaya - 1, 0)
	_gotas.emitting = cuanto > 0.02 or _ensaya > 0
	_velo.visible = cuanto > 0.01 or _ensaya > 0
	if not _velo.visible:
		return
	_gotas.amount_ratio = maxf(cuanto, 0.05)
	_gotas.transform = Transform3D(Basis(Vector3.UP, vuelo.rumbo), vuelo.adelante() * 72.0)
	var m := _gotas.process_material as ParticleProcessMaterial
	m.initial_velocity_min = vuelo.rapidez * 0.96
	m.initial_velocity_max = vuelo.rapidez * 1.04
	_gris.albedo_color = Color(0.50, 0.56, 0.61, 0.62 * cuanto)
	var c := get_viewport().get_camera_3d()
	if c:
		_velo.global_transform = Transform3D(c.global_basis, c.global_position - c.global_basis.z * 130.0)


func _poner(k: float) -> void:
	if is_equal_approx(k, _habia):
		return
	_habia = k
	vuelo.aire.fog_density = lerpf(0.00008, 0.0016, k * k)
	vuelo.aire.adjustment_brightness = lerpf(1.0, 0.88, k)
	vuelo.aire.adjustment_saturation = lerpf(1.24, 1.02, k)
