class_name TablaDialogos
extends RefCounted
## Lee la tabla de diálogos. Cada id tiene una fila, o hasta tres si son respuestas para elegir.

const MAXIMO_OPCIONES := 3
## Segundos por letra y mínimo, para las líneas sin grabación y sin tiempo puesto a mano.
const POR_LETRA := 0.065
const MINIMO := 1.8
const COLUMNAS: Array[String] = ["id", "personaje", "texto", "segundos", "sigue"]

var errores: Array[String] = []
var _filas := {}


func _init(ruta: String) -> void:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		_anotar("no se pudo abrir %s" % ruta)
		return
	# Excel en español separa con punto y coma; otros programas, con coma.
	var titulo := archivo.get_line().trim_prefix("\ufeff")
	var separador := ";" if titulo.contains(";") else ","
	var columnas := Array(titulo.split(separador)).map(func(c: String) -> String: return c.strip_edges().to_lower())
	for c in COLUMNAS:
		if c not in columnas:
			_anotar("falta la columna %s" % c)
			return
	while not archivo.eof_reached():
		var celdas := archivo.get_csv_line(separador)
		if "".join(celdas).strip_edges() == "":
			continue
		var fila := {}
		for i in columnas.size():
			fila[columnas[i]] = celdas[i].strip_edges() if i < celdas.size() else ""
		# Vacío: lo que tarda en leerse. Cero: la opción se elige pero no se dice.
		var segundos: String = fila["segundos"]
		fila["segundos"] = segun_largo(fila["texto"]) if segundos == "" else segundos.replace(",", ".").to_float()
		if not _filas.has(fila["id"]):
			_filas[fila["id"]] = []
		(_filas[fila["id"]] as Array).append(fila)
	_revisar()


func filas(id: String) -> Array:
	return _filas.get(id, [])


func ids() -> Array:
	return _filas.keys()


static func segun_largo(texto: String) -> float:
	return maxf(MINIMO, 0.8 + texto.length() * POR_LETRA)


func _revisar() -> void:
	for id: String in _filas:
		if filas(id).size() > MAXIMO_OPCIONES:
			_anotar("%s tiene más de %d respuestas" % [id, MAXIMO_OPCIONES])
		for fila: Dictionary in filas(id):
			if fila["sigue"] != "" and not _filas.has(fila["sigue"]):
				_anotar("%s sigue en %s, que no existe" % [id, fila["sigue"]])


func _anotar(error: String) -> void:
	errores.append(error)
	push_error("Diálogos: " + error)
