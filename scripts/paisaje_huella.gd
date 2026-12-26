class_name PaisajeHuella
extends Node3D
## La huella que baja de Longdon al pueblo, con su cielo, su luz y su pasto. La comparten la primera parte y el repliegue.

@export var suelo: ShaderMaterial
@export var roca: Material
@export var pisadas: AudioStream

@onready var aire: Environment = ($Ambiente as WorldEnvironment).environment
@onready var luz: DirectionalLight3D = $Claridad


func _ready() -> void:
	Terreno.vestir($Huella, suelo, roca, pisadas)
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
	luz.light_energy = sol
	luz.light_color = color
