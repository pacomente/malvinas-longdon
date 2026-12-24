class_name TablaDialogos
extends RefCounted
## Lee la tabla de diálogos. Cada id tiene una fila, o hasta tres si son respuestas para elegir.

const MAXIMO_OPCIONES := 3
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
		fila["segundos"] = (fila["segundos"] as String).replace(",", ".").to_float()
		if not _filas.has(fila["id"]):
			_filas[fila["id"]] = []
		(_filas[fila["id"]] as Array).append(fila)
	_revisar()


func filas(id: String) -> Array:
	return _filas.get(id, [])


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
