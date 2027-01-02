class_name Capitulo3Vuelta
extends Capitulo
## Capítulo tres, etapa cuatro: la vuelta. Martín en su cama, la fiesta lejos, papá en la puerta.

const TITULO_FINAL := "1981"
## Cuánto tarda papá en asomarse, y cuánto se queda callado después.
const HASTA_QUE_LLEGA := 7.0
const CALLADO := 3.5
## La fiesta llega apagada a través de las paredes.
const PASA_BAJOS := 520.0
const LUZ_PASILLO := 1.4

@onready var _papa: Personaje = $Papa
@onready var _fiesta: AudioStreamPlayer3D = $Fiesta


func _ready() -> void:
	preparar(Capitulo1.CHOQUES)
	(AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Afuera"), 0) as AudioEffectLowPassFilter).cutoff_hz = PASA_BAJOS
	_dialogo.terminado.connect(_al_terminar_charla)
	_papa.hide()
	($LuzPasillo as Light3D).light_energy = 0.0
	_empezar()


## Sentado en la cama: puede mirar alrededor, pero no se levanta.
func _empezar() -> void:
	var cama: Marker3D = $Marcas/Sentado
	_jugador.libre = false
	_jugador.global_position = cama.global_position * Vector3(1, 0, 1)
	_jugador.altura_ojos = cama.global_position.y
	_jugador.orientar(cama.global_basis)
	_jugador.reset_physics_interpolation()
	await _esperar(1.5)
	await _pantalla.abrir_telon(3.0)
	await _esperar(HASTA_QUE_LLEGA)
	_llega_papa()


func _llega_papa() -> void:
	create_tween().tween_property($LuzPasillo, "light_energy", LUZ_PASILLO, 0.35)
	_papa.show()
	_papa.seguir_con_la_mirada(_jugador.camara())
	await _papa.caminar_hasta(($Marcas/Umbral as Marker3D).global_position, 0.8)
	await _esperar(1.2)
	_dialogo.empezar("papa_4")


func _al_terminar_charla() -> void:
	await _esperar(CALLADO)
	await _pantalla.cerrar_telon(3.5)
	for sonido: AudioStreamPlayer3D in [_fiesta, $Fiesta/Bombos, $Fiesta/Bocinas]:
		create_tween().tween_property(sonido, "volume_db", -60.0, 2.5)
	await _esperar(2.0)
	_pantalla.mostrar_titulo(TITULO_FINAL)
	await _esperar(5.0)
	_pantalla.mostrar_final("Seguir: el cuartel, 1981", "res://escenas/capitulo_4.tscn")
