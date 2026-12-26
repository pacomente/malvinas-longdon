class_name PaisajeHuella
extends Node3D
## La huella que baja de Longdon al pueblo, con su cielo, su luz y su pasto. La comparten la primera parte y el repliegue.

const BRUMA_DEL_CIELO := 0.55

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
