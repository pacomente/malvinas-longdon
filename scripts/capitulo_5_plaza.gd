class_name Capitulo5Plaza
extends Capitulo
## Capítulos cinco y seis, etapa uno: recorrer la plaza vacía y compararla en sus dos versiones.

const TITULO := "Plaza de Mayo, 1982"
const OBJETIVO := "Recorré la plaza.   1: la marcha   2: el festejo   Mayúsculas: correr"

var _cambiando := true

@onready var _plaza: Plaza = $Plaza


func _ready() -> void:
	preparar([])
	_jugador.libre = false
	_jugador.puede_correr = true
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(2.5)
	await _pantalla.abrir_telon(2.0)
	_jugador.libre = true
	_cambiando = false
	_pantalla.mostrar_objetivo(OBJETIVO)


func _unhandled_input(evento: InputEvent) -> void:
	for cual: Plaza.Version in [Plaza.Version.REPRESION, Plaza.Version.FESTEJO]:
		if evento.is_action_pressed("opcion_%d" % (cual + 1)) and not _cambiando and _plaza.version != cual:
			_cambiar(cual)


## El mismo lugar, tres días después: Martín queda parado donde estaba.
func _cambiar(cual: Plaza.Version) -> void:
	_cambiando = true
	await _pantalla.cerrar_telon(0.6)
	_plaza.poner_version(cual)
	await _esperar(0.4)
	await _pantalla.abrir_telon(0.9)
	_cambiando = false
