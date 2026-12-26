class_name Festejo
extends Node3D
## La cuadra de fiesta: vecinos animados cerca, siluetas simples al fondo, papelitos y los sonidos.
## Nadie tiene inteligencia: cada uno repite su movimiento. "intensidad" baja todo junto cuando Martín se acerca a Elvira.

const BUS := &"Festejo"
const CORTE_LLENO := 18000.0
const CORTE_APAGADO := 260.0
const SILUETAS := preload("res://assets/modelos/siluetas.glb")
const SILUETAS_POR_FIGURA := 56
## Zonas del fondo, en planta: x, z, ancho, largo.
const ZONAS: Array[Rect2] = [Rect2(-13, -9.4, 9, 4.6), Rect2(15.5, -9.4, 11, 4.6), Rect2(-3, -11.8, 18, 1.4)]
const ALTO_CALLE := -0.32
const ALTO_VEREDA := -0.2
const COLORES: Array[Color] = [Color(0.012, 0.012, 0.018), Color(0.02, 0.014, 0.012), Color(0.013, 0.018, 0.03), Color(0.026, 0.023, 0.02), Color(0.02, 0.034, 0.048)]

## 1: fiesta a pleno. 0: apagada, lejos.
var intensidad := 1.0: set = _cambiar_intensidad

var _figuras: ShaderMaterial = ShaderMaterial.new()
var _animadores: Array[AnimationPlayer] = []

@onready var _papelitos: Array[GPUParticles3D] = [$Papelitos, $PapelitosLejos]


func _ready() -> void:
	_figuras.shader = preload("res://shaders/silueta_festejo.gdshader")
	_armar_siluetas()
	for vecino: Node3D in $Vecinos.get_children():
		_arrancar(vecino)
	_cambiar_intensidad(1.0)


## Cada vecino lleva en "accion" lo que hace. Arrancan desfasados para que no parezcan un coro.
func _arrancar(vecino: Node3D) -> void:
	var animador: AnimationPlayer = vecino.find_children("*", "AnimationPlayer")[0]
	var accion: String = vecino.get_meta("accion", "Saltar")
	for a in animador.get_animation_list():
		animador.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	animador.play(accion)
	animador.seek(randf() * animador.current_animation_length, true)
	animador.set_meta("ritmo", randf_range(0.92, 1.06))
	_animadores.append(animador)


func _armar_siluetas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1978
	var total := 0.0
	for zona in ZONAS:
		total += zona.get_area()
	for figura: MeshInstance3D in SILUETAS.instantiate().find_children("*", "MeshInstance3D"):
		var muchos := MultiMesh.new()
		muchos.transform_format = MultiMesh.TRANSFORM_3D
		muchos.use_colors = true
		muchos.use_custom_data = true
		muchos.mesh = figura.mesh
		muchos.instance_count = SILUETAS_POR_FIGURA
		for i in SILUETAS_POR_FIGURA:
			var en := azar.randf() * total
			var zona := ZONAS[0]
			for z in ZONAS:
				zona = z
				en -= z.get_area()
				if en <= 0.0:
					break
			var piso := ALTO_VEREDA if zona.position.y < -10.0 else ALTO_CALLE
			var lugar := Vector3(azar.randf_range(zona.position.x, zona.end.x), piso, azar.randf_range(zona.position.y, zona.end.y))
			var talla := azar.randf_range(0.92, 1.08)
			muchos.set_instance_transform(i, Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(1.0, talla, 1.0)), lugar))
			muchos.set_instance_color(i, COLORES[azar.randi() % COLORES.size()])
			muchos.set_instance_custom_data(i, Color(azar.randf() * 2.0, azar.randf_range(0.3, 1.0), azar.randf_range(0.93, 1.05)))
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = muchos
		nodo.material_override = _figuras
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)


func _cambiar_intensidad(cuanto: float) -> void:
	intensidad = clampf(cuanto, 0.0, 1.0)
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(intensidad ** 1.6, 0.0001)))
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(CORTE_APAGADO, CORTE_LLENO, intensidad ** 3)
	_figuras.set_shader_parameter("intensidad", lerpf(0.25, 1.0, intensidad))
	for animador in _animadores:
		animador.speed_scale = lerpf(0.22, 1.0, intensidad) * float(animador.get_meta("ritmo"))
	if is_node_ready():
		for nube in _papelitos:
			nube.speed_scale = lerpf(0.25, 1.0, intensidad)


## Todo el mundo tira papelitos a la vez.
func lluvia() -> void:
	($Rafaga as GPUParticles3D).restart()
