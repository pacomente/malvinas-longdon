extends Node
## El sonido del combate. Qué archivo suena y a qué volumen está en datos/sonidos.csv; acá, cuándo y cómo.
## Todo va por el canal Mundo menos las explosiones y el oído, para poder bajar lo demás después de una explosión cercana.

signal sono(archivo: String, distancia: float, tono: float)
## La cámara lo escucha para sacudirse. La fuerza va de 0 a 1.
signal temblo(fuerza: float)

## Metros por segundo.
const VELOCIDAD := 340.0
## Hasta acá un tiro se siente en el pecho; más allá, los ajenos ya vienen con el eco de la ladera.
const FAL_CERCA := 7.0
const FAL_LEJOS := 150.0
const EXPLOSION_CERCA := 40.0
const EXPLOSION_MEDIA := 220.0
## Segundos que tarda cada eco en volver y hacia qué lado, en radianes.
const ECOS: Array[Vector2] = [Vector2(0.42, 0.7), Vector2(0.85, -1.1)]
const TIROS_MAG := 12
const CADA_TIRO_MAG := 0.085
const BALA_CERCA := 2.0
const BENGALA_PRENDE := 2.2
const SORDO := 3.0
const SORDO_DB := -22.0
const SORDO_CORTE := 500.0
const CORTE_ABIERTO := 20000.0

var tabla := TablaSonidos.cargar()

var _ultimo: Dictionary[StringName, String] = {}
var _bucles: Dictionary[StringName, AudioStreamPlayer] = {}
var _recuperar: Tween
## 0 oye bien, 1 aturdido.
var _sordera := 0.0:
	set(valor):
		_sordera = clampf(valor, 0.0, 1.0)
		var canal := AudioServer.get_bus_index(&"Mundo")
		if canal < 0:
			push_warning("Sonidos: no existe el bus de audio 'Mundo'.")
			return
		AudioServer.set_bus_volume_db(canal, SORDO_DB * _sordera)
		if AudioServer.get_bus_effect_count(canal) == 0:
			return
		var filtro := AudioServer.get_bus_effect(canal, 0) as AudioEffectLowPassFilter
		if filtro == null:
			push_warning("Sonidos: el primer efecto del bus 'Mundo' no es un filtro pasa-bajos.")
			return
		AudioServer.set_bus_effect_enabled(canal, 0, _sordera > 0.0)
		filtro.cutoff_hz = CORTE_ABIERTO * pow(SORDO_CORTE / CORTE_ABIERTO, _sordera)


# --- Lo básico

## Sin lugar en el mundo: se escucha igual desde cualquier lado.
func tocar(id: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	_preparar(p, id, 0.0)
	return p


func tocar_en(id: StringName, donde: Vector3) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var fila := tabla.filas[id]
	p.unit_size = fila.alcance
	p.max_db = fila.volumen_db
	p.position = donde
	# Las grabaciones lejanas ya vienen apagadas por la distancia
	if fila.alcance >= 100.0:
		p.attenuation_filter_cutoff_hz = 20500.0
	_preparar(p, id, oyente().distance_to(donde))
	return p


## Suena siempre, hasta que se lo para. Entra y se va de a poco.
func bucle(id: StringName, segundos := 1.5) -> void:
	if sonando(id):
		return
	var p := tocar(id)
	_bucles[id] = p
	var volumen := p.volume_db
	p.volume_db = -60.0
	p.create_tween().tween_property(p, "volume_db", volumen, segundos).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func parar(id: StringName, segundos := 1.5) -> void:
	if not sonando(id):
		return
	var p := _bucles[id]
	_bucles.erase(id)
	var t := p.create_tween()
	t.tween_property(p, "volume_db", -60.0, segundos).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_callback(p.queue_free)


func sonando(id: StringName) -> bool:
	return id in _bucles


## Corta todo en el acto, también lo que estaba por sonar. Para cambiar de escena.
func callar() -> void:
	_bucles.clear()
	if _recuperar:
		_recuperar.kill()
	_sordera = 0.0
	for p in get_children():
		p.queue_free()


func oyente() -> Vector3:
	var camara := get_viewport().get_camera_3d()
	return camara.global_position if camara else Vector3.ZERO


# --- El combate

func disparo_fal(desde: Vector3) -> void:
	var lejos := oyente().distance_to(desde)
	tocar_en(&"fal_cerca" if lejos < FAL_CERCA else &"fal_ajeno" if lejos < FAL_LEJOS else &"fal_lejos", desde)


## Una ráfaga de doce. Llama a cada_tiro con cada estampido, para el fogonazo.
func rafaga_mag(desde: Vector3, cada_tiro: Callable) -> void:
	var cada := CADA_TIRO_MAG / tocar_en(&"mag_rafaga", desde).pitch_scale
	var demora := _demora_del_equipo()
	for i in TIROS_MAG:
		_en(demora + i * cada, cada_tiro)


## Un tiro propio: el estampido y dos ecos que devuelve el monte.
func disparo_propio(desde: Vector3, hacia: Vector3) -> void:
	disparo_fal(desde)
	for eco: Vector2 in ECOS:
		_en(eco.x, _eco.bind(desde + hacia.rotated(Vector3.UP, eco.y) * eco.x * VELOCIDAD / 2.0))


## Un tiro de la MAG de Martín. Se corta cuando suelta el gatillo, por eso va de a uno.
func tiro_mag(desde: Vector3, hacia: Vector3, con_eco: bool) -> void:
	tocar_en(&"mag_tiro", desde)
	if con_eco:
		_en(ECOS[0].x, _eco.bind(desde + hacia.rotated(Vector3.UP, ECOS[0].y) * ECOS[0].x * VELOCIDAD / 2.0))


func _eco(donde: Vector3) -> void:
	tocar_en(&"eco_monte", donde)


## Hasta a_cuanto metros deja aturdido. Una granada de mano aturde solo de muy cerca.
func explosion(donde: Vector3, a_cuanto := EXPLOSION_CERCA) -> void:
	var lejos := oyente().distance_to(donde)
	if lejos > EXPLOSION_CERCA:
		_en(lejos / VELOCIDAD, tocar_en.bind(&"explosion_media" if lejos < EXPLOSION_MEDIA else &"explosion_lejos", donde))
		# A media distancia el suelo avisa: un temblor chico, junto con el estampido
		if lejos < EXPLOSION_MEDIA:
			_en(lejos / VELOCIDAD, temblo.emit.bind(0.30 * (1.0 - lejos / EXPLOSION_MEDIA)))
		return
	tocar_en(&"explosion_cerca", donde)
	_en(0.6, tocar_en.bind(&"tierra_cayendo", donde))
	temblo.emit(clampf(1.0 - lejos / EXPLOSION_CERCA, 0.25, 1.0))
	if lejos <= a_cuanto:
		ensordecer()


## El mundo se apaga y queda el zumbido, y después vuelve: una explosión de cerca, o lo que oye el que quedó sordo.
func ensordecer(segundos := SORDO) -> void:
	tocar(&"zumbido_oido")
	_aturdir(segundos)


## Un tiro ajeno, desde donde salió hasta donde pegó. Devuelve si pasó tan cerca que silbó.
func pasa_bala(desde: Vector3, hasta: Vector3) -> bool:
	var cerca := Geometry3D.get_closest_point_to_segment(oyente(), desde, hasta)
	if cerca.distance_to(oyente()) >= BALA_CERCA:
		return false
	tocar_en(&"bala_silba", cerca)
	return true


## Llama a prende cuando en el audio se enciende la bengala.
func bengala(desde: Vector3, prende: Callable) -> void:
	_en(_demora_del_equipo() + BENGALA_PRENDE / tocar_en(&"bengala", desde).pitch_scale, prende)


## Antes de cada ataque se escucha la batalla a lo lejos. Cuando empieza, se la para con parar("batalla_lejana").
func antes_del_ataque() -> void:
	bucle(&"batalla_lejana", 6.0)


# --- Por dentro

func _preparar(p: Node, id: StringName, distancia: float) -> void:
	var fila := tabla.filas[id]
	var archivo := _elegir(id, fila)
	var tono := 1.0 + randf_range(-fila.tono, fila.tono)
	p.set("stream", tabla.grabacion(archivo))
	p.set("bus", fila.canal)
	p.set("volume_db", fila.volumen_db)
	p.set("pitch_scale", tono)
	p.connect("finished", p.queue_free)
	add_child(p)
	p.call("play")
	sono.emit(archivo.get_file(), distancia, tono)


## Al azar, pero nunca dos veces seguidas el mismo.
func _elegir(id: StringName, fila: TablaSonidos.Fila) -> String:
	var quedan := fila.archivos.filter(func(a: String) -> bool: return fila.archivos.size() == 1 or a != _ultimo.get(id, ""))
	_ultimo[id] = quedan.pick_random()
	return _ultimo[id]


func _aturdir(segundos: float) -> void:
	if _recuperar:
		_recuperar.kill()
	_recuperar = create_tween()
	_recuperar.tween_property(self, "_sordera", 1.0, 0.05)
	_recuperar.tween_interval(segundos)
	_recuperar.tween_property(self, "_sordera", 0.0, 0.8)


## Lo que tarda en salir por los parlantes algo que se manda a sonar ahora.
func _demora_del_equipo() -> float:
	return AudioServer.get_time_to_next_mix() + AudioServer.get_output_latency()


## El reloj es un hijo más, así callar() también corta lo que estaba por pasar.
func _en(segundos: float, hacer: Callable) -> void:
	var reloj := Timer.new()
	reloj.one_shot = true
	reloj.wait_time = maxf(segundos, 0.001)
	reloj.timeout.connect(func() -> void:
		reloj.queue_free()
		if hacer.is_valid():
			hacer.call())
	add_child(reloj)
	reloj.start()
