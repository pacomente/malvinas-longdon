class_name TablaSonidos
## La tabla de datos/sonidos.csv: cada sonido con sus archivos, su canal y cómo se escucha.
## En el juego armado se puede cambiar la tabla (carpeta "datos") o un archivo (carpeta "sonidos") al lado del .exe.

const TABLA := "res://datos/sonidos.csv"
const EN_PROYECTO := "res://assets/audio"
const COLUMNAS: Array[String] = ["id", "archivos", "canal", "volumen_db", "tono", "alcance", "bucle", "nota"]


class Fila:
	var archivos: Array[String] = []
	var canal: StringName
	var volumen_db: float
	## Cuánto puede subir o bajar el tono al azar: 0.04 es un 4 %.
	var tono: float
	## Hasta esta distancia, en metros, se escucha a todo volumen.
	var alcance: float
	var bucle: bool
	var nota: String


var filas: Dictionary[StringName, Fila] = {}
var errores: Array[String] = []

var _cargados: Dictionary[String, AudioStream] = {}


## La tabla editada al lado del .exe si está bien escrita; si no, la original.
static func cargar() -> TablaSonidos:
	var suelta := _al_lado_del_exe("datos/sonidos.csv")
	if suelta != "" and FileAccess.file_exists(suelta):
		var editada := TablaSonidos.new(suelta)
		if editada.errores.is_empty():
			return editada
		OS.alert("Hay un error en datos/sonidos.csv:\n%s\n\nPor ahora se usa la tabla original." % "\n".join(editada.errores), "Malvinas")
	return TablaSonidos.new(TABLA)


static func _al_lado_del_exe(ruta: String) -> String:
	return OS.get_executable_path().get_base_dir().path_join(ruta) if OS.has_feature("template") else ""


func _init(ruta: String) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if not archivo:
		errores.append("No se puede abrir.")
		return
	if Array(archivo.get_csv_line()) != COLUMNAS:
		errores.append("La primera línea tiene que ser: %s" % ",".join(COLUMNAS))
		return
	var renglon := 1
	while not archivo.eof_reached():
		var celdas := archivo.get_csv_line()
		renglon += 1
		if celdas.size() == 1 and celdas[0] == "":
			continue
		if celdas.size() != COLUMNAS.size():
			errores.append("Línea %d: tiene %d columnas y van %d." % [renglon, celdas.size(), COLUMNAS.size()])
			continue
		_leer(celdas, renglon)


func _leer(celdas: PackedStringArray, renglon: int) -> void:
	for i: int in [3, 4, 5]:
		if not celdas[i].is_valid_float():
			errores.append("Línea %d: %s tiene que ser un número, y dice \"%s\"." % [renglon, COLUMNAS[i], celdas[i]])
			return
	if AudioServer.get_bus_index(celdas[2]) == -1:
		errores.append("Línea %d: no existe el canal \"%s\"." % [renglon, celdas[2]])
		return
	var fila := Fila.new()
	fila.archivos.assign(celdas[1].split("|", false))
	fila.canal = celdas[2]
	fila.volumen_db = celdas[3].to_float()
	fila.tono = celdas[4].to_float()
	fila.alcance = celdas[5].to_float()
	fila.bucle = celdas[6] == "si"
	fila.nota = celdas[7]
	for archivo in fila.archivos:
		if not grabacion(archivo, fila.bucle):
			errores.append("Línea %d: no se encuentra %s.wav." % [renglon, archivo])
			return
	filas[celdas[0]] = fila


func grabacion(archivo: String, bucle := false) -> AudioStream:
	if archivo in _cargados:
		return _cargados[archivo]
	var suelta := _al_lado_del_exe("sonidos/%s.wav" % archivo)
	var propia := EN_PROYECTO.path_join(archivo + ".wav")
	var sonido: AudioStream
	if suelta != "" and FileAccess.file_exists(suelta):
		var wav := AudioStreamWAV.load_from_file(suelta)
		if wav and bucle:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		sonido = wav
	elif ResourceLoader.exists(propia):
		sonido = load(propia)
	if sonido:
		_cargados[archivo] = sonido
	return sonido
