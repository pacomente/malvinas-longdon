class_name PaisajeHuella
extends Node3D
## La huella que baja de Longdon al pueblo, con su cielo, su luz y su pasto. La comparten la primera parte y el repliegue.

const BRUMA_DEL_CIELO := 0.55
## Lo que fue quedando tirado: metros recorridos, cuánto al costado, giro y vuelco. Los choques de los cajones vienen en huella.glb.
const CAJONES := [[18.0, -2.4, 0.4, 0.0], [19.0, -2.9, 1.3, 1.5], [53.0, 2.6, 0.9, 0.0], [90.0, -2.6, 0.2, 1.4], [121.0, 3.2, 1.1, 0.0]]
const MOCHILAS := [[21.0, 1.9, 0.6, 1.3], [36.0, -2.1, 2.2, -1.4], [66.0, 2.4, 1.1, 1.5], [76.0, -1.9, 0.2, -1.3], [103.0, -2.8, 2.8, 1.4], [131.0, 2.1, 1.7, -1.5], [131.7, 2.7, 0.4, 1.3]]

@export var suelo: ShaderMaterial
@export var roca: Material
@export var pisadas: AudioStream
## La tela de los toldos de los pozos.
@export var toldo: Material

@onready var aire: Environment = ($Ambiente as WorldEnvironment).environment
@onready var luz: DirectionalLight3D = $Claridad
@onready var clima: Clima = $Clima


func _ready() -> void:
	for m: MeshInstance3D in $Lomas.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Terreno.vestir($Huella, suelo, roca, pisadas)
	for m: MeshInstance3D in $Huella.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i) and m.mesh.surface_get_material(i).resource_name == "lona":
				m.set_surface_override_material(i, toldo)
	var crateres := PackedVector3Array()
	for c: Array in Pedregal.leer(($Pedregal as Pedregal).lugares).crateres:
		crateres.append(Vector3(c[0], c[1], c[2]))
	crateres.resize(16)
	suelo.set_shader_parameter("crateres", crateres)
	# El repliegue no cambia la luz: sin esto la bruma le queda blanca y opaca
	clima.iluminar(aire.fog_light_color, aire.background_energy_multiplier)
	# El piso recién se puede tocar después de dos pasos de física
	for i in 2:
		await get_tree().physics_frame
	for c: Array in CAJONES:
		var cajon := Campamento.pieza("CajonMilitar")
		cajon.scale = Vector3.ONE * 0.62
		_dejar(cajon, c)
	for c: Array in MOCHILAS:
		_dejar(mochila(), c)


## Una mochila sola, con el origen en el medio.
static func mochila() -> Node3D:
	var modelo := (load("res://assets/modelos/monte_1.glb") as PackedScene).instantiate()
	var malla := (modelo.find_children("Mochila*", "MeshInstance3D", true, false)[0] as MeshInstance3D)
	var suelta := MeshInstance3D.new()
	suelta.mesh = malla.mesh
	modelo.free()
	suelta.position = -suelta.mesh.get_aabb().get_center()
	var todo := Node3D.new()
	todo.add_child(suelta)
	return todo


## La apoya en el suelo, volcada como dice el lugar.
func _dejar(que: Node3D, lugar: Array) -> void:
	add_child(que)
	var p := Repliegue.en_la_huella(lugar[0], lugar[1])
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 40.0, p + Vector3.DOWN * 60.0, Caminante.SUELO))
	que.basis = Basis.from_euler(Vector3(lugar[3], lugar[2], 0.0)) * Basis.from_scale(que.scale)
	var malla: MeshInstance3D = que if que is MeshInstance3D else que.get_child(0)
	var en_que := Transform3D(que.basis, Vector3.ZERO) if malla == que else Transform3D(que.basis, Vector3.ZERO) * malla.transform
	var abajo: float = (en_que * malla.mesh.get_aabb()).position.y
	que.global_position = Vector3(p.x, (toque.position.y if toque else 0.0) - abajo - (0.03 if malla == que else 0.12), p.z)


## Cuánta luz hay: 1 es el día nublado.
func iluminar(cielo: float, sombra: float, sol: float, color: Color, bruma: Color) -> void:
	aire.background_energy_multiplier = cielo
	aire.ambient_light_energy = sombra
	aire.fog_light_color = bruma
	# De día la bruma toma el color del cielo; de noche no, porque lo toma con la luz del día
	aire.fog_aerial_perspective = BRUMA_DEL_CIELO * smoothstep(0.2, 0.8, cielo)
	luz.light_energy = sol
	luz.light_color = color
	clima.iluminar(bruma, cielo)
