class_name Bengala
extends Node3D
## Una bengala con paracaídas: sube apagada, se prende cuando lo dice el audio y baja meciéndose.

const ALTURA := 72.0
const ARDE := 16.0
const SE_APAGA := 4.0
const BAJA := 2.2
const DESTELLO := 15.0
const ENERGIA := 9.0

static var _en_el_aire: Array[Bengala] = []

var prendida := false

var _tiempo := 0.0
var _chispa: MeshInstance3D
var _luz: OmniLight3D
var _estela := GPUParticles3D.new()


## La dispara desde ese punto, con su sonido.
static func lanzar(mundo: Node3D, desde: Vector3) -> Bengala:
	var nueva := Bengala.new()
	mundo.add_child(nueva)
	nueva.global_position = desde
	Sonidos.bengala(desde, nueva._prender)
	return nueva


## Cuánto alumbra la más fuerte de las que están en el aire, de 0 a 1.
static func alumbrando() -> float:
	var luz := 0.0
	for b in _en_el_aire:
		luz = maxf(luz, b._luz.light_energy / ENERGIA if b.prendida else 0.0)
	return minf(luz, 1.0)


func _enter_tree() -> void:
	_en_el_aire.append(self)


func _exit_tree() -> void:
	_en_el_aire.erase(self)


func _ready() -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = Color(0.90, 0.96, 1.0)
	_luz.omni_range = 260.0
	_luz.omni_attenuation = 0.6
	_luz.shadow_enabled = true
	_luz.shadow_blur = 0.6
	# Dos pasadas en lugar de seis: la bengala alcanza a todo el monte
	_luz.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_luz.light_volumetric_fog_energy = 0.3
	_luz.light_specular = 1.1
	# El cuerpo de Martín no se ve, y su sombra ensuciaba las mangas
	_luz.shadow_caster_mask &= ~(1 << 10)
	_luz.hide()
	add_child(_luz)
	_chispa = MeshInstance3D.new()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE
	_chispa.mesh = cuadro
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = Mancha.resplandor()
	m.albedo_color = Color(2.4, 1.5, 0.8)
	_chispa.scale = Vector3.ONE * 5.0
	m.disable_fog = true
	_chispa.material_override = m
	_chispa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chispa)
	_armar_estela()


## El hilo de humo que deja mientras baja: queda arriba y el viento lo tuerce.
func _armar_estela() -> void:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(1, 0.35, 0.3)
	m.spread = 8.0
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 2.4
	m.gravity = Vector3(0.12, 0.04, 0)
	m.scale_min = 1.6
	m.scale_max = 2.6
	m.scale_curve = _curva([Vector2(0, 0.35), Vector2(1, 2.6)])
	m.alpha_curve = _curva([Vector2(0, 0), Vector2(0.08, 1), Vector2(1, 0)])
	m.color = Color(0.62, 0.68, 0.74, 0.3)
	m.angle_max = 360.0
	m.anim_offset_max = 1.0
	var hoja := QuadMesh.new()
	hoja.material = Mancha.animado(Mancha.BOCANADAS, false, 2)
	_estela.amount = 70
	_estela.lifetime = 9.0
	_estela.local_coords = false
	_estela.emitting = false
	_estela.process_material = m
	_estela.draw_pass_1 = hoja
	_estela.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	_estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_estela)


func _curva(puntos: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 3.0
	for p in puntos:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


func _prender() -> void:
	_estela.emitting = true
	prendida = true
	_tiempo = 0.0
	_luz.show()
	(_chispa.material_override as StandardMaterial3D).albedo_color = Color(4.2, 4.6, 5)
	_chispa.scale = Vector3.ONE * DESTELLO


func _process(delta: float) -> void:
	_tiempo += delta
	if not prendida:
		# Sale rápido y se va frenando
		var t := minf(_tiempo / Sonidos.BENGALA_PRENDE, 1.0)
		_chispa.position.y = ALTURA * (1.0 - (1.0 - t) * (1.0 - t))
		return
	var queda := clampf((ARDE + SE_APAGA - _tiempo) / SE_APAGA, 0.0, 1.0)
	var parpadeo := 1.0 + sin(_tiempo * 23.0) * 0.05 + sin(_tiempo * 37.0) * 0.04
	_chispa.position = Vector3(sin(_tiempo * 1.3) * 3.0, ALTURA - _tiempo * BAJA, cos(_tiempo * 1.1) * 3.0)
	_luz.position = _chispa.position
	_estela.position = _chispa.position
	_estela.emitting = queda >= 1.0
	_luz.light_energy = ENERGIA * queda * parpadeo * minf(_tiempo / 0.25, 1.0)
	_chispa.scale = Vector3.ONE * DESTELLO * maxf(queda, 0.01) * parpadeo
	if _tiempo > ARDE + SE_APAGA:
		queue_free()
