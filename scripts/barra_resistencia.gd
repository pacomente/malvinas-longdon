class_name BarraResistencia
extends ProgressBar
## Muestra cuánto aire le queda al jugador y lo hace jadear. Se pone roja cuando no puede correr más.

const COLOR_NORMAL := Color(0.86, 0.83, 0.76)
const COLOR_AGOTADO := Color(0.85, 0.27, 0.18)
## Desde esta resistencia para abajo empieza a oírse el jadeo.
const SE_AGITA := 0.75

@export var jugador: Recluta
@export var jadeo: AudioStreamPlayer

var _relleno: StyleBoxFlat


func _ready() -> void:
	_relleno = get_theme_stylebox("fill").duplicate()
	add_theme_stylebox_override("fill", _relleno)
	jadeo.volume_db = -60.0
	jadeo.play()


func _process(delta: float) -> void:
	value = jugador.resistencia
	_relleno.bg_color = _relleno.bg_color.lerp(COLOR_AGOTADO if jugador.agotado() else COLOR_NORMAL, 1.0 - exp(-8.0 * delta))
	var agitado := clampf((SE_AGITA - jugador.resistencia) / SE_AGITA, 0.0, 1.0)
	jadeo.volume_db = lerpf(jadeo.volume_db, linear_to_db(maxf(agitado, 0.001)) - 6.0, 1.0 - exp(-3.0 * delta))
	jadeo.pitch_scale = lerpf(0.9, 1.15, agitado)
