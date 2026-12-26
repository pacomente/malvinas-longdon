class_name Capitulo2Noche
extends Capitulo
## Capítulo dos, etapas dos y tres: la noche y la persiana.
## Una frenada despierta a Martín, se corta la luz y por las rendijas ve el auto en la puerta de Laura.
## Lo de afuera pasa igual, mire o no mire: no hay forma de intervenir ni de perder.

enum Paso { DORMIR, BUSCAR, PAPA, AFUERA, SILENCIO, FIN }

const OBJETIVO := "Mirá qué pasa"
const AYUDA := "Mayúsculas   Correr"
const CARTEL_APARTARSE := "Apartarse"
const SIGUIENTE := "res://escenas/capitulo_2_manana.tscn"
const CERCA_DE_LA_VENTANA := 1.9
## Segundos sin ningún sonido cuando el auto se va.
const SILENCIO := 10.0
const BUS_AFUERA := &"Afuera"
const PASA_BAJOS_ADENTRO := 900.0
const PASA_BAJOS_ASOMADO := 5200.0
const PUERTA_LAURA := Vector3(6.17, -0.2, -2.5)

var paso := Paso.DORMIR
var asomado := false

@onready var _ventana: Ventana = $Ventana
@onready var _mirilla: Mirilla = $Mirilla
@onready var _auto: Auto = $Afuera/Auto
@onready var _papa: Personaje = $Papa
@onready var _crujido: AudioStreamPlayer3D = $Crujido
@onready var _hombres: Array[Personaje] = [$Afuera/Hombre1, $Afuera/Hombre2, $Afuera/Hombre3]
@onready var _punto: Control = $Pantalla/Punto
@onready var _laura: Personaje = $Afuera/Laura
@onready var _luces: Array[Light3D] = [$LuzCalle, $LuzVereda, $LuzPasillo]


func _ready() -> void:
	preparar(Capitulo1.CHOQUES)
	_dialogo.lugares["Laura"] = _laura
	_jugador.pisada.connect(_al_pisar)
	_ventana.mirada.connect(_asomarse)
	_mirilla.apartado.connect(_apartarse)
	_auto.hide()
	_laura.hide()
	for hombre in _hombres:
		hombre.hide()
	$Vereda.hide()
	_filtrar(PASA_BAJOS_ADENTRO)
	_despertar()


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, false)


## 1. Duerme. Una frenada, y al rato se corta la luz.
func _despertar() -> void:
	_jugador.libre = false
	_camara_guion.global_transform = ($Marcas/Acostado as Marker3D).global_transform
	_camara_guion.make_current()
	await _esperar(2.0)
	($Frenada as AudioStreamPlayer3D).play()
	await _esperar(1.6)
	await _pantalla.abrir_telon(1.2)
	await _esperar(1.8)
	_cortar_la_luz()
	await _esperar(1.6)
	await _mover_camara(($Marcas/Sentado as Marker3D).global_transform, 1.3)
	await _esperar(0.5)
	await _mover_camara(_jugador.camara().global_transform, 1.7)
	_jugador.camara().make_current()
	_jugador.libre = true
	_jugador.puede_correr = true
	paso = Paso.BUSCAR
	_pantalla.mostrar_objetivo(OBJETIVO)
	_pantalla.mostrar_mensaje(AYUDA)


func _cortar_la_luz() -> void:
	($CorteDeLuz as AudioStreamPlayer3D).play()
	for luz in _luces:
		var t := luz.create_tween()
		var fuerza := luz.light_energy
		t.tween_property(luz, "light_energy", fuerza * 0.2, 0.05)
		t.tween_property(luz, "light_energy", fuerza * 0.8, 0.07)
		t.tween_property(luz, "light_energy", 0.0, 0.12)


## Si corre, el piso cruje.
func _al_pisar(corriendo: bool) -> void:
	if corriendo:
		_crujido.global_position = _jugador.global_position
		_crujido.play()


## 2. Papá ya está en la cocina, a oscuras.
func _process(_delta: float) -> void:
	if paso == Paso.BUSCAR and _jugador.global_position.distance_to(_ventana.global_position * Vector3(1, 0, 1)) < CERCA_DE_LA_VENTANA:
		_encontrar_a_papa()


func _encontrar_a_papa() -> void:
	paso = Paso.PAPA
	_jugador.libre = false
	_jugador.puede_correr = false
	_pantalla.mostrar_objetivo("")
	_papa.seguir_con_la_mirada(_jugador.camara())
	_auto.show()
	_dialogo.empezar("papa_1")
	await _dialogo.terminado
	_jugador.libre = true
	_papa.seguir_con_la_mirada(null)
	_ventana.habilitada = true
	await _esperar(3.0)
	_pasar_afuera()


## 3. Lo que pasa en la vereda de Laura.
func _pasar_afuera() -> void:
	paso = Paso.AFUERA
	var golpes: AudioStreamPlayer3D = $Afuera/Golpes
	var voces: AudioStreamPlayer3D = $Afuera/Voces
	var puertas: AudioStreamPlayer3D = $Afuera/Auto/Puertas
	for i in 3:
		_hombres[i].show()
		_bajar_del_auto(_hombres[i], i)
		puertas.play()
		await _esperar(0.7)
	await _esperar(3.4)
	golpes.play()
	await _esperar(4.5)
	golpes.play()
	await _esperar(3.0)
	voces.play()
	await _esperar(2.0)
	($Afuera/PuertaLaura as AudioStreamPlayer3D).play()
	# Entran: desde acá solo se ve que ya no están
	for hombre in [_hombres[0], _hombres[1]] as Array[Personaje]:
		hombre.caminar_hasta(PUERTA_LAURA + Vector3(0, 0, 0.35))
		await _esperar(0.9)
		hombre.hide()
	await _esperar(8.0)
	_dialogo.empezar("laura_4")
	_salir_de_la_casa()
	await _esperar(5.6)
	for i in 3:
		puertas.play()
		await _esperar(0.55)
	await _esperar(0.8)
	_auto.irse()
	create_tween().tween_property(voces, "volume_db", -60.0, 1.5)
	await _auto.se_fue
	_quedar_en_silencio()


func _bajar_del_auto(hombre: Personaje, cual: int) -> void:
	hombre.global_position = [Vector3(5.6, -0.32, -4.55), Vector3(6.7, -0.32, -4.55), Vector3(7.0, -0.32, -4.5)][cual]
	hombre.caminar_hasta([PUERTA_LAURA + Vector3(-0.35, 0, -0.1), PUERTA_LAURA + Vector3(0.4, 0, -0.35), Vector3(5.2, -0.2, -3.6)][cual])


## Vuelven al auto entre sombras; Laura va en el medio.
func _salir_de_la_casa() -> void:
	var grupo: Array[Personaje] = [_hombres[0], _laura, _hombres[1]]
	for i in 3:
		var quien := grupo[i]
		quien.global_position = PUERTA_LAURA + Vector3(0.1, 0, 0.3)
		quien.show()
		_subir_al_auto(quien, Vector3(5.75 + i * 0.35, -0.3, -4.5))
		await _esperar(0.42)
	_subir_al_auto(_hombres[2], Vector3(7.1, -0.3, -4.5))


func _subir_al_auto(quien: Personaje, puerta: Vector3) -> void:
	await quien.caminar_hasta(puerta, 1.5)
	quien.hide()


## 4. Diez segundos sin un solo ruido.
func _quedar_en_silencio() -> void:
	paso = Paso.SILENCIO
	AudioServer.set_bus_mute(0, true)
	await _esperar(SILENCIO - 2.0)
	paso = Paso.FIN
	_jugador.libre = false
	_mirilla.activa = false
	_pantalla.mostrar_cartel("")
	await _pantalla.cerrar_telon(2.0)
	_seguir_en(SIGUIENTE)


func _asomarse() -> void:
	asomado = true
	_jugador.ocupado = true
	_papa.hide()
	$Modelo.hide()
	$Vereda.show()
	_filtrar(PASA_BAJOS_ASOMADO)
	_mirilla.asomarse()
	_pantalla.mostrar_cartel(CARTEL_APARTARSE)
	_punto.hide()
	# La ayuda no se queda tapando la vista
	await _esperar(4.0)
	if asomado:
		_pantalla.mostrar_cartel("")


func _apartarse() -> void:
	asomado = false
	_mirilla.hide()
	$Vereda.hide()
	$Modelo.show()
	_papa.show()
	_filtrar(PASA_BAJOS_ADENTRO)
	_jugador.camara().make_current()
	_pantalla.mostrar_cartel("")
	_punto.show()
	_jugador.ocupado = false
	_ventana.habilitada = paso != Paso.FIN


## Desde adentro, lo de la calle llega apagado.
func _filtrar(corte: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS_AFUERA), 0) as AudioEffectLowPassFilter).cutoff_hz = corte
