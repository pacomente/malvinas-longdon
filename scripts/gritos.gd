class_name Gritos
extends Node
## Lo que se gritan en combate. Cada situación tiene varias líneas en la tabla (izquierda_1, izquierda_2...).
## No repite una línea antes de 30 segundos ni encima dos gritos.

const SIN_REPETIR := 30.0
## Silencio entre un grito y el siguiente.
const AIRE := 1.6

var dialogo: Dialogo
## Devuelve si ese personaje puede hablar ahora.
var puede_hablar := func(_quien: String) -> bool: return true

var _dicho := {}
var _reloj := 0.0
var _libre_desde := 0.0


func _process(delta: float) -> void:
	_reloj += delta
	if dialogo.activo():
		_libre_desde = _reloj + AIRE


## Dice una línea de esa situación. quien: solo las de ese personaje. ya: corta lo que se esté diciendo.
## Devuelve si alguien habló.
func gritar(que: String, quien := "", ya := false) -> bool:
	if not ya and (dialogo.activo() or _reloj < _libre_desde):
		return false
	var posibles: Array[String] = []
	var i := 1
	while not dialogo.tabla.filas("%s_%d" % [que, i]).is_empty():
		var id := "%s_%d" % [que, i]
		var habla: String = dialogo.tabla.filas(id)[0]["personaje"]
		if (quien == "" or habla == quien) and _reloj - float(_dicho.get(id, -INF)) >= SIN_REPETIR and puede_hablar.call(habla):
			posibles.append(id)
		i += 1
	if posibles.is_empty():
		return false
	_decir(posibles.pick_random())
	return true


## Una línea puntual, aunque ya se haya dicho.
func charlar(id: String) -> void:
	_decir(id)


func _decir(id: String) -> void:
	if dialogo.activo():
		dialogo.cortar()
	_dicho[id] = _reloj
	dialogo.empezar(id)
