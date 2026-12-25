class_name Espejo
extends MeshInstance3D
## Espejo plano de verdad: una cámara puesta del otro lado del vidrio mira la escena a través del marco.
## La malla es un QuadMesh que mira hacia +Z. Lo que esté en la capa SOLO_ESPEJO se ve únicamente en el reflejo.

const SOLO_ESPEJO := 11
const PIXELES_POR_METRO := 900.0

var encendido := false: set = _encender

var _ventana := SubViewport.new()
var _camara := Camera3D.new()


func _ready() -> void:
	var medida := (mesh as QuadMesh).size
	_ventana.size = Vector2i(medida * PIXELES_POR_METRO)
	_ventana.use_hdr_2d = true
	_ventana.msaa_3d = Viewport.MSAA_2X
	_ventana.positional_shadow_atlas_size = 2048
	add_child(_ventana)
	_camara.environment = _sin_acabado()
	_ventana.add_child(_camara)
	var vidrio := ShaderMaterial.new()
	vidrio.shader = preload("res://shaders/espejo.gdshader")
	vidrio.set_shader_parameter("reflejo", _ventana.get_texture())
	material_override = vidrio
	_encender(false)


## El tono, el brillo y el grano los pone una sola vez la cámara del jugador.
func _sin_acabado() -> Environment:
	var mundo := get_world_3d().environment
	var copia: Environment = mundo.duplicate() if mundo else Environment.new()
	copia.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	copia.tonemap_exposure = 1.0
	copia.glow_enabled = false
	copia.ssao_enabled = false
	copia.ssil_enabled = false
	copia.adjustment_enabled = false
	return copia


func _encender(si: bool) -> void:
	encendido = si
	_ventana.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED


## La cámara va al reflejo del ojo y su cuadro coincide con el borde del vidrio.
func _process(_delta: float) -> void:
	var ojo := get_viewport().get_camera_3d()
	if not encendido or ojo == null:
		return
	var local := to_local(ojo.global_position)
	if local.z < 0.02:
		return
	_camara.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(local.x, local.y, -local.z))
	_camara.set_frustum((mesh as QuadMesh).size.y, Vector2(local.x, -local.y), local.z, 60.0)
