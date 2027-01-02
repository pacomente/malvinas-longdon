class_name RuidosVuelo
extends Node
## Lo que se oye mientras el jugador vuela: la turbina, el viento, la chapa, la respiración y el aviso del misil, según lo que hace el avión.
## Lo de afuera va por el canal "Vuelo": desde la cabina cerrada llega apagado, y con la cámara afuera, entero.

## Decibeles que se le suman a todo: donde tiran muchos a la vez, hace falta bajarlo.
static var empareja := 0.0

const CANAL := &"Vuelo"
## Hasta dónde se oye nítido desde adentro del casco y la cúpula, en hercios.
const TAPADO := 2600.0
const PROPIOS: Array[StringName] = [&"motor_afuera", &"chapa_vibra", &"respira_mascara", &"alarma_fija"]

var vuelo: Vuelo
var tablero: TableroVuelo
## Fuerzas G y altura sobre lo que tenga abajo. Los pone Pilotaje.
var carga := 1.0
var alto := 100.0
var crucero := Vector2(215.0, 262.0)
var adentro := true:
	set(si):
		adentro = si
		_tapar(si)

var _van: Dictionary[StringName, AudioStreamPlayer] = {}
var _falta_pip := 0.0
var _cansado := 0.0
var _dano_antes := 0.0


## Suena en un lugar, contado desde el avión. Desde la cabina llega apagado.
static func en(id: StringName, donde: Vector3) -> AudioStreamPlayer3D:
	var p := Sonidos.tocar_en(id, donde)
	if AudioServer.get_bus_index(CANAL) >= 0:
		p.bus = CANAL
	return p


## Lo mismo, pero el ruido tarda lo que tarda el sonido en llegar.
static func de_lejos(id: StringName, donde: Vector3, a_lo_sumo := 2.5) -> void:
	Sonidos._en(minf(donde.length() / Sonidos.VELOCIDAD, a_lo_sumo), func() -> void: en(id, donde.limit_length(1500.0)))


func _ready() -> void:
	if AudioServer.get_bus_index(CANAL) < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, CANAL)
		AudioServer.set_bus_send(i, &"Mundo")
		var filtro := AudioEffectLowPassFilter.new()
		filtro.cutoff_hz = TAPADO
		AudioServer.add_bus_effect(i, filtro)
	for id in PROPIOS:
		Sonidos.bucle(id, 0.4)
		_van[id] = Sonidos._bucles[id]
		_van[id].set_meta("base", Sonidos.tabla.filas[id].volumen_db)
	_tapar(adentro)


func _exit_tree() -> void:
	for id in PROPIOS:
		Sonidos.parar(id, 0.25)
	# Los bucles de la escena quedan como estaban
	for id: StringName in [&"avion_adentro", &"viento_fuerte"]:
		if Sonidos.sonando(id):
			var p := Sonidos._bucles[id]
			p.pitch_scale = 1.0
			p.volume_db = Sonidos.tabla.filas[id].volumen_db
	_tapar(false)


func _tapar(si: bool) -> void:
	var i := AudioServer.get_bus_index(CANAL)
	if i < 0:
		return
	(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = TAPADO if si else 20000.0
	AudioServer.set_bus_volume_db(i, (-1.5 if si else 0.0) + empareja)


## Le dieron: el golpe en la chapa y, si está adentro, el vidrio.
func le_dieron() -> void:
	Sonidos.tocar(&"pega")
	if adentro:
		Sonidos.tocar(&"vidrio_raja")
	_cansado = 1.0


func _volumen(id: StringName, cuanto: float, tono: float, delta: float) -> void:
	var p: AudioStreamPlayer = _van.get(id)
	if p == null:
		if not Sonidos.sonando(id):
			return
		p = Sonidos._bucles[id]
	if not is_instance_valid(p):
		return
	var base := Sonidos.tabla.filas[id].volumen_db
	var quiere := base + linear_to_db(maxf(cuanto, 0.0005))
	p.volume_db = lerpf(maxf(p.volume_db, -66.0), quiere, 1.0 - exp(-9.0 * delta))
	p.pitch_scale = lerpf(p.pitch_scale, tono, 1.0 - exp(-3.0 * delta))


func _process(delta: float) -> void:
	var motor := clampf(remap(vuelo.rapidez, crucero.x, crucero.y, 0.0, 1.0), -0.3, 1.0)
	var bajo := 1.0 - smoothstep(8.0, 70.0, alto)
	var aprieta := smoothstep(1.6, 4.5, absf(carga))
	var roto := tablero.dano
	var tono := 0.96 + 0.13 * motor
	# Con el misil cerca, el avión baja para que se lo oiga venir
	var cede := lerpf(0.5, 1.0, smoothstep(300.0, 1300.0, tablero.misil))
	_volumen(&"avion_adentro", (0.75 + 0.35 * motor) * cede if adentro else 0.12, tono, delta)
	_volumen(&"motor_afuera", 0.0 if adentro else (1.0 + 0.3 * motor) * cede, tono, delta)
	_volumen(&"viento_fuerte", (0.55 + 0.4 * bajo + 0.9 * aprieta) * cede, 1.0 + 0.16 * motor + 0.10 * aprieta, delta)
	_volumen(&"chapa_vibra", (0.15 + 0.8 * bajo + 1.6 * aprieta + 1.4 * roto) * (1.0 if adentro else 0.2), 1.0 + 0.25 * aprieta, delta)
	_cansado = move_toward(_cansado, 1.0 if aprieta > 0.4 or tablero.misil < 6000.0 else 0.0, delta * 0.35)
	_volumen(&"respira_mascara", (0.45 + 0.75 * _cansado) if adentro else 0.0, 0.86 + 0.22 * _cansado, delta)
	_avisar(delta)


## El aviso del misil: cada vez más seguido, y parejo cuando lo tiene encima.
func _avisar(delta: float) -> void:
	var a := tablero.misil
	var encima := a < 520.0
	_volumen(&"alarma_fija", 1.0 if encima else 0.0, 1.0, delta * 4.0)
	_falta_pip -= delta
	if a < 6000.0 and not encima and _falta_pip <= 0.0:
		_falta_pip = lerpf(0.13, 0.62, clampf((a - 520.0) / 2200.0, 0.0, 1.0))
		Sonidos.tocar(&"alarma_pip")
