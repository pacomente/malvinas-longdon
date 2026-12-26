class_name Pista
extends Node
## Una escena larga grabada de corrido: suena entera y va mostrando sus subtítulos. Los segundos de datos/voces_pelicula.csv son los del video.

signal linea(personaje: String, texto: String)
## Un momento de la grabación en que pasa algo en la escena.
signal marca(cual: String)
signal termino

const TABLA := "res://datos/voces_pelicula.csv"
const CARPETA := "res://assets/voces_pelicula"
const CUADROS_BOCA := 20.0
## Si el sonido y los subtítulos se separan más que esto, manda el sonido.
const DESFASE := 0.12

static var _todas := {}

## Quién habla ahora, o vacío.
var habla := ""
var hablantes: Dictionary[String, Caminante] = {}

var _voz := AudioStreamPlayer.new()
var _filas: Array[Dictionary] = []
var _bocas: Array = []
var _inicio := 0.0
var _hasta := 0.0
var _reloj := -1.0
var _calla := 0.0


func _ready() -> void:
	_voz.bus = &"Voces"
	add_child(_voz)


## Arranca esa pista. Se puede esperar con await pista.termino.
func tocar(cual: String) -> void:
	_filas = _leer(cual)
	_inicio = _filas.pop_front().desde
	_voz.stream = load("%s/%s.ogg" % [CARPETA, cual])
	_bocas = boca_de(cual)
	_hasta = _voz.stream.get_length()
	_reloj = 0.0
	_voz.play()


## En qué segundo del video va.
func segundo() -> float:
	return _inicio + _reloj


func sonando() -> bool:
	return _reloj >= 0.0


## Salta a ese segundo del video: para las capturas y las tomas.
func saltar_a(segundo_del_video: float) -> void:
	_reloj = segundo_del_video - _inicio
	_voz.seek(_reloj)
	while not _filas.is_empty() and _filas[0].desde < segundo_del_video - 0.05:
		_filas.pop_front()


func cortar() -> void:
	_reloj = -1.0
	_voz.stop()
	_callar()


func _process(delta: float) -> void:
	if not sonando():
		return
	_reloj += delta
	var suena := _voz.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	# Sin placa de sonido (las pruebas) el reproductor no sigue el tiempo del juego
	if _voz.playing and AudioServer.get_driver_name() != "Dummy" and absf(suena - _reloj) > DESFASE:
		_reloj = suena
	while not _filas.is_empty() and segundo() >= _filas[0].desde:
		_pasar(_filas.pop_front())
	if habla != "" and segundo() >= _calla:
		_callar()
	if _cara():
		_cara().va_por(_reloj)
	if _reloj >= _hasta:
		cortar()
		termino.emit()


func _pasar(fila: Dictionary) -> void:
	if fila.texto != "":
		_callar()
		habla = fila.personaje
		_calla = fila.hasta
		linea.emit(habla, fila.texto)
		if _cara():
			_cara().decir(fila.texto, _bocas, _reloj, fila.hasta - _inicio)
	if fila.marca != "":
		marca.emit(fila.marca)


func _callar() -> void:
	if _cara():
		_cara().callar()
	if habla != "":
		habla = ""
		linea.emit("", "")


## La cara del que está hablando, si está en la escena.
func _cara() -> Cara:
	return hablantes[habla].cara if habla in hablantes and is_instance_valid(hablantes[habla]) else null


## Cuánto se abre la boca en esa grabación, o vacío si no se midió.
static func boca_de(grabacion: String) -> Array:
	if _todas.is_empty():
		_todas = JSON.parse_string(FileAccess.get_file_as_string(CARPETA + "/bocas.json"))
	return _todas.get(grabacion, [])


static func _leer(cual: String) -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	var archivo := FileAccess.open(TABLA, FileAccess.READ)
	archivo.get_line()
	while not archivo.eof_reached():
		var c := archivo.get_csv_line()
		if c[0] == cual:
			filas.append({"desde": c[1].to_float(), "hasta": c[2].to_float(), "personaje": c[3], "texto": c[4], "marca": c[5]})
	return filas
