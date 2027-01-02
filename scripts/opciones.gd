extends Node
## Preferencias persistentes del jugador. Acá solo se guardan: los gráficos los aplica Rendimiento.
## La carga no debe disparar escrituras: se guardan solo cambios explícitos.

## Cambió algo de los gráficos.
signal graficos_cambiados

const ARCHIVO := "user://opciones.cfg"

enum Calidad { AUTOMATICA, BAJA, MEDIA, ALTA, MAXIMA, PERSONALIZADA }

## Lo que elige cada calidad. Resolución 0: la maneja el juego solo, según lo que dé la placa.
## La automática y la alta usan los efectos como están hechas las escenas.
const PERFILES := {
	Calidad.AUTOMATICA: {"resolucion": 0, "sombras": 2, "efectos": 2, "bordes": 2, "vegetacion": 2},
	Calidad.BAJA: {"resolucion": 60, "sombras": 0, "efectos": 0, "bordes": 1, "vegetacion": 0},
	Calidad.MEDIA: {"resolucion": 75, "sombras": 1, "efectos": 1, "bordes": 2, "vegetacion": 1},
	Calidad.ALTA: {"resolucion": 100, "sombras": 2, "efectos": 2, "bordes": 2, "vegetacion": 2},
	Calidad.MAXIMA: {"resolucion": 100, "sombras": 3, "efectos": 3, "bordes": 2, "vegetacion": 2},
}
## Qué puede valer cada cosa. Lo que no esté acá, por ejemplo en un archivo tocado a mano, no se acepta.
const VALORES := {
	"calidad": [0, 1, 2, 3, 4, 5],
	"resolucion": [0, 50, 60, 75, 85, 100],
	"sombras": [0, 1, 2, 3],
	"efectos": [0, 1, 2, 3],
	"bordes": [0, 1, 2],
	"vegetacion": [0, 1, 2],
	"pantalla_completa": [0, 1],
	"vsync": [0, 1],
	"tope": [0, 30, 60, 120],
	"ver_cuadros": [0, 1],
}

var _graficos := {"calidad": Calidad.AUTOMATICA, "pantalla_completa": 1, "vsync": 1, "tope": 0, "ver_cuadros": 0}

var _balanceo := true
var balanceo: bool:
	get:
		return _balanceo
	set(valor):
		if _balanceo == valor:
			return
		_balanceo = valor
		_guardar()


func _ready() -> void:
	_graficos.merge(PERFILES[Calidad.AUTOMATICA])
	var datos := ConfigFile.new()
	if datos.load(ARCHIVO) == OK:
		# Asignación interna: evita guardar mientras se están leyendo preferencias.
		_balanceo = bool(datos.get_value("camara", "balanceo", true))
		for cual: String in VALORES:
			var valor: Variant = datos.get_value("graficos", cual, _graficos[cual])
			if valor is int and valor in VALORES[cual]:
				_graficos[cual] = valor
		# Si una calidad cambia en otra versión del juego, vale la nueva
		_graficos.merge(PERFILES.get(_graficos.calidad, {}), true)


func grafico(cual: String) -> int:
	return _graficos[cual]


## Elegir una calidad cambia todo lo que depende de ella; tocar una sola de esas cosas la vuelve personalizada.
func poner_grafico(cual: String, valor: int) -> void:
	if _graficos[cual] == valor or not valor in VALORES[cual]:
		return
	_graficos[cual] = valor
	if cual == "calidad":
		_graficos.merge(PERFILES.get(valor, {}), true)
	elif cual in PERFILES[Calidad.AUTOMATICA]:
		_graficos.calidad = Calidad.PERSONALIZADA
	_guardar()
	graficos_cambiados.emit()


func _guardar() -> void:
	# Cargar primero conserva otras secciones que puedan agregarse en el futuro.
	var datos := ConfigFile.new()
	if FileAccess.file_exists(ARCHIVO):
		var error := datos.load(ARCHIVO)
		if error != OK:
			push_warning("No se pudieron leer las preferencias anteriores (código %d)." % error)
	datos.set_value("camara", "balanceo", _balanceo)
	for cual: String in _graficos:
		datos.set_value("graficos", cual, _graficos[cual])
	var error_guardado := datos.save(ARCHIVO)
	if error_guardado != OK:
		push_warning("No se pudieron guardar las preferencias (código %d)." % error_guardado)
