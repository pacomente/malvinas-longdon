class_name Festejo
extends Node3D
## La cuadra de fiesta: vecinos animados cerca, gente con pocos triángulos al fondo, papelitos y los sonidos.
## Nadie tiene inteligencia: cada uno repite su movimiento. "intensidad" baja todo junto cuando Martín se acerca a Elvira.

const BUS := &"Festejo"
const CORTE_LLENO := 18000.0
const CORTE_APAGADO := 260.0
const LEJOS := preload("res://assets/modelos/gente_lejos.glb")
const LEJOS_POR_FIGURA := 17
const CANTO := "vamos argentina vamos a ganar"
## Zonas del fondo, en planta: x, z, ancho, largo.
const ZONAS: Array[Rect2] = [Rect2(-13, -9.4, 9, 4.6), Rect2(15.5, -9.4, 11, 4.6), Rect2(-3, -11.8, 18, 1.4)]
const ALTO_CALLE := -0.32
const ALTO_VEREDA := -0.2
## Cuánto se aclara u oscurece la ropa de cada uno, para que los repetidos no se noten.
const COLORES: Array[Color] = [Color(0.95, 0.95, 0.95), Color(0.6, 0.62, 0.7), Color(0.8, 0.66, 0.55), Color(0.5, 0.55, 0.5), Color(0.75, 0.8, 0.95)]

## 1: fiesta a pleno. 0: apagada, lejos.
var intensidad := 1.0: set = _cambiar_intensidad

var _figuras: Array[ShaderMaterial] = []
var _animadores: Array[AnimationPlayer] = []

@onready var _papelitos: Array[GPUParticles3D] = [$Papelitos, $PapelitosLejos]


func _ready() -> void:
	_armar_lejos()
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
	for malla: MeshInstance3D in vecino.find_children("Cara*", "MeshInstance3D"):
		if malla.find_blend_shape_by_name("Sonrisa") >= 0:
			malla.set("blend_shapes/Sonrisa", randf_range(0.5, 1.0))
	var cara := Cara.en(vecino)
	if cara and accion != "Quieto":
		_corear(cara)


## Canta una y otra vez, con pausas desparejas, mientras la cuadra festeja.
func _corear(cara: Cara) -> void:
	while is_instance_valid(cara) and is_inside_tree():
		if intensidad > 0.4:
			cara.gritar(CANTO, randf_range(3.0, 3.8))
		await get_tree().create_timer(randf_range(4.0, 5.5)).timeout


## La misma figura con el dibujo de su ropa en el shader que los hace saltar.
func _con_su_ropa(malla: Mesh) -> Mesh:
	var copia: ArrayMesh = malla.duplicate()
	for i in copia.get_surface_count():
		var de := copia.surface_get_material(i) as BaseMaterial3D
		var tela := ShaderMaterial.new()
		tela.shader = preload("res://shaders/silueta_festejo.gdshader")
		tela.set_shader_parameter("ropa", de.albedo_texture)
		copia.surface_set_material(i, tela)
		_figuras.append(tela)
	return copia


func _armar_lejos() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1978
	var total := 0.0
	for zona in ZONAS:
		total += zona.get_area()
	for figura: MeshInstance3D in LEJOS.instantiate().find_children("*", "MeshInstance3D"):
		var muchos := MultiMesh.new()
		muchos.transform_format = MultiMesh.TRANSFORM_3D
		muchos.use_colors = true
		muchos.use_custom_data = true
		muchos.mesh = _con_su_ropa(figura.mesh)
		muchos.instance_count = LEJOS_POR_FIGURA
		for i in LEJOS_POR_FIGURA:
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
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)


func _cambiar_intensidad(cuanto: float) -> void:
	intensidad = clampf(cuanto, 0.0, 1.0)
	var bus := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(intensidad ** 1.6, 0.0001)))
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(CORTE_APAGADO, CORTE_LLENO, intensidad ** 3)
	for figura in _figuras:
		figura.set_shader_parameter("intensidad", lerpf(0.25, 1.0, intensidad))
	for animador in _animadores:
		animador.speed_scale = lerpf(0.22, 1.0, intensidad) * float(animador.get_meta("ritmo"))
	if is_node_ready():
		for nube in _papelitos:
			nube.speed_scale = lerpf(0.25, 1.0, intensidad)


## Todo el mundo tira papelitos a la vez.
func lluvia() -> void:
	($Rafaga as GPUParticles3D).restart()
