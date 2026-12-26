class_name Voces
## Busca la grabación de una línea por su nombre de archivo, sin la extensión.
## Primero en la carpeta "voces" al lado del .exe, para probar grabaciones sin exportar, y después en el proyecto.

const EN_PROYECTO: Array[String] = ["res://assets/voces", Pista.CARPETA]
const TIPOS: Array[String] = ["ogg", "wav", "mp3"]

static var carpeta_suelta := OS.get_executable_path().get_base_dir().path_join("voces") if OS.has_feature("template") else ""


## La grabación, o null si todavía no existe.
static func buscar(nombre: String) -> AudioStream:
	if nombre == "":
		return null
	for tipo in TIPOS:
		var suelta := carpeta_suelta.path_join("%s.%s" % [nombre, tipo])
		if carpeta_suelta != "" and FileAccess.file_exists(suelta):
			match tipo:
				"ogg": return AudioStreamOggVorbis.load_from_file(suelta)
				"wav": return AudioStreamWAV.load_from_file(suelta)
				"mp3": return AudioStreamMP3.load_from_file(suelta)
	for carpeta in EN_PROYECTO:
		for tipo in TIPOS:
			var propia := carpeta.path_join("%s.%s" % [nombre, tipo])
			if ResourceLoader.exists(propia):
				return load(propia)
	return null
