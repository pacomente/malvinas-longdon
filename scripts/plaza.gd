class_name Plaza
extends Node3D
## La plaza de los capítulos cinco y seis: un solo mapa con dos versiones, que cambian el cielo, la luz, el humo y los sonidos.
## Lo que es solo de una versión va adentro del nodo Represion o del nodo Festejo.

enum Version { REPRESION, FESTEJO }

@export var version := Version.REPRESION: set = poner_version
@export var cielos: Array[Environment] = []

const COLOR_SOL: Array[Color] = [Color(1.0, 0.86, 0.72), Color(1.0, 0.95, 0.86)]
const FUERZA_SOL: Array[float] = [0.55, 2.7]
## Giro del sol: altura y rumbo. En la marcha está nublado: apenas marca sombras.
const RUMBO_SOL: Array[Vector2] = [Vector2(-0.98, 0.55), Vector2(-0.86, 0.75)]


func _ready() -> void:
	poner_version(version)


func poner_version(cual: Version) -> void:
	version = cual
	if not is_node_ready():
		return
	($Ambiente as WorldEnvironment).environment = cielos[version]
	var sol: DirectionalLight3D = $Sol
	sol.light_color = COLOR_SOL[version]
	sol.light_energy = FUERZA_SOL[version]
	sol.light_angular_distance = 8.0 if version == Version.REPRESION else 0.6
	# Nublado: ilumina, pero no se ve el disco
	sol.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY if version == Version.REPRESION else DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	sol.light_specular = 0.15 if version == Version.REPRESION else 0.6
	sol.rotation = Vector3(RUMBO_SOL[version].x, RUMBO_SOL[version].y, 0)
	_prender($Represion, version == Version.REPRESION)
	_prender($Festejo, version == Version.FESTEJO)


func _prender(parte: Node3D, si: bool) -> void:
	parte.visible = si
	for sonido: Node in parte.find_children("*", "AudioStreamPlayer"):
		(sonido as AudioStreamPlayer).playing = si
